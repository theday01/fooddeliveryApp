import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

class AppState extends ChangeNotifier {
  AppState(this._backend);

  final BackendService _backend;
  BackendService get backend => _backend;
  bool get isDemoMode => _backend.isDemoMode;

  UserProfile? user;
  UserRole activeMode = UserRole.customer;
  bool isLoading = false;

  List<MealCategory> categories = [];
  List<Restaurant> restaurants = [];
  List<Meal> meals = [];
  List<Coupon> coupons = [];

  List<OrderModel> customerOrders = [];
  List<OrderModel> availableOrders = [];
  List<OrderModel> driverOrders = [];
  List<AppNotification> notifications = [];

  // Cart
  Restaurant? cartRestaurant;
  final List<CartItem> cartItems = [];
  Coupon? appliedCoupon;

  StreamSubscription<List<Meal>>? _mealsSub;
  StreamSubscription<List<Restaurant>>? _restSub;
  StreamSubscription<List<OrderModel>>? _ordersSub;
  StreamSubscription<List<AppNotification>>? _notifSub;

  int get cartItemCount =>
      cartItems.fold<int>(0, (sum, item) => sum + item.quantity);

  double get cartSubtotal =>
      cartItems.fold<double>(0, (sum, item) => sum + item.lineTotal);

  double get cartDiscount {
    if (appliedCoupon == null) return 0;
    return cartSubtotal * appliedCoupon!.discountPercent / 100.0;
  }

  double get cartDeliveryFee => cartRestaurant?.deliveryFee ?? 0;

  double get cartTotal =>
      (cartSubtotal - cartDiscount + cartDeliveryFee).clamp(0, 999999);

  int get unreadNotificationsCount =>
      notifications.where((n) => !n.isRead).length;

  OrderModel? get activeDriverOrder {
    for (final o in driverOrders) {
      if (o.status.isActive) return o;
    }
    return null;
  }

