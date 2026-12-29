class MealCatalogEntry {
  const MealCatalogEntry({
    required this.name,
    required this.group,
    required this.keywords,
  });

  final String name;
  final String group;
  final List<String> keywords;
}

/// Ready-made global catalog of popular meal names across Moroccan, Arab,
/// European, American, Asian, and Dessert cuisines to speed up partner menu creation.
class GlobalMealCatalog {
  GlobalMealCatalog._();

  static const List<String> ramadanSlots = [
    'قبل أذان المغرب بـ 60 دقيقة',
    'قبل أذان المغرب بـ 30 دقيقة',
    'وقت أذان المغرب (الإفطار)',
    'بعد التراويح',
    'وجبة السحور',
  ];

  static const List<MealCatalogEntry> entries = [
    // برجر
    MealCatalogEntry(name: 'برجر كلاسيك لحم', group: 'برجر', keywords: ['burger', 'برغر', 'لحم', 'classic']),
    MealCatalogEntry(name: 'تشيز برجر مزدوج', group: 'برجر', keywords: ['cheeseburger', 'جبن', 'دبل', 'double']),
    MealCatalogEntry(name: 'سماش برجر', group: 'برجر', keywords: ['smash', 'burger', 'سماش']),
    MealCatalogEntry(name: 'كرسبي تشيكن برجر', group: 'برجر', keywords: ['chicken', 'دجاج', 'مقرمش', 'crispy']),
    MealCatalogEntry(name: 'برجر لحم مشوي بالباربكيو', group: 'برجر', keywords: ['bbq', 'باربكيو', 'برجر']),
    // بيتزا
    MealCatalogEntry(name: 'بيتزا مارغريتا', group: 'بيتزا', keywords: ['pizza', 'margherita', 'بيزا', 'فرماج']),
    MealCatalogEntry(name: 'بيتزا أربع أجبان', group: 'بيتزا', keywords: ['4 fromages', 'cheese', 'جبن', 'pizza']),
    MealCatalogEntry(name: 'بيتزا بيبروني', group: 'بيتزا', keywords: ['pepperoni', 'pizza', 'بيبروني']),
    MealCatalogEntry(name: 'بيتزا فواكه البحر', group: 'بيتزا', keywords: ['fruits de mer', 'seafood', 'سمك', 'pizza']),
    MealCatalogEntry(name: 'بيتزا دجاج بالباربكيو', group: 'بيتزا', keywords: ['chicken bbq', 'دجاج', 'pizza']),
    MealCatalogEntry(name: 'بيتزا طون بالزيتون', group: 'بيتزا', keywords: ['thon', 'tuna', 'تونة', 'pizza']),
    MealCatalogEntry(name: 'كالزوني إيطالي', group: 'بيتزا', keywords: ['calzone', 'كالزوني', 'pizza']),
    // تاكوس وبانيني وسندويتش
    MealCatalogEntry(name: 'تاكوس دجاج', group: 'تاكوس وسندويتش', keywords: ['tacos', 'poulet', 'دجاج', 'تاكوس']),
    MealCatalogEntry(name: 'تاكوس ميكست', group: 'تاكوس وسندويتش', keywords: ['tacos mixte', 'ميكست', 'لحم ودجاج']),
    MealCatalogEntry(name: 'تاكوس كفتة', group: 'تاكوس وسندويتش', keywords: ['tacos kefta', 'كفتة']),
    MealCatalogEntry(name: 'بانيني دجاج بالفرماج', group: 'تاكوس وسندويتش', keywords: ['panini', 'بانيني', 'poulet', 'fromage']),
    MealCatalogEntry(name: 'بانيني كفتة', group: 'تاكوس وسندويتش', keywords: ['panini kefta', 'بانيني', 'كفتة']),
    MealCatalogEntry(name: 'بانيني ميكست', group: 'تاكوس وسندويتش', keywords: ['panini mixte', 'بانيني']),
    MealCatalogEntry(name: 'شاورما دجاج', group: 'تاكوس وسندويتش', keywords: ['shawarma', 'chawarma', 'شاورما', 'دجاج']),
    MealCatalogEntry(name: 'شاورما لحم', group: 'تاكوس وسندويتش', keywords: ['shawarma', 'لحم', 'kebab']),
    MealCatalogEntry(name: 'كباب تركي', group: 'تاكوس وسندويتش', keywords: ['kebab', 'كباب', 'doner']),
    MealCatalogEntry(name: 'هوت دوغ', group: 'تاكوس وسندويتش', keywords: ['hot dog', 'سندويتش']),
    MealCatalogEntry(name: 'كلوب سندويتش', group: 'تاكوس وسندويتش', keywords: ['club sandwich', 'كلوب']),
    MealCatalogEntry(name: 'فاهيتا دجاج', group: 'تاكوس وسندويتش', keywords: ['fajita', 'فاهيتا', 'دجاج']),
    MealCatalogEntry(name: 'راب سيزر دجاج', group: 'تاكوس وسندويتش', keywords: ['wrap', 'راب', 'caesar']),
    // أطباق مغربية
    MealCatalogEntry(name: 'طاجين اللحم بالبرقوق واللوز', group: 'أطباق مغربية', keywords: ['tajine', 'طاجين', 'برقوق', 'لحم']),
    MealCatalogEntry(name: 'طاجين الدجاج بالزيتون والحامض', group: 'أطباق مغربية', keywords: ['tajine poulet', 'دجاج', 'زيتون']),
    MealCatalogEntry(name: 'طاجين الكفتة بمطيشة والبيض', group: 'أطباق مغربية', keywords: ['tajine kefta', 'كفتة']),
    MealCatalogEntry(name: 'كسكس ملكي بالسبع خضار', group: 'أطباق مغربية', keywords: ['couscous', 'كسكسو', 'مغربي']),
    MealCatalogEntry(name: 'بسطيلة دجاج باللوز', group: 'أطباق مغربية', keywords: ['pastilla', 'بسطيلة', 'دجاج']),
    MealCatalogEntry(name: 'بسطيلة الحوت وفواكه البحر', group: 'أطباق مغربية', keywords: ['pastilla poisson', 'بسطيلة', 'سمك']),
    MealCatalogEntry(name: 'رفيسة مغربية بالدجاج البلدي', group: 'أطباق مغربية', keywords: ['rfissa', 'رفيسة', 'تريد']),
    MealCatalogEntry(name: 'طنجية مراكشية', group: 'أطباق مغربية', keywords: ['tanjia', 'طنجية', 'لحم']),
    // رمضانيات
    MealCatalogEntry(name: 'حريرة مغربية أصيلة', group: 'رمضان', keywords: ['harira', 'حريرة', 'شوربة', 'رمضان']),
    MealCatalogEntry(name: 'بوكس إفطار رمضاني كامل', group: 'رمضان', keywords: ['ftour', 'فطور', 'رمضان', 'بوكس']),
    MealCatalogEntry(name: 'شباكية مغربية بالعسل واللوز', group: 'رمضان', keywords: ['chebakia', 'شباكية', 'رمضان', 'حلويات']),
    MealCatalogEntry(name: 'سلو / سفوف مغربي', group: 'رمضان', keywords: ['sellou', 'sfouf', 'سلو', 'سفوف', 'رمضان']),
    MealCatalogEntry(name: 'بريوات باللوز أو الكفتة', group: 'رمضان', keywords: ['briouate', 'بريوات', 'مملحات', 'رمضان']),
    MealCatalogEntry(name: 'مسمن وبغرير معسل', group: 'رمضان', keywords: ['msemen', 'baghrir', 'مسمن', 'بغرير', 'فطور']),
    MealCatalogEntry(name: 'وجبة سحور خفيفة ومتوازنة', group: 'رمضان', keywords: ['suhoor', 'سحور', 'رمضان']),
    MealCatalogEntry(name: 'تمر معمر باللوز والجوز', group: 'رمضان', keywords: ['dattes', 'تمر', 'إفطار', 'رمضان']),
    // مشاوي
    MealCatalogEntry(name: 'طبق مشاوي ملكي مشكل', group: 'مشاوي', keywords: ['grill', 'مشاوي', 'chwa', 'كفتة']),
    MealCatalogEntry(name: 'قطبان لحم غنم', group: 'مشاوي', keywords: ['brochettes', 'قطبان', 'شواء']),
    MealCatalogEntry(name: 'قطبان دجاج متبل', group: 'مشاوي', keywords: ['brochettes poulet', 'قطبان', 'دجاج']),
    MealCatalogEntry(name: 'كفتة مشوية على الفحم', group: 'مشاوي', keywords: ['kefta', 'كفتة', 'مشوية']),
    MealCatalogEntry(name: 'دجاج مشوي كامل', group: 'مشاوي', keywords: ['poulet roti', 'دجاج محمر', 'شواية']),
    MealCatalogEntry(name: 'ريش غنم مشوية', group: 'مشاوي', keywords: ['cotelettes', 'ريش', 'غنم']),
    // سوشي وآسيوي
    MealCatalogEntry(name: 'سوشي سلمون ماكي', group: 'سوشي وآسيوي', keywords: ['sushi', 'maki', 'سوشي', 'سلمون']),
    MealCatalogEntry(name: 'سوشي كاليفورنيا رول', group: 'سوشي وآسيوي', keywords: ['california', 'sushi', 'سوشي']),
    MealCatalogEntry(name: 'بوكس سوشي مشكل (24 قطعة)', group: 'سوشي وآسيوي', keywords: ['sushi box', 'بوكس سوشي']),
    MealCatalogEntry(name: 'رامن ياباني', group: 'سوشي وآسيوي', keywords: ['ramen', 'رامن', 'noodles']),
    MealCatalogEntry(name: 'نودلز دجاج ووك', group: 'سوشي وآسيوي', keywords: ['wok', 'noodles', 'نودلز']),
    MealCatalogEntry(name: 'أرز مقلي صيني', group: 'سوشي وآسيوي', keywords: ['fried rice', 'riz cantonnais', 'أرز']),
    MealCatalogEntry(name: 'ديم سام / نيم مقرمش', group: 'سوشي وآسيوي', keywords: ['nems', 'dim sum', 'نيم']),
    // معكرونة وإيطالي
    MealCatalogEntry(name: 'باستا بولونيز', group: 'معكرونة وإيطالي', keywords: ['pasta', 'bolognese', 'باستا', 'مكرونة']),
    MealCatalogEntry(name: 'باستا ألفريدو بالدجاج', group: 'معكرونة وإيطالي', keywords: ['alfredo', 'pasta', 'كريمة', 'دجاج']),
    MealCatalogEntry(name: 'لازانيا باللحم والجبن', group: 'معكرونة وإيطالي', keywords: ['lasagna', 'لازانيا']),
    MealCatalogEntry(name: 'ريزوتو بالفطر', group: 'معكرونة وإيطالي', keywords: ['risotto', 'ريزوتو']),
    MealCatalogEntry(name: 'باستا فواكه البحر', group: 'معكرونة وإيطالي', keywords: ['pasta seafood', 'فواكه البحر']),
    // دجاج ومقليات
    MealCatalogEntry(name: 'دجاج بروستد مقرمش', group: 'دجاج ومقليات', keywords: ['broasted', 'fried chicken', 'بروستد']),
    MealCatalogEntry(name: 'ناغتس دجاج', group: 'دجاج ومقليات', keywords: ['nuggets', 'ناغتس']),
    MealCatalogEntry(name: 'تندرز دجاج كرسبي', group: 'دجاج ومقليات', keywords: ['tenders', 'تندرز']),
    MealCatalogEntry(name: 'أجنحة دجاج بالباربكيو', group: 'دجاج ومقليات', keywords: ['wings', 'أجنحة']),
    MealCatalogEntry(name: 'بطاطس مقلية بالجبن', group: 'دجاج ومقليات', keywords: ['fries', 'frites', 'بطاطس']),
    // أسماك
    MealCatalogEntry(name: 'بلاطو سمك مقلي مشكل', group: 'أسماك', keywords: ['poisson', 'سمك', 'حوت', 'friture']),
    MealCatalogEntry(name: 'كلامار مقرمش', group: 'أسماك', keywords: ['calamar', 'كلامار']),
    MealCatalogEntry(name: 'قمرون بيل بيل', group: 'أسماك', keywords: ['crevettes pil pil', 'كروفيت']),
    MealCatalogEntry(name: 'فيليه سلمون مشوي', group: 'أسماك', keywords: ['saumon', 'سلمون']),
    // عالمي ومتنوع
    MealCatalogEntry(name: 'برياني دجاج هندي', group: 'عالمي', keywords: ['biryani', 'برياني', 'هندي']),
    MealCatalogEntry(name: 'تشكن تيكا ماسالا', group: 'عالمي', keywords: ['tikka masala', 'هندي']),
    MealCatalogEntry(name: 'بوريتو مكسيكي', group: 'عالمي', keywords: ['burrito', 'مكسيكي']),
    MealCatalogEntry(name: 'كيساديا دجاج وجبن', group: 'عالمي', keywords: ['quesadilla', 'كيساديا']),
    MealCatalogEntry(name: 'حمص وفلافل شامية', group: 'عالمي', keywords: ['falafel', 'hummus', 'فلافل', 'حمص']),
    MealCatalogEntry(name: 'منسف أو كبسة لحم', group: 'عالمي', keywords: ['kabsa', 'كبسة', 'أرز']),
    // سلطات وصحي
    MealCatalogEntry(name: 'سلطة سيزر دجاج', group: 'سلطات وصحي', keywords: ['caesar', 'salade', 'سلطة']),
    MealCatalogEntry(name: 'سلطة مغربية منعشة', group: 'سلطات وصحي', keywords: ['salade marocaine', 'سلطة']),
    MealCatalogEntry(name: 'بوكي بول سلمون', group: 'سلطات وصحي', keywords: ['poke bowl', 'بوكي', 'healthy']),
    // حلويات
    MealCatalogEntry(name: 'كريب نوتيلا وموز', group: 'حلويات', keywords: ['crepe', 'كريب', 'nutella', 'شوكولاتة']),
    MealCatalogEntry(name: 'وافل بلجيكي بالشوكولاتة', group: 'حلويات', keywords: ['waffle', 'وافل']),
    MealCatalogEntry(name: 'بانكيك بالعسل والفواكه', group: 'حلويات', keywords: ['pancake', 'بانكيك']),
    MealCatalogEntry(name: 'تيراميسو إيطالي', group: 'حلويات', keywords: ['tiramisu', 'تيراميسو']),
    MealCatalogEntry(name: 'تشيزكيك فراولة', group: 'حلويات', keywords: ['cheesecake', 'تشيزكيك']),
    MealCatalogEntry(name: 'فوندان شوكولاتة', group: 'حلويات', keywords: ['fondant', 'chocolate', 'كيك']),
    MealCatalogEntry(name: 'حلويات مغربية مشكلة', group: 'حلويات', keywords: ['gateaux marocains', 'حلوى']),
    // مشروبات
    MealCatalogEntry(name: 'عصير أفوكادو باللوز والعسل', group: 'مشروبات', keywords: ['avocat', 'عصير', 'زعزع']),
    MealCatalogEntry(name: 'زعزع ملكي', group: 'مشروبات', keywords: ['zaazaa', 'زعزع', 'عصير']),
    MealCatalogEntry(name: 'عصير برتقال طازج', group: 'مشروبات', keywords: ['orange', 'عصير', 'برتقال']),
    MealCatalogEntry(name: 'موهيتو منعش', group: 'مشروبات', keywords: ['mojito', 'موهيتو']),
    MealCatalogEntry(name: 'ميلك شيك شوكولاتة / فانيلا', group: 'مشروبات', keywords: ['milkshake', 'ميلك شيك']),
    MealCatalogEntry(name: 'قهوة لاتيه / كابتشينو', group: 'مشروبات', keywords: ['coffee', 'latte', 'cappuccino', 'قهوة']),
    MealCatalogEntry(name: 'أتاي مغربي بالنعناع', group: 'مشروبات', keywords: ['the', 'atay', 'أتاي', 'شاي']),
  ];

  static List<String> get groups {
    final seen = <String>{};
    final result = <String>[];
    for (final e in entries) {
      if (seen.add(e.group)) result.add(e.group);
    }
    return result;
  }
}
