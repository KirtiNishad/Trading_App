# 021 Trading App (Flutter)

A simulated real-time equity trading app built with Flutter, `flutter_bloc`, and Hive persistence.

## Run Instructions

No extra backend or environment setup is required.

```bash
flutter pub get
flutter run
```

To run the test suite:

```bash
flutter test
```

## Features

1. **Market (Live Prices Mimic)**
   - Continuously streaming mock price feed (`MockMarketDataService`) across 10 NSE stocks (`RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`).
   - Runtime-configurable tick rate (`5/s`, `7/s`, `20/s`, `67/s`) in the AppBar to verify smooth rendering under normal and stress load.
   - Per-row `BlocSelector` + `RepaintBoundary` and brief directional green/red tick flashes.

2. **Watchlist**
   - Create, rename, and delete multiple watchlists persisted in Hive.
   - Add stocks from the 10-stock picker, remove stocks, and drag-to-reorder (`ReorderableListView`).
   - Per-row `BlocSelector` bindings keep drag interactions smooth and live prices identical across watchlists.
   - Tapping any stock opens the Buy/Sell ticket pre-filled for that symbol.

3. **Buy/Sell Ticket & Orders**
   - Live LTP and real-time projected order value (`qty × LTP`).
   - Inline validation for fractional, negative, zero quantities, available cash balance (Buy), and held quantity (Sell).
   - Executes at the latest market LTP at submission time, persists wallet/holdings/order history in Hive, and navigates to an **Order Confirmation** screen.
   - Persisted **Orders** tab shows execution history.

4. **Holdings**
   - Real-time portfolio view showing each holding's symbol, quantity, average cost, LTP, current value, and P&L (₹ and %).
   - Top aggregate summary card (Total P&L ₹ & %, Invested, Current Value) always equal to the exact sum of individual holdings.
   - Sortable by **P&L** (default descending), **Symbol**, and **Current Value**, with live dynamic re-sorting as prices move.
   - Tapping a holding opens the Buy/Sell ticket pre-filled for that stock.

## Architecture & Money Handling

- **Single Source of Truth:** `MockMarketDataService` → `MarketRepository` → `MarketBloc` broadcasts live prices across Market, Watchlist, Trading Ticket, and Holdings.
- **Exact Money Math:** All prices, wallet balances, average costs, order totals, and P&L values are stored and calculated in integer **paise** (`int`) to eliminate floating-point drift, formatted via `AppFormatters` only at presentation time.
- **Persistence:** Local persistence uses Hive (`watchlists` and `trading_data` boxes) via `WatchlistRepository` and `TradingRepository`.
