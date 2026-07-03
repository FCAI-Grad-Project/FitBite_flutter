import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/api_constants.dart';
import '../models/food_item.dart';
import '../models/meal_model.dart';
import '../services/ingredient_service.dart';
import '../services/meal_service.dart';
import '../services/favourite_service.dart';
import '../services/log_service.dart';
import 'food_details_sheet.dart' as detail;
import 'CreateCustomMeal.dart';
import '../../recipes/screens/recipes_screen.dart' deferred as recipes_lib;

class FoodLogScreen extends StatefulWidget {
  final String mealTitle;
  final String mealEmoji;
  final List<FoodItem> items; // Initial items from previous session/home
  final List<String> tabs;
  final void Function(List<FoodItem>, String mealType)? onDone;
  final VoidCallback? onScanCamera;
  final Color addButtonColor;
  final DateTime? logDate;
  final String? initialSearch;

  const FoodLogScreen({
    super.key,
    required this.mealTitle,
    required this.mealEmoji,
    required this.items,
    this.logDate,
    this.tabs = const ['Ingredients', 'My Food', 'Meals', 'Favourites'],
    this.onDone,
    this.onScanCamera,
    this.addButtonColor = const Color(0xFF2DC5A2),
    this.initialSearch,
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
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _page = 1;
  String _query = '';
  String? _errorMessage;
  Timer? _debounce;

  late String _mealTitle;
  final List<FoodItem> _loggedEntries = [];

  List<Meal> _meals = [];
  bool _mealsLoading = false;
  String? _mealsError;

  @override
  void initState() {
    super.initState();
    _mealTitle = widget.mealTitle;
    _tabController = TabController(length: widget.tabs.length, vsync: this);
    _tabController.addListener(_onTabChanged);
    _displayedItems = List.from(widget.items);
    if (widget.initialSearch != null && widget.initialSearch!.isNotEmpty) {
      _query = widget.initialSearch!;
      _searchController.text = widget.initialSearch!;
    }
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
      final meals = await _mealService.getMyMeals(
        search: _query,
        limit: _query.isEmpty ? 20 : 50,
      );
      final seenIds = <String>{};
      setState(() => _meals = meals.where((m) => seenIds.add(m.id)).toList());
    } catch (e) {
      debugPrint("Error loading meals: $e");
      setState(() => _mealsError = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _mealsLoading = false);
    }
  }

  Future<void> _loadIngredients() async {
    setState(() { _isLoading = true; _errorMessage = null; _page = 1; _hasMore = true; });
    try {
      final ingredients = await _ingredientService.getIngredients(
        search: _query,
        page: 1,
        limit: 12,
      );
      setState(() {
        _apiItems = ingredients;
        _hasMore = ingredients.length == 12;
      });
    } catch (e) {
      debugPrint("Error loading ingredients: $e");
      setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMoreIngredients() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    try {
      final ingredients = await _ingredientService.getIngredients(
        search: _query,
        page: _page + 1,
        limit: 12,
      );
      setState(() {
        _page++;
        _apiItems.addAll(ingredients);
        _hasMore = ingredients.length == 12;
      });
    } catch (e) {
      debugPrint("Error loading more ingredients: $e");
    } finally {
      setState(() => _isLoadingMore = false);
    }
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) setState(() {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Sync API items with local 'isAdded' and 'isStarred' states
  List<FoodItem> get _syncedApiItems {
    final localMap = {for (final i in _displayedItems) i.id: i};
    return _apiItems.map((apiItem) => localMap[apiItem.id] ?? apiItem).toList();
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

  int get _addedCount => _loggedEntries.length;

  void _onExternalItemLogged(String name, double kcal) {
    setState(() {
      _loggedEntries.add(FoodItem(
        id: 'ext_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        kcalPer100: kcal,
        carbsPer100: 0,
        proteinPer100: 0,
        fatPer100: 0,
        unit: 'g',
        quantity: 100,
        isAdded: true,
        logId: 'external', // already logged by its own handler — skip in _syncLog
        logMealType: _mealTitle,
      ));
    });
  }

  double get _totalKcal => _loggedEntries.fold(
      0.0, (sum, f) => sum + f.scaledKcal(f.gramsFor(f.quantity, f.unit) ?? f.quantity));

  void _openFoodDetails(FoodItem item) {
    if (!mounted) return;

    detail.FoodDetailSheet.show(
      context: context,
      item: item,
      mealName: _mealTitle,
      accentColor: widget.addButtonColor,
      onSaveToMeal: (updatedItem, quantity) {
        setState(() {
          _loggedEntries.add(FoodItem(
            id: updatedItem.id,
            name: updatedItem.name,
            kcalPer100: updatedItem.kcalPer100,
            carbsPer100: updatedItem.carbsPer100,
            proteinPer100: updatedItem.proteinPer100,
            fatPer100: updatedItem.fatPer100,
            unit: updatedItem.unit,
            portions: updatedItem.portions,
            emoji: updatedItem.emoji,
            imageUrl: updatedItem.imageUrl,
            typeName: updatedItem.typeName,
            quantity: updatedItem.quantity,
            logId: updatedItem.logId,
            logMealType: _mealTitle,
            isAdded: true,
          ));
          final idx = _displayedItems.indexWhere((f) => f.id == updatedItem.id);
          if (idx == -1) _displayedItems.add(updatedItem);
        });
      },
      onStarToggled: () => setState(() {}),
      onRemoveFromLog: () {
        setState(() {
          final index = _displayedItems.indexWhere((f) => f.id == item.id);
          if (index != -1) {
            _displayedItems[index].isAdded = false;
          }
        });
      },
    );
  }

  void _showLoggedItemsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LoggedItemsSheet(
        mealTitle: _mealTitle,
        entries: List.from(_loggedEntries),
        onItemTap: (item, index) async {
          Navigator.pop(context);
          await _openFoodDetailsForUpdate(item, index);
        },
        onRemove: (index) {
          setState(() => _loggedEntries.removeAt(index));
          Navigator.pop(context);
          if (_loggedEntries.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _showLoggedItemsSheet());
          }
        },
      ),
    );
  }

  Future<void> _openFoodDetailsForUpdate(FoodItem item, int entryIndex) async {
    FoodItem fullItem = item;
    try {
      fullItem = await _ingredientService.getIngredientById(item.id);
      fullItem.isAdded = true;
      fullItem.isStarred = item.isStarred;
      fullItem.quantity = item.quantity;
      fullItem.logId = item.logId;
    } catch (_) {}

    if (!mounted) return;

    detail.FoodDetailSheet.show(
      context: context,
      item: fullItem,
      mealName: _mealTitle,
      accentColor: widget.addButtonColor,
      onSaveToMeal: (updatedItem, quantity) {
        setState(() {
          if (entryIndex < _loggedEntries.length) {
            _loggedEntries[entryIndex] = FoodItem(
              id: updatedItem.id,
              name: updatedItem.name,
              kcalPer100: updatedItem.kcalPer100,
              carbsPer100: updatedItem.carbsPer100,
              proteinPer100: updatedItem.proteinPer100,
              fatPer100: updatedItem.fatPer100,
              unit: updatedItem.unit,
              portions: updatedItem.portions,
              emoji: updatedItem.emoji,
              imageUrl: updatedItem.imageUrl,
              typeName: updatedItem.typeName,
              quantity: updatedItem.quantity,
              logId: updatedItem.logId,
              logMealType: _loggedEntries[entryIndex].logMealType ?? _mealTitle,
              isAdded: true,
            );
          }
        });
      },
      onStarToggled: () => setState(() {}),
      onRemoveFromLog: () {
        setState(() {
          if (entryIndex < _loggedEntries.length) {
            _loggedEntries.removeAt(entryIndex);
          }
        });
      },
    );
  }

  bool get _hasPendingItems => _loggedEntries.any((i) => i.logId == null);
  int get _pendingCount => _loggedEntries.where((i) => i.logId == null).length;

  Future<void> _handleBack() async {
    if (!_hasPendingItems) {
      Navigator.pop(context);
      return;
    }
    final leave = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DiscardSheet(itemCount: _pendingCount),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasPendingItems,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
      backgroundColor: Colors.white,
      appBar: _AppBar(
        mealTitle: _mealTitle,
        onScanCamera: widget.onScanCamera,
        onMealTypeChanged: (t) => setState(() => _mealTitle = t),
        onBack: _handleBack,
      ),
      body: Column(
        children: [
          _SearchBarWidget(
            controller: _searchController,
            mealTitle: _mealTitle,
          ),
          _TabBar(controller: _tabController, tabs: widget.tabs),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 'All' Tab
                _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF8BC53F)))
                  : _errorMessage != null
                    ? _ErrorState(message: _errorMessage!, onRetry: _loadIngredients)
                    : _FoodList(items: _currentList, addButtonColor: widget.addButtonColor, onItemTap: _openFoodDetails, onAddPressed: _openFoodDetails, hasMore: _hasMore, isLoadingMore: _isLoadingMore, onLoadMore: _loadMoreIngredients),

                // 'My Food' Tab
                _MyFoodTabContent(
                  logDate: widget.logDate,
                  mealTitle: _mealTitle,
                  onItemLogged: _onExternalItemLogged,
                ),

                // 'Meals' Tab
                _MealsTabContent(
                  meals: _meals,
                  isLoading: _mealsLoading,
                  errorMessage: _mealsError,
                  onRetry: _loadMeals,
                  onRefresh: _loadMeals,
                  showSearchHint: _query.isEmpty,
                  logDate: widget.logDate,
                  mealTitle: _mealTitle,
                  onMealLogged: _onExternalItemLogged,
                ),

                // 'Favourites' Tab
                _FavouritesTabContent(
                  mealTitle: _mealTitle,
                  logDate: widget.logDate,
                  onMealLogged: _onExternalItemLogged,
                  onIngredientLogged: (item, qty) {
                    setState(() {
                      _loggedEntries.add(FoodItem(
                        id: item.id, name: item.name,
                        kcalPer100: item.kcalPer100, carbsPer100: item.carbsPer100,
                        proteinPer100: item.proteinPer100, fatPer100: item.fatPer100,
                        unit: item.unit, portions: item.portions, emoji: item.emoji, imageUrl: item.imageUrl,
                        typeName: item.typeName,
                        quantity: qty, logId: item.logId,
                        logMealType: _mealTitle,
                        isAdded: true,
                      ));
                    });
                  },
                ),
              ],
            ),
          ),
          _BottomBar(
            mealEmoji: widget.mealEmoji,
            mealTitle: _mealTitle,
            addedCount: _addedCount,
            totalKcal: _totalKcal,
            onShowItems: _loggedEntries.isNotEmpty ? _showLoggedItemsSheet : null,
            onDone: () {
              widget.onDone?.call(_loggedEntries, _mealTitle);
              Navigator.pop(context);
            },
          ),
        ],
      ),
    ),   // closes Scaffold
    );   // closes PopScope
  }
}

