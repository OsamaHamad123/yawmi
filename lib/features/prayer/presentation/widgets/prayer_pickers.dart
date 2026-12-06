import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../../../core/time/local_date.dart';
import '../../data/device_zone.dart';

/// The city picker (Settings + the "مسافر؟" prompt): a filterable list of
/// [PrayerCities.all] and a "إحداثيات خاصة" row. Null = dismissed.
Future<PrayerCity?> showPrayerCityPicker(
  BuildContext context, {
  required PrayerCity current,
}) async {
  final picked = await showDsSheet<Object>(
    context: context,
    title: PrayerStrings.cityTitle,
    builder: (_) => _CityList(current: current),
  );
  if (picked is PrayerCity) return picked;
  if (picked == _CityList.customChoice && context.mounted) {
    return showCustomPlaceSheet(context, current: current.isCustom ? current : null);
  }
  return null;
}

class _CityList extends StatefulWidget {
  const _CityList({required this.current});

  final PrayerCity current;

  /// Popped when the user wants own coordinates.
  static const customChoice = 'custom';

  @override
  State<_CityList> createState() => _CityListState();
}

class _CityListState extends State<_CityList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final q = _query.trim();
    final cities = [
      for (final c in PrayerCities.all)
        if (q.isEmpty || c.nameAr.contains(q) || c.id.toLowerCase().contains(q.toLowerCase())) c,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('prayer-city-search'),
          decoration: const InputDecoration(
            hintText: PrayerStrings.searchHint,
            prefixIcon: DsIcon(DsIcons.magnifyingGlass),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        SizedBox(height: ds.space.x2),
        DsListRow(
          key: const ValueKey('prayer-city-custom'),
          title: PrayerStrings.customRow,
          subtitle: widget.current.isCustom ? widget.current.nameAr : PrayerStrings.customRowSub,
          leadingIcon: DsIcons.mapPin,
          trailing: widget.current.isCustom
              ? DsIcon(DsIconsBold.check, color: ds.colors.primary)
              : null,
          onTap: () => Navigator.of(context).pop<Object>(_CityList.customChoice),
        ),
        for (final city in cities)
          DsListRow(
            key: ValueKey('prayer-city-${city.id}'),
            title: city.nameAr,
            leadingIcon: DsIcons.mapPin,
            trailing: city.id == widget.current.id
                ? DsIcon(DsIconsBold.check, color: ds.colors.primary)
                : null,
            onTap: () => Navigator.of(context).pop<Object>(city),
          ),
        if (cities.isEmpty)
          Padding(
            padding: EdgeInsets.all(ds.space.x3),
            child: Text(PrayerStrings.noMatch, style: ds.type.body),
          ),
      ],
    );
  }
}

/// Own coordinates (lat/lng + a label). The zone is the phone's (where
/// the user is when he types them). Null = dismissed.
Future<PrayerCity?> showCustomPlaceSheet(BuildContext context, {PrayerCity? current}) async {
  final zones = sl.isRegistered<ZoneInfo>() ? sl<ZoneInfo>() : const SystemZoneInfo();
  final zone = await zones.deviceZone() ?? current?.zone ?? PrayerCities.cairo.zone;
  if (!context.mounted) return null;
  return showDsSheet<PrayerCity>(
    context: context,
    title: PrayerStrings.customTitle,
    builder: (_) => CustomPlaceForm(current: current, zone: zone),
  );
}

class CustomPlaceForm extends StatefulWidget {
  const CustomPlaceForm({super.key, required this.zone, this.current});

  final String zone;
  final PrayerCity? current;

  @override
  State<CustomPlaceForm> createState() => _CustomPlaceFormState();
}

class _CustomPlaceFormState extends State<CustomPlaceForm> {
  late final _label = TextEditingController(text: widget.current?.nameAr ?? '');
  late final _lat = TextEditingController(text: widget.current?.lat.toString() ?? '');
  late final _lng = TextEditingController(text: widget.current?.lng.toString() ?? '');
  bool _labelBad = false;
  bool _latBad = false;
  bool _lngBad = false;

