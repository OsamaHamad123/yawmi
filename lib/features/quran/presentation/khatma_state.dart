import 'package:equatable/equatable.dart';

import '../domain/khatma.dart';
import '../domain/quran_progress.dart';

class KhatmaState extends Equatable {
  const KhatmaState({this.loaded = false, this.progress, this.pace, this.finishBy});

  final bool loaded;

  /// Null until he sets his position once.
  final QuranProgress? progress;

  /// Pages per day over the last 14 days; null without reading.
  final double? pace;

  /// Forecast end of the current khatma at [pace].
  final DateTime? finishBy;

  bool get isSet => progress != null;
  int get percent => progress == null ? 0 : Khatma.percent(progress!);
  double get fraction => progress == null ? 0 : Khatma.fraction(progress!);

  @override
  List<Object?> get props => [loaded, progress, pace, finishBy];
}
