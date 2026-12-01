import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../domain/entities/product.dart';
import '../../models/product_model.dart';
import 'shared_product_datasource.dart';

class FirestoreProductDataSource implements SharedProductDataSource {
  static const String _collection = 'products';
  static const Duration _timeout = Duration(seconds: 10);

  CollectionReference<Map<String, dynamic>> get _products =>
      FirebaseFirestore.instance.collection(_collection);

  @override
  Future<Product?> findByBarcode(String barcode) async {
    final snapshot = await _products.doc(barcode).get().timeout(_timeout);
    final data = snapshot.data();
    return data == null ? null : ProductModel.fromFirestore(barcode, data);
  }

  @override
  Future<void> save(Product product, {required String contributorId}) {
    return _products.doc(product.barcode).set({
      ...ProductModel.toFirestore(product),
      'contributorId': contributorId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
