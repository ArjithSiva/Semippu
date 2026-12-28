import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _localePrefKey = 'semippu_locale_code';

/// Stores ONLY the user's chosen language code ('en' or 'ta') in [SharedPreferences].
class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    _hydrate();
    return const Locale('en');
  }

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_localePrefKey);
      if (!ref.mounted) return;
      if (saved == 'ta') {
        state = const Locale('ta');
      }
    } catch (_) {
      // Safe fallback to default English locale if local storage is unavailable.
    }
  }

  Future<void> setLocaleCode(String code) async {
    final next = code == 'ta' ? const Locale('ta') : const Locale('en');
    state = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localePrefKey, next.languageCode);
    } catch (_) {
      // Ignore persistence failures; in-memory locale stays active.
    }
  }

  Future<void> toggle() =>
      setLocaleCode(state.languageCode == 'ta' ? 'en' : 'ta');
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);
