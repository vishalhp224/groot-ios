import 'dart:core';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/APi/Api.dart';
import 'package:groot/MainScreen/Fragment/ManageCategories/Api/CategoryDel.dart';
import 'package:groot/MainScreen/Fragment/ManageCategories/CategoryController.dart' as prefix0;
import 'package:groot/utility/ColorCode.dart';
import 'Api/CategoryAdd.dart';
import 'Api/GetCategoriesApi.dart';

class CategoriesController extends GetxController {
  bool isCategoryLoading = false;
  bool isAddingCategory = false;
  bool isIncome = true;
  int selectedCategoryIndex = 0;
  String categoryId = '';
  bool isLoading = false;
  List<dynamic> creditCategories = [];
  List<dynamic> debitCategories = [];
  List get currentCategories =>
      isIncome ? creditCategories : debitCategories;

  List get currentList {
    final list = currentCategories;
    final query = searchController.text.trim().toLowerCase();
    if (query.isEmpty) return list;

    return list.where((item) {
      final name = (item['name'] ?? item['categoryName'] ?? '')
          .toString()
          .toLowerCase();
      return name.contains(query);
    }).toList();
  }
  final TextEditingController editNameController = TextEditingController();
  bool isSearching = false;
  final TextEditingController searchController = TextEditingController();
  final TextEditingController newCategoryController = TextEditingController();

  static const String _creditOrderKey = 'credit_category_order';
  static const String _debitOrderKey = 'debit_category_order';

  @override
  void onInit() {
    super.onInit();
    getCategories(this as prefix0.CategoriesController, Get.context!);
  }

  String _extractId(Map<String, dynamic> item) {
    return (item['id'] ?? item['_id'] ?? item['categoryId'] ?? '').toString();
  }
  void _saveCurrentOrder() {
    final storage = GetStorage();
    final key = isIncome ? _creditOrderKey : _debitOrderKey;
    final ids = currentCategories
        .map((e) => _extractId(e))
        .where((id) => id.isNotEmpty)
        .toList();
    storage.write(key, ids);
  }
  void applySavedOrder() {
    final storage = GetStorage();
    final creditSaved = storage.read<List>(_creditOrderKey);
    final debitSaved = storage.read<List>(_debitOrderKey);

    if (creditSaved != null && creditSaved.isNotEmpty) {
      final orderMap = {
        for (int i = 0; i < creditSaved.length; i++)
          creditSaved[i].toString(): i,
      };
      creditCategories.sort(
        (a, b) => (orderMap[_extractId(a)] ?? 999999).compareTo(
          orderMap[_extractId(b)] ?? 999999,
        ),
      );
    }

    if (debitSaved != null && debitSaved.isNotEmpty) {
      final orderMap = {
        for (int i = 0; i < debitSaved.length; i++) debitSaved[i].toString(): i,
      };
      debitCategories.sort(
        (a, b) => (orderMap[_extractId(a)] ?? 999999).compareTo(
          orderMap[_extractId(b)] ?? 999999,
        ),
      );
    }
    update();
  }
  void moveCategoryUp(int index) {
    if (searchController.text.trim().isNotEmpty) return;
    final list = currentCategories;
    if (index <= 0 || index >= list.length) return;

    final temp = list[index - 1];
    list[index - 1] = list[index];
    list[index] = temp;

    _saveCurrentOrder();
    update();
  }
  void moveCategoryDown(int index) {
    if (searchController.text.trim().isNotEmpty) return;
    final list = currentCategories;
    if (index < 0 || index >= list.length - 1) return;

    final temp = list[index + 1];
    list[index + 1] = list[index];
    list[index] = temp;

    _saveCurrentOrder();
    update();
  }
  void selectTab(bool income) {
    isIncome = income;
    selectedCategoryIndex = 0;
    if (currentCategories.isNotEmpty) {
      categoryId = currentCategories[0]['id'].toString();
    } else {
      categoryId = '';
    }
    update();
  }

  void selectCategory(int index) {
    if (index >= 0 && index < currentCategories.length) {
      selectedCategoryIndex = index;
      categoryId =
          (currentCategories[index]['id'] ??
                  currentCategories[index]['_id'] ??
                  '')
              .toString();
      update();
    }
  }

  void toggleSearch() {
    isSearching = !isSearching;
    if (!isSearching) {
      searchController.clear();
    }
    update();
  }

  void toggleVisibility(Map<String, dynamic> item) {
    item['isVisible'] = !(item['isVisible'] ?? true);
    update();
  }