class _DiscardSheet extends StatelessWidget {
  final int itemCount;
  const _DiscardSheet({required this.itemCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
          ),
          Container(
            width: 64, height: 64,
            decoration: const BoxDecoration(color: Color(0xFFFFECE8), shape: BoxShape.circle),
            child: const Icon(Icons.exit_to_app_rounded, color: Color(0xFFE53935), size: 30),
          ),
          const SizedBox(height: 16),
          const Text(
            'Leave without saving?',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'You have $itemCount unsaved item${itemCount == 1 ? '' : 's'}.\nGoing back will discard them.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.black87,
                    side: BorderSide(color: Colors.grey.shade300),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Keep Adding', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Leave', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MealsTabContent extends StatefulWidget {
  final List<Meal> meals;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onRefresh;
  final bool showSearchHint;
  final DateTime? logDate;
  final String mealTitle;
  final void Function(String name, double kcal)? onMealLogged;

  const _MealsTabContent({
    required this.meals,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onRefresh,
    this.showSearchHint = false,
    this.logDate,
    this.mealTitle = 'Breakfast',
    this.onMealLogged,
  });

  @override
  State<_MealsTabContent> createState() => _MealsTabContentState();
}

class _MealsTabContentState extends State<_MealsTabContent> {
  Set<String> _favIds = {};
  final _favService = FavouriteService();

  String _toApiMealType(String title) {
    switch (title.toLowerCase()) {
      case 'breakfast': return 'BREAKFAST';
      case 'lunch':     return 'LUNCH';
      case 'dinner':    return 'DINNER';
      case 'snack':
      case 'snacks':    return 'SNACK';
      default:          return 'BREAKFAST';
    }
  }

  @override
  void initState() {
    super.initState();
    _loadFavs();
  }

  Future<void> _loadFavs() async {
    try {
      final ids = await _favService.getFavouriteMealIds();
      if (mounted) setState(() => _favIds = ids);
    } catch (_) {}
  }

  void _onFavChanged(String mealId, bool isFav) {
    setState(() {
      if (isFav) {
        _favIds.add(mealId);
      } else {
        _favIds.remove(mealId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const kPurple = Color(0xFF8E24AA);

    return Container(
      color: Colors.white,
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
                    onTap: () async {
                      final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateMealScreen()));
                      if (result != null) widget.onRefresh();
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _ActionCard(
                    icon: Icons.soup_kitchen_outlined,
                    label: 'Discover\nMeals',
                    color: kPurple,
                    onTap: () async {
                      await recipes_lib.loadLibrary();
                      if (context.mounted) {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => recipes_lib.RecipesScreen()),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          // Meals list
          Expanded(
            child: widget.isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF8BC53F)))
                : widget.errorMessage != null
                    ? _ErrorState(message: widget.errorMessage!, onRetry: widget.onRetry)
                    : widget.meals.isEmpty
                        ? const Center(child: Text('No meals found', style: TextStyle(color: Colors.grey)))
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            itemCount: widget.meals.length + (widget.showSearchHint ? 1 : 0),
                            separatorBuilder: (context, index) => const Divider(height: 1, indent: 58, endIndent: 0),
                            itemBuilder: (ctx, index) {
                              if (widget.showSearchHint && index == widget.meals.length) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Center(child: Text('Search to find more meals', style: TextStyle(fontSize: 12, color: Colors.grey))),
                                );
                              }
                              final meal = widget.meals[index];
                              return _MealCard(
                                meal: meal,
                                logDate: widget.logDate,
                                logMealType: _toApiMealType(widget.mealTitle),
                                isFavourited: _favIds.contains(meal.id),
                                onFavChanged: (newState) => _onFavChanged(meal.id, newState),
                                onLogged: (name, kcal) => widget.onMealLogged?.call(name, kcal),
                                onEdit: () async {
                                  final result = await Navigator.push(ctx, MaterialPageRoute(builder: (_) => CreateMealScreen(meal: meal)));
                                  if (result != null) widget.onRefresh();
                                },
                                onDelete: () async {
                                  final confirmed = await showDialog<bool>(
                                    context: ctx,
                                    builder: (d) => AlertDialog(
                                      title: const Text('Delete Meal', style: TextStyle(fontWeight: FontWeight.w700)),
                                      content: Text('Delete "${meal.name}"? This cannot be undone.'),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                                        TextButton(
                                          onPressed: () => Navigator.pop(d, true),
                                          child: const Text('Delete', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed == true) {
                                    try {
                                      await MealService().deleteMeal(meal.id);
                                      widget.onRefresh();
                                    } catch (e) {
                                      if (ctx.mounted) {
                                        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                                          content: Text(e.toString().replaceAll('Exception: ', '')),
                                          backgroundColor: Colors.red,
                                        ));
                                      }
                                    }
                                  }
                                },
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

class _MealCard extends StatefulWidget {
  final Meal meal;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isFavourited;
  final void Function(bool newState)? onFavChanged;
  final DateTime? logDate;
  final String logMealType;
  final void Function(String name, double kcal)? onLogged;

  const _MealCard({
    required this.meal,
    this.onEdit,
    this.onDelete,
    this.isFavourited = false,
    this.onFavChanged,
    this.logDate,
    this.logMealType = 'BREAKFAST',
    this.onLogged,
  });

  @override
  State<_MealCard> createState() => _MealCardState();
}

class _MealCardState extends State<_MealCard> {
  static const _typeColors = {
    'BREAKFAST': Color(0xFFFF8C42),
    'LUNCH':     Color(0xFF2DC5A2),
    'DINNER':    Color(0xFF7E57C2),
    'SNACK':     Color(0xFFEC407A),
  };

  static const _typeIcons = {
    'BREAKFAST': Icons.wb_sunny_rounded,
    'LUNCH':     Icons.restaurant_rounded,
    'DINNER':    Icons.nights_stay_rounded,
    'SNACK':     Icons.cookie_outlined,
  };

  String? _logMealId;
  bool _isLogging = false;
  final _logService = LogService();

  // ── Meal Logging ───────────────────────────────────────────────

  void _tapAdd() {
    if (_isLogging) return;
    if (_logMealId != null) {
      _removeMealLog();
    } else {
      _showMealLogSheet();
    }
  }

  void _showMealLogSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => _MealLogSheet(
        name: widget.meal.name,
        calories: widget.meal.totalCalories,
        proteinGrams: widget.meal.proteinGrams,
        carbGrams: widget.meal.carbGrams,
        fatGrams: widget.meal.fatGrams,
        ingredientCount: widget.meal.ingredients.length,
        estimatedTimeMin: widget.meal.estimatedTimeMin,
        onLog: (portion) {
          Navigator.pop(sheetCtx);
          _logMeal(portion);
        },
      ),
    );
  }

  Future<void> _logMeal(double portion) async {
    setState(() => _isLogging = true);
    try {
      final date   = widget.logDate ?? DateTime.now();
      final result = await _logService.logMeal(
        date: date,
        mealId: widget.meal.id,
        mealType: widget.logMealType,
        portionMultiplier: portion,
      );
      final id = (result['id'] ?? result['log_meal_id'])?.toString();
      if (id != null && mounted) {
        setState(() => _logMealId = id);
        widget.onLogged?.call(widget.meal.name, widget.meal.totalCalories);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLogging = false);
    }
  }

  Future<void> _removeMealLog() async {
    setState(() => _isLogging = true);
    try {
      final date = widget.logDate ?? DateTime.now();
      await _logService.deleteLoggedMeal(date: date, logMealId: _logMealId!);
      if (mounted) setState(() => _logMealId = null);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLogging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _typeColors[widget.meal.type.toUpperCase()] ?? const Color(0xFF8E24AA);
    final icon   = _typeIcons[widget.meal.type.toUpperCase()] ?? Icons.restaurant_menu_rounded;
    final count  = widget.meal.ingredients.length;

    return GestureDetector(
      onTap: widget.onEdit,
      child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Meal photo or colored icon circle
          ClipOval(
            child: widget.meal.photoUrl != null && widget.meal.photoUrl!.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: widget.meal.photoUrl!,
                  cacheKey: ApiConstants.imageCacheKey(widget.meal.photoUrl!),
                  width: 46, height: 46, fit: BoxFit.cover,
                  errorWidget: (_, _, _) => Container(
                    width: 46, height: 46,
                    color: accent.withValues(alpha: 0.12),
                    child: Icon(icon, size: 22, color: accent),
                  ))
              : Container(
                  width: 46, height: 46,
                  color: accent.withValues(alpha: 0.12),
                  child: Icon(icon, size: 22, color: accent),
                ),
          ),
          const SizedBox(width: 12),

          // Text block
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(widget.meal.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(widget.meal.type,
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: accent)),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Icon(Icons.local_fire_department_rounded, size: 13, color: const Color(0xFFFF6B35)),
                    const SizedBox(width: 3),
                    Text('${widget.meal.totalCalories.toInt()} kcal',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFFF6B35))),
                    const SizedBox(width: 10),
                    Icon(Icons.kitchen_rounded, size: 13, color: accent),
                    const SizedBox(width: 3),
                    Text('$count ${count == 1 ? "item" : "items"}',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: accent)),
                    const SizedBox(width: 10),
                    Icon(Icons.timer_rounded, size: 13, color: Colors.grey[500]),
                    const SizedBox(width: 3),
                    Text('${widget.meal.estimatedTimeMin} min',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[500])),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Right actions: add + menu
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Add button
              _isLogging
                  ? const SizedBox(width: 36, height: 36,
                      child: Padding(padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF8BC53F))))
                  : GestureDetector(
                      onTap: _tapAdd,
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF8BC53F), width: 1.5),
                          color: Colors.transparent,
                        ),
                        child: const Icon(Icons.add, color: Color(0xFF8BC53F), size: 20),
                      ),
                    ),
              const SizedBox(width: 4),
              SizedBox(
                width: 32, height: 32,
                child: PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, size: 20, color: Colors.grey[400]),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onSelected: (val) {
                    if (val == 'delete') widget.onDelete?.call();
                  },
                  itemBuilder: (_) => [
                    if (widget.onDelete != null)
                      const PopupMenuItem(value: 'delete', child: Row(children: [
                        Icon(Icons.delete_outline, size: 18, color: Colors.red),
                        SizedBox(width: 10),
                        Text('Delete', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                      ])),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    );
  }
}

