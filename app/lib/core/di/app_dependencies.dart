import '../../features/allergen_check/data/repositories/allergen_repository_impl.dart';
import '../../features/allergen_check/domain/usecases/check_barcode_allergens.dart';
import '../../features/allergen_check/domain/usecases/check_product_allergens.dart';
import '../../features/history/data/datasources/local/history_local_datasource.dart';
import '../../features/history/data/repositories/history_repository_impl.dart';
import '../../features/history/domain/repositories/history_repository.dart';
import '../../features/history/domain/usecases/record_scan.dart';
import '../../features/product/data/datasources/local/product_local_datasource.dart';
import '../../features/product/data/datasources/remote/open_food_facts_datasource.dart';
import '../../features/product/data/repositories/product_repository_impl.dart';
import '../../features/product/domain/repositories/product_repository.dart';
import '../../features/profile/data/datasources/local/profile_local_datasource.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';

abstract final class AppDependencies {
  static final ProfileRepository profileRepository = ProfileRepositoryImpl(
    ProfileLocalDataSource(),
  );

  static final HistoryRepository historyRepository = HistoryRepositoryImpl(
    HistoryLocalDataSource(),
  );

  static final ProductRepository productRepository = ProductRepositoryImpl(
    ProductLocalDataSource(),
    OpenFoodFactsDataSource(),
  );

  static final CheckBarcodeAllergens checkBarcodeAllergens =
      CheckBarcodeAllergens(
        productRepository,
        CheckProductAllergens(profileRepository, AllergenRepositoryImpl()),
        RecordScan(historyRepository),
      );
}
