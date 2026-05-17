import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'logFood.dart';

// ─────────────────────────────────────────────
// MODEL
// ─────────────────────────────────────────────

class MealIngredient {
  final String name;
  final double kcal;
  final double quantity;
  final String unit;

  const MealIngredient({
    required this.name,
    required this.kcal,
    required this.quantity,
    required this.unit,
  });
}

// ─────────────────────────────────────────────
// CREATE MEAL SCREEN
// ─────────────────────────────────────────────

class CreateMealScreen extends StatefulWidget {
  final void Function(String name, bool isPublic, List<MealIngredient> ingredients, String directions)? onSave;

  const CreateMealScreen({
    super.key,
    this.onSave,
  });

  @override
  State<CreateMealScreen> createState() => _CreateMealScreenState();
}

class _CreateMealScreenState extends State<CreateMealScreen> {
  final _mealNameController = TextEditingController();
  final _directionsController = TextEditingController();
  bool _isPublic = true;
  File? _image;
  final ImagePicker _picker = ImagePicker();

  final List<MealIngredient> _ingredients = [];

  double get _totalKcal => _ingredients.fold(0.0, (s, i) => s + i.kcal);

  @override
  void dispose() {
    _mealNameController.dispose();
    _directionsController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFF2DC5A2)),
                title: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () async {
                  Navigator.of(context).pop();
                  final XFile? pickedFile = await _picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 80,
                  );
                  if (pickedFile != null) setState(() => _image = File(pickedFile.path));
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera, color: Color(0xFF2DC5A2)),
                title: const Text('Take a Photo', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () async {
                  Navigator.of(context).pop();
                  final XFile? pickedFile = await _picker.pickImage(
                    source: ImageSource.camera,
                    imageQuality: 80,
                  );
                  if (pickedFile != null) setState(() => _image = File(pickedFile.path));
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _onAddFood() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FoodLogScreen(
          mealTitle: 'Add Ingredient',
          mealEmoji: '🥗',
          items: const [], // TODO: Pass searchable items
          onDone: (_) => Navigator.pop(context),
        ),
      ),
    );
  }

  void _onSave() {
    widget.onSave?.call(
      _mealNameController.text.trim(),
      _isPublic,
      _ingredients,
      _directionsController.text.trim(),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const kTeal = Color(0xFF2DC5A2);
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2F0),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87, size: 20),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: const Text(
          'Create a Custom Meal',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.black87,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _onSave,
            child: const Text(
              'Save',
              style: TextStyle(
                color: kTeal,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
        children: [
          _PhotoCard(image: _image, onPick: _pickImage),
          const SizedBox(height: 14),
          _SectionCard(child: _MealNameField(controller: _mealNameController)),
          const SizedBox(height: 14),
          _SectionCard(
            child: _ShareRow(
              isPublic: _isPublic,
              onToggle: (val) => setState(() => _isPublic = val),
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(child: _NutritionSummary(totalKcal: _totalKcal)),
          const SizedBox(height: 14),
          _SectionCard(
            child: _IngredientsSection(
              ingredients: _ingredients,
              onAddFood: _onAddFood,
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(child: _DirectionsSection(controller: _directionsController)),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0E0E0).withOpacity(0.6)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: child,
    );
  }
}

class _PhotoCard extends StatelessWidget {
  final File? image;
  final VoidCallback onPick;
  const _PhotoCard({this.image, required this.onPick});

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
          border: Border.all(color: const Color(0xFFE0E0E0).withOpacity(0.6)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              Image.file(image!, fit: BoxFit.cover),
            if (image == null)
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: kTeal.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt_outlined, size: 36, color: kTeal),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Add Photo',
                    style: TextStyle(fontSize: 14, color: kTeal, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            if (image != null)
              Positioned(
                bottom: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                  child: const Icon(Icons.edit, color: Colors.white, size: 16),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MealNameField extends StatelessWidget {
  final TextEditingController controller;
  const _MealNameField({required this.controller});
  @override
  Widget build(BuildContext context) {
    const kTeal = Color(0xFF2DC5A2);
    return TextField(
      controller: controller,
      style: const TextStyle(fontSize: 15, color: Colors.black87, fontWeight: FontWeight.w600),
      decoration: const InputDecoration(
        labelText: 'Meal Name',
        labelStyle: TextStyle(color: kTeal, fontSize: 13, fontWeight: FontWeight.w700),
        border: InputBorder.none,
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: kTeal, width: 1)),
        focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: kTeal, width: 2)),
        contentPadding: EdgeInsets.zero,
      ),
    );
  }
}

class _ShareRow extends StatelessWidget {
  final bool isPublic;
  final ValueChanged<bool> onToggle;
  const _ShareRow({required this.isPublic, required this.onToggle});
  @override
  Widget build(BuildContext context) {
    const kTeal = Color(0xFF2DC5A2);
    return Row(
      children: [
        const Text(
          'Share with Community',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
        ),
        const Spacer(),
        Text(
          isPublic ? 'Public' : 'Private',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kTeal),
        ),
        const SizedBox(width: 8),
        Switch(
          value: isPublic,
          onChanged: onToggle,
          activeThumbColor: kTeal,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ],
    );
  }
}

class _NutritionSummary extends StatelessWidget {
  final double totalKcal;
  const _NutritionSummary({required this.totalKcal});
  @override
  Widget build(BuildContext context) {
    // Exact colors from nutrationHome.dart
    const kGreen = Color(0xFF66BB6A);
    const kPurple = Color(0xFF7E57C2);
    const kOrange = Color(0xFFFF8C42);
    const kYellow = Color(0xFFFFB300);

    return Row(
      children: [
        SizedBox(
          width: 64, height: 64,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: totalKcal > 0 ? 1 : 0, 
                strokeWidth: 5, 
                backgroundColor: const Color(0xFFE0E0E0), 
                color: kGreen, // Matches Home Screen
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    totalKcal.toStringAsFixed(0),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Colors.black87,
                    ),
                  ),
                  const Text(
                    'kcal',
                    style: TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 24),
        const Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _MacroStat(label: 'Protein', value: '0g', valueColor: kPurple),
              _MacroStat(label: 'Fat', value: '0g', valueColor: kOrange),
              _MacroStat(label: 'Carb', value: '0g', valueColor: kYellow),
            ],
          ),
        ),
      ],
    );
  }
}

