import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import '../models/app_notification.dart';
import '../models/cart_item.dart';
import '../models/driver_finance.dart';
import '../models/driver_location.dart';
import '../models/meal.dart';
import '../models/meal_category.dart';
import '../models/order_item.dart';
import '../models/order_model.dart';
import '../models/platform_settings.dart';
import '../models/referral_model.dart';
import '../models/restaurant.dart';
import '../models/review_model.dart';
import '../models/user_profile.dart';
import '../models/wallet_models.dart';
import 'backend_service.dart';
import 'image_compressor.dart';
import 'locale_controller.dart';

class SupabaseBackendService implements BackendService {
  SupabaseBackendService(this._client);

  final SupabaseClient _client;
  UserProfile? _currentUser;

  @override
  bool get isDemoMode => false;

  @override
  UserProfile? get currentUser => _currentUser;

  String _phoneToSyntheticEmail(String input) {
    final digits = input.replaceAll(RegExp(r'[^0-9+]'), '');
    return '${digits.replaceAll('+', '')}@phone.yallaeat.app';
  }

  String _normalizeIdentifier(String identifier) {
    final trimmed = identifier.trim();
    return trimmed.contains('@') ? trimmed : _phoneToSyntheticEmail(trimmed);
  }

  @override
  Future<UserProfile?> restoreSession() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final data = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (data == null) return null;
    _currentUser = UserProfile.fromJson(data);
    return _currentUser;
  }

  @override
  Future<UserProfile> signIn({
    required String identifier,
    required String password,
    UserRole? preferredRole,
  }) async {
    final email = _normalizeIdentifier(identifier);
    final res = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = res.user;
    if (user == null) throw AuthException(AppStrings.tr('فشل تسجيل الدخول'));
    final data = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .single();
    _currentUser = UserProfile.fromJson(data);
    return _currentUser!;
  }

  @override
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
  }) async {
    final resolvedEmail =
        email.trim().isNotEmpty ? email.trim() : _phoneToSyntheticEmail(phone);
    final res = await _client.auth.signUp(
      email: resolvedEmail,
      password: password,
    );
    final user = res.user;
    if (user == null) throw AuthException(AppStrings.tr('فشل إنشاء الحساب'));

    final profilePayload = {
      'id': user.id,
      'full_name': fullName.trim(),
      'phone': phone.trim(),
      'email': resolvedEmail,
      'role': role.value,
      'is_driver_online': role == UserRole.driver,
    };
    await _client.from('profiles').upsert(profilePayload);

    if (role == UserRole.restaurant &&
        restaurantName != null &&
        restaurantName.trim().isNotEmpty) {
      final createdRest = await _client
          .from('restaurants')
          .insert({
            'owner_id': user.id,
            'name': restaurantName.trim(),
            'phone': phone.trim(),
            'address': (restaurantAddress ?? AppStrings.tr('الدار البيضاء')).trim(),
            'business_type': (businessType ?? AppStrings.tr('مطعم (Restaurant)')).trim(),
            'latitude': restaurantLat ?? 33.5731,
            'longitude': restaurantLng ?? -7.5898,
            'rating_avg': 0.0,
            'rating_count': 0,
          })
          .select('id')
          .single();

      if (referralCode != null && referralCode.trim().isNotEmpty) {
        try {
          await _client.rpc(
            'register_restaurant_referral',
            params: {
              'p_restaurant_id': createdRest['id'] as String,
              'p_referral_code': referralCode.trim(),
            },
          );
        } catch (_) {
          // Non-fatal if referral code is invalid or v10 isn't applied yet.
        }
      }
    }

    final savedProfile = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    _currentUser = UserProfile.fromJson(savedProfile ?? profilePayload);
    return _currentUser!;
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
    _currentUser = null;
  }

  @override
  Future<UserProfile> updateProfile({
    String? fullName,
    String? phone,
    UserRole? role,
    bool? isDriverOnline,
    String? defaultAddress,
    double? defaultLat,
    double? defaultLng,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw AuthException(AppStrings.tr('يرجى تسجيل الدخول'));
    final updates = <String, dynamic>{};
    if (fullName != null) updates['full_name'] = fullName;
    if (phone != null) updates['phone'] = phone;
    if (role != null) updates['role'] = role.value;
    if (isDriverOnline != null) updates['is_driver_online'] = isDriverOnline;
    if (defaultAddress != null) updates['default_address'] = defaultAddress;
    if (defaultLat != null) updates['default_lat'] = defaultLat;
    if (defaultLng != null) updates['default_lng'] = defaultLng;

    final data = await _client
        .from('profiles')
        .update(updates)
        .eq('id', user.id)
        .select()
        .single();
    _currentUser = UserProfile.fromJson(data);
    return _currentUser!;
  }

  @override
  Future<List<MealCategory>> getCategories() async {
    final rows = await _client
        .from('meal_categories')
        .select()
        .order('sort_order', ascending: true);
    return rows.map<MealCategory>((e) => MealCategory.fromJson(e)).toList();
  }

  @override
  Future<List<Restaurant>> getRestaurants() async {
    final rows = await _client
        .from('restaurants')
        .select()
        .order('created_at', ascending: false);
    return rows.map<Restaurant>((e) => Restaurant.fromJson(e)).toList();
  }

  @override
  Future<List<Meal>> getMeals({String? restaurantId}) async {
    final rows = restaurantId != null
        ? await _client
            .from('meals')
            .select()
            .eq('restaurant_id', restaurantId)
            .order('created_at', ascending: false)
        : await _client
            .from('meals')
            .select()
            .order('created_at', ascending: false);
    return rows.map<Meal>((e) => Meal.fromJson(e)).toList();
  }

  @override
  Stream<List<Meal>> watchMeals() {
    return _client
        .from('meals')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map(Meal.fromJson).toList());
  }

  @override
  Stream<List<Restaurant>> watchRestaurants() {
    return _client
        .from('restaurants')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((rows) => rows.map(Restaurant.fromJson).toList());
  }

  @override
  Future<Restaurant?> getMyRestaurant(String ownerId) async {
    final row = await _client
        .from('restaurants')
        .select()
        .eq('owner_id', ownerId)
        .limit(1)
        .maybeSingle();
    if (row == null) return null;
    return Restaurant.fromJson(row);
  }

  @override
  Future<Restaurant> saveRestaurant(Restaurant restaurant) async {
    final fee = restaurant.deliveryFee < AppConfig.minDeliveryFee
        ? AppConfig.minDeliveryFee
        : restaurant.deliveryFee;
    final updatePayload = <String, dynamic>{
      'name': restaurant.name,
      'description': restaurant.description,
      'phone': restaurant.phone,
      'address': restaurant.address,
      'business_type': restaurant.businessType,
      'latitude': restaurant.latitude,
      'longitude': restaurant.longitude,
      'image_url': restaurant.imageUrl,
      'cover_url': restaurant.coverUrl,
      'search_keywords': restaurant.searchKeywords,
      'is_open': restaurant.isOpen,
      'delivery_fee': fee,
      'avg_prep_minutes': restaurant.avgPrepMinutes,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (restaurant.id.isEmpty) {
      final row = await _client
          .from('restaurants')
          .insert({
            'owner_id': restaurant.ownerId,
            ...updatePayload,
          })
          .select()
          .single();
      return Restaurant.fromJson(row);
    }
    // IMPORTANT: Never include 'owner_id' or sensitive wallet/ban columns in UPDATE
    // because column-level UPDATE privileges intentionally exclude them.
    final row = await _client
        .from('restaurants')
        .update(updatePayload)
        .eq('id', restaurant.id)
        .select()
        .single();
    return Restaurant.fromJson(row);
  }

  @override
  Future<String?> uploadMealImage(Uint8List bytes, String fileName) async {
    final lower = fileName.toLowerCase();
    final compressed = lower.contains('logo')
        ? ImageCompressor.compressLogo(bytes)
        : (lower.contains('cover')
            ? ImageCompressor.compressCover(bytes)
            : ImageCompressor.compressMealPhoto(bytes));
    final cleanName =
        fileName.replaceAll(RegExp(r'\.[^.]+$'), '.jpg').replaceAll(' ', '_');
    final path = 'meals/${DateTime.now().millisecondsSinceEpoch}_$cleanName';
    await _client.storage.from('meal-images').uploadBinary(
          path,
          compressed.bytes,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
            cacheControl: '31536000',
          ),
        );
    return _client.storage.from('meal-images').getPublicUrl(path);
  }

  @override
  Future<Meal> addMeal(Meal meal) async {
    final row = await _client
        .from('meals')
        .insert(meal.toJson())
        .select()
        .single();
    return Meal.fromJson(row);
  }

  @override
  Future<Meal> updateMeal(Meal meal) async {
    final row = await _client
        .from('meals')
        .update(meal.toJson())
        .eq('id', meal.id)
        .select()
        .single();
    return Meal.fromJson(row);
  }

  @override
  Future<void> deleteMeal(String mealId) async {
    await _client.from('meals').delete().eq('id', mealId);
  }

  Future<List<OrderModel>> _hydrateOrders(
      List<Map<String, dynamic>> rawOrders) async {
    if (rawOrders.isEmpty) return [];
    final orderIds = rawOrders.map((e) => e['id'] as String).toList();
    final restIds =
        rawOrders.map((e) => e['restaurant_id'] as String).toSet().toList();
    final profileIds = <String>{
      ...rawOrders.map((e) => e['customer_id'] as String),
      ...rawOrders.map((e) => e['driver_id'] as String?).whereType<String>(),
    }.toList();

    final itemsRows = await _client
        .from('order_items')
        .select()
        .inFilter('order_id', orderIds);
    final restRows = await _client
        .from('restaurants')
        .select('id, name, phone, address, latitude, longitude')
        .inFilter('id', restIds);
    final profileRows = profileIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await _client
            .from('profiles')
            .select('id, full_name, phone')
            .inFilter('id', profileIds);

    final itemsByOrder = <String, List<OrderItem>>{};
    for (final row in itemsRows) {
      final item = OrderItem.fromJson(row);
      itemsByOrder.putIfAbsent(item.orderId, () => []).add(item);
    }

    final restMap = {for (final r in restRows) r['id'] as String: r};
    final profMap = {for (final p in profileRows) p['id'] as String: p};

    return rawOrders.map((row) {
      final id = row['id'] as String;
      final rest = restMap[row['restaurant_id'] as String];
      final cust = profMap[row['customer_id'] as String];
      final drv =
          row['driver_id'] != null ? profMap[row['driver_id'] as String] : null;
      return OrderModel.fromJson(
        row,
        items: itemsByOrder[id] ?? const [],
        restaurantName: rest?['name'] as String?,
        restaurantPhone: rest?['phone'] as String?,
        restaurantAddress: rest?['address'] as String?,
        restaurantLat: (rest?['latitude'] as num?)?.toDouble(),
        restaurantLng: (rest?['longitude'] as num?)?.toDouble(),
        customerName: cust?['full_name'] as String?,
        driverName: drv?['full_name'] as String?,
        driverPhone: drv?['phone'] as String?,
      );
    }).toList();
  }

  @override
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
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw AuthException(AppStrings.tr('يرجى تسجيل الدخول'));

    // Verify live restaurant availability (open, not banned, and can cover this order's 15% commission).
    final freshRest = await _client
        .from('restaurants')
        .select('is_open, wallet_balance, trial_ends_at, is_banned')
        .eq('id', restaurant.id)
        .maybeSingle();
    if (freshRest == null) {
      throw StateError(AppConfig.unavailableRestaurantMessage);
    }
    final isOpen = (freshRest['is_open'] as bool?) ?? false;
    final isBanned = (freshRest['is_banned'] as bool?) ?? false;
    final balance = ((freshRest['wallet_balance'] as num?) ?? 0.0).toDouble();
    final trialEndsAt = freshRest['trial_ends_at'] != null
        ? DateTime.tryParse(freshRest['trial_ends_at'].toString())
        : null;
    final inTrial =
        trialEndsAt != null && trialEndsAt.isAfter(DateTime.now());
    if (!isOpen) {
      throw StateError(AppStrings.tr('عذراً، هذا المطعم مغلق حالياً ولا يستقبل الطلبات.'));
    }

    final subtotal = items.fold<double>(0, (sum, i) => sum + i.lineTotal);
    final effectiveFee = restaurant.deliveryFee < AppConfig.minDeliveryFee
        ? AppConfig.minDeliveryFee
        : restaurant.deliveryFee;
    final requiredComm = double.parse(
      (subtotal * AppConfig.defaultCommissionPercent / 100.0)
          .toStringAsFixed(2),
    );
    if (isBanned || (!inTrial && balance < requiredComm)) {
      throw StateError(AppConfig.unavailableRestaurantMessage);
    }

    // Reject sold-out meals with a clear reason before creating the order.
    final mealIds = items.map((i) => i.meal.id).toSet().toList();
    if (mealIds.isNotEmpty) {
      final mealRows = await _client
          .from('meals')
          .select('id, name, is_available')
          .inFilter('id', mealIds);
      final mealById = {
        for (final r in mealRows) r['id'] as String: r,
      };
      for (final i in items) {
        final row = mealById[i.meal.id];
        if (row == null || row['is_available'] == false) {
          final name = (row?['name'] as String?) ?? i.meal.name;
          throw StateError(
            AppStrings.tr(
              'عذراً، وجبة "{0}" نفدت ولم تعد متوفرة. احذفها من السلة وحاول مرة أخرى.',
              [name],
            ),
          );
        }
      }
    }

    final total = (subtotal + effectiveFee).clamp(0.0, 999999.0);

    final orderRow = await _client
        .from('orders')
        .insert({
          'customer_id': userId,
          'restaurant_id': restaurant.id,
          'status': OrderStatus.pending.dbValue,
          'delivery_address': deliveryAddress,
          'delivery_lat': deliveryLat,
          'delivery_lng': deliveryLng,
          'customer_phone': customerPhone,
          'notes': notes,
          'is_ramadan_preorder': isRamadanPreorder,
          'preorder_slot': preorderSlot,
          'subtotal': subtotal,
          'delivery_fee': effectiveFee,
          'discount_amount': 0,
          'total': total,
          'payment_method': 'cash_on_delivery',
        })
        .select()
        .single();

    final orderId = orderRow['id'] as String;
    final orderItemsPayload = items
        .map((i) => {
              'order_id': orderId,
              'meal_id': i.meal.id,
              'meal_name': i.meal.name,
              'unit_price': i.meal.finalPrice,
              'quantity': i.quantity,
              'line_total': i.lineTotal,
            })
        .toList();
    await _client.from('order_items').insert(orderItemsPayload);

    final hydrated = await _hydrateOrders([orderRow]);
    return hydrated.first;
  }

  @override
  Future<List<OrderModel>> getOrdersForCustomer(String customerId) async {
    final rows = await _client
        .from('orders')
        .select()
        .eq('customer_id', customerId)
        .order('created_at', ascending: false);
    return _hydrateOrders(rows);
  }

  @override
  Future<List<OrderModel>> getOrdersForRestaurant(String restaurantId) async {
    final rows = await _client
        .from('orders')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('created_at', ascending: false);
    return _hydrateOrders(rows);
  }

  @override
  Future<List<OrderModel>> getAvailableOrdersForDriver() async {
    final rows = await _client
        .from('orders')
        .select()
        .inFilter('status', [
          OrderStatus.pending.dbValue,
          OrderStatus.confirmed.dbValue,
          OrderStatus.preparing.dbValue,
          OrderStatus.readyForPickup.dbValue,
        ])
        .isFilter('driver_id', null)
        .order('created_at', ascending: false);
    return _hydrateOrders(rows);
  }

  @override
  Future<List<OrderModel>> getOrdersForDriver(String driverId) async {
    final rows = await _client
        .from('orders')
        .select()
        .eq('driver_id', driverId)
        .order('created_at', ascending: false);
    return _hydrateOrders(rows);
  }

  @override
  Future<OrderModel?> getOrderById(String orderId) async {
    final row = await _client
        .from('orders')
        .select()
        .eq('id', orderId)
        .maybeSingle();
    if (row == null) return null;
    final hydrated = await _hydrateOrders([row]);
    final order = hydrated.first;
    // Fetch secret OTP from protected table (RLS exposes it ONLY to the customer / admin).
    try {
      final otpRow = await _client
          .from('order_delivery_otps')
          .select('otp_code')
          .eq('order_id', orderId)
          .maybeSingle();
      final code = otpRow?['otp_code'] as String?;
      if (code != null && code.isNotEmpty) {
        return order.copyWith(deliveryOtp: code);
      }
    } catch (_) {}
    return order;
  }

  @override
  Stream<List<OrderModel>> watchOrders() {
    return _client
        .from('orders')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .asyncMap((rows) => _hydrateOrders(rows));
  }

  @override
  Future<OrderModel> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
  }) async {
    final row = await _client
        .from('orders')
        .update({'status': status.dbValue})
        .eq('id', orderId)
        .select()
        .single();
    return (await _hydrateOrders([row])).first;
  }

  @override
  Future<OrderModel> acceptOrderAsDriver({
    required String orderId,
    required String driverId,
  }) async {
    try {
      final res = await _client.rpc(
        'claim_order_as_driver',
        params: {'p_order_id': orderId},
      );
      final row = Map<String, dynamic>.from(res as Map);
      return (await _hydrateOrders([row])).first;
    } on PostgrestException catch (e) {
      // Friendly Arabic message from RPC or fallback if v8 migration isn't applied yet.
      if (e.code != '42883' && !e.message.contains('claim_order_as_driver')) {
        if (RegExp(r'[\u0600-\u06FF]').hasMatch(e.message)) {
          throw StateError(e.message);
        }
        rethrow;
      }
      final existing = await _client
          .from('orders')
          .select('status, driver_id')
          .eq('id', orderId)
          .maybeSingle();
      if (existing == null) {
        throw StateError(AppStrings.tr('الطلب لم يعد متاحاً.'));
      }
      if (existing['driver_id'] != null) {
        throw StateError(AppStrings.tr('تم قبول هذا الطلب من طرف عامل توصيل آخر بالفعل.'));
      }
      final currentStatus = OrderStatus.fromDb(existing['status'] as String?);
      if (currentStatus == OrderStatus.pending) {
        throw StateError(AppStrings.tr('يرجى انتظار موافقة المطعم على الطلب قبل استلامه.'));
      }
      if (currentStatus == OrderStatus.cancelled ||
          currentStatus == OrderStatus.delivered) {
        throw StateError(AppStrings.tr('هذا الطلب مكتمل أو ملغى ولا يمكن قبوله.'));
      }
      final nextStatus = currentStatus == OrderStatus.readyForPickup
          ? OrderStatus.onTheWay
          : OrderStatus.assigned;
      final updated = await _client
          .from('orders')
          .update({
            'driver_id': driverId,
            'status': nextStatus.dbValue,
          })
          .eq('id', orderId)
          .isFilter('driver_id', null)
          .select()
          .maybeSingle();
      if (updated == null) {
        throw StateError(AppStrings.tr('تم قبول هذا الطلب من طرف عامل توصيل آخر قبل لحظات.'));
      }
      return (await _hydrateOrders([updated])).first;
    }
  }

  @override
  Future<OrderModel> confirmDelivery({
    required String orderId,
    required UserRole confirmedBy,
  }) async {
    final res = await _client.rpc(
      'confirm_order_delivery',
      params: {
        'p_order_id': orderId,
        'p_role': confirmedBy.value,
      },
    );
    final row = Map<String, dynamic>.from(res as Map);
    return (await _hydrateOrders([row])).first;
  }

  @override
  Future<OrderModel> cancelOrder({
    required String orderId,
    required UserRole role,
    required String reason,
  }) async {
    final res = await _client.rpc(
      'cancel_order_with_reason',
      params: {
        'p_order_id': orderId,
        'p_role': role.value,
        'p_reason': reason.trim(),
      },
    );
    final row = Map<String, dynamic>.from(res as Map);
    return (await _hydrateOrders([row])).first;
  }

  @override
  Future<OrderModel> verifyDeliveryOtp({
    required String orderId,
    required String otp,
  }) async {
    final res = await _client.rpc(
      'verify_delivery_otp',
      params: {
        'p_order_id': orderId,
        'p_otp': otp.trim(),
      },
    );
    final row = Map<String, dynamic>.from(res as Map);
    return (await _hydrateOrders([row])).first;
  }

  @override
  Future<OrderModel> disputeDelivery({
    required String orderId,
    required String reason,
  }) async {
    final res = await _client.rpc(
      'dispute_order_delivery',
      params: {
        'p_order_id': orderId,
        'p_reason': reason.trim(),
      },
    );
    final row = Map<String, dynamic>.from(res as Map);
    return (await _hydrateOrders([row])).first;
  }

  @override
  Future<void> updateDriverLocation({
    required String driverId,
    String? orderId,
    required double latitude,
    required double longitude,
    double heading = 0,
  }) async {
    await _client.from('driver_locations').upsert({
      'driver_id': driverId,
      'order_id': orderId,
      'latitude': latitude,
      'longitude': longitude,
      'heading': heading,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Stream<DriverLocation?> watchDriverLocation(String driverId) {
    return _client
        .from('driver_locations')
        .stream(primaryKey: ['driver_id'])
        .eq('driver_id', driverId)
        .map((rows) => rows.isEmpty ? null : DriverLocation.fromJson(rows.first));
  }

  @override
  Future<DriverLocation?> getDriverLocation(String driverId) async {
    final row = await _client
        .from('driver_locations')
        .select()
        .eq('driver_id', driverId)
        .maybeSingle();
    if (row == null) return null;
    return DriverLocation.fromJson(row);
  }

  @override
  Future<List<ReviewModel>> getReviews({
    required String targetType,
    required String targetId,
  }) async {
    final rows = await _client
        .from('reviews')
        .select()
        .eq('target_type', targetType)
        .eq('target_id', targetId)
        .order('created_at', ascending: false);
    if (rows.isEmpty) return [];
    final reviewerIds =
        rows.map((e) => e['reviewer_id'] as String).toSet().toList();
    final profRows = await _client
        .from('profiles')
        .select('id, full_name')
        .inFilter('id', reviewerIds);
    final names = {
      for (final p in profRows) p['id'] as String: p['full_name'] as String
    };
    return rows
        .map((r) => ReviewModel.fromJson(
              r,
              reviewerName: names[r['reviewer_id'] as String],
            ))
        .toList();
  }

  @override
  Future<void> submitReview({
    required String orderId,
    required String targetType,
    required String targetId,
    required int rating,
    String comment = '',
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw AuthException(AppStrings.tr('يرجى تسجيل الدخول'));
    await _client.from('reviews').insert({
      'order_id': orderId,
      'reviewer_id': userId,
      'target_type': targetType,
      'target_id': targetId,
      'rating': rating,
      'comment': comment.trim(),
      'is_verified': true,
    });
  }

  @override
  Future<void> markOrderRated(String orderId) async {
    await _client
        .from('orders')
        .update({'customer_rated': true})
        .eq('id', orderId);
  }

  @override
  Future<List<AppNotification>> getNotifications(String userId) async {
    final rows = await _client
        .from('notifications')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    return rows
        .map<AppNotification>((e) => AppNotification.fromJson(e))
        .toList();
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) {
    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(AppNotification.fromJson).toList());
  }

  @override
  Future<void> markNotificationRead(String notificationId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId);
  }

  @override
  Future<void> markAllNotificationsRead(String userId) async {
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', userId)
        .eq('is_read', false);
  }

  @override
  Future<void> submitReport({
    required String category,
    required String subject,
    required String description,
    String contactPhone = '',
  }) async {
    final userId = _client.auth.currentUser?.id;
    await _client.from('reports').insert({
      'reporter_id': userId,
      'reporter_role': _currentUser?.role.value ?? 'customer',
      'category': category,
      'subject': subject.trim(),
      'description': description.trim(),
      'contact_phone': contactPhone.trim(),
      'app_version': AppConfig.appVersion,
    });
  }

  @override
  Future<PlatformSettings> getPlatformSettings() async {
    try {
      final row = await _client
          .from('platform_settings')
          .select()
          .eq('id', 1)
          .maybeSingle();
      if (row == null) return const PlatformSettings();
      return PlatformSettings.fromJson(row);
    } catch (_) {
      return const PlatformSettings();
    }
  }

  @override
  Future<({Set<String> restaurantIds, Set<String> mealIds})> getFavorites(
    String userId,
  ) async {
    final rows = await _client
        .from('favorites')
        .select('target_type, target_id')
        .eq('user_id', userId);
    final restaurantIds = <String>{};
    final mealIds = <String>{};
    for (final row in rows) {
      final type = row['target_type'] as String?;
      final targetId = row['target_id'] as String?;
      if (targetId == null) continue;
      if (type == 'restaurant') {
        restaurantIds.add(targetId);
      } else if (type == 'meal') {
        mealIds.add(targetId);
      }
    }
    return (restaurantIds: restaurantIds, mealIds: mealIds);
  }

  @override
  Future<bool> toggleFavorite({
    required String targetType,
    required String targetId,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw AuthException(AppStrings.tr('يرجى تسجيل الدخول أولاً.'));

    final existing = await _client
        .from('favorites')
        .select('id')
        .eq('user_id', userId)
        .eq('target_type', targetType)
        .eq('target_id', targetId)
        .maybeSingle();

    if (existing != null) {
      await _client
          .from('favorites')
          .delete()
          .eq('id', existing['id'] as String);
      return false;
    }

    await _client.from('favorites').insert({
      'user_id': userId,
      'target_type': targetType,
      'target_id': targetId,
    });
    return true;
  }

  @override
  Future<String?> uploadTopUpReceipt(Uint8List bytes, String fileName) async {
    final compressed = ImageCompressor.compressReceipt(bytes);
    final cleanName =
        fileName.replaceAll(RegExp(r'\.[^.]+$'), '.jpg').replaceAll(' ', '_');
    final path = 'receipts/${DateTime.now().millisecondsSinceEpoch}_$cleanName';
    await _client.storage.from('topup-receipts').uploadBinary(
          path,
          compressed.bytes,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
            cacheControl: '31536000',
          ),
        );
    return _client.storage.from('topup-receipts').getPublicUrl(path);
  }

  @override
  Future<WalletTopUpRequest> submitTopUpRequest({
    required String restaurantId,
    required String bankName,
    required double amount,
    String transferReference = '',
    String? receiptUrl,
    String notes = '',
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw AuthException(AppStrings.tr('يرجى تسجيل الدخول أولاً.'));
    if (amount < AppConfig.minTopUpAmount) {
      throw StateError(
        AppStrings.tr('أقل مبلغ لتعبئة الرصيد هو {0}.', [AppConfig.formatPrice(AppConfig.minTopUpAmount)]),
      );
    }
    final row = await _client
        .from('wallet_topup_requests')
        .insert({
          'restaurant_id': restaurantId,
          'requested_by': userId,
          'bank_name': bankName.trim(),
          'amount': amount,
          'transfer_reference': transferReference.trim(),
          'receipt_url': receiptUrl,
          'notes': notes.trim(),
          'status': 'pending',
        })
        .select()
        .single();
    return WalletTopUpRequest.fromJson(row);
  }

  @override
  Future<List<WalletTopUpRequest>> getTopUpRequests(String restaurantId) async {
    final rows = await _client
        .from('wallet_topup_requests')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('created_at', ascending: false);
    return rows
        .map<WalletTopUpRequest>((e) => WalletTopUpRequest.fromJson(e))
        .toList();
  }

  @override
  Future<List<WalletTransaction>> getWalletTransactions(
    String restaurantId,
  ) async {
    final rows = await _client
        .from('wallet_transactions')
        .select()
        .eq('restaurant_id', restaurantId)
        .order('created_at', ascending: false);
    return rows
        .map<WalletTransaction>((e) => WalletTransaction.fromJson(e))
        .toList();
  }

  @override
  Future<OrderModel> regenerateDeliveryOtp(String orderId) async {
    final res = await _client.rpc(
      'regenerate_delivery_otp',
      params: {'p_order_id': orderId},
    );
    final code = (res ?? '').toString().trim();
    final order = await getOrderById(orderId);
    if (order == null) {
      throw StateError(AppStrings.tr('الطلب غير موجود'));
    }
    return order.copyWith(deliveryOtp: code);
  }

  @override
  Future<DriverFinance> getDriverFinance() async {
    final res = await _client.rpc('get_my_driver_finance');
    if (res is Map) {
      return DriverFinance.fromJson(Map<String, dynamic>.from(res));
    }
    return const DriverFinance();
  }

  @override
  Future<DriverPayout> requestDriverPayout() async {
    final res = await _client.rpc('request_driver_payout');
    final raw = res is List && res.isNotEmpty ? res.first : res;
    final row = Map<String, dynamic>.from(raw as Map);
    return DriverPayout.fromJson(row);
  }

  @override
  Future<List<DriverPayout>> getDriverPayouts() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return [];
    final rows = await _client
        .from('driver_payouts')
        .select()
        .eq('driver_id', userId)
        .order('requested_at', ascending: false);
    return rows.map((r) => DriverPayout.fromJson(r)).toList();
  }

  @override
  Future<List<ReferralRecord>> getMyReferrals(String userId) async {
    final rows = await _client
        .from('referrals')
        .select()
        .eq('referrer_id', userId)
        .order('created_at', ascending: false);
    if (rows.isEmpty) return [];
    final restIds = rows
        .map((e) => e['referred_restaurant_id'] as String)
        .toSet()
        .toList();
    final restRows = await _client
        .from('restaurants')
        .select('id, name')
        .inFilter('id', restIds);
    final restMap = {
      for (final r in restRows) r['id'] as String: r['name'] as String?
    };
    return rows
        .map<ReferralRecord>(
          (e) => ReferralRecord.fromJson(
            e,
            restaurantName: restMap[e['referred_restaurant_id'] as String],
          ),
        )
        .toList();
  }
}
