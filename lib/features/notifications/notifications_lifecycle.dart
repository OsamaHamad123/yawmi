import 'dart:async';

import '../../core/background/main_isolate_bridge.dart';
import '../auth/domain/auth_repository.dart';
import '../profile/domain/profile_repository.dart';
import 'data/notification_action_handler.dart';
import 'domain/notification_scheduler.dart';

/// App-side wiring of the notifications feature, started once from main.
class NotificationsLifecycle {
  NotificationsLifecycle({
    required this._scheduler,
    required this._actions,
    required this._auth,
    required this._profile,
  });

  final NotificationScheduler _scheduler;
  final NotificationActionHandler _actions;
  final AuthRepository _auth;
  final ProfileRepository _profile;
  StreamSubscription<bool>? _authSub;

  /// - answers background isolates (prayer action, daily job) while running;
  /// - on a fresh sign-in: schedule everything and ask for the notification
  ///   permission once, so new installs actually get notifications before
  ///   the onboarding step exists.
  void start() {
    MainIsolateBridge.listen(_actions.onBridgeMessage);
    var signedIn = _auth.isSignedIn;
    unawaited(_authSub?.cancel());
    _authSub = _auth.signedInChanges.listen((now) {
      // Only the signed-out → signed-in transition (the stream also replays
      // the restored session at startup, which main already handles).
      if (now && !signedIn) unawaited(_onSignedIn());
      signedIn = now;
    });
  }

  Future<void> _onSignedIn() async {
    await _profile.refresh(); // Prayer times need the user's city.
    await _scheduler.rescheduleAll();
    // The permission is asked by onboarding, after it explains why: asking
    // here would show the bare OS dialog before that screen.
  }

  Future<void> dispose() async => _authSub?.cancel();
}
