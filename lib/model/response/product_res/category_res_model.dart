import 'package:samagrah/model/response/pagination_model.dart';
export 'package:samagrah/model/response/pagination_model.dart';

class CategoryResModel {
  CategoryResModel({
    required this.success,
    required this.city,
    required this.count,
    this.pagination,
    required this.data,
  });

  final bool? success;
  final String? city;
  final int? count;
  final Pagination? pagination;
  final List<CategoryData> data;

  factory CategoryResModel.fromJson(Map<String, dynamic> json) {
    return CategoryResModel(
      success: json["success"],
      city: json["city"],
      count: json["count"],
      pagination: json["pagination"] == null
          ? null
          : Pagination.fromJson(json["pagination"]),
      data: json["data"] == null
          ? []
          : List<CategoryData>.from(
              json["data"]!.map((x) => CategoryData.fromJson(x)),
            ),
    );
  }
}

class CategoryData {
  CategoryData({
    required this.id,

    required this.name,
    required this.code,
    required this.description,
    required this.image,
    required this.subCategory,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    required this.v,
  });

  final String? id;

  final String? name;
  final String? code;
  final String? description;
  final String? image;
  final String? subCategory;
  final String? status;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int? v;

  factory CategoryData.fromJson(Map<String, dynamic> json) {
    return CategoryData(
      id: json["_id"],

      name: json["name"],
      code: json["code"],
      description: json["description"],
      image: json["image"],
      subCategory: json["subCategory"],
      status: json["status"],
      createdAt: DateTime.tryParse(json["createdAt"] ?? ""),
      updatedAt: DateTime.tryParse(json["updatedAt"] ?? ""),
      v: json["__v"],
    );
  }
}
