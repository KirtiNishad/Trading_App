import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/data/model/holding.dart';
import 'package:trading_app/features/holdings/model/holding_metrics.dart';

void main() {
  group('HoldingValuation & PortfolioSummary', () {
    test('computes exact paise valuation and P&L for a holding', () {
      const holding = Holding(
        symbol: 'RELIANCE',
        quantity: 4,
        averagePricePaise: 145000, // ₹1,450.00
      );

      final valuation = HoldingValuation.fromHolding(
        holding: holding,
        ltpPaise: 152250, // ₹1,522.50 (+5%)
      );

      expect(valuation.investedPaise, 580000);
      expect(valuation.currentValuePaise, 609000);
      expect(valuation.pnlPaise, 29000);
      expect(valuation.pnlPercent, closeTo(5.0, 0.0001));
    });

    test('aggregate summary equals sum of individual rows at any price point', () {
      const holdings = [
        Holding(symbol: 'RELIANCE', quantity: 3, averagePricePaise: 145025),
        Holding(symbol: 'TCS', quantity: 2, averagePricePaise: 350050),
        Holding(symbol: 'ITC', quantity: 10, averagePricePaise: 42015),
      ];

      final prices = <String, int>{
        'RELIANCE': 148075, // +3050 * 3 = +9150
        'TCS': 345000, // -5050 * 2 = -10100
        'ITC': 43535, // +1520 * 10 = +15200
      };

      final rows = holdings
          .map((h) => HoldingValuation.fromHolding(holding: h, ltpPaise: prices[h.symbol]))
          .toList();

      final summary = PortfolioSummary.fromHoldings(
        holdings: holdings,
        prices: prices,
      );

      final rowInvestedSum = rows.fold<int>(0, (s, r) => s + r.investedPaise);
      final rowValueSum = rows.fold<int>(0, (s, r) => s + r.currentValuePaise);
      final rowPnlSum = rows.fold<int>(0, (s, r) => s + r.pnlPaise);

      expect(summary.totalInvestedPaise, rowInvestedSum);
      expect(summary.totalCurrentValuePaise, rowValueSum);
      expect(summary.totalPnlPaise, rowPnlSum);
      expect(summary.totalPnlPaise, 9150 - 10100 + 15200);
    });
  });

  group('HoldingSorter', () {
    const holdings = [
      Holding(symbol: 'TCS', quantity: 1, averagePricePaise: 350000),
      Holding(symbol: 'INFY', quantity: 2, averagePricePaise: 160000),
      Holding(symbol: 'AXISBANK', quantity: 3, averagePricePaise: 110000),
    ];

    test('defaults to P&L descending and dynamically reorders as prices move', () {
      // Initial: INFY +20000, AXISBANK +3000, TCS -10000
      final initialPrices = <String, int>{
        'INFY': 170000,
        'AXISBANK': 111000,
        'TCS': 340000,
      };

      expect(
        HoldingSorter.sortSymbols(
          holdings: holdings,
          prices: initialPrices,
          sortConfig: const HoldingSortConfig(),
        ),
        ['INFY', 'AXISBANK', 'TCS'],
      );

      // TCS rallies from loss to +30000 gain, overtaking both INFY & AXISBANK.
      final movedPrices = <String, int>{
        'INFY': 170000, // +20000
        'AXISBANK': 109000, // -3000
        'TCS': 380000, // +30000
      };

      expect(
        HoldingSorter.sortSymbols(
          holdings: holdings,
          prices: movedPrices,
          sortConfig: const HoldingSortConfig(),
        ),
        ['TCS', 'INFY', 'AXISBANK'],
      );
    });

    test('supports sorting by symbol and current value', () {
      final prices = <String, int>{
        'INFY': 160000, // value 320000
        'AXISBANK': 115000, // value 345000
        'TCS': 350000, // value 350000
      };

      final bySymbolAsc = const HoldingSortConfig().toggle(HoldingSortField.symbol);
      expect(
        HoldingSorter.sortSymbols(
          holdings: holdings,
          prices: prices,
          sortConfig: bySymbolAsc,
        ),
        ['AXISBANK', 'INFY', 'TCS'],
      );

      final byValueDesc = bySymbolAsc.toggle(HoldingSortField.currentValue);
      expect(
        HoldingSorter.sortSymbols(
          holdings: holdings,
          prices: prices,
          sortConfig: byValueDesc,
        ),
        ['TCS', 'AXISBANK', 'INFY'],
      );
    });
  });

  group('AppFormatters', () {
    test('formats signed paise and percentage cleanly', () {
      expect(AppFormatters.formatPaise(145050), '₹1,450.50');
      expect(AppFormatters.formatSignedPaise(2505), '+₹25.05');
      expect(AppFormatters.formatSignedPaise(-2505), '-₹25.05');
      expect(AppFormatters.formatSignedPaise(0), '₹0.00');
      expect(AppFormatters.formatSignedPercent(2.5), '+2.50%');
      expect(AppFormatters.formatSignedPercent(-1.25), '-1.25%');
      expect(AppFormatters.formatSignedPercent(0), '0.00%');
    });
  });
}
