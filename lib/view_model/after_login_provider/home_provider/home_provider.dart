import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:samagrah/model/response/banner_res_model.dart';
import 'package:samagrah/repo/product_repo.dart';
import 'package:samagrah/view_model/after_login_provider/home_provider/product_state.dart';

final bottomNavProvider = StateProvider<int>((ref) => 0);

final productProvider = AsyncNotifierProvider<ProductNotifier, ProductState>(
  () => ProductNotifier(),
);

class ProductNotifier extends AsyncNotifier<ProductState> {
  final _repo = ProductRepo();
  int _currentPage = 1;
  bool _isLoadingMore = false;
  bool _hasNextPage = true;
  Timer? _searchDebounce;
  String _latestSearchQuery = '';

  @override
  Future<ProductState> build() async {
    ref.onDispose(() => _searchDebounce?.cancel());
    _currentPage = 1;
    _isLoadingMore = false;

    // Home screen needs all products to populate sections
    // (Most Trending, Daily Rituals, Popular, Puja Essentials)
    final res = await _repo.getProducts(all: true);
    final products = res.data?.products ?? [];
    final pagination = res.data?.pagination;
    _hasNextPage = pagination?.hasNextPage ?? false;

    return ProductState(
      allProducts: products,
      categoryProducts: products,
      customizeKitItems: products,
      categoryKitProducts: products,
      mostTrending: products.where((p) => p.isRecommended == true).toList(),
      dailyRituals: products.where((p) => p.isEveryDayRitual == true).toList(),
      popularProducts: products.where((p) => p.isMostUsed == true).toList(),
      poojaEssentials: products
          .where((p) => p.isMostPoojaEssentials == true)
          .toList(),
      pagination: pagination,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || _isLoadingMore || !_hasNextPage) return;

    _isLoadingMore = true;
    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final nextPage = _currentPage + 1;
      final res = await _repo.getProducts(page: nextPage, limit: 20);
      final newProducts = res.data?.products ?? [];
      final pagination = res.data?.pagination;

      _currentPage = nextPage;
      _hasNextPage = pagination?.hasNextPage ?? (newProducts.isNotEmpty);

      final existingIds = current.allProducts.map((p) => p.id).toSet();
      final filteredNew =
          newProducts.where((p) => !existingIds.contains(p.id)).toList();
      final updatedAll = [...current.allProducts, ...filteredNew];

      final updatedCategory = (current.selectedCategory == "all" ||
              current.selectedCategory.isEmpty)
          ? updatedAll
          : updatedAll
              .where((p) => (p.categoryId?.id ?? '') == current.selectedCategory)
              .toList();

      state = AsyncData(
        current.copyWith(
          allProducts: updatedAll,
          categoryProducts: updatedCategory,
          customizeKitItems: updatedAll,
          mostTrending:
              updatedAll.where((p) => p.isRecommended == true).toList(),
          dailyRituals:
              updatedAll.where((p) => p.isEveryDayRitual == true).toList(),
          popularProducts:
              updatedAll.where((p) => p.isMostUsed == true).toList(),
          poojaEssentials: updatedAll
              .where((p) => p.isMostPoojaEssentials == true)
              .toList(),
          pagination: pagination,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
    } finally {
      _isLoadingMore = false;
    }
  }

  /// ✅ categoryId._id se filter
  void filterByCategory(String? categoryId) {
    final current = state.value;
    if (current == null) return;

    final baseList = (categoryId == null || categoryId == "all")
        ? current.allProducts
        : current.allProducts
              .where((p) => (p.categoryId?.id ?? '') == categoryId)
              .toList();

    state = AsyncData(
      current.copyWith(
        selectedCategory: categoryId ?? "all",
        categoryProducts: baseList,
      ),
    );
  }

  void filterByCustKitCategory(String category) {
    final current = state.value;
    if (current == null) return;
    final norm = category.toLowerCase().trim();
    final baseList = norm == "all"
        ? current.customizeKitItems
        : current.customizeKitItems
              .where((p) => (p.category?.name ?? '').toLowerCase() == norm)
              .toList();
    state = AsyncData(
      current.copyWith(
        selectedKitCategory: norm == "all" ? "All" : norm,
        categoryKitProducts: baseList,
      ),
    );
  }

  void searchProducts(String query) {
    final current = state.value;
    if (current == null) return;

    _searchDebounce?.cancel();
    final term = query.trim();
    _latestSearchQuery = term;

    if (term.isEmpty) {
      state = AsyncData(
        current.copyWith(
          searchResults: [],
          searchQuery: "",
          isSearching: false,
          selectedCategory: "all",
        ),
      );
      return;
    }

    state = AsyncData(
      current.copyWith(searchQuery: query, isSearching: true),
    );

    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final res = await _repo.getProducts(
          search: term,
          page: 1,
          limit: 30,
        );
        if (_latestSearchQuery != term) return;
        final latest = state.value;
        if (latest == null) return;
        state = AsyncData(
          latest.copyWith(
            searchResults: res.data?.products ?? [],
            searchQuery: query,
            isSearching: false,
          ),
        );
      } catch (_) {
        if (_latestSearchQuery != term) return;
        final latest = state.value;
        if (latest == null) return;
        final lower = term.toLowerCase();
        final fallback = latest.allProducts
            .where((p) => (p.title ?? '').toLowerCase().contains(lower))
            .toList();
        state = AsyncData(
          latest.copyWith(
            searchResults: fallback,
            searchQuery: query,
            isSearching: false,
          ),
        );
      }
    });
  }
}

final imageSliderIndexProvider = StateProvider.family<int, String>(
  (ref, productId) => 0,
);

final productRepoProvider = Provider((ref) => ProductRepo());

final bannerProvider = FutureProvider<BannerResModel>((ref) async {
  return ref.read(productRepoProvider).getBanner();
});

final showAllDetailsProvider = StateProvider<bool>((ref) => false);
