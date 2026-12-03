import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:trading_app/core/service/mock_market_data_service.dart';
import 'package:trading_app/data/model/order.dart';
import 'package:trading_app/data/repositories/market_repository.dart';
import 'package:trading_app/data/repositories/trading_repository.dart';

void main() {
  late Directory tempDir;
  late MockMarketDataService marketService;
  late MarketRepository marketRepo;
  late TradingRepository tradingRepo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('trading_repo_test_');
    Hive.init(tempDir.path);

    marketService = MockMarketDataService(
      initialPricesPaise: {
        'RELIANCE': 145000,
        'TCS': 350000,
      },
    );
    marketRepo = MarketRepository(marketDataService: marketService);
    tradingRepo = TradingRepository(marketRepository: marketRepo);
    await tradingRepo.initialize();
  });

  tearDown(() async {
    await Hive.close();
    await marketService.dispose();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('buy updates wallet, holdings average price, orders, and persists across restart',
      () async {
    expect(tradingRepo.getWallet().balancePaise, 10000000);

    final order1 = await tradingRepo.buy(symbol: 'RELIANCE', quantity: 2);
    expect(order1.side, OrderSide.buy);
    expect(order1.executionPricePaise, 145000);
    expect(order1.totalPaise, 290000);
    expect(tradingRepo.getWallet().balancePaise, 10000000 - 290000);

    // Simulate closing and reopening repositories (app restart).
    await tradingRepo.close();
    final restartedRepo = TradingRepository(marketRepository: marketRepo);
    await restartedRepo.initialize();

    expect(restartedRepo.getWallet().balancePaise, 9710000);
    expect(restartedRepo.getHoldings().length, 1);
    expect(restartedRepo.getHoldings().first.quantity, 2);
    expect(restartedRepo.getOrders().length, 1);

    // Sell all 2 shares -> holding removed, balance restored.
    final sellOrder = await restartedRepo.sell(symbol: 'RELIANCE', quantity: 2);
    expect(sellOrder.side, OrderSide.sell);
    expect(restartedRepo.getHoldings(), isEmpty);
    expect(restartedRepo.getWallet().balancePaise, 10000000);
  });

  test('blocks invalid quantities, insufficient balance, and overselling', () async {
    await expectLater(
      () => tradingRepo.buy(symbol: 'RELIANCE', quantity: 0),
      throwsA(isA<TradingException>()),
    );
    await expectLater(
      () => tradingRepo.buy(symbol: 'RELIANCE', quantity: -1),
      throwsA(isA<TradingException>()),
    );
    await expectLater(
      () => tradingRepo.buy(symbol: 'TCS', quantity: 100),
      throwsA(isA<TradingException>()),
    );
    await expectLater(
      () => tradingRepo.sell(symbol: 'RELIANCE', quantity: 1),
      throwsA(isA<TradingException>()),
    );
  });
}
