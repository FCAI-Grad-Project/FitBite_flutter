// lib/features/profile/widgets/generic_numeric_field.dart

import 'package:flutter/material.dart';



class GenericDropdown<T> extends StatelessWidget {
  final T? value;
  final List<T> items;
  final String Function(T) labelBuilder;
  final ValueChanged<T?>? onChanged;
  final IconData icon;
  final String? hint;
  final String? errorText;

  const GenericDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.labelBuilder,
    required this.onChanged,
    required this.icon,
    this.hint,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: errorText != null ? Colors.red : const Color(0xFFE0E0E0),
              width: errorText != null ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: errorText != null ? Colors.red : const Color(0xFF7CB342),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<T>(
                    value: value,
                    isExpanded: true,
                    hint: hint != null
                        ? Text(
                      hint!,
                      style: TextStyle(
                        color: errorText != null ? Colors.red : const Color(0xFFB5B5B5),
                        fontSize: 15,
                      ),
                    )
                        : null,
                    icon: Icon(
                      Icons.keyboard_arrow_down,
                      color: errorText != null ? Colors.red : const Color(0xFF7CB342),
                      size: 24,
                    ),
                    dropdownColor: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    style: const TextStyle(
                      fontSize: 15,
                      color: Color(0xFF1A1A1A),
                      fontWeight: FontWeight.w500,
                    ),
                    items: items.map((T item) {
                      return DropdownMenuItem<T>(
                        value: item,
                        child: Text(labelBuilder(item)),
                      );
                    }).toList(),
                    onChanged: onChanged,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

class GenderButton extends StatelessWidget {
  final String label;
  final String value;
  final bool isSelected;
  final VoidCallback onTap;

  const GenderButton({
    super.key,
    required this.label,
    required this.value,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? const Color(0xFF7CB342) : const Color(0xFFE0E0E0),
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? const Color(0xFF7CB342) : const Color(0xFF9E9E9E),
            ),
          ),
        ),
      ),
    );
  }
}


class CountryPickerField extends StatelessWidget {
  final String selectedCountryName;
  final String selectedCountryFlag;
  final VoidCallback onTap;
  final String? errorText;

  const CountryPickerField({
    super.key,
    required this.selectedCountryName,
    required this.selectedCountryFlag,
    required this.onTap,
    this.errorText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: errorText != null ? Colors.red : const Color(0xFFE0E0E0),
                width: errorText != null ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                if (selectedCountryFlag.isNotEmpty) ...[
                  Text(selectedCountryFlag, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    selectedCountryName,
                    style: TextStyle(
                      fontSize: 15,
                      color: selectedCountryName == 'Select Country'
                          ? (errorText != null ? Colors.red : const Color(0xFFB5B5B5))
                          : const Color(0xFF1A1A1A),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down,
                  size: 24,
                  color: errorText != null ? Colors.red : const Color(0xFF7CB342),
                ),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}