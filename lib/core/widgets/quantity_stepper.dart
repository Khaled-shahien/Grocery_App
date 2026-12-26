import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';

/// `[-] 3 [+]` with 48dp targets, haptics and screen-reader labels.
///
/// When [quantity] is at [min], the minus button becomes a delete button
/// (calls [onRemove]) so a line never reaches 0.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    required this.quantity,
    required this.itemName,
    required this.onChanged,
    this.onRemove,
    this.min = 1,
    this.max = 99,
    this.expand = false,
    super.key,
  });

  final int quantity;
  final String itemName;
  final ValueChanged<int> onChanged;
  final VoidCallback? onRemove;
  final int min;
  final int max;

  /// Takes the full width, with the number in the middle.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final atMin = quantity <= min;
    final atMax = quantity >= max;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(context.spacing.radiusXl),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            color: scheme.onPrimaryContainer,
            tooltip: atMin && onRemove != null
                ? l10n.removeItem(itemName)
                : l10n.decreaseQuantity(itemName),
            onPressed: atMin
                ? onRemove == null
                      ? null
                      : () {
                          unawaited(HapticFeedback.mediumImpact());
                          onRemove!();
                        }
                : () {
                    unawaited(HapticFeedback.selectionClick());
                    onChanged(quantity - 1);
                  },
            icon: Icon(
              atMin && onRemove != null
                  ? Icons.delete_outline_rounded
                  : Icons.remove_rounded,
            ),
          ),
          Semantics(
            label: l10n.quantityLabel(quantity),
            excludeSemantics: true,
            liveRegion: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 28),
              child: Text(
                '$quantity',
                textAlign: TextAlign.center,
                style: context.textTheme.titleMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          IconButton(
            color: scheme.onPrimaryContainer,
            tooltip: atMax
                ? l10n.maxQuantityReached(max)
                : l10n.increaseQuantity(itemName),
            onPressed: atMax
                ? null
                : () {
                    unawaited(HapticFeedback.selectionClick());
                    onChanged(quantity + 1);
                  },
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
