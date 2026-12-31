import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_notification.dart';
import '../models/meal.dart';
import '../models/meal_category.dart';
import '../models/order_item.dart';
import '../models/order_model.dart';
import '../models/restaurant.dart';
import '../models/user_profile.dart';

class OfflineCatalog {
  const OfflineCatalog({
    required this.categories,
    required this.restaurants,
    required this.meals,
  });

  final List<MealCategory> categories;
  final List<Restaurant> restaurants;
  final List<Meal> meals;
}

class OfflineCustomerData {
  const OfflineCustomerData({
    required this.customerOrders,
    required this.availableOrders,
    required this.driverOrders,
    required this.notifications,
    required this.favoriteRestaurantIds,
    required this.favoriteMealIds,
  });

  final List<OrderModel> customerOrders;
  final List<OrderModel> availableOrders;
  final List<OrderModel> driverOrders;
  final List<AppNotification> notifications;
  final Set<String> favoriteRestaurantIds;
  final Set<String> favoriteMealIds;
}

class OfflinePartnerData {
  const OfflinePartnerData({
    required this.categories,
    required this.restaurant,
    required this.meals,
    required this.orders,
  });

  final List<MealCategory> categories;
  final Restaurant? restaurant;
  final List<Meal> meals;
  final List<OrderModel> orders;
}

/// Local cache that keeps YALLA EAT usable when the phone has no real
/// Internet (for example while on a Moroccan "*6" social-media-only pass).
class OfflineCacheService {
  OfflineCacheService._();

  static const String _prefix = 'yalla_offline_v1_';
  static const String _catalogKey = '${_prefix}catalog';
  static const String _profileKey = '${_prefix}profile';

  static Future<SharedPreferences> get _prefs =>
      SharedPreferences.getInstance();

  // ==================== SERIALIZERS ====================

  static Map<String, dynamic> _categoryToJson(MealCategory c) => {
        'id': c.id,
        'name': c.name,
        'icon_name': c.iconName,
        'sort_order': c.sortOrder,
      };

  static Map<String, dynamic> _mealToJson(Meal m) => {
        ...m.toJson(),
        'id': m.id,
        'rating_avg': m.ratingAvg,
        'rating_count': m.ratingCount,
        if (m.createdAt != null) 'created_at': m.createdAt!.toIso8601String(),
      };

  static Map<String, dynamic> _orderToJson(OrderModel o) => {
        'id': o.id,
        'order_number': o.orderNumber,
        'customer_id': o.customerId,
        'restaurant_id': o.restaurantId,
        'driver_id': o.driverId,
        'status': o.status.dbValue,
        'delivery_address': o.deliveryAddress,
        'delivery_lat': o.deliveryLat,
        'delivery_lng': o.deliveryLng,
        'customer_phone': o.customerPhone,
        'notes': o.notes,
        'subtotal': o.subtotal,
        'delivery_fee': o.deliveryFee,
        'discount_amount': o.discountAmount,
        'total': o.total,
        'payment_method': o.paymentMethod,
        'confirmed_by_role': o.confirmedByRole?.value,
        if (o.confirmedAt != null)
          'confirmed_at': o.confirmedAt!.toIso8601String(),
        'customer_confirmed_delivery': o.customerConfirmedDelivery,
        'driver_confirmed_delivery': o.driverConfirmedDelivery,
        'delivery_otp': o.deliveryOtp,
        if (o.autoConfirmAt != null)
          'auto_confirm_at': o.autoConfirmAt!.toIso8601String(),
        'is_disputed': o.isDisputed,
        'dispute_reason': o.disputeReason,
        'is_ramadan_preorder': o.isRamadanPreorder,
        'preorder_slot': o.preorderSlot,
        'cancelled_by_role': o.cancelledByRole,
        'cancellation_reason': o.cancellationReason,
        if (o.cancelledAt != null)
          'cancelled_at': o.cancelledAt!.toIso8601String(),
        'customer_rated': o.customerRated,
        'created_at': o.createdAt.toIso8601String(),
        'items': o.items
            .map((i) => {
                  'id': i.id,
                  'order_id': i.orderId,
                  'meal_id': i.mealId,
                  'meal_name': i.mealName,
                  'unit_price': i.unitPrice,
                  'quantity': i.quantity,
                  'line_total': i.lineTotal,
                })
            .toList(),
        'restaurant_name': o.restaurantName,
        'restaurant_phone': o.restaurantPhone,
        'restaurant_address': o.restaurantAddress,
        'restaurant_lat': o.restaurantLat,
        'restaurant_lng': o.restaurantLng,
        'customer_name': o.customerName,
        'driver_name': o.driverName,
        'driver_phone': o.driverPhone,
      };

