import 'package:samagrah/model/response/kit_response/default_kit_res_model.dart';
import 'package:samagrah/model/response/pagination_model.dart';

class CustomizekitState {
  final DefaultKitResModel? defaultKit;
  final bool isLoading;
  final bool isLoadingMore;
  final Pagination? pagination;
  final String? error;

  CustomizekitState({
    this.defaultKit,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.pagination,
    this.error,
  });

  CustomizekitState copyWith({
    DefaultKitResModel? defaultKit,
    bool? isLoading,
    bool? isLoadingMore,
    Pagination? pagination,
    String? error,
  }) {
    return CustomizekitState(
      defaultKit: defaultKit ?? this.defaultKit,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      pagination: pagination ?? this.pagination,
      error: error,
    );
  }
}
