import 'package:flutter/widgets.dart';

import '../../features/history/presentation/pages/history_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../di/app_dependencies.dart';

abstract final class AppRoutes {
  static const String home = '/';
  static const String profile = '/profile';
  static const String history = '/history';

  static Map<String, WidgetBuilder> get routes => {
    home: (_) => HomePage(
      repository: AppDependencies.profileRepository,
      checkBarcode: AppDependencies.checkBarcodeAllergens.call,
      submitIngredients: AppDependencies.contributeProductIngredients.call,
      findTypedAllergens: AppDependencies.findTypedAllergens.call,
      breakdownIngredients: AppDependencies.breakdownIngredients.call,
    ),
    profile: (_) => ProfilePage(repository: AppDependencies.profileRepository),
    history: (_) => HistoryPage(
      repository: AppDependencies.historyRepository,
      checkBarcode: (barcode) =>
          AppDependencies.checkBarcodeAllergens(barcode, record: false),
      profileRepository: AppDependencies.profileRepository,
      submitIngredients: AppDependencies.contributeProductIngredients.call,
      findTypedAllergens: AppDependencies.findTypedAllergens.call,
      breakdownIngredients: AppDependencies.breakdownIngredients.call,
    ),
  };
}
