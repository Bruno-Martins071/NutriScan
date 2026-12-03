// Gera assets/data/products_seed.json, a base de produtos embutida no app.
//
// Uso (na pasta app/):
//   dart run tool/generate_product_seed.dart [quantidade]
//
// Os códigos vêm dos produtos brasileiros (GS1 789/790) mais escaneados no
// Open Food Facts. Cada produto é consultado pelo mesmo OpenFoodFactsDataSource
// que o app usa online e só entra na base se tiver ingredientes e alergênicos
// declarados, ou seja, se a consulta online também poderia classificá-lo.
// Dados: Open Food Facts, licença ODbL 1.0.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:nutriscan/features/product/data/datasources/remote/open_food_facts_datasource.dart';
import 'package:nutriscan/features/product/data/models/product_model.dart';
import 'package:nutriscan/features/product/domain/entities/product.dart';

const _outputPath = 'assets/data/products_seed.json';
const _userAgent = 'NutriScan/1.0.0';
const _pageSize = 100;
const _maxCandidates = 2000;
// O Open Food Facts limita a consulta de produtos a 100 por minuto.
const _requestInterval = Duration(milliseconds: 650);
const _maxAttempts = 4;

Future<void> main(List<String> args) async {
  final target = args.isEmpty ? 300 : int.parse(args.first);
  final client = http.Client();
  final openFoodFacts = OpenFoodFactsDataSource(client: client);
  final products = <Product>[];
  var checked = 0;

  try {
    await for (final barcode in _popularBrazilianBarcodes(client)) {
      if (products.length >= target || checked >= _maxCandidates) break;
      checked++;

      final started = DateTime.now();
      final found = await _retry(() => openFoodFacts.findByBarcode(barcode));
      final elapsed = DateTime.now().difference(started);
      if (elapsed < _requestInterval) {
        await Future<void>.delayed(_requestInterval - elapsed);
      }
      if (found == null || !found.hasDeclaredTags) continue;
      if (found.product.ingredientsText.trim().isEmpty) continue;

      products.add(found.product);
      stdout.writeln(
        '[${products.length}/$target] $barcode ${found.product.name}',
      );
    }
  } finally {
    client.close();
  }

  await _write(products);
  stdout.writeln(
    'Pronto: ${products.length} produtos de $checked consultados em $_outputPath',
  );
}

Stream<String> _popularBrazilianBarcodes(http.Client client) async* {
  final seen = <String>{};
  for (var page = 1; ; page++) {
    final uri = Uri.https('search.openfoodfacts.org', '/search', {
      'q': 'countries:"en:brazil" AND (code:789* OR code:790*)',
      'fields': 'code',
      'sort_by': '-unique_scans_n',
      'page_size': '$_pageSize',
      'page': '$page',
    });
    final body = await _retry(() async {
      final response = await client.get(
        uri,
        headers: {'User-Agent': _userAgent},
      );
      if (response.statusCode != 200) {
        throw HttpException('busca respondeu ${response.statusCode}');
      }
      return jsonDecode(utf8.decode(response.bodyBytes));
    });

    final hits = (body as Map<String, dynamic>)['hits'] as List;
    if (hits.isEmpty) return;
    for (final hit in hits) {
      final code = (hit as Map<String, dynamic>)['code'];
      if (code is String && RegExp(r'^\d{8,14}$').hasMatch(code)) {
        if (seen.add(code)) yield code;
      }
    }
  }
}

Future<T> _retry<T>(Future<T> Function() action) async {
  for (var attempt = 1; ; attempt++) {
    try {
      return await action();
    } catch (error) {
      if (attempt >= _maxAttempts) rethrow;
      stderr.writeln('Tentativa $attempt falhou ($error); repetindo');
      await Future<void>.delayed(Duration(seconds: 5 * attempt));
    }
  }
}

Future<void> _write(List<Product> products) async {
  final now = DateTime.now().toUtc();
  // Ano, mês, dia, hora e minuto: cada geração é uma versão nova, e o app
  // recarrega a base na próxima abertura.
  final version = [
    now.year,
    now.month,
    now.day,
    now.hour,
    now.minute,
  ].map(_twoDigits).join();
  final buffer = StringBuffer()
    ..writeln('{')
    ..writeln('  "version": "$version",')
    ..writeln(
      '  "source": "Open Food Facts - https://world.openfoodfacts.org",',
    )
    ..writeln('  "license": "Open Database License (ODbL) 1.0",')
    ..writeln('  "products": [');
  for (var i = 0; i < products.length; i++) {
    final separator = i == products.length - 1 ? '' : ',';
    buffer.writeln(
      '    ${jsonEncode(ProductModel.toJson(products[i]))}$separator',
    );
  }
  buffer
    ..writeln('  ]')
    ..writeln('}');

  final file = File(_outputPath);
  await file.parent.create(recursive: true);
  await file.writeAsString(buffer.toString());
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
