import 'package:nutriscan/features/account/domain/repositories/account_repository.dart';

class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository({this.userId = 'user-1'});

  String? userId;
  final List<({String name, String email})> savedAccounts = [];

  @override
  Future<String?> signIn() async => userId;

  @override
  Future<void> saveAccount({
    required String name,
    required String email,
  }) async {
    savedAccounts.add((name: name, email: email));
  }
}
