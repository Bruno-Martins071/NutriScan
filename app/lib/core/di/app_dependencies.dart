import '../../features/account/data/datasources/remote/firebase_account_datasource.dart';
import '../../features/account/data/repositories/account_repository_impl.dart';
import '../../features/account/domain/repositories/account_repository.dart';
import '../../features/allergen_check/data/repositories/allergen_repository_impl.dart';
import '../../features/allergen_check/domain/usecases/breakdown_ingredients.dart';
import '../../features/allergen_check/domain/usecases/check_barcode_allergens.dart';
import '../../features/allergen_check/domain/usecases/check_product_allergens.dart';
import '../../features/allergen_check/domain/usecases/contribute_product_ingredients.dart';
import '../../features/allergen_check/domain/usecases/find_typed_allergens.dart';
import '../../features/history/data/datasources/local/history_local_datasource.dart';
import '../../features/history/data/repositories/history_repository_impl.dart';
import '../../features/history/domain/repositories/history_repository.dart';
import '../../features/history/domain/usecases/record_scan.dart';
import '../../features/product/data/datasources/local/product_local_datasource.dart';
import '../../features/product/data/datasources/local/product_seed_datasource.dart';
import '../../features/product/data/datasources/remote/firestore_product_datasource.dart';
import '../../features/product/data/datasources/remote/open_food_facts_datasource.dart';
import '../../features/product/data/repositories/product_repository_impl.dart';
import '../../features/product/domain/repositories/product_repository.dart';
import '../../features/profile/data/datasources/local/profile_local_datasource.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/repositories/profile_repository.dart';

abstract final class AppDependencies {
  static final AccountRepository accountRepository = AccountRepositoryImpl(
    FirebaseAccountDataSource(),
  );

  static final ProfileRepository profileRepository = ProfileRepositoryImpl(
    ProfileLocalDataSource(),
    accountRepository,
  );

  static final HistoryRepository historyRepository = HistoryRepositoryImpl(
    HistoryLocalDataSource(),
  );

  static final ProductRepository productRepository = ProductRepositoryImpl(
    ProductLocalDataSource(seed: ProductSeedDataSource()),
    OpenFoodFactsDataSource(),
    FirestoreProductDataSource(),
    accountRepository,
  );

  static final AllergenRepositoryImpl allergenRepository =
      AllergenRepositoryImpl();

  static final CheckProductAllergens checkProductAllergens =
      CheckProductAllergens(profileRepository, allergenRepository);

  static final CheckBarcodeAllergens checkBarcodeAllergens =
      CheckBarcodeAllergens(
        productRepository,
        checkProductAllergens,
        RecordScan(historyRepository),
      );

  static final BreakdownIngredients breakdownIngredients = BreakdownIngredients(
    profileRepository,
    allergenRepository,
    checkProductAllergens,
  );

  static final FindTypedAllergens findTypedAllergens = FindTypedAllergens(
    profileRepository,
    checkProductAllergens,
  );

  static final ContributeProductIngredients contributeProductIngredients =
      ContributeProductIngredients(productRepository, checkBarcodeAllergens);
}
