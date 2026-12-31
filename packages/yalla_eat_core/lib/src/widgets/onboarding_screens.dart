import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../services/locale_controller.dart';
import '../services/theme_controller.dart';
import 'smart_map_picker.dart';

/// Stores the onboarding choices (location + completion flag) locally.
class OnboardingPrefs {
  OnboardingPrefs._();

  static const String _latKey = 'yalla_eat_onboarding_lat_v1';
  static const String _lngKey = 'yalla_eat_onboarding_lng_v1';
  static const String _addressKey = 'yalla_eat_onboarding_address_v1';
  static const String _doneKey = 'yalla_eat_onboarding_done_v1';

  static Future<void> saveLocation(
    double lat,
    double lng,
    String address,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_latKey, lat);
      await prefs.setDouble(_lngKey, lng);
      await prefs.setString(_addressKey, address);
    } catch (_) {}
  }

  static Future<({double lat, double lng, String address})?>
      pendingLocation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lat = prefs.getDouble(_latKey);
      final lng = prefs.getDouble(_lngKey);
      if (lat == null || lng == null) return null;
      final address = prefs.getString(_addressKey) ?? '';
      return (lat: lat, lng: lng, address: address);
    } catch (_) {
      return null;
    }
  }

  static Future<void> markDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_doneKey, true);
    } catch (_) {}
  }

  static Future<bool> isDone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_doneKey) ?? false;
    } catch (_) {
      return false;
    }
  }
}

/// First-run onboarding step: pick the delivery location before sign-up.
/// The choice is saved locally and applied to the profile after sign-up.
class OnboardingLocationScreen extends StatefulWidget {
  const OnboardingLocationScreen({
    super.key,
    required this.nextScreenBuilder,
  });

  final WidgetBuilder nextScreenBuilder;

  @override
  State<OnboardingLocationScreen> createState() =>
      _OnboardingLocationScreenState();
}

class _OnboardingLocationScreenState extends State<OnboardingLocationScreen> {
  LatLng _point = const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);
  String _address = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    final saved = await OnboardingPrefs.pendingLocation();
    if (!mounted || saved == null) return;
    setState(() {
      _point = LatLng(saved.lat, saved.lng);
      _address = saved.address;
    });
  }

  Future<void> _save({bool useDefault = false}) async {
    if (_saving) return;
    setState(() => _saving = true);
    final pt = useDefault
        ? const LatLng(AppConfig.defaultLat, AppConfig.defaultLng)
        : _point;
    final addr = useDefault
        ? AppConfig.defaultCityName
        : (_address.trim().isNotEmpty
            ? _address.trim()
            : AppConfig.defaultCityName);
    await OnboardingPrefs.saveLocation(pt.latitude, pt.longitude, addr);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: widget.nextScreenBuilder),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr('إعداد الموقع')),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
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
                    const Icon(Icons.location_searching_rounded,
                        color: AppTheme.primary, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        AppStrings.tr(
                            'حدد موقعك عبر GPS أو ابحث بذكاء عن أي مكان قريب أو اضغط على الخريطة. إن تخطيت ستكون الدار البيضاء هي الموقع الافتراضي.'),
                        style: const TextStyle(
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
                mapHeight: 320,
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
                  _saving
                      ? AppStrings.tr('جاري الحفظ...')
                      : AppStrings.tr('اعتماد هذا الموقع والمتابعة'),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _saving ? null : () => _save(useDefault: true),
                child: Text(AppStrings.tr('تخطي الآن')),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.tr(
                    'يمكنك تغيير موقعك في أي وقت من الإعدادات أو من الصفحة الرئيسية.'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// First-run onboarding step: choose the app appearance (system / light / dark).
/// The choice is saved immediately and can be changed later in settings.
class OnboardingThemeScreen extends StatefulWidget {
  const OnboardingThemeScreen({
    super.key,
    required this.nextScreenBuilder,
  });

  final WidgetBuilder nextScreenBuilder;

  @override
  State<OnboardingThemeScreen> createState() => _OnboardingThemeScreenState();
}

class _OnboardingThemeScreenState extends State<OnboardingThemeScreen> {
  ThemeMode _mode = ThemeController.instance.mode;
  bool _saving = false;

  Future<void> _select(ThemeMode mode) async {
    setState(() => _mode = mode);
    await ThemeController.instance.setMode(mode);
  }

  Future<void> _confirm() async {
    if (_saving) return;
    setState(() => _saving = true);
    await ThemeController.instance.setMode(_mode);
    await OnboardingPrefs.markDone();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: widget.nextScreenBuilder),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppStrings.tr('إعداد المظهر')),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                AppStrings.tr('اختر مظهر التطبيق'),
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.tr('يُحفظ اختيارك ويعود تلقائياً عند فتح التطبيق.'),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary(context),
                ),
              ),
              const SizedBox(height: 22),
              _ThemeOptionCard(
                icon: Icons.phone_android_rounded,
                label: AppStrings.tr('تلقائي (حسب الجهاز)'),
                selected: _mode == ThemeMode.system,
                onTap: () => _select(ThemeMode.system),
              ),
              const SizedBox(height: 12),
              _ThemeOptionCard(
                icon: Icons.light_mode_rounded,
                label: AppStrings.tr('نهاري'),
                selected: _mode == ThemeMode.light,
                onTap: () => _select(ThemeMode.light),
              ),
              const SizedBox(height: 12),
              _ThemeOptionCard(
                icon: Icons.dark_mode_rounded,
                label: AppStrings.tr('ليلي'),
                selected: _mode == ThemeMode.dark,
                onTap: () => _select(ThemeMode.dark),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: _saving ? null : _confirm,
                icon: const Icon(Icons.check_circle_rounded),
                label: Text(AppStrings.tr('حفظ ومتابعة')),
              ),
              const SizedBox(height: 10),
              Text(
                AppStrings.tr('يمكنك تغيير المظهر في أي وقت من الإعدادات.'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  const _ThemeOptionCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppTheme.softPrimary(context)
          : AppTheme.cardColor(context),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color:
                  selected ? AppTheme.primary : AppTheme.borderColor(context),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected
                    ? AppTheme.primary
                    : AppTheme.textSecondary(context),
                size: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? AppTheme.primary
                        : AppTheme.textPrimary(context),
                  ),
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected
                    ? AppTheme.primary
                    : AppTheme.textSecondary(context),
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
