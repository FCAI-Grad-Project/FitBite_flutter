import 'package:flutter/material.dart';
import '../themes/profile_theme.dart';
import '../models/profile_model.dart';

class ProfileCard extends StatelessWidget {
  final ProfileColors c;
  final Widget child;
  const ProfileCard({required this.c, required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border, width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class ProfileDivider extends StatelessWidget {
  final ProfileColors c;
  const ProfileDivider({required this.c, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 0.5, color: c.border, margin: const EdgeInsets.symmetric(horizontal: 16));
  }
}

class ProfileAvatar extends StatelessWidget {
  final String initials;
  final Color color;
  const ProfileAvatar({required this.initials, required this.color, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54, height: 54,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w500)),
    );
  }
}

class ProfileTagChip extends StatelessWidget {
  final String label;
  final ProfileColors c;
  const ProfileTagChip({required this.label, required this.c, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: c.bgSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border, width: 0.5),
      ),
      child: Text(label, style: TextStyle(fontSize: 12, color: c.textSecondary)),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String icon, title;
  final Color iconBg;
  final ProfileColors c;
  const SectionHeader({required this.icon, required this.iconBg, required this.title, required this.c, super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 0),
      child: Row(children: [
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(8)),
          alignment: Alignment.center,
          child: Text(icon, style: const TextStyle(fontSize: 14)),
        ),
        const SizedBox(width: 10),
        Text(title.toUpperCase(),
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                letterSpacing: 0.8, color: c.textSecondary)),
      ]),
    );
  }
}

class CollapsibleHeader extends StatelessWidget {
  final String icon, title;
  final Color iconBg;
  final bool isOpen;
  final VoidCallback onToggle;
  final ProfileColors c;
  const CollapsibleHeader({
    required this.icon, required this.iconBg, required this.title,
    required this.isOpen, required this.onToggle, required this.c,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(8)),
            alignment: Alignment.center,
            child: Text(icon, style: const TextStyle(fontSize: 14)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title.toUpperCase(),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500,
                    letterSpacing: 0.8, color: c.textSecondary)),
          ),
          AnimatedRotation(
            turns: isOpen ? 0 : -0.5,
            duration: const Duration(milliseconds: 280),
            child: Container(
              width: 24, height: 24,
              decoration: BoxDecoration(
                color: c.bgSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: c.border, width: 0.5),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.keyboard_arrow_down, size: 16, color: c.textHint),
            ),
          ),
        ]),
      ),
    );
  }
}

class ProfileInputField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final ProfileColors c;
  final ValueChanged<String>? onChanged;
  final bool readOnly;
  final String? errorText;
  final IconData? suffixIcon;

  const ProfileInputField({
    required this.label,
    required this.controller,
    this.keyboardType = TextInputType.text,
    required this.c,
    this.onChanged,
    this.readOnly = false,
    this.errorText,
    this.suffixIcon,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.textSecondary)),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          onChanged: onChanged,
          readOnly: readOnly,
          style: TextStyle(fontSize: 14, color: c.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: c.inputBg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            suffixIcon: suffixIcon != null ? Icon(suffixIcon, size: 20, color: c.textHint) : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: c.border, width: 0.5)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: c.border, width: 0.5)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: c.borderFocus, width: 1)),
            errorText: errorText,
            errorStyle: TextStyle(fontSize: 10, color: c.redText),
          ),
        ),
      ],
    );
  }
}

class ProfileDropdownField<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<T> items;
  final ValueChanged<T?>? onChanged;
  final ProfileColors c;

  const ProfileDropdownField({
    required this.label, required this.value,
    required this.items, required this.onChanged, required this.c,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.textSecondary)),
        const SizedBox(height: 5),
        DropdownButtonFormField<T>(
          value: value,
          onChanged: onChanged,
          dropdownColor: c.bgCard,
          style: TextStyle(fontSize: 14, color: c.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: c.inputBg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: c.border, width: 0.5)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: c.border, width: 0.5)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: c.borderFocus, width: 1)),
          ),
          items: items.map((i) => DropdownMenuItem(value: i, child: Text(i.toString()))).toList(),
        ),
      ],
    );
  }
}

class ProfileDateField extends StatelessWidget {
  final String label;
  final DateTime value;
  final ProfileColors c;
  final bool readOnly;
  final String? errorText;
  final ValueChanged<DateTime> onChanged;

