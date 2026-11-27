import 'package:samagrah/model/response/product_res/product_response_model.dart';

class ProductState {
  final List<Product> allProducts;
  final List<Product> categoryProducts;

  final List<Product> mostTrending; // flags.isRecommended
  final List<Product> dailyRituals; // flags.isEveryDayRitual
  final List<Product> popularProducts; // flags.isMostUsed
  final List<Product> poojaEssentials; // flags.isMostPoojaEssentials

  // customize kit
  final List<Product> customizeKitItems;
  final List<Product> categoryKitProducts;
  final String selectedKitCategory;

  // search
  final List<Product> searchResults;
  final String searchQuery;

  final String selectedCategory;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;

  // Pagination
  final int currentPage;
  final int totalPages;
  final int totalProducts;
  final int limit;

  bool get hasMore => currentPage < totalPages;

  ProductState({
    this.allProducts = const [],
    this.categoryProducts = const [],
    this.mostTrending = const [],
    this.dailyRituals = const [],
    this.popularProducts = const [],
    this.poojaEssentials = const [],
    this.customizeKitItems = const [],
    this.categoryKitProducts = const [],
    this.selectedKitCategory = "All",
    this.searchResults = const [],
    this.searchQuery = "",
    this.selectedCategory = "all",
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.currentPage = 1,
    this.totalPages = 1,
    this.totalProducts = 0,
    this.limit = 10,
  });

  ProductState copyWith({
    List<Product>? allProducts,
    List<Product>? categoryProducts,
    List<Product>? mostTrending,
    List<Product>? dailyRituals,
    List<Product>? popularProducts,
    List<Product>? poojaEssentials,
    List<Product>? categoryKitProducts,
    List<Product>? customizeKitItems,
    List<Product>? searchResults,
    String? selectedCategory,
    String? selectedKitCategory,
    String? searchQuery,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    int? currentPage,
    int? totalPages,
    int? totalProducts,
    int? limit,
  }) {
    return ProductState(
      allProducts: allProducts ?? this.allProducts,
      categoryProducts: categoryProducts ?? this.categoryProducts,
      mostTrending: mostTrending ?? this.mostTrending,
      dailyRituals: dailyRituals ?? this.dailyRituals,
      popularProducts: popularProducts ?? this.popularProducts,
      poojaEssentials: poojaEssentials ?? this.poojaEssentials,
      customizeKitItems: customizeKitItems ?? this.customizeKitItems,
      categoryKitProducts: categoryKitProducts ?? this.categoryKitProducts,
      searchResults: searchResults ?? this.searchResults,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedKitCategory: selectedKitCategory ?? this.selectedKitCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      totalProducts: totalProducts ?? this.totalProducts,
      limit: limit ?? this.limit,
    );
  }
}
