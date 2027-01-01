import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import 'services/local_notifications_service.dart';

class AppState extends ChangeNotifier {
  AppState(this._backend) {
    _wasOnline = ServiceLocator.connectivity.isOnline;
    ServiceLocator.connectivity.addListener(_onConnectivityChanged);
  }

  bool _wasOnline = true;

  void _onConnectivityChanged() {
    final online = ServiceLocator.connectivity.isOnline;
    final cameBack = online && !_wasOnline;
    _wasOnline = online;
    if (cameBack) unawaited(_refreshAfterReconnect());
  }

  Future<void> _refreshAfterReconnect() async {
    try {
      await loadCatalog();
    } catch (_) {}
    if (user != null) {
      try {
        await refreshUserData();
      } catch (_) {}
      _bindStreams();
    }
  }

  final BackendService _backend;
  BackendService get backend => _backend;
  bool get isDemoMode => _backend.isDemoMode;

  UserProfile? user;
  UserRole activeMode = UserRole.customer;
  bool isLoading = false;

  List<MealCategory> categories = [];
  List<Restaurant> restaurants = [];
  List<Meal> meals = [];

  List<OrderModel> customerOrders = [];
  List<OrderModel> availableOrders = [];
  List<OrderModel> driverOrders = [];
  List<AppNotification> notifications = [];

  // Customer favorites (synced with Supabase per account)
  Set<String> favoriteRestaurantIds = {};
  Set<String> favoriteMealIds = {};

  // Platform settings (Ramadan mode, referral reward, etc.) & referrals
  PlatformSettings platformSettings = const PlatformSettings();
  List<ReferralRecord> referrals = [];

  // Driver finance, payouts and rating reviews
  DriverFinance? driverFinance;
  List<DriverPayout> driverPayouts = [];
  List<ReviewModel> driverReviews = [];

  // Optional Ramadan pre-order slot selected by customer
  String? selectedRamadanSlot;

  bool get isRamadanActive => platformSettings.isRamadanActive;

  void setRamadanPreorderSlot(String? slot) {
    selectedRamadanSlot = slot;
    notifyListeners();
  }

  // Driver geographic range (same-city / radius filtering)
  double driverRadiusKm = 15.0;
  LatLng? driverGpsLocation;
  String? driverLocationLabel;

  // Cart (no coupons)
  Restaurant? cartRestaurant;
  final List<CartItem> cartItems = [];

  StreamSubscription<List<Meal>>? _mealsSub;
  StreamSubscription<List<Restaurant>>? _restSub;
  StreamSubscription<List<OrderModel>>? _ordersSub;
  StreamSubscription<List<AppNotification>>? _notifSub;
  final Set<String> _knownNotificationIds = {};
  final Set<String> _knownAvailableOrderIds = {};
  bool _availableOrdersInitialized = false;

  LatLng get activeUserLocation {
    if (user != null && user!.hasSavedLocation) {
      return LatLng(user!.defaultLat!, user!.defaultLng!);
    }
    return const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
  }

  LatLng get activeDriverLocation => driverGpsLocation ?? activeUserLocation;

  bool get hasExplicitDriverLocation =>
      driverGpsLocation != null || (user?.hasSavedLocation ?? false);