  static final _numeric = FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]'));

  @override
  void dispose() {
    _label.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  void _save() {
    final label = PrayerCity.cleanLabel(_label.text);
    final lat = double.tryParse(_lat.text.trim());
    final lng = double.tryParse(_lng.text.trim());
    setState(() {
      _labelBad = label == null;
      _latBad = lat == null || !PrayerCity.validLat(lat);
      _lngBad = lng == null || !PrayerCity.validLng(lng);
    });
    if (_labelBad || _latBad || _lngBad) return;
    Navigator.of(context)
        .pop(PrayerCity.custom(lat: lat!, lng: lng!, zone: widget.zone, label: label!));
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    const keyboard = TextInputType.numberWithOptions(decimal: true, signed: true);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('custom-place-label'),
          controller: _label,
          maxLength: PrayerCity.maxLabelLength,
          decoration: InputDecoration(
            labelText: PrayerStrings.labelField,
            hintText: PrayerStrings.labelHint,
            counterText: '',
            errorText: _labelBad ? PrayerStrings.labelInvalid : null,
          ),
        ),
        SizedBox(height: ds.space.x2),
        // Coordinates are Latin digits, left to right, as maps show them.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('custom-place-lat'),
                  controller: _lat,
                  keyboardType: keyboard,
                  inputFormatters: [_numeric],
                  decoration: InputDecoration(
                    labelText: PrayerStrings.latField,
                    hintText: PrayerStrings.latHint,
                    errorText: _latBad ? PrayerStrings.latInvalid : null,
                  ),
                ),
              ),
              SizedBox(width: ds.space.x2),
              Expanded(
                child: TextField(
                  key: const ValueKey('custom-place-lng'),
                  controller: _lng,
                  keyboardType: keyboard,
                  inputFormatters: [_numeric],
                  decoration: InputDecoration(
                    labelText: PrayerStrings.lngField,
                    hintText: PrayerStrings.lngHint,
                    errorText: _lngBad ? PrayerStrings.lngInvalid : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: ds.space.x2),
        Text(PrayerStrings.gpsNote, style: ds.type.caption.copyWith(color: ds.colors.inkMuted)),
        SizedBox(height: ds.space.x4),
        DsButton(
          key: const ValueKey('custom-place-save'),
          label: PrayerStrings.save,
          size: DsButtonSize.large,
          expand: true,
          onPressed: _save,
        ),
      ],
    );
  }
}

/// Calculation method picker. Null = dismissed.
Future<PrayerMethod?> showPrayerMethodPicker(BuildContext context, PrayerMethod current) =>
    showDsSheet<PrayerMethod>(
      context: context,
      title: PrayerStrings.methodTitle,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            PrayerStrings.methodHint,
            style: ctx.ds.type.caption.copyWith(color: ctx.ds.colors.inkMuted),
          ),
          for (final m in PrayerMethod.values)
            DsListRow(
              key: ValueKey('prayer-method-${m.id}'),
              title: PrayerStrings.methodName(m),
              leadingIcon: DsIcons.mosque,
              trailing: m == current
                  ? DsIcon(DsIconsBold.check, color: ctx.ds.colors.primary)
                  : null,
              onTap: () => Navigator.of(ctx).pop(m),
            ),
        ],
      ),
    );

/// Day-boundary picker (03:00 to 06:00). Null = dismissed.
Future<int?> showDayBoundaryPicker(BuildContext context, int current) => showDsSheet<int>(
  context: context,
  title: PrayerStrings.boundaryTitle,
  builder: (ctx) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        PrayerStrings.boundaryHint,
        style: ctx.ds.type.caption.copyWith(color: ctx.ds.colors.inkMuted),
      ),
      for (var h = LocalDate.minBoundaryHour; h <= LocalDate.maxBoundaryHour; h++)
        DsListRow(
          key: ValueKey('day-boundary-$h'),
          title: PrayerStrings.hour(h),
          leadingIcon: DsIcons.moon,
          trailing: h == current ? DsIcon(DsIconsBold.check, color: ctx.ds.colors.primary) : null,
          onTap: () => Navigator.of(ctx).pop(h),
        ),
    ],
  ),
);
