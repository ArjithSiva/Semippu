import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import '../../core/budget/budget_math.dart';
import '../../core/budget/budget_models.dart';
import '../../shared/widgets/poster_card.dart';
import 'budget_bar_painter.dart';
import 'budget_controller.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  int _selectedTool = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final s = AppStrings.of(context);
    final state = ref.watch(budgetProvider);
    final notifier = ref.read(budgetProvider.notifier);
    final alloc = state.allocation;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header + Reset
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PosterTag(label: s.budgetBadge),
                      const SizedBox(height: 8),
                      Text(
                        s.budgetHeading,
                        style: Theme.of(context).textTheme.displaySmall,
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: notifier.reset,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: Text(s.resetLabel),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Safe to spend today hero card
              PosterCard(
                color: alloc.shortfall > 0 ? c.alertBg : c.highlight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.safeToSpendLabel,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: alloc.shortfall > 0
                            ? c.alertText
                            : c.onHighlight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alloc.shortfall > 0
                          ? '₹0 / day'
                          : '${formatInr(alloc.safeToSpendPerDay)} / day',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: alloc.shortfall > 0
                            ? c.alertText
                            : c.onHighlight,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alloc.shortfall > 0
                          ? 'Fixed bills exceed income by ${formatInr(alloc.shortfall)}.'
                          : '${formatInr(alloc.remainingAfterBills)} remaining after fixed bills ÷ ${alloc.daysLeftInMonth} days left in month.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: alloc.shortfall > 0
                            ? c.alertText
                            : c.onHighlight,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Entry card to dedicated /spending CSV analyzer (Option A)
              PosterCard(
                color: c.surfaceAlt,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.spendingEntryTitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.spendingEntrySub,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: c.inkMuted,
                        height: s.isTamil ? 1.5 : 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => context.push('/spending'),
                      icon: const Icon(Icons.analytics_outlined, size: 18),
                      label: Text(s.spendingEntryButton),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Income & fixed bills input
              PosterCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.monthlyIncomeSection,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: 240,
                          child: _IntInputField(
                            key: ValueKey('income-${state.income == 12000}'),
                            label: 'Monthly income / stipend (₹)',
                            initialValue: state.income,
                            onChanged: notifier.setIncome,
                          ),
                        ),
                        SizedBox(
                          width: 240,
                          child: _IntInputField(
                            key: ValueKey('bills-${state.fixedBills == 4500}'),
                            label: 'Fixed bills already due (₹)',
                            initialValue: state.fixedBills,
                            onChanged: notifier.setFixedBills,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Presets + CustomPainter allocation bar
              PosterCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.splitPresetLabel,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final preset in BudgetPreset.values)
                          ChoiceChip(
                            label: Text(preset.label),
                            selected: state.preset == preset,
                            onSelected: (_) => notifier.setPreset(preset),
                            selectedColor: c.highlight,
                            labelStyle: TextStyle(
                              fontFamily: MetroTokens.bodyFont,
                              fontWeight: FontWeight.w700,
                              color: state.preset == preset
                                  ? c.onHighlight
                                  : c.ink,
                            ),
                            side: BorderSide(
                              color: c.border,
                              width: MetroTokens.borderWidthThin,
                            ),
                          ),
                      ],
                    ),
                    if (state.preset == BudgetPreset.custom) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          SizedBox(
                            width: 110,
                            child: _IntInputField(
                              label: 'Needs %',
                              initialValue: state.customNeedsPct,
                              onChanged: (v) =>
                                  notifier.setCustomPercentages(needs: v),
                            ),
                          ),
                          SizedBox(
                            width: 110,
                            child: _IntInputField(
                              label: 'Wants %',
                              initialValue: state.customWantsPct,
                              onChanged: (v) =>
                                  notifier.setCustomPercentages(wants: v),
                            ),
                          ),
                          SizedBox(
                            width: 110,
                            child: _IntInputField(
                              label: 'Savings %',
                              initialValue: state.customSavingsPct,
                              onChanged: (v) =>
                                  notifier.setCustomPercentages(savings: v),
                            ),
                          ),
                        ],
                      ),
                      if (!alloc.isPercentageValid) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Percentages total ${alloc.percentageSum}%. Adjust so they equal exactly 100%.',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: c.alertText,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 16),
                    MetroBudgetBar(
                      needsPct: alloc.needsPct,
                      wantsPct: alloc.wantsPct,
                      savingsPct: alloc.savingsPct,
                      isValid: alloc.isPercentageValid,
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _BucketStat(
                          color: c.primary,
                          onColor: c.onPrimary,
                          label: 'Needs (${alloc.needsPct}%)',
                          amount: formatInr(alloc.needsAmount),
                        ),
                        _BucketStat(
                          color: c.highlight,
                          onColor: c.onHighlight,
                          label: 'Wants (${alloc.wantsPct}%)',
                          amount: formatInr(alloc.wantsAmount),
                        ),
                        _BucketStat(
                          color: c.savings,
                          onColor: c.onSavings,
                          label: 'Savings (${alloc.savingsPct}%)',
                          amount: formatInr(alloc.savingsAmount),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Editable student-friendly line items
              PosterCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.lineItemsHeading,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Optional scratchpad — stays strictly in memory until Reset.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: c.inkMuted),
                    ),
                    const SizedBox(height: 12),
                    for (final item in state.lineItems)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.label,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Text(
                                    item.bucket.name.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: c.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 116,
                              child: _IntInputField(
                                label: '₹',
                                initialValue: item.amount,
                                onChanged: (v) =>
                                    notifier.updateLineItem(item.id, v),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Compact student/first-earner tools switcher
              PosterCard(
                color: c.surfaceAlt,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PosterTag(label: s.toolsBadge),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < s.toolTitles.length; i++)
                          ChoiceChip(
                            label: Text(s.toolTitles[i]),
                            selected: _selectedTool == i,
                            onSelected: (_) =>
                                setState(() => _selectedTool = i),
                            selectedColor: c.primary,
                            labelStyle: TextStyle(
                              fontFamily: MetroTokens.bodyFont,
                              fontWeight: FontWeight.w700,
                              color: _selectedTool == i
                                  ? c.onPrimary
                                  : c.ink,
                            ),
                            side: BorderSide(
                              color: c.border,
                              width: MetroTokens.borderWidthThin,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    switch (_selectedTool) {
                      0 => _ImpulseTool(state: state, notifier: notifier),
                      1 => _EmiTool(state: state, notifier: notifier),
                      2 => _SinkingFundTool(state: state, notifier: notifier),
                      _ => _EmergencyBufferTool(
                        state: state,
                        notifier: notifier,
                      ),
                    },
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImpulseTool extends StatelessWidget {
  const _ImpulseTool({required this.state, required this.notifier});

  final BudgetState state;
  final BudgetNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final res = state.impulseResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 170,
              child: _IntInputField(
                label: 'Item price (₹)',
                initialValue: state.impulsePrice,
                onChanged: (v) => notifier.setImpulse(price: v),
              ),
            ),
            SizedBox(
              width: 170,
              child: _IntInputField(
                label: 'Hourly rate (₹/hr)',
                initialValue: state.hourlyRate.round(),
                onChanged: (v) => notifier.setImpulse(hourlyRate: v.toDouble()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        PosterCard(
          shadowOffset: MetroTokens.shadowOffsetSm,
          child: Text(
            'Work time: ${res.hoursOfWork == null ? 'Enter hourly rate > 0' : '${res.hoursOfWork!.toStringAsFixed(1)} hours'}\n'
            'Share of Wants budget: ${res.percentOfWants == null ? 'Needs valid Wants budget' : '${res.percentOfWants!.toStringAsFixed(1)}%'}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}

class _EmiTool extends StatelessWidget {
  const _EmiTool({required this.state, required this.notifier});

  final BudgetState state;
  final BudgetNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final res = state.emiResult;
    final c = context.metro;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: 150,
              child: _IntInputField(
                label: 'Sticker price (₹)',
                initialValue: state.emiStickerPrice,
                onChanged: (v) => notifier.setEmi(sticker: v),
              ),
            ),
            SizedBox(
              width: 150,
              child: _IntInputField(
                label: 'Monthly EMI (₹)',
                initialValue: state.emiMonthlyAmount,
                onChanged: (v) => notifier.setEmi(emi: v),
              ),
            ),
            SizedBox(
              width: 120,
              child: _IntInputField(
                label: 'Months',
                initialValue: state.emiMonths,
                onChanged: (v) => notifier.setEmi(months: v),
              ),
            ),
            SizedBox(
              width: 150,
              child: _IntInputField(
                label: 'Fee / GST (₹)',
                initialValue: state.emiProcessingFee,
                onChanged: (v) => notifier.setEmi(fee: v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        PosterCard(
          color: res.isValid ? c.surface : c.alertBg,
          shadowOffset: MetroTokens.shadowOffsetSm,
          child: Text(
            !res.isValid
                ? 'Enter at least 1 month to calculate true cost.'
                : 'Total paid: ${formatInr(res.totalPaid)}\n'
                      'Extra cost vs sticker: ${formatInr(res.extraCost)}\n'
                      'Take-home locked: ${res.percentOfIncomeLocked == null ? 'N/A (income 0)' : '${res.percentOfIncomeLocked!.toStringAsFixed(1)}% / month'}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}

class _SinkingFundTool extends StatelessWidget {
  const _SinkingFundTool({required this.state, required this.notifier});

  final BudgetState state;
  final BudgetNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final res = state.sinkingResult;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 180,
              child: _IntInputField(
                label: 'Annual / goal cost (₹)',
                initialValue: state.sinkingTarget,
                onChanged: (v) => notifier.setSinkingFund(target: v),
              ),
            ),
            SizedBox(
              width: 140,
              child: _IntInputField(
                label: 'Months away',
                initialValue: state.sinkingMonths,
                onChanged: (v) => notifier.setSinkingFund(months: v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        PosterCard(
          shadowOffset: MetroTokens.shadowOffsetSm,
          child: Text(
            res.isValid
                ? 'Set aside ${formatInr(res.monthlySetAside!)} / month to reach ${formatInr(res.targetAmount)}.'
                : 'Enter at least 1 month away.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}

class _EmergencyBufferTool extends StatelessWidget {
  const _EmergencyBufferTool({required this.state, required this.notifier});

  final BudgetState state;
  final BudgetNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final res = state.bufferResult;
    final c = context.metro;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in [3, 6])
              ChoiceChip(
                label: Text('$m months (Needs only)'),
                selected: state.bufferMonths == m,
                onSelected: (_) => notifier.setBufferMonths(m),
                selectedColor: c.highlight,
                side: BorderSide(
                  color: c.border,
                  width: MetroTokens.borderWidthThin,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        PosterCard(
          shadowOffset: MetroTokens.shadowOffsetSm,
          child: Text(
            'Target buffer: ${formatInr(res.targetAmount)} (${res.targetMonths} × ${formatInr(res.monthlyNeeds)} Needs)\n'
            'At current savings (${formatInr(res.monthlySavings)}/mo): '
            '${res.monthsToReach == null ? 'Set a positive savings amount to estimate timeline.' : '${res.monthsToReach} months'}\n'
            'Pure arithmetic only — no investment product advice.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}

class _BucketStat extends StatelessWidget {
  const _BucketStat({
    required this.color,
    required this.onColor,
    required this.label,
    required this.amount,
  });

  final Color color;
  final Color onColor;
  final String label;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
        border: Border.all(color: c.border, width: MetroTokens.borderWidthThin),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: onColor,
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontFamily: MetroTokens.displayFont,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: onColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _IntInputField extends StatelessWidget {
  const _IntInputField({
    super.key,
    required this.label,
    required this.initialValue,
    required this.onChanged,
  });

  final String label;
  final int initialValue;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    return TextFormField(
      initialValue: initialValue.toString(),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: c.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
          borderSide: BorderSide(
            color: c.border,
            width: MetroTokens.borderWidthThin,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MetroTokens.radiusSm),
          borderSide: BorderSide(
            color: c.border,
            width: MetroTokens.borderWidthThin,
          ),
        ),
      ),
      onChanged: (raw) {
        final parsed = int.tryParse(raw.trim());
        onChanged(parsed ?? 0);
      },
    );
  }
}
