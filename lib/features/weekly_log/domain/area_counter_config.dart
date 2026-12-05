import '../../../core/l10n/weekly_log_strings.dart';

/// How a counter is typed and shown.
enum CounterKind {
  /// Whole number (offers, replies, videos...).
  count,

  /// Decimal allowed (hours, money).
  decimal,

  /// 0..7 (days of the week).
  days,

  /// 1..10 self rating.
  scale,
}

/// One weekly number of an area. [key] is what lands in
/// `area_counters.counts` (stable, English snake_case: Claude's Friday
/// review reads it in SQL); [label] is the Arabic text.
class AreaCounter {
  const AreaCounter(this.key, this.label, [this.kind = CounterKind.count]);

  final String key;
  final String label;
  final CounterKind kind;

  bool get allowsDecimal => kind == CounterKind.decimal;

  /// Upper bound the field accepts (null = no bound).
  num? get max => switch (kind) {
    CounterKind.days => 7,
    CounterKind.scale => 10,
    _ => null,
  };
}

/// K1: the weekly numbers each area's plan asks for ("ما بيتسجل كل
/// أسبوع" in docs/roadmaps/*.md), trimmed to the 2-5 that matter most.
///
/// Areas whose weekly numbers are already computed from the daily log
/// (religion, health, money) have none here; religion's khushu / hifz are
/// their own check-in questions. A new counter is a code change only: the
/// server stores a jsonb object, so no migration is needed.
abstract final class AreaCounters {
  static const byArea = <String, List<AreaCounter>>{
    // 05 business: the Weekly Log sheet.
    'business': [
      AreaCounter('offers', WeeklyLogStrings.offers),
      AreaCounter('replies', WeeklyLogStrings.replies),
      AreaCounter('calls', WeeklyLogStrings.calls),
      AreaCounter('deals', WeeklyLogStrings.deals),
      AreaCounter('collected_usd', WeeklyLogStrings.collectedUsd, CounterKind.decimal),
    ],
    // 10 content: "the numbers that matter, in order".
    'content': [
      AreaCounter('videos', WeeklyLogStrings.videos),
      AreaCounter('leads', WeeklyLogStrings.leads),
      AreaCounter('saves_shares', WeeklyLogStrings.savesShares),
    ],
    // 06 english: the weekly row of the Call Log.
    'english': [
      AreaCounter('routine_days', WeeklyLogStrings.routineDays, CounterKind.days),
      AreaCounter('conversations', WeeklyLogStrings.conversations),
      AreaCounter('confidence', WeeklyLogStrings.confidence, CounterKind.scale),
    ],
    // 07 tech: LOG.md weekly template.
    'tech': [
      AreaCounter('tech_hours', WeeklyLogStrings.techHours, CounterKind.decimal),
      AreaCounter('katas', WeeklyLogStrings.katas),
      AreaCounter('showcase_prs', WeeklyLogStrings.showcasePrs),
    ],
    // 09 network: the "أسبوعي" tab.
    'network': [
      AreaCounter('requests', WeeklyLogStrings.requests),
      AreaCounter('accepted', WeeklyLogStrings.accepted),
      AreaCounter('conversations', WeeklyLogStrings.conversations),
      AreaCounter('comments', WeeklyLogStrings.comments),
      AreaCounter('calls', WeeklyLogStrings.calls),
    ],
    // 08 personality: "3 numbers that matter" (wins are their own step).
    'personality': [
      AreaCounter('reading_days', WeeklyLogStrings.readingDays, CounterKind.days),
      AreaCounter('courage_steps', WeeklyLogStrings.courageSteps),
    ],
    // 04 discipline: focus sessions come from the daily log already.
    'discipline': [
      AreaCounter('phone_hours', WeeklyLogStrings.phoneHours, CounterKind.decimal),
      AreaCounter('outcomes_hit', WeeklyLogStrings.outcomesHit),
    ],
  };

  static List<AreaCounter> of(String areaId) => byArea[areaId] ?? const [];

  static AreaCounter? find(String areaId, String key) {
    for (final c in of(areaId)) {
      if (c.key == key) return c;
    }
    return null;
  }

  /// Parses what was typed: Arabic-Indic digits and `٫` are accepted (the
  /// keyboard may send them). Empty / invalid / out of range = null
  /// (= not answered). Whole values come back as int.
  static num? parse(AreaCounter counter, String text) {
    final latin = normalizeDigits(text.trim());
    if (latin.isEmpty) return null;
    final v = double.tryParse(latin);
    if (v == null || v.isNaN || v.isInfinite || v < 0) return null;
    final max = counter.max;
    if (max != null && v > max) return null;
    if (counter.kind == CounterKind.scale && v < 1) return null;
    if (v == v.roundToDouble()) return v.toInt();
    if (!counter.allowsDecimal) return null;
    return double.parse(v.toStringAsFixed(1));
  }
}

const _eastern = '٠١٢٣٤٥٦٧٨٩';

/// `"١٢٫٥"` → `"12.5"`; also accepts Persian digits and a comma decimal.
String normalizeDigits(String s) {
  final out = StringBuffer();
  for (final rune in s.runes) {
    final c = String.fromCharCode(rune);
    final i = _eastern.indexOf(c);
    if (i >= 0) {
      out.write(i);
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      out.write(rune - 0x06F0);
    } else if (c == '٫' || c == ',') {
      out.write('.');
    } else {
      out.write(c);
    }
  }
  return out.toString();
}
