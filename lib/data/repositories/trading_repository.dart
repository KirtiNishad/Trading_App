
import 'package:hive_flutter/hive_flutter.dart';
import 'package:trading_app/data/model/holding.dart';
import 'package:trading_app/data/model/order.dart';
import 'package:trading_app/data/model/wallet.dart';

import 'market_repository.dart';

class TradingException implements Exception {
  final String message;

  const TradingException(this.message);

  @override
  String toString() => message;
}

class TradingRepository {
  static const String _boxName = 'trading_data';

  static const String _walletKey = 'wallet';
  static const String _holdingsKey = 'holdings';
  static const String _ordersKey = 'orders';

  static const int _initialBalancePaise = 10000000;

  final MarketRepository _marketRepository;

  late final Box<dynamic> _box;

  TradingRepository({
    required this._marketRepository,
  });

  Future<void> initialize() async {
    _box = await Hive.openBox<dynamic>(_boxName);

    if (!_box.containsKey(_walletKey)) {
      await _box.put(
        _walletKey,
        const Wallet(
          balancePaise: _initialBalancePaise,
        ).toJson(),
      );
    }

    if (!_box.containsKey(_holdingsKey)) {
      await _box.put(_holdingsKey, <Map<String, dynamic>>[]);
    }

    if (!_box.containsKey(_ordersKey)) {
      await _box.put(_ordersKey, <Map<String, dynamic>>[]);
    }
  }

  Wallet getWallet() {
    final data = Map<String, dynamic>.from(
      _box.get(_walletKey) as Map,
    );

    return Wallet.fromJson(data);
  }

  List<Holding> getHoldings() {
    final data = _box.get(_holdingsKey) as List;

    return data.map((item) {
      return Holding.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  List<Order> getOrders() {
    final data = _box.get(_ordersKey) as List;

    final orders = data.map((item) {
      return Order.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();

    orders.sort(
          (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    return orders;
  }

  Future<Order> buy({
    required String symbol,
    required int quantity,
  }) async {
    _validateQuantity(quantity);

    final executionPrice = _getLatestPrice(symbol);
    final totalPaise = executionPrice * quantity;

    final wallet = getWallet();

    if (wallet.balancePaise < totalPaise) {
      throw const TradingException(
        'Insufficient wallet balance.',
      );
    }

    final holdings = getHoldings();

    final existingIndex = holdings.indexWhere(
          (holding) => holding.symbol == symbol,
    );

    if (existingIndex != -1) {
      final existing = holdings[existingIndex];

      final newQuantity = existing.quantity + quantity;

      final newAveragePrice =
          (((existing.quantity * existing.averagePricePaise) +
                      (quantity * executionPrice)) /
                  newQuantity)
              .round();

      holdings[existingIndex] = existing.copyWith(
        quantity: newQuantity,
        averagePricePaise: newAveragePrice,
      );
    } else {
      holdings.add(
        Holding(
          symbol: symbol,
          quantity: quantity,
          averagePricePaise: executionPrice,
        ),
      );
    }

    final updatedWallet = wallet.copyWith(
      balancePaise: wallet.balancePaise - totalPaise,
    );

    final order = Order(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      symbol: symbol,
      side: OrderSide.buy,
      quantity: quantity,
      executionPricePaise: executionPrice,
      totalPaise: totalPaise,
      createdAt: DateTime.now(),
    );

    await _saveTransaction(
      wallet: updatedWallet,
      holdings: holdings,
      order: order,
    );

    return order;
  }

  Future<Order> sell({
    required String symbol,
    required int quantity,
  }) async {
    _validateQuantity(quantity);

    final executionPrice = _getLatestPrice(symbol);
    final totalPaise = executionPrice * quantity;

    final holdings = getHoldings();

    final existingIndex = holdings.indexWhere(
          (holding) => holding.symbol == symbol,
    );

    if (existingIndex == -1) {
      throw const TradingException(
        'You do not own this stock.',
      );
    }

    final existing = holdings[existingIndex];

    if (existing.quantity < quantity) {
      throw const TradingException(
        'Insufficient stock quantity.',
      );
    }

    final remainingQuantity = existing.quantity - quantity;

    if (remainingQuantity == 0) {
      holdings.removeAt(existingIndex);
    } else {
      holdings[existingIndex] = existing.copyWith(
        quantity: remainingQuantity,
      );
    }

    final wallet = getWallet();

    final updatedWallet = wallet.copyWith(
      balancePaise: wallet.balancePaise + totalPaise,
    );

    final order = Order(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      symbol: symbol,
      side: OrderSide.sell,
      quantity: quantity,
      executionPricePaise: executionPrice,
      totalPaise: totalPaise,
      createdAt: DateTime.now(),
    );

    await _saveTransaction(
      wallet: updatedWallet,
      holdings: holdings,
      order: order,
    );

    return order;
  }

  int _getLatestPrice(String symbol) {
    final price = _marketRepository.getPrice(symbol);

    if (price == null || price <= 0) {
      throw const TradingException(
        'Latest market price is unavailable.',
      );
    }

    return price;
  }

  void _validateQuantity(int quantity) {
    if (quantity <= 0) {
      throw const TradingException(
        'Quantity must be a positive integer.',
      );
    }
  }

  Future<void> _saveTransaction({
    required Wallet wallet,
    required List<Holding> holdings,
    required Order order,
  }) async {
    final orders = getOrders();

    orders.insert(0, order);

    await _box.put(_walletKey, wallet.toJson());

    await _box.put(
      _holdingsKey,
      holdings.map((holding) => holding.toJson()).toList(),
    );

    await _box.put(
      _ordersKey,
      orders.map((order) => order.toJson()).toList(),
    );
  }

  Future<void> close() async {
    await _box.close();
  }
}
