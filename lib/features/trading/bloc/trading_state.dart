
import 'package:equatable/equatable.dart';
import 'package:trading_app/data/model/holding.dart';
import 'package:trading_app/data/model/order.dart';
import 'package:trading_app/data/model/wallet.dart';


enum TradingStatus {
  initial,
  loading,
  loaded,
  submitting,
  success,
  failure,
}

class TradingState extends Equatable {
  final TradingStatus status;
  final Wallet? wallet;
  final List<Holding> holdings;
  final List<Order> orders;
  final Order? lastExecutedOrder;
  final String? errorMessage;
  final String? successMessage;

  const TradingState({
    this.status = TradingStatus.initial,
    this.wallet,
    this.holdings = const [],
    this.orders = const [],
    this.lastExecutedOrder,
    this.errorMessage,
    this.successMessage,
  });

  TradingState copyWith({
    TradingStatus? status,
    Wallet? wallet,
    List<Holding>? holdings,
    List<Order>? orders,
    Order? lastExecutedOrder,
    String? errorMessage,
    String? successMessage,
  }) {
    return TradingState(
      status: status ?? this.status,
      wallet: wallet ?? this.wallet,
      holdings: holdings ?? this.holdings,
      orders: orders ?? this.orders,
      lastExecutedOrder: lastExecutedOrder ?? this.lastExecutedOrder,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    wallet,
    holdings,
    orders,
    lastExecutedOrder,
    errorMessage,
    successMessage,
  ];
}
