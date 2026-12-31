import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import '../../core/budget/budget_math.dart';
import '../../core/spending/categorizer.dart';
import '../../core/spending/csv_parser.dart';
import '../../core/spending/spending_analytics.dart';
import '../../core/spending/spending_models.dart';
import '../../shared/widgets/help_sheet.dart';
import '../../shared/widgets/poster_card.dart';
import '../budget/budget_controller.dart';
import 'category_override_sheet.dart';
import 'spending_charts.dart';
import 'spending_controller.dart';

/// Option A dedicated `/spending` screen reached from Budget.
///
/// 100% on-device CSV parsing, rule-based categorization, Metro Poster
/// `CustomPainter` charts, EN/TA localization, zero upload, zero AI.
class SpendingScreen extends ConsumerStatefulWidget {
  const SpendingScreen({super.key});

  @override
  ConsumerState<SpendingScreen> createState() => _SpendingScreenState();
}

class _SpendingScreenState extends ConsumerState<SpendingScreen> {
  bool _showPreview = false;
  bool _isLoadingFile = false;
  String? _statusMessage;
  SpendingCategory? _filterCategory;

  // Draft mapping edited during Step 2 (Preview before import)
  int? _draftDateCol;
  int? _draftDescCol;
  int? _draftDebitCol;
  int? _draftCreditCol;
  int? _draftAmountCol;
  int? _draftTypeCol;

  void _syncDraftMapping(RawStatementTable table, ColumnMapping? suggested) {
    final m = suggested ?? suggestColumnMapping(table);
    _draftDateCol = m?.dateCol ?? 0;
    _draftDescCol = m?.descriptionCol ?? (table.columnCount > 1 ? 1 : 0);
    _draftDebitCol = m?.debitCol;
    _draftCreditCol = m?.creditCol;
    _draftAmountCol = m?.amountCol;
    _draftTypeCol = m?.typeCol;
  }

