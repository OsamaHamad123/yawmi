import '../../../core/models/money_enums.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import 'quick_entry.dart';

/// Turns one short typed line into a [QuickEntry], on device, no network.
///
/// Handles Arabic (Egyptian / Levantine words) and English, Arabic-Indic
/// and Latin digits, words glued to numbers ("٤٥ج", "\$12") and the article
/// prefixes ("القهوة", "بالجيم", "والعصر").
///
/// Order of the rules (first match wins), chosen so the ambiguous words
/// land where people mean them:
/// 1. wake verb ("صحيت ٦:٣٠") → [WakeEntry]
/// 2. sleep verb ("نمت ١٢") → [SleepEntry]
/// 3. prayer verb, or a prayer name with no number ("صليت العصر",
///    "المغرب") → [PrayerEntry]. "عشا ٥٠" is dinner, not Isha.
/// 4. gym word without a number → [GymEntry] ("جيم ٣٠٠" is paying for it).
/// 5. Quran word ("قرآن ٥", "٥ صفحات", "صفحتين") → [QuranEntry]
/// 6. any amount → [ExpenseEntry] (category from keywords, else other).
///
/// It only guesses on short lines. A sentence (more than [maxWords] words)
/// or a line with two numbers for a Quran page count / expense often holds
/// more than one thing ("صرفت ١٢٠ على غدا وقرأت ٣ صفحات"): it returns null
/// there, so the (+) sheet hands the line to Claude instead of saving half
/// of it, or the wrong half.
abstract final class QuickEntryParser {
  static QuickEntry? parse(String input) {
    final toks = _tokenize(input);
    if (toks.isEmpty || toks.length > maxWords) return null;
    bool any(Set<String> words) => toks.any((t) => _matches(t.norm, words));
    final nums = toks.where((t) => _number.hasMatch(t.norm)).toList();

    if (any(_wake)) return _timed(toks, sleep: false);
    if (any(_sleep)) return _timed(toks, sleep: true);

    final verb = any(_prayVerb);
    final prayers = <Prayer>[];
    for (final t in toks) {
      final p = _prayerOf(t.norm, withVerb: verb);
      if (p != null && !prayers.contains(p)) prayers.add(p);
    }
    if (verb || (prayers.isNotEmpty && nums.isEmpty)) {
      return PrayerEntry(prayers, any(_late));
    }

    if (any(_gym) && nums.isEmpty) return const GymEntry();

    // Two numbers: which is the amount / page count? Don't guess.
    if (nums.length > 1) return null;

    if (any(_quran) || any(_twoPages)) {
      if (any(_twoPages)) return nums.isEmpty ? const QuranEntry(2) : null;
      // "صفحة" / "ورد" alone = one page; "read three pages" = a number in
      // words, which this parser doesn't read.
      if (nums.isEmpty) return toks.length <= 2 ? const QuranEntry(1) : null;
      final n = int.tryParse(nums.first.norm);
      if (n == null || n < 1 || n > maxPages) return null;
      return QuranEntry(n);
    }

    if (nums.isEmpty) return null;
    return _expense(toks, nums.first);
  }

  /// A mushaf has 604 pages: more than that in one line is a typo.
  static const maxPages = 604;

  /// Longer lines are sentences: left to Claude (see the class doc).
  static const maxWords = 5;
  static const maxAmount = 10000000.0;

  /// The date a typed sleep time belongs to: the last time that clock time
  /// happened (not in the future), then its logical day. "نمت ١٢" typed at
  /// 07:00 is last night's 00:00 → yesterday's row.
  static DateTime sleepDate(EntryTime t, DateTime now) {
    var at = DateTime(now.year, now.month, now.day, t.hour, t.minute);
    if (at.isAfter(now)) at = DateTime(now.year, now.month, now.day - 1, t.hour, t.minute);
    return Dates.logicalDate(at);
  }

  // ------------------------------------------------------------ expense

