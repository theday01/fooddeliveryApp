import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

class RestaurantState extends ChangeNotifier {
  RestaurantState(this._backend);

  final BackendService _backend;
  BackendService get backend => _backend;
  bool get isDemoMode => _backend.isDemoMode;

  UserProfile? user;
  Restaurant? restaurant;
  bool isLoading = false;

  List<MealCategory> categories = [];
  List<Meal> meals = [];
  List<OrderModel> orders = [];
  List<Coupon> coupons = [];
  List<ReviewModel> reviews = [];

  StreamSubscription<List<OrderModel>>? _ordersSub;
  StreamSubscription<List<Meal>>? _mealsSub;

  int get pendingOrdersCount =>
      orders.where((o) => o.status == OrderStatus.pending).length;

  int get activeOrdersCount => orders.where((o) => o.status.isActive).length;

  double get deliveredRevenue => orders
      .where((o) => o.status == OrderStatus.delivered)
      .fold<double>(0, (sum, o) => sum + o.subtotal - o.discountAmount);

  Future<bool> bootstrap() async {
    isLoading = true;
    notifyListeners();
    try {
      user = await _backend.restoreSession();
      categories = await _backend.getCategories();
      if (user != null) {
        await loadPartnerData();
        _bindStreams();
      }
      return user != null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadPartnerData() async {
    if (user == null) return;
    categories = await _backend.getCategories();
    restaurant = await _backend.getMyRestaurant(user!.id);
    if (restaurant != null) {
      final results = await Future.wait([
        _backend.getMeals(restaurantId: restaurant!.id),
        _backend.getOrdersForRestaurant(restaurant!.id),
        _backend.getCoupons(restaurantId: restaurant!.id),
        _backend.getReviews(targetType: 'restaurant', targetId: restaurant!.id),
      ]);
      meals = results[0] as List<Meal>;
      orders = results[1] as List<OrderModel>;
      coupons = results[2] as List<Coupon>;
      reviews = results[3] as List<ReviewModel>;
    }
    notifyListeners();
  }

  void _bindStreams() {
    _ordersSub?.cancel();
    _mealsSub?.cancel();
    _ordersSub = _backend.watchOrders().listen((_) {
      refreshOrders();
    });
    _mealsSub = _backend.watchMeals().listen((all) {
      if (restaurant != null) {
        meals = all.where((m) => m.restaurantId == restaurant!.id).toList();
        notifyListeners();
      }
    });
  }

  Future<void> refreshOrders() async {
    if (restaurant == null) return;
    orders = await _backend.getOrdersForRestaurant(restaurant!.id);
    notifyListeners();
  }

  Future<void> signIn({
    required String identifier,
    required String password,
  }) async {
    isLoading = true;
    notifyListeners();
    try {
      user = await _backend.signIn(
        identifier: identifier,
        password: password,
        preferredRole: UserRole.restaurant,
      );
      await loadPartnerData();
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
    required String restaurantName,
    required String restaurantAddress,
  }) async {
    isLoading = true;
    notifyListeners();
    try {
      user = await _backend.signUp(
        fullName: fullName,
        phone: phone,
        email: email,
        password: password,
        role: UserRole.restaurant,
        restaurantName: restaurantName,
        restaurantAddress: restaurantAddress,
      );
      await loadPartnerData();
      _bindStreams();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _ordersSub?.cancel();
    _mealsSub?.cancel();
    await _backend.signOut();
    user = null;
    restaurant = null;
    meals = [];
    orders = [];
    coupons = [];
    reviews = [];
    notifyListeners();
  }

  Future<void> saveRestaurant(Restaurant updated) async {
    restaurant = await _backend.saveRestaurant(updated);
    notifyListeners();
  }

  Future<void> toggleOpen(bool isOpen) async {
    if (restaurant == null) return;
    await saveRestaurant(restaurant!.copyWith(isOpen: isOpen));
  }

  Future<String?> uploadMealImage(Uint8List bytes, String fileName) {
    return _backend.uploadMealImage(bytes, fileName);
  }

  Future<void> saveMeal(Meal meal, {required bool isNew}) async {
    if (isNew) {
      await _backend.addMeal(meal);
    } else {
      await _backend.updateMeal(meal);
    }
    if (restaurant != null) {
      meals = await _backend.getMeals(restaurantId: restaurant!.id);
    }
    notifyListeners();
  }

  Future<void> toggleMealAvailability(Meal meal, bool available) async {
    await saveMeal(meal.copyWith(isAvailable: available), isNew: false);
  }

  Future<void> deleteMeal(String mealId) async {
    await _backend.deleteMeal(mealId);
    meals.removeWhere((m) => m.id == mealId);
    notifyListeners();
  }

  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    await _backend.updateOrderStatus(orderId: orderId, status: status);
    await refreshOrders();
  }

  Future<void> createCoupon({
    required String code,
    required int discountPercent,
    required double minOrderAmount,
  }) async {
    if (restaurant == null) return;
    await _backend.createCoupon(
      restaurantId: restaurant!.id,
      code: code,
      discountPercent: discountPercent,
      minOrderAmount: minOrderAmount,
    );
    coupons = await _backend.getCoupons(restaurantId: restaurant!.id);
    notifyListeners();
  }

  Future<void> toggleCoupon(String couponId, bool active) async {
    await _backend.toggleCoupon(couponId, active);
    if (restaurant != null) {
      coupons = await _backend.getCoupons(restaurantId: restaurant!.id);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
    _mealsSub?.cancel();
    super.dispose();
  }
}
