import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:groot/utility/ColorCode.dart';
import 'IEController.dart';

class CategoryListView extends GetView<IeController> {
  const CategoryListView({super.key});

  String shortTitle(String title) {
    if (title.length <= 16) {
      return title;
    }

    return '${title.substring(0, 13)}...';
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<IeController>(
      builder: (c) {
        final categories = c.currentCategories;

        if (c.isCategoryLoading && categories.isEmpty) {
          return SizedBox(
            height: 66.h,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (categories.isEmpty) {
          return SizedBox(
            height: 66.h,
            child: Center(
              child: Text(
                c.isCategoryLoading
                    ? 'Loading categories...'
                    : 'No categories found',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          );
        }

        return SizedBox(
          height: 66.h,
          child: ListView.separated(
            key: ValueKey('${c.isIncome}_${categories.length}'),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: categories.length,
            separatorBuilder: (_, _) => SizedBox(width: 12.w),
            itemBuilder: (context, index) {
              final item = categories[index];
              final String currentItemId =
              (item['_id'] ?? item['id'] ?? '').toString();
              final bool isSelected =
                  c.selectedCategoryIndex == index &&
                      (c.categoryId.toString() == currentItemId ||
                          c.selectedCategoryIndex == index);
              final String categoryName = shortTitle(
                item['name']?.toString() ??
                    item['categoryName']?.toString() ??
                    'Category',
              );
              final Color categoryColor = item['color'] is Color
                  ? item['color'] as Color
                  : Colors.white;
              return GestureDetector(
                key: ValueKey(currentItemId.isNotEmpty ? currentItemId : index),
                onTap: () {
                  c.selectCategory(index);
                },
                onLongPress: () {
                },
                child: Container(
                  height: 50.3.h,
                  constraints: BoxConstraints(
                    minWidth: 79.1.w,
                    maxWidth: 170.w,
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 10.w),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (c.isIncome ? ColorCode.topBlue : ColorCode.redColor)
                        : ColorCode.fieldColor,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(
                      color: isSelected ? Colors.white24 : Colors.transparent,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 25.h,
                        width: 25.w,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                        ),
                        child: Icon(
                          item['icon'] is IconData
                              ? item['icon'] as IconData
                              : Icons.category_outlined,
                          size: 14.sp,
                          color: categoryColor,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text(
                        categoryName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
