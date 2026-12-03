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
import 'package:trading_app/features/holdings/view/holdings_screen.dart';
import 'package:trading_app/features/market/view_model/market_bloc.dart';
import 'package:trading_app/features/market/view_model/market_event.dart';
import 'package:trading_app/features/trading/bloc/trading_bloc.dart';
import 'package:trading_app/features/trading/bloc/trading_event.dart';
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
  final Wallet _wallet;
  final List<Holding> _holdings;
  final List<Order> _orders;

  _FakeTradingRepository({
    Wallet? wallet,
    List<Holding>? holdings,
    List<Order>? orders,
  })  : _wallet = wallet ?? const Wallet(balancePaise: 10000000),
        _holdings = List<Holding>.from(holdings ?? const []),
        _orders = List<Order>.from(orders ?? const []);

  @override
  Future<void> initialize() async {}

  @override
  Wallet getWallet() => _wallet;

  @override
  List<Holding> getHoldings() => List.unmodifiable(_holdings);

  @override
  List<Order> getOrders() => List.unmodifiable(_orders);

  @override
  Future<Order> buy({required String symbol, required int quantity}) {
    throw UnimplementedError();
  }

  @override
  Future<Order> sell({required String symbol, required int quantity}) {
    throw UnimplementedError();
  }

  @override
  Future<void> close() async {}
}

Widget _buildSubject({
  required _FakeMarketRepository marketRepository,
  required _FakeTradingRepository tradingRepository,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => MarketBloc(repository: marketRepository)
          ..add(const MarketStarted()),
      ),
      BlocProvider(
        create: (_) => TradingBloc(tradingRepository: tradingRepository)
          ..add(const LoadTradingData()),
      ),
    ],
    child: const MaterialApp(
      home: HoldingsScreen(),
    ),
  );
}

void main() {
  testWidgets('shows empty state when user has no holdings', (tester) async {
    final marketRepo = _FakeMarketRepository({'RELIANCE': 145000});
    final tradingRepo = _FakeTradingRepository(holdings: []);

    await tester.pumpWidget(
      _buildSubject(
        marketRepository: marketRepo,
        tradingRepository: tradingRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No holdings yet'), findsOneWidget);

    await marketRepo.dispose();
  });

  testWidgets('updates aggregate summary, reorders by P&L on tick, and opens ticket',
      (tester) async {
    final marketRepo = _FakeMarketRepository({
      'RELIANCE': 150000, // +5,000 * 2 = +₹100.00
      'TCS': 345000, // -5,000 * 1 = -₹50.00
    });

    final tradingRepo = _FakeTradingRepository(
      holdings: const [
        Holding(symbol: 'RELIANCE', quantity: 2, averagePricePaise: 145000),
        Holding(symbol: 'TCS', quantity: 1, averagePricePaise: 350000),
      ],
    );

    await tester.pumpWidget(
      _buildSubject(
        marketRepository: marketRepo,
        tradingRepository: tradingRepo,
      ),
    );
    await tester.pumpAndSettle();

    // Aggregate P&L = +₹100.00 - ₹50.00 = +₹50.00
    expect(find.text('+₹50.00'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('TCS'), findsOneWidget);

    // RELIANCE should appear above TCS (default P&L descending).
    expect(
      tester.getTopLeft(find.text('RELIANCE')).dy <
          tester.getTopLeft(find.text('TCS')).dy,
      isTrue,
    );

    // Now TCS surges to ₹3700.00 (+₹200.00 P&L), overtaking RELIANCE.
    marketRepo.emitTick('TCS', 370000);
    await tester.pump();
    await tester.pump();

    // Aggregate P&L becomes +₹100.00 + ₹200.00 = +₹300.00.
    expect(find.text('+₹300.00'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('TCS')).dy <
          tester.getTopLeft(find.text('RELIANCE')).dy,
      isTrue,
    );

    // Tapping TCS row opens TradingTicketScreen pre-filled with TCS.
    await tester.tap(find.text('TCS'));
    await tester.pumpAndSettle();

    expect(find.byType(TradingTicketScreen), findsOneWidget);
    expect(find.text('TCS Trading'), findsOneWidget);

    await marketRepo.dispose();
  });
}
