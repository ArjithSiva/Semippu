import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'content_models.dart';
import 'content_repository.dart';

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ContentRepository(),
);

/// Riverpod 3.x [AsyncNotifier] serving bundled content immediately on first run.
class ContentBundleNotifier extends AsyncNotifier<ContentBundle> {
  @override
  Future<ContentBundle> build() async {
    final repo = ref.read(contentRepositoryProvider);
    final initial = await repo.loadBundledOrCached();
    return initial;
  }

  Future<void> refresh() async {
    final current = state.asData?.value;
    if (current == null) return;
    final repo = ref.read(contentRepositoryProvider);
    final updated = await repo.tryRefreshFromRemote(current: current);
    if (!ref.mounted) return;
    if (updated != null) {
      state = AsyncData(updated);
    }
  }
}

final contentBundleProvider =
    AsyncNotifierProvider<ContentBundleNotifier, ContentBundle>(
      ContentBundleNotifier.new,
    );
