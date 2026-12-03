import 'package:equatable/equatable.dart';

abstract class WatchlistEvent extends Equatable {
  const WatchlistEvent();

  @override
  List<Object?> get props => [];
}

// Load all saved watchlists.
class LoadWatchlists extends WatchlistEvent {
  const LoadWatchlists();
}

// Create a new watchlist.
class CreateWatchlist extends WatchlistEvent {
  final String name;

  const CreateWatchlist(this.name);

  @override
  List<Object?> get props => [name];
}

// Rename an existing watchlist.
class RenameWatchlist extends WatchlistEvent {
  final String watchlistId;
  final String newName;

  const RenameWatchlist({required this.watchlistId, required this.newName});

  @override
  List<Object?> get props => [watchlistId, newName];
}

// Delete a watchlist.
class DeleteWatchlist extends WatchlistEvent {
  final String watchlistId;

  const DeleteWatchlist(this.watchlistId);

  @override
  List<Object?> get props => [watchlistId];
}

// Add a stock to a watchlist.
class AddStockToWatchlist extends WatchlistEvent {
  final String watchlistId;
  final String symbol;

  const AddStockToWatchlist({required this.watchlistId, required this.symbol});

  @override
  List<Object?> get props => [watchlistId, symbol];
}

// Remove a stock from a watchlist.
class RemoveStockFromWatchlist extends WatchlistEvent {
  final String watchlistId;
  final String symbol;

  const RemoveStockFromWatchlist({
    required this.watchlistId,
    required this.symbol,
  });

  @override
  List<Object?> get props => [watchlistId, symbol];
}

// Reorder stocks inside a watchlist.
class ReorderWatchlistStock extends WatchlistEvent {
  final String watchlistId;
  final int oldIndex;
  final int newIndex;

  const ReorderWatchlistStock({
    required this.watchlistId,
    required this.oldIndex,
    required this.newIndex,
  });

  @override
  List<Object?> get props => [watchlistId, oldIndex, newIndex];
}