// ── Favourites Tab ────────────────────────────────────────────────────────────

class _FavouritesTabContent extends StatefulWidget {
  final void Function(FoodItem item, double qty)? onIngredientLogged;
  final void Function(String name, double kcal)? onMealLogged;
  final String mealTitle;
  final DateTime? logDate;

  const _FavouritesTabContent({this.onIngredientLogged, this.onMealLogged, this.mealTitle = 'Meal', this.logDate});

  @override
  State<_FavouritesTabContent> createState() => _FavouritesTabContentState();
}

class _FavouritesTabContentState extends State<_FavouritesTabContent> {
  List<Meal> _favMeals = [];
  List<FoodItem> _favIngredients = [];
  bool _loading = true;
  final _favService = FavouriteService();
  final _mealService = MealService();
  final _ingredientService = IngredientService();
  final _logService = LogService();

  String _toApiMealType(String title) {
    switch (title.toLowerCase()) {
      case 'breakfast': return 'BREAKFAST';
      case 'lunch':     return 'LUNCH';
      case 'dinner':    return 'DINNER';
      case 'snack':
      case 'snacks':    return 'SNACK';
      default:          return 'BREAKFAST';
    }
  }

  Future<void> _saveIngredientToMeal(FoodItem item, double qty) async {
    final mealType = _toApiMealType(widget.mealTitle);
    final result = await _logService.logIngredient(
      date: widget.logDate ?? DateTime.now(),
      ingredientId: item.id,
      quantity: qty,
      unit: item.unit,
      mealType: mealType,
    );
    final logId = result['id']?.toString();
    if (logId != null) {
      item.logId = logId;
    }
    item.isAdded = true;
    widget.onIngredientLogged?.call(item, qty);
  }

