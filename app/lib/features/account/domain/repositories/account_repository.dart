abstract interface class AccountRepository {
  Future<String?> signIn();

  Future<void> saveAccount({required String name, required String email});
}
