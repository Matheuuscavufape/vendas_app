import 'dart:async';
import 'dart:io';

import 'package:cbl_flutter/cbl_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vendas_app/src/data/datasources/local/category/category_couchbase_local_datasource.dart';
import 'package:vendas_app/src/data/datasources/local/client/client_couchbase_local_datasource.dart';
import 'package:vendas_app/src/data/datasources/local/order/order_couchbase_local_datasource.dart';
import 'package:vendas_app/src/data/datasources/local/product/product_couchbase_local_datasource.dart';
import 'package:vendas_app/src/data/repositories/order/order_repository_impl.dart';
import 'package:vendas_app/src/data/repositories/product/product_repository_impl.dart';
import 'package:vendas_app/src/features/cart/cart_viewmodel.dart';
import 'package:vendas_app/src/features/product/product_viewmodel.dart';
import 'package:vendas_app/src/models/category_model.dart';
import 'package:vendas_app/src/models/client_model.dart';
import 'package:vendas_app/src/models/order_model.dart';
import 'package:vendas_app/src/models/product_model.dart';
import 'package:vendas_app/src/services/couchbase_service.dart';

Future<void> verifyChanges<T>({
  required Stream<List<T>> stream,
  required Future<void> Function() add,
  required Future<void> Function() update,
  required Future<void> Function() delete,
  required Map<String, dynamic> Function(T) toMap,
  required T original,
  required T changed,
}) async {
  final iterator = StreamIterator(stream);
  const timeout = Duration(seconds: 10);
  try {
    expect(await iterator.moveNext().timeout(timeout), isTrue);
    expect(iterator.current, isEmpty);
    await add();
    expect(await iterator.moveNext().timeout(timeout), isTrue);
    expect(toMap(iterator.current.single), toMap(original));
    await update();
    expect(await iterator.moveNext().timeout(timeout), isTrue);
    expect(toMap(iterator.current.single), toMap(changed));
    await delete();
    expect(await iterator.moveNext().timeout(timeout), isTrue);
    expect(iterator.current, isEmpty);
  } finally {
    await iterator.cancel();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late CouchbaseService service;
  late ClientCouchbaseLocalDatasource clients;
  late CategoryCouchbaseLocalDatasource categories;
  late ProductCouchbaseLocalDatasource products;
  late OrderCouchbaseLocalDatasource orders;

  final client = ClientModel(name: 'Ana', email: 'ana@example.com', phone: '11999990000');
  final category = CategoryModel(name: 'Informática');
  final product = ProductModel(name: 'Teclado', price: 125.50, imageUrl: '', category: category.name);
  final order = OrderModel(
    client: client,
    items: [OrderItem(product: product, quantity: 3)],
    date: DateTime(2026, 12, 7, 14, 30),
  );

  Future<void> open() async {
    service = CouchbaseService(databaseName: 'persistence_test', directory: directory.path);
    await service.init();
    clients = ClientCouchbaseLocalDatasource(service);
    categories = CategoryCouchbaseLocalDatasource(service);
    products = ProductCouchbaseLocalDatasource(service);
    orders = OrderCouchbaseLocalDatasource(service);
  }

  Future<void> reopen() async {
    await service.close();
    await open();
  }

  setUpAll(() async {
    await CouchbaseLiteFlutter.init();
  });

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('vendas_app_persistence_');
    await open();
  });

  tearDown(() async {
    await service.close();
    await directory.delete(recursive: true);
  });

  testWidgets('prepara as quatro coleções na primeira abertura e permite reabrir', (_) async {
    expect(await clients.getAll(), isEmpty);
    expect(await categories.getAll(), isEmpty);
    expect(await products.getAll(), isEmpty);
    expect(await orders.getAll(), isEmpty);

    final database = service.database;
    await service.init();
    expect(identical(database, service.database), isTrue);

    await service.close();
    expect(() => service.database, throwsStateError);
    await service.close();
    await service.init();
    expect(await clients.getAll(), isEmpty);
  });

  testWidgets('cadastros, alterações e exclusões das quatro entidades sobrevivem à reabertura', (_) async {
    await clients.add(client);
    await categories.add(category);
    await products.add(product);
    await orders.add(order);
    await reopen();

    expect((await clients.getAll()).single.toMap(), client.toMap());
    expect((await categories.getAll()).single.toMap(), category.toMap());
    expect((await products.getAll()).single.toMap(), product.toMap());
    expect((await orders.getAll()).single.toMap(), order.toMap());

    final changedClient = client.copyWith(name: 'Ana Silva', phone: '11888880000');
    final changedCategory = category.copyWith(name: 'Periféricos');
    final changedProduct = product.copyWith(price: 150, category: changedCategory.name, isFavorite: true);
    final changedOrder = order.copyWith(
      client: changedClient,
      items: [OrderItem(product: changedProduct, quantity: 2)],
      date: DateTime(2026, 12, 8, 10),
    );
    await clients.update(changedClient);
    await categories.update(changedCategory);
    await products.update(changedProduct);
    await orders.update(changedOrder);
    await reopen();

    expect((await clients.getAll()).single.toMap(), changedClient.toMap());
    expect((await categories.getAll()).single.toMap(), changedCategory.toMap());
    expect((await products.getAll()).single.toMap(), changedProduct.toMap());
    expect((await orders.getAll()).single.toMap(), changedOrder.toMap());
    expect((await orders.getAll()).single.totalAmount, 300);

    await clients.delete(client.id);
    await categories.delete(category.id);
    await products.delete(product.id);
    await orders.delete(order.id);
    await reopen();

    expect(await clients.getAll(), isEmpty);
    expect(await categories.getAll(), isEmpty);
    expect(await products.getAll(), isEmpty);
    expect(await orders.getAll(), isEmpty);
  });

  testWidgets('cadastro de produto e checkout preservam o histórico completo da venda', (_) async {
    await clients.add(client);
    await categories.add(category);
    final catalog = ProductViewModel(ProductRepositoryImpl(products));
    final cart = CartViewModel(OrderRepositoryImpl(orders));
    addTearDown(catalog.dispose);
    addTearDown(cart.dispose);

    await catalog.addProduct(product);
    cart.selectClient(client);
    cart.addToCart(catalog.products.single);
    cart.addToCart(catalog.products.single);
    final secondProduct = ProductModel(name: 'Mouse', price: 49.90, imageUrl: '', category: category.name);
    await catalog.addProduct(secondProduct);
    cart.addToCart(secondProduct);
    final sale = await cart.checkout();

    await products.update(product.copyWith(price: 999));
    await clients.update(client.copyWith(name: 'Outro nome'));
    await products.delete(product.id);
    await products.delete(secondProduct.id);
    await clients.delete(client.id);
    await categories.delete(category.id);
    await reopen();

    final restored = (await orders.getAll()).single;
    expect(restored.id, sale.id);
    expect(restored.client.toMap(), client.toMap());
    expect(restored.date, sale.date);
    expect(restored.items.map((item) => item.quantity), [2, 1]);
    expect(restored.items.first.product.toMap(), product.toMap());
    expect(restored.items.last.product.toMap(), secondProduct.toMap());
    expect(restored.totalAmount, closeTo(300.90, 0.001));
  });

  testWidgets('as consultas observáveis notificam mudanças nas quatro coleções', (tester) async {
    await tester.runAsync(() async {
      final changedClient = client.copyWith(name: 'Ana Silva');
      await verifyChanges<ClientModel>(
        stream: clients.watchAll(),
        add: () => clients.add(client),
        update: () => clients.update(changedClient),
        delete: () => clients.delete(client.id),
        toMap: (item) => item.toMap(),
        original: client,
        changed: changedClient,
      );
      final changedCategory = category.copyWith(name: 'Periféricos');
      await verifyChanges<CategoryModel>(
        stream: categories.watchAll(),
        add: () => categories.add(category),
        update: () => categories.update(changedCategory),
        delete: () => categories.delete(category.id),
        toMap: (item) => item.toMap(),
        original: category,
        changed: changedCategory,
      );
      final changedProduct = product.copyWith(price: 175);
      await verifyChanges<ProductModel>(
        stream: products.watchAll(),
        add: () => products.add(product),
        update: () => products.update(changedProduct),
        delete: () => products.delete(product.id),
        toMap: (item) => item.toMap(),
        original: product,
        changed: changedProduct,
      );
      final changedOrder = order.copyWith(items: [OrderItem(product: product, quantity: 5)]);
      await verifyChanges<OrderModel>(
        stream: orders.watchAll(),
        add: () => orders.add(order),
        update: () => orders.update(changedOrder),
        delete: () => orders.delete(order.id),
        toMap: (item) => item.toMap(),
        original: order,
        changed: changedOrder,
      );
    });
  });
}
