import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:trading_app/data/repositories/watchlist_repository.dart';

void main() {
  late Directory tempDir;
  late WatchlistRepository repo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('watchlist_repo_test_');
    Hive.init(tempDir.path);
    repo = WatchlistRepository();
    await repo.initialize();
  });

  tearDown(() async {
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('supports create, rename, add, reorder, remove, delete and persists', () async {
    expect(repo.getWatchlists().length, 1);
    final defaultId = repo.getWatchlists().first.id;

    await repo.renameWatchlist(defaultId, 'Core');
    await repo.addStock(defaultId, 'RELIANCE');
    await repo.addStock(defaultId, 'TCS');
    await repo.addStock(defaultId, 'INFY');

    // Move index 0 (RELIANCE) to index 3 (end) -> ReorderableListView convention.
    await repo.reorderStock(defaultId, 0, 3);
    expect(repo.getWatchlists().first.stockSymbols, ['TCS', 'INFY', 'RELIANCE']);

    await repo.removeStock(defaultId, 'INFY');
    expect(repo.getWatchlists().first.stockSymbols, ['TCS', 'RELIANCE']);

    await repo.addWatchlist('Banking');
    expect(repo.getWatchlists().length, 2);

    // Simulate restart.
    await repo.close();
    final restarted = WatchlistRepository();
    await restarted.initialize();

    final lists = restarted.getWatchlists();
    expect(lists.length, 2);
    expect(lists[0].name, 'Core');
    expect(lists[0].stockSymbols, ['TCS', 'RELIANCE']);
    expect(lists[1].name, 'Banking');

    await restarted.deleteWatchlist(lists[1].id);
    expect(restarted.getWatchlists().length, 1);
  });
}