  static OrderModel _orderFromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((e) => OrderItem.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <OrderItem>[];
    return OrderModel.fromJson(
      Map<String, dynamic>.from(json),
      items: items,
      restaurantName: json['restaurant_name'] as String?,
      restaurantPhone: json['restaurant_phone'] as String?,
      restaurantAddress: json['restaurant_address'] as String?,
      restaurantLat: (json['restaurant_lat'] as num?)?.toDouble(),
      restaurantLng: (json['restaurant_lng'] as num?)?.toDouble(),
      customerName: json['customer_name'] as String?,
      driverName: json['driver_name'] as String?,
      driverPhone: json['driver_phone'] as String?,
    );
  }

  static Map<String, dynamic> _notificationToJson(AppNotification n) => {
        'id': n.id,
        'user_id': n.userId,
        'title': n.title,
        'body': n.body,
        'order_id': n.orderId,
        'is_read': n.isRead,
        'created_at': n.createdAt.toIso8601String(),
      };

  static List<Map<String, dynamic>> _encodeOrders(List<OrderModel> orders) =>
      orders.map(_orderToJson).toList();

  static List<OrderModel> _decodeOrders(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => _orderFromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static List<Map<String, dynamic>> _encodeCategories(
          List<MealCategory> categories) =>
      categories.map(_categoryToJson).toList();

  static List<MealCategory> _decodeCategories(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => MealCategory.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static List<Map<String, dynamic>> _encodeMeals(List<Meal> meals) =>
      meals.map(_mealToJson).toList();

  static List<Meal> _decodeMeals(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Meal.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  // ==================== CATALOG ====================

  static Future<void> saveCatalog({
    required List<MealCategory> categories,
    required List<Restaurant> restaurants,
    required List<Meal> meals,
  }) async {
    try {
      final prefs = await _prefs;
      await prefs.setString(
        _catalogKey,
        jsonEncode({
          'saved_at': DateTime.now().toIso8601String(),
          'categories': _encodeCategories(categories),
          'restaurants': restaurants.map((r) => r.toJson()).toList(),
          'meals': _encodeMeals(meals),
        }),
      );
    } catch (_) {}
  }

  static Future<OfflineCatalog?> loadCatalog() async {
    try {
      final prefs = await _prefs;
      final raw = prefs.getString(_catalogKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      final rawRestaurants = map['restaurants'];
      final restaurants = rawRestaurants is List
          ? rawRestaurants
              .whereType<Map>()
              .map((e) => Restaurant.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : <Restaurant>[];
      return OfflineCatalog(
        categories: _decodeCategories(map['categories']),
        restaurants: restaurants,
        meals: _decodeMeals(map['meals']),
      );
    } catch (_) {
      return null;
    }
  }

  // ==================== PROFILE ====================

  static Future<void> saveProfile(UserProfile user) async {
    try {
      final prefs = await _prefs;
      await prefs.setString(_profileKey, jsonEncode(user.toJson()));
    } catch (_) {}
  }

  static Future<UserProfile?> loadProfile() async {
    try {
      final prefs = await _prefs;
      final raw = prefs.getString(_profileKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return UserProfile.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearProfile() async {
    try {
      final prefs = await _prefs;
      await prefs.remove(_profileKey);
    } catch (_) {}
  }

  // ==================== CUSTOMER DATA ====================

  static String _customerKey(String userId) =>
      '${_prefix}customer_$userId';

  static Future<void> saveCustomerData({
    required String userId,
    required List<OrderModel> customerOrders,
    required List<OrderModel> availableOrders,
    required List<OrderModel> driverOrders,
    required List<AppNotification> notifications,
    required Set<String> favoriteRestaurantIds,
    required Set<String> favoriteMealIds,
  }) async {
    try {
      final prefs = await _prefs;
      await prefs.setString(
        _customerKey(userId),
        jsonEncode({
          'saved_at': DateTime.now().toIso8601String(),
          'customer_orders': _encodeOrders(customerOrders),
          'available_orders': _encodeOrders(availableOrders),
          'driver_orders': _encodeOrders(driverOrders),
          'notifications':
              notifications.map(_notificationToJson).toList(),
          'favorite_restaurant_ids': favoriteRestaurantIds.toList(),
          'favorite_meal_ids': favoriteMealIds.toList(),
        }),
      );
    } catch (_) {}
  }

  static Future<OfflineCustomerData?> loadCustomerData(String userId) async {
    try {
      final prefs = await _prefs;
      final raw = prefs.getString(_customerKey(userId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      final rawNotifs = map['notifications'];
      final notifications = rawNotifs is List
          ? rawNotifs
              .whereType<Map>()
              .map((e) => AppNotification.fromJson(
                  Map<String, dynamic>.from(e)))
              .toList()
          : <AppNotification>[];
      final favoriteRestaurants = <String>{};
      if (map['favorite_restaurant_ids'] is List) {
        favoriteRestaurants.addAll(
          (map['favorite_restaurant_ids'] as List)
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty),
        );
      }
      final favoriteMeals = <String>{};
      if (map['favorite_meal_ids'] is List) {
        favoriteMeals.addAll(
          (map['favorite_meal_ids'] as List)
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty),
        );
      }
      return OfflineCustomerData(
        customerOrders: _decodeOrders(map['customer_orders']),
        availableOrders: _decodeOrders(map['available_orders']),
        driverOrders: _decodeOrders(map['driver_orders']),
        notifications: notifications,
        favoriteRestaurantIds: favoriteRestaurants,
        favoriteMealIds: favoriteMeals,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearCustomerData(String userId) async {
    try {
      final prefs = await _prefs;
      await prefs.remove(_customerKey(userId));
    } catch (_) {}
  }

  // ==================== PARTNER DATA ====================

  static String _partnerKey(String userId) => '${_prefix}partner_$userId';

  static Future<void> savePartnerData({
    required String userId,
    required List<MealCategory> categories,
    required Restaurant? restaurant,
    required List<Meal> meals,
    required List<OrderModel> orders,
  }) async {
    try {
      final prefs = await _prefs;
      await prefs.setString(
        _partnerKey(userId),
        jsonEncode({
          'saved_at': DateTime.now().toIso8601String(),
          'categories': _encodeCategories(categories),
          'restaurant': restaurant?.toJson(),
          'meals': _encodeMeals(meals),
          'orders': _encodeOrders(orders),
        }),
      );
    } catch (_) {}
  }

  static Future<OfflinePartnerData?> loadPartnerData(String userId) async {
    try {
      final prefs = await _prefs;
      final raw = prefs.getString(_partnerKey(userId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      final rawRestaurant = map['restaurant'];
      final restaurant = rawRestaurant is Map
          ? Restaurant.fromJson(Map<String, dynamic>.from(rawRestaurant))
          : null;
      return OfflinePartnerData(
        categories: _decodeCategories(map['categories']),
        restaurant: restaurant,
        meals: _decodeMeals(map['meals']),
        orders: _decodeOrders(map['orders']),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearPartnerData(String userId) async {
    try {
      final prefs = await _prefs;
      await prefs.remove(_partnerKey(userId));
    } catch (_) {}
  }
}
