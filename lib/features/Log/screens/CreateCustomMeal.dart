import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';
import '../models/meal_model.dart';
import '../models/food_item.dart';
import '../services/meal_service.dart';
import '../services/ingredient_service.dart';
import '../services/favourite_service.dart';
import 'food_details_sheet.dart' as detail;
import 'logFood.dart';

// Internal model for form ingredients
class _IngredientEntry {
  final String id;
  final String name;
  double quantity;
  String unit;
  final double kcalPer100;
  final double proteinPer100;
  final double carbsPer100;
  final double fatPer100;

  _IngredientEntry({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.kcalPer100,
    required this.proteinPer100,
    required this.carbsPer100,
    required this.fatPer100,
  });

  double get calories => kcalPer100 * quantity / 100;
  double get protein  => proteinPer100 * quantity / 100;
  double get carbs    => carbsPer100 * quantity / 100;
  double get fat      => fatPer100 * quantity / 100;
}

// ─────────────────────────────────────────────
// MAIN SCREEN
// ─────────────────────────────────────────────

class CreateMealScreen extends StatefulWidget {
  final Meal? meal; // null = create, non-null = edit

  const CreateMealScreen({super.key, this.meal});

  @override
  State<CreateMealScreen> createState() => _CreateMealScreenState();
}

class _CreateMealScreenState extends State<CreateMealScreen> {
  static const kTeal   = Color(0xFF8BC53F);
  static const kPurple = Color(0xFF7E57C2);
  static const kOrange = Color(0xFFFF8C42);
  static const kYellow = Color(0xFFFFB300);

  final _nameCtrl        = TextEditingController();
  final _descCtrl        = TextEditingController();
  final _directionsCtrl  = TextEditingController();
  final _servingSizeCtrl = TextEditingController(text: '100');
  int _estimatedTime = 15;

  String _type        = 'LUNCH';
  String _servingUnit = 'g';
  bool   _isPublic    = false;
  File?  _image;
  String? _existingPhotoUrl;

  final List<_IngredientEntry> _ingredients = [];
  bool _isLoading  = false;
  bool _isFav      = false;
  bool _favLoading = false;
  bool _viewMode   = false; // true = read-only view, false = editable

  final _mealService = MealService();
  final _favService  = FavouriteService();
  final _picker      = ImagePicker();

  bool get _isEdit => widget.meal != null;

