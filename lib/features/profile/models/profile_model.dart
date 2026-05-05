enum ChipState { inactive, active, excluded }

class SelectableChip {
  final String label;
  ChipState state;
  SelectableChip(this.label, {this.state = ChipState.inactive});
}

class FoodItem {
  final String label;
  bool liked;
  FoodItem(this.label, {required this.liked});
}

class MealReminder {
  final String title;
  final String subtitle;
  bool enabled;
  MealReminder(this.title, this.subtitle, {required this.enabled});
}
