import '../services/locale_controller.dart';
import 'order_item.dart';
import 'user_profile.dart';

enum OrderStatus {
  pending,
  confirmed,
  preparing,
  readyForPickup,
  assigned,
  onTheWay,
  arrived,
  delivered,
  cancelled;

  static OrderStatus fromDb(String? value) {
    switch (value) {
      case 'confirmed':
        return OrderStatus.confirmed;
      case 'preparing':
        return OrderStatus.preparing;
      case 'ready_for_pickup':
        return OrderStatus.readyForPickup;
      case 'assigned':
        return OrderStatus.assigned;
      case 'on_the_way':
        return OrderStatus.onTheWay;
      case 'arrived':
        return OrderStatus.arrived;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.pending;
    }
  }

  String get dbValue {
    switch (this) {
      case OrderStatus.pending:
        return 'pending';
      case OrderStatus.confirmed:
        return 'confirmed';
      case OrderStatus.preparing:
        return 'preparing';
      case OrderStatus.readyForPickup:
        return 'ready_for_pickup';
      case OrderStatus.assigned:
        return 'assigned';
      case OrderStatus.onTheWay:
        return 'on_the_way';
      case OrderStatus.arrived:
        return 'arrived';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  String get arabicLabel {
    switch (this) {
      case OrderStatus.pending:
        return AppStrings.tr('بانتظار المطعم');
      case OrderStatus.confirmed:
        return AppStrings.tr('تم قبول الطلب');
      case OrderStatus.preparing:
        return AppStrings.tr('جاري التحضير');
      case OrderStatus.readyForPickup:
        return AppStrings.tr('جاهز للسائق');
      case OrderStatus.assigned:
        return AppStrings.tr('تم تعيين سائق');
      case OrderStatus.onTheWay:
        return AppStrings.tr('في الطريق إليك');
      case OrderStatus.arrived:
        return AppStrings.tr('وصل السائق');
      case OrderStatus.delivered:
        return AppStrings.tr('تم التسليم');
      case OrderStatus.cancelled:
        return AppStrings.tr('ملغى');
    }
  }

  int get stepIndex {
    switch (this) {
      case OrderStatus.pending:
        return 0;
      case OrderStatus.confirmed:
      case OrderStatus.preparing:
        return 1;
      case OrderStatus.readyForPickup:
      case OrderStatus.assigned:
        return 2;
      case OrderStatus.onTheWay:
      case OrderStatus.arrived:
        return 3;
      case OrderStatus.delivered:
        return 4;
      case OrderStatus.cancelled:
        return -1;
    }
  }

  bool get isActive =>
      this != OrderStatus.delivered && this != OrderStatus.cancelled;

  bool get canConfirmDelivery =>
      this == OrderStatus.assigned ||
      this == OrderStatus.onTheWay ||
      this == OrderStatus.arrived;
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    required this.restaurantId,
    this.driverId,
    required this.status,
    required this.deliveryAddress,
    required this.deliveryLat,
    required this.deliveryLng,
    required this.customerPhone,
    this.notes = '',
    required this.subtotal,
    required this.deliveryFee,
    this.discountAmount = 0,
    required this.total,
    this.paymentMethod = 'cash_on_delivery',
    this.confirmedByRole,
    this.confirmedAt,
    this.customerConfirmedDelivery = false,
    this.driverConfirmedDelivery = false,
    this.deliveryOtp = '',
    this.autoConfirmAt,
    this.isDisputed = false,
    this.disputeReason = '',
    this.isRamadanPreorder = false,
    this.preorderSlot = '',
    this.cancelledByRole,
    this.cancellationReason = '',
    this.cancelledAt,
    this.customerRated = false,
    required this.createdAt,
    this.items = const [],
    this.restaurantName,
    this.restaurantPhone,
    this.restaurantAddress,
    this.restaurantLat,
    this.restaurantLng,
    this.customerName,
    this.driverName,
    this.driverPhone,
  });

  final String id;
  final String orderNumber;
  final String customerId;
  final String restaurantId;
  final String? driverId;
  final OrderStatus status;
  final String deliveryAddress;
  final double deliveryLat;
  final double deliveryLng;
  final String customerPhone;
  final String notes;
  final double subtotal;
  final double deliveryFee;
  final double discountAmount;
  final double total;
  final String paymentMethod;
  final UserRole? confirmedByRole;
  final DateTime? confirmedAt;
  final bool customerConfirmedDelivery;
  final bool driverConfirmedDelivery;
  final String deliveryOtp;
  final DateTime? autoConfirmAt;
  final bool isDisputed;
  final String disputeReason;
  final bool isRamadanPreorder;
  final String preorderSlot;
  final String? cancelledByRole;
  final String cancellationReason;
  final DateTime? cancelledAt;
  final bool customerRated;
  final DateTime createdAt;
  final List<OrderItem> items;

  final String? restaurantName;
  final String? restaurantPhone;
  final String? restaurantAddress;
  final double? restaurantLat;
  final double? restaurantLng;
  final String? customerName;
  final String? driverName;
  final String? driverPhone;

