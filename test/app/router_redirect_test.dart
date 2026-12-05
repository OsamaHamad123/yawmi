import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/router/app_router.dart';
import 'package:yawmi/core/router/quick_log.dart';

void main() {
  String? redirect(
    String location, {
    bool signedIn = true,
    bool done = true,
    List<QuickLogRequest>? logged,
  }) =>
      resolveRedirect(
        uri: Uri.parse(location),
        signedIn: signedIn,
        onboardingDone: done,
        onQuickLog: logged?.add,
      );

  group('auth + onboarding', () {
    test('signed out → sign-in, from anywhere', () {
      expect(redirect(Routes.today, signedIn: false), Routes.signIn);
      expect(redirect(Routes.onboarding, signedIn: false), Routes.signIn);
      expect(redirect(Routes.settings, signedIn: false, done: false), Routes.signIn);
    });

    test('signed out on sign-in stays put', () {
      expect(redirect(Routes.signIn, signedIn: false), isNull);
    });

    test('first sign-in on a device → onboarding', () {
      expect(redirect(Routes.signIn, done: false), Routes.onboarding);
      expect(redirect(Routes.today, done: false), Routes.onboarding);
      expect(redirect(Routes.onboarding, done: false), isNull);
    });

    test('onboarding done → today, and normal routes pass', () {
      expect(redirect(Routes.signIn), Routes.today);
      expect(redirect(Routes.onboarding), Routes.today);
      expect(redirect('/'), Routes.today);
      expect(redirect(Routes.today), isNull);
      expect(redirect(Routes.week), isNull);
      expect(redirect(Routes.roadmapArea('religion')), isNull);
      expect(redirect(Routes.settings), isNull);
    });
  });

  group('deep links', () {
    test('daab://today opens Today', () {
      expect(redirect('daab://today'), Routes.today);
    });

    test('tab links open their tab', () {
      expect(redirect('daab://money'), Routes.money);
      expect(redirect('daab://progress'), Routes.progress);
    });

    test('quick-log link lands on Today and hands over the request', () {
      final logged = <QuickLogRequest>[];
      expect(redirect('daab://log/expense', logged: logged), Routes.today);
      expect(logged, [const QuickLogRequest(QuickLogKind.expense)]);
    });

    test('prayer link carries the prayer name', () {
      final logged = <QuickLogRequest>[];
      redirect('daab://log/prayer?name=asr', logged: logged);
      expect(logged.single, const QuickLogRequest(QuickLogKind.prayer, prayer: Prayer.asr));
    });

    test('in-app /log path works like the scheme form', () {
      final logged = <QuickLogRequest>[];
      expect(redirect('/log/income', logged: logged), Routes.today);
      expect(logged.single.kind, QuickLogKind.income);
    });

    test('signed out: request is kept, user goes to sign-in first', () {
      final logged = <QuickLogRequest>[];
      expect(redirect('daab://log/expense', signedIn: false, logged: logged), Routes.signIn);
      expect(logged, hasLength(1));
    });

    test('mid-onboarding: deep link waits behind onboarding', () {
      expect(redirect('daab://today', done: false), Routes.onboarding);
    });
  });
}
