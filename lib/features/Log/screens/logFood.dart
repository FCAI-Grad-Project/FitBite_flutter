import 'dart:async';
import 'package:flutter/material.dart';
import '../models/food_item.dart';
import '../models/meal_model.dart';
import '../services/ingredient_service.dart';
import '../services/meal_service.dart';
import 'food_details_sheet.dart' as detail;
import 'CreateCustomMeal.dart';

class FoodLogScreen extends StatefulWidget {
  final String mealTitle;         
  final String mealEmoji;         
  final List<FoodItem> items; // Initial items from previous session/home
  final List<String> tabs;
  final void Function(List<FoodItem>)? onDone;
  final VoidCallback? onScanCamera;
  final Color addButtonColor;

  const FoodLogScreen({
    super.key,
    required this.mealTitle,
    required this.mealEmoji,
    required this.items,
    this.tabs = const ['All', 'Ingredients', 'Meals', 'Starred'],
    this.onDone,
    this.onScanCamera,
    this.addButtonColor = const Color(0xFF2DC5A2),
  });

  @override
  State<FoodLogScreen> createState() => _FoodLogScreenState();
}

class _FoodLogScreenState extends State<FoodLogScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final IngredientService _ingredientService = IngredientService();
  final MealService _mealService = MealService();

  List<FoodItem> _apiItems = [];
  late List<FoodItem> _displayedItems;
  bool _isLoading = false;
  String _query = '';
  String? _errorMessage;
  Timer? _debounce;

  List<Meal> _meals = [];
  bool _mealsLoading = false;
  String? _mealsError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: widget.tabs.length, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _displayedItems = List.from(widget.items);
    _loadIngredients();
    _loadMeals();

    _searchController.addListener(() {
      final text = _searchController.text;
      if (text == _query) return;
      setState(() => _query = text);
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 500), () {
        _loadIngredients();
        _loadMeals();
      });
    });
  }

  Future<void> _loadMeals() async {
    setState(() { _mealsLoading = true; _mealsError = null; });
    try {
      final meals = await _mealService.getMeals(
        search: _query,
        limit: _query.isEmpty ? 20 : 50,
      );
      setState(() => _meals = meals);
    } catch (e) {
      debugPrint("Error loading meals: $e");
      setState(() => _mealsError = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _mealsLoading = false);
    }
  }

  Future<void> _loadIngredients() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      final ingredients = await _ingredientService.getIngredients(
        search: _query,
        limit: _query.isEmpty ? 20 : 100,
      );
      setState(() => _apiItems = ingredients);
    } catch (e) {
      debugPrint("Error loading ingredients: $e");
      setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Sync API items with local 'isAdded' and 'isStarred' states
  List<FoodItem> get _syncedApiItems {
    return _apiItems.map((apiItem) {
      return _displayedItems.firstWhere(
        (local) => local.id == apiItem.id,
        orElse: () => apiItem,
      );
    }).toList();
  }

  List<FoodItem> get _currentList {
    final apiList = _syncedApiItems;
    if (_tabController.index == 0 || _tabController.index == 1) {
      return apiList;
    }

    // Filter logic for Starred tab
    if (_tabController.index == 3) {
      return _displayedItems.where((f) => f.isStarred).toList();
    }

    if (_query.isEmpty) return _displayedItems;
    return _displayedItems.where((f) => f.name.toLowerCase().contains(_query.toLowerCase())).toList();
  }

  int get _addedCount => _displayedItems.where((f) => f.isAdded).length;
  
  double get _totalKcal => _displayedItems
      .where((f) => f.isAdded)
      .fold(0.0, (sum, f) => sum + f.scaledKcal(f.quantity));

  Future<void> _openFoodDetails(FoodItem item) async {
    FoodItem fullItem = item;
    try {
      fullItem = await _ingredientService.getIngredientById(item.id);
      fullItem.isAdded = item.isAdded;
      fullItem.isStarred = item.isStarred;
      fullItem.quantity = item.quantity;
    } catch (_) {
      // fallback to list data if single fetch fails
    }

    if (!mounted) return;

    detail.FoodDetailSheet.show(
      context: context,
      item: fullItem,
      mealName: widget.mealTitle,
      accentColor: widget.addButtonColor,
      onSaveToMeal: (updatedItem, quantity) {
        setState(() {
          final index = _displayedItems.indexWhere((f) => f.id == updatedItem.id);
          if (index != -1) {
            _displayedItems[index] = updatedItem;
          } else {
            _displayedItems.add(updatedItem);
          }
        });
      },
      onStarToggled: () => setState(() {}),
    );
  }

  @override
  Widget build(BuildContext context) {
    const kBg = Color(0xFFF5F7F5);

    return Scaffold(
      backgroundColor: kBg,
      appBar: _AppBar(
        searchController: _searchController,
        onScanCamera: widget.onScanCamera,
      ),
      body: Column(
        children: [
          _TabBar(controller: _tabController, tabs: widget.tabs),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 'All' Tab
                _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF2DC5A2)))
                  : _errorMessage != null
                    ? _ErrorState(message: _errorMessage!, onRetry: _loadIngredients)
                    : _FoodList(items: _currentList, addButtonColor: widget.addButtonColor, onAddPressed: _openFoodDetails, showSearchHint: _query.isEmpty),

                // 'Ingredients' Tab
                _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF2DC5A2)))
                  : _errorMessage != null
                    ? _ErrorState(message: _errorMessage!, onRetry: _loadIngredients)
                    : _FoodList(items: _currentList, addButtonColor: widget.addButtonColor, onAddPressed: _openFoodDetails, showSearchHint: _query.isEmpty),

                // 'Meals' Tab
                _MealsTabContent(
                  meals: _meals,
                  isLoading: _mealsLoading,
                  errorMessage: _mealsError,
                  onRetry: _loadMeals,
                  showSearchHint: _query.isEmpty,
                ),

                // 'Starred' Tab
                _FoodList(items: _currentList.where((f) => f.isStarred).toList(), addButtonColor: widget.addButtonColor, onAddPressed: _openFoodDetails),
              ],
            ),
          ),
          _BottomBar(
            mealEmoji: widget.mealEmoji,
            mealTitle: widget.mealTitle,
            addedCount: _addedCount,
            totalKcal: _totalKcal,
            onDone: () {
              final added = _displayedItems.where((f) => f.isAdded).toList();
              widget.onDone?.call(added);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }
}

