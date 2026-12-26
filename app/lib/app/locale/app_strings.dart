import 'package:material_ui/material_ui.dart';

/// Concise English (`en`) and natural Tamil (`ta`) UI copy across all screens.
/// Preserves zero-"safe" and zero-investment-advice guardrails in both languages.
@immutable
class AppStrings {
  const AppStrings._(this.isTamil);
  final bool isTamil;

  static AppStrings of(BuildContext context) =>
      AppStrings._(Localizations.localeOf(context).languageCode == 'ta');

  // Shell & nav
  String get appTitle => isTamil ? 'சேமிப்பு' : 'Semippu';
  String get navHome => isTamil ? 'முகப்பு' : 'Home';
  String get navBudget => isTamil ? 'பட்ஜெட்' : 'Budget';
  String get navLessons => isTamil ? 'பாடங்கள்' : 'Lessons';
  String get navPractice => isTamil ? 'பயிற்சி' : 'Practice';
  String get navCheck => isTamil ? 'சரிபார்' : 'Check';
  String get langToggleLabel => isTamil ? 'EN' : 'த';
  String get langToggleTooltip =>
      isTamil ? 'Switch to English' : 'தமிழுக்கு மாற்று';
  String get resetLabel => isTamil ? 'மீட்டமை' : 'Reset';
  String get clearLabel => isTamil ? 'அழி' : 'Clear';

  // Home
  String get homeHeroTitle => isTamil
      ? 'ஒவ்வொரு ரூபாயையும் திட்டமிடுங்கள். மோசடியை முன்கூட்டியே அறியுங்கள்.'
      : 'Plan every rupee. Spot traps first.';
  String get homeHeroSub => isTamil
      ? 'கணக்கு இல்லை, தரவுத்தளம் இல்லை. கணக்கீடும் இணைப்பு சோதனையும் Dart குறியீட்டில் மட்டுமே.'
      : 'No accounts, no cloud database. Pure Dart math & link checks.';

  // Budget & 4 calculators
  String get budgetBadge =>
      isTamil ? 'DART கணக்கீடு · சேமிப்பு இல்லை' : 'PURE DART MATH · NO CLOUD DB';
  String get budgetHeading =>
      isTamil ? 'பட்ஜெட் & பணக் கருவிகள்' : 'Budget & Money Tools';
  String get safeToSpendLabel =>
      isTamil ? 'இன்று செலவிடக் கூடிய தொகை' : 'Safe to spend today';
  String get monthlyIncomeSection =>
      isTamil ? 'மாத வருமானம் & நிலையான பில்கள்' : 'Monthly Take-Home & Fixed Bills';
  String get splitPresetLabel => isTamil ? 'பிரிவு முறை' : 'Split Preset';
  String get lineItemsHeading =>
      isTamil ? 'மாணவர் செலவுப் பட்டியல்' : 'Student-Friendly Line Items';
  String get toolsBadge =>
      isTamil ? 'சிறு பணக் கருவிகள் · ஆலோசனை இல்லை' : 'COMPACT MONEY TOOLS · NO ADVICE';
  List<String> get toolTitles => isTamil
      ? ['திடீர் செலவு', 'EMI உண்மை விலை', 'வருடாந்திர நிதி', 'அவசர நிதி']
      : ['Impulse Check', 'EMI True Cost', 'Sinking Fund', 'Emergency Buffer'];

  // Lessons
  String get lessonsHeading =>
      isTamil ? '10 பணம் & மோசடிப் பாடங்கள்' : '10 Money & Scam Lessons';

  // Practice
  String get practiceBanner => isTamil
      ? 'பயிற்சி முறை · போலி உரையாடல் · இணைப்புகள் செயல்படா'
      : 'PRACTICE MODE · FAKE CHAT · LINKS DISABLED';
  String get practiceQuestion => isTamil
      ? 'இந்தச் செய்தியுடன் நீங்கள் என்ன செய்வீர்கள்?'
      : 'What would you do with this message?';
  String get previousLabel => isTamil ? 'முந்தையது' : 'Previous';
  String get nextLabel => isTamil ? 'அடுத்து' : 'Next';
  String get viewScoreLabel => isTamil ? 'மதிப்பெண்' : 'View Score';
  String get seeScoreLabel => isTamil ? 'மதிப்பெண் பார்' : 'See Score';
  String get takeawayPrefix => isTamil ? 'முக்கியக் குறிப்பு:' : 'Takeaway:';

