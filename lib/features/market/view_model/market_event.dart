import 'package:equatable/equatable.dart';

abstract class MarketEvent extends Equatable {
  const MarketEvent();

  @override
  List<Object?> get props => [];
}

class MarketStarted extends MarketEvent {
  const MarketStarted();
}

class MarketTickIntervalChanged extends MarketEvent {
  final Duration tickInterval;

  const MarketTickIntervalChanged(this.tickInterval);

  @override
  List<Object?> get props => [tickInterval];
}

class MarketPriceUpdated extends MarketEvent {
  final String symbol;
  final int previousPricePaise;
  final int currentPricePaise;

  const MarketPriceUpdated({
    required this.symbol,
    required this.previousPricePaise,
    required this.currentPricePaise,
  });

  @override
  List<Object?> get props => [
    symbol,
    previousPricePaise,
    currentPricePaise,
  ];
}