  double get _totalKcal    => _ingredients.fold(0.0, (s, i) => s + i.calories);
  double get _totalProtein => _ingredients.fold(0.0, (s, i) => s + i.protein);
  double get _totalCarbs   => _ingredients.fold(0.0, (s, i) => s + i.carbs);
  double get _totalFat     => _ingredients.fold(0.0, (s, i) => s + i.fat);

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _prefill(widget.meal!);
      _loadFav();
      _viewMode = true; // start in view mode when editing
    }
  }

  Future<void> _loadFav() async {
    try {
      final ids = await _favService.getFavouriteMealIds();
      if (mounted) setState(() => _isFav = ids.contains(widget.meal!.id));
    } catch (_) {}
  }

  Future<void> _toggleFav() async {
    if (_favLoading) return;
    setState(() => _favLoading = true);
    try {
      final newState = await _favService.toggleFavourite(widget.meal!.id, currentlyFavourited: _isFav);
      if (mounted) setState(() => _isFav = newState);
    } catch (e) {
      if (mounted) _snack(e.toString().replaceAll('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _favLoading = false);
    }
  }

  void _prefill(Meal meal) {
    _nameCtrl.text          = meal.name;
    _descCtrl.text          = meal.description;
    _directionsCtrl.text    = meal.recipeInstructions;
    _servingSizeCtrl.text = meal.servingSize.toInt().toString();
    _estimatedTime        = meal.estimatedTimeMin.clamp(0, 120);
    _type        = meal.type;
    _servingUnit = meal.servingUnit;
    _isPublic    = meal.isPublic;
    _existingPhotoUrl = meal.photoUrl;

    for (final i in meal.ingredients) {
      final q = i.quantity > 0 ? i.quantity : 1;
      _ingredients.add(_IngredientEntry(
        id: i.ingredientId,
        name: i.name,
        quantity: i.quantity,
        unit: i.unit,
        kcalPer100: i.caloriesContribution / q * 100,
        proteinPer100: i.proteinContribution / q * 100,
        carbsPer100: i.carbContribution / q * 100,
        fatPer100: i.fatContribution / q * 100,
      ));
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _directionsCtrl.dispose();
    _servingSizeCtrl.dispose();
    super.dispose();
  }

  // ── Actions ─────────────────────────────────

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library, color: kTeal),
            title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () async {
              Navigator.pop(context);
              final f = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
              if (f != null) setState(() => _image = File(f.path));
            },
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt, color: kTeal),
            title: const Text('Take a Photo', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () async {
              Navigator.pop(context);
              final f = await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
              if (f != null) setState(() => _image = File(f.path));
            },
          ),
          if (_image != null || _existingPhotoUrl != null)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Remove Photo', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                setState(() { _image = null; _existingPhotoUrl = null; });
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Future<void> _addIngredient() async {
    List<FoodItem>? picked;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FoodLogScreen(
          mealTitle: 'Ingredients',
          mealEmoji: '🥗',
          items: const [],
          addButtonColor: kTeal,
          onDone: (items, _) => picked = items,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      for (final item in picked!) {
        if (!item.isAdded) continue;
        final idx = _ingredients.indexWhere((i) => i.id == item.id);
        if (idx != -1) {
          _ingredients[idx].quantity += item.quantity > 0 ? item.quantity : 100;
        } else {
          _ingredients.add(_IngredientEntry(
            id: item.id,
            name: item.name,
            quantity: item.quantity > 0 ? item.quantity : 100,
            unit: item.unit,
            kcalPer100: item.kcalPer100,
            proteinPer100: item.proteinPer100,
            carbsPer100: item.carbsPer100,
            fatPer100: item.fatPer100,
          ));
        }
      }
    });
  }

  void _removeIngredient(int index) {
    setState(() => _ingredients.removeAt(index));
  }

  void _openIngredientDetail(int index) {
    final ing = _ingredients[index];
    final item = FoodItem(
      id:            ing.id,
      name:          ing.name,
      kcalPer100:    ing.kcalPer100,
      carbsPer100:   ing.carbsPer100,
      proteinPer100: ing.proteinPer100,
      fatPer100:     ing.fatPer100,
      unit:          ing.unit,
      quantity:      ing.quantity,
      isAdded:       true,
    );
    detail.FoodDetailSheet.show(
      context: context,
      item: item,
      mealName: _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Custom Meal',
      accentColor: kTeal,
      onSaveToMeal: (updatedItem, newQty) {
        setState(() {
          _ingredients[index].quantity = newQty;
        });
      },
    );
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _snack('Please enter a meal name', isError: true);
      return;
    }
    setState(() => _isLoading = true);
    try {
      final body = {
        'name': _nameCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'type': _type,
        'protein_grams': double.parse(_totalProtein.toStringAsFixed(1)),
        'carb_grams': double.parse(_totalCarbs.toStringAsFixed(1)),
        'fat_grams': double.parse(_totalFat.toStringAsFixed(1)),
        'serving_size': double.tryParse(_servingSizeCtrl.text) ?? 100,
        'serving_unit': _servingUnit,
        'estimated_time_to_prepare_min': _estimatedTime,
        'recipe_instructions': _directionsCtrl.text.trim(),
        'is_public': _isPublic,
        'ingredients': _ingredients.map((i) => {
          'ingredient_id': i.id,
          'quantity': i.quantity,
          'unit': i.unit,
        }).toList(),
        'tag_ids': <String>[],
      };

      Meal saved;
      if (_isEdit) {
        saved = await _mealService.updateMeal(widget.meal!.id, body);
      } else {
        saved = await _mealService.createMeal(body);
      }

      if (_image != null) {
        await _mealService.uploadMealPhoto(saved.id, _image!);
        saved = await _mealService.getMealById(saved.id);
      }

      if (!mounted) return;
      _snack(_isEdit ? 'Meal updated!' : 'Meal created!');
      Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceAll('Exception: ', '');
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Save Failed'),
          content: Text(msg),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : kTeal,
    ));
  }

  // ── Build ────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20, color: Colors.black87),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          _isEdit
              ? (_viewMode ? 'Meal Details' : 'Edit Meal')
              : 'Create Custom Meal',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        actions: [
          if (_isEdit && !_viewMode)
            _favLoading
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red)),
                  )
                : IconButton(
                    icon: Icon(
                      _isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: _isFav ? Colors.red : Colors.grey,
                    ),
                    onPressed: _toggleFav,
                  ),
          _isLoading
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: kTeal)),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(0, 8, 12, 8),
                  child: GestureDetector(
                    onTap: _viewMode
                        ? () => setState(() => _viewMode = false)
                        : _save,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFB8F568), Color(0xFF72AA12)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _viewMode ? 'Edit' : 'Save',
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          // Photo
          _PhotoCard(image: _image, existingUrl: _existingPhotoUrl, onPick: _pickImage),
          const SizedBox(height: 14),

          // Basic info
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label('Meal Name'),
            _field(_nameCtrl, hint: 'e.g. Grilled Chicken Bowl'),
            const SizedBox(height: 14),
            _label('Description'),
            _field(_descCtrl, hint: 'Short description...', maxLines: 2),
          ])),
          const SizedBox(height: 14),

          // Meal settings
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label('Meal Type'),
            const SizedBox(height: 8),
            _TypeDropdown(value: _type, onChanged: _viewMode ? (_) {} : (v) => setState(() => _type = v!)),
            const Divider(height: 24),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('Serving Size'),
                const SizedBox(height: 8),
                _field(_servingSizeCtrl, hint: '100', keyboardType: TextInputType.number),
              ])),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('Unit'),
                const SizedBox(height: 8),
                _UnitDropdown(value: _servingUnit, onChanged: _viewMode ? (_) {} : (v) => setState(() => _servingUnit = v!)),
              ])),
            ]),
            const Divider(height: 24),
            RulerMeasurement(
              icon: Icons.timer_outlined,
              label: 'PREP TIME',
              initialValue: _estimatedTime.toDouble(),
              min: 0,
              max: 120,
              units: const ['min'],
              selectedUnit: 'min',
              onValueChanged: _viewMode ? (_) {} : (v) => setState(() => _estimatedTime = v.toInt()),
              onUnitChanged: (_) {},
            ),
            const Divider(height: 24),
            Row(children: [
              const Expanded(child: Text('Share with Community', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
              Text(_isPublic ? 'Public' : 'Private', style: const TextStyle(fontSize: 13, color: kTeal, fontWeight: FontWeight.w600)),
              Switch(value: _isPublic, onChanged: _viewMode ? null : (v) => setState(() => _isPublic = v), activeThumbColor: kTeal),
            ]),
          ])),
          const SizedBox(height: 14),

          // Nutrition (auto-calculated)
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label('Nutrition (auto-calculated)'),
            const SizedBox(height: 14),
            Row(children: [
              _NutriBadge('${_totalKcal.toInt()}', 'kcal', const Color(0xFF8BC53F)),
              const SizedBox(width: 8),
              _NutriBadge('${_totalProtein.toStringAsFixed(1)}g', 'Protein', kPurple),
              const SizedBox(width: 8),
              _NutriBadge('${_totalCarbs.toStringAsFixed(1)}g', 'Carb', kYellow),
              const SizedBox(width: 8),
              _NutriBadge('${_totalFat.toStringAsFixed(1)}g', 'Fat', kOrange),
            ]),
          ])),
          const SizedBox(height: 14),

          // Ingredients
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Text('Ingredients', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
              if (!_viewMode)
                TextButton.icon(
                  onPressed: _addIngredient,
                  icon: const Icon(Icons.add, size: 16, color: kTeal),
                  label: const Text('Add', style: TextStyle(color: kTeal, fontWeight: FontWeight.w700)),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                ),
            ]),
            if (_ingredients.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: Text('No ingredients yet. Tap Add to start.', style: TextStyle(color: Colors.grey, fontSize: 13))),
              )
            else
              ...List.generate(_ingredients.length, (i) {
                final ing = _ingredients[i];
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(children: [
                    const Icon(Icons.circle, size: 7, color: kTeal),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _openIngredientDetail(i),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(ing.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: kTeal)),
                          Text('${ing.quantity.toStringAsFixed(0)}${ing.unit} · ${ing.calories.toInt()} kcal',
                              style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ]),
                      ),
                    ),
                    if (!_viewMode)
                      GestureDetector(
                        onTap: () => _removeIngredient(i),
                        child: const Icon(Icons.close, size: 18, color: Colors.grey),
                      ),
                  ]),
                );
              }),
          ])),
          const SizedBox(height: 14),

          // Recipe instructions
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label('Recipe Instructions'),
            const SizedBox(height: 10),
            TextField(
              controller: _directionsCtrl,
              maxLines: 5,
              readOnly: _viewMode,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: '1. Step one\n2. Step two...',
                hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                filled: true,
                fillColor: const Color(0xFFF8F8F8),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kTeal, width: 1.5)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.all(14),
              ),
            ),
          ])),
        ],
      ),
    );
  }

  Widget _label(String text) => Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black87));

  Widget _field(TextEditingController ctrl, {String? hint, int maxLines = 1, TextInputType? keyboardType}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardType: keyboardType,
      readOnly: _viewMode,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black87),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFBBBBBB), fontWeight: FontWeight.w400, fontSize: 15),
        filled: true,
        fillColor: _viewMode ? const Color(0xFFF8F8F8) : Colors.white,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFDDDDDD), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: kTeal, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        isDense: true,
      ),
    );
  }
}

