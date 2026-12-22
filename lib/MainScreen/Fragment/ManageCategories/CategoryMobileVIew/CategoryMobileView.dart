import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:groot/Custom/CustomAppBar.dart';
import 'package:groot/MainScreen/Fragment/ManageCategories/Api/CategoryDel.dart';
import 'package:groot/MainScreen/Fragment/ManageCategories/Api/UpdateCategory.dart';
import 'package:groot/MainScreen/Fragment/ManageCategories/CategoryController.dart';
import 'package:groot/utility/ColorCode.dart';

const String _kFont = 'GTWalsheimPro';

class _Sz {
  static double get h2 => 16.sp; // tab labels, list names, inputs
  static double get body => 14.sp; // dialog text, buttons, hints
  static double get small => 12.sp; // swipe label
  static double get icon => 24.sp; // app-bar icons
  static double get itemIcon => 20.sp; // row icons
}

TextStyle _ts(
    double size, {
      Color color = Colors.white,
      FontWeight weight = FontWeight.w500,
      double? letterSpacing,
    }) =>
    TextStyle(
      fontFamily: _kFont,
      fontSize: size,
      color: color,
      fontWeight: weight,
      letterSpacing: letterSpacing,
    );

const Color _kCardSurface = ColorCode.blackColor;

class CategoriesMobileView extends StatelessWidget {
  const CategoriesMobileView({super.key});

  static Map _asMap(dynamic item) {
    if (item is Map) return item;
    try {
      final json = (item as dynamic).toJson();
      if (json is Map) return json;
    } catch (_) {}
    return const {};
  }

  static bool _resolveIsDefault(CategoriesController controller, dynamic item) {
    final Map m = _asMap(item);

    final dynamic rawDefault = m.isNotEmpty
        ? (m['isDefault'] ??
        m['is_default'] ??
        m['default'] ??
        m['isDefaultCategory'] ??
        m['is_default_category'] ??
        m['isSystem'] ??
        m['is_system'])
        : null;

    bool isDefaultCategory = false;

    if (rawDefault != null) {
      final String str = rawDefault.toString().toLowerCase().trim();
      if (rawDefault == true ||
          rawDefault == 1 ||
          str == '1' ||
          str == 'true' ||
          str == 'yes') {
        isDefaultCategory = true;
      } else if (rawDefault == false ||
          rawDefault == 0 ||
          str == '0' ||
          str == 'false' ||
          str == 'no') {
        isDefaultCategory = false;
      }
    } else {
      final String catType = (m['type'] ?? m['categoryType'] ?? '')
          .toString()
          .toLowerCase()
          .trim();
      if (catType == 'default' || catType == 'system') {
        isDefaultCategory = true;
      } else if (catType == 'custom' ||
          catType == 'user' ||
          catType == 'user_created') {
        isDefaultCategory = false;
      } else {
        try {
          isDefaultCategory = controller.isDefaultCategory(item);
        } catch (_) {
          isDefaultCategory = false;
        }
      }
    }
    return isDefaultCategory;
  }