  const ProfileDateField({
    required this.label, required this.value, required this.c,
    required this.onChanged, this.readOnly = false, this.errorText,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: c.textSecondary)),
        const SizedBox(height: 5),
        GestureDetector(
          onTap: readOnly ? null : () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: value.isAfter(DateTime.now()) ? DateTime.now() : value,
              firstDate: DateTime(1920),
              lastDate: DateTime.now(),
            );
            if (picked != null) onChanged(picked);
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            decoration: BoxDecoration(
              color: c.inputBg,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: errorText != null ? c.redBorder : c.border, width: 0.5),
            ),
            child: Text(
              '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}',
              style: TextStyle(fontSize: 14, color: readOnly ? c.textHint : c.textPrimary),
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(errorText!, style: TextStyle(fontSize: 10, color: c.redText)),
          ),
      ],
    );
  }
}

class PhotoUpload extends StatelessWidget {
  final ProfileColors c;
  const PhotoUpload({required this.c, super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: c.border2, width: 1.5,
              strokeAlign: BorderSide.strokeAlignInside),
        ),
        child: Column(
          children: [
            const Text('📷', style: TextStyle(fontSize: 22)),
            const SizedBox(height: 4),
            Text('Tap to upload a reference photo', style: TextStyle(fontSize: 13, color: c.textSecondary)),
            const SizedBox(height: 2),
            Text('Front-facing, fitted clothing for best estimation',
                style: TextStyle(fontSize: 12, color: c.textHint), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class FoodChip extends StatelessWidget {
  final FoodItem item;
  final ProfileColors c;
  final bool enabled;
  final VoidCallback onToggle, onRemove;

  const FoodChip({
    required this.item, required this.c,
    required this.onToggle, required this.onRemove,
    this.enabled = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final isLiked = item.liked;
    return GestureDetector(
      onTap: enabled ? onToggle : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: isLiked ? c.greenBg : c.redBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isLiked ? c.greenBorder : c.redBorder, width: 0.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(item.label,
                style: TextStyle(
                  fontSize: 13,
                  color: isLiked ? c.greenText : c.redText,
                  decoration: !enabled && !isLiked ? TextDecoration.lineThrough : TextDecoration.none,
                )),
            if (enabled) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onRemove,
                child: Text('✕',
                    style: TextStyle(fontSize: 10, color: isLiked ? c.greenText : c.redText, fontWeight: FontWeight.w400)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class RawInputBox extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ProfileColors c;

  const RawInputBox({required this.controller, required this.hint, required this.c, super.key});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: TextStyle(fontSize: 13, color: c.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: c.textHint),
        filled: true,
        fillColor: c.inputBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: c.border, width: 0.5)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: c.border, width: 0.5)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: BorderSide(color: c.borderFocus, width: 1)),
      ),
    );
  }
}

class DropdownBox<T> extends StatelessWidget {
  final T value;
  final List<T> items;
  final List<String> labels;
  final ValueChanged<T?> onChanged;
  final ProfileColors c;

  const DropdownBox({
    required this.value, required this.items, required this.labels,
    required this.onChanged, required this.c,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: c.inputBg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: c.border, width: 0.5),
      ),
      child: DropdownButton<T>(
        value: value,
        underline: const SizedBox(),
        dropdownColor: c.bgCard,
        style: TextStyle(fontSize: 13, color: c.textPrimary),
        items: List.generate(items.length, (i) =>
            DropdownMenuItem(value: items[i], child: Text(labels[i]))),
        onChanged: onChanged,
      ),
    );
  }
}

class SmallButton extends StatelessWidget {
  final String label;
  final ProfileColors c;
  final VoidCallback onPressed;

  const SmallButton({required this.label, required this.c, required this.onPressed, super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: c.bgSurface,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: c.border2, width: 0.5),
        ),
        child: Text(label, style: TextStyle(fontSize: 13, color: c.textPrimary)),
      ),
    );
  }
}

class ThemePill extends StatelessWidget {
  final bool isDark;
  final VoidCallback onToggle;

  const ThemePill({required this.isDark, required this.onToggle, super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 74,
        height: 36,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1C2820) : const Color(0xFFE8E7DF),
          borderRadius: BorderRadius.circular(36),
          border: Border.all(
            color: isDark ? const Color(0xFF1D7A58) : Colors.black.withOpacity(0.12),
            width: 0.5,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('☀', style: TextStyle(fontSize: 13,
                        color: isDark ? const Color(0xFF4A4945) : const Color(0xFFC87A00),
                        decoration: TextDecoration.none)),
                    Text('☽', style: TextStyle(fontSize: 13,
                        color: isDark ? const Color(0xFF5ECFA0) : const Color(0xFFB2B0A8),
                        decoration: TextDecoration.none)),
                  ],
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              left: isDark ? 42 : 4,
              top: 4,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? const Color(0xFF162218) : Colors.white,
                ),
                alignment: Alignment.center,
                child: Text(isDark ? '☽' : '☀',
                    style: TextStyle(fontSize: 15,
                        color: isDark ? const Color(0xFF5ECFA0) : const Color(0xFFC87A00),
                        decoration: TextDecoration.none)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
