import 'profile.dart';

/// Access to the user's `profiles` row (program start, city, USD rate).
abstract interface class ProfileRepository {
  /// Cached profile, or a sensible default if never fetched.
  Profile current();

  /// Pulls the row from Supabase (falls back to cache offline).
  Future<Profile> refresh();

  /// Optimistic update: cache now, sync in background.
  Future<Profile> update(Profile profile);
}
