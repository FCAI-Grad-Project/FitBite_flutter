import 'package:flutter/material.dart';
import '../themes/onboarding_theme.dart';

// ─── Progress Bar ────────────────────────────────────────────────────────────

class OnboardingProgressBar extends StatelessWidget {
  final int current;
  final int total;

  const OnboardingProgressBar({
    super.key,
    required this.current,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: List.generate(total, (i) {
            final idx = i + 1;
            Color color;
            if (idx < current) {
              color = AppColors.primary;
            } else if (idx == current) {
              color = AppColors.primaryLight;
            } else {
              color = Theme.of(context).colorScheme.outline.withValues(alpha: 0.3);
            }
            return Expanded(
              child: Container(
                height: 3,
                margin: EdgeInsets.only(right: i < total - 1 ? 3 : 0),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        Text(
          'Step $current of $total',
          style: _labelSmall(context),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  static TextStyle _labelSmall(BuildContext context) => TextStyle(
        fontSize: 10,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        fontFamily: 'DM Sans',
      );
}

// ─── Badge ───────────────────────────────────────────────────────────────────

class StepBadge extends StatelessWidget {
  final String label;

  const StepBadge({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primaryBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: AppTextStyles.badge(context)),
    );
  }
}

// ─── Screen Header ───────────────────────────────────────────────────────────

class ScreenHeader extends StatelessWidget {
  final String badge;
  final String title;
  final String subtitle;

  const ScreenHeader({
    required this.badge,
    required this.title,
    required this.subtitle,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StepBadge(label: badge),
        const SizedBox(height: 9),
        Text(title, style: AppTextStyles.screenTitle(context)),
        const SizedBox(height: 3),
        Text(subtitle, style: AppTextStyles.screenSubtitle(context)),
        const SizedBox(height: 14),
      ],
    );
  }
}

// ─── Select Option Card ──────────────────────────────────────────────────────

class SelectOptionCard extends StatelessWidget {
  final String emoji;
  final String label;
  final String subtitle;
  final bool selected;
  final bool centerLayout;
  final VoidCallback onTap;

  const SelectOptionCard({
    required this.emoji,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.centerLayout = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.all(centerLayout ? 13 : 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBg : cs.surface,
          border: Border.all(
            color: selected ? AppColors.primary : cs.outline,
            width: selected ? 1.5 : 0.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: centerLayout
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 18)),
                  const SizedBox(height: 4),
                  Text(label, style: AppTextStyles.optionLabel(context)),
                  const SizedBox(height: 1),
                  Text(subtitle,
                      style: AppTextStyles.optionSubtitle(context),
                      textAlign: TextAlign.center),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(emoji,
                        style: const TextStyle(fontSize: 18),
                        textAlign: TextAlign.center),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: AppTextStyles.optionLabel(context)),
                        const SizedBox(height: 1),
                        Text(subtitle,
                            style: AppTextStyles.optionSubtitle(context)),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ─── Tag Chip ────────────────────────────────────────────────────────────────

class TagChip extends StatelessWidget {
  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const TagChip({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBg : cs.surface,
          border: Border.all(
            color: selected ? AppColors.primary : cs.outline,
            width: selected ? 1.5 : 0.5,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CheckCircle(selected: selected),
            const SizedBox(width: 5),
            Text('$emoji $label',
                style: AppTextStyles.tagText(context, selected)),
          ],
        ),
      ),
    );
  }
}

class _CheckCircle extends StatelessWidget {
  final bool selected;

  const _CheckCircle({required this.selected});

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? AppColors.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
        color: selected ? AppColors.primary : Colors.transparent,
      ),
      child: selected
          ? const Icon(Icons.check, size: 8, color: Colors.white)
          : null,
    );
  }
}

// ─── Warning Box ─────────────────────────────────────────────────────────────

class WarningBox extends StatelessWidget {
  final String text;
  final String icon;

  const WarningBox({required this.text, this.icon = '⚠️', super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.warnBg,
        border: Border.all(color: AppColors.warnBorder, width: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.warnText,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Labeled Text Field ──────────────────────────────────────────────────────

class LabeledTextField extends StatelessWidget {
  final String placeholder;
  final TextInputType keyboardType;
  final String? unit;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;

  const LabeledTextField({
    required this.placeholder,
    this.keyboardType = TextInputType.text,
    this.unit,
    this.controller,
    this.onChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: TextStyle(
        fontSize: 14,
        color: cs.onSurface,
        fontFamily: 'DM Sans',
      ),
      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: TextStyle(fontSize: 14, color: cs.onSurfaceVariant),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: cs.outline, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        filled: true,
        fillColor: cs.surface,
        suffixText: unit,
        suffixStyle: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
      ),
    );
  }
}

// ─── Sex Button ──────────────────────────────────────────────────────────────

class SexButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const SexButton({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryBg : cs.surface,
            border: Border.all(
              color: selected ? AppColors.primary : cs.outline,
              width: selected ? 1.5 : 0.5,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
              color:
                  selected ? AppColors.primaryDark : cs.onSurfaceVariant,
              fontFamily: 'DM Sans',
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Health Connector Card ───────────────────────────────────────────────────

class ConnectorCard extends StatelessWidget {
  final String emoji;
  final String name;
  final String subtitle;
  final Color logoBackground;
  final bool selected;
  final VoidCallback onTap;

  const ConnectorCard({
    required this.emoji,
    required this.name,
    required this.subtitle,
    required this.logoBackground,
    required this.selected,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBg : cs.surface,
          border: Border.all(
            color: selected ? AppColors.primary : cs.outline,
            width: selected ? 1.5 : 0.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: logoBackground,
                borderRadius: BorderRadius.circular(7),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 15)),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AppTextStyles.optionLabel(context)),
                  Text(subtitle,
                      style: AppTextStyles.optionSubtitle(context)),
                ],
              ),
            ),
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color: selected ? AppColors.primary : cs.outline,
                  width: 1.5,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check, size: 10, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Nav Bar ─────────────────────────────────────────────────────────────────

class OnboardingNavBar extends StatelessWidget {
  final bool showBack;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final String nextLabel;

  const OnboardingNavBar({
    required this.showBack,
    required this.onBack,
    required this.onNext,
    this.nextLabel = 'Continue →',
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(
          top: BorderSide(color: cs.outline.withValues(alpha: 0.3), width: 0.5),
        ),
      ),
      child: Row(
        children: [
          if (showBack) ...[
            GestureDetector(
              onTap: onBack,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  border: Border.all(color: cs.outline, width: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('←',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6C6C70),
                    )),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: GestureDetector(
              onTap: onNext,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  nextLabel,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.navButton(context)
                      .copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Question Label ──────────────────────────────────────────────────────────

class QuestionLabel extends StatelessWidget {
  final String text;

  const QuestionLabel({required this.text, super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 10),
      child: Text(text, style: AppTextStyles.questionBold(context)),
    );
  }
}

// ─── Dots Indicator ──────────────────────────────────────────────────────────

class DotsIndicator extends StatelessWidget {
  final int currentIndex;
  final int count;

  const DotsIndicator({required this.currentIndex, required this.count, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 20 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF426900) : const Color(0xFFCCCCCC),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

// ─── Custom Gradient Button ───────────────────────────────────────────────────

class CustomGradientButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const CustomGradientButton({required this.text, required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFB8F568), Color(0xFF72AA12)],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF72AA12).withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
