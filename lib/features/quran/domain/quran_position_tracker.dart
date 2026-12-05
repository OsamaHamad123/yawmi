import '../../../core/utils/dates.dart';
import 'khatma.dart';
import 'quran_progress.dart';
import 'quran_repository.dart';

/// Moves the khatma position when Today's Quran pages change (F5).
///
/// A singleton outside any cubit: the stepper, the tile, the (+) sheet and
/// undo all go through TodayCubit, which calls [onPagesRead] with the
/// change, whether or not a khatma card is on screen.
class QuranPositionTracker {
  QuranPositionTracker(this._repo, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final QuranRepository _repo;
  final DateTime Function() _clock;

  /// [delta] = new pages − old pages of a day (negative for −1 / undo).
  /// Does nothing until he has set his position once: without a starting
  /// page the khatma can't be placed.
  Future<void> onPagesRead(int delta) async {
    if (delta == 0) return;
    final current = _repo.cachedProgress();
    if (current == null) return;
    await _repo.saveProgress(Khatma.advance(current, delta, Dates.dateOnly(_clock())));
  }

  /// "I'm at page X". The first time it also starts the khatma today.
  Future<QuranProgress> setPage(int page) async {
    final current = _repo.cachedProgress();
    final next = current == null
        ? Khatma.start(_repo.userId, _clock(), page: page)
        : Khatma.setPage(current, page);
    await _repo.saveProgress(next);
    return next;
  }
}