  static QuickEntry? _expense(List<_Tok> toks, _Tok amountTok) {
    final i = toks.indexOf(amountTok);
    var amount = double.tryParse(amountTok.norm.replaceAll(':', '.'));
    if (amount == null) return null;
    if (i + 1 < toks.length && _matches(toks[i + 1].norm, _thousand)) amount *= 1000;
    if (amount <= 0 || amount > maxAmount || amount.isNaN) return null;

    final currency = toks.any((t) => _matches(t.norm, _usd)) ? Currency.usd : Currency.egp;
    ExpenseCategory? category;
    for (final t in toks) {
      category = _categoryOf(t.norm);
      if (category != null) break;
    }
    String? note;
    if (category == null) {
      final words = [
        for (final t in toks)
          if (!_number.hasMatch(t.norm) &&
              !_matches(t.norm, _usd) &&
              !_matches(t.norm, _egp) &&
              !_matches(t.norm, _thousand) &&
              t.norm.length > 1)
            t.raw,
      ];
      if (words.isNotEmpty) note = words.join(' ');
    }
    return ExpenseEntry(
      amount: amount,
      currency: currency,
      category: category ?? ExpenseCategory.other,
      note: note,
    );
  }

  static ExpenseCategory? _categoryOf(String norm) {
    for (final MapEntry(key: c, value: words) in _categories.entries) {
      if (_matches(norm, words)) return c;
    }
    return null;
  }

  // ---------------------------------------------------------- wake/sleep

  static QuickEntry? _timed(List<_Tok> toks, {required bool sleep}) {
    final i = toks.indexWhere((t) => _number.hasMatch(t.norm));
    if (i < 0) return sleep ? const SleepEntry() : const WakeEntry();
    final time = _time(toks, i, sleep: sleep);
    if (time == null) return null;
    return sleep ? SleepEntry(time) : WakeEntry(time);
  }

  static EntryTime? _time(List<_Tok> toks, int i, {required bool sleep}) {
    final parts = toks[i].norm.split(RegExp('[:.]'));
    var h = int.tryParse(parts[0]);
    var m = parts.length > 1 ? int.tryParse(parts[1]) : 0;
    if (h == null || m == null || parts.length > 2) return null;
    if (parts.length > 1 && parts[1].length == 1) m *= 10; // "6.3" = 6:30
    if (m > 59) return null;

    // "٦ ونص", "٧ وربع", "٧ الا ربع".
    final rest = toks.skip(i + 1).map((t) => t.norm).toList();
    if (m == 0 && rest.isNotEmpty) {
      final next = rest.first;
      if (next == 'ونص' || next == 'ونصف' || next == 'نص') {
        m = 30;
      } else if (next == 'وربع') {
        m = 15;
      } else if (next == 'وثلث') {
        m = 20;
      } else if (next == 'الا' && rest.length > 1 && rest[1] == 'ربع') {
        h = h - 1;
        m = 45;
        if (h < 0) h = 23;
      }
    }

    final am = toks.any((t) => _matches(t.norm, _am));
    final pm = toks.any((t) => _matches(t.norm, _pm));
    if (h > 23) return null;
    if (pm && h < 12) {
      h += 12;
    } else if (am && h == 12) {
      h = 0;
    } else if (!am && !pm && sleep) {
      // Bedtime with no ص/م: 6..11 means the evening, 12 means midnight.
      if (h == 12) {
        h = 0;
      } else if (h >= 6 && h <= 11) {
        h += 12;
      }
    }
    return EntryTime(h, m);
  }

  // -------------------------------------------------------------- prayer

  static Prayer? _prayerOf(String norm, {required bool withVerb}) {
    for (final MapEntry(key: p, value: words) in _prayerNames.entries) {
      if (_matches(norm, words)) return p;
    }
    // "الصبح" is Fajr only after "صليت" (otherwise it means "a.m.").
    if (withVerb && _matches(norm, const {'صبح'})) return Prayer.fajr;
    return null;
  }

  // ------------------------------------------------------------ tokenize

  static final _number = RegExp(r'^\d+(?:[.:]\d+)?$');

  /// True if [norm] is one of [words], possibly with an article / "and" /
  /// "with" prefix: "القهوه", "بالجيم", "والعصر", "وقران", "للجيم".
  static bool _matches(String norm, Set<String> words) {
    if (words.contains(norm)) return true;
    for (final p in _prefixes) {
      if (norm.length - p.length >= 2 && norm.startsWith(p)) {
        if (words.contains(norm.substring(p.length))) return true;
      }
    }
    return false;
  }

