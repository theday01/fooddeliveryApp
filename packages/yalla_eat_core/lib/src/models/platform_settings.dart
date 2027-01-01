import '../config/app_config.dart';

class PlatformSettings {
  const PlatformSettings({
    this.commissionPercent = AppConfig.defaultCommissionPercent,
    this.minActiveBalance = AppConfig.minRestaurantActiveBalance,
    this.minTopUpAmount = AppConfig.minTopUpAmount,
    this.minDeliveryFee = AppConfig.minDeliveryFee,
    this.bankAccountHolder = AppConfig.defaultBankAccountHolder,
    this.bankName = AppConfig.defaultBankName,
    this.bankAccountNumber = AppConfig.defaultBankAccountNumber,
    this.bankRib = AppConfig.defaultBankRib,
    this.bankIban = AppConfig.defaultBankIban,
    this.bankSwift = AppConfig.defaultBankSwift,
    this.supportWhatsApp = AppConfig.defaultSupportWhatsApp,
    this.freeTrialDays = AppConfig.freeTrialDays,
    this.maxRestaurantCancellations = AppConfig.maxRestaurantCancellations,
    this.ramadanModeEnabled = false,
    this.ramadanStartDate,
    this.ramadanEndDate,
    this.referralRewardAmount = 25.0,
  });

  final double commissionPercent;
  final double minActiveBalance;
  final double minTopUpAmount;
  final double minDeliveryFee;
  final String bankAccountHolder;
  final String bankName;
  final String bankAccountNumber;
  final String bankRib;
  final String bankIban;
  final String bankSwift;
  final String supportWhatsApp;
  final int freeTrialDays;
  final int maxRestaurantCancellations;
  final bool ramadanModeEnabled;
  final DateTime? ramadanStartDate;
  final DateTime? ramadanEndDate;
  final double referralRewardAmount;

  /// True when Ramadan mode is toggled ON and current time is within
  /// (start date MINUS 1 night) .. end date, because Ramadan begins the evening before!
  bool get isRamadanActive {
    if (!ramadanModeEnabled) return false;
    final now = DateTime.now();
    if (ramadanStartDate != null) {
      final effectiveStart =
          ramadanStartDate!.subtract(const Duration(days: 1));
      if (now.isBefore(effectiveStart)) return false;
    }
    if (ramadanEndDate != null && now.isAfter(ramadanEndDate!)) {
      return false;
    }
    return true;
  }

  factory PlatformSettings.fromJson(Map<String, dynamic> json) {
    String pick(String key, String fallback) {
      final v = (json[key] as String?)?.trim() ?? '';
      return v.isNotEmpty ? v : fallback;
    }

    return PlatformSettings(
      commissionPercent:
          ((json['commission_percent'] as num?) ?? AppConfig.defaultCommissionPercent)
              .toDouble(),
      minActiveBalance:
          ((json['min_active_balance'] as num?) ?? AppConfig.minRestaurantActiveBalance)
              .toDouble(),
      minTopUpAmount:
          ((json['min_topup_amount'] as num?) ?? AppConfig.minTopUpAmount)
              .toDouble(),
      minDeliveryFee:
          ((json['min_delivery_fee'] as num?) ?? AppConfig.minDeliveryFee)
              .toDouble(),
      bankAccountHolder:
          pick('bank_account_holder', AppConfig.defaultBankAccountHolder),
      bankName: pick('bank_name', AppConfig.defaultBankName),
      bankAccountNumber:
          pick('bank_account_number', AppConfig.defaultBankAccountNumber),
      bankRib: pick('bank_rib', AppConfig.defaultBankRib),
      bankIban: pick('bank_iban', AppConfig.defaultBankIban),
      bankSwift: pick('bank_swift', AppConfig.defaultBankSwift),
      supportWhatsApp:
          pick('support_whatsapp', AppConfig.defaultSupportWhatsApp),
      freeTrialDays:
          ((json['free_trial_days'] as num?) ?? AppConfig.freeTrialDays).toInt(),
      maxRestaurantCancellations:
          ((json['max_restaurant_cancellations'] as num?) ??
                  AppConfig.maxRestaurantCancellations)
              .toInt(),
      ramadanModeEnabled: (json['ramadan_mode_enabled'] as bool?) ?? false,
      ramadanStartDate: json['ramadan_start_date'] != null
          ? DateTime.tryParse(json['ramadan_start_date'].toString())
          : null,
      ramadanEndDate: json['ramadan_end_date'] != null
          ? DateTime.tryParse(json['ramadan_end_date'].toString())
          : null,
      referralRewardAmount:
          ((json['referral_reward_amount'] as num?) ?? 25.0).toDouble(),
    );
  }
}
