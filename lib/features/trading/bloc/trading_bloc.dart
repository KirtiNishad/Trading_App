import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/data/model/order.dart';

import 'package:trading_app/data/repositories/trading_repository.dart';
import 'trading_event.dart';
import 'trading_state.dart';

class TradingBloc extends Bloc<TradingEvent, TradingState> {
  final TradingRepository _tradingRepository;

  TradingBloc({
    required this._tradingRepository,
  }) : super(const TradingState()) {
    on<LoadTradingData>(_onLoadTradingData);
    on<ExecuteBuyOrder>(_onExecuteBuyOrder);
    on<ExecuteSellOrder>(_onExecuteSellOrder);
  }

  void _onLoadTradingData(
      LoadTradingData event,
      Emitter<TradingState> emit,
      ) {
    try {
      emit(state.copyWith(status: TradingStatus.loading));

      _emitLatestData(emit, TradingStatus.loaded);
    } catch (e) {
      emit(
        state.copyWith(
          status: TradingStatus.failure,
          errorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onExecuteBuyOrder(
      ExecuteBuyOrder event,
      Emitter<TradingState> emit,
      ) async {
    await _executeTrade(
      emit: emit,
      symbol: event.symbol,
      quantity: event.quantity,
      isBuy: true,
    );
  }

  Future<void> _onExecuteSellOrder(
      ExecuteSellOrder event,
      Emitter<TradingState> emit,
      ) async {
    await _executeTrade(
      emit: emit,
      symbol: event.symbol,
      quantity: event.quantity,
      isBuy: false,
    );
  }

  Future<void> _executeTrade({
    required Emitter<TradingState> emit,
    required String symbol,
    required int quantity,
    required bool isBuy,
  }) async {
    emit(
      state.copyWith(
        status: TradingStatus.submitting,
      ),
    );

    try {
      final Order executedOrder;
      if (isBuy) {
        executedOrder = await _tradingRepository.buy(
          symbol: symbol,
          quantity: quantity,
        );
      } else {
        executedOrder = await _tradingRepository.sell(
          symbol: symbol,
          quantity: quantity,
        );
      }

      _emitLatestData(
        emit,
        TradingStatus.success,
        lastExecutedOrder: executedOrder,
        successMessage:
        '${isBuy ? 'Bought' : 'Sold'} '
            '$quantity $symbol successfully.',
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: TradingStatus.failure,
          errorMessage: _getErrorMessage(e),
        ),
      );
    }
  }

  void _emitLatestData(
      Emitter<TradingState> emit,
      TradingStatus status, {
        Order? lastExecutedOrder,
        String? successMessage,
      }) {
    emit(
      state.copyWith(
        status: status,
        wallet: _tradingRepository.getWallet(),
        holdings: _tradingRepository.getHoldings(),
        orders: _tradingRepository.getOrders(),
        lastExecutedOrder: lastExecutedOrder,
        successMessage: successMessage,
      ),
    );
  }

  String _getErrorMessage(Object error) {
    if (error is TradingException) {
      return error.message;
    }

    return 'Something went wrong. Please try again.';
  }
}