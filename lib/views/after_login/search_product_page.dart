import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:samagrah/res/app_colors.dart';
import 'package:samagrah/utils/components.dart';
import 'package:samagrah/utils/textstyle.dart';
import 'package:samagrah/view_model/after_login_provider/home_provider/home_provider.dart';
import 'package:samagrah/view_model/after_login_provider/home_provider/search_products_provider.dart';
import 'package:samagrah/views/custom_widget/Product_card.dart';
import 'package:samagrah/views/custom_loader.dart/skeleton_widgets.dart';
import 'package:samagrah/views/global_widgets/bottom_cart_bar.dart';

class SearchProductPage extends ConsumerStatefulWidget {
  const SearchProductPage({super.key});

  @override
  ConsumerState<SearchProductPage> createState() => _SearchProductPageState();
}

class _SearchProductPageState extends ConsumerState<SearchProductPage> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _currentQuery = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(searchProductsProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _performSearch(String query) {
    setState(() => _currentQuery = query);
    ref.read(searchProductsProvider.notifier).onQueryChanged(query);
    // Backward compatibility for anything watching productState.searchResults
    ref.read(productProvider.notifier).searchProducts(query);
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(searchProductsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(title: "Search Product"),
      body: Stack(
        children: [
          Column(
            children: [
              // ====================== Search Bar ======================
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: text14(color: AppColors.white),
                  cursorColor: AppColors.white,
                  onChanged: _performSearch,
                  decoration: InputDecoration(
                    hintText: 'Search "diya", "agarbatti", "dhoop"',
                    hintStyle: text14(color: AppColors.grey100),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.grey100,
                    ),
                    suffixIcon: _currentQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(
                              Icons.clear,
                              color: AppColors.grey100,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              _performSearch('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.primary,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              // ====================== Search Results ======================
              Expanded(
                child: Builder(
                  builder: (context) {
                    if (_currentQuery.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search,
                              size: 80,
                              color: AppColors.grey300,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Search for Puja items',
                              style: text16(color: AppColors.grey),
                            ),
                          ],
                        ),
                      );
                    }

                    if (searchState.isLoading && searchState.products.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: ProductGridSkeleton(
                          crossAxisCount: 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          itemCount: 6,
                          padding: EdgeInsets.fromLTRB(8, 8, 8, 80),
                        ),
                      );
                    }

                    if (searchState.error != null && searchState.products.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Could not load search results",
                              style: text14(color: AppColors.error),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () => ref
                                  .read(searchProductsProvider.notifier)
                                  .retry(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.button,
                              ),
                              child: Text(
                                "Retry",
                                style: text13(color: AppColors.white),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final results = searchState.products;

                    if (results.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 80,
                              color: AppColors.grey300,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No results found for "$_currentQuery"',
                              style: text15(fontWeight: FontWeight.w500),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Try different keywords',
                              style: text13(color: AppColors.grey),
                            ),
                          ],
                        ),
                      );
                    }

                    // ====================== Results Grid ======================
                    final countDisplay = searchState.totalProducts > 0
                        ? searchState.totalProducts
                        : results.length;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: Text(
                            'Found $countDisplay results for "$_currentQuery"',
                            style: text15(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Expanded(
                          child: AnimationLimiter(
                            key: ValueKey("search_${results.length}"),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final textScale =
                                    MediaQuery.maybeTextScalerOf(context)
                                            ?.scale(1.0) ??
                                        1.0;
                                final cardWidth =
                                    (constraints.maxWidth - 16 - 12) / 3;
                                final imageHeight = cardWidth;
                                final dynamicInfoHeight =
                                    (120.0 * textScale).clamp(115.0, 160.0);
                                final ratio = cardWidth /
                                    (imageHeight + dynamicInfoHeight);

                                return CustomScrollView(
                                  controller: _scrollController,
                                  slivers: [
                                    SliverPadding(
                                      padding: const EdgeInsets.fromLTRB(
                                        8,
                                        0,
                                        0,
                                        0,
                                      ),
                                      sliver: SliverGrid(
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 3,
                                          childAspectRatio: ratio,
                                          crossAxisSpacing: 10,
                                          mainAxisSpacing: 10,
                                        ),
                                        delegate: SliverChildBuilderDelegate(
                                          (context, index) {
                                            final product = results[index];

                                            return AnimationConfiguration
                                                .staggeredGrid(
                                              position: index,
                                              columnCount: 3,
                                              duration: const Duration(
                                                milliseconds: 400,
                                              ),
                                              child: SlideAnimation(
                                                verticalOffset: 60,
                                                child: FadeInAnimation(
                                                  child: ScaleAnimation(
                                                    scale: 0.92,
                                                    child: ProductCard(
                                                      product: product,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                          childCount: results.length,
                                        ),
                                      ),
                                    ),
                                    if (searchState.isLoadingMore)
                                      const SliverToBoxAdapter(
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            vertical: 16,
                                          ),
                                          child: Center(
                                            child: CircularProgressIndicator(
                                              color: AppColors.button,
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (searchState.error != null &&
                                        !searchState.isLoadingMore &&
                                        results.isNotEmpty)
                                      SliverToBoxAdapter(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          child: Center(
                                            child: Column(
                                              children: [
                                                Text(
                                                  "Failed to load more results",
                                                  style: text12(
                                                    color: AppColors.grey500,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                ElevatedButton(
                                                  style:
                                                      ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        AppColors.button,
                                                    foregroundColor:
                                                        Colors.white,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 8,
                                                    ),
                                                  ),
                                                  onPressed: () => ref
                                                      .read(
                                                        searchProductsProvider
                                                            .notifier,
                                                      )
                                                      .loadMore(),
                                                  child: const Text("Retry"),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    const SliverToBoxAdapter(
                                      child: SizedBox(height: 80),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
          BottomCartBar(),
        ],
      ),
    );
  }
}
