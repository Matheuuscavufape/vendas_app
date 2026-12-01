import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:vendas_app/src/application/helpers/currency_helper.dart';
import 'package:vendas_app/src/data/datasources/local/order/order_memory_local_datasource.dart';
import 'package:vendas_app/src/data/datasources/local/product/product_memory_local_datasource.dart';
import 'package:vendas_app/src/data/repositories/order/order_repository_impl.dart';
import 'package:vendas_app/src/data/repositories/product/product_repository_impl.dart';
import 'package:vendas_app/src/features/cart/cart_viewmodel.dart';
import 'package:vendas_app/src/features/cart/widgets/cart_item_card.dart';
import 'package:vendas_app/src/features/home/home_page.dart';
import 'package:vendas_app/src/features/home/widgets/product_card.dart';
import 'package:vendas_app/src/features/order/order_detail_page.dart';
import 'package:vendas_app/src/features/product/product_viewmodel.dart';
import 'package:vendas_app/src/models/client_model.dart';
import 'package:vendas_app/src/models/cart_item_model.dart';
import 'package:vendas_app/src/models/order_model.dart';
import 'package:vendas_app/src/models/product_model.dart';

Future<ProductViewModel> createProducts(List<ProductModel> products) async {
  final datasource = ProductMemoryLocalDatasource();
  for (final product in await datasource.getAll()) {
    await datasource.delete(product.id);
  }
  for (final product in products) {
    await datasource.add(product);
  }
  final viewModel = ProductViewModel(ProductRepositoryImpl(datasource));
  await viewModel.loadProducts();
  return viewModel;
}

