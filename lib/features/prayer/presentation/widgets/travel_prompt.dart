import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../domain/travel_check.dart';
import '../travel_prompt_cubit.dart';
import 'prayer_pickers.dart';

/// Today's "مسافر؟" card: shown once when the phone's zone keeps another
/// clock than the prayer city. Mount it under Today's top bar; it is
/// self-contained (own cubit) and renders nothing when there is nothing to
/// ask or when the feature isn't registered (tests).
///
/// [onCityChanged]: lets Today recompute its prayer times after a switch
/// (pass `cubit.refresh`).
class TravelPrompt extends StatefulWidget {
  const TravelPrompt({super.key, this.onCityChanged, this.cubit});

  final Future<void> Function()? onCityChanged;

  /// Injectable for tests; defaults to `sl<TravelPromptCubit>()`.
  final TravelPromptCubit? cubit;

  @override
  State<TravelPrompt> createState() => _TravelPromptState();
}

class _TravelPromptState extends State<TravelPrompt> {
  TravelPromptCubit? _cubit;
  bool _owns = false;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit;
    if (_cubit == null && sl.isRegistered<TravelPromptCubit>()) {
      _cubit = sl<TravelPromptCubit>();
      _owns = true;
    }
    final cubit = _cubit;
    if (cubit == null) return;
    unawaited(cubit.check());
    // A trip usually starts with the app in the background.
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(cubit.check()));
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    if (_owns) unawaited(_cubit!.close());
    super.dispose();
  }

  Future<void> _switch(PrayerCity city) async {
    await _cubit!.switchTo(city);
    await widget.onCityChanged?.call();
    if (mounted) showDsUndoSnackBar(context, message: PrayerStrings.switched(city.nameAr));
  }

  Future<void> _pick(TravelSuggestion s) async {
    final picked = await showPrayerCityPicker(context, current: s.city);
    if (picked != null && mounted) await _switch(picked);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<TravelPromptCubit, TravelSuggestion?>(
      bloc: cubit,
      builder: (context, s) {
        if (s == null) return const SizedBox.shrink();
        final ds = context.ds;
        final only = s.candidates.length == 1 ? s.candidates.single : null;
        return Padding(
          padding: EdgeInsets.only(bottom: ds.space.x3),
          child: Semantics(
            container: true,
            liveRegion: true,
            child: DsCard(
              key: const ValueKey('travel-prompt'),
              title: PrayerStrings.travelTitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(PrayerStrings.travelBody(s.city.nameAr), style: ds.type.body),
                  SizedBox(height: ds.space.x3),
                  if (s.candidates.length > 1) ...[
                    Wrap(
                      spacing: ds.space.x2,
                      runSpacing: ds.space.x2,
                      children: [
                        for (final c in s.candidates)
                          DsChip(
                            key: ValueKey('travel-city-${c.id}'),
                            label: c.nameAr,
                            onSelected: (_) => unawaited(_switch(c)),
                          ),
                      ],
                    ),
                    SizedBox(height: ds.space.x2),
                  ],
                  Wrap(
                    spacing: ds.space.x2,
                    runSpacing: ds.space.x2,
                    children: [
                      if (only != null)
                        DsButton(
                          key: const ValueKey('travel-switch'),
                          label: PrayerStrings.switchTo(only.nameAr),
                          onPressed: () => unawaited(_switch(only)),
                        )
                      else
                        DsButton(
                          key: const ValueKey('travel-pick'),
                          label: PrayerStrings.pickCity,
                          onPressed: () => unawaited(_pick(s)),
                        ),
                      DsButton(
                        key: const ValueKey('travel-keep'),
                        label: PrayerStrings.keep,
                        variant: DsButtonVariant.secondary,
                        onPressed: () => unawaited(cubit.dismiss()),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
