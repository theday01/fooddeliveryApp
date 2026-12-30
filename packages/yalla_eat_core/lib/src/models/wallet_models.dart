import '../services/locale_controller.dart';

enum TopUpStatus {
  pending('pending', 'قيد المراجعة'),
  approved('approved', 'مقبول'),
  rejected('rejected', 'مرفوض');

  const TopUpStatus(this.dbValue, this.arabicLabel);

  final String dbValue;
  final String arabicLabel;

  String get localizedLabel => AppStrings.tr(arabicLabel);

  static TopUpStatus fromDb(String? value) {
    switch (value) {
      case 'approved':
        return TopUpStatus.approved;
      case 'rejected':
        return TopUpStatus.rejected;
      default:
        return TopUpStatus.pending;
    }
  }
}

class WalletTopUpRequest {
  const WalletTopUpRequest({
    required this.id,
    required this.restaurantId,
    required this.requestedBy,
    required this.bankName,
    required this.amount,
    this.transferReference = '',
    this.receiptUrl,
    this.notes = '',
    this.status = TopUpStatus.pending,
    this.adminNote = '',
    this.reviewedAt,
    this.createdAt,
  });

  final String id;
  final String restaurantId;
  final String requestedBy;
  final String bankName;
  final double amount;
  final String transferReference;
  final String? receiptUrl;
  final String notes;
  final TopUpStatus status;
  final String adminNote;
  final DateTime? reviewedAt;
  final DateTime? createdAt;

  factory WalletTopUpRequest.fromJson(Map<String, dynamic> json) {
    return WalletTopUpRequest(
      id: json['id'] as String,
      restaurantId: json['restaurant_id'] as String,
      requestedBy: (json['requested_by'] ?? '') as String,
      bankName: (json['bank_name'] ?? '') as String,
      amount: ((json['amount'] as num?) ?? 0.0).toDouble(),
      transferReference: (json['transfer_reference'] ?? '') as String,
      receiptUrl: json['receipt_url'] as String?,
      notes: (json['notes'] ?? '') as String,
      status: TopUpStatus.fromDb(json['status'] as String?),
      adminNote: (json['admin_note'] ?? '') as String,
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.tryParse(json['reviewed_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

enum WalletTxType {
  topup('topup', 'تعبئة رصيد'),
  commission('commission', 'عمولة طلب'),
  adjustment('adjustment', 'تعديل رصيد');

  const WalletTxType(this.dbValue, this.arabicLabel);

  final String dbValue;
  final String arabicLabel;

  String get localizedLabel => AppStrings.tr(arabicLabel);

  static WalletTxType fromDb(String? value) {
    switch (value) {
      case 'topup':
        return WalletTxType.topup;
      case 'commission':
        return WalletTxType.commission;
      default:
        return WalletTxType.adjustment;
    }
  }
}

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.restaurantId,
    required this.type,
    required this.amount,
    required this.balanceAfter,
    this.orderId,
    this.orderNumber = '',
    this.orderSubtotal,
    this.commissionRate,
    this.topUpRequestId,
    this.description = '',
    this.createdAt,
  });

  final String id;
  final String restaurantId;
  final String? orderId;
  final String orderNumber;
  final double? orderSubtotal;
  final double? commissionRate;
  final String? topUpRequestId;
  final WalletTxType type;
  final double amount;
  final double balanceAfter;
  final String description;
  final DateTime? createdAt;

  bool get isCredit => amount >= 0;

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'] as String,
      restaurantId: json['restaurant_id'] as String,
      orderId: json['order_id'] as String?,
      orderNumber: (json['order_number'] ?? '') as String,
      orderSubtotal: (json['order_subtotal'] as num?)?.toDouble(),
      commissionRate: (json['commission_rate'] as num?)?.toDouble(),
      topUpRequestId: json['topup_request_id'] as String?,
      type: WalletTxType.fromDb(json['type'] as String?),
      amount: ((json['amount'] as num?) ?? 0.0).toDouble(),
      balanceAfter: ((json['balance_after'] as num?) ?? 0.0).toDouble(),
      description: (json['description'] ?? '') as String,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
