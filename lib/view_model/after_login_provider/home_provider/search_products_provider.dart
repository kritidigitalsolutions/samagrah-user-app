import 'dart:async';
import 'package:flutter_riverpod/legacy.dart';
import 'package:samagrah/model/response/product_res/product_response_model.dart';
import 'package:samagrah/repo/product_repo.dart';
import 'package:samagrah/view_model/after_login_provider/home_provider/home_provider.dart';

class SearchProductsState {
  final List<Product> products;
  final String query;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int currentPage;
  final int totalPages;
  final int totalProducts;

  const SearchProductsState({
    this.products = const [],
    this.query = '',
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.currentPage = 1,
    this.totalPages = 1,
    this.totalProducts = 0,
  });

  bool get hasMore => currentPage < totalPages;

  SearchProductsState copyWith({
    List<Product>? products,
    String? query,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    int? currentPage,
    int? totalPages,
    int? totalProducts,
  }) {
    return SearchProductsState(
      products: products ?? this.products,
      query: query ?? this.query,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      totalProducts: totalProducts ?? this.totalProducts,
    );
  }
}

class SearchProductsNotifier extends StateNotifier<SearchProductsState> {
  final ProductRepo _repo;
  static const int _limit = 10;

  Timer? _debounceTimer;
  int _activeRequestId = 0;

  SearchProductsNotifier(this._repo) : super(const SearchProductsState());

  void onQueryChanged(String query) {
    _debounceTimer?.cancel();
    final cleanQuery = query.trim();

    if (cleanQuery.isEmpty) {
      _activeRequestId++;
      state = const SearchProductsState();
      return;
    }

    // Set immediate loading state with the typed query
    state = state.copyWith(
      query: cleanQuery,
      isLoading: true,
      error: null,
      currentPage: 1,
    );

    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      final reqId = ++_activeRequestId;
      try {
        final res = await _repo.getProducts(
          page: 1,
          limit: _limit,
          search: cleanQuery,
        );

        // Cancel / safely ignore stale search responses
        if (reqId != _activeRequestId) return;

        final products = res.data?.products ?? [];
        final pagination = res.data?.pagination;

        state = state.copyWith(
          isLoading: false,
          products: products,
          currentPage: pagination?.currentPage ?? 1,
          totalPages: pagination?.totalPages ?? 1,
          totalProducts: pagination?.totalProducts ?? products.length,
        );
      } catch (e) {
        if (reqId == _activeRequestId) {
          state = state.copyWith(isLoading: false, error: e.toString());
        }
      }
    });
  }

  Future<void> loadMore() async {
    if (state.isLoading ||
        state.isLoadingMore ||
        !state.hasMore ||
        state.query.trim().isEmpty) {
      return;
    }

    final reqId = _activeRequestId;
    final nextPage = state.currentPage + 1;
    state = state.copyWith(isLoadingMore: true);

    try {
      final res = await _repo.getProducts(
        page: nextPage,
        limit: _limit,
        search: state.query.trim(),
      );

      // Check for stale response
      if (reqId != _activeRequestId) return;

      final incoming = res.data?.products ?? [];
      final pagination = res.data?.pagination;

      // Deduplicate products by id
      final existingIds = state.products
          .map((p) => p.id)
          .where((id) => id != null && id.isNotEmpty)
          .toSet();
      final deduplicated = incoming
          .where((p) => p.id == null || !existingIds.contains(p.id))
          .toList();

      final merged = [...state.products, ...deduplicated];
      state = state.copyWith(
        isLoadingMore: false,
        products: merged,
        currentPage: pagination?.currentPage ?? nextPage,
        totalPages: pagination?.totalPages ?? state.totalPages,
        totalProducts: pagination?.totalProducts ?? state.totalProducts,
      );
    } catch (e) {
      if (reqId == _activeRequestId) {
        state = state.copyWith(isLoadingMore: false, error: e.toString());
      }
    }
  }

  void retry() {
    if (state.query.isNotEmpty) {
      onQueryChanged(state.query);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}

final searchProductsProvider = StateNotifierProvider.autoDispose<
    SearchProductsNotifier, SearchProductsState>((ref) {
  final repo = ref.watch(productRepoProvider);
  return SearchProductsNotifier(repo);
});