  @override
  void initState() {
    super.initState();
    _loadFavs();
  }

  Future<void> _loadFavs() async {
    setState(() => _loading = true);
    try {
      // Get IDs from both favourites APIs in parallel, deduplicate
      final mealIds = (await _favService.getFavouriteMealIds()).toSet().toList();
      final ingIds  = (await _favService.getIngredientFavouriteIds()).toSet().toList();

      // Fetch all in parallel
      final mealResults = await Future.wait(
        mealIds.map((id) => _mealService.getMealById(id).then<Meal?>((m) => m).catchError((_) => null)),
      );
      final ingResults = await Future.wait(
        ingIds.map((id) => _ingredientService.getIngredientById(id).then<FoodItem?>((i) => i).catchError((_) => null)),
      );

      if (mounted) {
        setState(() {
          _favMeals       = mealResults.whereType<Meal>().toList();
          _favIngredients = ingResults.whereType<FoodItem>().toList();
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF8BC53F)));
    }

    final hasIngredients = _favIngredients.isNotEmpty;
    final hasMeals = _favMeals.isNotEmpty;

    if (!hasIngredients && !hasMeals) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.favorite_border_rounded, size: 52, color: Colors.grey[300]),
            const SizedBox(height: 12),
            const Text('No favourites yet',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.grey)),
            const SizedBox(height: 6),
            const Text('Star any ingredient or tap ⋯ on a meal\nto add it here',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        // ── Favourite ingredients ──────────────────────────────────────────
        if (hasIngredients) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Your Favourites', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
          ),
          for (int i = 0; i < _favIngredients.length; i++) ...[
            _FavIngredientRow(
              item: _favIngredients[i],
              onTap: () => detail.FoodDetailSheet.show(
                context: context,
                item: _favIngredients[i],
                mealName: widget.mealTitle,
                accentColor: const Color(0xFF2DC5A2),
                onSaveToMeal: (_, qty) {},
                onSaveWithMealType: (updatedItem, qty, _) =>
                    _saveIngredientToMeal(updatedItem, qty),
                onStarToggled: _loadFavs,
              ),
              onAddTap: () => detail.FoodDetailSheet.show(
                context: context,
                item: _favIngredients[i],
                mealName: widget.mealTitle,
                accentColor: const Color(0xFF2DC5A2),
                onSaveToMeal: (item, qty) {},
                onSaveWithMealType: (updatedItem, qty, _) =>
                    _saveIngredientToMeal(updatedItem, qty),
                onStarToggled: _loadFavs,
              ),
              onUnfav: () async {
                final item = _favIngredients[i];
                final confirmed = await showModalBottomSheet<bool>(
                  context: context,
                  useSafeArea: true,
                  backgroundColor: Colors.transparent,
                  builder: (d) => Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40, height: 4,
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
                        ),
                        Container(
                          width: 64, height: 64,
                          decoration: const BoxDecoration(color: Color(0xFFFFECE8), shape: BoxShape.circle),
                          child: const Icon(Icons.favorite_border_rounded, color: Color(0xFFE53935), size: 30),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Remove from favourites',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Remove "${item.name}" from your favourites?',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(d, false),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.black87,
                                  side: BorderSide(color: Colors.grey.shade300),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                                child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => Navigator.pop(d, true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFE53935),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                                child: const Text('Remove', style: TextStyle(fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
                if (confirmed == true) {
                  try {
                    await _favService.toggleIngredientFavourite(
                      item.id,
                      currentlyFavourited: true,
                    );
                    _loadFavs();
                  } catch (_) {}
                }
              },
            ),
            if (i < _favIngredients.length - 1)
              const Divider(height: 1, indent: 74, endIndent: 16),
          ],
          if (hasMeals) const Divider(height: 24),
        ],

        // ── Meal favourites ────────────────────────────────────────────────
        if (hasMeals) ...[
          if (!hasIngredients)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text('Your Favourites', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
            ),
          for (int index = 0; index < _favMeals.length; index++) ...[
            if (index > 0) const Divider(height: 1, indent: 74, endIndent: 0),
            _MealCard(
              meal: _favMeals[index],
              logDate: widget.logDate,
              logMealType: _toApiMealType(widget.mealTitle),
              isFavourited: true,
              onLogged: (name, kcal) => widget.onMealLogged?.call(name, kcal),
              onFavChanged: (newState) {
                if (!newState) {
                  setState(() => _favMeals.removeWhere((m) => m.id == _favMeals[index].id));
                }
              },
              onEdit: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => CreateMealScreen(meal: _favMeals[index])),
                );
                if (result != null) _loadFavs();
              },
              onDelete: () async {
                final meal = _favMeals[index];
                final messenger = ScaffoldMessenger.of(context);
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (d) => AlertDialog(
                    title: const Text('Delete Meal', style: TextStyle(fontWeight: FontWeight.w700)),
                    content: Text('Delete "${meal.name}"? This cannot be undone.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(d, true),
                        child: const Text('Delete', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  try {
                    await MealService().deleteMeal(meal.id);
                    _loadFavs();
                  } catch (e) {
                    if (mounted) {
                      messenger.showSnackBar(SnackBar(
                        content: Text(e.toString().replaceAll('Exception: ', '')),
                        backgroundColor: Colors.red,
                      ));
                    }
                  }
                }
              },
            ),
          ],
        ],
      ],
    );
  }
}

