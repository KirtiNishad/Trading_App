import 'package:trading_app/core/service/mock_market_data_service.dart';
import 'package:trading_app/data/model/price_tick.dart';
import 'package:trading_app/data/model/stock.dart';

import '../../core/constants/app_constants.dart';

class MarketRepository {
  final MockMarketDataService _marketDataService;

  MarketRepository({
    required this._marketDataService,
  });

  // Returns the predefined stock list.
  List<Stock> getStocks() {
    return AppConstants.stocks;
  }

  // Returns the current prices of all stocks.
  Map<String, int> getCurrentPrices() {
    return _marketDataService.currentPrices;
  }

  // Returns the latest price of a particular stock.
  int? getPrice(String symbol) {
    return _marketDataService.getPrice(symbol);
  }

  // Exposes the live price stream.
  Stream<PriceTick> get priceStream {
    return _marketDataService.priceStream;
  }

  Duration get tickInterval => _marketDataService.tickInterval;

  // Starts the mock market price feed.
  void startFeed({Duration? tickInterval}) {
    _marketDataService.start(
      tickInterval: tickInterval ?? _marketDataService.tickInterval,
    );
  }

  // Updates the mock market feed tick rate at runtime.
  void setTickInterval(Duration tickInterval) {
    _marketDataService.setTickInterval(tickInterval);
  }
}