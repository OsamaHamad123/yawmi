import 'package:flutter/material.dart';

/// Corner radii (brand spec: cards 20, buttons 14, chips 10).
/// Read with `context.ds.radii`.
@immutable
class YawmiRadii extends ThemeExtension<YawmiRadii> {
  const YawmiRadii({
    this.xs = 6,
    this.chip = 10,
    this.button = 14,
    this.field = 14,
    this.card = 20,
    this.sheet = 28,
    this.pill = 999,
  });

  static const standard = YawmiRadii();

  final double xs, chip, button, field, card, sheet, pill;

  BorderRadius get chipBorder => BorderRadius.circular(chip);
  BorderRadius get buttonBorder => BorderRadius.circular(button);
  BorderRadius get fieldBorder => BorderRadius.circular(field);
  BorderRadius get cardBorder => BorderRadius.circular(card);

  /// Top corners only, for bottom sheets.
  BorderRadius get sheetBorder =>
      BorderRadius.vertical(top: Radius.circular(sheet));

  @override
  YawmiRadii copyWith({double? card, double? button, double? chip}) =>
      YawmiRadii(
        xs: xs,
        chip: chip ?? this.chip,
        button: button ?? this.button,
        field: field,
        card: card ?? this.card,
        sheet: sheet,
        pill: pill,
      );

  @override
  YawmiRadii lerp(YawmiRadii? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
