import 'package:flutter/material.dart';

class AllergiesSheet extends StatefulWidget {
  final List<String> selectedAllergies;

  // Real allergy names from the server catalog (GET /api/users/allergies).
  // When empty (offline/fetch failed), falls back to the hardcoded
  // _fallbackCommon list below so the sheet still shows something, but
  // that fallback risks offering names the server can't actually save.
  final List<String> availableAllergyNames;

  const AllergiesSheet({
    super.key,
    required this.selectedAllergies,
    this.availableAllergyNames = const [],
  });

  @override
  State<AllergiesSheet> createState() => _AllergiesSheetState();
}

class _AllergiesSheetState extends State<AllergiesSheet> {
  static const Color primaryGreen = Color(0xFF5CB85C);

  // Only used if availableAllergyNames couldn't be fetched.
  static const _fallbackCommon = [
    'Gluten', 'Dairy', 'Eggs', 'Soy', 'Peanuts', 'Fish', 'Shellfish', 'Nuts',
  ];

  late List<String> _selected;
  String _activeCategory = 'Common';

  final List<String> categories = ['Common', 'Nuts', 'Dairy', 'Seafood'];

  List<String> _getFilteredAllergies() {
    // Candidate names per tab; each is intersected with the real catalog
    // below so we never show something the server has no record for
    // (e.g. "Almond"/"Lactose" aren't real Allergy rows — picking them
    // used to silently fail to save with no error at all).
    final candidates = switch (_activeCategory) {
      'Common' => const ['Gluten', 'Dairy', 'Eggs', 'Soy', 'Peanuts', 'Fish', 'Shellfish', 'Nuts'],
      'Nuts' => const ['Nuts', 'Peanuts', 'Almond', 'Cashew', 'Walnut'],
      'Dairy' => const ['Dairy', 'Lactose'],
      'Seafood' => const ['Fish', 'Shellfish', 'Seafood'],
      _ => const <String>[],
    };

    if (widget.availableAllergyNames.isEmpty) {
      // No catalog available — fall back to the old unfiltered behavior
      // for 'Common' only, since that's the one tab known to roughly
      // match the real catalog; other tabs stay empty rather than risk
      // offering unsaveable names.
      return _activeCategory == 'Common' ? _fallbackCommon : const [];
    }

    final real = widget.availableAllergyNames.toSet();
    return candidates.where(real.contains).toList();
  }

  @override
  void initState() {
    super.initState();
    _selected = List<String>.from(widget.selectedAllergies);
  }

  @override
  Widget build(BuildContext context) {
    final items = _getFilteredAllergies();

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Add Allergies',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ),
          const SizedBox(height: 4),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Select ingredients you want FitBite to avoid.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search ingredients or intolerance...',
                hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                prefixIcon: const Icon(Icons.search, color: Colors.grey, size: 20),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: primaryGreen),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: categories.map((cat) {
                final isActive = _activeCategory == cat;
                return GestureDetector(
                  onTap: () => setState(() => _activeCategory = cat),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isActive ? primaryGreen : Colors.white,
                      border: Border.all(color: isActive ? primaryGreen : const Color(0xFFE0E0E0)),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 13,
                        color: isActive ? Colors.white : Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 2.5,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final isSelected = _selected.contains(item);
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selected.remove(item);
                      } else {
                        _selected.add(item);
                      }
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFE8F5E9) : Colors.white,
                      border: Border.all(color: isSelected ? primaryGreen : const Color(0xFFE0E0E0)),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (isSelected) ...[
                          const Icon(Icons.check_circle, color: primaryGreen, size: 14),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            item,
                            style: TextStyle(
                              fontSize: 12,
                              color: isSelected ? primaryGreen : Colors.black87,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, _selected),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  elevation: 0,
                ),
                child: Text(
                  'Save Selection (${_selected.length})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
