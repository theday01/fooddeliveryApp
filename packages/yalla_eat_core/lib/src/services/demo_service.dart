import 'dart:async';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../models/app_notification.dart';
import '../models/cart_item.dart';
import '../models/driver_finance.dart';
import '../models/driver_location.dart';
import '../models/meal.dart';
import '../models/meal_category.dart';
import '../models/order_item.dart';
import '../models/order_model.dart';
import '../models/platform_settings.dart';
import '../models/referral_model.dart';
import '../models/restaurant.dart';
import '../models/review_model.dart';
import '../models/user_profile.dart';
import '../models/wallet_models.dart';
import 'backend_service.dart';
import 'locale_controller.dart';

class DemoBackendService implements BackendService {
  DemoBackendService() {
    _seedInitialData();
  }

  final _uuid = const Uuid();
  UserProfile? _currentUser;

  final List<MealCategory> _categories = [];
  final List<Restaurant> _restaurants = [];
  final List<Meal> _meals = [];
  final List<OrderModel> _orders = [];
  final List<ReviewModel> _reviews = [];
  final List<AppNotification> _notifications = [];
  final Map<String, DriverLocation> _driverLocations = {};
  final Map<String, Set<String>> _favRestaurantsByUser = {};
  final Map<String, Set<String>> _favMealsByUser = {};
  final List<WalletTopUpRequest> _topUpRequests = [];
  final List<WalletTransaction> _walletTransactions = [];
  final List<DriverPayout> _driverPayouts = [];

  final _mealsCtrl = StreamController<List<Meal>>.broadcast();
  final _restaurantsCtrl = StreamController<List<Restaurant>>.broadcast();
  final _ordersCtrl = StreamController<List<OrderModel>>.broadcast();
  final _notificationsCtrl =
      StreamController<List<AppNotification>>.broadcast();
  final _locationCtrl = StreamController<DriverLocation?>.broadcast();

  static const String _demoDriverId = 'demo-driver-1';
  static const String _demoCustomerId = 'demo-customer-1';
  static const String _demoOwnerId = 'demo-owner-1';

  @override
  bool get isDemoMode => true;

  @override
  UserProfile? get currentUser => _currentUser;

