import 'dart:typed_data';

import '../models/app_notification.dart';
import '../models/coupon.dart';
import '../models/driver_location.dart';
import '../models/meal.dart';
import '../models/meal_category.dart';
import '../models/order_model.dart';
import '../models/restaurant.dart';
import '../models/review_model.dart';
import '../models/user_profile.dart';
import '../models/cart_item.dart';

abstract class BackendService {
  bool get isDemoMode;

  UserProfile? get currentUser;

  /// Auth
  Future<UserProfile?> restoreSession();
  Future<UserProfile> signIn({
    required String identifier, // email or phone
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
  });
  Future<void> signOut();
  Future<UserProfile> updateProfile({
    String? fullName,
    String? phone,
    UserRole? role,
    bool? isDriverOnline,
  });

  /// Catalog
  Future<List<MealCategory>> getCategories();
  Future<List<Restaurant>> getRestaurants();
  Future<List<Meal>> getMeals({String? restaurantId});
  Stream<List<Meal>> watchMeals();
  Stream<List<Restaurant>> watchRestaurants();

  /// Coupons
  Future<List<Coupon>> getCoupons({String? restaurantId});
  Future<Coupon?> validateCoupon({
    required String code,
    required String restaurantId,
    required double subtotal,
  });
  Future<Coupon> createCoupon({
    required String restaurantId,
    required String code,
    required int discountPercent,
    required double minOrderAmount,
  });
  Future<void> toggleCoupon(String couponId, bool isActive);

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
    Coupon? coupon,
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

  /// Shared Delivery Confirmation: either Customer OR Driver can finalize delivery.
  Future<OrderModel> confirmDelivery({
    required String orderId,
    required UserRole confirmedBy,
  });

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

  /// Reviews
  Future<List<ReviewModel>> getReviews({
    required String targetType,
    required String targetId,
  });
  Future<void> submitReview({
    String? orderId,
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
}