void main() {
  testWidgets('controles de quantidade cabem em tela estreita', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cart = CartViewModel(OrderRepositoryImpl(OrderMemoryLocalDatasource()));
    addTearDown(cart.dispose);
    final product = ProductModel(name: 'Notebook', price: 2500, imageUrl: '');
    cart.addToCart(product);
    cart.addToCart(product);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: CartItemCard(item: CartItem(product: product, quantity: 2)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.add));
    expect(cart.items.single.quantity, 3);
  });

  final mouse = ProductModel(name: 'Mouse', price: 50, imageUrl: '', category: 'Informática');
  final keyboard = ProductModel(name: 'Teclado', price: 150, imageUrl: '', category: 'Informática');
  final chair = ProductModel(name: 'Cadeira', price: 80, imageUrl: '', category: 'Móveis');
  final client = ClientModel(name: 'Ana', email: 'ana@example.com', phone: '11999990000');

  test('ordenação é mantida ao filtrar, recarregar e alterar favoritos', () async {
    final vm = await createProducts([keyboard, chair, mouse]);
    await vm.loadProducts();
    addTearDown(vm.dispose);

    vm.sortByPrice(ascending: false);
    vm.filterByCategory('Informática');
    expect(vm.products.map((p) => p.name), ['Teclado', 'Mouse']);
    await vm.toggleFavorite(mouse.id);
    expect(vm.products.map((p) => p.name), ['Teclado', 'Mouse']);
    vm.filterByCategory('Todos');
    expect(vm.products.map((p) => p.name), ['Teclado', 'Cadeira', 'Mouse']);
    await vm.loadProducts();
    expect(vm.products.map((p) => p.name), ['Teclado', 'Cadeira', 'Mouse']);

    vm.filterByCategory('Favoritos');
    expect(vm.products.single.id, mouse.id);
    await vm.toggleFavorite(mouse.id);
    expect(vm.products, isEmpty);
    expect(vm.currentCategory, 'Favoritos');
    expect(vm.categories, contains('Favoritos'));
  });

  testWidgets('grade, quatro opções do SimpleDialog e cancelamento', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final vm = await createProducts([keyboard, chair, mouse]);
    await vm.loadProducts();
    final cart = CartViewModel(OrderRepositoryImpl(OrderMemoryLocalDatasource()));
    addTearDown(vm.dispose);
    addTearDown(cart.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: vm),
          ChangeNotifierProvider.value(value: cart),
        ],
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);
    final grid = tester.widget<GridView>(find.byType(GridView));
    expect((grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount, 2);

    for (final option in {
      'Nome (A-Z)': ['Cadeira', 'Mouse', 'Teclado'],
      'Nome (Z-A)': ['Teclado', 'Mouse', 'Cadeira'],
      'Preço (menor para maior)': ['Mouse', 'Cadeira', 'Teclado'],
      'Preço (maior para menor)': ['Teclado', 'Cadeira', 'Mouse'],
    }.entries) {
      await tester.tap(find.byTooltip('Ordenar produtos'));
      await tester.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsOneWidget);
      expect(find.byType(SimpleDialogOption), findsNWidgets(4));
      await tester.tap(find.text(option.key));
      await tester.pumpAndSettle();
      expect(tester.widgetList<ProductCard>(find.byType(ProductCard)).map((c) => c.product.name), option.value);
    }
    final previous = vm.sortOrder;
    await tester.tap(find.byTooltip('Ordenar produtos'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(vm.sortOrder, previous);
    expect(vm.products.map((p) => p.name), ['Teclado', 'Cadeira', 'Mouse']);
    await tester.drag(find.byType(ListView), const Offset(-250, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Informática'));
    await tester.pumpAndSettle();
    expect(tester.widgetList<ProductCard>(find.byType(ProductCard)).map((c) => c.product.name), ['Teclado', 'Mouse']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favorito alterna tooltip e não adiciona ao carrinho', (tester) async {
    final vm = await createProducts([mouse]);
    await vm.loadProducts();
    final cart = CartViewModel(OrderRepositoryImpl(OrderMemoryLocalDatasource()));
    addTearDown(vm.dispose);
    addTearDown(cart.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: vm,
        child: MaterialApp(
          home: Scaffold(
            body: Consumer<ProductViewModel>(
              builder: (context, products, _) => SizedBox(
                width: 200,
                height: 260,
                child: ProductCard(product: products.products.single, productViewModel: products, cartViewModel: cart),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.image), findsOneWidget);
    await tester.tap(find.byTooltip('Adicionar aos favoritos'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remover dos favoritos'), findsOneWidget);
    expect(cart.items, isEmpty);
    await tester.tap(find.byTooltip('Remover dos favoritos'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Adicionar aos favoritos'), findsOneWidget);
    await tester.tap(find.byTooltip('Adicionar ao carrinho'));
    await tester.pumpAndSettle();
    expect(cart.items.single.product.id, mouse.id);
    expect(cart.items.single.quantity, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('falha real de carregamento da imagem apresenta ícone alternativo', (tester) async {
    final product = mouse.copyWith(imageUrl: 'https://example.com/imagem-indisponivel.jpg');
    final vm = await createProducts([product]);
    await vm.loadProducts();
    final cart = CartViewModel(OrderRepositoryImpl(OrderMemoryLocalDatasource()));
    addTearDown(vm.dispose);
    addTearDown(cart.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 200,
            height: 260,
            child: ProductCard(product: product, productViewModel: vm, cartViewModel: cart),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.broken_image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pedido finalizado tem dois produtos, quantidade 2 e tabela acessível', (tester) async {
    final repository = OrderRepositoryImpl(OrderMemoryLocalDatasource());
    final cart = CartViewModel(repository);
    addTearDown(cart.dispose);
    cart.addToCart(mouse);
    cart.addToCart(mouse);
    cart.addToCart(keyboard);
    cart.selectClient(client);
    final order = await cart.checkout();
    expect((await repository.getAll()).single.id, order.id);
    expect(order.items.length, 2);
    expect(order.items.first.quantity, 2);
    expect(order.items.map((i) => i.total), [100, 150]);
    expect(order.totalAmount, 250);

    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          settings: RouteSettings(arguments: OrderModel.fromMap(order.toMap())),
          builder: (_) => const OrderDetailPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final table = tester.widget<DataTable>(find.byType(DataTable));
    expect(table.rows.length, 2);
    expect(table.columns.map((c) => (c.label as Text).data), ['Produto', 'Quantidade', 'Preço Unitário', 'Subtotal']);
    expect(find.text('Nome: Ana'), findsOneWidget);
    expect(find.text('E-mail: ana@example.com'), findsOneWidget);
    expect(find.text('Telefone: 11999990000'), findsOneWidget);
    expect(find.text(CurrencyHelper.format(100)), findsOneWidget);
    final horizontal = find.byWidgetPredicate(
      (w) => w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
    );
    await tester.drag(horizontal, const Offset(-500, 0));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(CurrencyHelper.format(250)));
    await tester.pumpAndSettle();
    expect(find.text(CurrencyHelper.format(250)).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
