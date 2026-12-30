import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../services/location_service.dart';
import '../services/smart_geocoding_service.dart';
import '../services/locale_controller.dart';

class SelectedPlace {
  const SelectedPlace({
    required this.point,
    required this.address,
  });

  final LatLng point;
  final String address;
}

/// High-precision crosshair OpenStreetMap picker (like Uber / Glovo / Google Maps):
/// - Fixed center pin eliminates tap-offset errors completely
/// - Smooth pan/drag + tap-to-jump + zoom (+/-) controls
/// - Biased Nominatim + Darija/Arabic/French/English smart search
/// - High-accuracy GPS lock showing live accuracy in meters (±X م)
class SmartMapPicker extends StatefulWidget {
  const SmartMapPicker({
    super.key,
    required this.initialPoint,
    this.initialAddress = '',
    required this.onChanged,
    this.mapHeight = 270,
  });

  final LatLng initialPoint;
  final String initialAddress;
  final ValueChanged<SelectedPlace> onChanged;
  final double mapHeight;

  @override
  State<SmartMapPicker> createState() => _SmartMapPickerState();
}

class _SmartMapPickerState extends State<SmartMapPicker> {
  final _mapCtrl = MapController();
  late final TextEditingController _searchCtrl;
  late LatLng _point;
  String _resolvedAddress = '';
  double? _gpsAccuracy;
  List<PlaceSuggestion> _suggestions = [];
  bool _searching = false;
  bool _locating = false;
  bool _resolving = false;
  bool _suppressNextMoveEvent = false;
  Timer? _searchDebounce;
  Timer? _reverseDebounce;