  void _seedInitialData() {
    _categories.addAll(const [
      MealCategory(id: 'cat-1', name: 'برجر', iconName: 'lunch_dining', sortOrder: 1),
      MealCategory(id: 'cat-2', name: 'بيتزا', iconName: 'local_pizza', sortOrder: 2),
      MealCategory(id: 'cat-3', name: 'مشاوي', iconName: 'outdoor_grill', sortOrder: 3),
      MealCategory(id: 'cat-4', name: 'أطباق مغربية', iconName: 'soup_kitchen', sortOrder: 4),
      MealCategory(id: 'cat-5', name: 'سوشي وآسيوي', iconName: 'ramen_dining', sortOrder: 5),
      MealCategory(id: 'cat-6', name: 'شاورما', iconName: 'bakery_dining', sortOrder: 6),
      MealCategory(id: 'cat-7', name: 'حلويات', iconName: 'cake', sortOrder: 7),
      MealCategory(id: 'cat-8', name: 'مشروبات', iconName: 'local_cafe', sortOrder: 8),
    ]);

    _restaurants.addAll(const [
      Restaurant(
        id: 'rest-1',
        ownerId: _demoOwnerId,
        name: 'مطعم دار الضيافة',
        description: 'أشهى الأطباق المغربية التقليدية والمشاوي الفاخرة المحضرة يومياً على الفحم.',
        phone: '0661123456',
        address: 'شارع أنفا، المعاريف، الدار البيضاء',
        latitude: 33.5883,
        longitude: -7.6320,
        imageUrl: 'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800&q=80',
        coverUrl: 'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=1200&q=80',
        searchKeywords: ['مغربي', 'طاجين', 'مشاوي', 'tajine', 'grill', 'marocain', 'معاريف'],
        isOpen: true,
        deliveryFee: 15,
        avgPrepMinutes: 25,
        ratingAvg: 4.9,
        ratingCount: 142,
        walletBalance: 145.0,
      ),
      Restaurant(
        id: 'rest-2',
        ownerId: 'demo-owner-2',
        name: 'بيتزا نابولي رويال',
        description: 'بيتزا إيطالية أصلية بعجينة مخمرة 48 ساعة ومكونات طازجة من الفرن الحجري.',
        phone: '0662234567',
        address: 'شارع المسيرة الخضراء، الدار البيضاء',
        latitude: 33.5805,
        longitude: -7.6200,
        imageUrl: 'https://images.unsplash.com/photo-1565299624946-b28f40a0ae38?w=800&q=80',
        coverUrl: 'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=1200&q=80',
        searchKeywords: ['pizza', 'بيزا', 'بيتزا', 'italien', 'italian', 'نابولي'],
        isOpen: true,
        deliveryFee: 12,
        avgPrepMinutes: 20,
        ratingAvg: 4.8,
        ratingCount: 98,
        walletBalance: 22.0,
      ),
      Restaurant(
        id: 'rest-3',
        ownerId: 'demo-owner-3',
        name: 'سماش برجر هاوس',
        description: 'برجر لحم أنجوس طازج مع صلصات خاصة وبطاطس مقرمشة.',
        phone: '0663345678',
        address: 'حي غوتييه، الدار البيضاء',
        latitude: 33.5841,
        longitude: -7.6295,
        imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&q=80',
        coverUrl: 'https://images.unsplash.com/photo-1550547660-d9450f859349?w=1200&q=80',
        searchKeywords: ['burger', 'برجر', 'برغر', 'همبرغر', 'smash', 'fast food', 'غوتييه'],
        isOpen: true,
        deliveryFee: 15,
        avgPrepMinutes: 18,
        ratingAvg: 4.7,
        ratingCount: 215,
        walletBalance: 260.0,
      ),
      Restaurant(
        id: 'rest-4',
        ownerId: 'demo-owner-4',
        name: 'طوكيو لاونج سوشي',
        description: 'سوشي طازج ورامن ياباني فاخر محضر على يد طهاة محترفين.',
        phone: '0664456789',
        address: 'عين الذياب، كورنيش الدار البيضاء',
        latitude: 33.5950,
        longitude: -7.6650,
        imageUrl: 'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?w=800&q=80',
        coverUrl: 'https://images.unsplash.com/photo-1553621042-f6e147245754?w=1200&q=80',
        searchKeywords: ['sushi', 'سوشي', 'ياباني', 'asian', 'ramen', 'كورنيش', 'عين دياب'],
        isOpen: true,
        deliveryFee: 20,
        avgPrepMinutes: 30,
        ratingAvg: 4.9,
        ratingCount: 74,
        walletBalance: 85.0,
      ),
    ]);

    final seedNow = DateTime.now();
    _walletTransactions.addAll([
      WalletTransaction(
        id: 'wtx-1',
        restaurantId: 'rest-1',
        type: WalletTxType.topup,
        amount: 200.0,
        balanceAfter: 200.0,
        description: 'تعبئة رصيد عبر CIH Bank',
        createdAt: seedNow.subtract(const Duration(days: 5)),
      ),
      WalletTransaction(
        id: 'wtx-2',
        restaurantId: 'rest-1',
        type: WalletTxType.commission,
        amount: -55.0,
        balanceAfter: 145.0,
        description: 'عمولة طلبات سابقة (15%)',
        createdAt: seedNow.subtract(const Duration(days: 2)),
      ),
    ]);
    _topUpRequests.add(
      WalletTopUpRequest(
        id: 'topup-demo-1',
        restaurantId: 'rest-1',
        requestedBy: _demoOwnerId,
        bankName: 'CIH Bank',
        amount: 200.0,
        transferReference: 'CIH-2026-4412',
        notes: 'تحويل بنكي لتعبئة الرصيد',
        status: TopUpStatus.approved,
        reviewedAt: seedNow.subtract(const Duration(days: 5)),
        createdAt: seedNow.subtract(const Duration(days: 5, hours: 1)),
      ),
    );

    final now = DateTime.now();
    _meals.addAll([
      Meal(
        id: 'meal-1',
        restaurantId: 'rest-1',
        categoryId: 'cat-4',
        name: 'طاجين اللحم بالبرقوق واللوز',
        description: 'لحم عجل طري مطهو على نار هادئة مع البرقوق المعسل واللوز المحمص والسمسم.',
        price: 95,
        discountPercent: 15,
        imageUrl: 'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?w=800&q=80',
        imageUrls: const [
          'https://images.unsplash.com/photo-1541518763669-27fef04b14ea?w=800&q=80',
          'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800&q=80',
          'https://images.unsplash.com/photo-1544025162-d76694265947?w=800&q=80',
        ],
        searchKeywords: const ['طاجين', 'طاجن', 'tajine', 'tagine', 'برقوق', 'لحم', 'lham', 'barkouk', 'مغربي'],
        prepMinutes: 25,
        isAvailable: true,
        isFeatured: true,
        ratingAvg: 4.9,
        ratingCount: 64,
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      Meal(
        id: 'meal-2',
        restaurantId: 'rest-1',
        categoryId: 'cat-3',
        name: 'طبق مشاوي ملكي مشكل',
        description: 'تشكيلة فاخرة من الكفتة، الشقف، ريش الغنم والدجاج المتبل مع الخضار المشوية.',
        price: 130,
        discountPercent: 0,
        imageUrl: 'https://images.unsplash.com/photo-1544025162-d76694265947?w=800&q=80',
        imageUrls: const [
          'https://images.unsplash.com/photo-1544025162-d76694265947?w=800&q=80',
          'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800&q=80',
        ],
        searchKeywords: const ['مشاوي', 'شواء', 'كفتة', 'kefta', 'grill', 'grillade', 'bbq', 'chwa', 'شقف'],
        prepMinutes: 22,
        isAvailable: true,
        isFeatured: true,
        ratingAvg: 4.8,
        ratingCount: 41,
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      Meal(
        id: 'meal-3',
        restaurantId: 'rest-1',
        categoryId: 'cat-4',
        name: 'كسكس ملكي بسبع خضار',
        description: 'كسكس تقليدي مع سبع خضار موسمية وتفاية البصل والزبيب المعسل.',
        price: 85,
        discountPercent: 0,
        imageUrl: 'https://images.unsplash.com/photo-1585937421612-70a008356fbe?w=800&q=80',
        imageUrls: const [
          'https://images.unsplash.com/photo-1585937421612-70a008356fbe?w=800&q=80',
        ],
        searchKeywords: const ['كسكس', 'كسكسو', 'سكسو', 'couscous', 'sekssou', 'تفاية', 'tfaya'],
        prepMinutes: 20,
        isAvailable: true,
        ratingAvg: 4.9,
        ratingCount: 38,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      Meal(
        id: 'meal-4',
        restaurantId: 'rest-2',
        categoryId: 'cat-2',
        name: 'بيتزا مارغريتا بوفالا',
        description: 'صلصة طماطم سان مارزانو، موزاريلا بوفالا طازجة، ريحان وزيت زيتون بكر.',
        price: 75,
        discountPercent: 20,
        imageUrl: 'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=800&q=80',
        imageUrls: const [
          'https://images.unsplash.com/photo-1574071318508-1cdbab80d002?w=800&q=80',
          'https://images.unsplash.com/photo-1513104890138-7c749659a591?w=800&q=80',
        ],
        searchKeywords: const ['بيتزا', 'بيزا', 'pizza', 'margherita', 'فرماج', 'fromage', 'cheese'],
        prepMinutes: 15,
        isAvailable: true,
        isFeatured: true,
        ratingAvg: 4.8,
        ratingCount: 53,
        createdAt: now.subtract(const Duration(hours: 1)),
      ),
      Meal(
        id: 'meal-5',
        restaurantId: 'rest-2',
        categoryId: 'cat-2',
        name: 'بيتزا بيبروني سوبريم',
        description: 'شرائح بيبروني فاخرة، جبنة موزاريلا مضاعفة وفلفل حلو مشوي.',
        price: 92,
        discountPercent: 0,
        imageUrl: 'https://images.unsplash.com/photo-1628840042765-356cda07504e?w=800&q=80',
        imageUrls: const [
          'https://images.unsplash.com/photo-1628840042765-356cda07504e?w=800&q=80',
        ],
        searchKeywords: const ['بيتزا', 'بيزا', 'pizza', 'pepperoni', 'بيبروني'],
        prepMinutes: 18,
        isAvailable: true,
        ratingAvg: 4.7,
        ratingCount: 31,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      Meal(
        id: 'meal-6',
        restaurantId: 'rest-3',
        categoryId: 'cat-1',
        name: 'دبل سماش برجر بالجبن',
        description: 'شريحتا لحم أنجوس مشوية، جبنة شيدر مذابة، مخلل وصوص YALLA الخاص.',
        price: 68,
        discountPercent: 10,
        imageUrl: 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&q=80',
        imageUrls: const [
          'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?w=800&q=80',
          'https://images.unsplash.com/photo-1550547660-d9450f859349?w=800&q=80',
        ],
        searchKeywords: const ['برجر', 'برغر', 'همبرغر', 'burger', 'smash', 'cheeseburger', 'فرماج'],
        prepMinutes: 14,
        isAvailable: true,
        isFeatured: true,
        ratingAvg: 4.9,
        ratingCount: 89,
        createdAt: now.subtract(const Duration(minutes: 45)),
      ),
      Meal(
        id: 'meal-7',
        restaurantId: 'rest-3',
        categoryId: 'cat-6',
        name: 'راب شاورما دجاج مقرمش',
        description: 'دجاج متبل على الطريقة الشامية مع ثومية، مخلل وبطاطس داخل خبز صاج محمص.',
        price: 48,
        discountPercent: 0,
        imageUrl: 'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=800&q=80',
        imageUrls: const [
          'https://images.unsplash.com/photo-1626700051175-6818013e1d4f?w=800&q=80',
        ],
        searchKeywords: const ['شاورما', 'شوارما', 'دجاج', 'جاج', 'shawarma', 'tacos', 'wrap', 'poulet', 'chicken'],
        prepMinutes: 12,
        isAvailable: true,
        ratingAvg: 4.6,
        ratingCount: 44,
        createdAt: now.subtract(const Duration(hours: 12)),
      ),
      Meal(
        id: 'meal-8',
        restaurantId: 'rest-4',
        categoryId: 'cat-5',
        name: 'بوكس سوشي بريميوم (24 قطعة)',
        description: 'تشكيلة سلمون، تونة، كرانشي رول وأفوكادو مع صويا وواسابي وزنجبيل.',
        price: 165,
        discountPercent: 15,
        imageUrl: 'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?w=800&q=80',
        imageUrls: const [
          'https://images.unsplash.com/photo-1579871494447-9811cf80d66c?w=800&q=80',
          'https://images.unsplash.com/photo-1553621042-f6e147245754?w=800&q=80',
        ],
        searchKeywords: const ['سوشي', 'sushi', 'ماكي', 'maki', 'salmon', 'سلمون', 'ياباني', 'حوت'],
        prepMinutes: 25,
        isAvailable: true,
        isFeatured: true,
        ratingAvg: 4.9,
        ratingCount: 61,
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      Meal(
        id: 'meal-9',
        restaurantId: 'rest-1',
        categoryId: 'cat-7',
        name: 'بسطيلة بالحليب واللوز',
        description: 'رقائق مقرمشة محشوة باللوز المحمص وكريمة ماء الزهر.',
        price: 42,
        discountPercent: 0,
        imageUrl: 'https://images.unsplash.com/photo-1551024601-bec78aea704b?w=800&q=80',
        searchKeywords: const ['بسطيلة', 'حلويات', 'حلوة', 'dessert', 'pastilla', 'لوز'],
        prepMinutes: 10,
        isAvailable: true,
        ratingAvg: 4.8,
        ratingCount: 25,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      Meal(
        id: 'meal-10',
        restaurantId: 'rest-2',
        categoryId: 'cat-8',
        name: 'موهيتو ليمون ونعناع طازج',
        description: 'مشروب منعش بالليمون الحامض وأوراق النعناع الطازجة.',
        price: 25,
        discountPercent: 0,
        imageUrl: 'https://images.unsplash.com/photo-1513558161293-cdaf765ed2fd?w=800&q=80',
        searchKeywords: const ['موهيتو', 'عصير', 'مشروب', 'mojito', 'drink', 'jus', 'نعناع'],
        prepMinutes: 5,
        isAvailable: true,
        ratingAvg: 4.7,
        ratingCount: 19,
        createdAt: now.subtract(const Duration(days: 4)),
      ),
    ]);

    _orders.addAll([
      OrderModel(
        id: 'ord-demo-1',
        orderNumber: 'YE-204810',
        customerId: _demoCustomerId,
        restaurantId: 'rest-1',
        driverId: _demoDriverId,
        status: OrderStatus.onTheWay,
        deliveryAddress: 'شارع الزرقطوني، قرب ساحة 16 نونبر، الدار البيضاء',
        deliveryLat: 33.5710,
        deliveryLng: -7.6140,
        customerPhone: '0612345678',
        notes: 'الطابق الثالث - شقة 8',
        subtotal: 210.75,
        deliveryFee: 15,
        total: 225.75,
        createdAt: DateTime.now().subtract(const Duration(minutes: 18)),
        items: const [
          OrderItem(
            id: 'oi-1',
            orderId: 'ord-demo-1',
            mealId: 'meal-1',
            mealName: 'طاجين اللحم بالبرقوق واللوز',
            unitPrice: 80.75,
            quantity: 1,
            lineTotal: 80.75,
          ),
          OrderItem(
            id: 'oi-2',
            orderId: 'ord-demo-1',
            mealId: 'meal-2',
            mealName: 'طبق مشاوي ملكي مشكل',
            unitPrice: 130,
            quantity: 1,
            lineTotal: 130,
          ),
        ],
        restaurantName: 'مطعم دار الضيافة',
        restaurantPhone: '0661123456',
        restaurantAddress: 'شارع أنفا، المعاريف، الدار البيضاء',
        restaurantLat: 33.5883,
        restaurantLng: -7.6320,
        customerName: 'حمزة العلمي',
        driverName: 'كريم بنعلي',
        driverPhone: '0677889900',
      ),
      OrderModel(
        id: 'ord-demo-2',
        orderNumber: 'YE-204811',
        customerId: 'demo-customer-2',
        restaurantId: 'rest-1',
        status: OrderStatus.readyForPickup,
        deliveryAddress: 'حي بوركون، شارع يعقوب المنصور، الدار البيضاء',
        deliveryLat: 33.5912,
        deliveryLng: -7.6410,
        customerPhone: '0655443322',
        notes: 'اتصل عند الوصول',
        subtotal: 85,
        deliveryFee: 15,
        total: 100,
        createdAt: DateTime.now().subtract(const Duration(minutes: 9)),
        items: const [
          OrderItem(
            id: 'oi-3',
            orderId: 'ord-demo-2',
            mealId: 'meal-3',
            mealName: 'كسكس ملكي بسبع خضار',
            unitPrice: 85,
            quantity: 1,
            lineTotal: 85,
          ),
        ],
        restaurantName: 'مطعم دار الضيافة',
        restaurantPhone: '0661123456',
        restaurantAddress: 'شارع أنفا، المعاريف، الدار البيضاء',
        restaurantLat: 33.5883,
        restaurantLng: -7.6320,
        customerName: 'سلمى التازي',
      ),
      OrderModel(
        id: 'ord-demo-3',
        orderNumber: 'YE-204812',
        customerId: 'demo-customer-3',
        restaurantId: 'rest-1',
        status: OrderStatus.pending,
        deliveryAddress: 'شارع عبد المومن، الدار البيضاء',
        deliveryLat: 33.5680,
        deliveryLng: -7.6240,
        customerPhone: '0699887766',
        notes: 'بدون فلفل حار من فضلك',
        subtotal: 130,
        deliveryFee: 15,
        total: 145,
        createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
        items: const [
          OrderItem(
            id: 'oi-4',
            orderId: 'ord-demo-3',
            mealId: 'meal-2',
            mealName: 'طبق مشاوي ملكي مشكل',
            unitPrice: 130,
            quantity: 1,
            lineTotal: 130,
          ),
        ],
        restaurantName: 'مطعم دار الضيافة',
        restaurantPhone: '0661123456',
        restaurantAddress: 'شارع أنفا، المعاريف، الدار البيضاء',
        restaurantLat: 33.5883,
        restaurantLng: -7.6320,
        customerName: 'يوسف الإدريسي',
      ),
    ]);

    _driverLocations[_demoDriverId] = DriverLocation(
      driverId: _demoDriverId,
      orderId: 'ord-demo-1',
      latitude: 33.5800,
      longitude: -7.6230,
      updatedAt: DateTime.now(),
    );

    _reviews.addAll([
      ReviewModel(
        id: 'rev-1',
        orderId: 'ord-verified-1',
        reviewerId: 'demo-customer-2',
        reviewerName: 'سلمى التازي',
        targetType: 'restaurant',
        targetId: 'rest-1',
        rating: 5,
        comment: 'الأكل وصل ساخناً والمذاق رائع جداً. توصيل سريع واحترافي.',
        isVerified: true,
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
      ReviewModel(
        id: 'rev-2',
        orderId: 'ord-verified-2',
        reviewerId: 'demo-customer-3',
        reviewerName: 'يوسف الإدريسي',
        targetType: 'restaurant',
        targetId: 'rest-1',
        rating: 5,
        comment: 'أفضل طاجين في الدار البيضاء بلا منازع.',
        isVerified: true,
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
    ]);

    _notifications.addAll([
      AppNotification(
        id: 'nt-1',
        userId: _demoCustomerId,
        title: 'الطلب في الطريق إليك YE-204810',
        body: 'السائق كريم بنعلي في طريقه إليك الآن. يمكنك تتبع الموقع على الخريطة أو الاتصال مباشرة.',
        orderId: 'ord-demo-1',
        createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      AppNotification(
        id: 'nt-2',
        userId: _demoOwnerId,
        title: 'طلب جديد YE-204812',
        body: 'تم استلام طلب جديد من يوسف الإدريسي بقيمة 145 د.م',
        orderId: 'ord-demo-3',
        createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
      ),
    ]);
  }

  void _pushNotification(String userId, String title, String body, String? orderId) {
    _notifications.insert(
      0,
      AppNotification(
        id: _uuid.v4(),
        userId: userId,
        title: title,
        body: body,
        orderId: orderId,
        createdAt: DateTime.now(),
      ),
    );
    _notificationsCtrl.add(List.unmodifiable(_notifications));
  }

  @override
  Future<UserProfile?> restoreSession() async => _currentUser;

  @override
  Future<UserProfile> signIn({
    required String identifier,
    required String password,
    UserRole? preferredRole,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final role = preferredRole ?? UserRole.customer;
    if (role == UserRole.restaurant) {
      _currentUser = UserProfile(
        id: _demoOwnerId,
        fullName: 'أحمد صاحب المطعم',
        phone: '0661123456',
        email: identifier.contains('@') ? identifier : 'owner@yallaeat.ma',
        role: UserRole.restaurant,
      );
    } else if (role == UserRole.driver) {
      _currentUser = UserProfile(
        id: _demoDriverId,
        fullName: 'كريم بنعلي',
        phone: '0677889900',
        email: identifier.contains('@') ? identifier : 'driver@yallaeat.ma',
        role: UserRole.driver,
        isDriverOnline: true,
        ratingAvg: 4.9,
        ratingCount: 68,
      );
    } else {
      _currentUser = UserProfile(
        id: _demoCustomerId,
        fullName: 'حمزة العلمي',
        phone: '0612345678',
        email: identifier.contains('@') ? identifier : 'customer@yallaeat.ma',
        role: UserRole.customer,
      );
    }
    return _currentUser!;
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    required UserRole role,
    String? restaurantName,
    String? restaurantAddress,
    String? businessType,
    String? referralCode,
    double? restaurantLat,
    double? restaurantLng,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final id = role == UserRole.restaurant
        ? _demoOwnerId
        : (role == UserRole.driver ? _demoDriverId : _demoCustomerId);
    _currentUser = UserProfile(
      id: id,
      fullName: fullName.trim().isEmpty ? 'مستخدم جديد' : fullName.trim(),
      phone: phone.trim(),
      email: email.trim(),
      role: role,
      isDriverOnline: role == UserRole.driver,
    );
    if (role == UserRole.restaurant &&
        restaurantName != null &&
        restaurantName.trim().isNotEmpty) {
      final idx = _restaurants.indexWhere((r) => r.ownerId == _demoOwnerId);
      if (idx >= 0) {
        _restaurants[idx] = _restaurants[idx].copyWith(
          name: restaurantName.trim(),
          address: (restaurantAddress ?? '').trim().isNotEmpty
              ? restaurantAddress!.trim()
              : _restaurants[idx].address,
          businessType: (businessType ?? '').trim().isNotEmpty
              ? businessType!.trim()
              : _restaurants[idx].businessType,
          latitude: restaurantLat ?? _restaurants[idx].latitude,
          longitude: restaurantLng ?? _restaurants[idx].longitude,
          phone: phone.trim(),
          ratingAvg: 0.0,
          ratingCount: 0,
        );
        _restaurantsCtrl.add(List.unmodifiable(_restaurants));
      }
    }
    return _currentUser!;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }

  @override
  Future<UserProfile> updateProfile({
    String? fullName,
    String? phone,
    UserRole? role,
    bool? isDriverOnline,
    String? defaultAddress,
    double? defaultLat,
    double? defaultLng,
  }) async {
    _currentUser = (_currentUser ??
            const UserProfile(
              id: _demoCustomerId,
              fullName: 'حمزة العلمي',
              phone: '0612345678',
              role: UserRole.customer,
            ))
        .copyWith(
      fullName: fullName,
      phone: phone,
      role: role,
      isDriverOnline: isDriverOnline,
      defaultAddress: defaultAddress,
      defaultLat: defaultLat,
      defaultLng: defaultLng,
    );
    return _currentUser!;
  }

  @override
  Future<List<MealCategory>> getCategories() async =>
      List.unmodifiable(_categories);

  @override
  Future<List<Restaurant>> getRestaurants() async =>
      List.unmodifiable(_restaurants);

  @override
  Future<List<Meal>> getMeals({String? restaurantId}) async {
    if (restaurantId == null) return List.unmodifiable(_meals);
    return _meals.where((m) => m.restaurantId == restaurantId).toList();
  }

  @override
  Stream<List<Meal>> watchMeals() => _mealsCtrl.stream;

  @override
  Stream<List<Restaurant>> watchRestaurants() => _restaurantsCtrl.stream;

  @override
  Future<Restaurant?> getMyRestaurant(String ownerId) async {
    for (final r in _restaurants) {
      if (r.ownerId == ownerId) return r;
    }
    return _restaurants.isNotEmpty ? _restaurants.first : null;
  }

  @override
  Future<Restaurant> saveRestaurant(Restaurant restaurant) async {
    final idx = _restaurants.indexWhere((r) => r.id == restaurant.id);
    if (idx >= 0) {
      _restaurants[idx] = restaurant;
    } else {
      _restaurants.add(restaurant);
    }
    _restaurantsCtrl.add(List.unmodifiable(_restaurants));
    return restaurant;
  }

  @override
  Future<String?> uploadMealImage(Uint8List bytes, String fileName) async {
    return 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=800&q=80';
  }

  @override
  Future<Meal> addMeal(Meal meal) async {
    final gallery = meal.allImages.isNotEmpty
        ? meal.allImages
        : ['https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=800&q=80'];
    final created = Meal(
      id: _uuid.v4(),
      restaurantId: meal.restaurantId,
      categoryId: meal.categoryId,
      name: meal.name,
      description: meal.description,
      price: meal.price,
      discountPercent: meal.discountPercent,
      imageUrl: gallery.first,
      imageUrls: gallery,
      searchKeywords: meal.searchKeywords,
      prepMinutes: meal.prepMinutes,
      isAvailable: meal.isAvailable,
      isFeatured: meal.isFeatured,
      createdAt: DateTime.now(),
    );
    _meals.insert(0, created);
    _mealsCtrl.add(List.unmodifiable(_meals));
    return created;
  }

  @override
  Future<Meal> updateMeal(Meal meal) async {
    final idx = _meals.indexWhere((m) => m.id == meal.id);
    if (idx >= 0) _meals[idx] = meal;
    _mealsCtrl.add(List.unmodifiable(_meals));
    return meal;
  }

  @override
  Future<void> deleteMeal(String mealId) async {
    _meals.removeWhere((m) => m.id == mealId);
    _mealsCtrl.add(List.unmodifiable(_meals));
  }

  @override
  Future<OrderModel> createOrder({
    required Restaurant restaurant,
    required List<CartItem> items,
    required String deliveryAddress,
    required double deliveryLat,
    required double deliveryLng,
    required String customerPhone,
    String notes = '',
    bool isRamadanPreorder = false,
    String preorderSlot = '',
  }) async {
    final liveRestIdx = _restaurants.indexWhere((r) => r.id == restaurant.id);
    final liveRest = liveRestIdx >= 0 ? _restaurants[liveRestIdx] : restaurant;
    if (!liveRest.isOpen) {
      throw StateError(
        AppStrings.tr('عذراً، هذا المطعم مغلق حالياً ولا يستقبل الطلبات.'),
      );
    }
    for (final i in items) {
      final idx = _meals.indexWhere((m) => m.id == i.meal.id);
      if (idx < 0 || !_meals[idx].isAvailable) {
        throw StateError(
          AppStrings.tr(
            'عذراً، وجبة "{0}" نفدت ولم تعد متوفرة. احذفها من السلة وحاول مرة أخرى.',
            [i.meal.name],
          ),
        );
      }
    }
    final subtotal = items.fold<double>(0, (sum, i) => sum + i.lineTotal);
    final effectiveFee = liveRest.deliveryFee < AppConfig.minDeliveryFee
        ? AppConfig.minDeliveryFee
        : liveRest.deliveryFee;
    if (!liveRest.canCoverOrderCommission(subtotal)) {
      throw StateError(AppConfig.unavailableRestaurantMessage);
    }

    final orderId = _uuid.v4();
    final total = (subtotal + effectiveFee).clamp(0.0, 999999.0);
    final numSuffix = 300000 + _orders.length * 17;

    final order = OrderModel(
      id: orderId,
      orderNumber: 'YE-$numSuffix',
      customerId: _currentUser?.id ?? _demoCustomerId,
      restaurantId: restaurant.id,
      status: OrderStatus.pending,
      deliveryAddress: deliveryAddress,
      deliveryLat: deliveryLat,
      deliveryLng: deliveryLng,
      customerPhone: customerPhone,
      notes: notes,
      isRamadanPreorder: isRamadanPreorder,
      preorderSlot: preorderSlot,
      subtotal: subtotal,
      deliveryFee: effectiveFee,
      total: total,
      createdAt: DateTime.now(),
      items: items
          .map(
            (i) => OrderItem(
              id: _uuid.v4(),
              orderId: orderId,
              mealId: i.meal.id,
              mealName: i.meal.name,
              unitPrice: i.meal.finalPrice,
              quantity: i.quantity,
              lineTotal: i.lineTotal,
            ),
          )
          .toList(),
      restaurantName: restaurant.name,
      restaurantPhone: restaurant.phone,
      restaurantAddress: restaurant.address,
      restaurantLat: restaurant.latitude,
      restaurantLng: restaurant.longitude,
      customerName: _currentUser?.fullName ?? 'حمزة العلمي',
    );
    _orders.insert(0, order);
    _ordersCtrl.add(List.unmodifiable(_orders));
    _pushNotification(
      order.customerId,
      'تم إرسال طلبك ${order.orderNumber}',
      'طلبك الآن بانتظار تأكيد المطعم.',
      order.id,
    );
    _pushNotification(
      restaurant.ownerId,
      'طلب جديد ${order.orderNumber}',
      'تم استلام طلب جديد بقيمة ${total.toStringAsFixed(0)} د.م',
      order.id,
    );
    return order;
  }

  @override
  Future<List<OrderModel>> getOrdersForCustomer(String customerId) async =>
      _orders.where((o) => o.customerId == customerId).toList();

  @override
  Future<List<OrderModel>> getOrdersForRestaurant(String restaurantId) async =>
      _orders.where((o) => o.restaurantId == restaurantId).toList();

  @override
  Future<List<OrderModel>> getAvailableOrdersForDriver() async => _orders
      .where((o) =>
          o.driverId == null &&
          (o.status == OrderStatus.pending ||
              o.status == OrderStatus.confirmed ||
              o.status == OrderStatus.preparing ||
              o.status == OrderStatus.readyForPickup))
      .toList();

  @override
  Future<List<OrderModel>> getOrdersForDriver(String driverId) async =>
      _orders.where((o) => o.driverId == driverId).toList();

  @override
  Future<OrderModel?> getOrderById(String orderId) async {
    for (final o in _orders) {
      if (o.id == orderId) return o;
    }
    return null;
  }

  @override
  Stream<List<OrderModel>> watchOrders() => _ordersCtrl.stream;

  @override
  Future<OrderModel> updateOrderStatus({
    required String orderId,
    required OrderStatus status,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) throw StateError(AppStrings.tr('الطلب غير موجود'));
    final previousStatus = _orders[idx].status;
    final updated = _orders[idx].copyWith(status: status);
    _orders[idx] = updated;
    if (status == OrderStatus.delivered &&
        previousStatus != OrderStatus.delivered) {
      _deductDemoCommission(updated);
    }
    _ordersCtrl.add(List.unmodifiable(_orders));
    _pushNotification(
      updated.customerId,
      'تحديث الطلب ${updated.orderNumber}',
      'الحالة الجديدة: ${status.arabicLabel}',
      updated.id,
    );
    return updated;
  }

  @override
  Future<OrderModel> acceptOrderAsDriver({
    required String orderId,
    required String driverId,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) throw StateError(AppStrings.tr('الطلب غير موجود'));
    final order = _orders[idx];
    if (order.driverId != null) {
      throw StateError(
        AppStrings.tr('تم قبول هذا الطلب من طرف عامل توصيل آخر بالفعل.'),
      );
    }
    if (order.status == OrderStatus.pending) {
      throw StateError(
        AppStrings.tr('يرجى انتظار موافقة المطعم على الطلب قبل استلامه.'),
      );
    }
    if (order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.delivered) {
      throw StateError(
        AppStrings.tr('هذا الطلب مكتمل أو ملغى ولا يمكن قبوله.'),
      );
    }
    final updated = order.copyWith(
      driverId: driverId,
      driverName: _currentUser?.fullName ?? 'كريم بنعلي',
      driverPhone: _currentUser?.phone ?? '0677889900',
      status: order.status == OrderStatus.readyForPickup
          ? OrderStatus.onTheWay
          : OrderStatus.assigned,
    );
    _orders[idx] = updated;
    _driverLocations[driverId] = DriverLocation(
      driverId: driverId,
      orderId: orderId,
      latitude: ((order.restaurantLat ?? 33.5883) + order.deliveryLat) / 2,
      longitude: ((order.restaurantLng ?? -7.6320) + order.deliveryLng) / 2,
      updatedAt: DateTime.now(),
    );
    _locationCtrl.add(_driverLocations[driverId]);
    _ordersCtrl.add(List.unmodifiable(_orders));
    _pushNotification(
      updated.customerId,
      'تم تعيين عامل توصيل ${updated.orderNumber}',
      'السائق ${updated.driverName} في طريقه إليك الآن.',
      updated.id,
    );
    return updated;
  }

  @override
  Future<OrderModel> confirmDelivery({
    required String orderId,
    required UserRole confirmedBy,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) throw StateError(AppStrings.tr('الطلب غير موجود'));
    final cur = _orders[idx];
    final custConf =
        confirmedBy == UserRole.customer ? true : cur.customerConfirmedDelivery;
    final drvConf =
        confirmedBy == UserRole.driver ? true : cur.driverConfirmedDelivery;
    final bothConfirmed = custConf && drvConf;

    final updated = cur.copyWith(
      customerConfirmedDelivery: custConf,
      driverConfirmedDelivery: drvConf,
      status: bothConfirmed ? OrderStatus.delivered : cur.status,
      confirmedByRole: bothConfirmed ? confirmedBy : cur.confirmedByRole,
      confirmedAt: bothConfirmed ? DateTime.now() : cur.confirmedAt,
    );
    _orders[idx] = updated;
    if (bothConfirmed && cur.status != OrderStatus.delivered) {
      _deductDemoCommission(updated);
    }
    _ordersCtrl.add(List.unmodifiable(_orders));
    if (bothConfirmed) {
      _pushNotification(
        updated.customerId,
        'اكتمل تسليم الطلب ${updated.orderNumber}',
        'تم تأكيد التسليم من الطرفين (الزبون وعامل التوصيل). بالصحة والعافية!',
        updated.id,
      );
    } else if (confirmedBy == UserRole.customer) {
      _pushNotification(
        updated.driverId ?? _demoDriverId,
        'أكد الزبون استلام الطلب ${updated.orderNumber}',
        'يرجى تأكيد التسليم لإغلاق الطلب نهائياً.',
        updated.id,
      );
    } else {
      _pushNotification(
        updated.customerId,
        'أكد عامل التوصيل تسليم الطلب ${updated.orderNumber}',
        'يرجى تأكيد استلامك للطلبية لإغلاق الطلب نهائياً.',
        updated.id,
      );
    }
    return updated;
  }

  @override
  Future<OrderModel> cancelOrder({
    required String orderId,
    required UserRole role,
    required String reason,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) throw StateError(AppStrings.tr('الطلب غير موجود'));
    final updated = _orders[idx].copyWith(
      status: OrderStatus.cancelled,
      cancelledByRole: role.value,
      cancellationReason: reason.trim(),
      cancelledAt: DateTime.now(),
    );
    _orders[idx] = updated;
    if (role == UserRole.restaurant) {
      final rIdx = _restaurants.indexWhere((r) => r.id == updated.restaurantId);
      if (rIdx >= 0) {
        final nextCount = _restaurants[rIdx].cancelCount + 1;
        final banned = nextCount >= AppConfig.maxRestaurantCancellations;
        _restaurants[rIdx] = _restaurants[rIdx].copyWith(
          cancelCount: nextCount,
          isBanned: banned,
          isOpen: banned ? false : _restaurants[rIdx].isOpen,
          banReason: banned
              ? 'تم حظر الحساب لتجاوز ${AppConfig.maxRestaurantCancellations} إلغاءات خلال آخر 30 يوماً'
              : '',
        );
        _restaurantsCtrl.add(List.unmodifiable(_restaurants));
      }
    }
    _ordersCtrl.add(List.unmodifiable(_orders));
    return updated;
  }

  @override
  Future<OrderModel> verifyDeliveryOtp({
    required String orderId,
    required String otp,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) throw StateError(AppStrings.tr('الطلب غير موجود'));
    final cur = _orders[idx];
    if (cur.deliveryOtp.isNotEmpty && otp.trim() != cur.deliveryOtp.trim()) {
      throw StateError(AppStrings.tr('رمز التسليم (OTP) غير صحيح.'));
    }
    final updated = cur.copyWith(
      customerConfirmedDelivery: true,
      driverConfirmedDelivery: true,
      status: OrderStatus.delivered,
      confirmedByRole: UserRole.driver,
      confirmedAt: DateTime.now(),
      isDisputed: false,
    );
    _orders[idx] = updated;
    if (cur.status != OrderStatus.delivered) {
      _deductDemoCommission(updated);
    }
    _ordersCtrl.add(List.unmodifiable(_orders));
    return updated;
  }

  @override
  Future<OrderModel> regenerateDeliveryOtp(String orderId) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) throw StateError(AppStrings.tr('الطلب غير موجود'));
    final cur = _orders[idx];
    final code = (1000 + (DateTime.now().millisecondsSinceEpoch % 9000))
        .toString()
        .padLeft(4, '0');
    final updated = cur.copyWith(deliveryOtp: code);
    _orders[idx] = updated;
    _ordersCtrl.add(List.unmodifiable(_orders));
    return updated;
  }

  @override
  Future<DriverFinance> getDriverFinance() async {
    final uid = _currentUser?.id ?? _demoDriverId;
    final completed = _orders
        .where((o) => o.driverId == uid && o.status == OrderStatus.delivered)
        .toList();
    final totalEarned =
        completed.fold<double>(0, (sum, o) => sum + o.deliveryFee);
    final paid = _driverPayouts
        .where((p) => p.driverId == uid && p.isPaid)
        .fold<double>(0, (s, p) => s + p.amount);
    final pending = _driverPayouts
        .where((p) => p.driverId == uid && p.isPending)
        .fold<double>(0, (s, p) => s + p.amount);
    final available = (totalEarned - paid - pending).clamp(0.0, 999999.0);
    final u = _currentUser;
    return DriverFinance(
      totalEarned: totalEarned,
      paidOut: paid,
      pendingPayout: pending,
      available: available.toDouble(),
      completedDeliveries: completed.length,
      ratingAvg: u?.ratingAvg ?? 0,
      ratingCount: u?.ratingCount ?? 0,
    );
  }

  @override
  Future<DriverPayout> requestDriverPayout() async {
    final finance = await getDriverFinance();
    final uid = _currentUser?.id ?? _demoDriverId;
    if (finance.pendingPayout > 0) {
      throw StateError(
        AppStrings.tr('لديك طلب تسليم أرباح قيد المراجعة بالفعل.'),
      );
    }
    if (finance.available < DriverFinance.defaultMinPayout) {
      throw StateError(
        AppStrings.tr(
          'لا يمكن طلب تسليم الأرباح قبل بلوغ {0}. رصيدك المتاح الآن {1}.',
          [
            AppConfig.formatPrice(DriverFinance.defaultMinPayout),
            AppConfig.formatPrice(finance.available),
          ],
        ),
      );
    }
    final payout = DriverPayout(
      id: _uuid.v4(),
      driverId: uid,
      amount: finance.available,
      requestedAt: DateTime.now(),
    );
    _driverPayouts.insert(0, payout);
    return payout;
  }

  @override
  Future<List<DriverPayout>> getDriverPayouts() async {
    final uid = _currentUser?.id ?? _demoDriverId;
    return _driverPayouts.where((p) => p.driverId == uid).toList();
  }

  @override
  Future<OrderModel> disputeDelivery({
    required String orderId,
    required String reason,
  }) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) throw StateError(AppStrings.tr('الطلب غير موجود'));
    final updated = _orders[idx].copyWith(
      isDisputed: true,
      disputeReason: reason.trim(),
    );
    _orders[idx] = updated;
    _ordersCtrl.add(List.unmodifiable(_orders));
    return updated;
  }

  @override
  Future<void> updateDriverLocation({
    required String driverId,
    String? orderId,
    required double latitude,
    required double longitude,
    double heading = 0,
  }) async {
    final loc = DriverLocation(
      driverId: driverId,
      orderId: orderId,
      latitude: latitude,
      longitude: longitude,
      heading: heading,
      updatedAt: DateTime.now(),
    );
    _driverLocations[driverId] = loc;
    _locationCtrl.add(loc);
  }

  @override
  Stream<DriverLocation?> watchDriverLocation(String driverId) =>
      _locationCtrl.stream
          .where((loc) => loc == null || loc.driverId == driverId);

  @override
  Future<DriverLocation?> getDriverLocation(String driverId) async =>
      _driverLocations[driverId];

  @override
  Future<List<ReviewModel>> getReviews({
    required String targetType,
    required String targetId,
  }) async {
    return _reviews
        .where((r) => r.targetType == targetType && r.targetId == targetId)
        .toList();
  }

  @override
  Future<void> submitReview({
    required String orderId,
    required String targetType,
    required String targetId,
    required int rating,
    String comment = '',
  }) async {
    final order = await getOrderById(orderId);
    if (order == null || order.status != OrderStatus.delivered) {
      throw StateError(
        AppStrings.tr('يمكن التقييم فقط بعد تأكيد تسليم الطلب.'),
      );
    }
    final duplicate = _reviews.any(
      (r) =>
          r.orderId == orderId &&
          r.targetType == targetType &&
          r.targetId == targetId,
    );
    if (duplicate) {
      throw StateError(
        AppStrings.tr('لقد قمت بتقييم هذا الطلب مسبقاً.'),
      );
    }
    _reviews.insert(
      0,
      ReviewModel(
        id: _uuid.v4(),
        orderId: orderId,
        reviewerId: _currentUser?.id ?? _demoCustomerId,
        reviewerName: _currentUser?.fullName ?? 'حمزة العلمي',
        targetType: targetType,
        targetId: targetId,
        rating: rating,
        comment: comment.trim(),
        isVerified: true,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> markOrderRated(String orderId) async {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx >= 0) {
      _orders[idx] = _orders[idx].copyWith(customerRated: true);
      _ordersCtrl.add(List.unmodifiable(_orders));
    }
  }

  @override
  Future<List<AppNotification>> getNotifications(String userId) async =>
      _notifications.where((n) => n.userId == userId).toList();

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) =>
      _notificationsCtrl.stream
          .map((list) => list.where((n) => n.userId == userId).toList());

  @override
  Future<void> markNotificationRead(String notificationId) async {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx >= 0) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      _notificationsCtrl.add(List.unmodifiable(_notifications));
    }
  }

  @override
  Future<void> markAllNotificationsRead(String userId) async {
    for (var i = 0; i < _notifications.length; i++) {
      if (_notifications[i].userId == userId) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
    _notificationsCtrl.add(List.unmodifiable(_notifications));
  }

  @override
  Future<void> submitReport({
    required String category,
    required String subject,
    required String description,
    String contactPhone = '',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  void _deductDemoCommission(OrderModel order) {
    final alreadyCharged = _walletTransactions.any(
      (t) => t.orderId == order.id && t.type == WalletTxType.commission,
    );
    if (alreadyCharged) return;
    final rIdx = _restaurants.indexWhere((r) => r.id == order.restaurantId);
    if (rIdx < 0) return;
    final rest = _restaurants[rIdx];
    final base = (order.subtotal - order.discountAmount).clamp(0.0, 999999.0);
    final commission =
        double.parse((base * AppConfig.defaultCommissionPercent / 100.0).toStringAsFixed(2));
    if (commission <= 0) return;
    final nextBalance = (rest.walletBalance - commission).clamp(0.0, 999999.0);
    _restaurants[rIdx] = rest.copyWith(walletBalance: nextBalance);
    _restaurantsCtrl.add(List.unmodifiable(_restaurants));
    _walletTransactions.insert(
      0,
      WalletTransaction(
        id: _uuid.v4(),
        restaurantId: rest.id,
        orderId: order.id,
        orderNumber: order.orderNumber,
        orderSubtotal: base,
        commissionRate: AppConfig.defaultCommissionPercent,
        type: WalletTxType.commission,
        amount: -commission,
        balanceAfter: nextBalance,
        description:
            'عمولة الطلب ${order.orderNumber} — ثمن الوجبات: ${AppConfig.formatPrice(base)} × ${AppConfig.defaultCommissionPercent.toStringAsFixed(0)}% = ${AppConfig.formatPrice(commission)}',
        createdAt: DateTime.now(),
      ),
    );
    if (nextBalance <= AppConfig.minRestaurantActiveBalance) {
      _pushNotification(
        rest.ownerId,
        'تنبيه: رصيد متجرك منخفض (${AppConfig.formatPrice(nextBalance)})',
        'وصل رصيد متجرك إلى ${AppConfig.formatPrice(nextBalance)} (أقل من أو يساوي 20 د.م). يرجى تعبئة الرصيد (100 د.م على الأقل).',
        order.id,
      );
    }
  }

  @override
  Future<PlatformSettings> getPlatformSettings() async {
    return const PlatformSettings();
  }

  @override
  Future<({Set<String> restaurantIds, Set<String> mealIds})> getFavorites(
    String userId,
  ) async {
    return (
      restaurantIds: Set<String>.from(_favRestaurantsByUser[userId] ?? const {}),
      mealIds: Set<String>.from(_favMealsByUser[userId] ?? const {}),
    );
  }

  @override
  Future<bool> toggleFavorite({
    required String targetType,
    required String targetId,
  }) async {
    final userId = _currentUser?.id ?? _demoCustomerId;
    final map = targetType == 'restaurant' ? _favRestaurantsByUser : _favMealsByUser;
    final set = map.putIfAbsent(userId, () => <String>{});
    if (set.contains(targetId)) {
      set.remove(targetId);
      return false;
    }
    set.add(targetId);
    return true;
  }

  @override
  Future<String?> uploadTopUpReceipt(Uint8List bytes, String fileName) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return null;
  }

  @override
  Future<WalletTopUpRequest> submitTopUpRequest({
    required String restaurantId,
    required String bankName,
    required double amount,
    String transferReference = '',
    String? receiptUrl,
    String notes = '',
  }) async {
    if (amount < AppConfig.minTopUpAmount) {
      throw StateError(
        AppStrings.tr(
          'أقل مبلغ لتعبئة الرصيد هو {0}.',
          [AppConfig.formatPrice(AppConfig.minTopUpAmount)],
        ),
      );
    }
    final req = WalletTopUpRequest(
      id: _uuid.v4(),
      restaurantId: restaurantId,
      requestedBy: _currentUser?.id ?? _demoOwnerId,
      bankName: bankName.trim(),
      amount: amount,
      transferReference: transferReference.trim(),
      receiptUrl: receiptUrl,
      notes: notes.trim(),
      status: TopUpStatus.pending,
      createdAt: DateTime.now(),
    );
    _topUpRequests.insert(0, req);
    return req;
  }

  @override
  Future<List<WalletTopUpRequest>> getTopUpRequests(String restaurantId) async {
    return _topUpRequests
        .where((r) => r.restaurantId == restaurantId)
        .toList();
  }

  @override
  Future<List<WalletTransaction>> getWalletTransactions(
    String restaurantId,
  ) async {
    return _walletTransactions
        .where((t) => t.restaurantId == restaurantId)
        .toList();
  }

  @override
  Future<List<ReferralRecord>> getMyReferrals(String userId) async {
    return const [];
  }
}