  static Future<bool?> _showDeleteConfirmDialog(String categoryName) {
    return Get.dialog<bool>(
      Dialog(
        backgroundColor: _kCardSurface,
        insetPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Delete Category',
                  style: _ts(_Sz.h2, weight: FontWeight.bold)),
              SizedBox(height: 10.h),
              Text(
                'Are you sure you want to delete "$categoryName"?',
                style: _ts(_Sz.body, color: Colors.white70),
              ),
              SizedBox(height: 20.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Get.back(result: false),
                    child: Text('Cancel',
                        style: _ts(_Sz.body, color: Colors.white60)),
                  ),
                  SizedBox(width: 8.w),
                  ElevatedButton(
                    onPressed: () => Get.back(result: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorCode.redColor,
                      minimumSize: Size(96.w, 42.h),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r)),
                    ),
                    child: Text('Delete',
                        style: _ts(_Sz.body, weight: FontWeight.w600)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> _deleteCategory(
      BuildContext context,
      CategoriesController controller,
      String categoryId,
      String categoryName,
      ) async {
    try {
      await DeleteCategoryApi(
        context: context,
        controller: controller,
        categoryId: categoryId,
        categoryName: categoryName,
      );
    } catch (e) {
      debugPrint('Delete category error: $e');
    } finally {
      try {
        controller.update();
      } catch (_) {}
    }
  }

  Widget _buildTab({
    required String label,
    required IconData icon,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          height: 46.h,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? color : ColorCode.darkBackgroundColor,
            borderRadius: BorderRadius.circular(30.r),
            boxShadow: selected
                ? [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected) ...[
                Icon(icon, color: Colors.white, size: 16.sp),
                SizedBox(width: 6.w),
              ],
              Text(
                label,
                style: _ts(_Sz.h2,
                    weight: selected ? FontWeight.bold : FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconAction(IconData icon, Color color, VoidCallback? onTap) {
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(6.w),
          child: Icon(icon, color: color, size: _Sz.itemIcon),
        ),
      ),
    );
  }

  Widget _buildItem(
      BuildContext context,
      CategoriesController controller,
      dynamic item,
      int index,
      int totalCount,
      Color activeColor,
      ) {
    final Map m = _asMap(item);
    final bool isDefaultCategory = _resolveIsDefault(controller, item);

    if (kDebugMode) {
      debugPrint('Category item: $item | isDefault: $isDefaultCategory');
    }

    final bool isHide;
    if (m.containsKey('isHide') && m['isHide'] != null) {
      final rawHide = m['isHide'];
      isHide = rawHide == true ||
          rawHide == 1 ||
          rawHide.toString().toLowerCase() == 'true';
    } else if (m.containsKey('isVisible') && m['isVisible'] != null) {
      final rawVisible = m['isVisible'];
      final vis = rawVisible == true ||
          rawVisible == 1 ||
          rawVisible.toString().toLowerCase() == 'true';
      isHide = !vis;
    } else {
      isHide = false;
    }

    final bool isVisible = !isHide;
    final IconData itemIcon =
    m['icon'] is IconData ? m['icon'] as IconData : Icons.category_rounded;
    final Color itemColor =
    m['color'] is Color ? m['color'] as Color : activeColor;

    final String categoryId =
    (m['id'] ?? m['_id'] ?? m['categoryId'] ?? '').toString();
    final String categoryName =
    (m['name'] ?? m['categoryName'] ?? m['title'] ?? '').toString();

    final bool canMoveUp = index > 0;
    final bool canMoveDown = index < totalCount - 1;

    final Widget categoryItemWidget = Container(
      constraints: BoxConstraints(minHeight: 60.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: isVisible ? _kCardSurface : _kCardSurface.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.white.withValues(alpha: 0.04), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: isVisible
                  ? itemColor.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(9.r),
            ),
            child: Icon(
              itemIcon,
              color: isVisible ? itemColor : Colors.white30,
              size: _Sz.itemIcon,
            ),
          ),
          SizedBox(width: 13.w),
          Expanded(
            child: Text(
              isVisible ? categoryName : '••••••••',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _ts(
                _Sz.h2,
                color: isVisible ? Colors.white : Colors.white38,
                weight: FontWeight.w600,
                letterSpacing: isVisible ? 0.2 : 2.5,
              ),
            ),
          ),
          _iconAction(
            Icons.keyboard_arrow_up_rounded,
            canMoveUp ? Colors.white : Colors.white24,
            canMoveUp ? () => controller.moveCategoryUp(index) : null,
          ),
          _iconAction(
            Icons.keyboard_arrow_down_rounded,
            canMoveDown ? Colors.white : Colors.white24,
            canMoveDown ? () => controller.moveCategoryDown(index) : null,
          ),
          if (isDefaultCategory)
            _iconAction(
              isVisible
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              !isVisible
                  ? (controller.isIncome
                  ? ColorCode.topBlue
                  : ColorCode.redColor)
                  : Colors.white,
                  () async {
                if (controller.isLoading) return;
                final bool nextIsHide = !isHide;
                final bool success = await updateCategoryApi(
                  controller,
                  categoryId,
                  categoryName,
                  isHide: nextIsHide,
                );
                if (success) {
                  try {
                    controller.toggleVisibility(item);
                  } catch (_) {}
                }
              },
            ),
          if (!isDefaultCategory) ...[
            _iconAction(
              Icons.edit_rounded,
              ColorCode.textGrey,
                  () =>
                  controller.showEditCategoryDialog(context, item, controller),
            ),
            _iconAction(
              isVisible
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              !isVisible
                  ? (controller.isIncome
                  ? ColorCode.topBlue
                  : ColorCode.redColor)
                  : Colors.white,
                  () async {
                if (controller.isLoading) return;
                final bool nextIsHide = !isHide;
                final bool success = await updateCategoryApi(
                  controller,
                  categoryId,
                  categoryName,
                  isHide: nextIsHide,
                );
                if (success) {
                  if (item is Map) {
                    item['isHide'] = nextIsHide;
                    item['isVisible'] = !nextIsHide;
                  }
                  try {
                    controller.toggleVisibility(item);
                  } catch (_) {}
                  controller.update();
                }
              },
            ),
          ],
        ],
      ),
    );

    if (isDefaultCategory) {
      return categoryItemWidget;
    }

    return Dismissible(
      key: ValueKey('category_${categoryId}_$index'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.symmetric(horizontal: 20.w),
        decoration: BoxDecoration(
          color: ColorCode.redColor,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(Icons.delete_outline_rounded,
                color: Colors.white, size: 22.sp),
            SizedBox(width: 6.w),
            Text('Delete', style: _ts(_Sz.small, weight: FontWeight.bold)),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        final bool? confirmed = await _showDeleteConfirmDialog(categoryName);
        return confirmed ?? false;
      },
      onDismissed: (direction) async {
        await _deleteCategory(context, controller, categoryId, categoryName);
      },
      child: categoryItemWidget,
    );
  }

  Widget _buildBottomBar(
      BuildContext context, CategoriesController controller, Color activeColor) {
    final double keyboard = MediaQuery.of(context).viewInsets.bottom;
    final double safeBottom = MediaQuery.of(context).padding.bottom;
    final double lift = (keyboard - safeBottom).clamp(0.0, double.infinity);

    return Padding(
      padding: EdgeInsets.only(bottom: lift),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: activeColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 10,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller.newCategoryController,
                style: _ts(_Sz.h2),
                cursorColor: Colors.white,
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.add_circle_outline_rounded,
                      color: Colors.white70, size: 21.sp),
                  prefixIconConstraints: BoxConstraints(minWidth: 32.w),
                  hintText: 'Add New Category...',
                  hintStyle:
                  _ts(_Sz.h2, color: Colors.white.withValues(alpha: 0.65)),
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            SizedBox(width: 10.w),
            ElevatedButton(
              onPressed: (controller.isLoading || controller.isAddingCategory)
                  ? null
                  : () async {
                await Future.sync(() => controller.addCategory(context: context));
                controller.update();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: activeColor,
                elevation: 0,
                minimumSize: Size(92.w, 44.h),
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 10.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22.r)),
              ),
              child: (controller.isLoading || controller.isAddingCategory)
                  ? SizedBox(
                width: 18.w,
                height: 18.w,
                child: CircularProgressIndicator(
                    strokeWidth: 2.2, color: activeColor),
              )
                  : Text('Save',
                  style: _ts(_Sz.body,
                      color: activeColor, weight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final CategoriesController existingOrNewController =
    Get.isRegistered<CategoriesController>()
        ? Get.find<CategoriesController>()
        : Get.put(CategoriesController());

    return GetBuilder<CategoriesController>(
      init: existingOrNewController,
      builder: (controller) {
        final Color activeColor =
        controller.isIncome ? ColorCode.topBlue : ColorCode.redColor;

        return Scaffold(
          backgroundColor: ColorCode.backgroundColor,
          resizeToAvoidBottomInset: false,
          appBar: const CommonAppBar(
            title: 'Manage Categories',
            showDrawer: true,
            centerTitle: true,
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                SizedBox(height: 16.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18.w),
                  child: Row(
                    children: [
                      _buildTab(
                        label: 'Income',
                        icon: Icons.arrow_downward_rounded,
                        selected: controller.isIncome,
                        color: ColorCode.topBlue,
                        onTap: () => controller.selectTab(true),
                      ),
                      SizedBox(width: 14.w),
                      _buildTab(
                        label: 'Expense',
                        icon: Icons.arrow_upward_rounded,
                        selected: !controller.isIncome,
                        color: ColorCode.redColor,
                        onTap: () => controller.selectTab(false),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16.h),
                Expanded(
                  child: controller.isCategoryLoading
                      ? Center(
                    child: CircularProgressIndicator(
                        color: activeColor, strokeWidth: 2.5),
                  )
                      : controller.currentList.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.category_outlined,
                            color: Colors.white24, size: 52.sp),
                        SizedBox(height: 12.h),
                        Text('No categories found',
                            style: _ts(_Sz.h2,
                                color: Colors.white54)),
                      ],
                    ),
                  )
                      : ListView.separated(
                    itemCount: controller.currentList.length,
                    padding: EdgeInsets.symmetric(
                        horizontal: 16.w, vertical: 4.h),
                    physics: const BouncingScrollPhysics(),
                    separatorBuilder: (context, index) =>
                        SizedBox(height: 8.h),
                    itemBuilder: (context, index) => _buildItem(
                      context,
                      controller,
                      controller.currentList[index],
                      index,
                      controller.currentList.length,
                      activeColor,
                    ),
                  ),
                ),
                _buildBottomBar(context, controller, activeColor),
              ],
            ),
          ),
        );
      },
    );
  }
}