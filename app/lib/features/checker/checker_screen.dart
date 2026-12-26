import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/poster_card.dart';
import 'red_flag_checklist_card.dart';

class CheckerScreen extends StatelessWidget {
  const CheckerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PosterCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PosterTag(label: 'PHASE 3 AI CHECKER SHELL'),
                    const SizedBox(height: 10),
                    Text(
                      'Check a Message',
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'In Phase 3 this screen will mask sensitive digits client-side, run deterministic '
                      'Dart URL/look-alike/shortened-link checks, and call the Cloudflare Worker Groq ZDR proxy '
                      'when online consent is ON. Use the 6-tap offline checklist below right now.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: c.onSurface.withValues(alpha: 0.78)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const RedFlagChecklistCard(),
            ],
          ),
        ),
      ),
    );
  }
}
