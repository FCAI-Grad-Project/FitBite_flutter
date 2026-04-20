import 'package:flutter/material.dart';

// ─── Colors ──────────────────────────────────────────────────────────────────
const kPurple = Color(0xFF8E24AA); // Purple from screenshot
const kBg = Color(0xFFF5F7F5);
const kText = Color(0xFF1A1A1A);
const kBorder = Color(0xFFE8EDE8);

class CustomMealsScreen extends StatefulWidget {
  final String mealTitle;
  final VoidCallback? onCreateCustomMeal;
  final VoidCallback? onDiscoverMeals;

  const CustomMealsScreen({
    super.key,
    this.mealTitle = 'Breakfast',
    this.onCreateCustomMeal,
    this.onDiscoverMeals,
  });

  @override
  State<CustomMealsScreen> createState() => _CustomMealsScreenState();
}

class _CustomMealsScreenState extends State<CustomMealsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  final List<String> _tabs = ['All', 'My Meals', 'My Custom Meals', 'My Foods'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: _tabs.length,
      vsync: this,
      initialIndex: 2, 
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black54),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.mealTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1565C0), // Blue title text
              ),
            ),
            const Icon(Icons.arrow_drop_down, color: Color(0xFF1565C0), size: 22),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              children: [
                _buildSearchBar(),
                const SizedBox(height: 12),
                _buildTabBar(),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Container(
              color: const Color(0xFFF9F6FB), // Light purple background area
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _MealActionCard(
                      icon: Icons.restaurant_outlined,
                      label: 'Create a\nCustom Meal',
                      onTap: widget.onCreateCustomMeal,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _MealActionCard(
                      icon: Icons.soup_kitchen_outlined,
                      label: 'Discover\nMeals',
                      onTap: widget.onDiscoverMeals,
                    ),
                  ),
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
        border: Border.all(color: const Color(0xFF1565C0)), // Blue search border
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(fontSize: 14, color: kText),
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

  Widget _buildTabBar() {
    return TabBar(
      controller: _tabController,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      labelColor: kPurple,
      unselectedLabelColor: Colors.grey,
      labelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      indicatorColor: kPurple,
      indicatorWeight: 3,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
      tabs: _tabs.map((t) => Tab(text: t)).toList(),
    );
  }
}

class _MealActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _MealActionCard({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 32,
              color: kPurple,
            ),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: kPurple,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
