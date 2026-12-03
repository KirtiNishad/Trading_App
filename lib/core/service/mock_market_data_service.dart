import 'dart:async';
import 'dart:math';

import 'package:trading_app/data/model/price_tick.dart';

class MockMarketDataService {
  static const Duration defaultTickInterval = Duration(milliseconds: 1500);

  final Map<String, int> _prices;
  final Random _random;

  final StreamController<PriceTick> _controller =
      StreamController<PriceTick>.broadcast();

  final Map<String, Timer> _timers = {};
  final List<Timer> _staggerTimers = [];

  Duration _tickInterval = defaultTickInterval;
  bool _isStarted = false;
  bool _isDisposed = false;

  MockMarketDataService({
    required Map<String, int> initialPricesPaise,
    Random? random,
  })  : _prices = Map.from(initialPricesPaise),
        _random = random ?? Random();

  /// Broadcast stream of simulated market price ticks.
  Stream<PriceTick> get priceStream => _controller.stream;

  /// Current per-stock tick interval.
  Duration get tickInterval => _tickInterval;

  /// Latest price in paise for [symbol].
  int? getPrice(String symbol) => _prices[symbol];

  /// Unmodifiable snapshot of all current stock prices in paise.
  Map<String, int> get currentPrices => Map.unmodifiable(_prices);

  /// Starts emitting staggered periodic price ticks for all stocks.
  void start({Duration tickInterval = defaultTickInterval}) {
    if (_isDisposed) {
      throw StateError('Market service has been disposed');
    }

    if (_isStarted) return;

    _tickInterval = tickInterval;
    _isStarted = true;

    final symbols = _prices.keys.toList(growable: false);
    if (symbols.isEmpty) return;

    for (var i = 0; i < symbols.length; i++) {
      final symbol = symbols[i];
      final staggerMs = (tickInterval.inMilliseconds * i) ~/ symbols.length;

      if (staggerMs <= 0) {
        _timers[symbol] = Timer.periodic(
          _tickInterval,
          (_) => _generateTick(symbol),
        );
      } else {
        final staggerTimer = Timer(Duration(milliseconds: staggerMs), () {
          if (!_isStarted || _isDisposed) return;
          _generateTick(symbol);
          _timers[symbol] = Timer.periodic(
            _tickInterval,
            (_) => _generateTick(symbol),
          );
        });
        _staggerTimers.add(staggerTimer);
      }
    }
  }

  /// Updates the tick interval at runtime, restarting active timers.
  void setTickInterval(Duration tickInterval) {
    if (_isDisposed) {
      throw StateError('Market service has been disposed');
    }

    _tickInterval = tickInterval;
    if (!_isStarted) return;

    stop();
    start(tickInterval: tickInterval);
  }

  void _generateTick(String symbol) {
    final previousPrice = _prices[symbol];
    if (previousPrice == null) return;

    // Maximum movement is approximately 0.05%.
    final maxChange = max(
      1,
      (previousPrice * 5 / 10000).round(),
    );

    final movement = _random.nextInt(maxChange * 2 + 1) - maxChange;
    final currentPrice = max(1, previousPrice + movement);

    _prices[symbol] = currentPrice;

    _controller.add(
      PriceTick(
        symbol: symbol,
        previousPricePaise: previousPrice,
        currentPricePaise: currentPrice,
        timestamp: DateTime.now(),
      ),
    );
  }

  /// Stops all price generators.
  void stop() {
    for (final timer in _staggerTimers) {
      timer.cancel();
    }
    _staggerTimers.clear();

    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();

    _isStarted = false;
  }

  /// Stops generators and closes the stream controller.
  Future<void> dispose() async {
    if (_isDisposed) return;

    stop();
    _isDisposed = true;
    await _controller.close();
  }
}
