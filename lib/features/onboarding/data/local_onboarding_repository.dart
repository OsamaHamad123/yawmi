import 'dart:async';

import '../../../core/storage/local_store.dart';
import '../domain/onboarding_repository.dart';
import '../domain/onboarding_targets.dart';

/// Onboarding flag + draft in the Hive `meta` box.
///
/// Why `meta` and not `settings`? `meta` is one of [LocalStore.syncBoxes],
/// which survive sign-out. The onboarding is a per-device first-run thing,
/// so a sign-out/sign-in must not replay it.
class LocalOnboardingRepository implements OnboardingRepository {
  LocalOnboardingRepository(this._store);

  final LocalStore _store;
  final _changes = StreamController<bool>.broadcast();

  static const box = 'meta';
  static const doneKey = 'onboarding_done';
  static const progressKey = 'onboarding_progress';

  @override
  bool get isDone => _store.get(box, doneKey)?['v'] == true;

  @override
  Stream<bool> get doneChanges => _changes.stream;

  @override
  OnboardingProgress? loadProgress() =>
      OnboardingProgress.tryFromJson(_store.get(box, progressKey));

  @override
  Future<void> saveProgress(OnboardingProgress progress) =>
      _store.put(box, progressKey, progress.toJson());

  @override
  Future<void> markDone() async {
    await _store.put(box, doneKey, {'v': true});
    await _store.delete(box, progressKey);
    _changes.add(true);
  }
}

/// Targets in the `settings` box: personal data, so they are wiped on
/// sign-out like the rest of the user's cache.
class LocalOnboardingPrefs implements OnboardingPrefs {
  LocalOnboardingPrefs(this._store);

  final LocalStore _store;

  static const box = 'settings';
  static const key = 'targets';

  @override
  OnboardingTargets read() {
    final json = _store.get(box, key);
    return json == null ? const OnboardingTargets() : OnboardingTargets.fromJson(json);
  }

  @override
  Future<void> save(OnboardingTargets targets) => _store.put(box, key, targets.toJson());
}
