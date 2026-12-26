import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/locale/app_strings.dart';
import '../../app/theme/metro_tokens.dart';
import '../../core/content/content_models.dart';
import '../../core/content/content_providers.dart';
import '../../shared/widgets/poster_card.dart';

enum _TopicFilter { all, budgeting, scamDefense }

class LessonsScreen extends ConsumerStatefulWidget {
  const LessonsScreen({super.key});

  @override
  ConsumerState<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends ConsumerState<LessonsScreen> {
  _TopicFilter _filter = _TopicFilter.all;
  bool _pinCheckIsReceiving = true;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final bundleAsync = ref.watch(contentBundleProvider);

    return bundleAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: PosterCard(child: Text('Loading lessons...')),
        ),
      ),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: PosterCard(
            color: c.alertBg,
            child: Text(
              'Could not load bundled lessons: $err',
              style: TextStyle(color: c.alertText, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
      data: (bundle) {
        final filtered = bundle.lessons.where((lesson) {
          return switch (_filter) {
            _TopicFilter.all => true,
            _TopicFilter.budgeting => lesson.topic == LessonTopic.budgeting,
            _TopicFilter.scamDefense => lesson.topic == LessonTopic.scamDefense,
          };
        }).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PosterTag(
                    label:
                        'VERSIONED JSON · V${bundle.lessonsVersion} · ${bundle.source.name.toUpperCase()}',
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.of(context).lessonsHeading,
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Short, offline-first guides built for students and first earners. Zero investment advice.',
                    style: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.copyWith(color: c.inkMuted),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterChip(
                        label: 'All (${bundle.lessons.length})',
                        selected: _filter == _TopicFilter.all,
                        onTap: () =>
                            setState(() => _filter = _TopicFilter.all),
                      ),
                      _FilterChip(
                        label: 'Budgeting',
                        selected: _filter == _TopicFilter.budgeting,
                        onTap: () =>
                            setState(() => _filter = _TopicFilter.budgeting),
                      ),
                      _FilterChip(
                        label: 'Scam Defense',
                        selected: _filter == _TopicFilter.scamDefense,
                        onTap: () =>
                            setState(() => _filter = _TopicFilter.scamDefense),
                      ),
                    ],
                  ),
                  if (_filter != _TopicFilter.budgeting) ...[
                    const SizedBox(height: 16),
                    _UpiPinSanityCard(
                      isReceiving: _pinCheckIsReceiving,
                      onChanged: (v) =>
                          setState(() => _pinCheckIsReceiving = v),
                    ),
                  ],
                  const SizedBox(height: 16),
                  for (var i = 0; i < filtered.length; i++) ...[
                    _LessonCard(
                      index: i + 1,
                      lesson: filtered[i],
                      onTap: () => _showLessonSheet(context, filtered[i]),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showLessonSheet(BuildContext context, LessonItem lesson) {
    final c = context.metro;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(MetroTokens.radiusMd),
        ),
        side: BorderSide(color: c.border, width: MetroTokens.borderWidth),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    PosterTag(
                      label: lesson.topic.label.toUpperCase(),
                      backgroundColor: lesson.topic == LessonTopic.scamDefense
                          ? c.alert
                          : c.primary,
                      textColor: lesson.topic == LessonTopic.scamDefense
                          ? c.onAlert
                          : c.onPrimary,
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Close lesson',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: Icon(Icons.close, color: c.ink),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  lesson.title,
                  style: Theme.of(sheetContext).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  lesson.summary,
                  style: Theme.of(sheetContext)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: c.inkMuted),
                ),
                const SizedBox(height: 14),
                Text(
                  'Do this',
                  style: Theme.of(sheetContext)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: c.savings),
                ),
                const SizedBox(height: 6),
                for (final d in lesson.dos)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('• $d'),
                  ),
                const SizedBox(height: 10),
                Text(
                  'Avoid this',
                  style: Theme.of(sheetContext)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: c.alertText),
                ),
                const SizedBox(height: 6),
                for (final d in lesson.donts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('• $d'),
                  ),
                const SizedBox(height: 12),
                PosterCard(
                  color: c.highlight,
                  shadowOffset: MetroTokens.shadowOffsetSm,
                  child: Text(
                    'Key rule: ${lesson.takeaway}',
                    style: Theme.of(sheetContext)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: c.onHighlight),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: c.highlight,
      labelStyle: TextStyle(
        fontFamily: MetroTokens.bodyFont,
        fontWeight: FontWeight.w700,
        color: selected ? c.onHighlight : c.ink,
      ),
      side: BorderSide(color: c.border, width: MetroTokens.borderWidthThin),
    );
  }
}

class _UpiPinSanityCard extends StatelessWidget {
  const _UpiPinSanityCard({
    required this.isReceiving,
    required this.onChanged,
  });

  final bool isReceiving;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    return PosterCard(
      color: isReceiving ? c.alertBg : c.surfaceAlt,
      shadowOffset: MetroTokens.shadowOffsetSm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PosterTag(
            label: 'UPI PIN SANITY CHECK',
            backgroundColor: c.alert,
            textColor: c.onAlert,
          ),
          const SizedBox(height: 10),
          Text(
            'Pay vs. Receive — quick rule',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FilterChip(
                label: 'Receiving money',
                selected: isReceiving,
                onTap: () => onChanged(true),
              ),
              _FilterChip(
                label: 'Sending money',
                selected: !isReceiving,
                onTap: () => onChanged(false),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isReceiving
                ? 'STOP: Receiving money NEVER requires scanning a QR code or entering your UPI PIN. If a caller asks for your PIN to "receive" a refund or deposit, money will leave your account.'
                : 'Entering your UPI PIN or scanning a QR code ONLY sends money OUT of your bank account. Always verify the receiver name and amount first.',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: isReceiving ? c.alertText : c.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.index,
    required this.lesson,
    required this.onTap,
  });

  final int index;
  final LessonItem lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.metro;
    final isScam = lesson.topic == LessonTopic.scamDefense;
    return PosterCard(
      padding: EdgeInsets.zero,
      shadowOffset: MetroTokens.shadowOffsetSm,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PosterTag(
                    label: '#$index · ${lesson.topic.label.toUpperCase()}',
                    backgroundColor: isScam ? c.alert : c.primary,
                    textColor: isScam ? c.onAlert : c.onPrimary,
                  ),
                  Text(
                    '${lesson.readMinutes} min read',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.inkMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                lesson.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                lesson.summary,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: c.inkMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