class _MealsTabContent extends StatelessWidget {
  final List<Meal> meals;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final bool showSearchHint;

  const _MealsTabContent({
    required this.meals,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    this.showSearchHint = false,
  });

  @override
  Widget build(BuildContext context) {
    const kPurple = Color(0xFF8E24AA);

    return Container(
      color: const Color(0xFFF9F6FB),
      child: Column(
        children: [
          // Action buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    icon: Icons.restaurant_menu_outlined,
                    label: 'Create a\nCustom Meal',
                    color: kPurple,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateMealScreen())),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.soup_kitchen_outlined,
                    label: 'Discover\nMeals',
                    color: kPurple,
                    onTap: () {},
                  ),
                ),
              ],
            ),
          ),

          // Meals list
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF8E24AA)))
                : errorMessage != null
                    ? _ErrorState(message: errorMessage!, onRetry: onRetry)
                    : meals.isEmpty
                        ? const Center(child: Text('No meals found', style: TextStyle(color: Colors.grey)))
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            itemCount: meals.length + (showSearchHint ? 1 : 0),
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              if (showSearchHint && index == meals.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Center(child: Text('Search to find more meals', style: TextStyle(fontSize: 12, color: Colors.grey))),
                                );
                              }
                              return _MealCard(meal: meals[index]);
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  final Meal meal;
  const _MealCard({required this.meal});

  @override
  Widget build(BuildContext context) {
    const kPurple = Color(0xFF8E24AA);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8EDE8)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(meal.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: kPurple.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(meal.type, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: kPurple)),
              ),
            ],
          ),
          if (meal.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(meal.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              _macroChip('${meal.totalCalories.toInt()} kcal', Icons.local_fire_department_rounded, const Color(0xFFFF8C42)),
              const SizedBox(width: 8),
              _macroChip('P ${meal.proteinGrams.toInt()}g', Icons.fitness_center, const Color(0xFF7E57C2)),
              const SizedBox(width: 8),
              _macroChip('C ${meal.carbGrams.toInt()}g', Icons.grain, const Color(0xFFFFB300)),
              const SizedBox(width: 8),
              _macroChip('F ${meal.fatGrams.toInt()}g', Icons.water_drop_outlined, const Color(0xFF29B6F6)),
            ],
          ),
          if (meal.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: meal.tags.take(3).map((tag) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFF3E5F5), borderRadius: BorderRadius.circular(20)),
                child: Text(tag.name, style: const TextStyle(fontSize: 10, color: kPurple, fontWeight: FontWeight.w600)),
              )).toList(),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.timer_outlined, size: 14, color: Colors.grey),
              const SizedBox(width: 4),
              Text('${meal.estimatedTimeMin} min', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: kPurple.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                child: const Text('Add', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kPurple)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _macroChip(String label, IconData icon, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 140,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8EDE8)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 12),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color, height: 1.2)),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Retry'),
              style: TextButton.styleFrom(foregroundColor: Color(0xFF2DC5A2)),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodList extends StatelessWidget {
  final List<FoodItem> items;
  final Color addButtonColor;
  final ValueChanged<FoodItem> onAddPressed;
  final bool showSearchHint;
  const _FoodList({
    required this.items,
    required this.addButtonColor,
    required this.onAddPressed,
    this.showSearchHint = false,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Center(child: Text('No items found', style: TextStyle(color: Colors.grey)));
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: items.length + (showSearchHint ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (showSearchHint && index == items.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: Text(
                'Search to find more ingredients',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          );
        }
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE8EDE8)),
          ),
          child: ListTile(
            onTap: () => onAddPressed(items[index]),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            title: Text(items[index].name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
            subtitle: Text('${items[index].kcalPer100.toInt()} kcal, ${items[index].unit}', style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
            trailing: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: addButtonColor.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: Icon(items[index].isAdded ? Icons.check : Icons.add, color: addButtonColor, size: 20),
            ),
          ),
        );
      },
    );
  }
}

