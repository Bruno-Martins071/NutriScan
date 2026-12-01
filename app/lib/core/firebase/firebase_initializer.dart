import 'dart:developer' as developer;

import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';

abstract final class FirebaseInitializer {
  static Future<void> initialize() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (error, stackTrace) {
      developer.log(
        'Firebase indisponível; o app segue só com os dados locais',
        name: 'FirebaseInitializer',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
