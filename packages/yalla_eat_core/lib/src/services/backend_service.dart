import 'dart:typed_data';

import '../models/app_notification.dart';
import '../models/cart_item.dart';
import '../models/driver_finance.dart';
import '../models/driver_location.dart';
import '../models/meal.dart';
import '../models/meal_category.dart';
import '../models/order_model.dart';
import '../models/platform_settings.dart';
import '../models/referral_model.dart';
import '../models/restaurant.dart';
import '../models/review_model.dart';
import '../models/user_profile.dart';
import '../models/wallet_models.dart';

abstract class BackendService {
  bool get isDemoMode;

  UserProfile? get currentUser;

  /// Auth
  Future<UserProfile?> restoreSession();
  Future<UserProfile> signIn({
    required String identifier,
    required String password,
    UserRole? preferredRole,
  });
  Future<UserProfile> signUp({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    required UserRole role,
    String? restaurantName,
    String? restaurantAddress,
    String? businessType,
    String? referralCode,
    double? restaurantLat,
    double? restaurantLng,
  });
  Future<void> signOut();
  Future<UserProfile> updateProfile({
    String? fullName,
    String? phone,
    UserRole? role,
    bool? isDriverOnline,
    String? defaultAddress,
    double? defaultLat,
    double? defaultLng,
  });

  /// Catalog
  Future<List<MealCategory>> getCategories();
  Future<List<Restaurant>> getRestaurants();
  Future<List<Meal>> getMeals({String? restaurantId});
  Stream<List<Meal>> watchMeals();
  Stream<List<Restaurant>> watchRestaurants();

  /// Restaurant Owner Operations
  Future<Restaurant?> getMyRestaurant(String ownerId);
  Future<Restaurant> saveRestaurant(Restaurant restaurant);
  Future<String?> uploadMealImage(Uint8List bytes, String fileName);
  Future<Meal> addMeal(Meal meal);
  Future<Meal> updateMeal(Meal meal);
  Future<void> deleteMeal(String mealId);

  /// Orders
  Future<OrderModel> createOrder({
    required Restaurant restaurant,
    required List<CartItem> items,
    required String deliveryAddress,
    required double deliveryLat,
    required double deliveryLng,
    required String customerPhone,
    String notes = '',
    bool isRamadanPreorder = false,
    String preorderSlot = '',
  });
  Future<List<OrderModel>> getOrdersForCustomer(String customerId);
  Future<List<OrderModel>> getOrdersForRestaurant(String restaurantId);
  Future<List<OrderModel>> getAvailableOrdersForDriver();
  Future<List<OrderModel>> getOrdersForDriver(String driverId);
  Future<OrderModel?> getOrderById(String orderId);
  Stream<List<OrderModel>> watchOrders();

  Future<OrderModel> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
  });
  Future<OrderModel> acceptOrderAsDriver({
    required String orderId,
    required String driverId,
  });

  /// Dual Delivery Confirmation: BOTH Customer AND Driver must confirm delivery
  /// before the order becomes 'delivered' and the 15% commission is deducted.
  Future<OrderModel> confirmDelivery({
    required String orderId,
    required UserRole confirmedBy,
  });

  /// Cancel an order with a required reason (enforces rolling 30-day 5-cancel limit for restaurants).
  Future<OrderModel> cancelOrder({
    required String orderId,
    required UserRole role,
    required String reason,
  });

  /// Verify the 4-digit delivery OTP given by the customer to the driver (instant close + commission).
  Future<OrderModel> verifyDeliveryOtp({
    required String orderId,
    required String otp,
  });

  /// Customer disputes a driver-marked delivery (pauses 24h auto-confirmation and creates a report).
  Future<OrderModel> disputeDelivery({
    required String orderId,
    required String reason,
  });

  /// Regenerates the delivery OTP when the customer lost it / phone is off.
  Future<OrderModel> regenerateDeliveryOtp(String orderId);

  /// Driver earnings, payouts (min 200 MAD) and rating summary
  Future<DriverFinance> getDriverFinance();
  Future<DriverPayout> requestDriverPayout();
  Future<List<DriverPayout>> getDriverPayouts();

  /// Live Driver Tracking
  Future<void> updateDriverLocation({
    required String driverId,
    String? orderId,
    required double latitude,
    required double longitude,
    double heading = 0,
  });
  Stream<DriverLocation?> watchDriverLocation(String driverId);
  Future<DriverLocation?> getDriverLocation(String driverId);

  /// Verified Anti-Fake Reviews (strictly tied to a delivered order)
  Future<List<ReviewModel>> getReviews({
    required String targetType,
    required String targetId,
  });
  Future<void> submitReview({
    required String orderId,
    required String targetType,
    required String targetId,
    required int rating,
    String comment = '',
  });
  Future<void> markOrderRated(String orderId);

  /// Notifications
  Future<List<AppNotification>> getNotifications(String userId);
  Stream<List<AppNotification>> watchNotifications(String userId);
  Future<void> markNotificationRead(String notificationId);
  Future<void> markAllNotificationsRead(String userId);

  /// Reports (user can report any issue in the app directly to developer)
  Future<void> submitReport({
    required String category,
    required String subject,
    required String description,
    String contactPhone = '',
  });

  /// Platform Settings (commission %, balance threshold, Moroccan bank transfer info)
  Future<PlatformSettings> getPlatformSettings();

  /// Customer Favorites (stores & meals)
  Future<({Set<String> restaurantIds, Set<String> mealIds})> getFavorites(
    String userId,
  );
  Future<bool> toggleFavorite({
    required String targetType,
    required String targetId,
  });

  /// Restaurant Wallet & Manual Moroccan Bank Transfer Top-Ups
  Future<String?> uploadTopUpReceipt(Uint8List bytes, String fileName);
  Future<WalletTopUpRequest> submitTopUpRequest({
    required String restaurantId,
    required String bankName,
    required double amount,
    String transferReference = '',
    String? receiptUrl,
    String notes = '',
  });
  Future<List<WalletTopUpRequest>> getTopUpRequests(String restaurantId);
  Future<List<WalletTransaction>> getWalletTransactions(String restaurantId);

  /// Referrals ("دعوة صديق" — reward granted strictly after invited store completes first delivered sale)
  Future<List<ReferralRecord>> getMyReferrals(String userId);
}
