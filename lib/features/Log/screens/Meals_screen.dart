import 'dart:async';
import 'package:flutter/material.dart';
import '../models/meal_model.dart';
import '../services/meal_service.dart';
import '../services/log_service.dart';
import '../services/favourite_service.dart';
import 'CreateCustomMeal.dart';

const _kPurple = Color(0xFF8E24AA);
const _kBg     = Color(0xFFF5F7F5);
const _kText   = Color(0xFF1A1A1A);
const _kBorder = Color(0xFFE8EDE8);
const _kTeal   = Color(0xFF2DC5A2);

class CustomMealsScreen extends StatefulWidget {
  final String mealTitle;
  final DateTime? logDate;

  const CustomMealsScreen({
    super.key,
    this.mealTitle = 'Breakfast',
    this.logDate,
  });

  @override
  State<CustomMealsScreen> createState() => _CustomMealsScreenState();
}

class _CustomMealsScreenState extends State<CustomMealsScreen> {
  final TextEditingController _searchController = TextEditingController();
  final MealService _mealService = MealService();
  final FavouriteService _favService = FavouriteService();

  List<Meal> _meals = [];
  Set<String> _favIds = {};
  bool _isLoading = false;
  String? _errorMessage;
  String _query = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _loadMeals();
    _loadFavs();
    _searchController.addListener(() {
      final text = _searchController.text;
      if (text == _query) return;
      setState(() => _query = text);
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 500), _loadMeals);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMeals() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    try {
      final meals = await _mealService.getMeals(
        search: _query,
        limit: _query.isEmpty ? 20 : 50,
      );
      if (mounted) setState(() => _meals = meals);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadFavs() async {
    try {
      final ids = await _favService.getFavouriteMealIds();
      if (mounted) setState(() => _favIds = ids);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black54),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          widget.mealTitle,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1565C0),
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _buildSearchBar(),
          ),
          Expanded(
            child: Container(
              color: const Color(0xFFF9F6FB),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: _ActionCard(
                            icon: Icons.restaurant_outlined,
                            label: 'Create a\nCustom Meal',
                            onTap: () async {
                              final result = await Navigator.push(context,
                                  MaterialPageRoute(builder: (_) => const CreateMealScreen()));
                              if (result != null) _loadMeals();
                            },
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: _ActionCard(
                            icon: Icons.soup_kitchen_outlined,
                            label: 'Discover\nMeals',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: _buildMealList()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF1565C0)),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(fontSize: 14, color: _kText),
        decoration: const InputDecoration(
          hintText: 'Search for a meal',
          hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
          prefixIcon: Icon(Icons.search, color: Colors.grey, size: 20),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildMealList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _kPurple));
    }
    if (_errorMessage != null) {
      return _ErrorState(message: _errorMessage!, onRetry: _loadMeals);
    }
    if (_meals.isEmpty) {
      return const Center(child: Text('No meals found', style: TextStyle(color: Colors.grey)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: _meals.length + (_query.isEmpty ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 58),
      itemBuilder: (ctx, index) {
        if (_query.isEmpty && index == _meals.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: Text('Search to find more meals',
                style: TextStyle(fontSize: 12, color: Colors.grey))),
          );
        }
        final meal = _meals[index];
        return _MealCard(
          meal: meal,
          logDate: widget.logDate,
          isFavourited: _favIds.contains(meal.id),
          onFavChanged: (newState) => setState(() {
            if (newState) { _favIds.add(meal.id); }
            else { _favIds.remove(meal.id); }
          }),
          onEdit: () async {
            final result = await Navigator.push(ctx,
                MaterialPageRoute(builder: (_) => CreateMealScreen(meal: meal)));
            if (result != null) { _loadMeals(); }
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
                _loadMeals();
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
    );
  }
}

// ── Meal Card ─────────────────────────────────────────────────────────────────

class _MealCard extends StatefulWidget {
  final Meal meal;
  final DateTime? logDate;
  final bool isFavourited;
  final void Function(bool)? onFavChanged;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _MealCard({
    required this.meal,
    this.logDate,
    this.isFavourited = false,
    this.onFavChanged,
    this.onEdit,
    this.onDelete,
  });

  @override
  State<_MealCard> createState() => _MealCardState();
}

class _MealCardState extends State<_MealCard> {
  static const _typeColors = {
    'BREAKFAST': Color(0xFFFF8C42),
    'LUNCH':     _kTeal,
    'DINNER':    Color(0xFF7E57C2),
    'SNACK':     Color(0xFFEC407A),
  };
  static const _typeIcons = {
    'BREAKFAST': Icons.wb_sunny_rounded,
    'LUNCH':     Icons.restaurant_rounded,
    'DINNER':    Icons.nights_stay_rounded,
    'SNACK':     Icons.cookie_outlined,
  };

  late bool _isFav;
  bool _favLoading = false;
  String? _logMealId;
  bool _isLogging = false;

  final _favService = FavouriteService();
  final _logService = LogService();

  @override
  void initState() {
    super.initState();
    _isFav = widget.isFavourited;
  }

  @override
  void didUpdateWidget(_MealCard old) {
    super.didUpdateWidget(old);
    if (old.isFavourited != widget.isFavourited) _isFav = widget.isFavourited;
  }

  void _tapAdd() {
    if (_isLogging) return;
    if (_logMealId != null) { _removeMealLog(); }
    else { _logMeal(1.0); }
  }

  Future<void> _logMeal(double portion) async {
    setState(() => _isLogging = true);
    try {
      final date   = widget.logDate ?? DateTime.now();
      final result = await _logService.logMeal(
        date:              date,
        mealId:            widget.meal.id,
        mealType:          widget.meal.type,
        portionMultiplier: portion,
      );
      final id = (result['id'] ?? result['log_meal_id'])?.toString();
      if (id != null) {
        await _logService.storeMealLogLocally(
          date:              date,
          logId:             id,
          mealId:            widget.meal.id,
          name:              widget.meal.name,
          totalCalories:     widget.meal.totalCalories,
          mealType:          widget.meal.type,
          portionMultiplier: portion,
        );
        if (mounted) setState(() => _logMealId = id);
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
      await _logService.removeMealLogLocally(date: date, logId: _logMealId!);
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

  Future<void> _toggleFav() async {
    if (_favLoading) return;
    setState(() => _favLoading = true);
    try {
      final newState = await _favService.toggleFavourite(
        widget.meal.id,
        currentlyFavourited: _isFav,
      );
      if (mounted) {
        setState(() => _isFav = newState);
        widget.onFavChanged?.call(newState);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _favLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _typeColors[widget.meal.type.toUpperCase()] ?? _kPurple;
    final icon   = _typeIcons[widget.meal.type.toUpperCase()] ?? Icons.restaurant_menu_rounded;
    final count  = widget.meal.ingredients.length;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, size: 22, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(widget.meal.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _kText)),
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
                    const Icon(Icons.local_fire_department_rounded, size: 13, color: Color(0xFFFF6B35)),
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
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Favorite button
              _favLoading
                  ? const SizedBox(width: 28, height: 28,
                      child: Padding(padding: EdgeInsets.all(6),
                        child: CircularProgressIndicator(strokeWidth: 2, color: _kPurple)))
                  : GestureDetector(
                      onTap: _toggleFav,
                      child: Icon(
                        _isFav ? Icons.star_rounded : Icons.star_border_rounded,
                        color: _isFav ? Colors.amber : Colors.grey[400],
                        size: 22,
                      ),
                    ),
              const SizedBox(width: 6),
              // Add to log button
              _isLogging
                  ? const SizedBox(width: 30, height: 30,
                      child: Padding(padding: EdgeInsets.all(6),
                        child: CircularProgressIndicator(strokeWidth: 2, color: _kTeal)))
                  : GestureDetector(
                      onTap: _tapAdd,
                      child: Container(
                        width: 30, height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _kTeal, width: 1.5),
                          color: _logMealId != null ? _kTeal : Colors.transparent,
                        ),
                        child: Icon(
                          _logMealId != null ? Icons.check : Icons.add,
                          color: _logMealId != null ? Colors.white : _kTeal,
                          size: 17,
                        ),
                      ),
                    ),
              const SizedBox(width: 4),
              // Edit / Delete menu
              SizedBox(
                width: 32, height: 32,
                child: PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert, size: 20, color: Colors.grey[400]),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onSelected: (val) {
                    if (val == 'edit') widget.onEdit?.call();
                    if (val == 'delete') widget.onDelete?.call();
                  },
                  itemBuilder: (_) => [
                    if (widget.onEdit != null)
                      const PopupMenuItem(value: 'edit', child: Row(children: [
                        Icon(Icons.edit_outlined, size: 18, color: Colors.black54),
                        SizedBox(width: 10),
                        Text('Edit', style: TextStyle(fontWeight: FontWeight.w600)),
                      ])),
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
    );
  }
}

// ── Shared widgets ─────────────────────────────────────────────────────────────

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _ActionCard({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kBorder),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: _kPurple),
            const SizedBox(height: 10),
            Text(label, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _kPurple, height: 1.2)),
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
              style: TextButton.styleFrom(foregroundColor: _kTeal),
            ),
          ],
        ),
      ),
    );
  }
}
