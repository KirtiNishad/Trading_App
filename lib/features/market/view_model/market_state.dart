import 'package:equatable/equatable.dart';
import 'package:trading_app/data/model/stock.dart';

enum MarketStatus {
  initial,
  loading,
  loaded,
  failure,
}

class MarketState extends Equatable {
  final MarketStatus status;
  final List<Stock> stocks;
  final Map<String, int> prices;
  final Map<String, int> previousPrices;
  final Duration tickInterval;
  final String? errorMessage;

  const MarketState({
    this.status = MarketStatus.initial,
    this.stocks = const [],
    this.prices = const {},
    this.previousPrices = const {},
    this.tickInterval = const Duration(milliseconds: 1500),
    this.errorMessage,
  });

  MarketState copyWith({
    MarketStatus? status,
    List<Stock>? stocks,
    Map<String, int>? prices,
    Map<String, int>? previousPrices,
    Duration? tickInterval,
    String? errorMessage,
  }) {
    return MarketState(
      status: status ?? this.status,
      stocks: stocks ?? this.stocks,
      prices: prices ?? this.prices,
      previousPrices: previousPrices ?? this.previousPrices,
      tickInterval: tickInterval ?? this.tickInterval,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    stocks,
    prices,
    previousPrices,
    tickInterval,
    errorMessage,
  ];
}