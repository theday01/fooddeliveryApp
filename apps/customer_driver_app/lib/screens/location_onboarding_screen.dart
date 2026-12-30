import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../app_state.dart';
import 'customer/customer_shell.dart';
import 'driver/driver_shell.dart';

/// Shown right after first-time signup (or from Profile/Home to update location).
/// Combines GPS auto-detect, smart dialect/fuzzy search, and interactive map tap-to-pin.
class LocationOnboardingScreen extends StatefulWidget {
  const LocationOnboardingScreen({
    super.key,
    this.isFromSettings = false,
  });

  final bool isFromSettings;

  @override
  State<LocationOnboardingScreen> createState() =>
      _LocationOnboardingScreenState();
}

class _LocationOnboardingScreenState extends State<LocationOnboardingScreen> {
  LatLng _point = const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
  String _address = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _point = state.activeUserLocation;
    if (state.user?.hasSavedLocation ?? false) {
      _address = state.user?.defaultAddress ?? '';
    }
  }

  Future<void> _save({bool useDefault = false}) async {
    final state = context.read<AppState>();
    if (!useDefault &&
        !context.read<ConnectivityService>().ensureOnline(context)) {
      return;
    }
    setState(() => _saving = true);
    try {
      final pt = useDefault
          ? const LatLng(AppConfig.defaultLat, AppConfig.defaultLng)
          : _point;
      final addr = useDefault
          ? AppConfig.defaultCityName
          : (_address.trim().isNotEmpty
              ? _address.trim()
              : AppConfig.defaultCityName);
      await state.saveUserLocation(point: pt, address: addr);
      if (!mounted) return;
      if (widget.isFromSettings) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.tr('تم حفظ عنوانك الجديد: {0}', [addr]))),
        );
        Navigator.of(context).pop(true);
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => state.activeMode == UserRole.driver
              ? const DriverShell()
              : const CustomerShell(),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorTranslator.toArabic(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOffline = !context.watch<ConnectivityService>().isOnline;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr('حدد موقعك للتوصيل')),
        automaticallyImplyLeading: widget.isFromSettings,
        actions: [
          if (!widget.isFromSettings)
            TextButton(
              onPressed: _saving ? null : () => _save(useDefault: true),
              child: Text(AppStrings.tr('تخطي')),
            ),
        ],
      ),
      body: Column(
        children: [
          OfflineBanner(isOffline: isOffline),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.softPrimary(context),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.location_searching_rounded,
                            color: AppTheme.primary, size: 28),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            AppStrings.tr('حدد موقعك عبر GPS أو ابحث بذكاء عن أي مكان قريب أو اضغط على الخريطة. إن تخطيت ستكون الدار البيضاء هي الموقع الافتراضي.'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SmartMapPicker(
                    initialPoint: _point,
                    initialAddress: _address,
                    mapHeight: 330,
                    onChanged: (selected) {
                      setState(() {
                        _point = selected.point;
                        _address = selected.address;
                      });
                    },
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : () => _save(useDefault: false),
                    icon: const Icon(Icons.check_circle_rounded),
                    label: Text(
                      _saving ? AppStrings.tr('جاري الحفظ...') : AppStrings.tr('اعتماد هذا الموقع والمتابعة'),
                    ),
                  ),
                  if (!widget.isFromSettings) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _saving ? null : () => _save(useDefault: true),
                      child: Text(
                        AppStrings.tr('متابعة بالدار البيضاء كموقع افتراضي حالياً'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
