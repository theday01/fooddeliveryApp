import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import 'locale_controller.dart';

/// Translates raw technical/Supabase/network exceptions into clear, polite
/// Arabic messages for end users. Never leaks raw code or stack traces.
class ErrorTranslator {
  ErrorTranslator._();

  static String toArabic(Object error) {
    if (error is TimeoutException) {
      return AppStrings.tr('انتهت مهلة الاتصال. تأكد من جودة الإنترنت وحاول مرة أخرى.');
    }
    if (error is SocketException) {
      return AppStrings.tr('لا يوجد اتصال بالإنترنت حالياً. يرجى التحقق من الشبكة والمحاولة مجدداً.');
    }

    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      final code = (error.code ?? '').toLowerCase();

      if (code == 'validation_failed' ||
          msg.contains('unsupported provider') ||
          msg.contains('provider is not enabled')) {
        return AppStrings.tr('تسجيل الدخول عبر Google غير مفعّل حالياً. يرجى استخدام البريد الإلكتروني أو رقم الهاتف وكلمة المرور.');
      }
      if (code == 'over_email_send_rate_limit' || msg.contains('rate limit')) {
        return AppStrings.tr('تم إرسال عدة محاولات متتالية. يرجى الانتظار دقيقة واحدة ثم المحاولة مجدداً.');
      }
      if (msg.contains('invalid login credentials') ||
          code == 'invalid_credentials') {
        return AppStrings.tr('البريد الإلكتروني أو رقم الهاتف أو كلمة المرور غير صحيحة.');
      }
      if (msg.contains('email not confirmed')) {
        return AppStrings.tr('يرجى تأكيد بريدك الإلكتروني أولاً قبل تسجيل الدخول.');
      }
      if (msg.contains('user already registered') ||
          code == 'user_already_exists' ||
          msg.contains('already exists')) {
        return AppStrings.tr('هذا الحساب مسجل مسبقاً. يمكنك تسجيل الدخول مباشرة.');
      }
      if (msg.contains('weak password') ||
          msg.contains('password should be at least')) {
        return AppStrings.tr('كلمة المرور ضعيفة. يرجى اختيار كلمة مرور مكونة من 6 أحرف على الأقل.');
      }
      if (msg.contains('invalid email') || msg.contains('unable to validate email')) {
        return AppStrings.tr('صيغة البريد الإلكتروني غير صحيحة.');
      }
      if (msg.contains('network') || msg.contains('socket')) {
        return AppStrings.tr('تعذر الاتصال بالخادم. تحقق من اتصال الإنترنت.');
      }
      return AppStrings.tr('تعذر إتمام عملية تسجيل الدخول أو التسجيل. يرجى التحقق من البيانات والمحاولة مرة أخرى.');
    }

    if (error is PostgrestException) {
      final code = error.code ?? '';
      final msg = error.message.toLowerCase();

      // Our Postgres triggers/RPCs raise clear Arabic messages. Translate them
      // into the active language instead of always showing Arabic.
      if (code == 'P0001' && RegExp(r'[\u0600-\u06FF]').hasMatch(error.message)) {
        return _localizeDbMessage(error.message);
      }
      if (code == '23505' || msg.contains('duplicate key')) {
        return AppStrings.tr('تم تسجيل هذه البيانات مسبقاً (لا يمكن تكرار نفس العملية).');
      }
      if (code == '42501' || msg.contains('row-level security')) {
        if (msg.contains('orders')) {
          return AppConfig.unavailableRestaurantMessage;
        }
        return AppStrings.tr('ليس لديك صلاحية لتنفيذ هذا الإجراء حالياً.');
      }
      if (code == '42P01' || msg.contains('does not exist')) {
        return AppStrings.tr('الخدمة قيد التحديث حالياً. يرجى المحاولة لاحقاً.');
      }
      if (code == '23503') {
        return AppStrings.tr('بيانات الطلب غير مكتملة. يرجى إعادة تحميل الصفحة والمحاولة.');
      }
      return AppStrings.tr('حدث خطأ أثناء التواصل مع الخادم. يرجى المحاولة بعد قليل.');
    }

    if (error is StorageException) {
      return AppStrings.tr('تعذر رفع الصورة. تأكد من حجم الصورة واتصال الإنترنت ثم حاول مجدداً.');
    }

    if (error is StateError) {
      final m = error.message;
      // Our own StateError messages are Arabic templates; localize them too.
      if (m is String && m.trim().isNotEmpty) return _localizeDbMessage(m);
    }

    final text = error.toString().toLowerCase();
    if (text.contains('unsupported provider') ||
        text.contains('provider is not enabled')) {
      return AppStrings.tr('تسجيل الدخول عبر Google غير مفعّل حالياً. يرجى استخدام البريد الإلكتروني وكلمة المرور.');
    }
    if (text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('network')) {
      return AppStrings.tr('لا يوجد اتصال بالإنترنت. يرجى التحقق من الشبكة والمحاولة مرة أخرى.');
    }
    if (text.contains('timeout')) {
      return AppStrings.tr('استغرق الاتصال وقتاً طويلاً. يرجى المحاولة مجدداً.');
    }
    return AppStrings.tr('حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.');
  }

  static final RegExp _minDeliveryFeePattern = RegExp(
    r'^أقل ثمن للتوصيل هو (.+) د\.م \(يذهب بالكامل لعامل التوصيل\)\.$',
  );
  static final RegExp _otpAttemptsPattern = RegExp(
    r'^رمز التسليم \(OTP\) غير صحيح\. المحاولات المتبقية: (\d+)$',
  );

  /// Translates known Arabic database/state messages into the active language.
  /// Unknown messages are returned unchanged (Arabic stays readable).
  static String _localizeDbMessage(String raw) {
    final msg = raw.trim();
    final direct = AppStrings.tr(msg);
    if (direct != msg) return direct;
    final minDelivery = _minDeliveryFeePattern.firstMatch(msg);
    if (minDelivery != null) {
      return AppStrings.tr(
        'أقل ثمن للتوصيل هو {0} د.م (يذهب بالكامل لعامل التوصيل).',
        [minDelivery.group(1)],
      );
    }
    final otp = _otpAttemptsPattern.firstMatch(msg);
    if (otp != null) {
      return AppStrings.tr(
        'رمز التسليم (OTP) غير صحيح. المحاولات المتبقية: {0}',
        [otp.group(1)],
      );
    }
    return msg;
  }
}
