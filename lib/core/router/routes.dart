/// Route paths in one place (re-exported by `app_router.dart`).
abstract final class Routes {
  static const signIn = '/sign-in';
  static const onboarding = '/onboarding';
  static const settings = '/settings';

  /// The nightly catch-up card stack (full screen, outside the shell).
  static const catchUp = '/catch-up';

  // Shell tabs (branch order: today, week, money, progress).
  static const today = '/today';
  static const week = '/week';
  static const money = '/money';
  static const progress = '/progress';

  /// The Roadmap lives under the Progress tab ("التقدّم" = stats + plan).
  static const roadmap = '/progress/roadmap';
  static String roadmapArea(String areaId) => '/progress/roadmap/area/$areaId';

  /// Stats are the body of the Progress tab for now.
  static const stats = progress;

  /// Design-system gallery, debug builds only.
  static const devGallery = '/dev/gallery';

  /// In-app form of the quick-log deep links (`daab://log/expense` etc.).
  static String log(String slug) => '/log/$slug';
}
