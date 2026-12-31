import 'package:flutter/foundation.dart';

import 'spending_models.dart';

/// Locale-neutral spending categories tailored for Indian students & first earners.
///
/// Phase 3 maps [id] to English and Tamil labels in `AppStrings`.
enum SpendingCategory {
  // Needs
  hostelRent('hostel_rent', SpendingBucket.needs),
  messGroceries('mess_groceries', SpendingBucket.needs),
  commute('commute', SpendingBucket.needs),
  utilitiesRecharge('utilities_recharge', SpendingBucket.needs),
  education('education', SpendingBucket.needs),
  healthPharmacy('health_pharmacy', SpendingBucket.needs),
  cashAtm('cash_atm', SpendingBucket.needs),

  // Wants
  foodCafes('food_cafes', SpendingBucket.wants),
  shopping('shopping', SpendingBucket.wants),
  entertainmentSubs('entertainment_subs', SpendingBucket.wants),

  // Savings (labelled strictly as savings outflows; no investment advice)
  savingsTransfer('savings_transfer', SpendingBucket.savings),

  // Income / Non-spending
  incomeAllowance('income_allowance', SpendingBucket.income),
  refund('refund', SpendingBucket.income),
  selfTransfer('self_transfer', SpendingBucket.transfer),

  // Fallback
  other('other', SpendingBucket.wants);

  const SpendingCategory(this.id, this.defaultBucket);

  final String id;
  final SpendingBucket defaultBucket;

  /// True when transactions in this category count toward spending totals
  /// (excludes income, refunds, and self-transfers).
  bool get isSpending =>
      defaultBucket == SpendingBucket.needs ||
      defaultBucket == SpendingBucket.wants ||
      defaultBucket == SpendingBucket.savings;

  static SpendingCategory fromId(String? id) {
    if (id == null) return SpendingCategory.other;
    for (final c in SpendingCategory.values) {
      if (c.id == id) return c;
    }
    return SpendingCategory.other;
  }
}

/// A [StatementTransaction] enriched with deterministic category, bucket, and
/// normalized merchant key.
@immutable
class CategorizedTransaction {
  const CategorizedTransaction({
    required this.transaction,
    required this.category,
    required this.bucket,
    required this.merchantKey,
    this.isUserOverride = false,
    this.isMerchantRule = false,
  });

  final StatementTransaction transaction;
  final SpendingCategory category;
  final SpendingBucket bucket;
  final String merchantKey;
  final bool isUserOverride;
  final bool isMerchantRule;

  bool get countsAsSpending =>
      transaction.isDebit &&
      (bucket == SpendingBucket.needs ||
          bucket == SpendingBucket.wants ||
          bucket == SpendingBucket.savings);

  bool get isRefund => category == SpendingCategory.refund;
  bool get isSelfTransfer =>
      category == SpendingCategory.selfTransfer ||
      bucket == SpendingBucket.transfer;
  bool get isIncome =>
      !transaction.isDebit &&
      category != SpendingCategory.refund &&
      !isSelfTransfer;
}

class _Rule {
  const _Rule(this.category, this.patterns);

  final SpendingCategory category;
  final List<String> patterns;
}