  Future<void> _pickCsvFile() async {
    setState(() {
      _isLoadingFile = true;
      _statusMessage = null;
    });
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['csv', 'txt', 'pdf', 'xlsx', 'xls'],
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      final ok = await ref
          .read(spendingProvider.notifier)
          .importBytes(bytes, fileName: picked.name);
      if (!mounted) return;

      if (ok) {
        final state = ref.read(spendingProvider);
        final table = state.rawTable;
        if (table != null) {
          setState(() {
            _filterCategory = null;
            _syncDraftMapping(table, state.mapping);
            _showPreview = true;
          });
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingFile = false);
      }
    }
  }

  Future<void> _loadSampleStatement() async {
    setState(() {
      _isLoadingFile = true;
      _statusMessage = null;
    });
    try {
      final text =
          await rootBundle.loadString('assets/sample_data/sample_statement.csv');
      final ok = await ref
          .read(spendingProvider.notifier)
          .importCsvText(text, sourceName: 'sample_statement.csv');
      if (!mounted) return;

      if (ok) {
        final state = ref.read(spendingProvider);
        final table = state.rawTable;
        if (table != null) {
          setState(() {
            _filterCategory = null;
            _syncDraftMapping(table, state.mapping);
            _showPreview = true;
          });
        }
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingFile = false);
      }
    }
  }

  Future<void> _confirmPreviewImport() async {
    final state = ref.read(spendingProvider);
    final table = state.rawTable;
    if (table == null) return;

    final mapping = ColumnMapping(
      dateCol: _draftDateCol ?? 0,
      descriptionCol: _draftDescCol ?? 0,
      debitCol: _draftDebitCol,
      creditCol: _draftCreditCol,
      amountCol: (_draftDebitCol != null || _draftCreditCol != null)
          ? null
          : _draftAmountCol,
      typeCol: _draftTypeCol,
    );

    final ok = await ref.read(spendingProvider.notifier).applyMapping(mapping);
    if (!mounted) return;
    if (ok) {
      setState(() {
        _showPreview = false;
        _filterCategory = null;
        _statusMessage = null;
      });
    }
  }

  Future<void> _handleDeleteAll() async {
    final confirmed = await showDeleteAllSpendingSheet(context);
    if (!confirmed || !mounted) return;
    final s = AppStrings.of(context);
    await ref.read(spendingProvider.notifier).deleteAllData();
    if (!mounted) return;
    setState(() {
      _showPreview = false;
      _filterCategory = null;
      _statusMessage = s.spendingDeleteSuccess;
    });
  }

  Future<void> _editTransaction(CategorizedTransaction item) async {
    final selection = await showCategoryOverrideSheet(context, item: item);
    if (selection == null || !mounted) return;
    final notifier = ref.read(spendingProvider.notifier);

    if (selection.resetOverride) {
      if (item.isMerchantRule) {
        await notifier.clearMerchantRule(item.merchantKey);
      } else {
        await notifier.clearTransactionOverride(item.transaction.id);
      }
      return;
    }

    await notifier.setTransactionCategory(
      item.transaction.id,
      selection.category,
      applyToMerchant: selection.applyToMerchant,
      bucketOverride: selection.bucket != selection.category.defaultBucket
          ? selection.bucket
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final state = ref.watch(spendingProvider);
    final budgetState = ref.watch(budgetProvider);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    final analytics = state.analyticsFor(budgetState: budgetState);
    final allCategorized = state.categorized;
    final visibleTransactions = _filterCategory == null
        ? allCategorized
        : allCategorized.where((e) => e.category == _filterCategory).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/budget');
            }
          },
        ),
        title: Text(s.spendingHeading, overflow: TextOverflow.ellipsis),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: c.alert,
                foregroundColor: c.onAlert,
                minimumSize: const Size(48, 38),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              onPressed: () => showHelpSheet(context),
              icon: const Icon(Icons.phone_in_talk_outlined, size: 18),
              label: const Text('1930'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Privacy & Option 1 Persistence Header
                  PosterCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PosterTag(
                          label: s.spendingBadge,
                          backgroundColor: c.surfaceAlt,
                          textColor: c.ink,
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          value: state.rememberOnDevice,
                          onChanged: (v) => ref
                              .read(spendingProvider.notifier)
                              .setRememberOnDevice(v),
                          title: Text(
                            s.spendingRememberTitle,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            s.spendingRememberSub,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: c.inkMuted,
                                  height: s.isTamil ? 1.5 : 1.35,
                                ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _isLoadingFile ? null : _pickCsvFile,
                              icon: const Icon(Icons.upload_file, size: 18),
                              label: Text(
                                state.hasData
                                    ? s.spendingReplaceCsv
                                    : s.spendingChooseCsv,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _handleDeleteAll,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: c.alertText,
                                side: BorderSide(
                                  color: c.alert,
                                  width: MetroTokens.borderWidthThin,
                                ),
                              ),
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: Text(s.spendingDeleteAll),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Status feedback banner (e.g. after Delete All)
                  if (_statusMessage != null) ...[
                    PosterCard(
                      color: c.surfaceAlt,
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        _statusMessage!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Error banner for invalid / PDF / binary / malformed files
                  if (state.lastError != null) ...[
                    PosterCard(
                      color: c.alertBg,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: c.alertText,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.parseErrorMessage(state.lastError!),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: c.alertText,
                                    fontWeight: FontWeight.w700,
                                    height: s.isTamil ? 1.5 : 1.35,
                                  ),
                            ),
                          ),
                          IconButton(
                            tooltip: s.closeLabel,
                            onPressed: () => ref
                                .read(spendingProvider.notifier)
                                .clearError(),
                            icon: Icon(Icons.close, color: c.alertText, size: 18),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // Step 2: Column Mapping & Preview
                  if (_showPreview && state.rawTable != null) ...[
                    _buildPreviewCard(context, state.rawTable!),
                  ]
                  // Step 1: Import or Try Sample (when no data loaded yet)
                  else if (!state.hasData) ...[
                    _buildImportCard(context),
                  ]
                  // Step 3: Full Summary Dashboard
                  else ...[
                    _buildDashboard(
                      context,
                      state: state,
                      analytics: analytics,
                      visibleTransactions: visibleTransactions,
                      reducedMotion: reducedMotion,
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImportCard(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    return PosterCard(
      color: c.highlight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.spendingImportHeading,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: c.onHighlight,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            s.spendingImportSub,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: c.onHighlight,
                  height: s.isTamil ? 1.5 : 1.35,
                ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: c.ink,
                  foregroundColor: c.surface,
                ),
                onPressed: _isLoadingFile ? null : _pickCsvFile,
                icon: const Icon(Icons.folder_open_outlined, size: 18),
                label: Text(s.spendingChooseCsv),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: c.surface,
                  foregroundColor: c.ink,
                ),
                onPressed: _isLoadingFile ? null : _loadSampleStatement,
                icon: const Icon(Icons.description_outlined, size: 18),
                label: Text(s.spendingTrySample),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            s.spendingEmptyTitle,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: c.onHighlight,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            s.spendingEmptySub,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: c.onHighlight,
                  height: s.isTamil ? 1.45 : 1.3,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard(BuildContext context, RawStatementTable table) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final previewRows = table.rows.take(6).toList();

    return PosterCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              PosterTag(label: s.spendingPreviewBadge),
              PosterTag(
                label: '${table.detectedBankHint} · ${table.rows.length} rows',
                backgroundColor: c.surfaceAlt,
                textColor: c.ink,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            s.spendingPreviewHeading,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (table.skippedPreambleRows > 0 ||
              table.skippedTrailingRows > 0) ...[
            const SizedBox(height: 4),
            Text(
              s.spendingSkippedNote(
                table.skippedPreambleRows + table.skippedTrailingRows,
              ),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: c.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _ColumnPickerPill(
                label: s.spendingDateColLabel,
                headers: table.headers,
                selectedIndex: _draftDateCol,
                allowNone: false,
                onSelected: (v) => setState(() => _draftDateCol = v),
              ),
              _ColumnPickerPill(
                label: s.spendingDescColLabel,
                headers: table.headers,
                selectedIndex: _draftDescCol,
                allowNone: false,
                onSelected: (v) => setState(() => _draftDescCol = v),
              ),
              _ColumnPickerPill(
                label: s.spendingDebitColLabel,
                headers: table.headers,
                selectedIndex: _draftDebitCol,
                allowNone: true,
                onSelected: (v) => setState(() => _draftDebitCol = v),
              ),
              _ColumnPickerPill(
                label: s.spendingCreditColLabel,
                headers: table.headers,
                selectedIndex: _draftCreditCol,
                allowNone: true,
                onSelected: (v) => setState(() => _draftCreditCol = v),
              ),
              _ColumnPickerPill(
                label: s.spendingAmountColLabel,
                headers: table.headers,
                selectedIndex: _draftAmountCol,
                allowNone: true,
                onSelected: (v) => setState(() => _draftAmountCol = v),
              ),
              _ColumnPickerPill(
                label: s.spendingTypeColLabel,
                headers: table.headers,
                selectedIndex: _draftTypeCol,
                allowNone: true,
                onSelected: (v) => setState(() => _draftTypeCol = v),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Horizontally scrollable preview table for 360px safety
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
              border: Border.all(
                color: c.border,
                width: MetroTokens.borderWidthThin,
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStatePropertyAll(c.surfaceAlt),
                columns: [
                  for (final h in table.headers)
                    DataColumn(
                      label: Text(
                        h,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                ],
                rows: [
                  for (final row in previewRows)
                    DataRow(
                      cells: [
                        for (final cell in row)
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 180),
                              child: Text(
                                cell,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () => setState(() => _showPreview = false),
                child: Text(s.cancelLabel),
              ),
              FilledButton.icon(
                onPressed: _confirmPreviewImport,
                icon: const Icon(Icons.check, size: 18),
                label: Text(s.spendingConfirmImport),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(
    BuildContext context, {
    required SpendingState state,
    required SpendingAnalytics analytics,
    required List<CategorizedTransaction> visibleTransactions,
    required bool reducedMotion,
  }) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final plan = analytics.planComparison;

    final cards = <Widget>[
      // KPI summary strip
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _KpiTile(
            label: s.spendingSummarySpending,
            value: formatInr(analytics.totalSpending.round()),
            bg: c.highlight,
            fg: c.onHighlight,
          ),
          _KpiTile(
            label: s.spendingSummaryCredits,
            value: formatInr(analytics.totalCredits.round()),
            bg: c.surface,
            fg: c.ink,
          ),
          _KpiTile(
            label: s.spendingSummarySavings,
            value: formatInr(analytics.totalSavingsOutflow.round()),
            bg: c.surface,
            fg: c.savings,
          ),
          _KpiTile(
            label: s.spendingSummaryNet,
            value:
                '${analytics.netCashflow < 0 ? '−' : ''}${formatInr(analytics.netCashflow.abs().round())}',
            bg: c.surface,
            fg: analytics.netCashflow < 0 ? c.alertText : c.ink,
          ),
        ],
      ),

      // Excluded refunds / self-transfers disclosure
      if (analytics.excludedRefundTotal > 0 ||
          analytics.excludedSelfTransferTotal > 0)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            s.spendingExcludedNote(
              formatInr(analytics.excludedRefundTotal.round()),
              formatInr(analytics.excludedSelfTransferTotal.round()),
            ),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: c.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),

      const SizedBox(height: 16),

      // 50/30/20 Comparison Card
      PosterCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  s.spendingPlanHeading,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                PosterTag(
                  label: s.denominatorLabel(plan.denominatorSource),
                  backgroundColor: c.surfaceAlt,
                  textColor: c.ink,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              s.spendingPlanNoAdvice,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: c.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            if (plan.isDeficit) ...[
              const SizedBox(height: 8),
              PosterTag(
                label: s.spendingDeficitNote,
                backgroundColor: c.alertBg,
                textColor: c.alertText,
              ),
            ] else if (plan.isPartialMonth) ...[
              const SizedBox(height: 8),
              PosterTag(
                label: s.spendingPartialMonthNote,
                backgroundColor: c.surfaceAlt,
                textColor: c.ink,
              ),
            ],
            const SizedBox(height: 14),
            PlanComparisonBars(comparison: plan),
          ],
        ),
      ),

      const SizedBox(height: 16),

      // Monthly Trend Card
      PosterCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.spendingTrendHeading,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            MonthlyTrendChart(months: analytics.monthlyTrend),
          ],
        ),
      ),

      const SizedBox(height: 16),

      // Category Breakdown Card
      PosterCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  s.spendingCategoryHeading,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (_filterCategory != null)
                  ActionChip(
                    avatar: const Icon(Icons.close, size: 16),
                    label: Text(
                      '${s.categoryLabel(_filterCategory!)} · ${s.spendingClearFilter}',
                    ),
                    onPressed: () => setState(() => _filterCategory = null),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              s.spendingCategoryTapHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: c.inkMuted,
                  ),
            ),
            const SizedBox(height: 12),
            CategoryBreakdownBars(
              items: analytics.categoryBreakdown,
              selectedCategory: _filterCategory,
              onSelectCategory: (cat) {
                setState(() {
                  _filterCategory = _filterCategory == cat ? null : cat;
                });
              },
            ),
          ],
        ),
      ),

      const SizedBox(height: 16),

      // Largest & Unusual Payments Card
      PosterCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.spendingLargestHeading,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Text(
              s.spendingUnusualLabel,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: c.alertText,
                  ),
            ),
            const SizedBox(height: 8),
            if (analytics.unusualPayments.isEmpty)
              Text(
                s.spendingNoUnusual,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: c.inkMuted,
                    ),
              )
            else
              for (final flag in analytics.unusualPayments) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: c.alertBg,
                    borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
                    border: Border.all(
                      color: c.alert,
                      width: MetroTokens.borderWidthThin,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          Text(
                            flag.item.transaction.merchantHint ??
                                flag.item.transaction.description,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: c.ink,
                                ),
                          ),
                          Text(
                            formatInr(flag.item.transaction.amount.round()),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  fontWeight: FontWeight.w800,
                                  color: c.alertText,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.anomalyReasonText(flag),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: c.alertText,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            const SizedBox(height: 12),
            Text(
              s.spendingTop5Label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            for (final item in analytics.top5Debits)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_formatShortDate(item.transaction.date)} · ${item.transaction.merchantHint ?? item.transaction.description}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                    ),
                    Text(
                      formatInr(item.transaction.amount.round()),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontWeight: FontWeight.w800,
                            color: c.ink,
                          ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),

      const SizedBox(height: 16),

      // Transactions List (tap to correct category/bucket/merchant rule)
      PosterCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${s.spendingTransactionsHeading} (${visibleTransactions.length})',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              s.spendingTxTapHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: c.inkMuted,
                  ),
            ),
            const SizedBox(height: 10),
            for (final item in visibleTransactions) ...[
              _TransactionRow(
                item: item,
                onTap: () => _editTransaction(item),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    ];

    final listColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: cards,
    );

    if (reducedMotion) return listColumn;
    return listColumn.animate().fadeIn(duration: MetroTokens.fastMotion);
  }
}

