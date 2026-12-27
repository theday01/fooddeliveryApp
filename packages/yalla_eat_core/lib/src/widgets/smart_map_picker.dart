import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../services/location_service.dart';
import '../services/smart_geocoding_service.dart';
import 'tracking_map.dart';

class SelectedPlace {
  const SelectedPlace({
    required this.point,
    required this.address,
  });

  final LatLng point;
  final String address;
}

/// Smart OpenStreetMap picker with:
/// - Multi-dialect/fuzzy landmark search (Arabic, Darija, French, English)
/// - One-tap GPS auto-locate with permission check
/// - Interactive tap-to-pin map with reverse geocoding
class SmartMapPicker extends StatefulWidget {
  const SmartMapPicker({
    super.key,
    required this.initialPoint,
    this.initialAddress = '',
    required this.onChanged,
    this.mapHeight = 250,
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
  List<PlaceSuggestion> _suggestions = [];
  bool _searching = false;
  bool _locating = false;
  bool _resolving = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _point = widget.initialPoint;
    _resolvedAddress = widget.initialAddress;
    _searchCtrl = TextEditingController(text: widget.initialAddress);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _suggestions = [];
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() => _searching = true);
      final found = await SmartGeocodingService.search(value);
      if (!mounted) return;
      setState(() {
        _suggestions = found;
        _searching = false;
      });
    });
  }

  void _selectSuggestion(PlaceSuggestion s) {
    FocusScope.of(context).unfocus();
    setState(() {
      _point = s.point;
      _resolvedAddress = s.fullAddress;
      _searchCtrl.text = s.fullAddress;
      _suggestions = [];
    });
    _mapCtrl.move(s.point, 15.2);
    widget.onChanged(SelectedPlace(point: _point, address: _resolvedAddress));
  }

  Future<void> _onMapTap(LatLng pt) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _point = pt;
      _suggestions = [];
      _resolving = true;
    });
    final addr = await SmartGeocodingService.reverseGeocode(pt);
    if (!mounted) return;
    setState(() {
      _resolvedAddress = addr;
      _searchCtrl.text = addr;
      _resolving = false;
    });
    widget.onChanged(SelectedPlace(point: _point, address: _resolvedAddress));
  }

  Future<void> _locateGps() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _locating = true;
      _suggestions = [];
    });
    final res = await LocationService.detectLocation();
    if (!mounted) return;
    if (!res.isRealGps && res.errorMessage != null) {
      setState(() => _locating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.errorMessage!)),
      );
      return;
    }
    final addr = await SmartGeocodingService.reverseGeocode(res.point);
    if (!mounted) return;
    setState(() {
      _point = res.point;
      _resolvedAddress = addr;
      _searchCtrl.text = addr;
      _locating = false;
    });
    _mapCtrl.move(res.point, 15.6);
    widget.onChanged(SelectedPlace(point: _point, address: _resolvedAddress));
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
                  hintText: 'ابحث بوصف أو مكان قريب (مثال: حدا توين سنتر، Maarif...)',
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
                tooltip: 'تحديد موقعي عبر GPS',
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
            constraints: const BoxConstraints(maxHeight: 210),
            decoration: BoxDecoration(
              color: AppTheme.cardColor(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderColor(context)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(24),
                  blurRadius: 10,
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
        Stack(
          children: [
            TrackingMapWidget(
              mapController: _mapCtrl,
              height: widget.mapHeight,
              pickedPoint: _point,
              onTapLocation: _onMapTap,
              zoom: 14.2,
            ),
            if (_resolving)
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.cardColor(context).withAlpha(235),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'جاري قراءة العنوان...',
                        style: TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.touch_app_rounded,
                size: 14, color: AppTheme.primary),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                _resolvedAddress.isNotEmpty
                    ? _resolvedAddress
                    : 'اضغط على الخريطة أو استخدم GPS أو ابحث أعلاه (${AppConfig.defaultCityName} افتراضياً)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
