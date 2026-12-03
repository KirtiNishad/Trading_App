import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/data/model/stock.dart';
import 'package:trading_app/features/market/view_model/market_bloc.dart';
import 'package:trading_app/features/market/view_model/market_state.dart';
import 'package:trading_app/features/trading/view/trading_ticket_screen.dart';
import 'package:trading_app/features/watchlist/view_model/watch_list_event.dart';
import 'package:trading_app/features/watchlist/view_model/watch_list_state.dart';
import 'package:trading_app/features/watchlist/view_model/watchlist_bloc.dart';

class WatchlistScreen extends StatefulWidget {
  const WatchlistScreen({super.key});

  @override
  State<WatchlistScreen> createState() => _WatchlistScreenState();
}

class _WatchlistScreenState extends State<WatchlistScreen> {
  String? _selectedWatchlistId;

  Future<String?> _showNameDialog({
    required String title,
    String initialName = '',
  }) async {
    final controller = TextEditingController(text: initialName);

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Enter watchlist name',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              Navigator.pop(dialogContext, value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, controller.text);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();
    return result;
  }

  Future<void> _createWatchlist() async {
    final name = await _showNameDialog(title: 'Create Watchlist');

    if (!mounted || name == null || name.trim().isEmpty) return;

    context.read<WatchlistBloc>().add(CreateWatchlist(name));
  }

  Future<void> _renameWatchlist(String id, String currentName) async {
    final name = await _showNameDialog(
      title: 'Rename Watchlist',
      initialName: currentName,
    );

    if (!mounted || name == null || name.trim().isEmpty) return;

    context.read<WatchlistBloc>().add(
          RenameWatchlist(watchlistId: id, newName: name),
        );
  }

