import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'core/di/app_dependencies.dart';
import 'core/firebase/firebase_initializer.dart';
import 'core/network/connectivity_status.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseInitializer.initialize();

  _syncPendingData();
  ConnectivityStatus.onChanged
      .where((isOnline) => isOnline)
      .listen((_) => _syncPendingData());

  runApp(const NutriScanApp());
}

void _syncPendingData() {
  unawaited(AppDependencies.profileRepository.syncAccount());
  unawaited(AppDependencies.productRepository.syncContributions());
}
