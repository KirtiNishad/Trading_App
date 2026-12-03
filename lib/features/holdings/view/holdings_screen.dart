import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/core/widgets/wallet_balance_chip.dart';
import 'package:trading_app/data/model/holding.dart';
import 'package:trading_app/features/holdings/model/holding_metrics.dart';
import 'package:trading_app/features/market/view_model/market_bloc.dart';
import 'package:trading_app/features/market/view_model/market_state.dart';
import 'package:trading_app/features/trading/bloc/trading_bloc.dart';
import 'package:trading_app/features/trading/bloc/trading_event.dart';
import 'package:trading_app/features/trading/bloc/trading_state.dart';
import 'package:trading_app/features/trading/view/trading_ticket_screen.dart';

class HoldingsScreen extends StatefulWidget {
  final VoidCallback? onExploreMarket;

  const HoldingsScreen({
    super.key,
    this.onExploreMarket,
  });

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingSortConfig _sortConfig = const HoldingSortConfig();

  void _onSortSelected(HoldingSortField field) {
    setState(() {
      _sortConfig = _sortConfig.toggle(field);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        centerTitle: false,
        actions: const [
          WalletBalanceChip(),
        ],
      ),
      body: BlocBuilder<TradingBloc, TradingState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            !listEquals(previous.holdings, current.holdings),
        builder: (context, tradingState) {
          if ((tradingState.status == TradingStatus.initial ||
                  tradingState.status == TradingStatus.loading) &&
              tradingState.holdings.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (tradingState.status == TradingStatus.failure &&
              tradingState.holdings.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tradingState.errorMessage ?? 'Unable to load holdings.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () {
                        context
                            .read<TradingBloc>()
                            .add(const LoadTradingData());
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final holdings = tradingState.holdings;

          if (holdings.isEmpty) {
            return _EmptyHoldingsView(onExploreMarket: widget.onExploreMarket);
          }

          return Column(
            children: [
              _PortfolioSummaryCard(holdings: holdings),
              _SortHeaderBar(
                holdingsCount: holdings.length,
                sortConfig: _sortConfig,
                onSelectField: _onSortSelected,
              ),
              const Divider(height: 1),
              Expanded(
                child: _SortedHoldingsList(
                  holdings: holdings,
                  sortConfig: _sortConfig,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PortfolioSummaryCard extends StatelessWidget {
  final List<Holding> holdings;

  const _PortfolioSummaryCard({required this.holdings});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketBloc, MarketState, PortfolioSummary>(
      selector: (marketState) => PortfolioSummary.fromHoldings(
        holdings: holdings,
        prices: marketState.prices,
      ),
      builder: (context, summary) {
        final pnlColor = _pnlColor(summary.totalPnlPaise);

        return Card(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TOTAL P&L',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.grey,
                            letterSpacing: 0.6,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: pnlColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        AppFormatters.formatSignedPercent(
                          summary.totalPnlPercent,
                        ),
                        style: TextStyle(
                          color: pnlColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.formatSignedPaise(summary.totalPnlPaise),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: pnlColor,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryMetric(
                        label: 'Invested',
                        value: AppFormatters.formatPaise(
                          summary.totalInvestedPaise,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _SummaryMetric(
                        label: 'Current Value',
                        value: AppFormatters.formatPaise(
                          summary.totalCurrentValuePaise,
                        ),
                        alignEnd: true,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool alignEnd;

  const _SummaryMetric({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.grey,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SortHeaderBar extends StatelessWidget {
  final int holdingsCount;
  final HoldingSortConfig sortConfig;
  final ValueChanged<HoldingSortField> onSelectField;

  const _SortHeaderBar({
    required this.holdingsCount,
    required this.sortConfig,
    required this.onSelectField,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Row(
        children: [
          Text(
            'HOLDINGS ($holdingsCount)',
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const Spacer(),
          _SortChip(
            label: 'P&L',
            isSelected: sortConfig.field == HoldingSortField.pnl,
            ascending: sortConfig.ascending,
            onTap: () => onSelectField(HoldingSortField.pnl),
          ),
          const SizedBox(width: 6),
          _SortChip(
            label: 'Symbol',
            isSelected: sortConfig.field == HoldingSortField.symbol,
            ascending: sortConfig.ascending,
            onTap: () => onSelectField(HoldingSortField.symbol),
          ),
          const SizedBox(width: 6),
          _SortChip(
            label: 'Value',
            isSelected: sortConfig.field == HoldingSortField.currentValue,
            ascending: sortConfig.ascending,
            onTap: () => onSelectField(HoldingSortField.currentValue),
          ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool ascending;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.isSelected,
    required this.ascending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurfaceVariant,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 2),
              Icon(
                ascending ? Icons.arrow_upward : Icons.arrow_downward,
                size: 13,
                color: colorScheme.onPrimaryContainer,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OrderedSymbols {
  final List<String> symbols;

  const _OrderedSymbols(this.symbols);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _OrderedSymbols && listEquals(symbols, other.symbols);

  @override
  int get hashCode => Object.hashAll(symbols);
}

class _SortedHoldingsList extends StatelessWidget {
  final List<Holding> holdings;
  final HoldingSortConfig sortConfig;

  const _SortedHoldingsList({
    required this.holdings,
    required this.sortConfig,
  });

  @override
  Widget build(BuildContext context) {
    final holdingBySymbol = {
      for (final holding in holdings) holding.symbol: holding,
    };

    return BlocSelector<MarketBloc, MarketState, _OrderedSymbols>(
      selector: (marketState) => _OrderedSymbols(
        HoldingSorter.sortSymbols(
          holdings: holdings,
          prices: marketState.prices,
          sortConfig: sortConfig,
        ),
      ),
      builder: (context, ordered) {
        return ListView.separated(
          itemCount: ordered.symbols.length,
          padding: const EdgeInsets.only(bottom: 24),
          separatorBuilder: (_, _) => const Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
          ),
          itemBuilder: (context, index) {
            final symbol = ordered.symbols[index];
            final holding = holdingBySymbol[symbol]!;

            return RepaintBoundary(
              key: ValueKey(symbol),
              child: _HoldingRow(holding: holding),
            );
          },
        );
      },
    );
  }
}

class _HoldingRow extends StatelessWidget {
  final Holding holding;

  const _HoldingRow({required this.holding});

  String? _companyNameFor(String symbol) {
    for (final stock in AppConstants.stocks) {
      if (stock.symbol == symbol) return stock.companyName;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final companyName = _companyNameFor(holding.symbol);

    return BlocSelector<MarketBloc, MarketState, int?>(
      selector: (state) => state.prices[holding.symbol],
      builder: (context, ltpPaise) {
        final valuation = HoldingValuation.fromHolding(
          holding: holding,
          ltpPaise: ltpPaise,
        );
        final pnlColor = _pnlColor(valuation.pnlPaise);

        return InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TradingTicketScreen(symbol: holding.symbol),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            holding.symbol,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          if (companyName != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              companyName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          AppFormatters.formatSignedPaise(valuation.pnlPaise),
                          style: TextStyle(
                            color: pnlColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          AppFormatters.formatSignedPercent(
                            valuation.pnlPercent,
                          ),
                          style: TextStyle(
                            color: pnlColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Qty ${holding.quantity} • Avg ${AppFormatters.formatPaise(holding.averagePricePaise)}',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'LTP ${AppFormatters.formatPaise(valuation.ltpPaise)} • Val ${AppFormatters.formatPaise(valuation.currentValuePaise)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmptyHoldingsView extends StatelessWidget {
  final VoidCallback? onExploreMarket;

  const _EmptyHoldingsView({this.onExploreMarket});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.account_balance_wallet_outlined,
              size: 56,
              color: Colors.grey.shade500,
            ),
            const SizedBox(height: 14),
            Text(
              'No holdings yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Buy stocks from your Watchlist to track your portfolio and live P&L here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            if (onExploreMarket != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onExploreMarket,
                icon: const Icon(Icons.bookmark_outline),
                label: const Text('Go to Watchlist'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Color _pnlColor(int pnlPaise) {
  if (pnlPaise > 0) return Colors.green;
  if (pnlPaise < 0) return Colors.red;
  return Colors.grey;
}
