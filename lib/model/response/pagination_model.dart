class Pagination {
  final int totalItems;
  final int totalPages;
  final int currentPage;
  final int limit;
  final bool hasNextPage;
  final bool hasPrevPage;

  Pagination({
    this.totalItems = 0,
    this.totalPages = 1,
    this.currentPage = 1,
    this.limit = 20,
    this.hasNextPage = false,
    this.hasPrevPage = false,
  });

  // Backward compatibility getters
  int get totalProducts => totalItems;
  int get totalKits => totalItems;
  int get totalRituals => totalItems;
  int get totalCategories => totalItems;

  factory Pagination.fromJson(Map<String, dynamic>? json) {
    if (json == null) return Pagination();

    final total = json['totalItems'] ??
        json['totalProducts'] ??
        json['totalKits'] ??
        json['totalRituals'] ??
        json['totalCategories'] ??
        0;

    final pages = json['totalPages'] ?? 1;
    final page = json['currentPage'] ?? json['page'] ?? 1;
    final lim = json['limit'] ?? 20;

    final hasNext = json['hasNextPage'] ??
        (pages is num && page is num ? page < pages : false);
    final hasPrev = json['hasPrevPage'] ??
        (page is num ? page > 1 : false);

    return Pagination(
      totalItems: (total is num) ? total.toInt() : 0,
      totalPages: (pages is num) ? pages.toInt() : 1,
      currentPage: (page is num) ? page.toInt() : 1,
      limit: (lim is num) ? lim.toInt() : 20,
      hasNextPage: hasNext == true,
      hasPrevPage: hasPrev == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'totalItems': totalItems,
    'totalPages': totalPages,
    'currentPage': currentPage,
    'limit': limit,
    'hasNextPage': hasNextPage,
    'hasPrevPage': hasPrevPage,
  };
}

