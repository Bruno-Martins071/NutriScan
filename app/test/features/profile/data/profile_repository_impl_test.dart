import 'package:flutter_test/flutter_test.dart';
import 'package:nutriscan/features/profile/data/datasources/local/profile_database.dart';
import 'package:nutriscan/features/profile/data/datasources/local/profile_local_datasource.dart';
import 'package:nutriscan/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:nutriscan/features/profile/domain/entities/user_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../account/fakes/fake_account_repository.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late FakeAccountRepository account;
  late ProfileRepositoryImpl repository;

  setUp(() async {
    final database = await ProfileDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);
    account = FakeAccountRepository();
    repository = ProfileRepositoryImpl(
      ProfileLocalDataSource(openDatabase: () async => database),
      account,
    );
  });

  test('salva o e-mail no aparelho e vincula nome e e-mail à conta', () async {
    await repository.saveProfile(
      const UserProfile(name: 'Ana', email: 'ana@email.com'),
    );
    await repository.syncAccount();
    final profile = await repository.getProfile();

    expect(profile!.email, 'ana@email.com');
    expect(account.savedAccounts, [(name: 'Ana', email: 'ana@email.com')]);
  });

  test('reenvia a conta que falhou e não repete a já sincronizada', () async {
    account.failOnSave = true;
    await repository.saveProfile(
      const UserProfile(name: 'Ana', email: 'ana@email.com'),
    );
    await repository.syncAccount();
    expect(account.savedAccounts, isEmpty);

    account.failOnSave = false;
    await repository.syncAccount();
    await repository.syncAccount();

    expect(account.savedAccounts, [(name: 'Ana', email: 'ana@email.com')]);
  });

  test('alterar o perfil deixa a conta pendente de novo', () async {
    final saved = await repository.saveProfile(
      const UserProfile(name: 'Ana', email: 'ana@email.com'),
    );
    await repository.syncAccount();

    await repository.saveProfile(saved.copyWith(name: 'Ana Maria'));
    await repository.syncAccount();

    expect(account.savedAccounts.last, (
      name: 'Ana Maria',
      email: 'ana@email.com',
    ));
  });

  test('atualiza o banco da versão 1 sem perder o perfil', () async {
    final path =
        '${await databaseFactoryFfi.getDatabasesPath()}/profile_upgrade_test.db';
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));

    final legacy = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE users (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL DEFAULT '',
              avatar_color INTEGER NOT NULL DEFAULT 0,
              warn_about_traces INTEGER NOT NULL DEFAULT 1,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE allergies (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              code TEXT UNIQUE,
              name TEXT NOT NULL,
              is_custom INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE user_allergies (
              user_id INTEGER NOT NULL,
              allergy_id INTEGER NOT NULL,
              PRIMARY KEY (user_id, allergy_id)
            )
          ''');
          await db.insert('users', {
            'name': 'Ana',
            'created_at': '2026-11-10',
            'updated_at': '2026-11-10',
          });
        },
      ),
    );
    await legacy.close();

    final upgraded = await ProfileDatabase.open(
      factory: databaseFactoryFfi,
      path: path,
    );
    addTearDown(upgraded.close);
    final profile = await ProfileLocalDataSource(
      openDatabase: () async => upgraded,
    ).getProfile();

    expect(profile!.name, 'Ana');
    expect(profile.email, '');
  });
}
