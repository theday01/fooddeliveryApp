import '../models/meal.dart';
import '../models/restaurant.dart';

/// Multi-language and multi-dialect smart search engine (Arabic, Moroccan Darija,
/// French, English) with normalization and synonym expansion.
class SmartSearchService {
  SmartSearchService._();

  static final RegExp _tashkeel = RegExp(r'[\u064B-\u065F\u0670]');

  /// Synonym groups: if a query matches any term in a group, items matching any
  /// other term in the same group are also considered relevant.
  static const List<List<String>> _synonymGroups = [
    ['برجر', 'برغر', 'همبرغر', 'همبرجر', 'بيرغر', 'burger', 'hamburger', 'cheeseburger', 'سماش', 'smash'],
    ['بيتزا', 'پيتزا', 'بيزا', 'pizza', 'margherita', 'مارغريتا', 'مارجريتا', 'بيبروني', 'pepperoni'],
    ['مشاوي', 'شواء', 'كفتة', 'شقف', 'بولفاف', 'grill', 'grillade', 'bbq', 'kebab', 'كباب', 'brochette', 'بروشيت'],
    ['دجاج', 'جاج', 'فراخ', 'chicken', 'poulet', 'كرسبي', 'crispy', 'تندوري'],
    ['لحم', 'لحمة', 'بيف', 'عجل', 'غنم', 'beef', 'viande', 'meat', 'بكري'],
    ['طاجين', 'طاجن', 'tajine', 'tagine', 'برقوق', 'مغربي', 'marocain', 'moroccan'],
    ['كسكس', 'كسكسو', 'سكسو', 'couscous', 'طعام', 'تفاية'],
    ['سوشي', 'سوشى', 'رامن', 'آسيوي', 'ياباني', 'sushi', 'ramen', 'asian', 'maki', 'ماكي', 'سلمون', 'salmon'],
    ['شاورما', 'شوارما', 'شاورمة', 'راب', 'سندويش', 'ساندويتش', 'سندوتش', 'طاكوس', 'تاکوس', 'tacos', 'shawarma', 'wrap', 'sandwich', 'بانيني', 'panini'],
    ['سلطة', 'سلطات', 'شلاضة', 'صحي', 'healthy', 'salad', 'salade', 'دايت'],
    ['حلوى', 'حلويات', 'حلاوة', 'بسطيلة', 'كيك', 'كاطو', 'ديسير', 'dessert', 'cake', 'gateau', 'sweet', 'حلوة'],
    ['مشروب', 'مشروبات', 'عصير', 'عواصر', 'موهيتو', 'قهوة', 'شاي', 'اتاي', 'أتاي', 'drink', 'juice', 'jus', 'mojito', 'boisson', 'soda', 'ماء'],
    ['جبن', 'جبنة', 'فرماج', 'فروماج', 'cheese', 'fromage', 'موزاريلا', 'شيدر'],
    ['سمك', 'حوت', 'تونة', 'كروفيت', 'fish', 'poisson', 'seafood'],
    ['فطور', 'غداء', 'عشاء', 'breakfast', 'lunch', 'dinner', 'مأكولات', 'وجبة', 'اكلة', 'أكلة', 'ماكلة', 'ماكله'],
  ];

  static String normalize(String input) {
    var s = input.toLowerCase().trim();
    // Remove Arabic diacritics
    s = s.replaceAll(_tashkeel, '');
    // Unify Arabic letter variants
    s = s
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('پ', 'ب')
        .replaceAll('ڤ', 'ف')
        .replaceAll('گ', 'ك')
        .replaceAll('چ', 'ج')
        // Basic French accent folding
        .replaceAll('é', 'e')
        .replaceAll('è', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('ç', 'c')
        .replaceAll('ô', 'o')
        .replaceAll('î', 'i')
        .replaceAll('û', 'u');
    // Remove punctuation
    s = s.replaceAll(RegExp(r'[^\w\u0600-\u06FF\s]'), ' ');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static Set<String> _expandToken(String token) {
    final norm = normalize(token);
    if (norm.isEmpty) return const {};
    final expanded = <String>{norm};
    for (final group in _synonymGroups) {
      final normGroup = group.map(normalize).toList();
      if (normGroup.any((term) => term == norm || (norm.length >= 3 && term.contains(norm)) || (term.length >= 3 && norm.contains(term)))) {
        expanded.addAll(normGroup);
      }
    }
    return expanded;
  }

  static bool matchesMeal(Meal meal, Restaurant? restaurant, String rawQuery) {
    final q = normalize(rawQuery);
    if (q.isEmpty) return true;

    final haystack = normalize([
      meal.name,
      meal.description,
      ...meal.searchKeywords,
      if (restaurant != null) ...[
        restaurant.name,
        restaurant.description,
        restaurant.address,
        ...restaurant.searchKeywords,
      ],
    ].join(' '));

    final tokens = q.split(' ').where((t) => t.isNotEmpty).toList();
    for (final token in tokens) {
      final variants = _expandToken(token);
      final hit = variants.any((v) => haystack.contains(v));
      if (!hit) return false;
    }
    return true;
  }

  static bool matchesRestaurant(Restaurant restaurant, String rawQuery) {
    final q = normalize(rawQuery);
    if (q.isEmpty) return true;

    final haystack = normalize([
      restaurant.name,
      restaurant.description,
      restaurant.address,
      ...restaurant.searchKeywords,
    ].join(' '));

    final tokens = q.split(' ').where((t) => t.isNotEmpty).toList();
    for (final token in tokens) {
      final variants = _expandToken(token);
      final hit = variants.any((v) => haystack.contains(v));
      if (!hit) return false;
    }
    return true;
  }
}
