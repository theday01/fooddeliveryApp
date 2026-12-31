import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

class RestaurantState extends ChangeNotifier {
  RestaurantState(this._backend) {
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
    if (user != null) {
      try {
        await loadPartnerData();
      } catch (_) {}
      _bindStreams();
    }
  }

  final BackendService _backend;
  BackendService get backend => _backend;
  bool get isDemoMode => _backend.isDemoMode;

  UserProfile? user;
  Restaurant? restaurant;
  bool isLoading = false;

  List<MealCategory> categories = [];
  List<Meal> meals = [];
  List<OrderModel> orders = [];
  List<ReviewModel> reviews = [];
  PlatformSettings platformSettings = const PlatformSettings();
  List<WalletTopUpRequest> topUpRequests = [];
  List<WalletTransaction> walletTransactions = [];
  List<ReferralRecord> referrals = [];

  StreamSubscription<List<OrderModel>>? _ordersSub;
  StreamSubscription<List<Meal>>? _mealsSub;
  StreamSubscription<List<Restaurant>>? _restSub;
  Timer? _reminderTimer;
  AudioPlayer? _alertPlayer;
  int _lastPendingCount = 0;

  double get walletBalance => restaurant?.walletBalance ?? 0.0;

  bool get isInFreeTrial => restaurant?.isInFreeTrial ?? false;

  int get trialDaysLeft => restaurant?.trialDaysLeft ?? 0;

  bool get isBanned => restaurant?.isBanned ?? false;

  int get cancelCount => restaurant?.cancelCount ?? 0;

  bool get needsTopUp =>
      !isInFreeTrial && walletBalance <= platformSettings.minActiveBalance;

  bool get canAcceptOrders =>
      (restaurant?.isOpen ?? false) &&
      !isBanned &&
      (isInFreeTrial || walletBalance > 0);

  bool canCoverOrder(OrderModel order) =>
      restaurant?.canCoverOrderCommission(
        order.subtotal - order.discountAmount,
        commissionPercent: platformSettings.commissionPercent,
      ) ??
      false;

  double commissionForOrder(OrderModel order) {
    final base = (order.subtotal - order.discountAmount).clamp(0, double.infinity);
    return double.parse(
      (base * platformSettings.commissionPercent / 100.0).toStringAsFixed(2),
    );
  }

  int get pendingTopUpsCount =>
      topUpRequests.where((r) => r.status == TopUpStatus.pending).length;

  /// Plays the custom restaurant order chime (assets/order_alert.wav) + haptic feedback.
  Future<void> playOrderAlertSound() async {
    try {
      await HapticFeedback.heavyImpact();
      _alertPlayer ??= AudioPlayer();
      await _alertPlayer!.stop();
      await _alertPlayer!.play(AssetSource('order_alert.wav'));
    } catch (_) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }

