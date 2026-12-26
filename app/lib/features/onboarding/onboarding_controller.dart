import 'package:flutter_riverpod/flutter_riverpod.dart';

enum UserRole {
  student('Student / College'),
  firstEarner('First Earner');

  const UserRole(this.label);
  final String label;
}

class OnboardingState {
  const OnboardingState({
    this.completed = false,
    this.role = UserRole.student,
    this.onlineAiConsent = false,
    this.currencyCode = 'INR',
    this.preferredLocaleCode = 'en',
  });

  final bool completed;
  final UserRole role;
  final bool onlineAiConsent;
  final String currencyCode;
  final String preferredLocaleCode;

  OnboardingState copyWith({
    bool? completed,
    UserRole? role,
    bool? onlineAiConsent,
    String? currencyCode,
    String? preferredLocaleCode,
  }) {
    return OnboardingState(
      completed: completed ?? this.completed,
      role: role ?? this.role,
      onlineAiConsent: onlineAiConsent ?? this.onlineAiConsent,
      currencyCode: currencyCode ?? this.currencyCode,
      preferredLocaleCode: preferredLocaleCode ?? this.preferredLocaleCode,
    );
  }
}

/// Stateless in-memory onboarding state (no cloud DB, no account).
class OnboardingNotifier extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  void setRole(UserRole role) => state = state.copyWith(role: role);

  void setOnlineAiConsent(bool value) =>
      state = state.copyWith(onlineAiConsent: value);

  void setLocale(String localeCode) =>
      state = state.copyWith(preferredLocaleCode: localeCode);

  void complete() => state = state.copyWith(completed: true);
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, OnboardingState>(
      OnboardingNotifier.new,
    );
