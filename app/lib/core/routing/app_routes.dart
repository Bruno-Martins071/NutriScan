import 'package:flutter/widgets.dart';

import '../../features/allergen_check/presentation/pages/manual_ingredients_page.dart';
import '../../features/history/presentation/pages/history_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../di/app_dependencies.dart';

abstract final class AppRoutes {
  static const String home = '/';
  static const String profile = '/profile';
  static const String history = '/history';
  static const String manualIngredients = '/ingredients/manual';

  static Map<String, WidgetBuilder> get routes => {
    home: (_) => HomePage(repository: AppDependencies.profileRepository),
    profile: (_) => ProfilePage(repository: AppDependencies.profileRepository),
    history: (_) => HistoryPage(repository: AppDependencies.historyRepository),
    manualIngredients: (_) => const ManualIngredientsPage(),
  };
}
