import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:trading_app/app.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/service/mock_market_data_service.dart';
import 'package:trading_app/data/repositories/market_repository.dart';
import 'package:trading_app/data/repositories/trading_repository.dart';
import 'package:trading_app/data/repositories/watchlist_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();

  final watchlistRepository = WatchlistRepository();
  await watchlistRepository.initialize();

  final initialPrices = {
    for (final stock in AppConstants.stocks)
      stock.symbol: stock.initialPricePaise,
  };

  final marketDataService = MockMarketDataService(
    initialPricesPaise: initialPrices,
  );

  final marketRepository = MarketRepository(
    marketDataService: marketDataService,
  );

  final tradingRepository = TradingRepository(
    marketRepository: marketRepository,
  );

  await tradingRepository.initialize();

  runApp(
    TradingApp(
      marketRepository: marketRepository,
      watchlistRepository: watchlistRepository,
      tradingRepository: tradingRepository,
    ),
  );
}
