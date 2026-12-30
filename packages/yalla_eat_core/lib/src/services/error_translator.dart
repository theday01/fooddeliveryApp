import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';

/// Translates raw technical/Supabase/network exceptions into clear, polite
/// Arabic messages for end users. Never leaks raw code or stack traces.
class ErrorTranslator {
  ErrorTranslator._();

  static String toArabic(Object error) {
    if (error is TimeoutException) {
      return 'انتهت مهلة الاتصال. تأكد من جودة الإنترنت وحاول مرة أخرى.';
    }
    if (error is SocketException) {
      return 'لا يوجد اتصال بالإنترنت حالياً. يرجى التحقق من الشبكة والمحاولة مجدداً.';
    }

    if (error is AuthException) {
      final msg = error.message.toLowerCase();
      final code = (error.code ?? '').toLowerCase();

      if (code == 'validation_failed' ||
          msg.contains('unsupported provider') ||
          msg.contains('provider is not enabled')) {
        return 'تسجيل الدخول بهذه الطريقة (Google / Apple) غير مفعّل حالياً. يرجى استخدام البريد الإلكتروني أو رقم الهاتف وكلمة المرور.';
      }
      if (code == 'over_email_send_rate_limit' || msg.contains('rate limit')) {
        return 'تم إرسال عدة محاولات متتالية. يرجى الانتظار دقيقة واحدة ثم المحاولة مجدداً.';
      }
      if (msg.contains('invalid login credentials') ||
          code == 'invalid_credentials') {
        return 'البريد الإلكتروني أو رقم الهاتف أو كلمة المرور غير صحيحة.';
      }
      if (msg.contains('email not confirmed')) {
        return 'يرجى تأكيد بريدك الإلكتروني أولاً قبل تسجيل الدخول.';
      }
      if (msg.contains('user already registered') ||
          code == 'user_already_exists' ||
          msg.contains('already exists')) {
        return 'هذا الحساب مسجل مسبقاً. يمكنك تسجيل الدخول مباشرة.';
      }
      if (msg.contains('weak password') ||
          msg.contains('password should be at least')) {
        return 'كلمة المرور ضعيفة. يرجى اختيار كلمة مرور مكونة من 6 أحرف على الأقل.';
      }
      if (msg.contains('invalid email') || msg.contains('unable to validate email')) {
        return 'صيغة البريد الإلكتروني غير صحيحة.';
      }
      if (msg.contains('network') || msg.contains('socket')) {
        return 'تعذر الاتصال بالخادم. تحقق من اتصال الإنترنت.';
      }
      return 'تعذر إتمام عملية تسجيل الدخول أو التسجيل. يرجى التحقق من البيانات والمحاولة مرة أخرى.';
    }

    if (error is PostgrestException) {
      final code = error.code ?? '';
      final msg = error.message.toLowerCase();

      // Preserve our intentional Arabic exception messages from Postgres triggers/RPCs
      if (code == 'P0001' && RegExp(r'[\u0600-\u06FF]').hasMatch(error.message)) {
        return error.message;
      }
      if (code == '23505' || msg.contains('duplicate key')) {
        return 'تم تسجيل هذه البيانات مسبقاً (لا يمكن تكرار نفس العملية).';
      }
      if (code == '42501' || msg.contains('row-level security')) {
        if (msg.contains('orders')) {
          return AppConfig.unavailableRestaurantMessage;
        }
        return 'ليس لديك صلاحية لتنفيذ هذا الإجراء حالياً.';
      }
      if (code == '42P01' || msg.contains('does not exist')) {
        return 'الخدمة قيد التحديث حالياً. يرجى المحاولة لاحقاً.';
      }
      if (code == '23503') {
        return 'بيانات الطلب غير مكتملة. يرجى إعادة تحميل الصفحة والمحاولة.';
      }
      return 'حدث خطأ أثناء التواصل مع الخادم. يرجى المحاولة بعد قليل.';
    }

    if (error is StorageException) {
      return 'تعذر رفع الصورة. تأكد من حجم الصورة واتصال الإنترنت ثم حاول مجدداً.';
    }

    if (error is StateError) {
      final m = error.message;
      // Preserve our own intentional Arabic StateError messages
      if (RegExp(r'[\u0600-\u06FF]').hasMatch(m)) return m;
    }

    final text = error.toString().toLowerCase();
    if (text.contains('unsupported provider') ||
        text.contains('provider is not enabled')) {
      return 'تسجيل الدخول عبر Google / Apple غير مفعّل حالياً. يرجى استخدام البريد الإلكتروني وكلمة المرور.';
    }
    if (text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('network')) {
      return 'لا يوجد اتصال بالإنترنت. يرجى التحقق من الشبكة والمحاولة مرة أخرى.';
    }
    if (text.contains('timeout')) {
      return 'استغرق الاتصال وقتاً طويلاً. يرجى المحاولة مجدداً.';
    }
    return 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.';
  }
}
