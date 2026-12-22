import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/MainScreen/Fragment/DashBoard/Home/HomeController.dart';
import 'package:groot/MainScreen/Fragment/ManageCards/Api/CreateCardAPi.dart'
    show CreateCardApi;
import 'package:groot/utility/Utils.dart';
import '../../../utility/ColorCode.dart';
import 'Api/DelCardApi.dart';
import 'Api/GetCardsApi.dart';
import 'Api/UpdateCardName.dart';

class ManageCardController extends GetxController {
  bool _isDisposed = false;
  bool _isRefreshingInBackground = false;
  bool _queuedBackgroundRefresh = false;
  int _dataMutationVersion = 0;

  final Set<String> _recentlyDeletedIds = <String>{};
  final Map<String, Map<String, dynamic>> _pendingCardUpserts =
  <String, Map<String, dynamic>>{};
  final Map<String, bool> _pendingHideOverrides = <String, bool>{};

  Map<String, bool> get pendingHideOverridesSnapshot =>
      Map<String, bool>.from(_pendingHideOverrides);

  @override
  void update([List<Object>? ids, bool condition = true]) {
    if (_isDisposed) return;
    super.update(ids, condition);
  }

  @override
  void onInit() {
    super.onInit();
    pageController = PageController(viewportFraction: 0.72);
  }

  @override
  void onReady() {
    super.onReady();
    fetchCards();
  }

  late PageController pageController;
  final TextEditingController cardNameController = TextEditingController();
  final TextEditingController creditLimitController = TextEditingController();
  final TextEditingController debitLimitController = TextEditingController();
  int activeIndex = 0;
  bool isLoading = false;
  List<Map<String, dynamic>> balanceCards = [];
  bool isHide = false;
  bool hasCreditLimit = false;
  bool hasDebitLimit = false;

  List<Map<String, dynamic>> hiddenCards = [];
  bool showHiddenCards = false;

  double parseCardAmount(Map<String, dynamic> card) {
    final String clean =
    (card['availableAmount'] ?? card['amount'] ?? card['balance'] ?? '0')
        .toString()
        .replaceAll(RegExp(r'[^0-9.-]'), '')
        .trim();
    return double.tryParse(clean) ?? 0.0;
  }

  double get activeCardsTotalAmount {
    return balanceCards.fold<double>(
      0.0,
          (sum, card) => sum + parseCardAmount(card),
    );
  }

  double get hiddenCardsTotalAmount {
    return hiddenCards.fold<double>(
      0.0,
          (sum, card) => sum + parseCardAmount(card),
    );
  }

  double get totalCardsAmount =>
      activeCardsTotalAmount + hiddenCardsTotalAmount;

  void toggleShowHiddenCards() {
    showHiddenCards = !showHiddenCards;
    update();
  }

  void onCardChanged(int index) {
    activeIndex = index;
  }

  void showMessage(String message, [BuildContext? preferredContext]) {
    _showToast(message, preferredContext);
  }

  void _showToast(String message, [BuildContext? preferredContext]) {
    if (_isDisposed) return;
    final BuildContext? ctx =
    (preferredContext != null && preferredContext.mounted)
        ? preferredContext
        : (Get.overlayContext ?? Get.context);
    if (ctx != null) {
      Utils.showToast(message, ctx);
    }
  }

  void syncWithHomeController({
    String? newlyUnhiddenCardId,
    Set<String>? deletedCardIds,
    bool refreshFromServer = true,
  }) {
    if (_isDisposed) return;
    if (Get.isRegistered<HomeController>()) {
      try {
        final HomeController homeCtrl = Get.find<HomeController>();
        homeCtrl.syncFromManageCards(
          balanceCards,
          pendingHideOverrides: pendingHideOverridesSnapshot,
          deletedCardIds: deletedCardIds,
          newlyUnhiddenCardId: newlyUnhiddenCardId,
        );
        if (refreshFromServer) {
          unawaited(homeCtrl.refreshAllData());
        }
      } catch (e) {
        debugPrint('[HOME SYNC ERROR]: $e');
      }
    }
  }

  void _syncHiddenCardIdStorage(String cardId, bool isHidden) {
    final String cleanId = cardId.trim();
    if (cleanId.isEmpty) return;
    final storage = GetStorage();

    final dynamic rawHidden = storage.read('hiddenCardIds');
    final Set<String> hiddenIds = rawHidden is List
        ? rawHidden
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        : <String>{};
    if (isHidden) {
      hiddenIds.add(cleanId);
    } else {
      hiddenIds.remove(cleanId);
    }
    storage.write('hiddenCardIds', hiddenIds.toList());

    final dynamic rawOverrides = storage.read('localCardHideOverrides');
    final Map<String, dynamic> overrides = rawOverrides is Map
        ? Map<String, dynamic>.from(rawOverrides)
        : <String, dynamic>{};
    overrides[cleanId] = isHidden;
    storage.write('localCardHideOverrides', overrides);
  }

  void _removeCardFromHiddenStorage(String cardId) {
    final String cleanId = cardId.trim();
    if (cleanId.isEmpty) return;
    final storage = GetStorage();

    final dynamic rawHidden = storage.read('hiddenCardIds');
    if (rawHidden is List) {
      final List<String> updated = rawHidden
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty && e != cleanId)
          .toList();
      storage.write('hiddenCardIds', updated);
    }