  // Score
  String get scoreTitle => isTamil ? 'பயிற்சி மதிப்பெண்' : 'Practice Score';
  String get scoreNoSafeNote => isTamil
      ? 'நினைவில் கொள்ளுங்கள்: சேமிப்பு எந்தச் செய்தியையும் "பாதுகாப்பானது" எனக் கூறாது. தனியாகச் சரிபாருங்கள்.'
      : 'Remember: Semippu never labels any message "safe". Always verify independently.';
  String get practiceAgainLabel => isTamil ? 'மீண்டும் பயிற்சி' : 'Practice Again';
  String get reviewLessonsLabel => isTamil ? 'பாடங்களைப் பார்' : 'Review Lessons';

  // Checker & 6-tap checklist
  String get checkerHeading =>
      isTamil ? 'செய்தியைச் சரிபார்' : 'Check a Message';
  String get checkerHint => isTamil
      ? 'SMS, WhatsApp அல்லது மின்னஞ்சல் செய்தியை ஒட்டவும் (சேமிக்கப்படாது)...'
      : 'Paste SMS, WhatsApp, or email text here (never stored)...';
  String get checkerAction => isTamil ? 'சரிபார்' : 'Check Message';
  String get checkerChecking => isTamil ? 'சரிபார்க்கிறது...' : 'Checking...';
  String get neverSafeBadge =>
      isTamil ? '"பாதுகாப்பானது" எனக் கூறாது' : 'NEVER LABELS "SAFE"';
  String get offlineBadge =>
      isTamil ? 'ஆஃப்லைன் · AI பகுப்பாய்வு இல்லை' : 'OFFLINE-ONLY · AI TEXT OFF';
  String get aiConsentBadge =>
      isTamil ? 'AI அனுமதி ON · GROQ ZDR' : 'AI CONSENT ON · GROQ ZDR';
  String get sixTapBadge =>
      isTamil ? '6-தொடு ஆஃப்லைன் சோதனை' : '6-TAP OFFLINE CHECK';
  String get sixTapHeading =>
      isTamil ? 'விரைவு எச்சரிக்கைப் பட்டியல்' : 'Quick Red-Flag Checklist';
  String get sixTapSub => isTamil
      ? '100% ஆஃப்லைன். எதுவும் சேமிக்கவோ அனுப்பவோ படாது.'
      : 'Works 100% offline. Nothing is saved or sent anywhere.';

  // Help & Help Sheet
  String get helpTitle =>
      isTamil ? 'உதவி & முதல் 60 நிமிடங்கள்' : 'Help & First 60 Minutes';
  String get helpHeading =>
      isTamil ? 'மோசடி நடந்தால் முதல் 60 நிமிடங்கள்' : 'First 60 Minutes If Scammed';
  String get helpUrgentBadge =>
      isTamil ? 'உடனடி உதவி' : 'URGENT HELP';
  String get helpLostMoney => isTamil
      ? 'பணம் இழந்தீர்களா அல்லது OTP பகிர்ந்தீர்களா?'
      : 'Lost money or shared an OTP?';
  String get helpReportLead => isTamil
      ? 'இந்தியாவின் அதிகாரப்பூர்வ சைபர் புகார் வழிகளில் உடனடியாகத் தெரிவிக்கவும்:'
      : 'Report immediately through India’s official cybercrime channels:';
  String get helpHelplineLabel =>
      isTamil ? 'தேசிய சைபர் கிரைம் உதவி எண்' : 'National Cyber Crime Helpline';
  String get helpPortalLabel =>
      isTamil ? 'அதிகாரப்பூர்வ புகார் தளம்' : 'Official Reporting Portal';
}