  /// Only returns unassigned active orders where BOTH restaurant & customer
  /// lie within [driverRadiusKm] of the driver (prevents cross-city deliveries).
  List<({OrderModel order, double toRestaurantKm, double toCustomerKm})>
      get nearbyDriverOrders {
    final drv = activeDriverLocation;
    final list = <({OrderModel order, double toRestaurantKm, double toCustomerKm})>[];
    for (final o in availableOrders) {
      final restPt = LatLng(
        o.restaurantLat ?? AppConfig.defaultLat,
        o.restaurantLng ?? AppConfig.defaultLng,
      );
      final custPt = LatLng(o.deliveryLat, o.deliveryLng);
      final toRest = LocationService.distanceKm(drv, restPt);
      final toCust = LocationService.distanceKm(drv, custPt);
      if (toRest <= driverRadiusKm && toCust <= driverRadiusKm) {
        list.add((order: o, toRestaurantKm: toRest, toCustomerKm: toCust));
      }
    }
    list.sort((a, b) {
      int rank(OrderModel o) {
        if (o.status == OrderStatus.readyForPickup) return 0;
        if (o.status == OrderStatus.confirmed ||
            o.status == OrderStatus.preparing) {
          return 1;
        }
        return 2;
      }

      final byRank = rank(a.order).compareTo(rank(b.order));
      if (byRank != 0) return byRank;
      // Then closest total trip (to restaurant + to customer), highest fee wins ties.
      final aTotal = a.toRestaurantKm + a.toCustomerKm;
      final bTotal = b.toRestaurantKm + b.toCustomerKm;
      final byDist = aTotal.compareTo(bTotal);
      if (byDist != 0) return byDist;
      return b.order.deliveryFee.compareTo(a.order.deliveryFee);
    });
    return list;
  }

  int get outOfRangeDriverOrdersCount =>
      (availableOrders.length - nearbyDriverOrders.length).clamp(0, 9999);

  void setDriverRadiusKm(double km) {
    driverRadiusKm = km;
    notifyListeners();
  }

  Future<GpsLocationResult> refreshDriverGpsLocation() async {
    final res = await LocationService.detectLocation();
    if (res.isRealGps) {
      driverGpsLocation = res.point;
      final label = await SmartGeocodingService.reverseGeocode(res.point);
      driverLocationLabel = label;
      notifyListeners();
    }
    return res;
  }

  String get activeUserAddress {
    final saved = user?.defaultAddress?.trim();
    if (saved != null && saved.isNotEmpty) return saved;
    return AppConfig.defaultCityName;
  }

  int get cartItemCount =>
      cartItems.fold<int>(0, (sum, item) => sum + item.quantity);

  /// Cart items whose meal became sold out (is_available = false).
  List<CartItem> get unavailableCartItems {
    final byId = {for (final m in meals) m.id: m};
    return cartItems.where((i) {
      final live = byId[i.meal.id];
      return live != null && !live.isAvailable;
    }).toList();
  }

  void removeCartItem(String mealId) {
    cartItems.removeWhere((i) => i.meal.id == mealId);
    if (cartItems.isEmpty) cartRestaurant = null;
    notifyListeners();
  }

  double get cartSubtotal =>
      cartItems.fold<double>(0, (sum, item) => sum + item.lineTotal);

  double get cartDeliveryFee => cartRestaurant?.deliveryFee ?? 0;

  double get cartTotal =>
      (cartSubtotal + cartDeliveryFee).clamp(0, 999999);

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
      try {
        final restored = await _backend
            .restoreSession()
            .timeout(const Duration(seconds: 3));
        if (restored == null && ServiceLocator.connectivity.isOnline) {
          await OfflineCacheService.clearProfile();
        }
        user = restored;
      } catch (_) {
        user = await OfflineCacheService.loadProfile();
      }
      if (user != null) {
        await OfflineCacheService.saveProfile(user!);
      }
      try {
        await loadCatalog().timeout(const Duration(seconds: 6));
      } catch (_) {
        await _applyCachedCatalog();
      }
      if (user != null) {
        activeMode =
            user!.role == UserRole.driver ? UserRole.driver : UserRole.customer;
        try {
          await refreshUserData().timeout(const Duration(seconds: 6));
        } catch (_) {
          await _applyCachedUserData();
        }
        _bindStreams();
      }
      return user != null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _applyCachedCatalog() async {
    final cached = await OfflineCacheService.loadCatalog();
    if (cached == null) return;
    if (cached.categories.isNotEmpty) categories = cached.categories;
    if (cached.restaurants.isNotEmpty) restaurants = cached.restaurants;
    if (cached.meals.isNotEmpty) meals = cached.meals;
    notifyListeners();
  }