// ─────────────────────────────────────────────
// INGREDIENT PICKER SHEET
// ─────────────────────────────────────────────

class _IngredientPickerSheet extends StatefulWidget {
  const _IngredientPickerSheet();

  @override
  State<_IngredientPickerSheet> createState() => _IngredientPickerSheetState();
}

class _IngredientPickerSheetState extends State<_IngredientPickerSheet> {
  static const kTeal = Color(0xFF8BC53F);

  final _searchCtrl = TextEditingController();
  final _service    = IngredientService();
  Timer? _debounce;

  List<FoodItem> _items = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _fetch();
    _searchCtrl.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 400), _fetch);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() => _loading = true);
    try {
      final results = await _service.getIngredients(search: _searchCtrl.text, limit: 20);
      setState(() => _items = results);
    } catch (_) {
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _onTap(FoodItem item) async {
    _IngredientEntry? result;
    await detail.FoodDetailSheet.show(
      context: context,
      item: item,
      mealName: 'Custom Meal',
      accentColor: kTeal,
      onSaveToMeal: (updatedItem, qty) {
        result = _IngredientEntry(
          id: updatedItem.id,
          name: updatedItem.name,
          quantity: qty,
          unit: updatedItem.unit,
          kcalPer100: updatedItem.kcalPer100,
          proteinPer100: updatedItem.proteinPer100,
          carbsPer100: updatedItem.carbsPer100,
          fatPer100: updatedItem.fatPer100,
        );
      },
    );
    if (result != null && mounted) {
      Navigator.pop(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, ctrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(children: [
          const SizedBox(height: 8),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search ingredients...',
                prefixIcon: const Icon(Icons.search, color: kTeal),
                filled: true,
                fillColor: const Color(0xFFF5F7F5),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kTeal, width: 1.5)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: kTeal))
                : _items.isEmpty
                    ? const Center(child: Text('No ingredients found', style: TextStyle(color: Colors.grey)))
                    : ListView.separated(
                        controller: ctrl,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: _items.length,
                        separatorBuilder: (context, index) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final item = _items[i];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            title: Text(item.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            subtitle: Text('${item.kcalPer100.toInt()} kcal / 100${item.unit.contains('ml') ? 'ml' : 'g'}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            trailing: const Icon(Icons.add_circle_outline, color: kTeal),
                            onTap: () => _onTap(item),
                          );
                        },
                      ),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// SHARED SUB-WIDGETS
// ─────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE8EDE8)),
    ),
    child: child,
  );
}