/// Ordered deterministic rule table (checked after stripping UTR/handles).
///
/// Order matters:
/// 1. Refunds / reversals before merchant names (e.g. `AMAZON REFUND` -> refund).
/// 2. Savings / RD / FD before generic `self transfer` (e.g. `SELF TRANSFER RD`).
/// 3. Self-transfers before general debit rules.
/// 4. ATM / cash withdrawals kept visible as spending.
/// 5. Specific student categories.
const List<_Rule> _debitRules = [
  _Rule(SpendingCategory.refund, [
    r'\brefund\b',
    r'\breversal\b',
    r'\brev\b',
    r'\bcashback\b',
  ]),
  _Rule(SpendingCategory.savingsTransfer, [
    r'\brecurring deposit\b',
    r'\bfixed deposit\b',
    r'\b\w*\s*rd\b',
    r'\b\w*\s*fd\b',
    r'\bppf\b',
    r'\bsavings transfer\b',
    r'\bemergency buffer\b',
    r'\bgoal savings\b',
  ]),
  _Rule(SpendingCategory.selfTransfer, [
    r'\bself transfer\b',
    r'\bself trf\b',
    r'\bown account\b',
    r'\bto self\b',
    r'\bfrom self\b',
    r'\binternal transfer\b',
    r'\bself\b',
  ]),
  _Rule(SpendingCategory.cashAtm, [
    r'\batm\b',
    r'\bcash wdl\b',
    r'\bcash withdrawal\b',
    r'\bnwd\b',
  ]),
  _Rule(SpendingCategory.hostelRent, [
    r'\bhostel\b',
    r'\bpg rent\b',
    r'\brent\b',
    r'\bpgg\b',
    r'\bpaying guest\b',
    r'\blandlord\b',
    r'\bmaintenance\b',
  ]),
  _Rule(SpendingCategory.messGroceries, [
    r'\bmess\b',
    r'\bgrocer(?:y|ies)\b',
    r'\bdmart\b',
    r'\breliance smart\b',
    r'\bbigbasket\b',
    r'\bblinkit\b',
    r'\bzepto\b',
    r'\binstamart\b',
    r'\bmore supermarket\b',
    r'\bvegetables?\b',
    r'\bmilk\b',
    r'\bprovision\b',
  ]),
  _Rule(SpendingCategory.commute, [
    r'\bcmrl\b',
    r'\bmetro\b',
    r'\bmtc\b',
    r'\bbus\b',
    r'\birctc\b',
    r'\brail\b',
    r'\btrain\b',
    r'\brapido\b',
    r'\bola\b',
    r'\buber\b',
    r'\bauto\b',
    r'\bcab\b',
    r'\bpetrol\b',
    r'\bfuel\b',
    r'\bfastag\b',
    r'\btoll\b',
    r'\bredbus\b',
  ]),
  _Rule(SpendingCategory.utilitiesRecharge, [
    r'\bjio\b',
    r'\bairtel\b',
    r'\bvi recharge\b',
    r'\bbsnl\b',
    r'\brecharge\b',
    r'\btneb\b',
    r'\btangedco\b',
    r'\belectricity\b',
    r'\bwater bill\b',
    r'\bbroadband\b',
    r'\bwifi\b',
    r'\bact fibernet\b',
    r'\bgas bill\b',
    r'\bcylinder\b',
    r'\bmobile bill\b',
  ]),
  _Rule(SpendingCategory.education, [
    r'\bcollege\b',
    r'\buniversity\b',
    r'\btuition\b',
    r'\bexam fee\b',
    r'\bsemester\b',
    r'\bbook\s*store\b',
    r'\bbooks?\b',
    r'\bxerox\b',
    r'\bprint(?:ing)?\b',
    r'\bnotes\b',
    r'\bstationer(?:y|ies)\b',
    r'\bcourse\b',
    r'\budemy\b',
    r'\bcoursera\b',
    r'\bnptel\b',
    r'\blibrary\b',
  ]),
  _Rule(SpendingCategory.healthPharmacy, [
    r'\bpharmacy\b',
    r'\bmedplus\b',
    r'\bapollo\b',
    r'\bpharmeasy\b',
    r'\b1mg\b',
    r'\bmedical\b',
    r'\bhospital\b',
    r'\bclinic\b',
    r'\bdoctor\b',
    r'\bmedicine\b',
    r'\blab test\b',
    r'\bdental\b',
  ]),
  _Rule(SpendingCategory.foodCafes, [
    r'\bswiggy\b',
    r'\bzomato\b',
    r'\btea kadai\b',
    r'\btea shop\b',
    r'\bchai\b',
    r'\bcoffee\b',
    r'\bcafe\b',
    r'\bstarbucks\b',
    r'\bbakery\b',
    r'\brestaurant\b',
    r'\bhotel\b',
    r'\bbiryani\b',
    r'\bdomino\b',
    r'\bkfc\b',
    r'\bmcdonald\b',
    r'\bsubway\b',
    r'\bcanteen\b',
    r'\bsnacks?\b',
  ]),
  _Rule(SpendingCategory.entertainmentSubs, [
    r'\bspotify\b',
    r'\bnetflix\b',
    r'\bprime video\b',
    r'\bhotstar\b',
    r'\bjiohotstar\b',
    r'\byoutube\b',
    r'\bbookmyshow\b',
    r'\bcinema\b',
    r'\bmovie\b',
    r'\btheatre\b',
    r'\bgaming\b',
    r'\bsteam\b',
    r'\bplaystation\b',
    r'\bsubscription\b',
    r'\bicloud\b',
    r'\bgoogle one\b',
  ]),
  _Rule(SpendingCategory.shopping, [
    r'\bamazon\b',
    r'\bflipkart\b',
    r'\bmyntra\b',
    r'\bajio\b',
    r'\bmeesho\b',
    r'\bnykaa\b',
    r'\bcroma\b',
    r'\brepair\b',
    r'\blaptop\b',
    r'\bmobile store\b',
    r'\bclothing\b',
    r'\bapparel\b',
    r'\bdecathlon\b',
    r'\bfashion\b',
    r'\bshopping\b',
    r'\bmall\b',
  ]),
];