  Future<void> loadCatalog() async {
    try {
      final results = await Future.wait([
        _backend.getCategories(),
        _backend.getRestaurants(),
        _backend.getMeals(),
      ]).timeout(const Duration(seconds: 8));
      categories = results[0] as List<MealCategory>;
      restaurants = results[1] as List<Restaurant>;
      meals = results[2] as List<Meal>;
      await OfflineCacheService.saveCatalog(
        categories: categories,
        restaurants: restaurants,
        meals: meals,
      );
    } catch (_) {
      final cached = await OfflineCacheService.loadCatalog();
      if (cached == null) rethrow;
      if (cached.categories.isNotEmpty) categories = cached.categories;
      if (cached.restaurants.isNotEmpty) restaurants = cached.restaurants;
      if (cached.meals.isNotEmpty) meals = cached.meals;
    }
    notifyListeners();
  }

  Future<void> refreshUserData() async {
    if (user == null) return;
    try {
      final results = await Future.wait([
        _backend.getOrdersForCustomer(user!.id),
        _backend.getAvailableOrdersForDriver(),
        _backend.getOrdersForDriver(user!.id),
        _backend.getNotifications(user!.id),
      ]).timeout(const Duration(seconds: 8));
      customerOrders = results[0] as List<OrderModel>;
      availableOrders = results[1] as List<OrderModel>;
      driverOrders = results[2] as List<OrderModel>;
      notifications = results[3] as List<AppNotification>;
      _knownNotificationIds.addAll(notifications.map((n) => n.id));
      try {
        final favs = await _backend.getFavorites(user!.id);
        favoriteRestaurantIds = favs.restaurantIds;
        favoriteMealIds = favs.mealIds;
      } catch (_) {
        // Keep existing favorites if the v5 migration isn't applied yet.
      }
      try {
        platformSettings = await _backend.getPlatformSettings();
      } catch (_) {}
      try {
        referrals = await _backend.getMyReferrals(user!.id);
      } catch (_) {}
      await _loadDriverFinance();
      _notifyNewAvailableOrders();
      await _saveCustomerCache();
      await OfflineCacheService.saveProfile(user!);
    } catch (_) {
      await _applyCachedUserData();
    }
    notifyListeners();
  }

  Future<void> _saveCustomerCache() async {
    if (user == null) return;
    await OfflineCacheService.saveCustomerData(
      userId: user!.id,
      customerOrders: customerOrders,
      availableOrders: availableOrders,
      driverOrders: driverOrders,
      notifications: notifications,
      favoriteRestaurantIds: favoriteRestaurantIds,
      favoriteMealIds: favoriteMealIds,
    );
  }

  Future<void> _applyCachedUserData() async {
    if (user == null) return;
    final cached = await OfflineCacheService.loadCustomerData(user!.id);
    if (cached == null) return;
    customerOrders = cached.customerOrders;
    availableOrders = cached.availableOrders;
    driverOrders = cached.driverOrders;
    notifications = cached.notifications;
    favoriteRestaurantIds = cached.favoriteRestaurantIds;
    favoriteMealIds = cached.favoriteMealIds;
    notifyListeners();
  }

  Future<void> _loadDriverFinance() async {
    try {
      driverFinance = await _backend.getDriverFinance();
    } catch (_) {}
    try {
      driverPayouts = await _backend.getDriverPayouts();
    } catch (_) {}
    if (user != null) {
      try {
        driverReviews = await _backend.getReviews(
          targetType: 'driver',
          targetId: user!.id,
        );
      } catch (_) {}
    }
  }

