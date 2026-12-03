
import 'package:hive_flutter/hive_flutter.dart';
import 'package:trading_app/data/model/watchlist.dart';


class WatchlistRepository {
  static const String _boxName = 'watchlists';
  static const String _storageKey = 'items';

  late final Box<dynamic> _box;

  Future<void> initialize() async {
    _box = await Hive.openBox<dynamic>(_boxName);

    // Create a default watchlist on first launch.
    if (!_box.containsKey(_storageKey)) {
      await _box.put(_storageKey, <Map<String, dynamic>>[
        {
          'id': DateTime.now().microsecondsSinceEpoch.toString(),
          'name': 'My Watchlist',
          'stockSymbols': <String>[],
        },
      ]);
    }
  }

  List<Watchlist> getWatchlists() {
    final storedItems = _box.get(
      _storageKey,
      defaultValue: <dynamic>[],
    ) as List;

    return storedItems
        .map(
          (item) => Watchlist.fromJson(
        Map<String, dynamic>.from(item as Map),
      ),
    )
        .toList();
  }

  Future<void> _saveWatchlists(List<Watchlist> watchlists) async {
    await _box.put(
      _storageKey,
      watchlists.map((item) => item.toJson()).toList(),
    );
  }

  Future<void> addWatchlist(String name) async {
    final watchlists = getWatchlists();

    final watchlist = Watchlist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      stockSymbols: const [],
    );

    await _saveWatchlists([...watchlists, watchlist]);
  }

  Future<void> renameWatchlist(String id, String newName) async {
    final watchlists = getWatchlists();

    final updated = watchlists.map((watchlist) {
      if (watchlist.id == id) {
        return watchlist.copyWith(name: newName.trim());
      }
      return watchlist;
    }).toList();

    await _saveWatchlists(updated);
  }

  Future<void> deleteWatchlist(String id) async {
    final watchlists = getWatchlists()
        .where((watchlist) => watchlist.id != id)
        .toList();

    await _saveWatchlists(watchlists);
  }

  Future<void> addStock(String watchlistId, String symbol) async {
    final watchlists = getWatchlists();

    final updated = watchlists.map((watchlist) {
      if (watchlist.id != watchlistId ||
          watchlist.stockSymbols.contains(symbol)) {
        return watchlist;
      }

      return watchlist.copyWith(
        stockSymbols: [...watchlist.stockSymbols, symbol],
      );
    }).toList();

    await _saveWatchlists(updated);
  }

  Future<void> removeStock(String watchlistId, String symbol) async {
    final watchlists = getWatchlists();

    final updated = watchlists.map((watchlist) {
      if (watchlist.id != watchlistId) return watchlist;

      return watchlist.copyWith(
        stockSymbols: watchlist.stockSymbols
            .where((item) => item != symbol)
            .toList(),
      );
    }).toList();

    await _saveWatchlists(updated);
  }

  Future<void> reorderStock(
      String watchlistId,
      int oldIndex,
      int newIndex,
      ) async {
    final watchlists = getWatchlists();

    final updated = watchlists.map((watchlist) {
      if (watchlist.id != watchlistId) return watchlist;

      final symbols = [...watchlist.stockSymbols];

      if (oldIndex < 0 || oldIndex >= symbols.length) {
        return watchlist;
      }

      if (newIndex > oldIndex) newIndex--;

      if (newIndex < 0 || newIndex >= symbols.length) {
        return watchlist;
      }

      final symbol = symbols.removeAt(oldIndex);
      symbols.insert(newIndex, symbol);

      return watchlist.copyWith(stockSymbols: symbols);
    }).toList();

    await _saveWatchlists(updated);
  }

  Future<void> close() async {
    await _box.close();
  }
}