class _MacroStat extends StatelessWidget {
  final String label, value; final Color valueColor;
  const _MacroStat({required this.label, required this.value, required this.valueColor});
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Text(
        value,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: valueColor),
      ),
      Text(
        label,
        style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.w600),
      ),
    ]);
  }
}

class _IngredientsSection extends StatelessWidget {
  final List<MealIngredient> ingredients;
  final VoidCallback? onAddFood;
  const _IngredientsSection({required this.ingredients, this.onAddFood});
  @override
  Widget build(BuildContext context) {
    const kTeal = Color(0xFF2DC5A2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Ingredients',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87),
            ),
            const Spacer(),
            GestureDetector(
              onTap: onAddFood,
              child: const Text(
                'Add',
                style: TextStyle(fontSize: 14, color: kTeal, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        if (ingredients.isEmpty) ...[
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'No ingredients yet. Tap Add to start.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500),
            ),
          ),
        ] else ...[
          const SizedBox(height: 10),
          ...ingredients.map((ing) => _IngredientRow(ingredient: ing)),
        ],
      ],
    );
  }
}

class _IngredientRow extends StatelessWidget {
  final MealIngredient ingredient;
  const _IngredientRow({required this.ingredient});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        const Icon(Icons.circle, size: 8, color: Color(0xFF2DC5A2)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            ingredient.name,
            style: const TextStyle(fontSize: 14, color: Colors.black87, fontWeight: FontWeight.w500),
          ),
        ),
        Text(
          '${ingredient.kcal.toStringAsFixed(0)} kcal',
          style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600),
        ),
      ]),
    );
  }
}

class _DirectionsSection extends StatelessWidget {
  final TextEditingController controller;
  const _DirectionsSection({required this.controller});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Directions',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: controller,
          maxLines: 4,
          style: const TextStyle(fontSize: 13, color: Colors.black87),
          decoration: InputDecoration(
            hintText: 'Add instructions for this meal...',
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
            filled: true, fillColor: const Color(0xFFF9F9F9),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }
}
