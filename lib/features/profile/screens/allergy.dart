// lib/features/profile/widgets/allergies_sheet.dart

import 'package:flutter/material.dart';
import '../models/profile_model.dart';

class AllergiesSheet extends StatefulWidget {
  final List<Allergy2> allAllergies;
  final List<UserAllergy2> selectedAllergies;
  final Function(String, String) onAddAllergy;
  final Function(String) onRemoveAllergy;

  const AllergiesSheet({
    super.key,
    required this.allAllergies,
    required this.selectedAllergies,
    required this.onAddAllergy,
    required this.onRemoveAllergy,
  });

  @override
  State<AllergiesSheet> createState() => _AllergiesSheetState();
}

class _AllergiesSheetState extends State<AllergiesSheet> {
  static const Color primaryGreen = Color(0xFF5CB85C);

  List<String> _selectedIds = [];
  String _activeCategory = 'Common';

  final List<String> categories = ['Common', 'Nuts', 'Dairy', 'Seafood'];

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.selectedAllergies.map((a) => a.allergy.id).toList();
  }

  List<Allergy2> _getFilteredAllergies() {
    switch (_activeCategory) {
      case 'Common':
        return widget.allAllergies;
      case 'Nuts':
        return widget.allAllergies
            .where((a) =>
            ['Nuts', 'Peanuts', 'Almond', 'Cashew', 'Walnut'].contains(a.name))
            .toList();
      case 'Dairy':
        return widget.allAllergies
            .where((a) => ['Dairy', 'Lactose'].contains(a.name))
            .toList();
      case 'Seafood':
        return widget.allAllergies
            .where((a) => ['Fish', 'Shellfish', 'Seafood'].contains(a.name))
            .toList();
      default:
        return widget.allAllergies;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _getFilteredAllergies();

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
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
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
                      border: Border.all(
                        color: isActive ? primaryGreen : const Color(0xFFE0E0E0),
                      ),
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
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final allergy = filtered[index];
                final isSelected = _selectedIds.contains(allergy.id);
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      if (isSelected) {
                        _selectedIds.remove(allergy.id);
                        widget.onRemoveAllergy(allergy.id);
                      } else {
                        _selectedIds.add(allergy.id);
                        widget.onAddAllergy(allergy.id, 'LOW');
                      }
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFE8F5E9) : Colors.white,
                      border: Border.all(
                        color: isSelected ? primaryGreen : const Color(0xFFE0E0E0),
                      ),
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
                            allergy.name,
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
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Save Selection (${_selectedIds.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}