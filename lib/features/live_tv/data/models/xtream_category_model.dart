import '../../domain/live_tv_models.dart';

class XtreamCategoryModel {
  final String categoryId;
  final String categoryName;

  const XtreamCategoryModel({
    required this.categoryId,
    required this.categoryName,
  });

  factory XtreamCategoryModel.fromJson(Map<String, dynamic> json) {
    return XtreamCategoryModel(
      categoryId: (json['category_id'] ?? '').toString(),
      categoryName: (json['category_name'] ?? '').toString(),
    );
  }

  TvCategory toDomain({int count = 0}) {
    return TvCategory(
      id: categoryId,
      name: categoryName,
      count: count,
    );
  }
}