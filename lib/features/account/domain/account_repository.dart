/// The account itself (not its data): currently only deletion (N5).
abstract interface class AccountRepository {
  /// Deletes the signed-in user and every row they own on the server, in
  /// one transaction (`public.delete_my_account()`). Throws on failure, in
  /// which case nothing was deleted.
  Future<void> deleteAccount();
}
