import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/theme/app_theme.dart';
import 'package:trading_app/data/repositories/market_repository.dart';
import 'package:trading_app/data/repositories/trading_repository.dart';
import 'package:trading_app/data/repositories/watchlist_repository.dart';
import 'package:trading_app/features/home/home_screen.dart';
import 'package:trading_app/features/market/view_model/market_bloc.dart';
import 'package:trading_app/features/market/view_model/market_event.dart';
import 'package:trading_app/features/trading/bloc/trading_bloc.dart';
import 'package:trading_app/features/trading/bloc/trading_event.dart';
import 'package:trading_app/features/watchlist/view_model/watch_list_event.dart';
import 'package:trading_app/features/watchlist/view_model/watchlist_bloc.dart';

class TradingApp extends StatelessWidget {
  final WatchlistRepository watchlistRepository;
  final MarketRepository marketRepository;
  final TradingRepository tradingRepository;

  const TradingApp({
    super.key,
    required this.marketRepository,
    required this.watchlistRepository,
    required this.tradingRepository,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => MarketBloc(repository: marketRepository)
            ..add(const MarketStarted()),
        ),
        BlocProvider(
          create: (_) => WatchlistBloc(
            watchlistRepository: watchlistRepository,
          )..add(const LoadWatchlists()),
        ),
        BlocProvider(
          create: (_) => TradingBloc(
            tradingRepository: tradingRepository,
          )..add(const LoadTradingData()),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: '021 Trading App',
        theme: AppTheme.darkTheme,
        home: const HomeScreen(),
      ),
    );
  }
}