    final dynamic rawOverrides = storage.read('localCardHideOverrides');
    if (rawOverrides is Map) {
      final Map<String, dynamic> overrides =
      Map<String, dynamic>.from(rawOverrides);
      overrides.remove(cleanId);
      storage.write('localCardHideOverrides', overrides);
    }
  }

  void _clearLocalHideOverrideIfConfirmed(String cardId, bool serverIsHidden) {
    final storage = GetStorage();
    final dynamic rawOverrides = storage.read('localCardHideOverrides');
    if (rawOverrides is Map) {
      final Map<String, dynamic> overrides =
      Map<String, dynamic>.from(rawOverrides);
      if (overrides.containsKey(cardId) &&
          _parseDynamicBool(overrides[cardId]) == serverIsHidden) {
        overrides.remove(cardId);
        storage.write('localCardHideOverrides', overrides);
      }
    }
  }

  bool _parseDynamicBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw == 1;
    final String s = (raw ?? '').toString().toLowerCase().trim();
    return s == 'true' || s == '1' || s == 'yes';
  }

  bool _isCardHidden(Map<String, dynamic> card) {
    final dynamic raw = card['isHide'] ??
        card['is_hide'] ??
        card['isHidden'] ??
        card['is_hidden'] ??
        card['hidden'];
    return _parseDynamicBool(raw);
  }

  bool _hasExplicitHiddenFlag(Map<String, dynamic> card) {
    if (card.containsKey('_hasServerHideFlag')) {
      return card['_hasServerHideFlag'] == true;
    }
    for (final key in const [
      'isHide',
      'is_hide',
      'isHidden',
      'is_hidden',
      'hidden',
    ]) {
      final dynamic val = card[key];
      if (val != null && val.toString().trim().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  void _syncPageControllerBounds() {
    if (_isDisposed || balanceCards.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed ||
          !pageController.hasClients ||
          pageController.positions.length != 1) {
        return;
      }
      final int maxIdx = balanceCards.length - 1;
      if (activeIndex > maxIdx) activeIndex = maxIdx;
      if (activeIndex < 0) activeIndex = 0;

      final int currentPage =
      (pageController.page ?? activeIndex.toDouble()).round();
      if (currentPage > maxIdx) {
        pageController.jumpToPage(activeIndex);
      }
    });
  }

  void _mergePendingCardIntoList(
      List<Map<String, dynamic>> allCards,
      String pId,
      Map<String, dynamic> pCard,
      bool? pendingHide,
      ) {
    final int matchIndex = allCards.indexWhere((c) => getCardId(c) == pId);
    if (matchIndex == -1) {
      final Map<String, dynamic> copy = Map<String, dynamic>.from(pCard);
      if (pendingHide != null) copy['isHide'] = pendingHide;
      allCards.add(copy);
      return;
    }

    final Map<String, dynamic> serverMatch =
    Map<String, dynamic>.from(allCards[matchIndex]);
    serverMatch['cardName'] = pCard['cardName'] ?? serverMatch['cardName'];
    serverMatch['title'] = pCard['title'] ?? serverMatch['title'];
    serverMatch['name'] = pCard['name'] ?? serverMatch['name'];
    if (pCard.containsKey('creditLimit')) {
      serverMatch['creditLimit'] = pCard['creditLimit'];
      serverMatch['hasCreditLimit'] = pCard['hasCreditLimit'];
    }
    if (pCard.containsKey('debitLimit')) {
      serverMatch['debitLimit'] = pCard['debitLimit'];
      serverMatch['hasDebitLimit'] = pCard['hasDebitLimit'];
    }
    if (pendingHide != null) {
      serverMatch['isHide'] = pendingHide;
    } else if (pCard.containsKey('isHide')) {
      serverMatch['isHide'] = pCard['isHide'];
    }
    allCards[matchIndex] = serverMatch;
  }

  void _applyPendingMutationsToFetched({
    required bool allowClearSynced,
    required List<Map<String, dynamic>> prevHiddenSnapshot,
    String? forceVisibleId,
    bool preserveExistingHidden = true,
  }) {
    final List<Map<String, dynamic>> combined = [
      ...balanceCards.map((c) => Map<String, dynamic>.from(c)),
      ...hiddenCards.map((c) => Map<String, dynamic>.from(c)),
    ];

    combined.removeWhere((c) => _recentlyDeletedIds.contains(getCardId(c)));

    if (preserveExistingHidden && prevHiddenSnapshot.isNotEmpty) {
      final Set<String> fetchedIds =
      combined.map(getCardId).where((id) => id.isNotEmpty).toSet();
      for (final prevHidden in prevHiddenSnapshot) {
        final String hId = getCardId(prevHidden);
        if (hId.isEmpty) continue;
        if (_recentlyDeletedIds.contains(hId)) continue;
        if (forceVisibleId != null && hId == forceVisibleId) continue;
        if (_pendingHideOverrides[hId] == false) continue;
        if (!fetchedIds.contains(hId)) {
          combined.add(Map<String, dynamic>.from(prevHidden));
        }
      }
    }

    final List<String> confirmedUpsertIds = <String>[];
    for (final entry in _pendingCardUpserts.entries) {
      final String pId = entry.key;
      if (_recentlyDeletedIds.contains(pId)) continue;

      final Map<String, dynamic>? existing =
      combined.firstWhereOrNull((c) => getCardId(c) == pId);
      final bool? pendingHide = _pendingHideOverrides[pId];

      if (allowClearSynced &&
          existing != null &&
          _hasExplicitHiddenFlag(existing) &&
          (pendingHide == null || _isCardHidden(existing) == pendingHide)) {
        final String serverName = (existing['cardName'] ??
            existing['title'] ??
            existing['name'] ??
            '')
            .toString()
            .trim();
        final String pendingName = (entry.value['cardName'] ??
            entry.value['title'] ??
            entry.value['name'] ??
            '')
            .toString()
            .trim();
        if (pendingName.isEmpty || serverName == pendingName) {
          if (pendingHide != null) {
            _clearLocalHideOverrideIfConfirmed(pId, pendingHide);
          }
          confirmedUpsertIds.add(pId);
          continue;
        }
      }

      _mergePendingCardIntoList(combined, pId, entry.value, pendingHide);
    }

    for (final id in confirmedUpsertIds) {
      _pendingCardUpserts.remove(id);
      _pendingHideOverrides.remove(id);
    }

    for (final entry in _pendingHideOverrides.entries.toList()) {
      final int idx = combined.indexWhere((c) => getCardId(c) == entry.key);
      if (idx != -1) {
        if (allowClearSynced &&
            _hasExplicitHiddenFlag(combined[idx]) &&
            _isCardHidden(combined[idx]) == entry.value) {
          _clearLocalHideOverrideIfConfirmed(entry.key, entry.value);
          _pendingHideOverrides.remove(entry.key);
        } else {
          combined[idx]['isHide'] = entry.value;
        }
      }
    }

    balanceCards = combined;
    hiddenCards = [];
  }

  void _partitionCards({
    String? forceHiddenId,
    String? forceVisibleId,
    Set<String> previousHiddenIds = const <String>{},
  }) {
    final storage = GetStorage();
    final dynamic rawHiddenIds = storage.read('hiddenCardIds');
    final Set<String> storedHiddenIds = rawHiddenIds is List
        ? rawHiddenIds
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        : <String>{};

    final dynamic rawOverrides = storage.read('localCardHideOverrides');
    final Map<String, dynamic> localOverrides = rawOverrides is Map
        ? Map<String, dynamic>.from(rawOverrides)
        : <String, dynamic>{};

    final List<Map<String, dynamic>> visible = [];
    final List<Map<String, dynamic>> hidden = [];
    final List<String> reconciledHiddenIds = [];
    final Set<String> seenIds = <String>{};

    for (final raw in [...balanceCards, ...hiddenCards]) {
      final Map<String, dynamic> card = Map<String, dynamic>.from(raw);
      final String id = getCardId(card);

      if (id.isNotEmpty) {
        if (_recentlyDeletedIds.contains(id)) continue;
        if (!seenIds.add(id)) continue;
      }

      bool isHidden;
      if (forceHiddenId != null && id == forceHiddenId) {
        isHidden = true;
      } else if (forceVisibleId != null && id == forceVisibleId) {
        isHidden = false;
      } else if (id.isNotEmpty && _pendingHideOverrides.containsKey(id)) {
        isHidden = _pendingHideOverrides[id]!;
      } else if (id.isNotEmpty && localOverrides.containsKey(id)) {
        isHidden = _parseDynamicBool(localOverrides[id]);
      } else if (_hasExplicitHiddenFlag(card)) {
        isHidden = _isCardHidden(card);
      } else {
        isHidden =
            previousHiddenIds.contains(id) || storedHiddenIds.contains(id);
      }

      if (isHidden) {
        card['isHide'] = true;
        hidden.add(card);
        if (id.isNotEmpty) reconciledHiddenIds.add(id);
      } else {
        card['isHide'] = false;
        visible.add(card);
      }
    }

    visible.sort((a, b) {
      bool isDef(Map<String, dynamic> c) {
        final dynamic raw = c['isDefault'] ??
            c['is_default'] ??
            c['default'] ??
            c['isDefaultCard'] ??
            c['is_default_card'];
        final String name = (c['cardName'] ?? c['title'] ?? c['name'] ?? '')
            .toString()
            .toLowerCase()
            .trim();
        return raw == true ||
            raw == 1 ||
            raw?.toString().toLowerCase() == 'true' ||
            raw?.toString() == '1' ||
            name == 'default' ||
            name == 'default card';
      }

      final bool aDef = isDef(a);
      final bool bDef = isDef(b);
      if (aDef && !bDef) return -1;
      if (!aDef && bDef) return 1;
      return 0;
    });

    storage.write('hiddenCardIds', reconciledHiddenIds);

    balanceCards = visible;
    hiddenCards = hidden;
    if (balanceCards.isEmpty) {
      activeIndex = 0;
    } else if (activeIndex >= balanceCards.length) {
      activeIndex = balanceCards.length - 1;
    }
    _syncPageControllerBounds();
  }

  Future<void> fetchCards() async {
    if (_isDisposed) return;
    final int startVersion = ++_dataMutationVersion;
    final List<Map<String, dynamic>> prevHiddenSnapshot =
    hiddenCards.map((c) => Map<String, dynamic>.from(c)).toList();

    isLoading = true;
    update();
    try {
      await getCardsApi(this);
      if (_isDisposed) return;

      final Set<String> apiHiddenIds = hiddenCards
          .map(getCardId)
          .where((id) => id.isNotEmpty)
          .toSet();
      final bool noConcurrentMutations = startVersion == _dataMutationVersion;

      if (noConcurrentMutations) {
        _recentlyDeletedIds.clear();
      }

      _applyPendingMutationsToFetched(
        allowClearSynced: noConcurrentMutations,
        prevHiddenSnapshot: prevHiddenSnapshot,
        preserveExistingHidden: !noConcurrentMutations,
      );

      _partitionCards(previousHiddenIds: apiHiddenIds);
    } catch (e) {
      debugPrint('[FETCH CARDS ERROR]: $e');
    } finally {
      isLoading = false;
      update();
    }
  }

  Future<void> refreshCardsInBackground({
    Map<String, dynamic>? fallbackCard,
    String? fallbackCardId,
    bool fallbackIsHide = false,
    String? forceHiddenId,
    String? forceVisibleId,
    bool preserveExistingHidden = true,
  }) async {
    if (_isDisposed) return;
    if (_isRefreshingInBackground) {
      _queuedBackgroundRefresh = true;
      return;
    }
    _isRefreshingInBackground = true;

    final int startVersion = _dataMutationVersion;
    final List<Map<String, dynamic>> prevBalanceSnapshot =
    balanceCards.map((c) => Map<String, dynamic>.from(c)).toList();
    final List<Map<String, dynamic>> prevHiddenSnapshot =
    hiddenCards.map((c) => Map<String, dynamic>.from(c)).toList();
    final Set<String> prevHiddenIds = prevHiddenSnapshot
        .map(getCardId)
        .where((id) => id.isNotEmpty)
        .toSet();

    try {
      await getCardsApi(this);
      if (_isDisposed) return;

      final Set<String> apiHiddenIds = hiddenCards
          .map(getCardId)
          .where((id) => id.isNotEmpty)
          .toSet();

      if (balanceCards.isEmpty &&
          hiddenCards.isEmpty &&
          (prevBalanceSnapshot.isNotEmpty || prevHiddenSnapshot.isNotEmpty)) {
        balanceCards = prevBalanceSnapshot;
        hiddenCards = prevHiddenSnapshot;
      }

      if (fallbackCard != null &&
          fallbackCardId != null &&
          fallbackCardId.isNotEmpty &&
          !_recentlyDeletedIds.contains(fallbackCardId)) {
        _pendingCardUpserts.putIfAbsent(
          fallbackCardId,
              () => Map<String, dynamic>.from(fallbackCard),
        );
        _pendingHideOverrides.putIfAbsent(fallbackCardId, () => fallbackIsHide);
      }

      final bool noConcurrentMutations = startVersion == _dataMutationVersion;
      _applyPendingMutationsToFetched(
        allowClearSynced: noConcurrentMutations,
        prevHiddenSnapshot: prevHiddenSnapshot,
        forceVisibleId: forceVisibleId,
        preserveExistingHidden: preserveExistingHidden,
      );

      _partitionCards(
        forceHiddenId: forceHiddenId,
        forceVisibleId: forceVisibleId,
        previousHiddenIds: {...prevHiddenIds, ...apiHiddenIds},
      );
      update();
      syncWithHomeController(refreshFromServer: false);
    } catch (err) {
      debugPrint('[GET CARDS BACKGROUND API ERROR]: $err');
      if (!_isDisposed &&
          startVersion == _dataMutationVersion &&
          balanceCards.isEmpty &&
          hiddenCards.isEmpty) {
        balanceCards = prevBalanceSnapshot;
        hiddenCards = prevHiddenSnapshot;
        update();
      }
    } finally {
      _isRefreshingInBackground = false;
      if (!_isDisposed &&
          (_queuedBackgroundRefresh || startVersion != _dataMutationVersion)) {
        _queuedBackgroundRefresh = false;
        unawaited(refreshCardsInBackground(preserveExistingHidden: true));
      }
    }
  }

  String getCardId(Map<String, dynamic> item) {
    final dynamic rawId = item['cardId'] ??
        item['id'] ??
        item['_id'] ??
        item['card_id'] ??
        item['CardId'] ??
        item['cardID'];
    return (rawId ?? '').toString().trim();
  }

  double _parseLimitOrZero(dynamic value) {
    if (value == null) return 0.0;
    final String cleaned =
    value.toString().replaceAll(RegExp(r'[^\d.]'), '').trim();
    final double? parsed = double.tryParse(cleaned);
    if (parsed == null || parsed <= 0) return 0.0;
    return parsed;
  }

  int _readMaxCardLimit() {
    return int.tryParse(GetStorage().read('maxCardLimit')?.toString() ?? '') ??
        5;
  }

  void openDeleteCardDialog({
    required BuildContext context,
    required String cardId,
    required String cardTitle,
    required bool isDefaultCard,
  }) {
    if (isDefaultCard) {
      Utils.showToast('Default card cannot be deleted.', context);
      return;
    }

    String resolvedCardId = cardId.trim();
    if (resolvedCardId.isEmpty ||
        resolvedCardId.startsWith('card_') ||
        resolvedCardId.startsWith('hidden_')) {
      for (final c in [...balanceCards, ...hiddenCards]) {
        final String cTitle =
        (c['cardName'] ?? c['title'] ?? c['name'] ?? '').toString().trim();
        final String cId = getCardId(c);
        if (cId == cardId.trim() || cTitle == cardTitle.trim()) {
          if (cId.isNotEmpty &&
              !cId.startsWith('card_') &&
              !cId.startsWith('hidden_')) {
            resolvedCardId = cId;
            break;
          }
        }
      }
    }

    if (resolvedCardId.isEmpty ||
        resolvedCardId.startsWith('card_') ||
        resolvedCardId.startsWith('hidden_')) {
      Utils.showToast(
        'Invalid card ID. Please refresh and try again.',
        context,
      );
      return;
    }

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28.w),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 30,
                offset: const Offset(0, 15),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: EdgeInsets.all(20.w),
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 16.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF23252E), Color(0xFF0F1015)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(18.w),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(
                          Icons.contactless_rounded,
                          color: Colors.white54,
                          size: 24.sp,
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: ColorCode.redColor.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: ColorCode.redColor.withValues(alpha: 0.5),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 6.w,
                                height: 6.w,
                                decoration: const BoxDecoration(
                                  color: ColorCode.redColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: 5.w),
                              Text(
                                'REMOVE',
                                style: TextStyle(
                                  color: ColorCode.redColor,
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 22.h),
                    Text(
                      cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '••••  ••••  •••• ••••',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12.sp,
                        fontFamily: 'monospace',
                        letterSpacing: 2.0,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Text(
                  'Delete this Card?',
                  style: TextStyle(
                    fontSize: 21.sp,
                    fontWeight: FontWeight.w800,
                    color: ColorCode.darkGreyColor,
                  ),
                ),
              ),
              SizedBox(height: 26.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.w),
                child: Column(
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(16.w),
                      onTap: () async {
                        Get.back();
                        try {
                          final BuildContext? activeContext =
                              Get.overlayContext ??
                                  Get.context ??
                                  (context.mounted ? context : null);
                          if (activeContext == null) return;

                          final bool deleted = await DeleteCardApi(
                            activeContext,
                            this,
                            resolvedCardId,
                          );
                          if (_isDisposed || !deleted) return;

                          _dataMutationVersion++;
                          _recentlyDeletedIds.add(resolvedCardId);
                          _pendingCardUpserts.remove(resolvedCardId);
                          _pendingHideOverrides.remove(resolvedCardId);
                          _removeCardFromHiddenStorage(resolvedCardId);

                          balanceCards.removeWhere(
                                (c) => getCardId(c) == resolvedCardId,
                          );
                          hiddenCards.removeWhere(
                                (c) => getCardId(c) == resolvedCardId,
                          );
                          if (balanceCards.isEmpty) {
                            activeIndex = 0;
                          } else if (activeIndex >= balanceCards.length) {
                            activeIndex = balanceCards.length - 1;
                          }
                          _syncPageControllerBounds();
                          update();

                          syncWithHomeController(
                            deletedCardIds: {resolvedCardId},
                          );
                          unawaited(refreshCardsInBackground());
                        } catch (e) {
                          debugPrint('Error deleting card: $e');
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [ColorCode.redColor, ColorCode.pinkColor],
                          ),
                          borderRadius: BorderRadius.circular(16.w),
                          boxShadow: const [
                            BoxShadow(
                              color: ColorCode.redColor,
                              blurRadius: 14,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                              size: 20.sp,
                            ),
                            SizedBox(width: 8.w),
                            Text(
                              'Permanently Delete',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15.sp,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 10.h),
                    InkWell(
                      borderRadius: BorderRadius.circular(16.w),
                      onTap: () => Get.back(),
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        alignment: Alignment.center,
                        child: Text(
                          'Keep This Card',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),
            ],
          ),
        ),
      ),
      barrierDismissible: true,
    );
  }

  void openCreateCardDialog({int? index}) {
    final int maxLimit = _readMaxCardLimit();
    if (balanceCards.length + hiddenCards.length >= maxLimit) {
      _showToast(
        'You cannot create more than $maxLimit cards. Please increase the limit in Settings.',
      );
      return;
    }

    cardNameController.clear();
    creditLimitController.clear();
    debitLimitController.clear();
    hasCreditLimit = false;
    hasDebitLimit = false;
    bool dialogIsHide = false;

    Widget buildYesNoButton({
      required String label,
      required bool isSelected,
      required VoidCallback onTap,
    }) {
      return GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF4285F4) : Colors.white12,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white60,
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      );
    }

    Get.dialog(
      Dialog(
        backgroundColor: ColorCode.fieldColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: StatefulBuilder(
          builder: (context, setDialogState) {
            return SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Create New Card',
                      style: TextStyle(
                        color: ColorCode.whiteColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: cardNameController,
                      keyboardType: TextInputType.text,
                      maxLength: 15,
                      style: const TextStyle(color: ColorCode.whiteColor),
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        counterStyle:
                        const TextStyle(color: ColorCode.whiteColor),
                        hintText: 'Enter card name',
                        hintStyle: const TextStyle(color: Colors.white38),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Credit Limit',
                                style: TextStyle(
                                  color: ColorCode.whiteColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Row(
                                children: [
                                  buildYesNoButton(
                                    label: 'Yes',
                                    isSelected: hasCreditLimit,
                                    onTap: () {
                                      setDialogState(() {
                                        hasCreditLimit = true;
                                      });
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  buildYesNoButton(
                                    label: 'No',
                                    isSelected: !hasCreditLimit,
                                    onTap: () {
                                      setDialogState(() {
                                        hasCreditLimit = false;
                                        creditLimitController.clear();
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (hasCreditLimit) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: creditLimitController,
                              keyboardType:
                              const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              style:
                              const TextStyle(color: ColorCode.whiteColor),
                              decoration: InputDecoration(
                                hintText: 'Enter card Credit limit',
                                hintStyle:
                                const TextStyle(color: Colors.white38),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Debit Limit',
                                style: TextStyle(
                                  color: ColorCode.whiteColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Row(
                                children: [
                                  buildYesNoButton(
                                    label: 'Yes',
                                    isSelected: hasDebitLimit,
                                    onTap: () {
                                      setDialogState(() {
                                        hasDebitLimit = true;
                                      });
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  buildYesNoButton(
                                    label: 'No',
                                    isSelected: !hasDebitLimit,
                                    onTap: () {
                                      setDialogState(() {
                                        hasDebitLimit = false;
                                        debitLimitController.clear();
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (hasDebitLimit) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: debitLimitController,
                              keyboardType:
                              const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              style:
                              const TextStyle(color: ColorCode.whiteColor),
                              decoration: InputDecoration(
                                hintText: 'Enter card Debit limit',
                                hintStyle:
                                const TextStyle(color: Colors.white38),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                dialogIsHide
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: ColorCode.whiteColor,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Hide Card',
                                    style: TextStyle(
                                      color: ColorCode.whiteColor,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    dialogIsHide
                                        ? 'Enabled (Hidden)'
                                        : 'Disabled (Visible)',
                                    style: const TextStyle(
                                      color: Colors.white38,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Switch(
                            value: dialogIsHide,
                            activeThumbColor: const Color(0xFF4285F4),
                            activeTrackColor:
                            const Color(0xFF4285F4).withValues(alpha: 0.4),
                            inactiveThumbColor: Colors.white60,
                            inactiveTrackColor: Colors.white12,
                            onChanged: (bool value) {
                              setDialogState(() {
                                dialogIsHide = value;
                              });
                            },
                          ),
                        ],
                      ),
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
                        GetBuilder<ManageCardController>(
                          builder: (controller) {
                            return ElevatedButton(
                              onPressed: controller.isLoading
                                  ? null
                                  : () async {
                                final int currentLimit =
                                _readMaxCardLimit();
                                if (balanceCards.length +
                                    hiddenCards.length >=
                                    currentLimit) {
                                  Get.back();
                                  _showToast(
                                    'Maximum limit of $currentLimit cards reached.',
                                  );
                                  return;
                                }

                                final String creditLimitText =
                                creditLimitController.text.trim();
                                double creditLimit = 0.0;
                                if (hasCreditLimit) {
                                  final double? parsedCredit =
                                  double.tryParse(creditLimitText);
                                  if (parsedCredit == null ||
                                      parsedCredit <= 0) {
                                    _showToast(
                                      'Please enter a valid credit limit greater than 0',
                                      context,
                                    );
                                    return;
                                  }
                                  creditLimit = parsedCredit;
                                }

                                final String debitLimitText =
                                debitLimitController.text.trim();
                                double debitLimit = 0.0;
                                if (hasDebitLimit) {
                                  final double? parsedDebit =
                                  double.tryParse(debitLimitText);
                                  if (parsedDebit == null ||
                                      parsedDebit <= 0) {
                                    _showToast(
                                      'Please enter a valid debit limit greater than 0',
                                      context,
                                    );
                                    return;
                                  }
                                  debitLimit = parsedDebit;
                                }

                                await addNewCard(
                                  cardNameController.text.trim(),
                                  creditLimit: creditLimit,
                                  debitLimit: debitLimit,
                                  isHide: dialogIsHide,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF4285F4),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: controller.isLoading
                                  ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                                  : const Text('Create Card'),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Map<String, dynamic>? _extractCreatedCardMap(dynamic response) {
    if (response is! Map) return null;
    if (response['card'] is Map) {
      return Map<String, dynamic>.from(response['card']);
    }
    if (response['data'] is Map) {
      final Map<String, dynamic> dataMap =
      Map<String, dynamic>.from(response['data']);
      if (dataMap['card'] is Map) {
        return Map<String, dynamic>.from(dataMap['card']);
      }
      if (getCardId(dataMap).isNotEmpty ||
          dataMap.containsKey('cardName') ||
          dataMap.containsKey('title') ||
          dataMap.containsKey('name')) {
        return dataMap;
      }
    }
    final Map<String, dynamic> rootMap = Map<String, dynamic>.from(response);
    if (getCardId(rootMap).isNotEmpty) {
      return rootMap;
    }
    return null;
  }

  Future<void> addNewCard(
      String cardName, {
        double? creditLimit = 0.0,
        double? debitLimit = 0.0,
        bool isHide = false,
      }) async {
    if (isLoading || _isDisposed) return;

    final String name = cardName.trim();
    if (name.isEmpty) {
      _showToast('Please enter a card name');
      return;
    }

    final double safeCreditLimit = creditLimit ?? 0.0;
    final double safeDebitLimit = debitLimit ?? 0.0;

    if (safeCreditLimit < 0) {
      _showToast('Credit limit cannot be negative');
      return;
    }
    if (safeDebitLimit < 0) {
      _showToast('Debit limit cannot be negative');
      return;
    }

    hasCreditLimit = safeCreditLimit > 0;
    creditLimitController.text =
    safeCreditLimit > 0 ? safeCreditLimit.toString() : '0';
    hasDebitLimit = safeDebitLimit > 0;
    debitLimitController.text =
    safeDebitLimit > 0 ? safeDebitLimit.toString() : '0';

    if (Get.isDialogOpen ?? false) {
      Get.back();
    }

    this.isHide = isHide;
    isLoading = true;
    update();

    try {
      final BuildContext? safeContext = Get.overlayContext ?? Get.context;
      if (safeContext == null) {
        _showToast('Unable to create card right now. Please try again.');
        return;
      }

      final dynamic response = await CreateCardApi(
        safeContext,
        this,
        name,
        creditLimit: safeCreditLimit,
        debitLimit: safeDebitLimit,
        isHide: isHide,
      );
      if (_isDisposed || response == null) return;

      final Map<String, dynamic>? newCard = _extractCreatedCardMap(response);

      String createdId = '';
      if (newCard != null) {
        final double parsedAmount = double.tryParse(
          (newCard['availableAmount'] ?? newCard['amount'] ?? '0')
              .toString(),
        ) ??
            0.0;
        final String newCardId = getCardId(newCard);
        createdId = newCardId;
        if (createdId.isNotEmpty) {
          _recentlyDeletedIds.remove(createdId);
        }

        final double serverCredit = _parseLimitOrZero(newCard['creditLimit']);
        final double serverDebit = _parseLimitOrZero(newCard['debitLimit']);
        final double resolvedCredit =
        serverCredit > 0 ? serverCredit : safeCreditLimit;
        final double resolvedDebit =
        serverDebit > 0 ? serverDebit : safeDebitLimit;

        if (newCardId.isNotEmpty) {
          newCard['id'] = newCardId;
          newCard['cardId'] = newCardId;
        }
        newCard['cardName'] = (newCard['cardName'] ?? name).toString();
        newCard['title'] = newCard['cardName'];
        newCard['name'] = newCard['cardName'];
        newCard['availableAmount'] = parsedAmount.toStringAsFixed(2);
        newCard['amount'] = parsedAmount;
        newCard['isHide'] = isHide;
        newCard['creditLimit'] = resolvedCredit;
        newCard['debitLimit'] = resolvedDebit;
        newCard['hasCreditLimit'] = resolvedCredit > 0;
        newCard['hasDebitLimit'] = resolvedDebit > 0;
        newCard['color'] = ColorCode.topBlue;
        newCard['isDefault'] = false;

        if (newCardId.isNotEmpty) {
          balanceCards.removeWhere((c) => getCardId(c) == newCardId);
          hiddenCards.removeWhere((c) => getCardId(c) == newCardId);
          _pendingCardUpserts[newCardId] = Map<String, dynamic>.from(newCard);
          _pendingHideOverrides[newCardId] = isHide;
          _syncHiddenCardIdStorage(newCardId, isHide);
        }

        if (isHide) {
          hiddenCards.add(newCard);
        } else {
          balanceCards.add(newCard);
        }
      }

      _dataMutationVersion++;
      _partitionCards(
        forceHiddenId: (isHide && createdId.isNotEmpty) ? createdId : null,
        forceVisibleId: (!isHide && createdId.isNotEmpty) ? createdId : null,
      );
      update();

      if (!isHide &&
          !_isDisposed &&
          balanceCards.isNotEmpty &&
          pageController.hasClients &&
          pageController.positions.length == 1) {
        final int targetIdx =
        (balanceCards.length - 1).clamp(0, balanceCards.length - 1);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_isDisposed &&
              pageController.hasClients &&
              pageController.positions.length == 1) {
            pageController.animateToPage(
              targetIdx,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut,
            );
            onCardChanged(targetIdx);
          }
        });
      }

      syncWithHomeController(
        newlyUnhiddenCardId: (!isHide && createdId.isNotEmpty) ? createdId : null,
      );

      unawaited(
        refreshCardsInBackground(
          fallbackCard: newCard,
          fallbackCardId: createdId,
          fallbackIsHide: isHide,
          forceHiddenId: (isHide && createdId.isNotEmpty) ? createdId : null,
          forceVisibleId: (!isHide && createdId.isNotEmpty) ? createdId : null,
          preserveExistingHidden: true,
        ),
      );

      _showToast(
        isHide
            ? '$name created and added to Hidden Cards'
            : '$name card created successfully',
      );
    } catch (e) {
      debugPrint('Background create error: $e');
      _showToast('Failed to save card on server.');
    } finally {
      isLoading = false;
      update();
    }
  }

  void prepareTransactionBody(int index) {}

  void openMoneyBottomSheet(int index) {}

  void openUpdateCardDialog({
    required int index,
    required Map<String, dynamic> card,
  }) {
    final Map<String, dynamic> cardData = Map<String, dynamic>.from(
      card.isNotEmpty
          ? card
          : (index >= 0 && index < balanceCards.length
          ? balanceCards[index]
          : <String, dynamic>{}),
    );

    final String currentTitle =
    (cardData['cardName'] ?? cardData['title'] ?? cardData['name'] ?? '')
        .toString();
    final TextEditingController nameController =
    TextEditingController(text: currentTitle);

    final dynamic rawCredit = cardData['creditLimit'] ??
        cardData['credit_limit'] ??
        cardData['CreditLimit'];
    final double originalCredit = _parseLimitOrZero(rawCredit);
    final String currentCreditLimit = originalCredit > 0
        ? (originalCredit % 1 == 0
        ? originalCredit.toInt().toString()
        : originalCredit.toString())
        : '';
    final TextEditingController creditLimitEditController =
    TextEditingController(text: currentCreditLimit);
    bool editHasCreditLimit = originalCredit > 0;

    final dynamic rawDebit = cardData['debitLimit'] ??
        cardData['debit_limit'] ??
        cardData['DebitLimit'];
    final double originalDebit = _parseLimitOrZero(rawDebit);
    final String currentDebitLimit = originalDebit > 0
        ? (originalDebit % 1 == 0
        ? originalDebit.toInt().toString()
        : originalDebit.toString())
        : '';
    final TextEditingController debitLimitEditController =
    TextEditingController(text: currentDebitLimit);
    bool editHasDebitLimit = originalDebit > 0;

    bool editIsHide = _isCardHidden(cardData);
    final String cardId = getCardId(cardData);

    Widget buildYesNoButton({
      required String label,
      required bool isSelected,
      required VoidCallback onTap,
    }) {
      return GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF4285F4) : Colors.white12,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white60,
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      );
    }

    Get.dialog(
      Dialog(
        backgroundColor: const Color(0xFF0F152E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: StatefulBuilder(
          builder: (context, setDialogState) {
            return SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Edit Card Details',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      maxLength: 15,
                      style: const TextStyle(color: Colors.white),
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        counterStyle: const TextStyle(color: Colors.white60),
                        labelText: 'Card Name',
                        labelStyle: const TextStyle(color: Colors.white60),
                        hintText: 'Enter card name',
                        hintStyle: const TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: const Color(0xFF161F3F),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF161F3F),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Credit Limit',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Row(
                                children: [
                                  buildYesNoButton(
                                    label: 'Yes',
                                    isSelected: editHasCreditLimit,
                                    onTap: () {
                                      setDialogState(() {
                                        editHasCreditLimit = true;
                                        if (creditLimitEditController.text
                                            .trim()
                                            .isEmpty &&
                                            currentCreditLimit.isNotEmpty) {
                                          creditLimitEditController.text =
                                              currentCreditLimit;
                                        }
                                      });
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  buildYesNoButton(
                                    label: 'No',
                                    isSelected: !editHasCreditLimit,
                                    onTap: () {
                                      setDialogState(() {
                                        editHasCreditLimit = false;
                                        creditLimitEditController.clear();
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (editHasCreditLimit) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: creditLimitEditController,
                              keyboardType:
                              const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Credit Limit',
                                labelStyle:
                                const TextStyle(color: Colors.white60),
                                hintText: currentCreditLimit.isNotEmpty
                                    ? currentCreditLimit
                                    : 'Enter Credit limit',
                                hintStyle:
                                const TextStyle(color: Colors.white38),
                                filled: true,
                                fillColor: const Color(0xFF0F152E),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF161F3F),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Debit Limit',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Row(
                                children: [
                                  buildYesNoButton(
                                    label: 'Yes',
                                    isSelected: editHasDebitLimit,
                                    onTap: () {
                                      setDialogState(() {
                                        editHasDebitLimit = true;
                                        if (debitLimitEditController.text
                                            .trim()
                                            .isEmpty &&
                                            currentDebitLimit.isNotEmpty) {
                                          debitLimitEditController.text =
                                              currentDebitLimit;
                                        }
                                      });
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                  buildYesNoButton(
                                    label: 'No',
                                    isSelected: !editHasDebitLimit,
                                    onTap: () {
                                      setDialogState(() {
                                        editHasDebitLimit = false;
                                        debitLimitEditController.clear();
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (editHasDebitLimit) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: debitLimitEditController,
                              keyboardType:
                              const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d{0,2}'),
                                ),
                              ],
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                labelText: 'Debit Limit',
                                hintText: currentDebitLimit.isNotEmpty
                                    ? currentDebitLimit
                                    : 'Enter Debit limit',
                                hintStyle:
                                const TextStyle(color: Colors.white38),
                                labelStyle: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 15,
                                ),
                                filled: true,
                                fillColor: const Color(0xFF0F152E),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF161F3F),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                editIsHide
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Hide Card',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    editIsHide
                                        ? 'Status: Hidden'
                                        : 'Status: Visible',
                                    style: const TextStyle(
                                      color: Colors.white38,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Switch(
                            value: editIsHide,
                            activeThumbColor: const Color(0xFF4285F4),
                            activeTrackColor:
                            const Color(0xFF4285F4).withValues(alpha: 0.4),
                            inactiveThumbColor: Colors.white60,
                            inactiveTrackColor: Colors.white12,
                            onChanged: (bool value) {
                              setDialogState(() {
                                editIsHide = value;
                              });
                            },
                          ),
                        ],
                      ),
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
                          onPressed: () async {
                            final String newName = nameController.text.trim();
                            if (newName.isEmpty) {
                              _showToast('Please enter a card name.', context);
                              return;
                            }

                            num finalCredit = 0;
                            if (editHasCreditLimit) {
                              final parsed = num.tryParse(
                                creditLimitEditController.text.trim(),
                              );
                              if (parsed == null || parsed <= 0) {
                                _showToast(
                                  'Credit limit must be greater than 0.',
                                  context,
                                );
                                return;
                              }
                              finalCredit = parsed;
                            }

                            num finalDebit = 0;
                            if (editHasDebitLimit) {
                              final parsed = num.tryParse(
                                debitLimitEditController.text.trim(),
                              );
                              if (parsed == null || parsed <= 0) {
                                _showToast(
                                  'Debit limit must be greater than 0.',
                                  context,
                                );
                                return;
                              }
                              finalDebit = parsed;
                            }

                            if (cardId.isEmpty) {
                              _showToast('Card ID not found.', context);
                              return;
                            }

                            Get.back();

                            isHide = editIsHide;
                            hasCreditLimit = editHasCreditLimit;
                            hasDebitLimit = editHasDebitLimit;

                            bool success = false;
                            try {
                              success = await UpdateCardApi(
                                this,
                                cardId,
                                newName,
                                creditLimit: finalCredit,
                                debitLimit: finalDebit,
                                isHide: editIsHide,
                              );
                            } catch (e) {
                              debugPrint('Error updating card API: $e');
                            }

                            if (_isDisposed) return;

                            if (success) {
                              final Map<String, dynamic> updatedTarget =
                              Map<String, dynamic>.from(
                                balanceCards.firstWhereOrNull(
                                      (c) => getCardId(c) == cardId,
                                ) ??
                                    hiddenCards.firstWhereOrNull(
                                          (c) => getCardId(c) == cardId,
                                    ) ??
                                    cardData,
                              );

                              updatedTarget['id'] = cardId;
                              updatedTarget['cardId'] = cardId;
                              updatedTarget['cardName'] = newName;
                              updatedTarget['title'] = newName;
                              updatedTarget['name'] = newName;
                              updatedTarget['creditLimit'] = finalCredit;
                              updatedTarget['debitLimit'] = finalDebit;
                              updatedTarget['hasCreditLimit'] = finalCredit > 0;
                              updatedTarget['hasDebitLimit'] = finalDebit > 0;
                              updatedTarget['isHide'] = editIsHide;

                              balanceCards
                                  .removeWhere((c) => getCardId(c) == cardId);
                              hiddenCards
                                  .removeWhere((c) => getCardId(c) == cardId);
                              if (editIsHide) {
                                hiddenCards.add(updatedTarget);
                              } else {
                                balanceCards.add(updatedTarget);
                              }

                              _pendingCardUpserts[cardId] =
                              Map<String, dynamic>.from(updatedTarget);
                              _pendingHideOverrides[cardId] = editIsHide;
                              _syncHiddenCardIdStorage(cardId, editIsHide);

                              _dataMutationVersion++;
                              _partitionCards(
                                forceHiddenId: editIsHide ? cardId : null,
                                forceVisibleId: !editIsHide ? cardId : null,
                              );
                              update();

                              // Sync immediately to HomeController in memory
                              syncWithHomeController(
                                newlyUnhiddenCardId: !editIsHide ? cardId : null,
                              );
                              _showToast('Card updated successfully');

                              unawaited(
                                refreshCardsInBackground(
                                  fallbackCard: updatedTarget,
                                  fallbackCardId: cardId,
                                  fallbackIsHide: editIsHide,
                                  forceHiddenId: editIsHide ? cardId : null,
                                  forceVisibleId: !editIsHide ? cardId : null,
                                  preserveExistingHidden: true,
                                ),
                              );
                            } else {
                              _showToast('Failed to update card Name.');
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ColorCode.topBlue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'Update',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 500), () {
        nameController.dispose();
        creditLimitEditController.dispose();
        debitLimitEditController.dispose();
      });
    });
  }

  void _disposePageControllerWhenDetached([int remainingFrames = 120]) {
    if (!pageController.hasClients) {
      try {
        pageController.dispose();
      } catch (_) {}
      return;
    }
    if (remainingFrames <= 0) {
      try {
        for (final pos in List<ScrollPosition>.from(pageController.positions)) {
          pageController.detach(pos);
        }
        pageController.dispose();
      } catch (_) {}
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _disposePageControllerWhenDetached(remainingFrames - 1);
    });
  }

  @override
  void onClose() {
    _isDisposed = true;
    _disposePageControllerWhenDetached();
    cardNameController.dispose();
    creditLimitController.dispose();
    debitLimitController.dispose();
    super.onClose();
  }
}