  /// Strong local alert when a new nearby order becomes available for an
  /// online driver. Initial list load never triggers alerts.
  void _notifyNewAvailableOrders() {
    final currentIds = availableOrders.map((o) => o.id).toSet();
    if (!_availableOrdersInitialized) {
      _knownAvailableOrderIds
        ..clear()
        ..addAll(currentIds);
      _availableOrdersInitialized = true;
      return;
    }
    final isDriverReady =
        user != null && activeMode == UserRole.driver && user!.isDriverOnline;
    final fresh = availableOrders.where((o) =>
        !_knownAvailableOrderIds.contains(o.id) &&
        o.status != OrderStatus.pending);
    _knownAvailableOrderIds
      ..clear()
      ..addAll(currentIds);
    if (!isDriverReady) return;
    final drv = activeDriverLocation;
    for (final o in fresh) {
      final restPt = LatLng(
        o.restaurantLat ?? AppConfig.defaultLat,
        o.restaurantLng ?? AppConfig.defaultLng,
      );
      final custPt = LatLng(o.deliveryLat, o.deliveryLng);
      final toRest = LocationService.distanceKm(drv, restPt);
      final toCust = LocationService.distanceKm(drv, custPt);
      if (toRest > driverRadiusKm || toCust > driverRadiusKm) continue;
      unawaited(
        LocalNotificationsService.instance.showNewOrderAlert(
          title: AppStrings.tr('طلب توصيل جديد قريب منك!'),
          body: AppStrings.tr(
            '{0} • +{1} • المطعم {2} منك',
            [
              o.restaurantName ?? AppStrings.tr('مطعم'),
              AppConfig.formatPrice(o.deliveryFee),
              LocationService.formatDistance(toRest),
            ],
          ),
        ),
      );
      break;
    }
  }

  Future<void> refreshDriverFinance() async {
    await _loadDriverFinance();
    notifyListeners();
  }

  Future<DriverPayout> requestDriverPayout() async {
    final payout = await _backend.requestDriverPayout();
    await _loadDriverFinance();
    notifyListeners();
    return payout;
  }

  Future<OrderModel> regenerateDeliveryOtp(String orderId) async {
    final updated = await _backend.regenerateDeliveryOtp(orderId);
    await refreshUserData();
    return updated;
  }

