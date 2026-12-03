
import 'package:equatable/equatable.dart';

abstract class TradingEvent extends Equatable {
  const TradingEvent();

  @override
  List<Object?> get props => [];
}

class LoadTradingData extends TradingEvent {
  const LoadTradingData();
}

class ExecuteBuyOrder extends TradingEvent {
  final String symbol;
  final int quantity;

  const ExecuteBuyOrder({
    required this.symbol,
    required this.quantity,
  });

  @override
  List<Object?> get props => [symbol, quantity];
}

class ExecuteSellOrder extends TradingEvent {
  final String symbol;
  final int quantity;

  const ExecuteSellOrder({
    required this.symbol,
    required this.quantity,
  });

  @override
  List<Object?> get props => [symbol, quantity];
}
