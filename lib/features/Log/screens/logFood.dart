import 'package:flutter/material.dart';
import '../models/food_item.dart';
import 'food_details_sheet.dart' as detail;
import 'CreateCustomMeal.dart'; 

class FoodLogScreen extends StatefulWidget {
  final String mealTitle;         
  final String mealEmoji;         
  final List<FoodItem> items;
  final List<String> tabs;
  final VoidCallback? onDone;
  final VoidCallback? onScanCamera;
  final Color addButtonColor;

  const FoodLogScreen({
    super.key,
    required this.mealTitle,
    required this.mealEmoji,
    required this.items,
    this.tabs = const ['All', 'Recents', 'Meals', 'Starred'],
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
  late List<FoodItem> _displayedItems;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: widget.tabs.length, vsync: this);
    _displayedItems = List.from(widget.items);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<FoodItem> get _filteredItems {
    if (_query.isEmpty) return _displayedItems;
    return _displayedItems.where((f) => f.name.toLowerCase().contains(_query.toLowerCase())).toList();
  }

  int get _addedCount => _displayedItems.where((f) => f.isAdded).length;
  
  // FIXED: Calculation was only counting kcal per 100g, ignoring user quantity
  double get _totalKcal => _displayedItems
      .where((f) => f.isAdded)
      .fold(0.0, (sum, f) => sum + f.scaledKcal(f.quantity));

  void _openFoodDetails(FoodItem item) {
    detail.FoodDetailSheet.show(
      context: context,
      item: item,
      mealName: widget.mealTitle,
      accentColor: widget.addButtonColor,
      onSaveToMeal: (updatedItem, quantity) {
        setState(() {
          // Ensure the local list reflects the updated quantity and addition state
          final index = _displayedItems.indexWhere((f) => f.id == updatedItem.id);
          if (index != -1) {
            _displayedItems[index] = updatedItem;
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
        onSearchChanged: (v) => setState(() => _query = v),
        onScanCamera: widget.onScanCamera,
      ),
      body: Column(
        children: [
          _TabBar(controller: _tabController, tabs: widget.tabs),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _FoodList(items: _filteredItems, addButtonColor: widget.addButtonColor, onAddPressed: _openFoodDetails),
                _FoodList(items: _filteredItems, addButtonColor: widget.addButtonColor, onAddPressed: _openFoodDetails),
                _MealsTabContent(),
                _FoodList(items: _filteredItems.where((f) => f.isStarred).toList(), addButtonColor: widget.addButtonColor, onAddPressed: _openFoodDetails),
              ],
            ),
          ),
          _BottomBar(
            mealEmoji: widget.mealEmoji,
            mealTitle: widget.mealTitle,
            addedCount: _addedCount,
            totalKcal: _totalKcal,
            onDone: widget.onDone ?? () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class _MealsTabContent extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const kPurple = Color(0xFF8E24AA);
    return Container(
      color: const Color(0xFFF9F6FB), 
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _ActionCard(
                  icon: Icons.restaurant_menu_outlined,
                  label: 'Create a\nCustom Meal',
                  color: kPurple,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const CreateMealScreen()));
                  },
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

class _FoodList extends StatelessWidget {
  final List<FoodItem> items;
  final Color addButtonColor;
  final ValueChanged<FoodItem> onAddPressed;
  const _FoodList({required this.items, required this.addButtonColor, required this.onAddPressed});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const Center(child: Text('No items found', style: TextStyle(color: Colors.grey)));
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) => Container(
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
      ),
    );
  }
}

class _AppBar extends StatelessWidget implements PreferredSizeWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback? onScanCamera;
  const _AppBar({required this.searchController, required this.onSearchChanged, this.onScanCamera});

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
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F7F5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kTeal.withValues(alpha: 0.5)),
              ),
              child: TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                style: const TextStyle(fontSize: 14),
                decoration: const InputDecoration(hintText: 'Search', prefixIcon: Icon(Icons.search, size: 18, color: Colors.grey), border: InputBorder.none, contentPadding: EdgeInsets.symmetric(vertical: 10)),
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