  void _syncPendingReminderTimer() {
    final pending = pendingOrdersCount;
    if (pending > _lastPendingCount && pending > 0) {
      playOrderAlertSound();
    }
    _lastPendingCount = pending;

    if (pending > 0) {
      _reminderTimer ??= Timer.periodic(
        const Duration(seconds: 25),
        (_) {
          if (pendingOrdersCount > 0) {
            playOrderAlertSound();
          } else {
            _reminderTimer?.cancel();
            _reminderTimer = null;
          }
        },
      );
    } else {
      _reminderTimer?.cancel();
      _reminderTimer = null;
    }
  }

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
        categories = await _backend
            .getCategories()
            .timeout(const Duration(seconds: 4));
      } catch (_) {
        final cached = await OfflineCacheService.loadCatalog();
        if (cached != null && cached.categories.isNotEmpty) {
          categories = cached.categories;
        }
      }
      if (user != null) {
        try {
          await loadPartnerData().timeout(const Duration(seconds: 6));
        } catch (_) {
          await _applyCachedPartnerData();
        }
        _bindStreams();
      }
      return user != null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _savePartnerCache() async {
    if (user == null) return;
    await OfflineCacheService.savePartnerData(
      userId: user!.id,
      categories: categories,
      restaurant: restaurant,
      meals: meals,
      orders: orders,
    );
    await OfflineCacheService.saveProfile(user!);
  }

  Future<void> _applyCachedPartnerData() async {
    if (user == null) return;
    final cached = await OfflineCacheService.loadPartnerData(user!.id);
    if (cached == null) return;
    if (cached.categories.isNotEmpty) categories = cached.categories;
    if (cached.restaurant != null) restaurant = cached.restaurant;
    meals = cached.meals;
    orders = cached.orders;
    _reminderTimer?.cancel();
    _reminderTimer = null;
    notifyListeners();
  }

  Future<void> loadPartnerData() async {
    if (user == null) return;
    try {
      categories = await _backend
          .getCategories()
          .timeout(const Duration(seconds: 4));
      restaurant = await _backend
          .getMyRestaurant(user!.id)
          .timeout(const Duration(seconds: 4));
      if (restaurant != null) {
        final results = await Future.wait([
          _backend.getMeals(restaurantId: restaurant!.id),
          _backend.getOrdersForRestaurant(restaurant!.id),
          _backend.getReviews(
              targetType: 'restaurant', targetId: restaurant!.id),
        ]).timeout(const Duration(seconds: 6));
        meals = results[0] as List<Meal>;
        orders = results[1] as List<OrderModel>;
        reviews = results[2] as List<ReviewModel>;
        await refreshWallet();
        _syncPendingReminderTimer();
        await _savePartnerCache();
      }
    } catch (_) {
      await _applyCachedPartnerData();
    }
    notifyListeners();
  }

  Future<void> refreshWallet() async {
    try {
      platformSettings = await _backend.getPlatformSettings();
    } catch (_) {
      platformSettings = const PlatformSettings();
    }
    if (restaurant != null) {
      try {
        final res = await Future.wait([
          _backend.getTopUpRequests(restaurant!.id),
          _backend.getWalletTransactions(restaurant!.id),
        ]);
        topUpRequests = res[0] as List<WalletTopUpRequest>;
        walletTransactions = res[1] as List<WalletTransaction>;
      } catch (_) {
        // Keep existing wallet state if v5 migration is not applied yet.
      }
      if (user != null) {
        try {
          referrals = await _backend.getMyReferrals(user!.id);
        } catch (_) {}
        try {
          final fresh = await _backend.getMyRestaurant(user!.id);
          if (fresh != null) restaurant = fresh;
        } catch (_) {}
      }
    }
    notifyListeners();
  }

  void _bindStreams() {
    _ordersSub?.cancel();
    _mealsSub?.cancel();
    _restSub?.cancel();
    _ordersSub = _backend.watchOrders().listen((_) {
      refreshOrders();
      refreshWallet();
    }, onError: (_) {});
    _mealsSub = _backend.watchMeals().listen((all) {
      if (restaurant != null) {
        meals = all.where((m) => m.restaurantId == restaurant!.id).toList();
        notifyListeners();
      }
    }, onError: (_) {});
    _restSub = _backend.watchRestaurants().listen((all) {
      if (restaurant != null) {
        for (final r in all) {
          if (r.id == restaurant!.id) {
            restaurant = r;
            notifyListeners();
            break;
          }
        }
      }
    }, onError: (_) {});
  }

  Future<void> refreshOrders() async {
    if (restaurant == null) return;
    try {
      orders = await _backend
          .getOrdersForRestaurant(restaurant!.id)
          .timeout(const Duration(seconds: 6));
      _syncPendingReminderTimer();
      await _savePartnerCache();
    } catch (_) {
      if (user != null) {
        final cached = await OfflineCacheService.loadPartnerData(user!.id);
        if (cached != null && cached.orders.isNotEmpty) {
          orders = cached.orders;
        }
      }
    }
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
      await OfflineCacheService.saveProfile(user!);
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
    String? businessType,
    String? referralCode,
    double? restaurantLat,
    double? restaurantLng,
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
        businessType: businessType,
        referralCode: referralCode,
        restaurantLat: restaurantLat,
        restaurantLng: restaurantLng,
      );
      await OfflineCacheService.saveProfile(user!);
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
    _restSub?.cancel();
    final oldUserId = user?.id;
    await _backend.signOut();
    user = null;
    restaurant = null;
    meals = [];
    orders = [];
    reviews = [];
    topUpRequests = [];
    walletTransactions = [];
    await OfflineCacheService.clearProfile();
    if (oldUserId != null) {
      await OfflineCacheService.clearPartnerData(oldUserId);
    }
    notifyListeners();
  }

  Future<void> saveRestaurant(Restaurant updated) async {
    restaurant = await _backend.saveRestaurant(updated);
    await _savePartnerCache();
    notifyListeners();
  }

  Future<void> toggleOpen(bool isOpen) async {
    if (restaurant == null) return;
    await saveRestaurant(restaurant!.copyWith(isOpen: isOpen));
  }

  Future<String?> uploadMealImage(Uint8List bytes, String fileName) {
    return _backend.uploadMealImage(bytes, fileName);
  }

  Future<String?> uploadTopUpReceipt(Uint8List bytes, String fileName) {
    return _backend.uploadTopUpReceipt(bytes, fileName);
  }

  Future<WalletTopUpRequest> submitTopUpRequest({
    required String bankName,
    required double amount,
    String transferReference = '',
    String? receiptUrl,
    String notes = '',
  }) async {
    if (restaurant == null) {
      throw StateError(AppStrings.tr('يرجى إعداد بيانات المطعم أولاً.'));
    }
    final req = await _backend.submitTopUpRequest(
      restaurantId: restaurant!.id,
      bankName: bankName,
      amount: amount,
      transferReference: transferReference,
      receiptUrl: receiptUrl,
      notes: notes,
    );
    await refreshWallet();
    return req;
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
    await _savePartnerCache();
    notifyListeners();
  }

  Future<void> toggleMealAvailability(Meal meal, bool available) async {
    await saveMeal(meal.copyWith(isAvailable: available), isNew: false);
  }

  Future<void> deleteMeal(String mealId) async {
    await _backend.deleteMeal(mealId);
    meals.removeWhere((m) => m.id == mealId);
    await _savePartnerCache();
    notifyListeners();
  }

  Future<void> updateOrderStatus(String orderId, OrderStatus status) async {
    await _backend.updateOrderStatus(orderId: orderId, status: status);
    await refreshOrders();
  }

  Future<void> cancelOrder(String orderId, String reason) async {
    await _backend.cancelOrder(
      orderId: orderId,
      role: UserRole.restaurant,
      reason: reason,
    );
    await refreshOrders();
    await refreshWallet();
  }

  @override
  void dispose() {
    ServiceLocator.connectivity.removeListener(_onConnectivityChanged);
    _ordersSub?.cancel();
    _mealsSub?.cancel();
    _restSub?.cancel();
    _reminderTimer?.cancel();
    _alertPlayer?.dispose();
    super.dispose();
  }
}
