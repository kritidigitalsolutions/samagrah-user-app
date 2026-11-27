import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:dio/dio.dart';
import 'package:samagrah/data/exception/app_exception.dart';
import 'package:samagrah/res/app_urls.dart';
import 'package:samagrah/view_model/after_login_provider/home_provider/product_state.dart';
import 'package:samagrah/model/response/banner_res_model.dart';
import 'package:samagrah/model/response/product_res/product_response_model.dart';
import 'package:samagrah/res/app_colors.dart';
import 'package:samagrah/routes/app_routes.dart';
import 'package:samagrah/utils/components.dart';
import 'package:samagrah/utils/auth_guard.dart';
import 'package:samagrah/utils/localStogare_service/auth_localStorage_service.dart';
import 'package:samagrah/utils/service/helper_methods.dart';
import 'package:samagrah/utils/textstyle.dart';
import 'package:samagrah/view_model/after_login_provider/account_provider.dart';
import 'package:samagrah/view_model/after_login_provider/home_provider/category_provider.dart';
import 'package:samagrah/view_model/after_login_provider/home_provider/home_provider.dart';
import 'package:samagrah/view_model/after_login_provider/home_provider/pending_review_provider.dart';
import 'package:samagrah/views/after_login/product/daliy_pooja_essential_page.dart';
import 'package:samagrah/views/custom_loader.dart/skeleton_widgets.dart';
import 'package:samagrah/views/custom_widget/Product_card.dart';
import 'package:samagrah/views/custom_widget/pending_review_card.dart';
import 'package:samagrah/views/global_widgets/bottom_cart_bar.dart';
import 'package:samagrah/views/service_pages/location_provider.dart';

