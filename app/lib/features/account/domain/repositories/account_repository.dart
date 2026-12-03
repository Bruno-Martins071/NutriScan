abstract interface class AccountRepository {
  Future<String?> signIn();

  Future<bool> saveAccount({required String name, required String email});
}