// ── My Food (History) Tab ─────────────────────────────────────────────────────

class _HistoryItem {
  final String id;
  final String originalId; // actual meal.id or ingredient.id for re-logging
  final bool isMeal;
  final String name;
  final String? mealType;
  final DateTime logDate;
  final DateTime createdAt;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double? quantity;
  final String? unit;
  final String? emoji;

  const _HistoryItem({
    required this.id,
    required this.originalId,
    required this.isMeal,
    required this.name,
    required this.mealType,
    required this.logDate,
    required this.createdAt,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.quantity,
    this.unit,
    this.emoji,
  });
}

class _MyFoodTabContent extends StatefulWidget {
  final DateTime? logDate;
  final String mealTitle;
  final void Function(String name, double kcal)? onItemLogged;
  const _MyFoodTabContent({this.logDate, this.mealTitle = 'Meal', this.onItemLogged});

  @override
  State<_MyFoodTabContent> createState() => _MyFoodTabContentState();
}

class _MyFoodTabContentState extends State<_MyFoodTabContent> {
  final _logService = LogService();
  final _ingredientService = IngredientService();
  List<_HistoryItem> _items = [];
  bool _loading = true;
  String? _error;
  final Set<String> _reloggedIds = {};

  static const _typeColors = {
    'BREAKFAST': Color(0xFFFF8C42),
    'LUNCH':     Color(0xFF2DC5A2),
    'DINNER':    Color(0xFF7E57C2),
    'SNACK':     Color(0xFFEC407A),
  };