import '../../view_model/after_login_provider/home_provider/notification_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _authErrorShown = false;
  final ScrollController _homeScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _checkTokenValidity();
    _homeScrollController.addListener(_onHomeScroll);
  }

  void _onHomeScroll() {
    if (_homeScrollController.position.pixels >=
        _homeScrollController.position.maxScrollExtent - 200) {
      ref.read(productProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _homeScrollController.dispose();
    super.dispose();
  }

  Future<void> _checkTokenValidity() async {
    // ── Apple 5.1.1(v): guests (no token) skip all token-validity checks.
    // The session-expired dialog is only shown to users who were previously
    // logged in and whose token has since expired.
    final token = await AuthLocalstorageService.getToken();
    if (token == null || token.trim().isEmpty) return; // guest → no popup

    try {
      final dio = Dio();
      final response = await dio.get(
        AppUrls.verifyToken,
        options: Options(headers: {"Authorization": "Bearer $token"}),
      );

      if (response.data != null && response.data is Map) {
        final data = response.data as Map;
        final bool isValid = data['valid'] ?? true;
        final bool isExpired = data['expired'] ?? false;
        if (!isValid || isExpired) {
          _maybeShowAuthPopup(UnauthorizedException("Token has expired"));
        }
      }
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode ?? 0;
      if (statusCode == 401 || statusCode == 403) {
        _maybeShowAuthPopup(UnauthorizedException("Token verification failed"));
      } else if (e.response?.data != null && e.response?.data is Map) {
        final data = e.response!.data as Map;
        final bool isValid = data['valid'] ?? true;
        final bool isExpired = data['expired'] ?? false;
        if (!isValid || isExpired) {
          _maybeShowAuthPopup(UnauthorizedException("Token has expired"));
        }
      }
    } catch (e) {
      debugPrint("Error validating session: $e");
    }
  }

  // ── Auth Error Helpers ────────────────────────────────────────────────────
  bool _isAuthError(Object? error) {
    return error is UnauthorizedException;
  }

  Future<void> _maybeShowAuthPopup(Object? error) async {
    if (!_isAuthError(error)) return;
    if (_authErrorShown) return;
    final token = await AuthLocalstorageService.getToken();
    if (token == null || token.trim().isEmpty) return; // Guests never show session expired dialog
    _authErrorShown = true;
    // Use addPostFrameCallback so dialog is shown after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showAuthErrorDialog();
    });
  }

  void _showAuthErrorDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _AuthErrorDialog(
        onLogout: () async {
          Navigator.of(ctx).pop();
          await AuthLocalstorageService.clear();
          if (mounted) {
            Navigator.of(
              context,
            ).pushNamedAndRemoveUntil(AppRoutes.loginPage, (route) => false);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(userProvider);
    final productState = ref.watch(productProvider);
    final selectedCategory = productState.value?.selectedCategory ?? "all";
    final location = ref.watch(locationProvider);
    final bannerAsync = ref.watch(bannerProvider);
    final categoryAsync = ref.watch(categoryProvider);

    // ── Listen for auth/token errors on all home providers ────────────────
    ref.listen<AsyncValue<ProductState>>(productProvider, (_, next) {
      if (next is AsyncError) _maybeShowAuthPopup((next as AsyncError).error);
    });
    ref.listen<AsyncValue<BannerResModel>>(bannerProvider, (_, next) {
      next.whenOrNull(error: (e, _) => _maybeShowAuthPopup(e));
    });
    ref.listen<AsyncValue>(categoryProvider, (_, next) {
      next.whenOrNull(error: (e, _) => _maybeShowAuthPopup(e));
    });

    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(color: AppColors.background),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────────────
              Container(
                decoration: BoxDecoration(color: AppColors.headerCard),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 50, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Everything for your',
                            style: text15(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Puja',
                            style: text15(fontWeight: FontWeight.bold),
                          ),
                          InkWell(
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.locationPage,
                              arguments: false,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 14,
                                  color: AppColors.grey,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  (location?.city != null &&
                                          location?.state != null)
                                      ? "${location!.city}, ${location.state}"
                                      : "Select Location",
                                  style: text12(fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      userAsync.when(
                        data: (user) {
                          final imgUrl = (user?['profileImage'] ?? '').toString();
                          // ── Apple 5.1.1(v): profile is account-based → auth gate
                          return GestureDetector(
                            onTap: () => AuthGuard.run(
                              context,
                              message:
                                  'Sign in to view and manage your profile.',
                              onAuthed: () => Navigator.pushNamed(
                                context,
                                AppRoutes.profile,
                              ),
                            ),
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.grey200,
                              ),
                              child: ClipOval(
                                child: imgUrl.isNotEmpty
                                    ? CustomCachedImage(
                                        imageUrl: imgUrl,
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        shape: BoxShape.circle,
                                      )
                                    : const Icon(
                                        Icons.person,
                                        size: 30,
                                        color: AppColors.grey,
                                      ),
                              ),
                            ),
                          );
                        },
                        loading: () => const SizedBox(
                          width: 50,
                          height: 50,
                          child: Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        error: (e, _) => GestureDetector(
                          onTap: () => AuthGuard.run(
                            context,
                            message:
                                'Sign in to view and manage your profile.',
                            onAuthed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.profile,
                            ),
                          ),
                          child: const Icon(Icons.person, size: 30),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Search + Icons ───────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 5,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.searchProduct,
                        ),
                        child: AbsorbPointer(
                          child: TextField(
                            style: text14(
                              fontWeight: FontWeight.normal,
                              color: AppColors.white,
                            ),
                            cursorColor: AppColors.white,
                            decoration: InputDecoration(
                              hintText: 'Search "diya", "agarbatti", "dhoop"',
                              hintStyle: text14(color: AppColors.grey100),
                              prefixIcon: const Icon(
                                Icons.search,
                                color: AppColors.grey100,
                              ),
                              filled: true,
                              fillColor: AppColors.primary,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // ── Apple 5.1.1(v): Wallet is account-based → auth gate
                    _buildFeature(
                      "assets/icon/purse.png",
                      AppColors.infoLight.withAlpha(50),
                      "Wallet",
                      () => AuthGuard.run(
                        context,
                        message: 'Sign in to access your wallet.',
                        onAuthed: () =>
                            Navigator.pushNamed(context, AppRoutes.myWallet),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // ── Apple 5.1.1(v): Notifications are account-based → auth gate
                        _buildFeature(
                          "assets/icon/notification.png",
                          AppColors.warningLighter,
                          "Notification",
                          () => AuthGuard.run(
                            context,
                            message: 'Sign in to view your notifications.',
                            onAuthed: () => Navigator.pushNamed(
                              context,
                              AppRoutes.notification,
                            ),
                          ),
                        ),
                        Consumer(
                          builder: (context, ref, _) {
                            final unreadCount = ref.watch(
                              notificationProvider.select((s) => s.unreadCount),
                            );
                            if (unreadCount == 0) {
                              return const SizedBox.shrink();
                            }
                            return Positioned(
                              top: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  unreadCount > 99 ? '99+' : '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Pending Review Card ──────────────────────────────────
              Consumer(
                builder: (context, ref, _) {
                  final reviewsAsync = ref.watch(pendingReviewProvider);
                  return reviewsAsync.when(
                    data: (items) {
                      if (items.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 4),
                        child: PendingReviewCard(item: items.first),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  );
                },
              ),

              // ── Category Chips ───────────────────────────────────────
              categoryAsync.when(
                loading: () => SizedBox(
                  height: 40,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: 5,
                    itemBuilder: (_, _) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Container(
                        width: 80,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.grey300,
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                    ),
                  ),
                ),
                error: (e, _) => const SizedBox.shrink(),
                data: (categories) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _buildChip(
                        label: 'All',
                        categoryId: 'all',
                        imageAsset: 'assets/home/select-all.png',
                        selected: selectedCategory == 'all',
                        ref: ref,
                      ),
                      ...categories.map(
                        (cat) => _buildChip(
                          label: cat.name ?? '',
                          categoryId: cat.id ?? '',
                          networkImage: cat.image,
                          selected: selectedCategory == cat.id,
                          ref: ref,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // ── Products Area ────────────────────────────────────────
              Expanded(
                child: productState.when(
                  skipLoadingOnReload: false,
                  skipLoadingOnRefresh: false,
                  loading: () => selectedCategory != 'all'
                      ? RefreshIndicator(
                          onRefresh: _onRefresh,
                          child: const ProductGridSkeleton(
                            crossAxisCount: 3,
                            itemCount: 6,
                            padding: EdgeInsets.fromLTRB(16, 8, 16, 100),
                            shrinkWrap: false,
                            physics: AlwaysScrollableScrollPhysics(),
                          ),
                        )
                      : _buildHomeLoadingSkeleton(bannerAsync),
                  error: (e, _) => Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Something went wrong",
                          style: text14(color: AppColors.grey600),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.button,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => ref.invalidate(productProvider),
                          child: const Text("Retry"),
                        ),
                      ],
                    ),
                  ),
                  data: (state) {
                    final isFiltered = state.selectedCategory != 'all';
                    final isLoadingData =
                        productState.isLoading || state.isLoading;

                    if (isLoadingData) {
                      return isFiltered
                          ? RefreshIndicator(
                              onRefresh: _onRefresh,
                              child: const ProductGridSkeleton(
                                crossAxisCount: 3,
                                itemCount: 6,
                                padding: EdgeInsets.fromLTRB(16, 8, 16, 100),
                                shrinkWrap: false,
                                physics: AlwaysScrollableScrollPhysics(),
                              ),
                            )
                          : _buildHomeLoadingSkeleton(bannerAsync);
                    }

                    // ── Filtered: flat grid ──────────────────────────
                    if (isFiltered) {
                      final products = state.categoryProducts;
                      if (products.isEmpty) {
                        return const Center(child: Text("No Products Found"));
                      }
                      return RefreshIndicator(
                        onRefresh: _onRefresh,
                        child: ListView(
                          controller: _homeScrollController,
                          padding: const EdgeInsets.only(bottom: 100),
                          children: [
                            _buildProductGrid(products, ref),
                            if (products.length > 6)
                              _buildViewMore(
                                context,
                                categoryType: state.selectedCategory,
                              ),
                            if (state.isLoadingMore)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.button,
                                  ),
                                ),
                              ),
                            if (state.error != null && !state.isLoadingMore)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Text(
                                        "Failed to load more products",
                                        style: text12(color: AppColors.grey500),
                                      ),
                                      const SizedBox(height: 6),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.button,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 8,
                                          ),
                                        ),
                                        onPressed: () => ref
                                            .read(productProvider.notifier)
                                            .loadMore(),
                                        child: const Text("Retry"),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    }

                    // ── Default: Sectioned Home ──────────────────────
                    final hasSections =
                        state.mostTrending.isNotEmpty ||
                        state.dailyRituals.isNotEmpty ||
                        state.popularProducts.isNotEmpty ||
                        state.poojaEssentials.isNotEmpty;

                    return RefreshIndicator(
                      onRefresh: _onRefresh,
                      child: ListView(
                        controller: _homeScrollController,
                        padding: const EdgeInsets.only(bottom: 100),
                        children: [
                          // ── Banners ──────────────────────────────
                          _buildBanners(bannerAsync),
                          const SizedBox(height: 12),

                          if (hasSections) ...[
                            // ── Most Trending ───────────────────────
                            if (state.mostTrending.isNotEmpty) ...[
                              _buildSectionHeader('🔥 Most Trending', context),
                              _buildHorizontalScroll(state.mostTrending),
                              const SizedBox(height: 16),
                            ],

                            // ── Daily Rituals ───────────────────────
                            if (state.dailyRituals.isNotEmpty) ...[
                              _buildSectionHeader('🪔 Daily Rituals', context),
                              _buildHorizontalScroll(state.dailyRituals),
                              const SizedBox(height: 16),
                            ],

                            // ── Popular ─────────────────────────────
                            if (state.popularProducts.isNotEmpty) ...[
                              _buildSectionHeader('⭐ Popular', context),
                              _buildHorizontalScroll(state.popularProducts),
                              const SizedBox(height: 16),
                            ],

                            // ── Pooja Essentials (grid) ─────────────
                            // If poojaEssentials has items, display them.
                            // If poojaEssentials has <= 1 item while allProducts has more items,
                            // fall back to allProducts so the entire catalog is displayed!
                            () {
                              final essentials = (state.poojaEssentials.length > 1)
                                  ? state.poojaEssentials
                                  : (state.allProducts.isNotEmpty
                                      ? state.allProducts
                                      : state.poojaEssentials);
                              if (essentials.isEmpty) return const SizedBox.shrink();

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildSectionHeader(
                                    '🛕 Puja Essentials',
                                    context,
                                  ),
                                  _buildProductGrid(essentials, ref),
                                  if (essentials.length > 6)
                                    _buildViewMore(context),
                                  const SizedBox(height: 16),
                                ],
                              );
                            }(),

                            // ── All Products (when poojaEssentials is a distinct subset) ──
                            if (state.poojaEssentials.length > 1 &&
                                state.allProducts.length > state.poojaEssentials.length) ...[
                              _buildSectionHeader('All Products', context),
                              _buildProductGrid(state.allProducts, ref),
                              if (state.allProducts.length > 6)
                                _buildViewMore(context),
                              const SizedBox(height: 16),
                            ],
                          ] else if (state.allProducts.isNotEmpty) ...[
                            // ── Fallback: All Products grid ──────────
                            _buildSectionHeader('All Products', context),
                            _buildProductGrid(state.allProducts, ref),
                            if (state.allProducts.length > 6)
                              _buildViewMore(context),
                          ] else ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: Text("No Products Found"),
                              ),
                            ),
                          ],
                          if (state.isLoadingMore)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.button,
                                ),
                              ),
                            ),
                          if (state.error != null && !state.isLoadingMore)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: Column(
                                  children: [
                                    Text(
                                      "Failed to load more products",
                                      style: text12(color: AppColors.grey500),
                                    ),
                                    const SizedBox(height: 6),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.button,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                      ),
                                      onPressed: () => ref
                                          .read(productProvider.notifier)
                                          .loadMore(),
                                      child: const Text("Retry"),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const BottomCartBar(),
      ],
    );
  }

  // ── Refresh ────────────────────────────────────────────────────────────────
  Future<void> _onRefresh() async {
    _checkTokenValidity();
    ref.invalidate(productProvider);
    ref.invalidate(categoryProvider);
    ref.invalidate(pendingReviewProvider);
    await ref.read(productProvider.future);
  }

  // ── Banners Widget (safe, reusable, handles empty banner list) ───────────
  Widget _buildBanners(AsyncValue<BannerResModel> bannerAsync) {
    return bannerAsync.when(
      data: (res) {
        if (res.data.isEmpty) return const SizedBox.shrink();
        return CarouselSlider(
          options: CarouselOptions(
            height: 120,
            autoPlay: res.data.length > 1,
            enlargeCenterPage: true,
            viewportFraction: 1,
            autoPlayInterval: const Duration(seconds: 6),
          ),
          items: res.data.map((b) => poojaOfferBanner(b)).toList(),
        );
      },
      loading: () => ShimmerLoading(
        child: Container(
          height: 120,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      error: (e, _) => const SizedBox.shrink(),
    );
  }

  // ── Home Loading Skeleton ──────────────────────────────────────────────────
  Widget _buildHomeLoadingSkeleton(AsyncValue<BannerResModel> bannerAsync) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        controller: _homeScrollController,
        padding: const EdgeInsets.only(bottom: 100),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildBanners(bannerAsync),
          const SizedBox(height: 12),
          _buildSectionHeader('🛕 Puja Essentials', context),
          const ProductGridSkeleton(
            crossAxisCount: 3,
            itemCount: 6,
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
          ),
        ],
      ),
    );
  }

  // ── Section Header ─────────────────────────────────────────────────────────
  Widget _buildSectionHeader(String title, BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: text15(fontWeight: FontWeight.bold)),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const TypeOfCategoryPage(
                  title: 'Buy Item for Puja',
                  categoryType: 'allItems',
                ),
              ),
            ),
            child: Text(
              'See All',
              style: text12(
                color: AppColors.button,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Horizontal Scroll Row ──────────────────────────────────────────────────
  Widget _buildHorizontalScroll(List<Product> products) {
    final visibleProducts = products.take(6).toList();
    final screenWidth = MediaQuery.of(context).size.width;
    final textScale = MediaQuery.maybeTextScalerOf(context)?.scale(1.0) ?? 1.0;

    // Responsive card width: ~36% on phones, ~22% on tablets
    final cardWidth = screenWidth > 600
        ? (screenWidth / 4.5).clamp(145.0, 185.0)
        : (screenWidth * 0.36).clamp(128.0, 155.0);

    // Dynamic image height proportional to card width
    final innerCardWidth = cardWidth - 8;
    final imageHeight = (innerCardWidth * 0.90).clamp(105.0, 140.0);

    // Dynamic info section height scaling with font scale
    final infoHeight = (120.0 * textScale).clamp(115.0, 165.0);
    final scrollHeight = imageHeight + infoHeight + 14.0;

    return SizedBox(
      height: scrollHeight,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: visibleProducts.length,
        itemBuilder: (context, index) => SizedBox(
          width: cardWidth,
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ProductCard(
              product: visibleProducts[index],
              imageHeight: imageHeight,
            ),
          ),
        ),
      ),
    );
  }

  // ── 3-col Animated Grid ────────────────────────────────────────────────────
  Widget _buildProductGrid(List<Product> products, WidgetRef ref) {
    final textScale = MediaQuery.maybeTextScalerOf(context)?.scale(1.0) ?? 1.0;
    return AnimationLimiter(
      key: ValueKey("grid_${products.length}_${products.hashCode}"),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cardWidth = (constraints.maxWidth - 16 - 12) / 3;
          final imageHeight = cardWidth;
          final dynamicInfoHeight = (120.0 * textScale).clamp(115.0, 160.0);
          final ratio = cardWidth / (imageHeight + dynamicInfoHeight);

          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(8),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: ratio,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              return AnimationConfiguration.staggeredGrid(
                position: index,
                columnCount: 3,
                duration: const Duration(milliseconds: 400),
                child: SlideAnimation(
                  horizontalOffset: 50,
                  child: FadeInAnimation(
                    child: ScaleAnimation(
                      scale: 0.9,
                      child: ProductCard(product: products[index]),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ── View More Button ───────────────────────────────────────────────────────
  Widget _buildViewMore(
    BuildContext context, {
    String categoryType = 'allItems',
  }) {
    return TextButton(
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TypeOfCategoryPage(
            title: 'Buy Item for Puja',
            categoryType: categoryType,
          ),
        ),
      ),
      child: Text(
        "View More",
        style: text13(
          fontWeight: FontWeight.w600,
          color: AppColors.warningDark,
        ),
      ),
    );
  }

  // ── Feature Icon (Wallet / Notification) ──────────────────────────────────
  Widget _buildFeature(
    String image,
    Color color,
    String title,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            backgroundColor: color,
            radius: 20,
            child: Image.asset(image, width: 20, height: 20),
          ),
          const SizedBox(height: 2),
          Text(title, style: text8(fontWeight: FontWeight.w400)),
        ],
      ),
    );
  }

  // ── Category Chip ──────────────────────────────────────────────────────────
  Widget _buildChip({
    required String label,
    required String categoryId,
    String? imageAsset,
    String? networkImage,
    required bool selected,
    required WidgetRef ref,
  }) {
    Widget avatar;
    if (networkImage != null && networkImage.isNotEmpty) {
      avatar = ClipOval(
        child: CustomCachedImage(
          imageUrl: networkImage,
          width: 18,
          height: 18,
          fit: BoxFit.cover,
        ),
      );
    } else if (imageAsset != null) {
      avatar = Image.asset(imageAsset, width: 18, height: 18);
    } else {
      avatar = const SizedBox(width: 18, height: 18);
    }

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () =>
            ref.read(productProvider.notifier).filterByCategory(categoryId),
        child: Chip(
          avatar: avatar,
          label: Text(
            capitalizeWords(label),
            style: text13(color: selected ? AppColors.button : AppColors.black),
          ),
          backgroundColor: selected
              ? AppColors.button.withAlpha(30)
              : AppColors.white,
          side: BorderSide(color: selected ? AppColors.button : AppColors.grey),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }

  // ── Banner Widget (with key offer/coupon details) ───────────────────────────
  // ── Banner Widget (compact, same fixed size, no overflow) ───────────────────
  Widget poojaOfferBanner(BannerData banner) {
    final coupon = banner.coupon;
    Widget imageOnlyBanner() {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: (banner.image ?? '').isNotEmpty
              ? CustomCachedImage(
                  imageUrl: banner.image!,
                  width: double.infinity,
                  height: 120,
                  fit: BoxFit.cover,
                )
              : Container(
                  height: 120,
                  color: AppColors.grey200,
                  child: const Center(
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      color: AppColors.grey500,
                    ),
                  ),
                ),
        ),
      );
    }

    return GestureDetector(
      onTap: () {
        final code = coupon?.code;
        if (code != null && code.isNotEmpty) {
          Clipboard.setData(ClipboardData(text: code));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Coupon code '$code' copied!"),
              duration: const Duration(seconds: 2),
              backgroundColor: AppColors.button,
            ),
          );
        }
      },
      child: imageOnlyBanner(),
    );
  }
}

// ── Auth Error Dialog ────────────────────────────────────────────────────────
class _AuthErrorDialog extends StatelessWidget {
  final VoidCallback onLogout;
  const _AuthErrorDialog({required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Icon ──────────────────────────────────────────────────────
            Container(
              height: 76,
              width: 76,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.button.withAlpha(40),
                    AppColors.button.withAlpha(15),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_person_rounded,
                color: AppColors.button,
                size: 36,
              ),
            ),
            const SizedBox(height: 20),

            // ── Title ─────────────────────────────────────────────────────
            const Text(
              'Session Expired',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A2E),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),

            // ── Subtitle ──────────────────────────────────────────────────
            Text(
              'For your security, you have been logged out. Please login again to continue using the app.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.grey600,
                height: 1.55,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),

            // ── Logout Button ─────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onLogout,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text(
                  'Logout & Login Again',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.button,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