  static const _prefixes = ['وال', 'بال', 'فال', 'لل', 'ال', 'و', 'ب', 'ل'];

  static List<_Tok> _tokenize(String input) {
    var s = _latinDigits(input);
    s = s
        .replaceAll(RegExp(r'(?<=\d)[,٬](?=\d{3})'), '') // 1,500
        .replaceAll('٫', '.')
        .replaceAll(r'$', r' $ ')
        .replaceAll(RegExp(r'''[!?؟،,;"'()\[\]+=\-_/\\*#]'''), ' ')
        // Split numbers glued to words: "45ج", "6pm", "x2".
        .replaceAllMapped(RegExp(r'(\d)(?=[^\d\s.:])'), (m) => '${m[1]} ')
        .replaceAllMapped(RegExp(r'([^\d\s.:])(?=\d)'), (m) => '${m[1]} ');
    final out = <_Tok>[];
    for (var raw in s.split(RegExp(r'\s+'))) {
      // Sentence dots / colons around words ("قهوة.") are not numbers.
      raw = raw.replaceAll(RegExp(r'^[.:]+|[.:]+$'), '');
      if (raw.isEmpty) continue;
      final norm = _normalize(raw);
      if (norm.isEmpty) continue;
      out.add(_Tok(raw, norm));
    }
    return out;
  }

