import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:samagrah/model/response/banner_res_model.dart';
import 'package:samagrah/model/response/product_res/product_response_model.dart';
import 'package:samagrah/repo/product_repo.dart';
import 'package:samagrah/view_model/after_login_provider/home_provider/product_state.dart';

final bottomNavProvider = StateProvider<int>((ref) => 0);

final productProvider = AsyncNotifierProvider<ProductNotifier, ProductState>(
  () => ProductNotifier(),
);

class ProductNotifier extends AsyncNotifier<ProductState> {
  final _repo = ProductRepo();

  @override
  Future<ProductState> build() async {
    final res = await _repo.getProducts(page: 1, limit: 10);
    final products = res.data?.products ?? [];
    final pagination = res.data?.pagination;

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
      currentPage: pagination?.currentPage ?? 1,
      totalPages: pagination?.totalPages ?? 1,
      totalProducts: pagination?.totalProducts ?? products.length,
      limit: pagination?.limit ?? 10,
    );
  }

  /// Infinite scroll load more for home catalog
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final nextPage = current.currentPage + 1;
      final selectedCat =
          current.selectedCategory != 'all' ? current.selectedCategory : null;
      final res = await _repo.getProducts(
        page: nextPage,
        limit: current.limit,
        categoryId: selectedCat,
      );

      final newProducts = res.data?.products ?? [];
      final pagination = res.data?.pagination;

      // Deduplicate products by id
      final existingIds = current.allProducts
          .map((p) => p.id)
          .where((id) => id != null && id.isNotEmpty)
          .toSet();
      final deduplicated = newProducts
          .where((p) => p.id == null || !existingIds.contains(p.id))
          .toList();

      final merged = [...current.allProducts, ...deduplicated];
      final filteredCategory = current.selectedCategory == 'all'
          ? merged
          : merged
              .where((p) => (p.categoryId?.id ?? '') == current.selectedCategory)
              .toList();

      state = AsyncData(
        current.copyWith(
          isLoadingMore: false,
          allProducts: merged,
          categoryProducts: filteredCategory,
          customizeKitItems: merged,
          mostTrending: merged.where((p) => p.isRecommended == true).toList(),
          dailyRituals: merged.where((p) => p.isEveryDayRitual == true).toList(),
          popularProducts: merged.where((p) => p.isMostUsed == true).toList(),
          poojaEssentials:
              merged.where((p) => p.isMostPoojaEssentials == true).toList(),
          currentPage: pagination?.currentPage ?? nextPage,
          totalPages: pagination?.totalPages ?? current.totalPages,
          totalProducts: pagination?.totalProducts ?? current.totalProducts,
        ),
      );
    } catch (e) {
      state = AsyncData(
        current.copyWith(isLoadingMore: false, error: e.toString()),
      );
    }
  }

  /// Filter category with server pagination support
  Future<void> filterByCategory(String? categoryId) async {
    final current = state.value;
    final cat = (categoryId == null || categoryId.isEmpty) ? "all" : categoryId;

    if (current != null) {
      final isCategoryChanged = current.selectedCategory != cat;
      final baseList = cat == "all"
          ? current.allProducts
          : (isCategoryChanged
              ? <Product>[]
              : current.allProducts
                  .where((p) => (p.categoryId?.id ?? '') == cat)
                  .toList());
      state = AsyncData(
        current.copyWith(
          selectedCategory: cat,
          categoryProducts: baseList,
          isLoading: true,
          error: null,
        ),
      );
    }

    try {
      final res = await _repo.getProducts(
        page: 1,
        limit: current?.limit ?? 10,
        categoryId: cat != 'all' ? cat : null,
      );
      final products = res.data?.products ?? [];
      final pagination = res.data?.pagination;

      final updatedState = state.value ?? current ?? ProductState();
      // Prevent overlapping requests from incorrectly resetting the loading state
      if (updatedState.selectedCategory != cat) return;

      final existingIds = updatedState.allProducts
          .map((p) => p.id)
          .where((id) => id != null && id.isNotEmpty)
          .toSet();
      final deduplicated = products
          .where((p) => p.id == null || !existingIds.contains(p.id))
          .toList();
      final mergedAll = [...updatedState.allProducts, ...deduplicated];

      state = AsyncData(
        updatedState.copyWith(
          selectedCategory: cat,
          allProducts: cat == 'all' ? products : mergedAll,
          categoryProducts: products,
          mostTrending: cat == 'all'
              ? products.where((p) => p.isRecommended == true).toList()
              : updatedState.mostTrending,
          dailyRituals: cat == 'all'
              ? products.where((p) => p.isEveryDayRitual == true).toList()
              : updatedState.dailyRituals,
          popularProducts: cat == 'all'
              ? products.where((p) => p.isMostUsed == true).toList()
              : updatedState.popularProducts,
          poojaEssentials: cat == 'all'
              ? products.where((p) => p.isMostPoojaEssentials == true).toList()
              : updatedState.poojaEssentials,
          currentPage: pagination?.currentPage ?? 1,
          totalPages: pagination?.totalPages ?? 1,
          totalProducts: pagination?.totalProducts ?? products.length,
          isLoading: false,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      if (state.value != null && state.value?.selectedCategory == cat) {
        state = AsyncData(
          state.value!.copyWith(isLoading: false, error: e.toString()),
        );
      }
    }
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
    final term = query.toLowerCase().trim();
    if (term.isEmpty) {
      state = AsyncData(
        current.copyWith(
          searchResults: [],
          searchQuery: "",
          selectedCategory: "all",
        ),
      );
      return;
    }
    final results = current.allProducts.where((p) {
      return (p.title ?? '').toLowerCase().contains(term) ||
          (p.categoryId?.name ?? '').toLowerCase().contains(term);
    }).toList();
    state = AsyncData(
      current.copyWith(searchResults: results, searchQuery: query),
    );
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
