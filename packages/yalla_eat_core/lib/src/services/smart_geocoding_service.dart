import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'smart_search_service.dart';

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.title,
    required this.subtitle,
    required this.point,
    this.isLocalAlias = false,
  });

  final String title;
  final String subtitle;
  final LatLng point;
  final bool isLocalAlias;

  String get fullAddress =>
      subtitle.isNotEmpty ? '$title، $subtitle' : title;
}

/// High-accuracy smart geocoding & fuzzy landmark search (OpenStreetMap Nominatim
/// biased around current map center + rich Arabic/Darija/French/English landmarks).
class SmartGeocodingService {
  SmartGeocodingService._();

  static const _headers = {
    'User-Agent': 'YallaEatDeliveryApp/2.2 (contact@yallaeat.ma)',
    'Accept-Language': 'ar,fr,en',
  };

  static const List<
      ({String title, String subtitle, LatLng point, List<String> aliases})>
      _localLandmarks = [
    (
      title: 'المعاريف - توين سنتر',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5883, -7.6320),
      aliases: ['معاريف', 'المعاريف', 'maarif', 'twin center', 'التوين', 'توين سنتر', 'حدا توين', 'قرب توين', 'شارع أنفا', 'انفا', 'anfa'],
    ),
    (
      title: 'عين الذياب - الكورنيش',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5950, -7.6690),
      aliases: ['عين دياب', 'عين الذياب', 'ain diab', 'corniche', 'كورنيش', 'موروكو مول', 'morocco mall', 'البحر', 'حدا البحر', 'لأكوت'],
    ),
    (
      title: 'ساحة محمد الخامس',
      subtitle: 'وسط المدينة، الدار البيضاء',
      point: LatLng(33.5898, -7.6186),
      aliases: ['محمد الخامس', 'ساحة محمد الخامس', 'centre ville', 'وسط المدينة', 'السنتر', 'ساحة الحمام', 'place mohammed v'],
    ),
    (
      title: 'مسجد الحسن الثاني',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.6085, -7.6326),
      aliases: ['مسجد الحسن الثاني', 'جامع الحسن الثاني', 'الجامع الكبير', 'حسن التاني', 'hassan 2', 'mosquee hassan ii'],
    ),
    (
      title: 'حي غوتييه - الزرقطوني',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5841, -7.6295),
      aliases: ['غوتييه', 'gauthier', 'زرقطوني', 'الزرقطوني', 'zerktouni', 'ساحة 16 نونبر'],
    ),
    (
      title: 'حي بوركون',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5934, -7.6416),
      aliases: ['بوركون', 'بورگون', 'bourgogne', 'يعقوب المنصور', 'شاطو'],
    ),
    (
      title: 'حي عبد المومن',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5680, -7.6240),
      aliases: ['عبد المومن', 'عبدالمومن', 'abdelmoumen', 'نخيل', 'palmier', 'بالمي'],
    ),
    (
      title: 'حي الألفة',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5498, -7.6652),
      aliases: ['الالفة', 'الألفة', 'الولفة', 'oulfa'],
    ),
    (
      title: 'سيدي معروف - كازا نيرشور',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5270, -7.6460),
      aliases: ['سيدي معروف', 'sidi maarouf', 'كازانيرشور', 'casanearshore', 'technopark', 'تكنوبارك'],
    ),
    (
      title: 'حي السلامة - مولاي رشيد',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5612, -7.5608),
      aliases: ['الحي المحمدي', 'مولاي رشيد', 'حي السلامة', 'sbata', 'سباتة', 'hay mohammadi'],
    ),
    (
      title: 'عين السبع',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.6061, -7.5349),
      aliases: ['عين السبع', 'ain sebaa', 'مارجان عين السبع', 'البرنوصي', 'bernoussi'],
    ),
    (
      title: 'سيدي عثمان',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5653, -7.5486),
      aliases: ['سيدي عثمان', 'sidi othmane', 'طريق مديونة'],
    ),
    (
      title: 'حي درب السلطان',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5738, -7.6063),
      aliases: ['درب السلطان', 'derb sultan', 'كراج علال', 'قريعة', 'القريعة'],
    ),
    (
      title: 'محطة كازا فواياجور',
      subtitle: 'الدار البيضاء',
      point: LatLng(33.5900, -7.5903),
      aliases: ['كازا فواياجور', 'casa voyageurs', 'المحطة', 'محطة القطار', 'لغار', 'gare', 'بلفيدير', 'belvedere'],
    ),
    (
      title: 'الرباط - أكدال',
      subtitle: 'الرباط',
      point: LatLng(33.9985, -6.8498),
      aliases: ['الرباط', 'رباط', 'rabat', 'أكدال', 'اكدال', 'agdal', 'حسان', 'hassan'],
    ),
    (
      title: 'سلا - وسط المدينة',
      subtitle: 'سلا',
      point: LatLng(34.0531, -6.7985),
      aliases: ['سلا', 'sale', 'تابريكت', 'بطانة', 'حي السلام سلا'],
    ),
    (
      title: 'المحمدية - وسط المدينة',
      subtitle: 'المحمدية',
      point: LatLng(33.6866, -7.3829),
      aliases: ['المحمدية', 'محمدية', 'mohammedia', 'بلاز', 'القصبة'],
    ),
    (
      title: 'مراكش - جليز',
      subtitle: 'مراكش',
      point: LatLng(31.6350, -8.0120),
      aliases: ['مراكش', 'marrakech', 'جليز', 'كليز', 'gueliz', 'جامع الفنا', 'jemaa el fna'],
    ),
    (
      title: 'طنجة - وسط المدينة',
      subtitle: 'طنجة',
      point: LatLng(35.7767, -5.8039),
      aliases: ['طنجة', 'طنجه', 'tanger', 'tangier', 'مالاباطا', 'malabata'],
    ),
    (
      title: 'فاس - المدينة الجديدة',
      subtitle: 'فاس',
      point: LatLng(34.0331, -5.0003),
      aliases: ['فاس', 'fes', 'fez', 'اطلس', 'أطلس'],
    ),
    (
      title: 'أكادير - وسط المدينة',
      subtitle: 'أكادير',
      point: LatLng(30.4278, -9.5981),
      aliases: ['اكادير', 'أكادير', 'agadir', 'تالبورجت', 'مارينا اكادير'],
    ),
    (
      title: 'القنيطرة - وسط المدينة',
      subtitle: 'القنيطرة',
      point: LatLng(34.2610, -6.5802),
      aliases: ['القنيطرة', 'قنيطرة', 'kenitra', 'مهدية'],
    ),
    (
      title: 'مكناس - حمرية',
      subtitle: 'مكناس',
      point: LatLng(33.8935, -5.5473),
      aliases: ['مكناس', 'meknes', 'حمرية', 'hamria'],
    ),
    (
      title: 'وجدة - وسط المدينة',
      subtitle: 'وجدة',
      point: LatLng(34.6814, -1.9086),
      aliases: ['وجدة', 'oujda'],
    ),
    (
      title: 'تطوان - وسط المدينة',
      subtitle: 'تطوان',
      point: LatLng(35.5889, -5.3626),
      aliases: ['تطوان', 'tetouan', 'مارتيل', 'martil'],
    ),
  ];

  static String _cleanVagueQuery(String raw) {
    var q = SmartSearchService.normalize(raw);
    const fillers = [
      'قرب ', 'قريب من ', 'قريب ل ', 'حدا ', 'بالقرب من ', 'بجانب ', 'مقابل ',
      'وسط ', 'حي ', 'شارع ', 'زنقه ', 'درب ', 'منطقه ', 'جهه ', 'قدام ', 'ورا ',
      'pres de ', 'proche de ', 'a cote de ', 'near ', 'next to ', 'close to ',
    ];
    for (final f in fillers) {
      if (q.startsWith(f)) {
        q = q.substring(f.length).trim();
      }
    }
    return q;
  }

  static Future<List<PlaceSuggestion>> search(
    String rawQuery, {
    LatLng? biasCenter,
  }) async {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return [];

    final normQuery = SmartSearchService.normalize(trimmed);
    final cleanedQuery = _cleanVagueQuery(trimmed);
    final results = <PlaceSuggestion>[];
    final seen = <String>{};

    // 1. Live OpenStreetMap Nominatim results first (most precise streets/buildings)
    final searchTerm = cleanedQuery.isNotEmpty ? cleanedQuery : trimmed;
    try {
      final params = <String, String>{
        'q': searchTerm,
        'format': 'jsonv2',
        'addressdetails': '1',
        'limit': '8',
        'countrycodes': 'ma',
      };
      if (biasCenter != null) {
        final left = biasCenter.longitude - 0.35;
        final right = biasCenter.longitude + 0.35;
        final top = biasCenter.latitude + 0.35;
        final bottom = biasCenter.latitude - 0.35;
        params['viewbox'] = '$left,$top,$right,$bottom';
        params['bounded'] = '0';
      }
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', params);
      final resp = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 7));

      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is! Map) continue;
            final lat = double.tryParse(item['lat']?.toString() ?? '');
            final lon = double.tryParse(item['lon']?.toString() ?? '');
            if (lat == null || lon == null) continue;
            final key = '${lat.toStringAsFixed(3)}_${lon.toStringAsFixed(3)}';
            if (seen.contains(key)) continue;
            seen.add(key);

            final addr = item['address'];
            String title = '';
            String subtitle = '';
            if (addr is Map) {
              final road = (addr['road'] ?? addr['pedestrian'] ?? '').toString();
              final suburb = (addr['suburb'] ??
                      addr['neighbourhood'] ??
                      addr['quarter'] ??
                      '')
                  .toString();
              final city = (addr['city'] ??
                      addr['town'] ??
                      addr['village'] ??
                      addr['state'] ??
                      '')
                  .toString();
              final placeName = (item['name'] ?? '').toString().trim();
              title = placeName.isNotEmpty
                  ? placeName
                  : (road.isNotEmpty ? road : (suburb.isNotEmpty ? suburb : city));
              subtitle = [
                if (road.isNotEmpty && road != title) road,
                if (suburb.isNotEmpty && suburb != title) suburb,
                if (city.isNotEmpty && city != title) city,
              ].join('، ');
            } else {
              final display = (item['display_name'] ?? '').toString();
              final parts = display.split(',').map((e) => e.trim()).toList();
              title = parts.isNotEmpty ? parts.first : display;
              subtitle = parts.skip(1).take(2).join('، ');
            }

            results.add(PlaceSuggestion(
              title: title,
              subtitle: subtitle,
              point: LatLng(lat, lon),
            ));
          }
        }
      }
    } catch (_) {}

    // 2. Append smart local landmarks (handles Moroccan Darija & vague queries)
    for (final lm in _localLandmarks) {
      final haystack = SmartSearchService.normalize(
        '${lm.title} ${lm.subtitle} ${lm.aliases.join(' ')}',
      );
      final hit = haystack.contains(normQuery) ||
          (cleanedQuery.length >= 2 && haystack.contains(cleanedQuery)) ||
          lm.aliases.any((a) {
            final na = SmartSearchService.normalize(a);
            return na.length >= 3 &&
                (normQuery.contains(na) || cleanedQuery.contains(na));
          });
      if (hit) {
        final key =
            '${lm.point.latitude.toStringAsFixed(3)}_${lm.point.longitude.toStringAsFixed(3)}';
        if (!seen.contains(key)) {
          seen.add(key);
          results.add(PlaceSuggestion(
            title: lm.title,
            subtitle: lm.subtitle,
            point: lm.point,
            isLocalAlias: true,
          ));
        }
      }
    }

    return results.take(8).toList();
  }

  static Future<String> reverseGeocode(LatLng point) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': point.latitude.toStringAsFixed(6),
        'lon': point.longitude.toStringAsFixed(6),
        'format': 'jsonv2',
        'zoom': '18',
        'addressdetails': '1',
      });
      final resp = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        if (decoded is Map) {
          final addr = decoded['address'];
          if (addr is Map) {
            final house = (addr['house_number'] ?? '').toString();
            final road = (addr['road'] ?? addr['pedestrian'] ?? '').toString();
            final roadLine = [road, house].where((e) => e.trim().isNotEmpty).join(' ');
            final area = (addr['suburb'] ??
                    addr['neighbourhood'] ??
                    addr['quarter'] ??
                    '')
                .toString();
            final city = (addr['city'] ??
                    addr['town'] ??
                    addr['village'] ??
                    addr['state'] ??
                    '')
                .toString();
            final parts = [roadLine, area, city]
                .where((p) => p.trim().isNotEmpty)
                .toList();
            if (parts.isNotEmpty) return parts.join('، ');
          }
          final display = decoded['display_name']?.toString() ?? '';
          if (display.isNotEmpty) {
            return display.split(',').take(3).map((e) => e.trim()).join('، ');
          }
        }
      }
    } catch (_) {}

    return '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}';
  }
}
