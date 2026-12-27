import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:yalla_eat_core/yalla_eat_core.dart';

import '../restaurant_state.dart';

class AddEditMealScreen extends StatefulWidget {
  const AddEditMealScreen({super.key, this.existingMeal});

  final Meal? existingMeal;

  @override
  State<AddEditMealScreen> createState() => _AddEditMealScreenState();
}

class _AddEditMealScreenState extends State<AddEditMealScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _discountCtrl = TextEditingController(text: '0');
  final _prepCtrl = TextEditingController(text: '20');
  final _imageUrlCtrl = TextEditingController();

  String? _categoryId;
  bool _isAvailable = true;
  bool _isFeatured = false;
  bool _saving = false;
  Uint8List? _pickedImageBytes;
  String? _pickedImageName;

  @override
  void initState() {
    super.initState();
    final m = widget.existingMeal;
    if (m != null) {
      _nameCtrl.text = m.name;
      _descCtrl.text = m.description;
      _priceCtrl.text = m.price.toString();
      _discountCtrl.text = m.discountPercent.toString();
      _prepCtrl.text = m.prepMinutes.toString();
      _imageUrlCtrl.text = m.imageUrl ?? '';
      _categoryId = m.categoryId;
      _isAvailable = m.isAvailable;
      _isFeatured = m.isFeatured;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _discountCtrl.dispose();
    _prepCtrl.dispose();
    _imageUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 82,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pickedImageBytes = bytes;
      _pickedImageName = file.name;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final state = context.read<RestaurantState>();
    if (state.restaurant == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إعداد بيانات المطعم أولاً')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      String? imageUrl = _imageUrlCtrl.text.trim().isEmpty
          ? null
          : _imageUrlCtrl.text.trim();
      if (_pickedImageBytes != null) {
        imageUrl = await state.uploadMealImage(
          _pickedImageBytes!,
          _pickedImageName ?? 'meal.jpg',
        );
      }

      final meal = Meal(
        id: widget.existingMeal?.id ?? '',
        restaurantId: state.restaurant!.id,
        categoryId: _categoryId,
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        price: double.tryParse(_priceCtrl.text.trim()) ?? 0,
        discountPercent:
            (int.tryParse(_discountCtrl.text.trim()) ?? 0).clamp(0, 90),
        imageUrl: imageUrl,
        prepMinutes: (int.tryParse(_prepCtrl.text.trim()) ?? 20).clamp(5, 180),
        isAvailable: _isAvailable,
        isFeatured: _isFeatured,
      );

      await state.saveMeal(meal, isNew: widget.existingMeal == null);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existingMeal == null
                ? 'تمت إضافة الوجبة وستظهر فوراً في تطبيق الزبناء!'
                : 'تم تحديث الوجبة بنجاح.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر الحفظ: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RestaurantState>();
    final isEdit = widget.existingMeal != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'تعديل الوجبة' : 'إضافة وجبة جديدة'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: _pickImage,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: 170,
                  decoration: BoxDecoration(
                    color: AppTheme.primarySoft,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _pickedImageBytes != null
                      ? Image.memory(_pickedImageBytes!, fit: BoxFit.cover)
                      : (_imageUrlCtrl.text.trim().isNotEmpty
                          ? NetworkMealImage(
                              imageUrl: _imageUrlCtrl.text.trim(),
                              borderRadius: 0,
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_rounded,
                                    size: 40, color: AppTheme.primary),
                                SizedBox(height: 8),
                                Text(
                                  'اضغط لاختيار صورة الوجبة من الهاتف',
                                  style: TextStyle(
                                    color: AppTheme.primaryDark,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            )),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _imageUrlCtrl,
                decoration: const InputDecoration(
                  labelText: 'أو ضع رابط صورة (اختياري)',
                  prefixIcon: Icon(Icons.link_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم الوجبة',
                  prefixIcon: Icon(Icons.fastfood_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'يرجى إدخال اسم الوجبة'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'وصف الوجبة ومكوناتها',
                  prefixIcon: Icon(Icons.description_outlined),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _categoryId,
                decoration: const InputDecoration(
                  labelText: 'التصنيف',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: state.categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Row(
                          children: [
                            Icon(mapCategoryIcon(c.iconName),
                                size: 18, color: AppTheme.primary),
                            const SizedBox(width: 8),
                            Text(c.name),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'السعر (د.م)',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      validator: (v) {
                        final val = double.tryParse((v ?? '').trim());
                        if (val == null || val <= 0) return 'سعر غير صالح';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _discountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'الخصم (%)',
                        prefixIcon: Icon(Icons.percent_rounded),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _prepCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'مدة التحضير (دقيقة)',
                  prefixIcon: Icon(Icons.timer_outlined),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      value: _isAvailable,
                      onChanged: (v) => setState(() => _isAvailable = v),
                      title: const Text('متاحة الآن للزبناء',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      value: _isFeatured,
                      onChanged: (v) => setState(() => _isFeatured = v),
                      title: const Text('تمييز الوجبة في العروض',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _saving ? null : _save,
                icon: const Icon(Icons.save_rounded),
                label: Text(_saving
                    ? 'جاري الحفظ...'
                    : (isEdit ? 'حفظ التعديلات' : 'نشر الوجبة للعموم')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
