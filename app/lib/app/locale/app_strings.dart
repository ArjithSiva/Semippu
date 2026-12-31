import 'package:material_ui/material_ui.dart';

import '../../core/spending/categorizer.dart';
import '../../core/spending/spending_analytics.dart';
import '../../core/spending/spending_models.dart';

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
      ? 'கணக்கு இல்லை, தரவுத்தளம் இல்லை. கணக்கீடும் இணைப்பு சோதனையும் சாதனத்திலேயே நடக்கும்.'
      : 'No accounts, no cloud database. On-device math & link checks.';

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

  // Spending analysis (Option A: /spending)
  String get spendingEntryTitle =>
      isTamil ? 'செலவுகளைப் பகுப்பாய்வு செய் (CSV)' : 'Analyze Spending (CSV)';
  String get spendingEntrySub => isTamil
      ? 'வங்கி CSV கோப்பை சாதனத்திலேயே பாருங்கள். பதிவேற்றம் இல்லை, AI இல்லை.'
      : 'Inspect a bank CSV strictly on-device. No upload, no AI on transactions.';
  String get spendingEntryButton =>
      isTamil ? 'செலவுத் திரைக்குச் செல்' : 'Open Spending';

  String get spendingBadge => isTamil
      ? '100% சாதனத்திலேயே · பதிவேற்றம் இல்லை · AI இல்லை'
      : '100% ON-DEVICE · NO UPLOAD · NO AI ON TRANSACTIONS';
  String get spendingHeading =>
      isTamil ? 'எங்கே பணம் போகிறது?' : 'Where Money Goes';
  String get spendingRememberTitle =>
      isTamil ? 'இந்தச் சாதனத்தில் நினைவில் வை' : 'Remember on this device';
  String get spendingRememberSub => isTamil
      ? 'ஆஃப்லைன் default: நினைவகத்தில் மட்டுமே. இயக்கினால் சுருக்கமான தரவு மட்டுமே உள்ளூர் சேமிப்பில் இருக்கும் (CSV கோப்பு இல்லை).'
      : 'OFF by default (in-memory only). Turning ON saves compact structured JSON locally — never raw CSV bytes.';
  String get spendingDeleteAll =>
      isTamil ? 'அனைத்துத் தரவையும் அழி' : 'Delete all data';
  String get spendingDeleteConfirmTitle =>
      isTamil ? 'அனைத்து செலவுத் தரவையும் அழிக்கவா?' : 'Delete all spending data?';
  String get spendingDeleteConfirmBody => isTamil
      ? 'இறக்குமதி செய்த பரிவர்த்தனைகள், வகை மாற்றங்கள், வணிகர் விதிகள் மற்றும் உள்ளூர் சேமிப்பு உடனே அழிக்கப்படும்.'
      : 'This immediately wipes imported transactions, overrides, merchant rules, and local storage.';
  String get spendingDeleteSuccess =>
      isTamil ? 'அனைத்து செலவுத் தரவும் அழிக்கப்பட்டது.' : 'All spending data deleted.';
  String get cancelLabel => isTamil ? 'ரத்து' : 'Cancel';
  String get confirmLabel => isTamil ? 'உறுதிப்படுத்து' : 'Confirm';
  String get closeLabel => isTamil ? 'மூடு' : 'Close';
  String get applyLabel => isTamil ? 'பயன்படுத்து' : 'Apply';

  String get spendingImportHeading =>
      isTamil ? 'வங்கி CSV கோப்பைத் தேர்ந்தெடு' : 'Import a Bank CSV';
  String get spendingImportSub => isTamil
      ? 'SBI, HDFC, ICICI, Axis, Indian Bank / Canara CSV வடிவங்கள் ஆதரிக்கப்படுகின்றன. புதிய கோப்பு பழையதை மாற்றும்.'
      : 'Supports SBI, HDFC, ICICI, Axis, Indian Bank / Canara CSV layouts. Importing replaces the current dataset.';
  String get spendingChooseCsv =>
      isTamil ? 'CSV கோப்பைத் தேர்ந்தெடு' : 'Choose CSV file';
  String get spendingTrySample =>
      isTamil ? 'மாதிரி அறிக்கையை முயல்' : 'Try sample statement';
  String get spendingReplaceCsv =>
      isTamil ? 'புதிய CSV மாற்று' : 'Replace CSV';

  String get spendingPreviewBadge =>
      isTamil ? 'இறக்குமதி முன் முன்னோட்டம்' : 'PREVIEW BEFORE IMPORT';
  String get spendingPreviewHeading =>
      isTamil ? 'நெடுவரிசைகளைச் சரிபார்க்கவும்' : 'Map Columns & Preview';
  String get spendingConfirmImport =>
      isTamil ? 'இறக்குமதியை உறுதிப்படுத்து' : 'Confirm Import';
  String get spendingDateColLabel => isTamil ? 'தேதி' : 'Date';
  String get spendingDescColLabel => isTamil ? 'விவரம்' : 'Description';
  String get spendingDebitColLabel => isTamil ? 'செலவு (Debit)' : 'Debit';
  String get spendingCreditColLabel => isTamil ? 'வரவு (Credit)' : 'Credit';
  String get spendingAmountColLabel => isTamil ? 'தொகை (Amount)' : 'Amount';
  String get spendingTypeColLabel => isTamil ? 'வகை (Dr/Cr)' : 'Type (Dr/Cr)';
  String get spendingNoneOption => isTamil ? '— இல்லை —' : '— None —';
  String spendingSkippedNote(int count) => isTamil
      ? '$count தலைப்பு/சுருக்க/முழுமையற்ற வரிசைகள் தவிர்க்கப்பட்டன.'
      : '$count preamble, summary, or incomplete row(s) skipped.';

  String get spendingSummarySpending => isTamil ? 'மொத்த செலவு' : 'Total spending';
  String get spendingSummaryCredits => isTamil ? 'வரவுகள்' : 'Total credits';
  String get spendingSummarySavings => isTamil ? 'சேமிப்பு வெளியேற்றம்' : 'Savings outflow';
  String get spendingSummaryNet => isTamil ? 'நிகர பணப்பாய்வு' : 'Net cashflow';
  String spendingExcludedNote(String refunds, String transfers) => isTamil
      ? 'தவிர்க்கப்பட்டவை — பணத் திரும்பல்: $refunds · சுய பரிமாற்றம்: $transfers'
      : 'Excluded — Refunds: $refunds · Self-transfers: $transfers';

  String get spendingPlanHeading =>
      isTamil ? '50/30/20 திட்டத்துடன் ஒப்பீடு' : '50/30/20 Plan vs. Actual';
  String get spendingPlanNoAdvice => isTamil
      ? 'கணக்கீடு மட்டுமே — முதலீட்டு ஆலோசனை அல்ல.'
      : 'Pure comparison math — no investment advice.';
  String get spendingDeficitNote => isTamil
      ? 'குறிப்பு: இந்தக் காலத்தில் செலவு வரவை விட அதிகமாக உள்ளது.'
      : 'Note: Spending exceeds credits for this period.';
  String get spendingPartialMonthNote => isTamil
      ? 'குறிப்பு: வரவுகள் இல்லை (பகுதி மாதம் அல்லது செலவு மட்டும்).'
      : 'Note: No credits found (partial month or debit-only export).';

  String denominatorLabel(PlanDenominatorSource source) {
    switch (source) {
      case PlanDenominatorSource.budgetIncome:
        return isTamil ? 'அடிப்படை: பட்ஜெட் வருமானம்' : 'Basis: Budget income';
      case PlanDenominatorSource.statementIncome:
        return isTamil ? 'அடிப்படை: அறிக்கை வரவுகள்' : 'Basis: Statement income';
      case PlanDenominatorSource.totalSpending:
        return isTamil ? 'அடிப்படை: மொத்த செலவு' : 'Basis: Total spending';
      case PlanDenominatorSource.none:
        return isTamil ? 'அடிப்படை: தரவு இல்லை' : 'Basis: No data';
    }
  }

  String get spendingCategoryHeading =>
      isTamil ? 'வகை வாரியான செலவு' : 'Category Breakdown';
  String get spendingCategoryTapHint => isTamil
      ? 'பட்டியலை வடிகட்ட ஒரு வகையைத் தட்டவும்.'
      : 'Tap a category to filter transactions.';
  String get spendingClearFilter => isTamil ? 'வடிகட்டலை நீக்கு' : 'Clear filter';
  String get spendingTrendHeading =>
      isTamil ? 'மாதாந்திர செலவு போக்கு' : 'Monthly Trend';
  String get spendingLargestHeading =>
      isTamil ? 'பெரிய & வழக்கத்திற்கு மாறான செலவுகள்' : 'Largest & Unusual Payments';
  String get spendingTop5Label => isTamil ? 'பெரிய 5 செலவுகள்' : 'Top 5 debits';
  String get spendingUnusualLabel => isTamil ? 'வழக்கத்திற்கு மாறானவை' : 'Flagged unusual';
  String get spendingNoUnusual => isTamil
      ? 'இடைநிலை விதிகளை விட அதிகமான அசாதாரண செலவுகள் எதுவும் கண்டறியப்படவில்லை.'
      : 'No debits exceeded the 2.5× category or 3× overall median rule.';
  String get spendingTransactionsHeading =>
      isTamil ? 'பரிவர்த்தனைகள்' : 'Transactions';
  String get spendingTxTapHint => isTamil
      ? 'வகையை மாற்ற எந்த வரிசையையும் தட்டவும்.'
      : 'Tap any row to edit its category or bucket.';

  String get spendingEditTitle => isTamil ? 'வகையைத் திருத்து' : 'Edit Category';
  String get spendingCategoryLabel => isTamil ? 'வகை' : 'Category';
  String get spendingBucketLabel => isTamil ? 'பிரிவு' : 'Bucket';
  String spendingApplyMerchantLabel(String merchantKey) => isTamil
      ? 'அனைத்து "$merchantKey" பரிவர்த்தனைகளுக்கும் பொருத்து'
      : 'Apply to all matching "$merchantKey"';
  String get spendingResetOverride =>
      isTamil ? 'இயல்புநிலைக்கு மீட்டமை' : 'Reset override';

  String get spendingEmptyTitle => isTamil
      ? 'இன்னும் அறிக்கை ஏற்றப்படவில்லை'
      : 'No statement loaded yet';
  String get spendingEmptySub => isTamil
      ? 'தொடங்க CSV கோப்பைத் தேர்ந்தெடுக்கவும் அல்லது மாதிரி அறிக்கையை முயலவும்.'
      : 'Choose a CSV file or tap "Try sample statement" to explore safely.';

  String bucketLabel(SpendingBucket bucket) {
    switch (bucket) {
      case SpendingBucket.needs:
        return isTamil ? 'தேவைகள்' : 'Needs';
      case SpendingBucket.wants:
        return isTamil ? 'விருப்பங்கள்' : 'Wants';
      case SpendingBucket.savings:
        return isTamil ? 'சேமிப்பு' : 'Savings';
      case SpendingBucket.income:
        return isTamil ? 'வருமானம்' : 'Income';
      case SpendingBucket.transfer:
        return isTamil ? 'பரிமாற்றம்' : 'Transfer';
    }
  }

  String categoryLabel(SpendingCategory category) {
    switch (category) {
      case SpendingCategory.hostelRent:
        return isTamil ? 'விடுதி / வாடகை' : 'Hostel / Rent';
      case SpendingCategory.messGroceries:
        return isTamil ? 'மெஸ் / மளிகை' : 'Mess / Groceries';
      case SpendingCategory.commute:
        return isTamil ? 'பயணம் / மெட்ரோ / ஆட்டோ' : 'Commute / Transit';
      case SpendingCategory.utilitiesRecharge:
        return isTamil ? 'ரீசார்ஜ் / கட்டணங்கள்' : 'Utilities / Recharge';
      case SpendingCategory.education:
        return isTamil ? 'கல்வி / புத்தகங்கள்' : 'Education / Books';
      case SpendingCategory.healthPharmacy:
        return isTamil ? 'மருத்துவம் / மருந்தகம்' : 'Health / Pharmacy';
      case SpendingCategory.cashAtm:
        return isTamil ? 'பணம் / ATM' : 'Cash / ATM';
      case SpendingCategory.foodCafes:
        return isTamil ? 'உணவு / டீ / கஃபே' : 'Food / Cafes';
      case SpendingCategory.shopping:
        return isTamil ? 'ஷாப்பிங் / பழுதுபார்ப்பு' : 'Shopping & Repairs';
      case SpendingCategory.entertainmentSubs:
        return isTamil ? 'பொழுதுபோக்கு / சந்தா' : 'Entertainment / Subs';
      case SpendingCategory.savingsTransfer:
        return isTamil ? 'RD / சேமிப்பு வெளியேற்றம்' : 'Savings Outflow (RD/FD)';
      case SpendingCategory.incomeAllowance:
        return isTamil ? 'உதவித்தொகை / வருமானம்' : 'Allowance / Income';
      case SpendingCategory.refund:
        return isTamil ? 'பணத் திரும்பல்' : 'Refund / Cashback';
      case SpendingCategory.selfTransfer:
        return isTamil ? 'சுய பரிமாற்றம்' : 'Self Transfer';
      case SpendingCategory.other:
        return isTamil ? 'பிற' : 'Other';
    }
  }

  String anomalyReasonText(AnomalyFlag flag) {
    final parts = <String>[];
    if (flag.reasons.contains(AnomalyReason.aboveCategoryMedian) &&
        flag.categoryMultiplier != null) {
      final mult = flag.categoryMultiplier!.toStringAsFixed(1);
      parts.add(
        isTamil
            ? 'வகை இடைநிலையை விட $mult× அதிகம்'
            : '$mult× category median',
      );
    }
    if (flag.reasons.contains(AnomalyReason.aboveOverallMedian) &&
        flag.overallMultiplier != null) {
      final mult = flag.overallMultiplier!.toStringAsFixed(1);
      parts.add(
        isTamil
            ? 'மொத்த இடைநிலையை விட $mult× அதிகம்'
            : '$mult× overall median',
      );
    }
    return parts.join(' · ');
  }

  String parseErrorMessage(StatementParseException error) {
    if (!isTamil) return error.message;
    switch (error.code) {
      case StatementParseErrorCode.emptyFile:
        return 'இந்தக் கோப்பு காலியாக உள்ளது. வங்கி CSV அறிக்கையைத் தேர்ந்தெடுக்கவும்.';
      case StatementParseErrorCode.binaryOrPdf:
        return 'PDF, Excel அல்லது படக் கோப்புகள் இன்னும் ஆதரிக்கப்படவில்லை. CSV (.csv) ஆக ஏற்றுமதி செய்து மீண்டும் முயற்சிக்கவும்.';
      case StatementParseErrorCode.tooLarge:
        return 'கோப்பு 5 MB-ஐ விடப் பெரியது. குறைந்த கால அளவிற்கான CSV அறிக்கையைத் தேர்ந்தெடுக்கவும்.';
      case StatementParseErrorCode.malformedCsv:
        return 'இந்த CSV கோப்பின் வடிவம் சரியில்லை. வங்கித் தளத்திலிருந்து மீண்டும் ஏற்றுமதி செய்யவும்.';
      case StatementParseErrorCode.noHeaderFound:
        return 'தேதி, விவரம், தொகை போன்ற தலைப்பு நெடுவரிசைகள் கண்டறியப்படவில்லை.';
      case StatementParseErrorCode.missingColumns:
        return 'இறக்குமதி செய்வதற்கு முன் தேதி, விவரம் மற்றும் தொகை (அல்லது Debit/Credit) நெடுவரிசைகளைத் தேர்ந்தெடுக்கவும்.';
      case StatementParseErrorCode.noValidRows:
        return 'தேர்ந்தெடுத்த நெடுவரிசைகளில் சரியான பரிவர்த்தனைகள் எதுவும் இல்லை.';
    }
  }
}
