import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

Widget _optionIcon(Map<String, dynamic> option, Color color, double size) {
  final iconAsset = option['iconAsset'] as String?;
  if (iconAsset != null) {
    // Some icon assets already bake in their own background circle + glyph
    // color (self-contained badge art); tinting those with a flat
    // ColorFilter paints the whole badge one color and erases the glyph.
    // Only tint assets that are a single-color silhouette meant to adopt
    // the selection color.
    final tint = option['tintIcon'] as bool? ?? true;
    return SvgPicture.asset(
      iconAsset,
      width: size,
      height: size,
      colorFilter: tint ? ColorFilter.mode(color, BlendMode.srcIn) : null,
    );
  }
  return Icon(option['icon'] as IconData, color: color, size: size);
}

class OptionSelector extends StatelessWidget {
  final String title;
  final IconData titleIcon;
  final List<Map<String, dynamic>> options;
  final String selectedOption;
  final ValueChanged<String> onOptionSelected;
  final Color primaryGreen;

  const OptionSelector({
    super.key,
    required this.title,
    required this.titleIcon,
    required this.options,
    required this.selectedOption,
    required this.onOptionSelected,
    this.primaryGreen = const Color(0xFF8BC53F),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(titleIcon, color: const Color(0xFF5CB85C), size: 22),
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
        const SizedBox(height: 12),
        Row(
          children: options.map((option) {
            final isSelected = selectedOption == option['title'];
            return Expanded(
              child: GestureDetector(
                onTap: () => onOptionSelected(option['title'] as String),
                child: Container(
                  margin: EdgeInsets.only(
                    right: option != options.last ? 10 : 0,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFF0FAF0) : Colors.white,
                    border: Border.all(
                      color: isSelected
                          ? primaryGreen
                          : const Color(0xFFE0E0E0),
                      width: isSelected ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      _optionIcon(
                        option,
                        isSelected ? primaryGreen : Colors.grey,
                        24,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        option['title'] as String,
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected ? primaryGreen : Colors.grey,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      if (isSelected) ...[
                        const SizedBox(height: 4),
                        Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: Color(0xFF8BC53F),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class DietList extends StatelessWidget {
  final List<Map<String, dynamic>> diets;
  final String selectedDiet;
  final ValueChanged<String> onDietSelected;
  final Color primaryGreen;

  const DietList({
    super.key,
    required this.diets,
    required this.selectedDiet,
    required this.onDietSelected,
    this.primaryGreen = const Color(0xFF8BC53F),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.restaurant_menu,
              color: Color(0xFF5CB85C),
              size: 22,
            ),
            const SizedBox(width: 6),
            const Text(
              'Diet Preference',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...diets.map<Widget>((diet) {
          final isSelected = selectedDiet == diet['title'];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GestureDetector(
              onTap: () => onDietSelected(diet['title'] as String),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFF0FAF0) : Colors.white,
                  border: Border.all(
                    color: isSelected ? primaryGreen : const Color(0xFFE0E0E0),
                    width: isSelected ? 1.5 : 1,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    _optionIcon(
                      diet,
                      isSelected ? primaryGreen : Colors.grey,
                      22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            diet['title'] as String,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(height: 2),
                            Text(
                              diet['subtitle'] as String,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? primaryGreen
                              : const Color(0xFFE0E0E0),
                          width: 2,
                        ),
                        color: isSelected ? primaryGreen : Colors.white,
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check,
                              color: Colors.white,
                              size: 14,
                            )
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