  static const _typeIcons = {
    'BREAKFAST': Icons.wb_sunny_rounded,
    'LUNCH':     Icons.restaurant_rounded,
    'DINNER':    Icons.nights_stay_rounded,
    'SNACK':     Icons.cookie_outlined,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        _logService.getMealHistory(),
        _logService.getIngredientHistory(),
      ]);

      final mealHistory = (results[0]['history'] as List? ?? []).cast<Map<String, dynamic>>();
      final ingredientHistory = (results[1]['history'] as List? ?? []).cast<Map<String, dynamic>>();

      final items = <_HistoryItem>[];

      for (final h in mealHistory) {
        final meal = h['meal'] as Map<String, dynamic>? ?? {};
        final dailyLog = h['daily_log'] as Map<String, dynamic>? ?? {};
        final protein = (meal['protein_grams'] ?? 0).toDouble();
        final carbs   = (meal['carb_grams']    ?? 0).toDouble();
        final fat     = (meal['fat_grams']      ?? 0).toDouble();
        final mul     = (h['portion_multiplier'] ?? 1).toDouble();
        items.add(_HistoryItem(
          id:         h['id']?.toString() ?? '',
          originalId: meal['id']?.toString() ?? '',
          isMeal:     true,
          name:       meal['name']?.toString() ?? '',
          mealType:   h['meal_type']?.toString(),
          logDate:    DateTime.tryParse(dailyLog['date']?.toString() ?? '') ?? DateTime.now(),
          createdAt:  DateTime.tryParse(h['created_at']?.toString() ?? '') ?? DateTime.now(),
          calories:   (protein * 4 + carbs * 4 + fat * 9) * mul,
          protein:    protein * mul,
          carbs:      carbs   * mul,
          fat:        fat     * mul,
        ));
      }

      for (final h in ingredientHistory) {
        final ing      = h['ingredient'] as Map<String, dynamic>? ?? {};
        final dailyLog = h['daily_log']  as Map<String, dynamic>? ?? {};
        final qty      = (h['quantity'] ?? 100).toDouble();
        final factor   = qty / 100;
        items.add(_HistoryItem(
          id:         h['id']?.toString() ?? '',
          originalId: ing['id']?.toString() ?? h['ingredient_id']?.toString() ?? '',
          isMeal:     false,
          name:       ing['name']?.toString() ?? '',
          mealType:   null,
          logDate:    DateTime.tryParse(dailyLog['date']?.toString() ?? '') ?? DateTime.now(),
          createdAt:  DateTime.tryParse(h['created_at']?.toString() ?? '') ?? DateTime.now(),
          calories:   (ing['calories_per_100g'] ?? 0).toDouble() * factor,
          protein:    (ing['protein_per_100g']  ?? 0).toDouble() * factor,
          carbs:      (ing['carbs_per_100g']    ?? 0).toDouble() * factor,
          fat:        (ing['fat_per_100g']      ?? 0).toDouble() * factor,
          quantity:   qty,
          unit:       h['unit']?.toString(),
          emoji:      ing['emoji']?.toString(),
        ));
      }

      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      // Deduplicate by originalId — keep the most recent entry per item
      final seen = <String>{};
      final distinct = items.where((i) => seen.add(i.originalId)).toList();
      if (mounted) setState(() => _items = distinct);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _dateLabel(DateTime date) {
    final now   = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d     = DateTime(date.year, date.month, date.day);
    final diff  = today.difference(d).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekday = weekdays[date.weekday - 1];
    return '$weekday, ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
  }

  String _toApiMealType(String title) {
    switch (title.toLowerCase()) {
      case 'breakfast': return 'BREAKFAST';
      case 'lunch':     return 'LUNCH';
      case 'dinner':    return 'DINNER';
      case 'snack':
      case 'snacks':    return 'SNACK';
      default:          return 'BREAKFAST';
    }
  }

  Future<void> _openHistoryDetails(_HistoryItem item) async {
    if (item.originalId.isEmpty) return;

    if (!item.isMeal) {
      // Fetch full ingredient or reconstruct from history data
      FoodItem foodItem;
      try {
        foodItem = await _ingredientService.getIngredientById(item.originalId);
      } catch (_) {
        final qty = item.quantity ?? 100;
        final factor = qty > 0 ? 100.0 / qty : 1.0;
        foodItem = FoodItem(
          id: item.originalId,
          name: item.name,
          kcalPer100: item.calories * factor,
          proteinPer100: item.protein * factor,
          carbsPer100: item.carbs * factor,
          fatPer100: item.fat * factor,
          unit: item.unit ?? 'g',
          quantity: qty,
        );
      }
      if (!mounted) return;
      detail.FoodDetailSheet.show(
        context: context,
        item: foodItem,
        mealName: widget.mealTitle,
        accentColor: const Color(0xFF2DC5A2),
        onSaveToMeal: (item, qty) {},
        onSaveWithMealType: (updatedItem, qty, _) async {
          await _logService.logIngredient(
            date: widget.logDate ?? DateTime.now(),
            ingredientId: updatedItem.id,
            quantity: qty,
            unit: updatedItem.unit,
            mealType: _toApiMealType(widget.mealTitle),
          );
          if (mounted) {
            setState(() => _reloggedIds.add(item.originalId));
            widget.onItemLogged?.call(item.name, item.calories);
          }
        },
      );
    } else {
      // Meal history — show portion sheet
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (sheetCtx) => _MealLogSheet(
          name: item.name,
          calories: item.calories,
          proteinGrams: item.protein,
          carbGrams: item.carbs,
          fatGrams: item.fat,
          onLog: (portion) async {
            Navigator.pop(sheetCtx);
            try {
              await _logService.logMeal(
                date: widget.logDate ?? DateTime.now(),
                mealId: item.originalId,
                mealType: item.mealType ?? _toApiMealType(widget.mealTitle),
                portionMultiplier: portion,
              );
              if (mounted) {
                setState(() => _reloggedIds.add(item.originalId));
                widget.onItemLogged?.call(item.name, item.calories);
              }
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(e.toString().replaceAll('Exception: ', '')),
                  backgroundColor: Colors.red,
                ));
              }
            }
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: Color(0xFF8BC53F)));
    if (_error != null) return _ErrorState(message: _error!, onRetry: _load);
    if (_items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history_rounded, size: 52, color: Colors.grey[300]),
            const SizedBox(height: 12),
            const Text('No food history yet',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.grey)),
            const SizedBox(height: 6),
            const Text('Logged meals and ingredients will appear here',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      );
    }

    // Group by date label
    final grouped = <String, List<_HistoryItem>>{};
    for (final item in _items) {
      grouped.putIfAbsent(_dateLabel(item.logDate), () => []).add(item);
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: const Color(0xFF8BC53F),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          for (final entry in grouped.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(entry.key,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
            ),
            for (int i = 0; i < entry.value.length; i++) ...[
              _buildHistoryCard(entry.value[i]),
              if (i < entry.value.length - 1)
                const Divider(height: 1, indent: 74, endIndent: 16),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryCard(_HistoryItem item) {
    final accent = item.isMeal
        ? (_typeColors[item.mealType?.toUpperCase()] ?? const Color(0xFF8E24AA))
        : const Color(0xFF2DC5A2);
    final icon = item.isMeal
        ? (_typeIcons[item.mealType?.toUpperCase()] ?? Icons.restaurant_menu_rounded)
        : Icons.grain_rounded;
    final qtyLabel = item.quantity != null
        ? '${item.quantity!.toInt()} ${item.unit ?? 'g'}'
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          item.emoji != null && item.emoji!.isNotEmpty
              ? SizedBox(
                  width: 46, height: 46,
                  child: Center(child: Text(item.emoji!, style: const TextStyle(fontSize: 30))),
                )
              : Container(
                  width: 46, height: 46,
                  decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), shape: BoxShape.circle),
                  child: Icon(icon, size: 22, color: accent),
                ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                const SizedBox(height: 2),
                if (item.mealType != null)
                  Text(item.mealType!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                if (qtyLabel != null)
                  Text(qtyLabel, style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('${item.calories.toInt()} kcal',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => _openHistoryDetails(item),
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF8BC53F), width: 1.5),
                color: Colors.transparent,
              ),
              child: const Icon(Icons.add, color: Color(0xFF8BC53F), size: 20),
            ),
          ),
        ],
      ),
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
        height: 130,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8EDE8)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
              child: Icon(icon, size: 26, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 10),
            Text(label, textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey.shade600, height: 1.3)),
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
  final ValueChanged<FoodItem> onItemTap;
  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback? onLoadMore;

  const _FoodList({
    required this.items,
    required this.addButtonColor,
    required this.onAddPressed,
    required this.onItemTap,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const Center(child: Text('No items found', style: TextStyle(color: Colors.grey)));
    }

    final totalCount = items.length + (hasMore || isLoadingMore ? 1 : 0);
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: totalCount,
      separatorBuilder: (_, i) => i < items.length - 1
          ? const Divider(height: 1, indent: 70, endIndent: 16)
          : const SizedBox.shrink(),
      itemBuilder: (context, index) {
        if (index == items.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: isLoadingMore
                ? const Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF8BC53F))))
                : TextButton(
                    onPressed: onLoadMore,
                    child: const Text('Load more', style: TextStyle(color: Color(0xFF8BC53F), fontWeight: FontWeight.w600)),
                  ),
          );
        }
        return _FoodRow(
          item: items[index],
          addButtonColor: addButtonColor,
          onTap: () => onItemTap(items[index]),
          onAddTap: () => onAddPressed(items[index]),
        );
      },
    );
  }
}

