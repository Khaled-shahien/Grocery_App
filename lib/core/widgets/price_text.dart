import 'package:flutter/material.dart';
import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/core/theme/app_tokens.dart';

/// Current price plus an optional struck-through previous price.
///
/// Screen readers hear "EGP 25, Was EGP 30" instead of two unrelated
/// numbers.
class PriceText extends StatelessWidget {
  const PriceText({
    required this.price,
    this.oldPrice,
    this.unit,
    this.style,
    this.axis = Axis.vertical,
    super.key,
  });

  final Money price;
  final Money? oldPrice;
  final String? unit;
  final TextStyle? style;
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final locale = context.languageCode;
    final l10n = context.l10n;
    final colors = context.colors;
    final current = price.format(locale);
    final showOld = oldPrice != null && oldPrice! > price;
    final old = showOld ? oldPrice!.format(locale) : null;
    final unitLabel = switch (unit) {
      null => null,
      'kg' => l10n.perUnit(l10n.unitKg),
      final other => l10n.perUnit(other),
    };

    final priceStyle = (style ?? context.textTheme.titleMedium)?.copyWith(
      color: colors.price,
      fontWeight: FontWeight.w700,
    );
    final oldStyle = context.textTheme.bodySmall?.copyWith(
      color: colors.priceStrikethrough,
      decoration: TextDecoration.lineThrough,
    );

    final children = <Widget>[
      Text(
        unitLabel == null ? current : '$current $unitLabel',
        style: priceStyle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      if (old != null) ...[
        if (axis == Axis.horizontal) SizedBox(width: context.spacing.sm),
        Text(old, style: oldStyle, maxLines: 1),
      ],
    ];

    return Semantics(
      label: [
        current,
        ?unitLabel,
        if (old != null) l10n.priceWas(old),
      ].join(', '),
      excludeSemantics: true,
      child: axis == Axis.vertical
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: children,
            )
          : Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: children,
            ),
    );
  }
}
