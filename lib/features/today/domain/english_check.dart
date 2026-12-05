/// The English daily practice blocks you tick off (feature K2).
///
/// From the English plan's daily routine (roadmap 06, "الروتين اليومي"):
/// block 2 Shadowing, block 3 Claude roleplay, block 5 writing (3 days a
/// week instead of shadowing). Warm-up and "fix & add" are short add-ons of
/// those and are not tracked separately.
///
/// [id] is what `days.english_checks` stores: never rename it.
enum EnglishCheck {
  shadowing('shadowing'),
  roleplay('roleplay'),
  writing('writing');

  const EnglishCheck(this.id);
  final String id;

  /// Known ids from [ids], deduplicated, in enum order (stable, so two
  /// equal sets never look like a change to the sync patch). Unknown ids
  /// (from a newer app version) are kept at the end, not dropped.
  static List<String> normalize(Iterable<String> ids) {
    final set = ids.toSet();
    final known = {for (final c in values) c.id};
    return [
      for (final c in values)
        if (set.contains(c.id)) c.id,
      ...set.where((id) => !known.contains(id)),
    ];
  }

  /// How many of the known checks are in [ids].
  static int doneCount(Iterable<String> ids) {
    final set = ids.toSet();
    return values.where((c) => set.contains(c.id)).length;
  }
}
