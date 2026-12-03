import 'package:equatable/equatable.dart';

class PriceTick extends Equatable {
  final String symbol;
  final int previousPricePaise;
  final int currentPricePaise;
  final DateTime timestamp;

  const PriceTick({
    required this.symbol,
    required this.previousPricePaise,
    required this.currentPricePaise,
    required this.timestamp,
  });

  @override
  List<Object?> get props => [
    symbol,
    previousPricePaise,
    currentPricePaise,
    timestamp,
  ];
}