  @override
  void initState() {
    super.initState();
    _point = widget.initialPoint;
    _resolvedAddress = widget.initialAddress;
    _searchCtrl = TextEditingController(text: widget.initialAddress);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _reverseDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    final trimmed = value.trim();
    // Immediately propagate manual address edits so saving NEVER loses typed text.
    _resolvedAddress = trimmed;
    widget.onChanged(SelectedPlace(point: _point, address: trimmed));

    _searchDebounce?.cancel();
    if (trimmed.length < 2) {
      setState(() {
        _suggestions = [];
        _searching = false;
      });
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() => _searching = true);
      final found = await SmartGeocodingService.search(
        trimmed,
        biasCenter: _point,
      );
      if (!mounted) return;
      setState(() {
        _suggestions = found;
        _searching = false;
      });
    });
  }

  void _selectSuggestion(PlaceSuggestion s) {
    FocusScope.of(context).unfocus();
    _suppressNextMoveEvent = true;
    setState(() {
      _point = s.point;
      _resolvedAddress = s.fullAddress;
      _searchCtrl.text = s.fullAddress;
      _suggestions = [];
      _gpsAccuracy = null;
    });
    _mapCtrl.move(s.point, 16.5);
    widget.onChanged(SelectedPlace(point: _point, address: _resolvedAddress));
  }

  void _onMapPositionChanged(MapCamera camera, bool hasGesture) {
    if (!hasGesture) return;
    if (_suppressNextMoveEvent) {
      _suppressNextMoveEvent = false;
      return;
    }
    _point = camera.center;
    _gpsAccuracy = null;
    // Immediately notify parent of the new coordinates before reverse-geocode finishes.
    widget.onChanged(SelectedPlace(point: _point, address: _resolvedAddress));
    _reverseDebounce?.cancel();
    _reverseDebounce = Timer(const Duration(milliseconds: 500), () async {
      if (!mounted) return;
      await _resolveCenterAddress(_point);
    });
  }

  Future<void> _onMapTap(LatLng pt) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _point = pt;
      _suggestions = [];
      _gpsAccuracy = null;
    });
    _mapCtrl.move(pt, _mapCtrl.camera.zoom < 15.5 ? 16.0 : _mapCtrl.camera.zoom);
    await _resolveCenterAddress(pt);
  }

  Future<void> _resolveCenterAddress(LatLng pt) async {
    setState(() => _resolving = true);
    final addr = await SmartGeocodingService.reverseGeocode(pt);
    if (!mounted) return;
    setState(() {
      _resolvedAddress = addr;
      if (addr.trim().isNotEmpty) {
        _searchCtrl.text = addr;
      }
      _resolving = false;
    });
    widget.onChanged(SelectedPlace(point: pt, address: addr));
  }

  Future<void> _locateGps() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _locating = true;
      _suggestions = [];
    });
    final res = await LocationService.detectLocation();
    if (!mounted) return;
    if (!res.isRealGps) {
      setState(() => _locating = false);
      if (res.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.errorMessage!)),
        );
      }
      return;
    }
    _suppressNextMoveEvent = true;
    _point = res.point;
    _gpsAccuracy = res.accuracyMeters;
    _mapCtrl.move(res.point, 17.0);
    final addr = await SmartGeocodingService.reverseGeocode(res.point);
    if (!mounted) return;
    setState(() {
      _resolvedAddress = addr;
      _searchCtrl.text = addr;
      _locating = false;
    });
    widget.onChanged(SelectedPlace(point: _point, address: _resolvedAddress));
    if (res.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage!)),
      );
    }
  }

  void _zoomBy(double delta) {
    final nextZoom = (_mapCtrl.camera.zoom + delta).clamp(5.0, 19.0);
    _mapCtrl.move(_mapCtrl.camera.center, nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Smart search bar + GPS button
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: AppStrings.tr('ابحث بوصف أو شارع أو مكان قريب (مثال: المعاريف، Maarif...)'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : (_searchCtrl.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _suggestions = []);
                              },
                              icon: const Icon(Icons.close_rounded, size: 18),
                            )
                          : null),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 50,
              width: 50,
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _locating ? null : _locateGps,
                tooltip: AppStrings.tr('تحديد موقعي بدقة عبر GPS'),
                icon: _locating
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.my_location_rounded,
                        color: Colors.white),
              ),
            ),
          ],
        ),

        // Smart suggestions dropdown
        if (_suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            constraints: const BoxConstraints(maxHeight: 220),
            decoration: BoxDecoration(
              color: AppTheme.cardColor(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderColor(context)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(32),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _suggestions.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, idx) {
                final s = _suggestions[idx];
                return ListTile(
                  dense: true,
                  leading: Icon(
                    s.isLocalAlias
                        ? Icons.near_me_rounded
                        : Icons.location_on_outlined,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                  title: Text(
                    s.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: s.subtitle.isNotEmpty
                      ? Text(
                          s.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5),
                        )
                      : null,
                  onTap: () => _selectSuggestion(s),
                );
              },
            ),
          ),

        const SizedBox(height: 10),

        // Fixed Crosshair Map (EXACT center coordinate — zero pin offset error)
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: widget.mapHeight,
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.borderColor(context)),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapCtrl,
                  options: MapOptions(
                    initialCenter: _point,
                    initialZoom: 15.6,
                    onPositionChanged: _onMapPositionChanged,
                    onTap: (_, latLng) => _onMapTap(latLng),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.yallaeat.delivery',
                      maxZoom: 19,
                    ),
                  ],
                ),

                // Exact dead-center crosshair pin (tip sits precisely on center)
                IgnorePointer(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 36),
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: AppTheme.accent,
                            size: 46,
                            shadows: [
                              Shadow(color: Colors.black45, blurRadius: 8),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Small precision dot directly under exact center coordinate
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
                ),

                // Zoom controls (+ / -)
                Positioned(
                  right: 10,
                  bottom: 12,
                  child: Column(
                    children: [
                      _MapMiniBtn(
                        icon: Icons.add_rounded,
                        onTap: () => _zoomBy(1.0),
                      ),
                      const SizedBox(height: 6),
                      _MapMiniBtn(
                        icon: Icons.remove_rounded,
                        onTap: () => _zoomBy(-1.0),
                      ),
                    ],
                  ),
                ),

                // Accuracy / resolving badge
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor(context).withAlpha(235),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(25),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_resolving) ...[
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppStrings.tr('جاري تحديد العنوان...'),
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ] else if (_gpsAccuracy != null) ...[
                          const Icon(Icons.gps_fixed_rounded,
                              size: 13, color: AppTheme.success),
                          const SizedBox(width: 4),
                          Text(
                            AppStrings.tr('دقة GPS: ±{0} م', [_gpsAccuracy!.round()]),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.success,
                            ),
                          ),
                        ] else ...[
                          const Icon(Icons.pan_tool_alt_rounded,
                              size: 13, color: AppTheme.primary),
                          const SizedBox(width: 4),
                          Text(
                            AppStrings.tr('اسحب الخريطة لضبط النقطة بدقة'),
                            style: TextStyle(
                                fontSize: 10.5, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            const Icon(Icons.check_circle_outline_rounded,
                size: 15, color: AppTheme.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _resolvedAddress.isNotEmpty
                    ? _resolvedAddress
                    : AppStrings.tr('حرّك الخريطة أو اضغط GPS ({0} افتراضياً)', [AppConfig.defaultCityName]),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2, right: 21),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              '${_point.latitude.toStringAsFixed(5)}, ${_point.longitude.toStringAsFixed(5)}',
              style: TextStyle(
                fontSize: 10.5,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MapMiniBtn extends StatelessWidget {
  const _MapMiniBtn({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cardColor(context).withAlpha(240),
      elevation: 2,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icon,
            size: 20,
            color: AppTheme.textPrimary(context),
          ),
        ),
      ),
    );
  }
}
