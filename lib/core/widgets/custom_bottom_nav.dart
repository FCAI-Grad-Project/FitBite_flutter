import 'package:flutter/material.dart';

class CustomBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const CustomBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const kGreen = Color(0xFF66BB6A);

    return BottomAppBar(
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      color: Colors.white,
      elevation: 8,
      child: SizedBox(
        height: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(Icons.grid_view_rounded, 'Home', 0),
            _navItem(Icons.restaurant_menu_rounded, 'Recipes', 1),
            const SizedBox(width: 48), // Space for floating button
            _navItem(Icons.bar_chart_rounded, 'Progress', 2),
            _navItem(Icons.chat_bubble_outline_rounded, 'Chatbot', 3),
          ],
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final active = currentIndex == index;
    const kGreen = Color(0xFF66BB6A);
    
    return GestureDetector(
      onTap: () => onTap(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 22, color: active ? kGreen : Colors.grey[400]),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: active ? kGreen : Colors.grey[400],
            ),
          ),
        ],
      ),
    );
  }
}