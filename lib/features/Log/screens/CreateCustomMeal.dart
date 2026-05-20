import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/meal_model.dart';
import '../models/food_item.dart';
import '../services/meal_service.dart';
import '../services/ingredient_service.dart';
import '../services/favourite_service.dart';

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
  static const kTeal   = Color(0xFF2DC5A2);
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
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
          ],
        ),
      ),
    );
  }

  Future<void> _addIngredient() async {
    final entry = await showModalBottomSheet<_IngredientEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _IngredientPickerSheet(),
    );
    if (entry != null) {
      setState(() {
        final idx = _ingredients.indexWhere((i) => i.id == entry.id);
        if (idx != -1) {
          _ingredients[idx].quantity += entry.quantity;
        } else {
          _ingredients.add(entry);
        }
      });
    }
  }

  void _removeIngredient(int index) {
    setState(() => _ingredients.removeAt(index));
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
      }

      if (!mounted) return;
      _snack(_isEdit ? 'Meal updated!' : 'Meal created!');
      Navigator.pop(context, saved);
    } catch (e) {
      if (mounted) _snack(e.toString().replaceAll('Exception: ', ''), isError: true);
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
      backgroundColor: const Color(0xFFF2F4F3),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 20, color: Colors.black87),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          _isEdit ? 'Edit Meal' : 'Create Custom Meal',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        actions: [
          if (_isEdit)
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
              : TextButton(
                  onPressed: _save,
                  child: const Text('Save', style: TextStyle(color: kTeal, fontSize: 15, fontWeight: FontWeight.w700)),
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
            _TypeDropdown(value: _type, onChanged: (v) => setState(() => _type = v!)),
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
                _UnitDropdown(value: _servingUnit, onChanged: (v) => setState(() => _servingUnit = v!)),
              ])),
            ]),
            const Divider(height: 24),
            _label('PREP TIME (MIN)'),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: kTeal, borderRadius: BorderRadius.circular(20)),
                child: Text('$_estimatedTime', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: kTeal,
                inactiveTrackColor: const Color(0xFFE0E0E0),
                thumbColor: Colors.white,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
                overlayColor: kTeal.withValues(alpha: 0.15),
                trackHeight: 4,
              ),
              child: Slider(
                value: _estimatedTime.toDouble(),
                min: 0,
                max: 120,
                divisions: 24,
                onChanged: (v) => setState(() => _estimatedTime = v.toInt()),
              ),
            ),
            const Divider(height: 24),
            Row(children: [
              const Expanded(child: Text('Share with Community', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
              Text(_isPublic ? 'Public' : 'Private', style: const TextStyle(fontSize: 13, color: kTeal, fontWeight: FontWeight.w600)),
              Switch(value: _isPublic, onChanged: (v) => setState(() => _isPublic = v), activeThumbColor: kTeal),
            ]),
          ])),
          const SizedBox(height: 14),

          // Nutrition (auto-calculated)
          _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label('Nutrition (auto-calculated)'),
            const SizedBox(height: 14),
            Row(children: [
              _NutriBadge('${_totalKcal.toInt()}', 'kcal', const Color(0xFF66BB6A)),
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
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(ing.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      Text('${ing.quantity.toStringAsFixed(0)}${ing.unit} · ${ing.calories.toInt()} kcal',
                          style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ])),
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
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: '1. Step one\n2. Step two...',
                hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                filled: true,
                fillColor: const Color(0xFFF8F8F8),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.all(14),
              ),
            ),
          ])),
        ],
      ),
    );
  }

  Widget _label(String text) => Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.grey));

  Widget _field(TextEditingController ctrl, {String? hint, int maxLines = 1, TextInputType? keyboardType}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.black87),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFBBBBBB), fontWeight: FontWeight.w400, fontSize: 15),
        filled: true,
        fillColor: Colors.white,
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
  static const kTeal = Color(0xFF2DC5A2);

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
    final qtyCtrl = TextEditingController(text: '100');
    String unit = item.unit.contains('ml') ? 'ml' : 'g';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${item.kcalPer100.toInt()} kcal per 100$unit', style: const TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 14),
          TextField(
            controller: qtyCtrl,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Quantity ($unit)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kTeal, width: 2)),
            ),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add', style: TextStyle(color: kTeal, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final qty = double.tryParse(qtyCtrl.text) ?? 100;
      Navigator.pop(context, _IngredientEntry(
        id: item.id,
        name: item.name,
        quantity: qty,
        unit: unit,
        kcalPer100: item.kcalPer100,
        proteinPer100: item.proteinPer100,
        carbsPer100: item.carbsPer100,
        fatPer100: item.fatPer100,
      ));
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
                        separatorBuilder: (_, _) => const Divider(height: 1),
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
    const kTeal = Color(0xFF2DC5A2);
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
          if (image != null)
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
  borderSide: BorderSide(color: Color(0xFF2DC5A2), width: 1.5),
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
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
      child: Column(children: [
        Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: TextStyle(fontSize: 10, color: color.withValues(alpha: 0.8), fontWeight: FontWeight.w600)),
      ]),
    ),
  );
}
