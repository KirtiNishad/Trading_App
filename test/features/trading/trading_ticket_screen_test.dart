import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/data/model/holding.dart';
import 'package:trading_app/data/model/order.dart';
import 'package:trading_app/data/model/price_tick.dart';
import 'package:trading_app/data/model/stock.dart';
import 'package:trading_app/data/model/wallet.dart';
import 'package:trading_app/data/repositories/market_repository.dart';
import 'package:trading_app/data/repositories/trading_repository.dart';
import 'package:trading_app/features/market/view_model/market_bloc.dart';
import 'package:trading_app/features/market/view_model/market_event.dart';
import 'package:trading_app/features/trading/bloc/trading_bloc.dart';
import 'package:trading_app/features/trading/bloc/trading_event.dart';
import 'package:trading_app/features/trading/view/order_confirmation_screen.dart';
import 'package:trading_app/features/trading/view/trading_ticket_screen.dart';

class _FakeMarketRepository implements MarketRepository {
  final Map<String, int> _prices;
  final StreamController<PriceTick> _controller =
      StreamController<PriceTick>.broadcast();

  _FakeMarketRepository(Map<String, int> initialPrices)
      : _prices = Map<String, int>.from(initialPrices);

  void emitTick(String symbol, int newPricePaise) {
    final prev = _prices[symbol] ?? newPricePaise;
    _prices[symbol] = newPricePaise;
    _controller.add(
      PriceTick(
        symbol: symbol,
        previousPricePaise: prev,
        currentPricePaise: newPricePaise,
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  Map<String, int> getCurrentPrices() => Map.unmodifiable(_prices);

  @override
  int? getPrice(String symbol) => _prices[symbol];

  @override
  List<Stock> getStocks() => AppConstants.stocks;

  @override
  Stream<PriceTick> get priceStream => _controller.stream;

  @override
  Duration get tickInterval => const Duration(milliseconds: 1500);

  @override
  void setTickInterval(Duration tickInterval) {}

  @override
  void startFeed({Duration? tickInterval}) {}

  Future<void> dispose() => _controller.close();
}

class _FakeTradingRepository implements TradingRepository {
  Wallet _wallet = const Wallet(balancePaise: 500000); // ₹5,000.00
  final List<Holding> _holdings = [];
  final List<Order> _orders = [];
  final _FakeMarketRepository _marketRepository;

  _FakeTradingRepository(this._marketRepository);

  @override
  Future<void> initialize() async {}

  @override
  Wallet getWallet() => _wallet;

  @override
  List<Holding> getHoldings() => List.unmodifiable(_holdings);

  @override
  List<Order> getOrders() => List.unmodifiable(_orders);

  @override
  Future<Order> buy({required String symbol, required int quantity}) async {
    final ltp = _marketRepository.getPrice(symbol)!;
    final total = ltp * quantity;
    _wallet = _wallet.copyWith(balancePaise: _wallet.balancePaise - total);
    _holdings.add(Holding(symbol: symbol, quantity: quantity, averagePricePaise: ltp));
    final order = Order(
      id: 'ORD-1',
      symbol: symbol,
      side: OrderSide.buy,
      quantity: quantity,
      executionPricePaise: ltp,
      totalPaise: total,
      createdAt: DateTime(2026, 12, 4, 10, 0),
    );
    _orders.insert(0, order);
    return order;
  }

  @override
  Future<Order> sell({required String symbol, required int quantity}) {
    throw UnimplementedError();
  }

  @override
  Future<void> close() async {}
}

void main() {
  testWidgets(
      'validates fractional/negative/zero/insufficient balance and navigates to confirmation on submit',
      (tester) async {
    final marketRepo = _FakeMarketRepository({'RELIANCE': 150000}); // ₹1,500.00
    final tradingRepo = _FakeTradingRepository(marketRepo);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => MarketBloc(repository: marketRepo)
              ..add(const MarketStarted()),
          ),
          BlocProvider(
            create: (_) => TradingBloc(tradingRepository: tradingRepo)
              ..add(const LoadTradingData()),
          ),
        ],
        child: const MaterialApp(
          home: TradingTicketScreen(symbol: 'RELIANCE'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final qtyField = find.byType(TextField);

    // Fractional quantity blocked.
    await tester.enterText(qtyField, '1.5');
    await tester.pump();
    expect(
      find.text('Enter a whole number (fractional quantities are not allowed).'),
      findsOneWidget,
    );

    // Negative / zero blocked.
    await tester.enterText(qtyField, '-2');
    await tester.pump();
    expect(find.text('Quantity must be greater than zero.'), findsOneWidget);

    await tester.enterText(qtyField, '0');
    await tester.pump();
    expect(find.text('Quantity must be greater than zero.'), findsOneWidget);

    // Exceeds ₹5,000.00 balance (4 * ₹1,500 = ₹6,000).
    await tester.enterText(qtyField, '4');
    await tester.pump();
    expect(find.text('Insufficient wallet balance.'), findsOneWidget);

    // Live LTP updates projected order value.
    await tester.enterText(qtyField, '2');
    await tester.pump();
    expect(find.text('₹3,000.00'), findsOneWidget);

    marketRepo.emitTick('RELIANCE', 160000);
    await tester.pump();
    await tester.pump();
    expect(find.text('₹3,200.00'), findsOneWidget);

    // Submit valid order -> navigates to OrderConfirmationScreen.
    final submitButton = find.text('BUY RELIANCE');
    await tester.scrollUntilVisible(
      submitButton,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.byType(OrderConfirmationScreen), findsOneWidget);
    expect(find.text('Order Executed'), findsOneWidget);

    await marketRepo.dispose();
  });
}