  void setLoading(bool value) {
    isLoading = value;
    update();
  }

  Future<void> addCategory({BuildContext? context}) async {
    final String text = newCategoryController.text.trim();
    if (text.isEmpty) return;

    final GetStorage storage = GetStorage();
    final String token =
        storage.read('accessToken')?.toString() ??
        storage.read('token')?.toString() ??
        '';

    if (token.isEmpty) {
      debugPrint('Error: Token not found');
      return;
    }

    final BuildContext? safeContext = context ?? Get.context;
    if (safeContext == null) return;

    final String categoryType = isIncome ? 'CREDIT' : 'DEBIT';

    try {
      isAddingCategory = true;
      update();

      final response = await AddCategoryApi(
        context: safeContext,
        token: token,
        controller: this,
        categoryName: text,
        categoryType: categoryType,
      );
      if (response != null) {
        newCategoryController.clear();
        Get.focusScope?.unfocus();
        if (safeContext.mounted) {
          await getCategories(this as prefix0.CategoriesController, safeContext);
        } else if (Get.context != null && Get.context!.mounted) {
          await getCategories(this as prefix0.CategoriesController, Get.context!);
        }
        applySavedOrder();
      }
    } catch (e) {
      debugPrint('Error in addCategory: $e');
    } finally {
      isAddingCategory = false;
      update();
    }
  }

  bool isDefaultCategory(dynamic item) {
    if (item == null || item is! Map) return false;

    final userId =
        item['userId'] ?? item['user_id'] ?? item['uid'] ?? item['createdBy'];
    if (userId != null &&
        userId.toString().isNotEmpty &&
        userId.toString() != '0') {
      return false;
    }

    final isDef = item['isDefault'] ?? item['is_default'] ?? item['default'];
    return isDef == true || isDef == 1 || isDef == '1' || isDef == 'true';
  }

