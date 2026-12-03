import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/data/model/price_tick.dart';
import 'package:trading_app/data/repositories/market_repository.dart';

import 'market_event.dart';
import 'market_state.dart';

class MarketBloc extends Bloc<MarketEvent, MarketState> {
  final MarketRepository _repository;

  StreamSubscription<PriceTick>? _priceSubscription;

  MarketBloc({required this._repository}) : super(const MarketState()) {
    on<MarketStarted>(_onMarketStarted);
    on<MarketPriceUpdated>(_onPriceUpdated);
    on<MarketTickIntervalChanged>(_onTickIntervalChanged);
  }

  Future<void> _onMarketStarted(
    MarketStarted event,
    Emitter<MarketState> emit,
  ) async {
    if (_priceSubscription != null) return;

    try {
      emit(state.copyWith(status: MarketStatus.loading));

      // Get initial stock data.
      final stocks = _repository.getStocks();
      final prices = _repository.getCurrentPrices();

      // Subscribe to the market feed.
      _priceSubscription = _repository.priceStream.listen((PriceTick tick) {
        add(
          MarketPriceUpdated(
            symbol: tick.symbol,
            previousPricePaise: tick.previousPricePaise,
            currentPricePaise: tick.currentPricePaise,
          ),
        );
      });

      _repository.startFeed();
      emit(
        state.copyWith(
          status: MarketStatus.loaded,
          stocks: stocks,
          prices: prices,
          tickInterval: _repository.tickInterval,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: MarketStatus.failure,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  void _onTickIntervalChanged(
    MarketTickIntervalChanged event,
    Emitter<MarketState> emit,
  ) {
    _repository.setTickInterval(event.tickInterval);
    emit(state.copyWith(tickInterval: event.tickInterval));
  }

  void _onPriceUpdated(MarketPriceUpdated event, Emitter<MarketState> emit) {
    if (state.status != MarketStatus.loaded) return;

    // Create new maps instead of modifying existing state.
    final updatedPrices = Map<String, int>.from(state.prices);
    final updatedPreviousPrices = Map<String, int>.from(state.previousPrices);

    updatedPreviousPrices[event.symbol] = event.previousPricePaise;

    updatedPrices[event.symbol] = event.currentPricePaise;

    emit(
      state.copyWith(
        prices: updatedPrices,
        previousPrices: updatedPreviousPrices,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _priceSubscription?.cancel();
    return super.close();
  }
}
