import 'package:equatable/equatable.dart';

class Stock extends Equatable {
  final String symbol;
  final String companyName;
  final int initialPricePaise;

  const Stock({
    required this.symbol,
    required this.companyName,
    required this.initialPricePaise,
  });

  @override
  List<Object?> get props => [
    symbol,
    companyName,
    initialPricePaise,
  ];
}