class _PhotoCard extends StatelessWidget {
  final File? image;
  final String? existingUrl;
  final VoidCallback onPick;
  const _PhotoCard({this.image, this.existingUrl, required this.onPick});

  @override
  Widget build(BuildContext context) {
    const kTeal = Color(0xFF8BC53F);
    return GestureDetector(
      onTap: onPick,
      child: Container(
        height: 160,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8EDE8)),
        ),
        child: Stack(fit: StackFit.expand, children: [
          if (image != null)
            Image.file(image!, fit: BoxFit.cover)
          else if (existingUrl != null && existingUrl!.isNotEmpty)
            CachedNetworkImage(
              imageUrl: existingUrl!,
              cacheKey: ApiConstants.imageCacheKey(existingUrl!),
              fit: BoxFit.cover,
              errorWidget: (_, _, _) => const Center(child: Icon(Icons.broken_image_outlined, size: 40, color: Colors.grey)),
            )
          else
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kTeal.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: const Icon(Icons.camera_alt_outlined, size: 32, color: kTeal),
              ),
              const SizedBox(height: 10),
              const Text('Add Meal Photo', style: TextStyle(fontSize: 13, color: kTeal, fontWeight: FontWeight.w700)),
            ]),
          if (image != null || (existingUrl != null && existingUrl!.isNotEmpty))
            Positioned(
              bottom: 10, right: 10,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.edit, color: Colors.white, size: 16),
              ),
            ),
        ]),
      ),
    );
  }
}