  static String _latinDigits(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r >= 0x0660 && r <= 0x0669) {
        b.writeCharCode(0x30 + r - 0x0660); // Arabic-Indic
      } else if (r >= 0x06F0 && r <= 0x06F9) {
        b.writeCharCode(0x30 + r - 0x06F0); // Persian / Urdu
      } else {
        b.writeCharCode(r);
      }
    }
    return b.toString();
  }

  /// Letter forms people type interchangeably: أ/إ/آ → ا, ة → ه, ى → ي,
  /// no tashkeel / tatweel / lone hamza, lower case.
  static String _normalize(String s) => s
      .toLowerCase()
      .replaceAll(RegExp('[ً-ْـ]'), '')
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي')
      .replaceAll('ء', '');

  // ---------------------------------------------------------- keywords
  // Stored normalized (see _normalize): ه not ة, ا not أ, no ء.

  static const _wake = {
    'صحيت', 'صحيتي', 'صحيان', 'صاحي', 'قمت', 'استيقظت', 'فقت', 'صحينا', //
    'woke', 'wake', 'wakeup', 'awake',
  };
  static const _sleep = {
    'نمت', 'نايم', 'نمنا', 'انام', 'هنام', //
    'slept', 'sleep', 'sleeping', 'bed', 'bedtime',
  };
  static const _prayVerb = {
    'صليت', 'صليتها', 'صليته', 'صلاه', 'صلينا', //
    'prayed', 'pray',
  };
  static const _late = {'متاخر', 'متاخره', 'قضا', 'قضيت', 'late'};
  static const _prayerNames = {
    Prayer.fajr: {'فجر', 'fajr', 'fajer'},
    Prayer.dhuhr: {'ظهر', 'ضهر', 'dhuhr', 'zuhr', 'duhr', 'zohr', 'dhuhur', 'zuhur'},
    Prayer.asr: {'عصر', 'asr'},
    Prayer.maghrib: {'مغرب', 'maghrib', 'magrib', 'maghreb'},
    Prayer.isha: {'عشا', 'isha', 'esha', 'ishaa'},
  };
  static const _gym = {
    'جيم', 'جم', 'نادي', 'تمرين', 'تمرنت', 'اتمرنت', 'رياضه', 'حديد', //
    'gym', 'workout', 'trained', 'exercise', 'lifted',
  };
  static const _quran = {
    'قران', 'ورد', 'وردي', 'صفحه', 'صفحات', 'صفح', 'سفحات', //
    'quran', 'koran', 'page', 'pages', 'pg', 'pgs',
  };
  static const _twoPages = {'صفحتين'};
  static const _thousand = {'الف', 'الاف', 'k', 'الفين'};
  static const _usd = {'دولار', 'دولارات', 'دولر', r'$', 'usd', 'dollar', 'dollars', 'dlr'};
  static const _egp = {'جنيه', 'جنيها', 'جنيهات', 'ج', 'ج.م', 'egp', 'le', 'pound', 'pounds'};
  static const _am = {'ص', 'صباحا', 'صباح', 'صبح', 'الصبح', 'فجرا', 'am'};
  static const _pm = {'م', 'مسا', 'بليل', 'ليل', 'ليلا', 'pm'};

  /// Category words, Egyptian + Levantine + English. Order matters only
  /// for a line naming two categories (the first listed category wins).
  static const _categories = <ExpenseCategory, Set<String>>{
    ExpenseCategory.coffee: {
      'قهوه', 'كافيه', 'كوفي', 'نسكافيه', 'شاي', 'لاتيه', 'كابتشينو', 'اسبريسو', //
      'ستاربكس', 'كافي', 'coffee', 'cafe', 'latte', 'espresso', 'cappuccino', 'starbucks',
      'tea', 'nescafe',
    },
    ExpenseCategory.food: {
      'اكل', 'غدا', 'عشا', 'فطار', 'فطور', 'سندوتش', 'ساندويتش', 'سندويش', 'شاورما', //
      'فول', 'طعميه', 'فلافل', 'كشري', 'بيتزا', 'برجر', 'برغر', 'مطعم', 'بقاله', 'سوبرماركت',
      'خضار', 'فاكهه', 'عيش', 'خبز', 'فراخ', 'لحمه', 'حلويات', 'حلو', 'منقوشه', 'كنافه',
      'سناك', 'شيبسي', 'مياه', 'ميه', 'طلبات', 'food', 'lunch', 'dinner', 'breakfast',
      'pizza', 'burger', 'snack', 'groceries', 'grocery', 'meal', 'water', 'talabat',
    },
    ExpenseCategory.transport: {
      'اوبر', 'تاكسي', 'تكسي', 'مواصلات', 'مترو', 'بنزين', 'سرفيس', 'ميكروباص', //
      'توكتوك', 'باص', 'اتوبيس', 'كريم', 'سواق', 'جراج', 'باركنج', 'قطر', 'uber', 'taxi',
      'careem', 'indrive', 'didi', 'bus', 'metro', 'fuel', 'gas', 'transport', 'parking',
      'train', 'swvl',
    },
    ExpenseCategory.subs: {
      'اشتراك', 'اشتراكات', 'نتفلكس', 'نتفليكس', 'سبوتيفاي', 'باقه', 'نت', 'انترنت', //
      'رصيد', 'شحن', 'كارت', 'netflix', 'spotify', 'subscription', 'sub', 'internet',
      'icloud', 'chatgpt', 'youtube', 'shahid', 'شاهد', 'claude', 'github',
    },
    ExpenseCategory.wife: {'مراتي', 'زوجتي', 'مدام', 'المدام', 'زوجه', 'مرتي', 'wife'},
    ExpenseCategory.clothes: {
      'لبس', 'هدوم', 'ملابس', 'قميص', 'بنطلون', 'جزمه', 'حذا', 'تيشيرت', //
      'جاكيت', 'كوتشي', 'شراب', 'clothes', 'shirt', 'tshirt', 'shoes', 'jeans', 'jacket',
    },
    ExpenseCategory.outing: {
      'خروجه', 'خروج', 'سينما', 'فسحه', 'نزهه', 'سهره', 'بولينج', 'مشوار', //
      'outing', 'cinema', 'movie', 'movies', 'fun', 'trip',
    },
    ExpenseCategory.tools: {
      'ادوات', 'اداه', 'لابتوب', 'كيبورد', 'ماوس', 'شاحن', 'سماعه', 'سماعات', 'كابل', //
      'برنامج', 'كتاب', 'كورس', 'laptop', 'keyboard', 'mouse', 'charger', 'cable',
      'headphones', 'tools', 'tool', 'software', 'book', 'course',
    },
  };
}

class _Tok {
  const _Tok(this.raw, this.norm);
  final String raw;
  final String norm;
}
