import 'package:flutter/material.dart';

import '../services/connectivity_service.dart';
import '../services/locale_controller.dart';
import '../services/service_locator.dart';

/// Global connection banner shown at the top of every screen.
/// It appears automatically when there is no real Internet connection
/// (including Moroccan "*6" social-only passes) and disappears automatically
/// as soon as the backend becomes reachable again.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final connectivity = ServiceLocator.connectivity;
    return ListenableBuilder(
      listenable: connectivity,
      builder: (context, _) {
        if (connectivity.isOnline) return const SizedBox.shrink();
        final limited = connectivity.isLimited;
        final bgColor = limited
            ? const Color(0xFFB45309)
            : const Color(0xFFB91C1C);
        final title = limited
            ? AppStrings.tr('أعد الاتصال بالإنترنت — اتصال محدود')
            : AppStrings.tr('أعد الاتصال بالإنترنت');
        final subtitle = limited
            ? AppStrings.tr(
                'الاتصال الحالي محدود (مثل وضع *6) ولا يصل إلى خدمة YALLA EAT. يمكنك تصفح المحتوى المحفوظ، والطلبات تحتاج إنترنت كاملاً أو Wi-Fi.',
              )
            : AppStrings.tr(
                'لا يوجد اتصال حالياً. سنعيد المحاولة تلقائياً عند عودة الإنترنت.',
              );

        return Material(
          color: bgColor,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    limited
                        ? Icons.signal_wifi_connected_no_internet_4_rounded
                        : Icons.wifi_off_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton(
                    onPressed: connectivity.isChecking
                        ? null
                        : () => connectivity.recheckNow(),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 34),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: connectivity.isChecking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            AppStrings.tr('إعادة المحاولة'),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              decoration: TextDecoration.underline,
                              decorationColor: Colors.white,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