const _kFieldBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(10)),
  borderSide: BorderSide(color: Color(0xFFDDDDDD), width: 1),
);
const _kFieldFocusBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(10)),
  borderSide: BorderSide(color: Color(0xFF8BC53F), width: 1.5),
);
const _kFieldDecoration = InputDecoration(
  filled: true,
  fillColor: Colors.white,
  enabledBorder: _kFieldBorder,
  focusedBorder: _kFieldFocusBorder,
  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
);

class _TypeDropdown extends StatelessWidget {
  final String value;
  final ValueChanged<String?> onChanged;
  const _TypeDropdown({required this.value, required this.onChanged});

  static const _types = ['BREAKFAST', 'LUNCH', 'DINNER', 'SNACK'];

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: value,
    onChanged: onChanged,
    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF999999)),
    decoration: _kFieldDecoration,
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87),
    items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
  );
}

class _UnitDropdown extends StatelessWidget {
  final String value;
  final ValueChanged<String?> onChanged;
  const _UnitDropdown({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
    initialValue: value,  
    onChanged: onChanged,
    icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF999999)),
    decoration: _kFieldDecoration,
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87),
    items: ['g', 'ml', 'oz', 'cup', 'tbsp', 'tsp']
        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
        .toList(),
  );
}

class _NutriBadge extends StatelessWidget {
  final String value, label;
  final Color color;
  const _NutriBadge(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFECF2EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.black87)),
        ],
      ),
    ),
  );
}

// ─────────────────────────────────────────────
// RULER MEASUREMENT
// ─────────────────────────────────────────────

class RulerMeasurement extends StatefulWidget {
  final IconData icon;
  final String label;
  final double initialValue;
  final double min;
  final double max;
  final List<String> units;
  final String selectedUnit;
  final ValueChanged<double> onValueChanged;
  final ValueChanged<String> onUnitChanged;

  const RulerMeasurement({
    super.key,
    required this.icon,
    required this.label,
    required this.initialValue,
    required this.min,
    required this.max,
    required this.units,
    required this.selectedUnit,
    required this.onValueChanged,
    required this.onUnitChanged,
  });

  @override
  State<RulerMeasurement> createState() => _RulerMeasurementState();
}

class _RulerMeasurementState extends State<RulerMeasurement> {
  static const Color primaryGreen = Color(0xFF78B13F);
  static const double pxPerUnit = 10.0;
  static const double rulerH = 58.0;
  static const double majorH = 32.0;
  static const double minorH = 16.0;
  static const double textAreaH = 13.0;
  static const double gap = 2.0;

