import 'dart:developer' as developer;

import '../../domain/repositories/account_repository.dart';
import '../datasources/remote/firebase_account_datasource.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._remoteDataSource);

  final FirebaseAccountDataSource _remoteDataSource;

  @override
  Future<String?> signIn() async {
    try {
      return await _remoteDataSource.signIn();
    } catch (error, stackTrace) {
      _logFailure('Falha ao autenticar no Firebase', error, stackTrace);
      return null;
    }
  }

  @override
  Future<bool> saveAccount({
    required String name,
    required String email,
  }) async {
    final userId = await signIn();
    if (userId == null) return false;

    try {
      await _remoteDataSource.saveAccount(userId, name: name, email: email);
      return true;
    } catch (error, stackTrace) {
      _logFailure('Falha ao salvar a conta no Firebase', error, stackTrace);
      return false;
    }
  }

  void _logFailure(String message, Object error, StackTrace stackTrace) {
    developer.log(
      message,
      name: 'AccountRepositoryImpl',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
