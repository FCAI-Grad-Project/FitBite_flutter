// ─── recipe_model.dart ─────────────────────────────────────────────────────────────
// Single source of truth for all recipe data & models

class NutritionInfo {
  final int calories;
  final int carbs;
  final int protein;
  final int fat;
  final int? fiber;

  const NutritionInfo({
    required this.calories,
    required this.carbs,
    required this.protein,
    required this.fat,
    this.fiber,
  });
}

class IngredientGroup {
  final String groupName; // e.g. "Base", "Flavor Boost", "Toppings (Optional)"
  final List<String> items;

  const IngredientGroup({required this.groupName, required this.items});
}

class Recipe {
  final String id;
  final String title;
  final String category;       // 'Recommended' | 'Breakfast' | …
  final String imageUrl;
  final String description;
  final String difficulty;     // 'Easy' | 'Medium' | 'Hard'
  final int prepTime;          // minutes

  // Macros (top-level for quick access)
  final int calories;
  final int protein;
  final int carbs;
  final int fat;

  // Detail page
  final NutritionInfo nutrition;
  final List<IngredientGroup> ingredientGroups;
  final List<String> instructions;

  // Optional badge shown on featured card (null = no badge)
  final int? highlightKcal;

  const Recipe({
    required this.id,
    required this.title,
    required this.category,
    required this.imageUrl,
    required this.description,
    required this.difficulty,
    required this.prepTime,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.nutrition,
    this.ingredientGroups = const [],
    this.instructions = const [],
    this.highlightKcal,
  });
}

// ══════════════════════════════════════════════════════════════════════════════
// SAMPLE DATA
// ══════════════════════════════════════════════════════════════════════════════