class _FavIngredientRow extends StatelessWidget {
  final FoodItem item;
  final VoidCallback onTap;
  final VoidCallback onAddTap;
  final VoidCallback onUnfav;

  const _FavIngredientRow({
    required this.item,
    required this.onTap,
    required this.onAddTap,
    required this.onUnfav,
  });

  Widget _avatar() {
    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: CachedNetworkImage(
            imageUrl: item.imageUrl!,
            cacheKey: ApiConstants.imageCacheKey(item.imageUrl!),
            width: 46, height: 46, fit: BoxFit.cover,
            errorWidget: (context, url, error) => _letterAvatar()),
      );
    }
    if (item.emoji != null && item.emoji!.isNotEmpty) {
      return SizedBox(
        width: 46, height: 46,
        child: Center(child: Text(item.emoji!, style: const TextStyle(fontSize: 30))),
      );
    }
    return _letterAvatar();
  }

  Widget _letterAvatar() {
    return Container(
      width: 46, height: 46,
      decoration: BoxDecoration(color: const Color(0xFFEFF7E3), borderRadius: BorderRadius.circular(10)),
      child: Center(
        child: Text(item.name.isNotEmpty ? item.name[0].toUpperCase() : '?',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF8BC53F))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          GestureDetector(onTap: onTap, child: _avatar()),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                  const SizedBox(height: 2),
                  Text('${item.kcalPer100.toInt()} kcal',
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onUnfav,
            child: const Icon(Icons.star_rounded, size: 22, color: Color(0xFF8BC53F)),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onAddTap,
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF8BC53F), width: 1.5),
                color: Colors.transparent,
              ),
              child: const Icon(Icons.add, size: 20, color: Color(0xFF8BC53F)),
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  final FoodItem item;
  final Color addButtonColor;
  final VoidCallback onTap;
  final VoidCallback onAddTap;
  const _FoodRow({required this.item, required this.addButtonColor, required this.onTap, required this.onAddTap});

  Widget _avatar() {
    if (item.imageUrl != null && item.imageUrl!.isNotEmpty) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: item.imageUrl!,
          cacheKey: ApiConstants.imageCacheKey(item.imageUrl!),
          width: 46, height: 46,
          fit: BoxFit.cover,
          errorWidget: (_, u, e) => _letterAvatar(),
        ),
      );
    }
    if (item.emoji != null && item.emoji!.isNotEmpty) {
      return SizedBox(
        width: 46, height: 46,
        child: Center(child: Text(item.emoji!, style: const TextStyle(fontSize: 30))),
      );
    }
    return _letterAvatar();
  }

  Widget _letterAvatar() {
    return Container(
      width: 46, height: 46,
      decoration: const BoxDecoration(color: Color(0xFFEFF7E3), shape: BoxShape.circle),
      child: Center(
        child: Text(
          item.name.isNotEmpty ? item.name[0].toUpperCase() : '?',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF8BC53F)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unit = item.unit.contains('ml') ? 'mL' : 'g';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          GestureDetector(onTap: onTap, child: _avatar()),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                  ),
                  const SizedBox(height: 2),
                  if (item.typeName != null && item.typeName!.isNotEmpty)
                    Text(item.typeName!, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  Text('100 $unit', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onTap,
            child: Text(
              '${item.kcalPer100.toInt()} kcal',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: onAddTap,
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF8BC53F), width: 1.5),
                color: Colors.transparent,
              ),
              child: const Icon(Icons.add, size: 20, color: Color(0xFF8BC53F)),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppBar extends StatelessWidget implements PreferredSizeWidget {
  final String mealTitle;
  final VoidCallback? onScanCamera;
  final void Function(String)? onMealTypeChanged;
  final VoidCallback? onBack;

  const _AppBar({required this.mealTitle, this.onScanCamera, this.onMealTypeChanged, this.onBack});

  static const _kTypes = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];
  static const _kIcons = [Icons.wb_sunny_rounded, Icons.restaurant_rounded, Icons.nights_stay_rounded, Icons.cookie_outlined];
  static const _kColors = [Color(0xFFFF8C42), Color(0xFF2DC5A2), Color(0xFF7E57C2), Color(0xFFEC407A)];

  @override
  Size get preferredSize => const Size.fromHeight(56);

  void _pickMealType(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 12),
          const Text('Log to Meal', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          for (int i = 0; i < _kTypes.length; i++)
            ListTile(
              leading: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(color: _kColors[i].withValues(alpha: 0.12), shape: BoxShape.circle),
                child: Icon(_kIcons[i], color: _kColors[i], size: 20),
              ),
              title: Text(_kTypes[i], style: const TextStyle(fontWeight: FontWeight.w600)),
              trailing: mealTitle.toLowerCase() == _kTypes[i].toLowerCase()
                  ? const Icon(Icons.check_rounded, color: Color(0xFF8BC53F))
                  : null,
              onTap: () {
                Navigator.pop(ctx);
                onMealTypeChanged?.call(_kTypes[i]);
              },
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final display = mealTitle[0].toUpperCase() + mealTitle.substring(1).toLowerCase();
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black54),
        onPressed: onBack ?? () => Navigator.pop(context),
      ),
      title: GestureDetector(
        onTap: () => _pickMealType(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(display,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
            const SizedBox(width: 2),
            const Icon(Icons.arrow_drop_down_rounded, color: Colors.black54, size: 22),
          ],
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(icon: const Icon(Icons.camera_alt_outlined, color: Colors.grey), onPressed: onScanCamera),
      ],
    );
  }
}

class _TabBar extends StatelessWidget {
  final TabController controller;
  final List<String> tabs;
  const _TabBar({required this.controller, required this.tabs});

