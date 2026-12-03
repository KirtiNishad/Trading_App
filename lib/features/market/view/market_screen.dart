import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/features/market/view_model/market_bloc.dart';
import 'package:trading_app/features/market/view_model/market_event.dart';
import 'package:trading_app/features/market/view_model/market_state.dart';
import 'package:trading_app/features/trading/view/trading_ticket_screen.dart';

class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  static const List<({Duration interval, String label})> _tickPresets = [
    (interval: Duration(milliseconds: 2000), label: 'Slow (5 ticks/s)'),
    (interval: Duration(milliseconds: 1500), label: 'Normal (7 ticks/s)'),
    (interval: Duration(milliseconds: 500), label: 'Fast (20 ticks/s)'),
    (interval: Duration(milliseconds: 150), label: 'Stress (67 ticks/s)'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        centerTitle: false,
        actions: [
          BlocSelector<MarketBloc, MarketState, Duration>(
            selector: (state) => state.tickInterval,
            builder: (context, tickInterval) {
              final ticksPerSec =
                  (10000 / tickInterval.inMilliseconds).round();
              return PopupMenuButton<Duration>(
                tooltip: 'Configure tick rate',
                initialValue: tickInterval,
                onSelected: (duration) {
                  context
                      .read<MarketBloc>()
                      .add(MarketTickIntervalChanged(duration));
                },
                itemBuilder: (context) => _tickPresets
                    .map(
                      (preset) => CheckedPopupMenuItem<Duration>(
                        value: preset.interval,
                        checked: preset.interval == tickInterval,
                        child: Text(preset.label),
                      ),
                    )
                    .toList(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.speed, size: 15),
                    label: Text(
                      '$ticksPerSec/s',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: BlocSelector<MarketBloc, MarketState, MarketStatus>(
                selector: (state) => state.status,
                builder: (context, status) {
                  final isLoaded = status == MarketStatus.loaded;
                  return Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 9,
                        color: isLoaded ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isLoaded ? 'LIVE' : 'CONNECTING',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
      body: BlocBuilder<MarketBloc, MarketState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.stocks != current.stocks,
        builder: (context, state) {
          if (state.status == MarketStatus.loading ||
              state.status == MarketStatus.initial) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (state.status == MarketStatus.failure) {
            return Center(
              child: Text(
                state.errorMessage ?? 'Something went wrong',
              ),
            );
          }

          if (state.stocks.isEmpty) {
            return const Center(
              child: Text('No stocks available'),
            );
          }

          return Column(
            children: [
              _buildHeader(),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  itemCount: state.stocks.length,
                  padding: const EdgeInsets.only(bottom: 16),
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                  ),
                  itemBuilder: (context, index) {
                    final stock = state.stocks[index];

                    return RepaintBoundary(
                      key: ValueKey(stock.symbol),
                      child: _StockPriceRow(
                        symbol: stock.symbol,
                        companyName: stock.companyName,
                        initialPricePaise: stock.initialPricePaise,
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'STOCK',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Text(
            'LTP / CHANGE',
            style: TextStyle(
              color: Colors.grey,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _StockPriceRow extends StatelessWidget {
  final String symbol;
  final String companyName;
  final int initialPricePaise;

  const _StockPriceRow({
    required this.symbol,
    required this.companyName,
    required this.initialPricePaise,
  });

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketBloc, MarketState, int?>(
      selector: (state) => state.prices[symbol],
      builder: (context, price) {
        if (price == null) {
          return const SizedBox(
            height: 72,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        return _FlashingStockTile(
          symbol: symbol,
          companyName: companyName,
          initialPricePaise: initialPricePaise,
          pricePaise: price,
        );
      },
    );
  }
}

class _FlashingStockTile extends StatefulWidget {
  final String symbol;
  final String companyName;
  final int initialPricePaise;
  final int pricePaise;

  const _FlashingStockTile({
    required this.symbol,
    required this.companyName,
    required this.initialPricePaise,
    required this.pricePaise,
  });

  @override
  State<_FlashingStockTile> createState() => _FlashingStockTileState();
}

class _FlashingStockTileState extends State<_FlashingStockTile> {
  Color _flashColor = Colors.transparent;
  Timer? _flashTimer;

  @override
  void didUpdateWidget(covariant _FlashingStockTile oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.pricePaise != oldWidget.pricePaise) {
      final isTickUp = widget.pricePaise > oldWidget.pricePaise;
      _flashTimer?.cancel();
      _flashColor = isTickUp
          ? Colors.green.withValues(alpha: 0.16)
          : Colors.red.withValues(alpha: 0.16);

      _flashTimer = Timer(const Duration(milliseconds: 200), () {
        if (mounted) {
          setState(() {
            _flashColor = Colors.transparent;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final change = widget.pricePaise - widget.initialPricePaise;
    final changePercentage = widget.initialPricePaise == 0
        ? 0.0
        : (change / widget.initialPricePaise) * 100;

    final color = change > 0
        ? Colors.green
        : change < 0
            ? Colors.red
            : Colors.grey;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TradingTicketScreen(symbol: widget.symbol),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          vertical: 14,
          horizontal: 16,
        ),
        color: _flashColor,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.symbol,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.companyName,
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  AppFormatters.formatPaise(widget.pricePaise),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${AppFormatters.formatSignedPaise(change)} '
                  '(${AppFormatters.formatSignedPercent(changePercentage)})',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
