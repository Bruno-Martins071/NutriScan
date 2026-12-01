import 'package:nutriscan/features/account/domain/repositories/account_repository.dart';

class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository({this.userId = 'user-1'});

  String? userId;
  bool failOnSave = false;
  final List<({String name, String email})> savedAccounts = [];

  @override
  Future<String?> signIn() async => userId;

  @override
  Future<bool> saveAccount({
    required String name,
    required String email,
  }) async {
    if (failOnSave) return false;
    savedAccounts.add((name: name, email: email));
    return true;
  }
}
