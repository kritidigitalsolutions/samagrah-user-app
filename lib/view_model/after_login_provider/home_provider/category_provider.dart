import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:samagrah/model/response/pagination_model.dart';
import 'package:samagrah/model/response/product_res/category_res_model.dart';
import 'package:samagrah/repo/product_repo.dart';
import 'package:samagrah/views/service_pages/location_provider.dart';

final categoryLoadingMoreProvider = StateProvider<bool>((ref) => false);
final categoryPaginationProvider = StateProvider<Pagination?>((ref) => null);

/// City ke basis pe categories fetch karta hai with pagination support
final categoryProvider =
    AsyncNotifierProvider<CategoryNotifier, List<CategoryData>>(
  () => CategoryNotifier(),
);

class CategoryNotifier extends AsyncNotifier<List<CategoryData>> {
  final _repo = ProductRepo();
  int _currentPage = 1;
  bool _isLoadingMore = false;
  bool _hasNextPage = true;

  @override
  Future<List<CategoryData>> build() async {
    _currentPage = 1;
    _isLoadingMore = false;
    _hasNextPage = true;

    final location = ref.watch(locationProvider);
    final city = location?.city;
    if (city == null || city.isEmpty) return [];

    final res = await _repo.getCategories(all: true);
    ref.read(categoryPaginationProvider.notifier).state = res.pagination;
    _hasNextPage = res.pagination?.hasNextPage ?? false;
    return res.data;
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || _isLoadingMore || !_hasNextPage) return;

    _isLoadingMore = true;
    ref.read(categoryLoadingMoreProvider.notifier).state = true;

    try {
      final nextPage = _currentPage + 1;
      final res = await _repo.getCategories(page: nextPage, limit: 20);
      final newCategories = res.data;
      ref.read(categoryPaginationProvider.notifier).state = res.pagination;

      _currentPage = nextPage;
      _hasNextPage = res.pagination?.hasNextPage ?? (newCategories.isNotEmpty);

      final existingIds = current.map((c) => c.id).toSet();
      final filteredNew =
          newCategories.where((c) => !existingIds.contains(c.id)).toList();
      state = AsyncData([...current, ...filteredNew]);
    } catch (_) {
      // Error handled gracefully
    } finally {
      _isLoadingMore = false;
      ref.read(categoryLoadingMoreProvider.notifier).state = false;
    }
  }
}
