import 'package:flutter/material.dart';

import '../theme.dart';

/// رقاقة حاوية مبنية يدوياً (بدل ChoiceChip/Chip).
///
/// السبب: رقاقات Material كانت تقصّ أسماء الحاويات في نسخة الويب
/// (CanvasKit) — النص يبان مقطّع. هاد الرقاقة حجمها طبيعي حسب
/// محتواها (Row بحجم أدنى + Text بلا قصّ)، فالاسم يبان كامل دائماً.
class ContainerPill extends StatelessWidget {
  const ContainerPill({
    super.key,
    required this.name,
    required this.color,
    required this.selected,
    this.onTap,
  });

  final String name;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: selected
            ? SimbaColors.gold.withValues(alpha: 0.25)
            : SimbaColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? SimbaColors.gold : SimbaColors.line,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            name,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: TextStyle(
              color: selected ? SimbaColors.gold : SimbaColors.ink,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return pill;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: pill,
      ),
    );
  }
}