  Future<bool> bootstrap() async {
    isLoading = true;
    notifyListeners();
    try {
      user = await _backend.restoreSession();
      await loadCatalog();
      if (user != null) {
        activeMode =
            user!.role == UserRole.driver ? UserRole.driver : UserRole.customer;
        await refreshUserData();
        _bindStreams();
      }
      return user != null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCatalog() async {
    final results = await Future.wait([
      _backend.getCategories(),
      _backend.getRestaurants(),
      _backend.getMeals(),
      _backend.getCoupons(),
    ]);
    categories = results[0] as List<MealCategory>;
    restaurants = results[1] as List<Restaurant>;
    meals = results[2] as List<Meal>;
    coupons = results[3] as List<Coupon>;
    notifyListeners();
  }

  Future<void> refreshUserData() async {
    if (user == null) return;
    final results = await Future.wait([
      _backend.getOrdersForCustomer(user!.id),
      _backend.getAvailableOrdersForDriver(),
      _backend.getOrdersForDriver(user!.id),
      _backend.getNotifications(user!.id),
    ]);
    customerOrders = results[0] as List<OrderModel>;
    availableOrders = results[1] as List<OrderModel>;
    driverOrders = results[2] as List<OrderModel>;
    notifications = results[3] as List<AppNotification>;
    notifyListeners();
  }

  void _bindStreams() {
    _mealsSub?.cancel();
    _restSub?.cancel();
    _ordersSub?.cancel();
    _notifSub?.cancel();

    _mealsSub = _backend.watchMeals().listen((data) {
      meals = data;
      notifyListeners();
    });
    _restSub = _backend.watchRestaurants().listen((data) {
      restaurants = data;
      notifyListeners();
    });
    _ordersSub = _backend.watchOrders().listen((_) {
      refreshUserData();
    });
    if (user != null) {
      _notifSub = _backend.watchNotifications(user!.id).listen((data) {
        notifications = data;
        notifyListeners();
      });
    }
  }

  Future<void> signIn({
    required String identifier,
    required String password,
    required UserRole role,
  }) async {
    isLoading = true;
    notifyListeners();
    try {
      user = await _backend.signIn(
        identifier: identifier,
        password: password,
        preferredRole: role,
      );
      activeMode =
          user!.role == UserRole.driver ? UserRole.driver : UserRole.customer;
      await loadCatalog();
      await refreshUserData();
      _bindStreams();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signUp({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    isLoading = true;
    notifyListeners();
    try {
      user = await _backend.signUp(
        fullName: fullName,
        phone: phone,
        email: email,
        password: password,
        role: role,
      );
      activeMode = role;
      await loadCatalog();
      await refreshUserData();
      _bindStreams();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> switchMode(UserRole mode) async {
    activeMode = mode;
    if (user != null) {
      user = await _backend.updateProfile(role: mode);
      await refreshUserData();
    }
    notifyListeners();
  }

  Future<void> toggleDriverOnline(bool online) async {
    if (user == null) return;
    user = await _backend.updateProfile(isDriverOnline: online);
    notifyListeners();
  }

  Future<void> signOut() async {
    _mealsSub?.cancel();
    _restSub?.cancel();
    _ordersSub?.cancel();
    _notifSub?.cancel();
    await _backend.signOut();
    user = null;
    clearCart();
    customerOrders = [];
    availableOrders = [];
    driverOrders = [];
    notifications = [];
    notifyListeners();
  }

  Restaurant? findRestaurant(String id) {
    for (final r in restaurants) {
      if (r.id == id) return r;
    }
    return null;
  }

  // Cart actions
  bool isDifferentRestaurant(Meal meal) =>
      cartRestaurant != null &&
      cartItems.isNotEmpty &&
      cartRestaurant!.id != meal.restaurantId;

  void addToCart(Meal meal, Restaurant restaurant, {int quantity = 1}) {
    if (isDifferentRestaurant(meal)) {
      cartItems.clear();
      appliedCoupon = null;
    }
    cartRestaurant = restaurant;
    final idx = cartItems.indexWhere((i) => i.meal.id == meal.id);
    if (idx >= 0) {
      cartItems[idx] =
          cartItems[idx].copyWith(quantity: cartItems[idx].quantity + quantity);
    } else {
      cartItems.add(CartItem(meal: meal, quantity: quantity));
    }
    notifyListeners();
  }

  void updateCartQuantity(String mealId, int delta) {
    final idx = cartItems.indexWhere((i) => i.meal.id == mealId);
    if (idx < 0) return;
    final nextQty = cartItems[idx].quantity + delta;
    if (nextQty <= 0) {
      cartItems.removeAt(idx);
    } else {
      cartItems[idx] = cartItems[idx].copyWith(quantity: nextQty);
    }
    if (cartItems.isEmpty) {
      cartRestaurant = null;
      appliedCoupon = null;
    }
    notifyListeners();
  }

  void clearCart() {
    cartItems.clear();
    cartRestaurant = null;
    appliedCoupon = null;
    notifyListeners();
  }

  Future<bool> applyCoupon(String code) async {
    if (cartRestaurant == null || cartItems.isEmpty) return false;
    final found = await _backend.validateCoupon(
      code: code,
      restaurantId: cartRestaurant!.id,
      subtotal: cartSubtotal,
    );
    appliedCoupon = found;
    notifyListeners();
    return found != null;
  }

  void removeCoupon() {
    appliedCoupon = null;
    notifyListeners();
  }

  Future<OrderModel> placeOrder({
    required String deliveryAddress,
    required LatLng location,
    required String phone,
    String notes = '',
  }) async {
    if (cartRestaurant == null || cartItems.isEmpty) {
      throw StateError('السلة فارغة');
    }
    final order = await _backend.createOrder(
      restaurant: cartRestaurant!,
      items: List.from(cartItems),
      deliveryAddress: deliveryAddress,
      deliveryLat: location.latitude,
      deliveryLng: location.longitude,
      customerPhone: phone,
      notes: notes,
      coupon: appliedCoupon,
    );
    clearCart();
    await refreshUserData();
    return order;
  }

  Future<OrderModel> acceptOrderAsDriver(String orderId) async {
    if (user == null) throw StateError('يرجى تسجيل الدخول');
    final order = await _backend.acceptOrderAsDriver(
      orderId: orderId,
      driverId: user!.id,
    );
    await refreshUserData();
    return order;
  }

  Future<OrderModel> updateOrderStatus(
      String orderId, OrderStatus status) async {
    final order = await _backend.updateOrderStatus(
      orderId: orderId,
      status: status,
    );
    await refreshUserData();
    return order;
  }

  /// Shared Delivery Confirmation: usable by BOTH Customer and Driver.
  Future<OrderModel> confirmDelivery({
    required String orderId,
    required UserRole role,
  }) async {
    final order = await _backend.confirmDelivery(
      orderId: orderId,
      confirmedBy: role,
    );
    await refreshUserData();
    return order;
  }

  Future<void> pushDriverLocation({
    required String orderId,
    required LatLng location,
  }) async {
    if (user == null) return;
    await _backend.updateDriverLocation(
      driverId: user!.id,
      orderId: orderId,
      latitude: location.latitude,
      longitude: location.longitude,
    );
  }

  Future<void> markAllNotificationsRead() async {
    if (user == null) return;
    await _backend.markAllNotificationsRead(user!.id);
    await refreshUserData();
  }

  Future<void> markNotificationRead(String id) async {
    await _backend.markNotificationRead(id);
    await refreshUserData();
  }

  @override
  void dispose() {
    _mealsSub?.cancel();
    _restSub?.cancel();
    _ordersSub?.cancel();
    _notifSub?.cancel();
    super.dispose();
  }
}