  Future<void> deleteCategory({
    BuildContext? context,
    required String categoryId,
    required String categoryName,
    Map<String, dynamic>? item,
  }) async
  {
    final catItem =
        item ??
        [...creditCategories, ...debitCategories].firstWhereOrNull(
          (c) =>
              (c['categoryId'] ?? c['id'] ?? c['_id'] ?? '').toString() ==
              categoryId,
        );

    if (catItem != null && isDefaultCategory(catItem)) {
      Get.snackbar(
        'Action Restricted',
        'Default category cannot be deleted.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    final BuildContext? safeContext = context ?? Get.context;
    if (safeContext == null) return;

    await DeleteCategoryApi(
      context: safeContext,
      controller: this,
      categoryId: categoryId,
      categoryName: categoryName,
    );
  }

  void confirmDeleteCategory(BuildContext context, Map<String, dynamic> item) {
    if (isDefaultCategory(item)) {
      Get.snackbar(
        'Action Restricted',
        'Default category cannot be deleted.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
      return;
    }

    final String id = (item['categoryId'] ?? item['id'] ?? item['_id'] ?? '')
        .toString();
    final String name = (item['categoryName'] ?? item['name'] ?? 'Category')
        .toString();

    Get.dialog(
      Dialog(
        backgroundColor: const Color(0xFF0F152E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Delete Category',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Are you sure you want to delete "$name"?',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Get.back(),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: Colors.white60),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      Get.back();
                      deleteCategory(
                        context: context,
                        categoryId: id,
                        categoryName: name,
                        item: item,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorCode.redColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Delete',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void editCategory(Map<String, dynamic> item, String newName) {
    if (newName.trim().isNotEmpty) {
      item['name'] = newName.trim();
      item['categoryName'] = newName.trim();
      update();
    }
  }

  IconData getCategoryIcon(String iconName) {
    final lower = iconName.toLowerCase().trim();
    if (lower.contains('salary') ||
        lower.contains('money') ||
        lower.contains('cash')) {
      return Icons.payments_rounded;
    } else if (lower.contains('business') ||
        lower.contains('work') ||
        lower.contains('briefcase')) {
      return Icons.business_center_rounded;
    } else if (lower.contains('food') ||
        lower.contains('dining') ||
        lower.contains('restaurant')) {
      return Icons.restaurant_rounded;
    } else if (lower.contains('shop') || lower.contains('cart')) {
      return Icons.shopping_bag_rounded;
    } else if (lower.contains('bill') || lower.contains('electricity')) {
      return Icons.receipt_long_rounded;
    } else if (lower.contains('bonus') || lower.contains('gift')) {
      return Icons.card_giftcard_rounded;
    } else if (lower.contains('travel') ||
        lower.contains('car') ||
        lower.contains('transport')) {
      return Icons.directions_car_rounded;
    }
    return Icons.category_outlined ;
  }

  Color getCategoryColor(String colorHex) {
    try {
      String hex = colorHex.replaceAll('#', '').trim();
      if (hex.length == 6) hex = 'FF$hex';
      if (hex.length == 8) return Color(int.parse('0x$hex'));
    } catch (_) {}
    return Colors.white;
  }

  Future<bool> updateCategory({
    required String categoryId,
    required String newName,
  }) async
  {
    if (newName.trim().isEmpty) {
      Get.snackbar('Validation', 'Category name cannot be empty');
      return false;
    }
    isLoading = true;
    update();
    try {
      final String token = GetStorage().read('accessToken') ?? '';
      if (token.isEmpty) {
        Get.snackbar('Error', 'Please log in again.');
        return false;
      }
      final Map<String, dynamic> body = {
        'categoryId': categoryId,
        'categoryName': newName.trim(),
      };
      print('Update Category body: $body');
      final Api api = Get.isRegistered<Api>()
          ? Get.find<Api>()
          : Get.put(Api());
      final response = await api.apiJsonRequestPatch(
        body,
        api.UpdateCategory,
        token,
      );
      print('Update Category response: $response');
      if (response == null) {
        Get.snackbar('Error', 'Failed to update category.');
        return false;
      }
      if (response is Map &&
          (response['error'] != null ||
              (response['statusCode'] is num &&
                  response['statusCode'] >= 400))) {
        Get.snackbar(
          'Error',
          response['message']?.toString() ?? 'Failed to update category',
        );
        return false;
      }
      int index = creditCategories.indexWhere(
        (cat) =>
            (cat['categoryId'] ?? cat['id'] ?? '').toString() == categoryId,
      );
      if (index != -1) {
        creditCategories[index]['categoryName'] = newName.trim();
        creditCategories[index]['name'] = newName.trim();
        creditCategories[index]['title'] = newName.trim();
      } else {
        index = debitCategories.indexWhere(
          (cat) =>
              (cat['categoryId'] ?? cat['id'] ?? '').toString() == categoryId,
        );
        if (index != -1) {
          debitCategories[index]['categoryName'] = newName.trim();
          debitCategories[index]['name'] = newName.trim();
          debitCategories[index]['title'] = newName.trim();
        }
      }
      Get.snackbar(
        'Success',
        'Category updated successfully!',
        snackPosition: SnackPosition.TOP,
      );
      return true;
    } catch (e) {
      print('Update category error: $e');
      Get.snackbar('Error', 'Something went wrong: $e');
      return false;
    } finally {
      isLoading = false;
      update();
    }
  }

  void showEditCategoryDialog(
    BuildContext context,
    dynamic item,
    CategoriesController controller,
  )
  {
    final String categoryId =
        (item['categoryId'] ?? item['_id'] ?? item['id'] ?? '').toString();
    final String currentName =
        (item['categoryName'] ?? item['name'] ?? item['title'] ?? '')
            .toString();

    final TextEditingController nameTextController = TextEditingController(
      text: currentName,
    );

    bool isUpdating = false;

    Get.dialog(
      Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        backgroundColor: const Color(0xFF0B1028),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Edit Category',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameTextController,
                    autofocus: true,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Enter category name',
                      hintStyle: const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: const Color(0xFF161F3F),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isUpdating
                              ? null
                              : () => Navigator.of(dialogContext).pop(),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: ColorCode.darkBlue),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Cancel',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isUpdating
                              ? null
                              : () async {
                                  final String newName = nameTextController.text
                                      .trim();

                                  if (newName.isEmpty) {
                                    Get.snackbar(
                                      'Validation',
                                      'Category name cannot be empty',
                                    );
                                    return;
                                  }
                                  setDialogState(() {
                                    isUpdating = true;
                                  });
                                  final bool success = await controller
                                      .updateCategory(
                                    categoryId: categoryId,
                                    newName: newName,
                                  );
                                  if (!dialogContext.mounted) return;
                                  if (success) {
                                    Navigator.of(dialogContext).pop();
                                  } else {
                                    setDialogState(() {
                                      isUpdating = false;
                                    });
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorCode.topBlue,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: isUpdating
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Update',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void onClose() {
    editNameController.dispose();
    searchController.dispose();
    newCategoryController.dispose();
    super.onClose();
  }
}
