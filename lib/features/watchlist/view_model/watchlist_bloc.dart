import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/data/repositories/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/view_model/watch_list_event.dart';
import 'package:trading_app/features/watchlist/view_model/watch_list_state.dart';

class WatchlistBloc extends Bloc<WatchlistEvent, WatchlistState> {
  final WatchlistRepository _watchlistRepository;

  WatchlistBloc({
    required this._watchlistRepository,
  }) : super(const WatchlistState()) {
    on<LoadWatchlists>(_onLoadWatchlists);
    on<CreateWatchlist>(_onCreateWatchlist);
    on<RenameWatchlist>(_onRenameWatchlist);
    on<DeleteWatchlist>(_onDeleteWatchlist);
    on<AddStockToWatchlist>(_onAddStock);
    on<RemoveStockFromWatchlist>(_onRemoveStock);
    on<ReorderWatchlistStock>(_onReorderStock);
  }

  Future<void> _onLoadWatchlists(
    LoadWatchlists event,
    Emitter<WatchlistState> emit,
  ) async {
    try {
      emit(state.copyWith(status: WatchlistStatus.loading, errorMessage: null));

      final watchlists = _watchlistRepository.getWatchlists();

      emit(
        state.copyWith(
          status: WatchlistStatus.loaded,
          watchlists: watchlists,
          errorMessage: null,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: WatchlistStatus.failure,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> _onCreateWatchlist(
    CreateWatchlist event,
    Emitter<WatchlistState> emit,
  ) async {
    final name = event.name.trim();

    if (name.isEmpty) {
      emit(state.copyWith(errorMessage: 'Watchlist name cannot be empty'));
      return;
    }

    try {
      await _watchlistRepository.addWatchlist(name);
      emit(
        state.copyWith(
          watchlists: _watchlistRepository.getWatchlists(),
          errorMessage: null,
        ),
      );
    } catch (error) {
      emit(state.copyWith(errorMessage: error.toString()));
    }
  }

  Future<void> _onRenameWatchlist(
    RenameWatchlist event,
    Emitter<WatchlistState> emit,
  ) async {
    final name = event.newName.trim();

    if (name.isEmpty) {
      emit(state.copyWith(errorMessage: 'Watchlist name cannot be empty'));
      return;
    }

    try {
      await _watchlistRepository.renameWatchlist(event.watchlistId, name);

      emit(
        state.copyWith(
          watchlists: _watchlistRepository.getWatchlists(),
          errorMessage: null,
        ),
      );
    } catch (error) {
      emit(state.copyWith(errorMessage: error.toString()));
    }
  }

  Future<void> _onDeleteWatchlist(
    DeleteWatchlist event,
    Emitter<WatchlistState> emit,
  ) async {
    try {
      await _watchlistRepository.deleteWatchlist(event.watchlistId);

      emit(
        state.copyWith(
          watchlists: _watchlistRepository.getWatchlists(),
          errorMessage: null,
        ),
      );
    } catch (error) {
      emit(state.copyWith(errorMessage: error.toString()));
    }
  }

  Future<void> _onAddStock(
    AddStockToWatchlist event,
    Emitter<WatchlistState> emit,
  ) async {
    try {
      await _watchlistRepository.addStock(event.watchlistId, event.symbol);

      emit(
        state.copyWith(
          watchlists: _watchlistRepository.getWatchlists(),
          errorMessage: null,
        ),
      );
    } catch (error) {
      emit(state.copyWith(errorMessage: error.toString()));
    }
  }

  Future<void> _onRemoveStock(
    RemoveStockFromWatchlist event,
    Emitter<WatchlistState> emit,
  ) async {
    try {
      await _watchlistRepository.removeStock(event.watchlistId, event.symbol);

      emit(
        state.copyWith(
          watchlists: _watchlistRepository.getWatchlists(),
          errorMessage: null,
        ),
      );
    } catch (error) {
      emit(state.copyWith(errorMessage: error.toString()));
    }
  }

  Future<void> _onReorderStock(
    ReorderWatchlistStock event,
    Emitter<WatchlistState> emit,
  ) async {
    try {
      await _watchlistRepository.reorderStock(
        event.watchlistId,
        event.oldIndex,
        event.newIndex,
      );

      emit(
        state.copyWith(
          watchlists: _watchlistRepository.getWatchlists(),
          errorMessage: null,
        ),
      );
    } catch (error) {
      emit(state.copyWith(errorMessage: error.toString()));
    }
  }
}
