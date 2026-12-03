import 'package:equatable/equatable.dart';
import 'package:trading_app/data/model/holding.dart';

enum HoldingSortField {
  pnl,
  symbol,
  currentValue,
}

class HoldingSortConfig extends Equatable {
  final HoldingSortField field;
  final bool ascending;

  const HoldingSortConfig({
    this.field = HoldingSortField.pnl,
    this.ascending = false,
  });

  /// Returns a new sort config: toggling direction if [tappedField] is active,
  /// or switching to [tappedField] with its default direction.
  HoldingSortConfig toggle(HoldingSortField tappedField) {
    if (field == tappedField) {
      return HoldingSortConfig(field: field, ascending: !ascending);
    }
    return HoldingSortConfig(
      field: tappedField,
      ascending: tappedField == HoldingSortField.symbol,
    );
  }

  @override
  List<Object?> get props => [field, ascending];
}

class HoldingValuation extends Equatable {
  final Holding holding;
  final int ltpPaise;
  final int investedPaise;
  final int currentValuePaise;
  final int pnlPaise;
  final double pnlPercent;

  const HoldingValuation({
    required this.holding,
    required this.ltpPaise,
    required this.investedPaise,
    required this.currentValuePaise,
    required this.pnlPaise,
    required this.pnlPercent,
  });

  factory HoldingValuation.fromHolding({
    required Holding holding,
    required int? ltpPaise,
  }) {
    final effectiveLtp = ltpPaise ?? holding.averagePricePaise;
    final invested = holding.quantity * holding.averagePricePaise;
    final currentValue = holding.quantity * effectiveLtp;
    final pnl = currentValue - invested;
    final pnlPct = invested == 0 ? 0.0 : (pnl / invested) * 100;

    return HoldingValuation(
      holding: holding,
      ltpPaise: effectiveLtp,
      investedPaise: invested,
      currentValuePaise: currentValue,
      pnlPaise: pnl,
      pnlPercent: pnlPct,
    );
  }

  @override
  List<Object?> get props => [
        holding,
        ltpPaise,
        investedPaise,
        currentValuePaise,
        pnlPaise,
        pnlPercent,
      ];
}

class PortfolioSummary extends Equatable {
  final int totalInvestedPaise;
  final int totalCurrentValuePaise;
  final int totalPnlPaise;
  final double totalPnlPercent;

  const PortfolioSummary({
    required this.totalInvestedPaise,
    required this.totalCurrentValuePaise,
    required this.totalPnlPaise,
    required this.totalPnlPercent,
  });

  factory PortfolioSummary.fromHoldings({
    required List<Holding> holdings,
    required Map<String, int> prices,
  }) {
    var totalInvested = 0;
    var totalCurrentValue = 0;

    for (final holding in holdings) {
      final valuation = HoldingValuation.fromHolding(
        holding: holding,
        ltpPaise: prices[holding.symbol],
      );
      totalInvested += valuation.investedPaise;
      totalCurrentValue += valuation.currentValuePaise;
    }

    final totalPnl = totalCurrentValue - totalInvested;
    final totalPnlPct =
        totalInvested == 0 ? 0.0 : (totalPnl / totalInvested) * 100;

    return PortfolioSummary(
      totalInvestedPaise: totalInvested,
      totalCurrentValuePaise: totalCurrentValue,
      totalPnlPaise: totalPnl,
      totalPnlPercent: totalPnlPct,
    );
  }

  @override
  List<Object?> get props => [
        totalInvestedPaise,
        totalCurrentValuePaise,
        totalPnlPaise,
        totalPnlPercent,
      ];
}

class HoldingSorter {
  HoldingSorter._();

  /// Returns holding symbols ordered according to [sortConfig] and live [prices].
  static List<String> sortSymbols({
    required List<Holding> holdings,
    required Map<String, int> prices,
    required HoldingSortConfig sortConfig,
  }) {
    final valuations = holdings
        .map(
          (holding) => HoldingValuation.fromHolding(
            holding: holding,
            ltpPaise: prices[holding.symbol],
          ),
        )
        .toList();

    valuations.sort((a, b) {
      final int primary;
      switch (sortConfig.field) {
        case HoldingSortField.pnl:
          primary = a.pnlPaise.compareTo(b.pnlPaise);
        case HoldingSortField.symbol:
          primary = a.holding.symbol.compareTo(b.holding.symbol);
        case HoldingSortField.currentValue:
          primary = a.currentValuePaise.compareTo(b.currentValuePaise);
      }

      if (primary != 0) {
        return sortConfig.ascending ? primary : -primary;
      }

      return a.holding.symbol.compareTo(b.holding.symbol);
    });

    return valuations.map((v) => v.holding.symbol).toList();
  }
}
