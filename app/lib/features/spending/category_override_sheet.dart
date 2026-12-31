import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import '../../core/budget/budget_math.dart';
import '../../core/spending/categorizer.dart';
import '../../core/spending/spending_models.dart';
import '../../shared/widgets/poster_card.dart';

class CategoryOverrideSelection {
  const CategoryOverrideSelection({
    required this.category,
    required this.bucket,
    required this.applyToMerchant,
    this.resetOverride = false,
  });

  final SpendingCategory category;
  final SpendingBucket bucket;
  final bool applyToMerchant;
  final bool resetOverride;
}

/// Themed Metro Poster bottom sheet for editing a transaction's category,
/// bucket, and optional `"Apply to all matching [merchant]"` rule.
Future<CategoryOverrideSelection?> showCategoryOverrideSheet(
  BuildContext context, {
  required CategorizedTransaction item,
}) {
  return showModalBottomSheet<CategoryOverrideSelection>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CategoryOverrideSheetBody(item: item),
  );
}

class _CategoryOverrideSheetBody extends StatefulWidget {
  const _CategoryOverrideSheetBody({required this.item});

  final CategorizedTransaction item;

  @override
  State<_CategoryOverrideSheetBody> createState() =>
      _CategoryOverrideSheetBodyState();
}

class _CategoryOverrideSheetBodyState
    extends State<_CategoryOverrideSheetBody> {
  late SpendingCategory _category;
  late SpendingBucket _bucket;
  bool _applyToMerchant = false;

  @override
  void initState() {
    super.initState();
    _category = widget.item.category;
    _bucket = widget.item.bucket;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final tx = widget.item.transaction;
    final canMatchMerchant = widget.item.merchantKey.isNotEmpty &&
        widget.item.merchantKey != 'UNKNOWN';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: PosterCard(
          padding: const EdgeInsets.all(18),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        s.spendingEditTitle,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: s.closeLabel,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tx.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: c.inkMuted,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${tx.isDebit ? '−' : '+'}${formatInr(tx.amount.round())}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontWeight: FontWeight.w800,
                        color: tx.isDebit ? c.alertText : c.savings,
                      ),
                ),
                const SizedBox(height: 16),
                Text(
                  s.spendingCategoryLabel,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final cat in SpendingCategory.values)
                      ChoiceChip(
                        label: Text(s.categoryLabel(cat)),
                        selected: _category == cat,
                        onSelected: (_) {
                          setState(() {
                            _category = cat;
                            _bucket = cat.defaultBucket;
                          });
                        },
                        selectedColor: c.highlight,
                        labelStyle: TextStyle(
                          fontFamily: MetroTokens.bodyFont,
                          fontWeight: FontWeight.w700,
                          color: _category == cat ? c.onHighlight : c.ink,
                        ),
                        side: BorderSide(
                          color: c.border,
                          width: MetroTokens.borderWidthThin,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  s.spendingBucketLabel,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final b in SpendingBucket.values)
                      ChoiceChip(
                        label: Text(s.bucketLabel(b)),
                        selected: _bucket == b,
                        onSelected: (_) => setState(() => _bucket = b),
                        selectedColor: c.primary,
                        labelStyle: TextStyle(
                          fontFamily: MetroTokens.bodyFont,
                          fontWeight: FontWeight.w700,
                          color: _bucket == b ? c.onPrimary : c.ink,
                        ),
                        side: BorderSide(
                          color: c.border,
                          width: MetroTokens.borderWidthThin,
                        ),
                      ),
                  ],
                ),
                if (canMatchMerchant) ...[
                  const SizedBox(height: 14),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: _applyToMerchant,
                    onChanged: (v) => setState(() => _applyToMerchant = v),
                    title: Text(
                      s.spendingApplyMerchantLabel(widget.item.merchantKey),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    if (widget.item.isUserOverride || widget.item.isMerchantRule)
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(
                          CategoryOverrideSelection(
                            category: _category,
                            bucket: _bucket,
                            applyToMerchant: false,
                            resetOverride: true,
                          ),
                        ),
                        child: Text(s.spendingResetOverride),
                      )
                    else
                      const SizedBox.shrink(),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop(
                        CategoryOverrideSelection(
                          category: _category,
                          bucket: _bucket,
                          applyToMerchant: _applyToMerchant,
                        ),
                      ),
                      child: Text(s.applyLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Themed Metro Poster confirmation bottom sheet for "Delete all data".
Future<bool> showDeleteAllSpendingSheet(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final c = ctx.metro;
      final s = AppStrings.of(ctx);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: PosterCard(
            color: c.alertBg,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.spendingDeleteConfirmTitle,
                  style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                        color: c.alertText,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.spendingDeleteConfirmBody,
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: c.ink,
                        height: 1.45,
                      ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: Text(s.cancelLabel),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: c.alert,
                        foregroundColor: c.onAlert,
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: Text(s.spendingDeleteAll),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result == true;
}
