  import 'package:flutter/material.dart';
  import 'package:flutter/services.dart';
  import 'package:get/get.dart';
  import 'package:groot/MainScreen/mainscreenController.dart';
  import 'package:groot/utility/ColorCode.dart';

  class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
    static const double defaultHeight = 58.0;
    static const double _leadingWidth = 80.0;
    static const double _leadingButtonSize = 40.0;
    static const double _titleFontSize = 18.0;
    static const double _subtitleFontSize = 12.0;

    final String title;
    final String? subtitle;
    final bool showDrawer;
    final bool showBackButton;
    final VoidCallback? onDrawerPressed;
    final VoidCallback? onBackPressed;
    final Widget? leading;
    final List<Widget>? actions;
    final Color backgroundColor;
    final Color? titleColor;
    final Color? subtitleColor;
    final Color? borderColor;
    final bool showBottomBorder;
    final bool centerTitle;
    final bool useSafeArea;
    final double height;

    const CommonAppBar({
      super.key,
      required this.title,
      this.subtitle,
      this.showDrawer = true,
      this.showBackButton = false,
      this.onDrawerPressed,
      this.onBackPressed,
      this.leading,
      this.actions,
      this.backgroundColor = ColorCode.headerBackground,
      this.titleColor,
      this.subtitleColor,
      this.borderColor,
      this.showBottomBorder = true,
      this.centerTitle = true,
      this.useSafeArea = true,
      this.height = defaultHeight,
      TextField? titleWidget,
    });

    @override
    Size get preferredSize => Size.fromHeight(height);

    Widget _buildDrawerButton(BuildContext context) {
      return Padding(
        padding: const EdgeInsets.only(left: 15),
        child: Center(
          child: Container(
            height: _leadingButtonSize,
            width: _leadingButtonSize,
            decoration: BoxDecoration(
              color: ColorCode.whiteColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: ColorCode.blackColor.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onDrawerPressed ??
                        () {
                      if (Get.isRegistered<MainScreenController>()) {
                        Get.find<MainScreenController>()
                            .scaffoldKey
                            .currentState
                            ?.openDrawer();
                      } else if (Scaffold.maybeOf(context)?.hasDrawer ?? false) {
                        Scaffold.of(context).openDrawer();
                      } else if (Navigator.of(context).canPop()) {
                        Get.back();
                      }
                    },
                child: ClipOval(
                  child: Image.asset(
                    'Assets/DrawerLogo.webp',
                    width: _leadingButtonSize,
                    height: _leadingButtonSize,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      debugPrint('LOGO LOAD ERROR: $error');
                      return const Icon(
                        Icons.menu_rounded,
                        color: ColorCode.blue,
                        size: 22,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget _buildBackButton(BuildContext context, bool isDarkBg, Color border) {
      return Padding(
        padding: const EdgeInsets.only(left: 14),
        child: Center(
          child: InkWell(
            onTap: onBackPressed ??
                    () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    Get.back();
                  }
                },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: _leadingButtonSize,
              height: _leadingButtonSize,
              decoration: BoxDecoration(
                color: isDarkBg ? ColorCode.white14Color : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDarkBg ? Colors.white24 : border,
                ),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: isDarkBg ? Colors.white : ColorCode.headerBackground,
              ),
            ),
          ),
        ),
      );
    }

    @override
    Widget build(BuildContext context) {
      final bool isDarkBg =
          ThemeData.estimateBrightnessForColor(backgroundColor) == Brightness.dark;

      final Color resolvedTitleColor =
          titleColor ?? (isDarkBg ? Colors.white : const Color(0xFF0F172A));
      final Color resolvedSubtitleColor =
          subtitleColor ?? (isDarkBg ? Colors.white70 : const Color(0xFF64748B));
      final Color resolvedBorderColor =
          borderColor ?? (isDarkBg ? Colors.white12 : const Color(0xFFE2E8F0));

      Widget? resolvedLeading;
      if (leading != null) {
        resolvedLeading = leading;
      } else if (showBackButton) {
        resolvedLeading = _buildBackButton(context, isDarkBg, resolvedBorderColor);
      } else if (showDrawer) {
        resolvedLeading = _buildDrawerButton(context);
      }

      final bool hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;

      return SizedBox(
        width: double.infinity,
        child: AppBar(
          primary: useSafeArea,
          backgroundColor: ColorCode.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: height,
          centerTitle: centerTitle,
          automaticallyImplyLeading: false,
          titleSpacing: 10,
          systemOverlayStyle:
          isDarkBg ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          leadingWidth: resolvedLeading != null ? _leadingWidth : 0,
          leading: resolvedLeading,
          title: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
            centerTitle ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                textAlign: centerTitle ? TextAlign.center : TextAlign.start,
                textScaler: TextScaler.noScaling,
                style: TextStyle(

                  fontSize: _titleFontSize,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  letterSpacing: 0.2,
                  color: resolvedTitleColor,
                ),
              ),
              if (hasSubtitle) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: centerTitle ? TextAlign.center : TextAlign.start,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: _subtitleFontSize,
                    fontWeight: FontWeight.w400,
                    height: 1.2,
                    color: resolvedSubtitleColor,
                  ),
                ),
              ],
            ],
          ),
          actions: actions != null && actions!.isNotEmpty
              ? [
            ...actions!,
            const SizedBox(width: 8),
          ]
              : null,
          flexibleSpace: showBottomBorder
              ? Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              height: 0.1,
              color: resolvedBorderColor,
            ),
          )
              : null,
        ),
      );
    }
  }