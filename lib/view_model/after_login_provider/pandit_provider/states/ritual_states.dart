import 'package:samagrah/model/response/pagination_model.dart';
import 'package:samagrah/model/response/pandit_res/ritual_res_model.dart';

class RitualState {
  final List<RitualData> rituals;
  final List<RitualData> searchResults;
  final bool isLoading;
  final bool isLoadingMore;
  final Pagination? pagination;
  final String? error;

  RitualState({
    this.rituals = const [],
    this.searchResults = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.pagination,
    this.error,
  });

  RitualState copyWith({
    List<RitualData>? rituals,
    List<RitualData>? searchResults,
    bool? isLoading,
    bool? isLoadingMore,
    Pagination? pagination,
    String? error,
  }) {
    return RitualState(
      rituals: rituals ?? this.rituals,
      searchResults: searchResults ?? this.searchResults,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      pagination: pagination ?? this.pagination,
      error: error,
    );
  }
}