  factory OrderModel.fromJson(
    Map<String, dynamic> json, {
    List<OrderItem> items = const [],
    String? restaurantName,
    String? restaurantPhone,
    String? restaurantAddress,
    double? restaurantLat,
    double? restaurantLng,
    String? customerName,
    String? driverName,
    String? driverPhone,
  }) {
    return OrderModel(
      id: json['id'] as String,
      orderNumber: (json['order_number'] ?? 'YE-000000') as String,
      customerId: json['customer_id'] as String,
      restaurantId: json['restaurant_id'] as String,
      driverId: json['driver_id'] as String?,
      status: OrderStatus.fromDb(json['status'] as String?),
      deliveryAddress: (json['delivery_address'] ?? '') as String,
      deliveryLat: ((json['delivery_lat'] as num?) ?? 33.5731).toDouble(),
      deliveryLng: ((json['delivery_lng'] as num?) ?? -7.5898).toDouble(),
      customerPhone: (json['customer_phone'] ?? '') as String,
      notes: (json['notes'] ?? '') as String,
      subtotal: ((json['subtotal'] as num?) ?? 0).toDouble(),
      deliveryFee: ((json['delivery_fee'] as num?) ?? 15).toDouble(),
      discountAmount: ((json['discount_amount'] as num?) ?? 0).toDouble(),
      total: ((json['total'] as num?) ?? 0).toDouble(),
      paymentMethod: (json['payment_method'] ?? 'cash_on_delivery') as String,
      confirmedByRole: json['confirmed_by_role'] != null
          ? UserRole.fromString(json['confirmed_by_role'] as String?)
          : null,
      confirmedAt: json['confirmed_at'] != null
          ? DateTime.tryParse(json['confirmed_at'].toString())
          : null,
      customerConfirmedDelivery:
          (json['customer_confirmed_delivery'] as bool?) ?? false,
      driverConfirmedDelivery:
          (json['driver_confirmed_delivery'] as bool?) ?? false,
      deliveryOtp: (json['delivery_otp'] ?? '') as String,
      autoConfirmAt: json['auto_confirm_at'] != null
          ? DateTime.tryParse(json['auto_confirm_at'].toString())
          : null,
      isDisputed: (json['is_disputed'] as bool?) ?? false,
      disputeReason: (json['dispute_reason'] ?? '') as String,
      isRamadanPreorder: (json['is_ramadan_preorder'] as bool?) ?? false,
      preorderSlot: (json['preorder_slot'] ?? '') as String,
      cancelledByRole: json['cancelled_by_role'] as String?,
      cancellationReason: (json['cancellation_reason'] ?? '') as String,
      cancelledAt: json['cancelled_at'] != null
          ? DateTime.tryParse(json['cancelled_at'].toString())
          : null,
      customerRated: (json['customer_rated'] as bool?) ?? false,
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
      items: items,
      restaurantName: restaurantName,
      restaurantPhone: restaurantPhone,
      restaurantAddress: restaurantAddress,
      restaurantLat: restaurantLat,
      restaurantLng: restaurantLng,
      customerName: customerName,
      driverName: driverName,
      driverPhone: driverPhone,
    );
  }

  OrderModel copyWith({
    String? driverId,
    OrderStatus? status,
    UserRole? confirmedByRole,
    DateTime? confirmedAt,
    bool? customerConfirmedDelivery,
    bool? driverConfirmedDelivery,
    String? deliveryOtp,
    DateTime? autoConfirmAt,
    bool? isDisputed,
    String? disputeReason,
    bool? isRamadanPreorder,
    String? preorderSlot,
    String? cancelledByRole,
    String? cancellationReason,
    DateTime? cancelledAt,
    bool? customerRated,
    List<OrderItem>? items,
    String? restaurantName,
    String? restaurantPhone,
    String? restaurantAddress,
    double? restaurantLat,
    double? restaurantLng,
    String? customerName,
    String? driverName,
    String? driverPhone,
  }) {
    return OrderModel(
      id: id,
      orderNumber: orderNumber,
      customerId: customerId,
      restaurantId: restaurantId,
      driverId: driverId ?? this.driverId,
      status: status ?? this.status,
      deliveryAddress: deliveryAddress,
      deliveryLat: deliveryLat,
      deliveryLng: deliveryLng,
      customerPhone: customerPhone,
      notes: notes,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      discountAmount: discountAmount,
      total: total,
      paymentMethod: paymentMethod,
      confirmedByRole: confirmedByRole ?? this.confirmedByRole,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      customerConfirmedDelivery:
          customerConfirmedDelivery ?? this.customerConfirmedDelivery,
      driverConfirmedDelivery:
          driverConfirmedDelivery ?? this.driverConfirmedDelivery,
      deliveryOtp: deliveryOtp ?? this.deliveryOtp,
      autoConfirmAt: autoConfirmAt ?? this.autoConfirmAt,
      isDisputed: isDisputed ?? this.isDisputed,
      disputeReason: disputeReason ?? this.disputeReason,
      isRamadanPreorder: isRamadanPreorder ?? this.isRamadanPreorder,
      preorderSlot: preorderSlot ?? this.preorderSlot,
      cancelledByRole: cancelledByRole ?? this.cancelledByRole,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      customerRated: customerRated ?? this.customerRated,
      createdAt: createdAt,
      items: items ?? this.items,
      restaurantName: restaurantName ?? this.restaurantName,
      restaurantPhone: restaurantPhone ?? this.restaurantPhone,
      restaurantAddress: restaurantAddress ?? this.restaurantAddress,
      restaurantLat: restaurantLat ?? this.restaurantLat,
      restaurantLng: restaurantLng ?? this.restaurantLng,
      customerName: customerName ?? this.customerName,
      driverName: driverName ?? this.driverName,
      driverPhone: driverPhone ?? this.driverPhone,
    );
  }
}