  Future<void> _deleteWatchlist(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Watchlist?'),
          content: const Text(
            'Are you sure you want to delete this watchlist?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    context.read<WatchlistBloc>().add(DeleteWatchlist(id));

    setState(() {
      if (_selectedWatchlistId == id) {
        _selectedWatchlistId = null;
      }
    });
  }

  void _showAddStockSheet(String watchlistId, List<String> existingSymbols) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final availableStocks = AppConstants.stocks
            .where((stock) => !existingSymbols.contains(stock.symbol))
            .toList();

        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * 0.65,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Add Stock',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: availableStocks.isEmpty
                      ? const Center(
                          child: Text('All available stocks are added.'),
                        )
                      : ListView.builder(
                          itemCount: availableStocks.length,
                          itemBuilder: (context, index) {
                            final stock = availableStocks[index];

                            return ListTile(
                              title: Text(
                                stock.symbol,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(stock.companyName),
                              trailing: const Icon(Icons.add_circle_outline),
                              onTap: () {
                                context.read<WatchlistBloc>().add(
                                      AddStockToWatchlist(
                                        watchlistId: watchlistId,
                                        symbol: stock.symbol,
                                      ),
                                    );

                                Navigator.pop(sheetContext);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Stock? _findStock(String symbol) {
    for (final stock in AppConstants.stocks) {
      if (stock.symbol == symbol) return stock;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Watchlists'),
        centerTitle: false,
        actions: [
          IconButton(
            tooltip: 'Create Watchlist',
            onPressed: _createWatchlist,
            icon: const Icon(Icons.playlist_add),
          ),
        ],
      ),
      body: BlocConsumer<WatchlistBloc, WatchlistState>(
        listenWhen: (previous, current) =>
            current.watchlists.length > previous.watchlists.length &&
            previous.status == WatchlistStatus.loaded,
        listener: (context, state) {
          if (state.watchlists.isNotEmpty) {
            setState(() {
              _selectedWatchlistId = state.watchlists.last.id;
            });
          }
        },
        builder: (context, watchlistState) {
          if (watchlistState.status == WatchlistStatus.loading ||
              watchlistState.status == WatchlistStatus.initial) {
            return const Center(child: CircularProgressIndicator());
          }

          if (watchlistState.status == WatchlistStatus.failure) {
            return Center(
              child: Text(
                watchlistState.errorMessage ?? 'Unable to load watchlists',
              ),
            );
          }

          final watchlists = watchlistState.watchlists;

          if (watchlists.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bookmark_border, size: 56),
                  const SizedBox(height: 12),
                  const Text('No watchlists available'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _createWatchlist,
                    icon: const Icon(Icons.add),
                    label: const Text('Create Watchlist'),
                  ),
                ],
              ),
            );
          }

          // Keep the selected watchlist valid after create/delete.
          final selectedExists = watchlists.any(
            (item) => item.id == _selectedWatchlistId,
          );

          final selectedWatchlist = selectedExists
              ? watchlists.firstWhere((item) => item.id == _selectedWatchlistId)
              : watchlists.first;

          if (_selectedWatchlistId != selectedWatchlist.id) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                setState(() {
                  _selectedWatchlistId = selectedWatchlist.id;
                });
              }
            });
          }

          final stocks = selectedWatchlist.stockSymbols
              .map(_findStock)
              .whereType<Stock>()
              .toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey(
                          '${selectedWatchlist.id}_${selectedWatchlist.name}',
                        ),
                        initialValue: selectedWatchlist.id,
                        decoration: const InputDecoration(
                          labelText: 'Select Watchlist',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: watchlists.map((watchlist) {
                          return DropdownMenuItem(
                            value: watchlist.id,
                            child: Text(watchlist.name),
                          );
                        }).toList(),
                        onChanged: (id) {
                          if (id != null) {
                            setState(() => _selectedWatchlistId = id);
                          }
                        },
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (action) {
                        if (action == 'create') {
                          _createWatchlist();
                        } else if (action == 'rename') {
                          _renameWatchlist(
                            selectedWatchlist.id,
                            selectedWatchlist.name,
                          );
                        } else if (action == 'delete') {
                          _deleteWatchlist(selectedWatchlist.id);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'create',
                          child: Text('New Watchlist'),
                        ),
                        PopupMenuItem(value: 'rename', child: Text('Rename')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Text(
                      '${selectedWatchlist.stockSymbols.length} stocks',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => _showAddStockSheet(
                        selectedWatchlist.id,
                        selectedWatchlist.stockSymbols,
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Stock'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: stocks.isEmpty
                    ? const Center(
                        child: Text('Add stocks to start tracking them.'),
                      )
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: stocks.length,
                        onReorder: (oldIndex, newIndex) {
                          context.read<WatchlistBloc>().add(
                                ReorderWatchlistStock(
                                  watchlistId: selectedWatchlist.id,
                                  oldIndex: oldIndex,
                                  newIndex: newIndex,
                                ),
                              );
                        },
                        itemBuilder: (context, index) {
                          final stock = stocks[index];

                          return RepaintBoundary(
                            key: ValueKey(stock.symbol),
                            child: ListTile(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => TradingTicketScreen(
                                      symbol: stock.symbol,
                                    ),
                                  ),
                                );
                              },
                              title: Text(
                                stock.symbol,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(stock.companyName),
                              trailing: SizedBox(
                                width: 185,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: _WatchlistStockPrice(
                                        symbol: stock.symbol,
                                        baselinePaise: stock.initialPricePaise,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Remove stock',
                                      constraints: const BoxConstraints(
                                        minWidth: 36,
                                        minHeight: 36,
                                      ),
                                      padding: EdgeInsets.zero,
                                      icon: const Icon(Icons.close, size: 18),
                                      onPressed: () {
                                        context.read<WatchlistBloc>().add(
                                              RemoveStockFromWatchlist(
                                                watchlistId:
                                                    selectedWatchlist.id,
                                                symbol: stock.symbol,
                                              ),
                                            );
                                      },
                                    ),
                                    ReorderableDragStartListener(
                                      index: index,
                                      child: const Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.drag_handle,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
}

class _WatchlistStockPrice extends StatelessWidget {
  final String symbol;
  final int baselinePaise;

  const _WatchlistStockPrice({
    required this.symbol,
    required this.baselinePaise,
  });

  @override
  Widget build(BuildContext context) {
    return BlocSelector<MarketBloc, MarketState, int?>(
      selector: (state) => state.prices[symbol],
      builder: (context, price) {
        if (price == null) {
          return const Text(
            '--',
            textAlign: TextAlign.end,
            style: TextStyle(fontWeight: FontWeight.bold),
          );
        }

        final change = price - baselinePaise;
        final changePercent =
            baselinePaise == 0 ? 0.0 : (change / baselinePaise) * 100;
        final color = change > 0
            ? Colors.green
            : change < 0
                ? Colors.red
                : Colors.grey;

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              AppFormatters.formatPaise(price),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${AppFormatters.formatSignedPaise(change)} '
              '(${AppFormatters.formatSignedPercent(changePercent)})',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: color,
              ),
            ),
          ],
        );
      },
    );
  }
}
