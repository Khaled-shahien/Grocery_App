import 'package:grocery_app/core/l10n/l10n.dart';
import 'package:grocery_app/core/money/money.dart';
import 'package:grocery_app/features/cart/domain/entities/shopping_list.dart';
import 'package:grocery_app/features/catalog/presentation/widgets/category_widgets.dart';

/// The list as plain text for a chat: what is still missing, by category.
/// When everything is picked already, the whole list.
String shoppingListText(
  AppLocalizations l10n,
  ShoppingList list,
  String languageCode,
) {
  String line(ShoppingLine line) =>
      '- ${l10n.shareListLine(line.localizedName(languageCode), line.item.quantity)}';

  final shared = list.isComplete
      ? list.picked
      : [for (final section in list.sections) ...section.lines];
  final total = shared.map((line) => line.lineTotal).sum();
  return [
    l10n.yourListTitle,
    if (list.isComplete) ...[
      '',
      ...list.picked.map(line),
    ] else
      for (final section in list.sections) ...[
        '',
        categoryLabel(l10n, section.categoryId),
        ...section.lines.map(line),
      ],
    '',
    l10n.shareListTotal(total.format(languageCode)),
  ].join('\n');
}