class _ColumnPickerPill extends StatelessWidget {
  const _ColumnPickerPill({
    required this.label,
    required this.headers,
    required this.selectedIndex,
    required this.allowNone,
    required this.onSelected,
  });

  final String label;
  final List<String> headers;
  final int? selectedIndex;
  final bool allowNone;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final selectedText = (selectedIndex != null && selectedIndex! < headers.length)
        ? headers[selectedIndex!]
        : s.spendingNoneOption;

    return PopupMenuButton<int>(
      onSelected: (v) => onSelected(v < 0 ? null : v),
      itemBuilder: (ctx) => [
        if (allowNone)
          PopupMenuItem<int>(
            value: -1,
            child: Text(s.spendingNoneOption),
          ),
        for (var i = 0; i < headers.length; i++)
          PopupMenuItem<int>(
            value: i,
            child: Text(headers[i]),
          ),
      ],
      child: Container(
        constraints: const BoxConstraints(minWidth: 140, maxWidth: 220),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
          border: Border.all(
            color: c.border,
            width: MetroTokens.borderWidthThin,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: c.inkMuted,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    selectedText,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: c.ink,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.arrow_drop_down, size: 18, color: c.ink),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({
    required this.label,
    required this.value,
    required this.bg,
    required this.fg,
  });

  final String label;
  final String value;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 150),
      child: PosterCard(
        color: bg,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shadowOffset: MetroTokens.shadowOffsetSm,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({
    required this.item,
    required this.onTap,
  });

  final CategorizedTransaction item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final tx = item.transaction;

    return Material(
      color: c.surfaceAlt.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
        side: BorderSide(
          color: c.border.withValues(alpha: 0.35),
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      tx.merchantHint ?? tx.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${tx.isDebit ? '−' : '+'}${formatInr(tx.amount.round())}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                          fontWeight: FontWeight.w800,
                          color: tx.isDebit ? c.ink : c.savings,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    _formatShortDate(tx.date),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: c.inkMuted,
                        ),
                  ),
                  PosterTag(
                    label: s.categoryLabel(item.category),
                    backgroundColor: c.surface,
                    textColor: c.ink,
                  ),
                  PosterTag(
                    label: s.bucketLabel(item.bucket),
                    backgroundColor: c.surfaceAlt,
                    textColor: c.inkMuted,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatShortDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]}';
}