  late double _currentValue;
  late ScrollController _sc;
  double _viewHalfWidth = 0;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.initialValue.clamp(widget.min, widget.max);
  }

  void _initController(double halfWidth) {
    if (_viewHalfWidth == halfWidth) return;
    _viewHalfWidth = halfWidth;
    final initialOffset = (_currentValue - widget.min) * pxPerUnit;
    _sc = ScrollController(initialScrollOffset: initialOffset);
    _sc.addListener(_onScroll);
  }

  void _onScroll() {
    final maxOffset = (widget.max - widget.min) * pxPerUnit;
    final offset = _sc.offset.clamp(0.0, maxOffset);
    final raw = widget.min + offset / pxPerUnit;
    final snapped = raw.clamp(widget.min, widget.max).roundToDouble();
    if (snapped != _currentValue) {
      setState(() => _currentValue = snapped);
      widget.onValueChanged(snapped);
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(widget.icon, color: primaryGreen, size: 26),
            const SizedBox(width: 8),
            Text(
              widget.label,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const Spacer(),
            _buildUnitToggle(),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: RichText(
            text: TextSpan(children: [
              TextSpan(
                text: '${_currentValue.toInt()}',
                style: const TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  height: 1,
                ),
              ),
              TextSpan(
                text: widget.selectedUnit,
                style: const TextStyle(
                  fontSize: 18,
                  color: primaryGreen,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(builder: (context, constraints) {
          final viewWidth = constraints.maxWidth;
          final halfWidth = viewWidth / 2;
          _initController(halfWidth);

          final totalUnits = (widget.max - widget.min).toInt();

          return Container(
            height: rulerH,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  offset: const Offset(0, 4),
                  blurRadius: 10,
                  spreadRadius: -2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Stack(
                children: [
                  SingleChildScrollView(
                    controller: _sc,
                    scrollDirection: Axis.horizontal,
                    physics: const ClampingScrollPhysics(),
                    child: SizedBox(
                      width: totalUnits * pxPerUnit + viewWidth,
                      height: rulerH,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: halfWidth),
                        child: CustomPaint(
                          size: Size(totalUnits * pxPerUnit, rulerH),
                          painter: _RulerPainter(
                            min: widget.min,
                            max: widget.max,
                            currentValue: _currentValue,
                            pxPerUnit: pxPerUnit,
                            primaryGreen: primaryGreen,
                            majorH: majorH,
                            minorH: minorH,
                            totalHeight: rulerH,
                            textAreaH: textAreaH,
                            gap: gap,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: halfWidth - 1,
                    top: rulerH - majorH - textAreaH - gap,
                    child: Container(
                      width: 2,
                      height: majorH,
                      decoration: BoxDecoration(
                        color: primaryGreen,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildUnitToggle() {
    if (widget.units.length <= 1) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF0F0F0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: widget.units.map((u) {
          final isActive = widget.selectedUnit == u;
          return GestureDetector(
            onTap: () => widget.onUnitChanged(u),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: isActive ? primaryGreen : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                u,
                style: TextStyle(
                  fontSize: 13,
                  color: isActive ? Colors.white : Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RulerPainter extends CustomPainter {
  final double min, max, currentValue, pxPerUnit;
  final Color primaryGreen;
  final double majorH, minorH, totalHeight, textAreaH, gap;

  _RulerPainter({
    required this.min,
    required this.max,
    required this.currentValue,
    required this.pxPerUnit,
    required this.primaryGreen,
    required this.majorH,
    required this.minorH,
    required this.totalHeight,
    required this.textAreaH,
    required this.gap,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final majorPaint = Paint()
      ..color = const Color(0xFFAAAAAA)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final minorPaint = Paint()
      ..color = const Color(0xFFD0D0D0)
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    final totalUnits = (max - min).toInt();
    final tickBaseY = totalHeight - textAreaH - gap;

    for (int i = 0; i <= totalUnits; i++) {
      final value = min + i;
      final isMajor = (value % 5 == 0);
      final x = i * pxPerUnit;
      final tickHt = isMajor ? majorH : minorH;
      final paint = isMajor ? majorPaint : minorPaint;

      canvas.drawLine(
        Offset(x, tickBaseY),
        Offset(x, tickBaseY - tickHt),
        paint,
      );

      if (isMajor) {
        final isSelected = value == currentValue;
        final tp = TextPainter(
          text: TextSpan(
            text: '${value.toInt()}',
            style: TextStyle(
              fontSize: 10,
              color: isSelected ? primaryGreen : const Color(0xFF999999),
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        tp.layout();
        tp.paint(canvas, Offset(x - tp.width / 2, tickBaseY + gap));
      }
    }
  }

  @override
  bool shouldRepaint(_RulerPainter old) => old.currentValue != currentValue;
}
