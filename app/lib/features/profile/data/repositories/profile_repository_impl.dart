import 'dart:async';
import 'dart:developer' as developer;

import '../../../account/domain/repositories/account_repository.dart';
import '../../domain/entities/allergy.dart';
import '../../domain/entities/restriction_suggestion.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/local/profile_local_datasource.dart';
import '../datasources/local/restriction_suggestions.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._localDataSource, this._accountRepository);

  final ProfileLocalDataSource _localDataSource;
  final AccountRepository _accountRepository;
  Future<void> _pendingSync = Future.value();

  @override
  Future<List<Allergy>> getDefaultAllergies() =>
      _localDataSource.getDefaultAllergies();

  @override
  Future<List<RestrictionSuggestion>> getRestrictionSuggestions() async =>
      restrictionSuggestions;

  @override
  Future<UserProfile?> getProfile() => _localDataSource.getProfile();

  @override
  Future<UserProfile> saveProfile(UserProfile profile) async {
    final saved = await _localDataSource.saveProfile(profile);
    unawaited(syncAccount());
    return saved;
  }

  @override
  Future<void> syncAccount() {
    return _pendingSync = _pendingSync.then((_) => _syncPendingAccount());
  }

  Future<void> _syncPendingAccount() async {
    try {
      final pending = await _localDataSource.getProfilePendingAccountSync();
      if (pending == null) return;

      final isSynced = await _accountRepository.saveAccount(
        name: pending.name,
        email: pending.email,
      );
      if (isSynced) await _localDataSource.markAccountSynced(pending);
    } catch (error, stackTrace) {
      developer.log(
        'Falha ao sincronizar a conta',
        name: 'ProfileRepositoryImpl',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
