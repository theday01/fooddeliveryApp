import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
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
        user = await _backend.restoreSession();
      } catch (_) {
        user = null;
      }
      try {
        categories = await _backend.getCategories();
      } catch (_) {}
      if (user != null) {
        try {
          await loadPartnerData();
        } catch (_) {}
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
        _backend.getReviews(targetType: 'restaurant', targetId: restaurant!.id),
      ]);
      meals = results[0] as List<Meal>;
      orders = results[1] as List<OrderModel>;
      reviews = results[2] as List<ReviewModel>;
      await refreshWallet();
      _syncPendingReminderTimer();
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
    });
    _mealsSub = _backend.watchMeals().listen((all) {
      if (restaurant != null) {
        meals = all.where((m) => m.restaurantId == restaurant!.id).toList();
        notifyListeners();
      }
    });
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
    });
  }

  Future<void> refreshOrders() async {
    if (restaurant == null) return;
    orders = await _backend.getOrdersForRestaurant(restaurant!.id);
    _syncPendingReminderTimer();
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
    await _backend.signOut();
    user = null;
    restaurant = null;
    meals = [];
    orders = [];
    reviews = [];
    topUpRequests = [];
    walletTransactions = [];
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
    _ordersSub?.cancel();
    _mealsSub?.cancel();
    _restSub?.cancel();
    _reminderTimer?.cancel();
    _alertPlayer?.dispose();
    super.dispose();
  }
}