  void _bindStreams() {
    _mealsSub?.cancel();
    _restSub?.cancel();
    _ordersSub?.cancel();
    _notifSub?.cancel();

    _mealsSub = _backend.watchMeals().listen((data) {
      meals = data;
      notifyListeners();
    }, onError: (_) {});
    _restSub = _backend.watchRestaurants().listen((data) {
      restaurants = data;
      notifyListeners();
    }, onError: (_) {});
    _ordersSub = _backend.watchOrders().listen((_) {
      refreshUserData();
    }, onError: (_) {});
    if (user != null) {
      _notifSub =
          _backend.watchNotifications(user!.id).listen((data) {
        final fresh = data.where((n) =>
            !n.isRead && !_knownNotificationIds.contains(n.id));
        for (final n in fresh) {
          unawaited(
            LocalNotificationsService.instance.showOrderUpdate(
              title: AppStrings.trText(n.title),
              body: AppStrings.trText(n.body),
            ),
          );
        }
        _knownNotificationIds
          ..clear()
          ..addAll(data.map((n) => n.id));
        notifications = data;
        notifyListeners();
      }, onError: (_) {});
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
      await OfflineCacheService.saveProfile(user!);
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
      // Apply the location chosen during onboarding, if any.
      final pendingLocation = await OnboardingPrefs.pendingLocation();
      if (pendingLocation != null &&
          pendingLocation.address.trim().isNotEmpty) {
        try {
          user = await _backend.updateProfile(
            defaultAddress: pendingLocation.address,
            defaultLat: pendingLocation.lat,
            defaultLng: pendingLocation.lng,
          );
        } catch (_) {}
      }
      await OfflineCacheService.saveProfile(user!);
      activeMode = role;
      await loadCatalog();
      await refreshUserData();
      _bindStreams();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> saveUserLocation({
    required LatLng point,
    required String address,
  }) async {
    if (user == null) {
      throw StateError(AppStrings.tr('يرجى تسجيل الدخول أولاً لحفظ الموقع.'));
    }
    user = await _backend.updateProfile(
      defaultAddress: address,
      defaultLat: point.latitude,
      defaultLng: point.longitude,
    );
    await OfflineCacheService.saveProfile(user!);
    // Keep driver active zone in sync immediately after updating address.
    driverGpsLocation = point;
    driverLocationLabel = address;
    notifyListeners();
  }

  Future<void> switchMode(UserRole mode) async {
    activeMode = mode;
    if (user != null) {
      user = await _backend.updateProfile(
        role: mode,
        isDriverOnline: mode == UserRole.driver ? true : user!.isDriverOnline,
      );
      await OfflineCacheService.saveProfile(user!);
      await refreshUserData();
    }
    notifyListeners();
  }

  Future<void> toggleDriverOnline(bool online) async {
    if (user == null) return;
    user = await _backend.updateProfile(isDriverOnline: online);
    await OfflineCacheService.saveProfile(user!);
    notifyListeners();
  }

  Future<void> signOut() async {
    _mealsSub?.cancel();
    _restSub?.cancel();
    _ordersSub?.cancel();
    _notifSub?.cancel();
    final oldUserId = user?.id;
    await _backend.signOut();
    user = null;
    await OfflineCacheService.clearProfile();
    if (oldUserId != null) {
      await OfflineCacheService.clearCustomerData(oldUserId);
    }
    clearCart();
    customerOrders = [];
    availableOrders = [];
    driverOrders = [];
    notifications = [];
    favoriteRestaurantIds = {};
    favoriteMealIds = {};
    referrals = [];
    selectedRamadanSlot = null;
    driverFinance = null;
    driverPayouts = [];
    driverReviews = [];
    _knownNotificationIds.clear();
    _knownAvailableOrderIds.clear();
    _availableOrdersInitialized = false;
    notifyListeners();
  }

  Restaurant? findRestaurant(String id) {
    for (final r in restaurants) {
      if (r.id == id) return r;
    }
    return null;
  }

  // Favorites helpers
  List<Restaurant> get favoriteRestaurants =>
      restaurants.where((r) => favoriteRestaurantIds.contains(r.id)).toList();

  List<Meal> get favoriteMeals =>
      meals.where((m) => favoriteMealIds.contains(m.id)).toList();

  bool isFavoriteRestaurant(String restaurantId) =>
      favoriteRestaurantIds.contains(restaurantId);

  bool isFavoriteMeal(String mealId) => favoriteMealIds.contains(mealId);

  Future<bool> toggleFavoriteRestaurant(String restaurantId) async {
    final wasFav = favoriteRestaurantIds.contains(restaurantId);
    if (wasFav) {
      favoriteRestaurantIds.remove(restaurantId);
    } else {
      favoriteRestaurantIds.add(restaurantId);
    }
    notifyListeners();
    try {
      final isFav = await _backend.toggleFavorite(
        targetType: 'restaurant',
        targetId: restaurantId,
      );
      if (isFav) {
        favoriteRestaurantIds.add(restaurantId);
      } else {
        favoriteRestaurantIds.remove(restaurantId);
      }
      notifyListeners();
      return isFav;
    } catch (_) {
      if (wasFav) {
        favoriteRestaurantIds.add(restaurantId);
      } else {
        favoriteRestaurantIds.remove(restaurantId);
      }
      notifyListeners();
      rethrow;
    }
  }

  Future<bool> toggleFavoriteMeal(String mealId) async {
    final wasFav = favoriteMealIds.contains(mealId);
    if (wasFav) {
      favoriteMealIds.remove(mealId);
    } else {
      favoriteMealIds.add(mealId);
    }
    notifyListeners();
    try {
      final isFav = await _backend.toggleFavorite(
        targetType: 'meal',
        targetId: mealId,
      );
      if (isFav) {
        favoriteMealIds.add(mealId);
      } else {
        favoriteMealIds.remove(mealId);
      }
      notifyListeners();
      return isFav;
    } catch (_) {
      if (wasFav) {
        favoriteMealIds.add(mealId);
      } else {
        favoriteMealIds.remove(mealId);
      }
      notifyListeners();
      rethrow;
    }
  }

  // Cart actions
  bool isDifferentRestaurant(Meal meal) =>
      cartRestaurant != null &&
      cartItems.isNotEmpty &&
      cartRestaurant!.id != meal.restaurantId;

  void addToCart(Meal meal, Restaurant restaurant, {int quantity = 1}) {
    if (isDifferentRestaurant(meal)) {
      cartItems.clear();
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
    }
    notifyListeners();
  }

  void clearCart() {
    cartItems.clear();
    cartRestaurant = null;
    notifyListeners();
  }

  Future<OrderModel> placeOrder({
    required String deliveryAddress,
    required LatLng location,
    required String phone,
    String notes = '',
  }) async {
    if (cartRestaurant == null || cartItems.isEmpty) {
      throw StateError(AppStrings.tr('السلة فارغة'));
    }
    final slot = selectedRamadanSlot?.trim() ?? '';
    final order = await _backend.createOrder(
      restaurant: cartRestaurant!,
      items: List.from(cartItems),
      deliveryAddress: deliveryAddress,
      deliveryLat: location.latitude,
      deliveryLng: location.longitude,
      customerPhone: phone,
      notes: notes,
      isRamadanPreorder: slot.isNotEmpty,
      preorderSlot: slot,
    );
    selectedRamadanSlot = null;
    clearCart();
    await refreshUserData();
    return order;
  }

  /// Re-adds items from a past order into the cart (returns count of matched meals).
  int reorderFromOrder(OrderModel pastOrder) {
    final rest = findRestaurant(pastOrder.restaurantId);
    if (rest == null || !rest.isAvailableForOrders || !rest.isOpen) {
      throw StateError(AppConfig.unavailableRestaurantMessage);
    }
    cartItems.clear();
    cartRestaurant = rest;
    var added = 0;
    for (final item in pastOrder.items) {
      Meal? matched;
      for (final m in meals) {
        if ((item.mealId != null && m.id == item.mealId) ||
            (m.restaurantId == pastOrder.restaurantId &&
                m.name == item.mealName)) {
          if (m.isAvailable) {
            matched = m;
            break;
          }
        }
      }
      if (matched != null) {
        cartItems.add(CartItem(meal: matched, quantity: item.quantity));
        added++;
      }
    }
    if (added == 0) {
      cartRestaurant = null;
      throw StateError(AppStrings.tr('عذراً، وجبات هذا الطلب غير متوفرة حالياً.'));
    }
    notifyListeners();
    return added;
  }

  Future<OrderModel> acceptOrderAsDriver(String orderId) async {
    if (user == null) throw StateError(AppStrings.tr('يرجى تسجيل الدخول'));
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

  Future<OrderModel> cancelOrder({
    required String orderId,
    required UserRole role,
    required String reason,
  }) async {
    final order = await _backend.cancelOrder(
      orderId: orderId,
      role: role,
      reason: reason,
    );
    await refreshUserData();
    return order;
  }

  Future<OrderModel> verifyDeliveryOtp({
    required String orderId,
    required String otp,
  }) async {
    final order = await _backend.verifyDeliveryOtp(
      orderId: orderId,
      otp: otp,
    );
    await refreshUserData();
    return order;
  }

  Future<OrderModel> disputeDelivery({
    required String orderId,
    required String reason,
  }) async {
    final order = await _backend.disputeDelivery(
      orderId: orderId,
      reason: reason,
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
    ServiceLocator.connectivity.removeListener(_onConnectivityChanged);
    _mealsSub?.cancel();
    _restSub?.cancel();
    _ordersSub?.cancel();
    _notifSub?.cancel();
    super.dispose();
  }
}