class _AppBar extends StatelessWidget implements PreferredSizeWidget {
  final TextEditingController searchController;
  final VoidCallback? onScanCamera;
  const _AppBar({required this.searchController, this.onScanCamera});

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    const kTeal = Color(0xFF2DC5A2);
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black54), onPressed: () => Navigator.pop(context)),
          Expanded(
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7F5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kTeal, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: kTeal.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: searchController,
                style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A1A)),
                decoration: InputDecoration(
                  hintText: 'Search ingredients...',
                  hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: Color(0xFF2DC5A2)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(icon: const Icon(Icons.camera_alt_outlined, color: Colors.grey), onPressed: onScanCamera),
        ],
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  final TabController controller;
  final List<String> tabs;
  const _TabBar({required this.controller, required this.tabs});

  @override
  Widget build(BuildContext context) {
    const kTeal = Color(0xFF2DC5A2);
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: controller,
        labelColor: kTeal,
        unselectedLabelColor: Colors.grey,
        indicatorColor: kTeal,
        indicatorWeight: 3,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        tabs: tabs.map((t) => Tab(text: t)).toList(),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final String mealEmoji, mealTitle;
  final int addedCount;
  final double totalKcal;
  final VoidCallback onDone;
  const _BottomBar({required this.mealEmoji, required this.mealTitle, required this.addedCount, required this.totalKcal, required this.onDone});

  @override
  Widget build(BuildContext context) {
    const kTeal = Color(0xFF2DC5A2);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFE8EDE8))),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -4))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$mealEmoji $mealTitle', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                Text('$addedCount Added • ${totalKcal.toInt()} kcal', style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onDone,
            style: ElevatedButton.styleFrom(
              backgroundColor: kTeal,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            ),
            child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
