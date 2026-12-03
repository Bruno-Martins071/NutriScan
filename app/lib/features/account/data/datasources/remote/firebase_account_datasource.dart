import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseAccountDataSource {
  static const String _collection = 'users';
  static const Duration _timeout = Duration(seconds: 10);

  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<String?> signIn() async {
    final user =
        _auth.currentUser ??
        (await _auth.signInAnonymously().timeout(_timeout)).user;
    return user?.uid;
  }

  Future<void> saveAccount(
    String userId, {
    required String name,
    required String email,
  }) async {
    await _auth.currentUser?.updateDisplayName(name).timeout(_timeout);
    await FirebaseFirestore.instance
        .collection(_collection)
        .doc(userId)
        .set({
          'name': name,
          'email': email,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true))
        .timeout(_timeout);
  }
}
