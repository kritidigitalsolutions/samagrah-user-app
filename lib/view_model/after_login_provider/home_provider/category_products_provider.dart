import 'package:flutter_riverpod/legacy.dart';
import 'package:samagrah/model/response/product_res/product_response_model.dart';
import 'package:samagrah/repo/product_repo.dart';
import 'package:samagrah/view_model/after_login_provider/home_provider/home_provider.dart';

class CategoryProductsState {
  final List<Product> products;
  final Pagination? pagination;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int currentPage;
  final int totalPages;
  final int totalProducts;
  final String? selectedSubCategoryId;

  const CategoryProductsState({
    this.products = const [],
    this.pagination,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.currentPage = 1,
    this.totalPages = 1,
    this.totalProducts = 0,
    this.selectedSubCategoryId,
  });

  bool get hasMore =>
      pagination != null
          ? (pagination!.currentPage ?? 1) < (pagination!.totalPages ?? 1)
          : (currentPage < totalPages);

  CategoryProductsState copyWith({
    List<Product>? products,
    Pagination? pagination,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    int? currentPage,
    int? totalPages,
    int? totalProducts,
    String? selectedSubCategoryId,
    bool clearSubCategory = false,
  }) {
    return CategoryProductsState(
      products: products ?? this.products,
      pagination: pagination ?? this.pagination,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      totalProducts: totalProducts ?? this.totalProducts,
      selectedSubCategoryId: clearSubCategory
          ? null
          : (selectedSubCategoryId ?? this.selectedSubCategoryId),
    );
  }
}

class CategoryProductsNotifier extends StateNotifier<CategoryProductsState> {
  final ProductRepo _repo;
  final String _categoryType;
  static const int _limit = 10;

  CategoryProductsNotifier(this._repo, this._categoryType)
      : super(const CategoryProductsState()) {
    fetchInitial();
  }

  String? get _resolvedCategoryId =>
      (_categoryType.isEmpty || _categoryType == 'allItems')
          ? null
          : _categoryType;

  Future<void> fetchInitial() async {
    state = state.copyWith(isLoading: true, error: null, currentPage: 1);
    try {
      final res = await _repo.getProducts(
        page: 1,
        limit: _limit,
        categoryId: _resolvedCategoryId,
      );
      final products = res.data?.products ?? [];
      final pagination = res.data?.pagination;

      state = state.copyWith(
        isLoading: false,
        products: products,
        pagination: pagination,
        currentPage: pagination?.currentPage ?? 1,
        totalPages: pagination?.totalPages ?? 1,
        totalProducts: pagination?.totalProducts ?? products.length,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    final nextPage = state.currentPage + 1;
    state = state.copyWith(isLoadingMore: true);
    try {
      final res = await _repo.getProducts(
        page: nextPage,
        limit: _limit,
        categoryId: _resolvedCategoryId,
      );
      final newProducts = res.data?.products ?? [];
      final pagination = res.data?.pagination;

      // Deduplicate products by id
      final existingIds = state.products
          .map((p) => p.id)
          .where((id) => id != null && id.isNotEmpty)
          .toSet();
      final deduplicated = newProducts
          .where((p) => p.id == null || !existingIds.contains(p.id))
          .toList();

      final merged = [...state.products, ...deduplicated];
      state = state.copyWith(
        isLoadingMore: false,
        products: merged,
        pagination: pagination,
        currentPage: pagination?.currentPage ?? nextPage,
        totalPages: pagination?.totalPages ?? state.totalPages,
        totalProducts: pagination?.totalProducts ?? state.totalProducts,
      );
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }

  void selectSubCategory(String? subCategoryId) {
    if (subCategoryId == null) {
      state = state.copyWith(clearSubCategory: true);
    } else {
      state = state.copyWith(selectedSubCategoryId: subCategoryId);
    }
  }

  Future<void> refresh() async => fetchInitial();
}

final categoryProductsProvider = StateNotifierProvider.autoDispose
    .family<CategoryProductsNotifier, CategoryProductsState, String>(
  (ref, categoryType) {
    final repo = ref.watch(productRepoProvider);
    return CategoryProductsNotifier(repo, categoryType);
  },
);
