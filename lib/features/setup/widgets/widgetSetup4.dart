// lib/features/profile/widgets/allergies_section.dart
import 'package:flutter/material.dart';


class AllergiesSection extends StatelessWidget {
  final List<String> selectedAllergyNames;
  final VoidCallback onAddAllergy;
  final Function(String) onRemoveAllergy;
  final Color primaryGreen;
  final String title;
  final String subtitle;

  const AllergiesSection({
    super.key,
    required this.selectedAllergyNames,
    required this.onAddAllergy,
    required this.onRemoveAllergy,
    this.primaryGreen = const Color(0xFF78B13F),
    this.title = 'Allergies & Intolerances',
    this.subtitle = 'Select all that apply',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.ac_unit, color: primaryGreen, size: 22),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...selectedAllergyNames.map(
                  (allergy) => AllergyChip(
                label: allergy,
                removable: true,
                onRemove: () => onRemoveAllergy(allergy),
              ),
            ),
            AddAllergyButton(onTap: onAddAllergy),
          ],
        ),
      ],
    );
  }
}
// lib/features/profile/widgets/add_allergy_button.dart


class AddAllergyButton extends StatelessWidget {
  final VoidCallback onTap;
  final String label;
  final Color labelColor;
  final Color iconColor;
  final Color borderColor;

  const AddAllergyButton({
    super.key,
    required this.onTap,
    this.label = 'Add',
    this.labelColor = Colors.grey,
    this.iconColor = Colors.grey,
    this.borderColor = const Color(0xFFE0E0E0),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: borderColor),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: labelColor,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.add,
              color: iconColor,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}
// lib/features/profile/widgets/allergy_chip.dart


class AllergyChip extends StatelessWidget {
  final String label;
  final bool removable;
  final VoidCallback? onRemove;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color textColor;
  final Color borderColor;

  const AllergyChip({
    super.key,
    required this.label,
    this.removable = false,
    this.onRemove,
    this.onTap,
    this.backgroundColor = const Color(0xFFF5F5F5),
    this.textColor = Colors.black87,
    this.borderColor = const Color(0xFFE0E0E0),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: borderColor,
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: textColor,
              ),
            ),
            if (removable && onRemove != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onRemove,
                child: const Icon(
                  Icons.close,
                  size: 14,
                  color: Colors.grey,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}