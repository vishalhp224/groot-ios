import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/utility/ColorCode.dart';
import 'package:intl/intl.dart';
import '../IEController.dart';
import '../categoryView.dart';

class IeMobileView extends GetView<IeController> {
  const IeMobileView({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<IeController>(
      builder: (controller) {
        return Scaffold(
          backgroundColor: controller.isIncome
              ? ColorCode.blue
              : ColorCode.redColor,
          resizeToAvoidBottomInset: true,
          body: AbsorbPointer(
            absorbing: controller.isLoading,
            child: Column(
              children: [
                Expanded(
                  flex: 4,
                  child: SafeArea(
                    bottom: false,
                    child: Stack(
                      children: [
                        Positioned(
                          left: 20.w,
                          top: 18.h,
                          child: InkWell(
                            onTap: () {
                              Get.back();
                            },
                            borderRadius: BorderRadius.circular(50.r),
                            child: Container(
                              height: 35.h,
                              width: 35.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ColorCode.white14Color,
                              ),
                              child: Image.asset(
                                'Assets/Backicon.webp',
                                height: 14.h,
                                width: 14.w,
                                gaplessPlayback: true,
                                // gaplessPlayback: true,
                                color: ColorCode.whiteColor,
                              ),
                            ),
                          ),
                        ),

                        Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20.w),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Builder(
                                  builder: (context) {
                                    final String userCurrencySymbol =
                                    (GetStorage().read('currencySymbol') ??
                                        GetStorage().read('currency') ??
                                        GetStorage().read('userCurrencySymbol') ??
                                        GetStorage().read('selectedCurrency') ??
                                        GetStorage().read('countryCurrency') ??
                                        controller.currencySymbol ??
                                        '₹')
                                        .toString()
                                        .trim();

                                    if (controller.amountController.text.trim().isEmpty) {
                                      return const SizedBox.shrink();
                                    }

                                    return Padding(
                                      padding: EdgeInsets.only(right: 6.w),
                                      child: Text(
                                        userCurrencySymbol,
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 25.sp,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    );
                                  },
                                ),

                                Flexible(
                                  child: IntrinsicWidth(
                                    child: TextField(
                                      maxLength: 12,
                                      enabled: !controller.isLoading,
                                      controller: controller.amountController,
                                      textAlign: TextAlign.center,
                                      keyboardType: const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      cursorColor: Colors.white,
                                      onChanged: (value) {
                                        controller.update();
                                      },
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 35.sp,
                                        fontWeight: FontWeight.w900,
                                        height: 1,
                                      ),
                                      decoration: InputDecoration(
                                        counterText:'',
                                        border: InputBorder.none,
                                        isDense: true,
                                        hintText: '0.00',
                                        hintStyle: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.16),
                                          fontSize: 45.sp,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 13,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: ColorCode.darkNavyColor,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(28.r), topRight: Radius.circular(38.r),
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 30.h),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Center(
                                  child: Container(
                                    height: 40.h,
                                    width: 231.w,
                                    padding: EdgeInsets.all(2.w),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(35.r),
                                      border: Border.all(
                                        color: ColorCode.whiteColor,
                                        width: 1.5.w,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: GestureDetector(
                                            onTap: () {
                                              controller.setType(true);
                                            },
                                            child: Container(
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: controller.isIncome
                                                    ? ColorCode.blue
                                                    : Colors.transparent,
                                                borderRadius:
                                                BorderRadius.circular(30.r),
                                              ),
                                              child: Text(
                                                "Income",
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16.sp,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: GestureDetector(
                                            onTap: () {
                                              controller.setType(false);
                                            },
                                            child: Container(
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: !controller.isIncome
                                                    ? ColorCode.redColor
                                                    : Colors.transparent,
                                                borderRadius:
                                                BorderRadius.circular(30.r),
                                              ),
                                              child: Text(
                                                "Expense",
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16.sp,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(height: 10.h),
                                Text(
                                  'Select Date',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                SizedBox(height: 9.6.h),
                                InkWell(
                                  onTap: () {
                                    controller.pickDate(context);
                                  },
                                  borderRadius: BorderRadius.circular(15.r),
                                  child: Container(
                                    height: 49.h,
                                    width: double.infinity,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 13.8.w,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ColorCode.fieldColor,
                                      borderRadius: BorderRadius.circular(18.r),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          height: 25.h,
                                          width: 25.w,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Color(0xFF252B4A),
                                          ),
                                          child: Icon(
                                            Icons.calendar_today_rounded,
                                            color: Colors.white,
                                            size: 10.sp,
                                          ),
                                        ),
                                        SizedBox(width: 16.w),
                                        Text(
                                          DateFormat(
                                            'dd MMM yyyy',
                                          ).format(controller.selectedDate),
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 14.7.sp,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(height: 10.4.h),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Select Category',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.sp,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 9.6.h),
                                const CategoryListView(),
                                SizedBox(height: 9.6.h),
                                SizedBox(height: 8.h),
                                Text(
                                  'Add Note',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                                SizedBox(height: 8.h),
                                Container(
                                  height: 49.h,
                                  width: double.infinity,
                                  padding: EdgeInsets.symmetric(horizontal: 18.w),
                                  decoration: BoxDecoration(
                                    color: ColorCode.fieldColor,
                                    borderRadius: BorderRadius.circular(18.r),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          maxLength: 15,
                                          enabled: !controller.isLoading,
                                          controller: controller.noteController,
                                          cursorColor: Colors.white,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 19.sp,
                                          ),
                                          decoration: InputDecoration(
                                          counterStyle: TextStyle(
                                            color: ColorCode.whiteColor,
                                          ),
                                            border: InputBorder.none,
                                            hintText: controller.transactionType == "income" ? 'Ex : Salary' : ' Ex :Rent',
                                            // hintText: 'October Salary',
                                            hintStyle: TextStyle(
                                              color: controller.transactionType == "income" ? ColorCode.textGrey  : ColorCode.textGrey,
                                              // color: ColorCode.textGrey
                                              fontSize: 14.6.sp,
                                            ),
                                          ),
                                        ),
                                      ),

                                      InkWell(
                                        onTap: () {
                                          controller.pickImage();
                                        },
                                        borderRadius: BorderRadius.circular(30.r),
                                        child: Padding(
                                          padding: EdgeInsets.all(5.w),
                                          child: Icon(
                                            Icons.camera_alt_outlined,
                                            color: Colors.white,
                                            size: 25.sp,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (controller.selectedImage != null) ...[
                                  SizedBox(height: 10.h),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12.r),
                                      child: Image.file(
                                        controller.selectedImage!,
                                        width: 54.w,
                                        height: 49.h,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ],
                                SizedBox(height: 10.6.h),
                                Row(
                                  children: [
                                    Text(
                                      controller.isIncome ? 'Money In' : 'Money Out',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14.sp,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                    SizedBox(width: 9.4.w),
                                    Container(
                                      height: 5.7.h,
                                      width: 5.7.w,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white38,
                                      ),
                                    ),
                                    SizedBox(width: 8.w),
                                    Expanded(
                                      child: Text(
                                        'Available: ${controller.currencySymbol} ${NumberFormat('#,##0.00').format(controller.availableBalance)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: ColorCode.textGrey,
                                          fontSize: 14.sp,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 9.6.h),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  physics: const BouncingScrollPhysics(),
                                  child: Row(
                                    children: List.generate(
                                      controller.paymentMethods.length,
                                          (index) {
                                        return Padding(
                                          padding: EdgeInsets.only(right: 10.w),
                                          child: GestureDetector(
                                            onTap: () {
                                              controller.selectMethod(index);
                                              debugPrint(
                                                'Selected payment type: ${controller.paymentType}',
                                              );
                                            },
                                            child: Container(
                                              height: 34.h,
                                              width: 76.w,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color:
                                                controller
                                                    .selectedMethodIndex ==
                                                    index
                                                    ? (controller.isIncome
                                                    ? ColorCode.blue
                                                    : ColorCode.redColor)
                                                    : ColorCode.darkBlueColor,
                                                borderRadius:
                                                BorderRadius.circular(6.r),
                                              ),
                                              child: Text(
                                                controller.paymentMethods[index],
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 14.6.sp,
                                                  fontWeight: FontWeight.w400,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                SizedBox(height: 20.h),
                              ],
                            ),
                          ),
                        ),
                        SafeArea(
                          top: false,
                          bottom: true,
                          child: InkWell(
                            onTap: controller.isLoading
                                ? null
                                : () async {
                              await controller.save(context);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeInOut,
                              width: double.infinity,
                              height: 47.h,
                              color: controller.isLoading
                                  ? ColorCode.blue.withValues(alpha: 0.7)
                                  : ColorCode.blue,
                              alignment: Alignment.center,
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: Tween<double>(begin: 0.85, end: 1.0).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: controller.isLoading
                                    ? Row(
                                  key:  ValueKey('button_loading'),
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 18.w,
                                      height: 18.h,
                                      child: const CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.2,
                                      ),
                                    ),
                                    SizedBox(width: 10.w),
                                    Text(
                                      'SAVING...',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15.sp,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                  ],
                                )
                                    : Row(
                                  key: const ValueKey('button_idle'),
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 20.sp,
                                    ),
                                    SizedBox(width: 10.w),
                                    Text(
                                      'SAVE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}