const List<_Rule> _creditRules = [
  _Rule(SpendingCategory.refund, [
    r'\brefund\b',
    r'\breversal\b',
    r'\brev\b',
    r'\bcashback\b',
    r'\breturned\b',
  ]),
  _Rule(SpendingCategory.selfTransfer, [
    r'\bself transfer\b',
    r'\bself trf\b',
    r'\bown account\b',
    r'\bfrom self\b',
    r'\binternal transfer\b',
  ]),
  _Rule(SpendingCategory.incomeAllowance, [
    r'\bstipend\b',
    r'\bscholarship\b',
    r'\ballowance\b',
    r'\bsalary\b',
    r'\bfamily transfer\b',
    r'\bparents?\b',
    r'\bfreelance\b',
    r'\binterest\b',
    r'\bneft\b',
    r'\bimps\b',
  ]),
];

/// Normalizes a merchant key from a transaction narration so that
/// `"apply to all matching"` rules match reliably across months and banks.
///
/// Strips protocol prefixes (`UPI/DR`, `UPI-`, `POS`, `IMPS`, `NEFT`, `ECOM`),
/// UTR/reference numbers, bank IFSC-like 4-letter codes, and `@handle` suffixes.
String normalizeMerchantKey(String description, {String? merchantHint}) {
  var candidate = (merchantHint != null && merchantHint.trim().isNotEmpty)
      ? merchantHint.trim()
      : _extractCleanToken(description);

  candidate = candidate.toUpperCase();
  // Remove @handle suffix if still present.
  if (candidate.contains('@')) {
    candidate = candidate.split('@').first;
  }
  // Remove reference numbers (6+ digits) and card masks like 1234XX5678.
  candidate = candidate
      .replaceAll(RegExp(r'\b\d+[X*]+\d+\b'), ' ')
      .replaceAll(RegExp(r'\b\d{6,}\b'), ' ')
      .replaceAll(RegExp(r'[^A-Z0-9\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  if (candidate.isEmpty) return 'UNKNOWN';
  return candidate;
}

String _extractCleanToken(String description) {
  final raw = description.trim();
  if (raw.isEmpty) return '';

  final upper = raw.toUpperCase();
  if (upper.startsWith('UPI/') || upper.startsWith('UPI-')) {
    final sep = upper.startsWith('UPI/') ? '/' : '-';
    final parts = raw.split(sep).map((p) => p.trim()).where((p) => p.isNotEmpty);
    for (final part in parts.skip(1)) {
      final pUp = part.toUpperCase();
      if (const {'DR', 'CR', 'P2M', 'P2P', 'UPI', 'PAY', 'WDL'}.contains(pUp)) {
        continue;
      }
      if (RegExp(r'^\d{6,}$').hasMatch(part)) continue;
      if (RegExp(r'^[A-Z]{4}$').hasMatch(pUp)) continue;
      if (part.contains('@')) {
        final beforeAt = part.split('@').first.trim();
        if (beforeAt.length >= 2 && !RegExp(r'^\d+$').hasMatch(beforeAt)) {
          return beforeAt;
        }
        continue;
      }
      if (part.length >= 2) return part;
    }
  }

  // IMPS / NEFT / POS / ECOM prefixes.
  final stripped = raw
      .replaceFirst(
        RegExp(
          r'^(?:IMPS|NEFT|RTGS|POS|ECOM|ACH|ECS|NACH|ATM\s+WDL)[/\-\s]+',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAll('/', ' ')
      .trim();
  return stripped;
}

/// Categorizes a single [StatementTransaction] using deterministic rules
/// overridden by optional [txOverrides] (highest priority) or [merchantRules].
CategorizedTransaction categorizeTransaction(
  StatementTransaction tx, {
  Map<String, SpendingCategory> txOverrides = const {},
  Map<String, SpendingCategory> merchantRules = const {},
  Map<String, SpendingBucket> bucketOverrides = const {},
}) {
  final merchantKey = normalizeMerchantKey(
    tx.description,
    merchantHint: tx.merchantHint,
  );

  SpendingCategory? category;
  var isUserOverride = false;
  var isMerchantRule = false;

  if (txOverrides.containsKey(tx.id)) {
    category = txOverrides[tx.id];
    isUserOverride = true;
  } else if (merchantRules.containsKey(merchantKey)) {
    category = merchantRules[merchantKey];
    isMerchantRule = true;
  } else {
    category = _matchBuiltInRules(tx, merchantKey);
  }

  final resolvedCategory = category ?? SpendingCategory.other;
  final resolvedBucket =
      bucketOverrides[tx.id] ?? resolvedCategory.defaultBucket;

  return CategorizedTransaction(
    transaction: tx,
    category: resolvedCategory,
    bucket: resolvedBucket,
    merchantKey: merchantKey,
    isUserOverride: isUserOverride,
    isMerchantRule: isMerchantRule,
  );
}

/// Categorizes a list of transactions deterministically.
List<CategorizedTransaction> categorizeAll(
  List<StatementTransaction> transactions, {
  Map<String, SpendingCategory> txOverrides = const {},
  Map<String, SpendingCategory> merchantRules = const {},
  Map<String, SpendingBucket> bucketOverrides = const {},
}) {
  return [
    for (final tx in transactions)
      categorizeTransaction(
        tx,
        txOverrides: txOverrides,
        merchantRules: merchantRules,
        bucketOverrides: bucketOverrides,
      ),
  ];
}

SpendingCategory _matchBuiltInRules(
  StatementTransaction tx,
  String merchantKey,
) {
  final cleanedDesc = tx.description
      .replaceAll(RegExp(r'\b\d{6,}\b'), ' ')
      .replaceAll(RegExp(r'@\S+'), ' ')
      .replaceAll(RegExp(r'[/\-_]+'), ' ')
      .toLowerCase();
  final haystack = '$cleanedDesc ${merchantKey.toLowerCase()}';

  final rules = tx.isDebit ? _debitRules : _creditRules;
  for (final rule in rules) {
    for (final pattern in rule.patterns) {
      if (RegExp(pattern, caseSensitive: false).hasMatch(haystack)) {
        return rule.category;
      }
    }
  }

  return tx.isDebit
      ? SpendingCategory.other
      : SpendingCategory.incomeAllowance;
}