  @override
  Widget build(BuildContext context) {
    const kGreen = Color(0xFF8BC53F);
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: controller,
        labelColor: kGreen,
        unselectedLabelColor: Colors.grey,
        indicatorColor: kGreen,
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
  final VoidCallback? onShowItems;

  const _BottomBar({
    required this.mealEmoji,
    required this.mealTitle,
    required this.addedCount,
    required this.totalKcal,
    required this.onDone,
    this.onShowItems,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFE8EDE8))),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -4))],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: addedCount > 0 ? onShowItems : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7F5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE0E0E0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('$addedCount Added',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                  const Text(' | ', style: TextStyle(fontSize: 13, color: Colors.grey)),
                  Text('${totalKcal.toInt()} kcal',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF8BC53F))),
                  if (addedCount > 0) ...[
                    const SizedBox(width: 2),
                    const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Colors.grey),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: onDone,
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFB8F568), Color(0xFF72AA12)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: const Color(0xFF72AA12).withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                ),
                child: const Center(
                  child: Text('Done', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Meal Log Sheet ─────────────────────────────────────────────────────────────

class _MealLogSheet extends StatefulWidget {
  final String name;
  final double calories;
  final double proteinGrams;
  final double carbGrams;
  final double fatGrams;
  final int? ingredientCount;
  final int? estimatedTimeMin;
  final void Function(double portion) onLog;

  const _MealLogSheet({
    required this.name,
    required this.calories,
    required this.proteinGrams,
    required this.carbGrams,
    required this.fatGrams,
    required this.onLog,
    this.ingredientCount,
    this.estimatedTimeMin,
  });

  @override
  State<_MealLogSheet> createState() => _MealLogSheetState();
}

class _MealLogSheetState extends State<_MealLogSheet> {
  double _portion = 1.0;

  static const _kGreen = Color(0xFF8BC53F);
  static const _kBg    = Color(0xFFF5F7F5);

  @override
  Widget build(BuildContext context) {
    final cal     = widget.calories     * _portion;
    final protein = widget.proteinGrams * _portion;
    final carbs   = widget.carbGrams    * _portion;
    final fat     = widget.fatGrams     * _portion;

    return Container(
      decoration: const BoxDecoration(
        color: _kBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: Color(0xFF1A1A1A)),
                  ),
                ),
                const Expanded(
                  child: Text('Meal Details', textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                ),
                const SizedBox(width: 36),
              ],
            ),
            const SizedBox(height: 16),
            // Info card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFFEFF7E3), borderRadius: BorderRadius.circular(18)),
              child: Row(
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                    child: Center(
                      child: Text(
                        widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?',
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _kGreen),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.name,
                            maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A))),
                        if (widget.ingredientCount != null || widget.estimatedTimeMin != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            [
                              if (widget.ingredientCount != null) '${widget.ingredientCount} ingredients',
                              if (widget.estimatedTimeMin != null) '${widget.estimatedTimeMin} min',
                            ].join(' · '),
                            style: const TextStyle(fontSize: 13, color: Color(0xFF888888)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${cal.toInt()}',
                          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: _kGreen)),
                      const Text('kcal', style: TextStyle(fontSize: 12, color: Color(0xFF888888))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Macro row
            Row(
              children: [
                _SheetMacroBox(label: 'PROTEIN', value: protein.toStringAsFixed(1), unit: 'g',
                    bg: const Color(0xFFEDE7F6), textColor: const Color(0xFF7E57C2)),
                const SizedBox(width: 10),
                _SheetMacroBox(label: 'FAT', value: fat.toStringAsFixed(1), unit: 'g',
                    bg: const Color(0xFFFFF3E0), textColor: const Color(0xFFFF8C42)),
                const SizedBox(width: 10),
                _SheetMacroBox(label: 'CARBS', value: carbs.toStringAsFixed(1), unit: 'g',
                    bg: const Color(0xFFFFFDE7), textColor: const Color(0xFFFFB300)),
              ],
            ),
            const SizedBox(height: 12),
            // Portion picker
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('PORTION SIZE',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: _kGreen, letterSpacing: 0.8)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final p in [0.5, 1.0, 1.5, 2.0])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: GestureDetector(
                              onTap: () => setState(() => _portion = p),
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: _portion == p ? _kGreen : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Text('${p}x',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                                        color: _portion == p ? Colors.white : Colors.grey[700])),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Log button
            GestureDetector(
              onTap: () => widget.onLog(_portion),
              child: Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF8BC53F), Color(0xFF5E8A1E)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: _kGreen.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: Center(
                  child: Text('Log Meal · ${cal.toInt()} kcal',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Search Bar ────────────────────────────────────────────────────────────────

class _SearchBarWidget extends StatelessWidget {
  final TextEditingController controller;
  final String mealTitle;

  const _SearchBarWidget({required this.controller, required this.mealTitle});

  @override
  Widget build(BuildContext context) {
    const kGreen = Color(0xFF8BC53F);
    final display = mealTitle[0].toUpperCase() + mealTitle.substring(1).toLowerCase();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: const Color(0xFFF5F7F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kGreen, width: 1.5),
          boxShadow: [BoxShadow(color: kGreen.withValues(alpha: 0.08), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: TextField(
          controller: controller,
          style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A1A)),
          decoration: InputDecoration(
            hintText: 'What did you have for $display?',
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
            prefixIcon: const Icon(Icons.search_rounded, size: 20, color: kGreen),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }
}

// ── Logged Items Sheet ────────────────────────────────────────────────────────

class _LoggedItemsSheet extends StatelessWidget {
  final String mealTitle;
  final List<FoodItem> entries;
  final void Function(FoodItem item, int index) onItemTap;
  final void Function(int index) onRemove;

  const _LoggedItemsSheet({
    required this.mealTitle,
    required this.entries,
    required this.onItemTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final display = mealTitle[0].toUpperCase() + mealTitle.substring(1).toLowerCase();
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(display,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
                const Spacer(),
                Text('${entries.length} item${entries.length == 1 ? '' : 's'}',
                    style: const TextStyle(fontSize: 13, color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: entries.length,
              separatorBuilder: (ctx2, i2) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final item = entries[i];
                final kcal = item.scaledKcal(item.gramsFor(item.quantity, item.unit) ?? item.quantity);
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(vertical: 4),
                  leading: Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(color: const Color(0xFFEFF7E3), borderRadius: BorderRadius.circular(10)),
                    child: Center(
                      child: item.emoji != null && item.emoji!.isNotEmpty
                          ? Text(item.emoji!, style: const TextStyle(fontSize: 22))
                          : Text(
                              item.name.isNotEmpty ? item.name[0].toUpperCase() : '?',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF8BC53F)),
                            ),
                    ),
                  ),
                  title: Text(item.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${kcal.toInt()} kcal · ${item.quantity.toInt()} ${item.unit}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                    onPressed: () => onRemove(i),
                  ),
                  onTap: () => onItemTap(item, i),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SheetMacroBox extends StatelessWidget {
  final String label, value, unit;
  final Color bg, textColor;

  const _SheetMacroBox({
    required this.label, required this.value, required this.unit,
    required this.bg, required this.textColor,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: textColor, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          RichText(
            text: TextSpan(children: [
              TextSpan(text: value,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: textColor)),
              TextSpan(text: unit,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700,
                      color: textColor.withValues(alpha: 0.75))),
            ]),
          ),
        ],
      ),
    ),
  );
}
