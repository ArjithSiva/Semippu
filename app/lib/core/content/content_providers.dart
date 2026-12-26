import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/locale/locale_controller.dart';
import 'content_models.dart';
import 'content_repository.dart';

const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  final base = _apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
  return ContentRepository(
    remoteBaseUrl: base.isEmpty ? null : '$base/content',
  );
});

/// Riverpod 3.x [AsyncNotifier] serving bundled content for the active locale.
class ContentBundleNotifier extends AsyncNotifier<ContentBundle> {
  @override
  Future<ContentBundle> build() async {
    final locale = ref.watch(localeProvider).languageCode;
    final repo = ref.read(contentRepositoryProvider);
    return repo.loadBundledOrCached(locale: locale);
  }

  Future<void> refresh() async {
    final current = state.asData?.value;
    if (current == null) return;
    final locale = ref.read(localeProvider).languageCode;
    final repo = ref.read(contentRepositoryProvider);
    final updated = await repo.tryRefreshFromRemote(
      current: current,
      locale: locale,
    );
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
