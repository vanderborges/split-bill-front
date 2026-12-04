import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';

/// Checkbox com texto sem o respiro do `CheckboxListTile`: a caixa (18 px)
/// encosta no topo, então dá pra medir a distância até o que está acima.
/// Tocar no texto também marca. Usado em "Mostrar só minhas despesas"
/// (Despesas) e "Ocultar fechados" (Extrato).
class CompactCheckbox extends StatelessWidget {
  const CompactCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  /// Altura da caixa (e da linha).
  static const double size = 18;

  /// Distância dos campos fixos de cima até a caixa (Despesas e Extrato).
  static const double gapBelowHeader = 32;

  /// Espaço entre a caixa e o texto.
  static const double labelGap = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          SizedBox.square(
            dimension: size,
            child: Checkbox(
              value: value,
              onChanged: (checked) => onChanged(checked ?? false),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
            ),
          ),
          const SizedBox(width: labelGap),
          Flexible(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