final List<Recipe> sampleRecipes = [
  // ── Recommended ────────────────────────────────────────────────────────────
  Recipe(
    id: '1',
    title: 'Medium Koshary Bowl',
    category: 'Recommended',
    imageUrl:
        'https://images.unsplash.com/photo-1546069901-ba9599a7e63c?w=600',
    description:
        'A hearty Egyptian street-food bowl loaded with lentils, rice, pasta, and a punchy tomato-vinegar sauce.',
    difficulty: 'Easy',
    prepTime: 15,
    calories: 420,
    protein: 20,
    carbs: 70,
    fat: 22,
    highlightKcal: 420,
    nutrition:
        NutritionInfo(calories: 420, carbs: 70, protein: 20, fat: 22, fiber: 8),
    ingredientGroups: [
      IngredientGroup(groupName: 'Base', items: [
        '1 cup short-grain rice',
        '½ cup brown lentils',
        '1 cup elbow macaroni',
        '1 cup chickpeas (cooked)',
      ]),
      IngredientGroup(groupName: 'Tomato Sauce', items: [
        '2 cups crushed tomatoes',
        '3 garlic cloves, minced',
        '2 tbsp red wine vinegar',
        '1 tsp cumin',
        'Salt & pepper to taste',
      ]),
      IngredientGroup(groupName: 'Crispy Onions', items: [
        '2 large onions, thinly sliced',
        '3 tbsp vegetable oil',
      ]),
    ],
    instructions: [
      'Cook rice and lentils together with 2 cups water and a pinch of salt until tender.',
      'Boil macaroni separately until al dente; drain and set aside.',
      'Sauté garlic in a splash of oil, add crushed tomatoes, vinegar, and cumin. Simmer 10 min.',
      'Fry onion slices in oil over medium-high heat until deep golden and crispy; drain on paper.',
      'Layer rice-lentil mix, macaroni, and chickpeas in bowls.',
      'Ladle tomato sauce over the top and finish with crispy onions.',
    ],
  ),

  Recipe(
    id: '2',
    title: 'Tofu & Greens',
    category: 'Recommended',
    imageUrl:
        'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?w=600',
    description: 'Pan-seared tofu with seasonal greens in a ginger-soy glaze.',
    difficulty: 'Easy',
    prepTime: 20,
    calories: 310,
    protein: 14,
    carbs: 28,
    fat: 12,
    highlightKcal: 310,
    nutrition: NutritionInfo(
        calories: 310, carbs: 28, protein: 14, fat: 12, fiber: 5),
    ingredientGroups: [
      IngredientGroup(groupName: 'Main', items: [
        '200g firm tofu, cubed',
        '2 cups mixed greens (bok choy, spinach)',
        '2 tbsp soy sauce',
        '1 tsp sesame oil',
        '1 tsp fresh ginger, grated',
      ]),
    ],
    instructions: [
      'Press tofu for 15 minutes then cube.',
      'Pan-fry tofu in oil until golden on all sides.',
      'Add greens and toss until wilted.',
      'Drizzle with soy sauce, sesame oil, and ginger. Serve immediately.',
    ],
  ),

  // ── Breakfast ──────────────────────────────────────────────────────────────
  Recipe(
    id: '3',
    title: 'Overnight Oatmeal',
    category: 'Breakfast',
    imageUrl:
        'https://images.unsplash.com/photo-1567620905732-2d1ec7ab7445?w=600',
    description:
        'A nutritious, no-cook breakfast made with rolled oats soaked overnight in your choice of milk. Perfect for busy mornings and customizable with your favorite toppings.',
    difficulty: 'Easy',
    prepTime: 5,
    calories: 407,
    protein: 12,
    carbs: 48,
    fat: 8,
    nutrition:
        NutritionInfo(calories: 407, carbs: 48, protein: 12, fat: 8, fiber: 6),
    ingredientGroups: [
      IngredientGroup(groupName: 'Base', items: [
        '½ cup rolled oats',
        '½ cup almond milk (or milk of choice)',
        '¼ cup Greek yogurt',
        '1 tbsp chia seeds',
        '1 tbsp maple syrup or honey',
      ]),
      IngredientGroup(groupName: 'Flavor Boost', items: [
        '½ tsp vanilla extract',
        'Pinch of cinnamon',
        'Pinch of salt',
      ]),
      IngredientGroup(groupName: 'Toppings (Optional)', items: [
        'Fresh berries',
        'Sliced banana',
        'Chopped nuts or almonds',
        'Shredded coconut',
        'Dark chocolate chips',
      ]),
    ],
    instructions: [
      'In a jar or container, combine rolled oats, milk, Greek yogurt, and chia seeds.',
      'Add maple syrup, vanilla extract, cinnamon, and a pinch of salt. Stir well to combine.',
      'Make sure all oats are submerged in the liquid. Add more milk if needed.',
      'Cover the container with a lid and refrigerate overnight (or at least 4 hours).',
      'In the morning, give the oats a good stir. Add a splash of milk if too thick.',
      'Top with your favorite fresh fruits, nuts, and other toppings.',
      'Enjoy cold or warm it up in the microwave for 30-60 seconds if preferred.',
    ],
  ),

  Recipe(
    id: '4',
    title: 'Cheesy Egg Toast',
    category: 'Breakfast',
    imageUrl:
        'https://images.unsplash.com/photo-1525351484163-7529414344d8?w=600',
    description: 'Fluffy scrambled eggs on sourdough toast with melted cheese.',
    difficulty: 'Easy',
    prepTime: 6,
    calories: 407,
    protein: 18,
    carbs: 32,
    fat: 20,
    nutrition:
        NutritionInfo(calories: 407, carbs: 32, protein: 18, fat: 20, fiber: 2),
    ingredientGroups: [
      IngredientGroup(groupName: 'Main', items: [
        '2 large eggs',
        '2 slices sourdough bread',
        '2 slices cheddar cheese',
        '1 tbsp butter',
        'Salt & pepper',
      ]),
    ],
    instructions: [
      'Toast bread until golden.',
      'Whisk eggs with salt and pepper.',
      'Melt butter in a pan, add eggs and scramble over low heat.',
      'Place cheese on toast, add eggs, and serve immediately.',
    ],
  ),

  Recipe(
    id: '5',
    title: 'Pancakes',
    category: 'Breakfast',
    imageUrl:
        'https://images.unsplash.com/photo-1528207776546-365bb710ee93?w=600',
    description: 'Classic fluffy buttermilk pancakes with maple syrup.',
    difficulty: 'Easy',
    prepTime: 5,
    calories: 500,
    protein: 10,
    carbs: 75,
    fat: 18,
    nutrition:
        NutritionInfo(calories: 500, carbs: 75, protein: 10, fat: 18, fiber: 2),
    ingredientGroups: [
      IngredientGroup(groupName: 'Batter', items: [
        '1 cup all-purpose flour',
        '1 tbsp sugar',
        '1 tsp baking powder',
        '½ tsp baking soda',
        '¾ cup buttermilk',
        '1 egg',
        '2 tbsp melted butter',
      ]),
    ],
    instructions: [
      'Mix dry ingredients in a bowl.',
      'Whisk wet ingredients separately, then fold into dry until just combined (lumps OK).',
      'Heat a non-stick pan over medium heat; pour ¼ cup batter per pancake.',
      'Cook until bubbles form, flip, and cook 1 more minute.',
      'Serve stacked with maple syrup.',
    ],
  ),
];
