import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/service/mock_market_data_service.dart';

void main() {
  test('MockMarketDataService emits ticks and supports runtime tick rate change',
      () async {
    final initialPrices = {
      for (final stock in AppConstants.stocks) stock.symbol: stock.initialPricePaise,
    };

    final service = MockMarketDataService(initialPricesPaise: initialPrices);
    final receivedSymbols = <String>{};
    final sub = service.priceStream.listen((tick) {
      receivedSymbols.add(tick.symbol);
      expect(tick.currentPricePaise, greaterThan(0));
    });

    service.start(tickInterval: const Duration(milliseconds: 50));
    await Future<void>.delayed(const Duration(milliseconds: 140));

    expect(receivedSymbols.length, AppConstants.stocks.length);

    service.setTickInterval(const Duration(milliseconds: 20));
    expect(service.tickInterval, const Duration(milliseconds: 20));

    await sub.cancel();
    await service.dispose();
  });
}
