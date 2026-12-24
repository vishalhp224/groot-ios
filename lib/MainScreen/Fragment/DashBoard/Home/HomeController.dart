import 'dart:async';
import 'dart:core';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:groot/Services/NotificationService.dart';
import '../../../../utility/ColorCode.dart';
import '../../../../utility/Utils.dart';
import 'HomeAPi/GetCards.dart';
import 'HomeAPi/GetTodayTransaction.dart';
import 'HomeAPi/HomeApi.dart';
import 'HomeAPi/UpdateCardname.dart';
import 'MoneyBottomsheet.dart';

class HomeController extends GetxController {
  final appLinks = AppLinks();
  StreamSubscription<Uri>? _uriSub;
  bool _isDisposed = false;
  bool _isRefreshingCardsInBackground = false;
  bool _queuedBackgroundRefresh = false;
  bool _isRefreshingAllData = false;
  bool _queuedRefreshAllData = false;
  bool isCardsLoading = true;
   String referralLink = '';

  final Map<String, ({double balance, DateTime updatedAt})>
  _recentBalanceOverrides = {};
  final Map<String, Map<String, dynamic>> _pendingVisibleCardSnapshots = {};
  final Set<String> _recentlyDeletedCardIds = {};

  bool get isControllerDisposed => _isDisposed;

  @override
  void update([List<Object>? ids, bool condition = true]) {
    if (_isDisposed) return;
    super.update(ids, condition);
  }

  int get safeCurrentPage {
    if (_isDisposed) return selectedCardIndex;
    try {
      if (pageController.hasClients &&
          pageController.positions.length == 1 &&
          pageController.position.haveDimensions) {
        return pageController.page?.round() ?? selectedCardIndex;
      }
    } catch (_) {}
    return selectedCardIndex;
  }

  @override
  void onInit() {
    super.onInit();
    _uriSub = appLinks.uriLinkStream.listen((uri) {
      debugPrint('print uri : $uri');
    });
    pageController = PageController(viewportFraction: 0.88);
    // Start referral listener immediately if code is cached
    final String cachedRefCode =
    (storage.read('myReferralCode') ?? '').toString().trim();
    if (cachedRefCode.isNotEmpty) {
      NotificationService.startListeningForReferrals(cachedRefCode);
    }
    loadUserProfile();
    loadCardNames();
    _loadInitialCards();

    final args = Get.arguments;
    if (args is Map) {
      userName = args['name']?.toString() ?? userName;
      userEmail = args['email']?.toString() ?? userEmail;
      final String passedImage =
          (args['image'] ?? args['photoUrl'] ?? args['photoURL'])?.toString() ??
              '';
      if (passedImage.isNotEmpty && passedImage != 'null') {
        userImage = passedImage;
        avatarPath = passedImage;
      }
    }
  }

  bool _parseDynamicBool(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw == 1;
    final String s = (raw ?? '').toString().toLowerCase().trim();
    return s == 'true' || s == '1' || s == 'yes';
  }

  Map<String, bool> readLocalHideOverrides() {
    final dynamic rawOverrides = storage.read('localCardHideOverrides');
    if (rawOverrides is! Map) return <String, bool>{};
    final Map<String, bool> result = <String, bool>{};
    rawOverrides.forEach((k, v) {
      final String id = k.toString().trim();
      if (id.isNotEmpty && v != null) {
        result[id] = _parseDynamicBool(v);
      }
    });
    return result;
  }

  Set<String> readHiddenCardIds() {
    final dynamic rawHidden = storage.read('hiddenCardIds');
    if (rawHidden is! List) return <String>{};
    return rawHidden
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toSet();
  }

  bool shouldHideCard(
      Map<String, dynamic> card, {
        Map<String, bool>? localOverrides,
        Set<String>? hiddenIds,
      }) {
    final String id = getCardId(card);
    if (id.isNotEmpty && _recentlyDeletedCardIds.contains(id)) {
      return true;
    }

    final Map<String, bool> overrides =
        localOverrides ?? readLocalHideOverrides();
    if (id.isNotEmpty && overrides.containsKey(id)) {
      return overrides[id]!;
    }

    final bool hasExplicitFlag = card['_hasServerHideFlag'] == true ||
        card.containsKey('isHide') ||
        card.containsKey('is_hide') ||
        card.containsKey('isHidden') ||
        card.containsKey('is_hidden') ||
        card.containsKey('hidden');

    final dynamic rawHide = card['isHide'] ??
        card['is_hide'] ??
        card['isHidden'] ??
        card['is_hidden'] ??
        card['hidden'];

    if (hasExplicitFlag && rawHide != null && rawHide.toString().trim().isNotEmpty) {
      return _parseDynamicBool(rawHide);
    }

    final Set<String> storedHidden = hiddenIds ?? readHiddenCardIds();
    return id.isNotEmpty && storedHidden.contains(id);
  }
  void onDashboardReferralLoaded(
      String referralCode, {
        String? backendUserId,
      }) {
    final String cleanCode = referralCode.trim().toUpperCase();
    if (backendUserId != null && backendUserId.trim().isNotEmpty) {
      storage.write('backendUserId', backendUserId.trim());
    }
    if (cleanCode.isNotEmpty) {
      storage.write('myReferralCode', cleanCode);
      NotificationService.startListeningForReferrals(cleanCode);
      debugPrint('HomeController listening on real referral code: $cleanCode');
    }
    if ((backendUserId != null && backendUserId.trim().isNotEmpty) ||
        cleanCode.isNotEmpty) {
      unawaited(NotificationService.saveUserToken());
    }
  }

  void _removeHiddenCards() {
    final Set<String> hiddenIds = readHiddenCardIds();
    final Map<String, bool> localOverrides = readLocalHideOverrides();

    bool changedHiddenIds = false;
    final Set<String> seenIds = <String>{};

    balanceCards.removeWhere((card) {
      final String id = getCardId(card);
      if (id.isNotEmpty && !seenIds.add(id)) {
        return true;
      }
      final bool hide = shouldHideCard(
        card,
        localOverrides: localOverrides,
        hiddenIds: hiddenIds,
      );
      if (id.isNotEmpty) {
        if (!hide && hiddenIds.remove(id)) {
          changedHiddenIds = true;
        } else if (hide && hiddenIds.add(id)) {
          changedHiddenIds = true;
        }
      }
      return hide;
    });

    if (changedHiddenIds) {
      storage.write('hiddenCardIds', hiddenIds.toList());
    }
  }

  void _mergePendingVisibleCards() {
    final Map<String, bool> localOverrides = readLocalHideOverrides();
    final Set<String> hiddenIds = readHiddenCardIds();

    _pendingVisibleCardSnapshots.removeWhere((id, _) {
      if (_recentlyDeletedCardIds.contains(id)) return true;
      if (localOverrides[id] == true) return true;
      if (!localOverrides.containsKey(id) && hiddenIds.contains(id)) return true;
      return false;
    });

    for (final entry in _pendingVisibleCardSnapshots.entries) {
      final String id = entry.key;
      final int existingIdx =
      balanceCards.indexWhere((c) => getCardId(c) == id);
      if (existingIdx == -1) {
        final Map<String, dynamic> cardCopy =
        Map<String, dynamic>.from(entry.value);
        cardCopy['isHide'] = false;
        balanceCards.add(cardCopy);
      } else {
        final Map<String, dynamic> existing = balanceCards[existingIdx];
        if (entry.value['cardName'] != null) {
          existing['cardName'] = entry.value['cardName'];
          existing['title'] = entry.value['cardName'];
          existing['name'] = entry.value['cardName'];
        }
        existing['isHide'] = false;
      }
    }
  }

  void syncCardsOrderAndVisibility() {
    _mergePendingVisibleCards();
    _removeHiddenCards();
    sortCardsWithDefaultFirst();
    _applyRecentBalanceOverrides();
  }

  void _syncPageControllerSelection({int? preferredPageIndex}) {
    if (_isDisposed) return;

    if (balanceCards.isEmpty) {
      selectedCardIndex = 0;
      selectedCardId = '';
      transactions = [];
      todayIncome = 0;
      todayExpense = 0;
      isTransactionsLoading = false;
      return;
    }

    int targetIndex = -1;
    if (selectedCardId.isNotEmpty) {
      targetIndex =
          balanceCards.indexWhere((c) => getCardId(c) == selectedCardId);
    }
    if (targetIndex == -1) {
      final int base = preferredPageIndex ?? selectedCardIndex;
      targetIndex = base.clamp(0, balanceCards.length - 1);
    }

    selectedCardIndex = targetIndex;
    final Map<String, dynamic> currentCard = balanceCards[targetIndex];
    final String nextCardId = getCardId(currentCard);
    final bool cardChanged = nextCardId != selectedCardId;
    selectedCardId = nextCardId;
    totalBalance =
        parseAmount(currentCard['availableAmount'] ?? currentCard['amount']);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isDisposed ||
          !pageController.hasClients ||
          pageController.positions.length != 1) {
        return;
      }
      final int maxIdx = balanceCards.length - 1;
      final int safeTarget = targetIndex.clamp(0, maxIdx);
      final int currentPage =
      (pageController.page ?? safeTarget.toDouble()).round();
      if (currentPage != safeTarget) {
        pageController.jumpToPage(safeTarget);
      }
    });

    if (cardChanged && nextCardId.isNotEmpty) {
      if (cardTransactionsCache.containsKey(nextCardId)) {
        transactions = List<Map<String, dynamic>>.from(
          cardTransactionsCache[nextCardId] ?? [],
        );
        calculateTodayTotals();
        isTransactionsLoading = false;
      } else {
        isTransactionsLoading = true;
        transactions = [];
        todayIncome = 0;
        todayExpense = 0;
        fetchTodayTransactions(nextCardId);
      }
    }
  }

  void syncFromManageCards(
      List<Map<String, dynamic>> visibleCards, {
        Map<String, bool>? pendingHideOverrides,
        Set<String>? deletedCardIds,
        String? newlyUnhiddenCardId,
      }) {
    if (_isDisposed) return;

    if (deletedCardIds != null && deletedCardIds.isNotEmpty) {
      _recentlyDeletedCardIds.addAll(deletedCardIds);
      for (final id in deletedCardIds) {
        _pendingVisibleCardSnapshots.remove(id);
        cardTransactionsCache.remove(id);
      }
    }

    if (pendingHideOverrides != null) {
      pendingHideOverrides.forEach((id, isHidden) {
        if (isHidden) {
          _pendingVisibleCardSnapshots.remove(id);
        }
      });
    }

    final List<Map<String, dynamic>> normalized = [];
    for (final raw in visibleCards) {
      final Map<String, dynamic> card = Map<String, dynamic>.from(raw);
      final String id = getCardId(card);
      if (id.isNotEmpty && _recentlyDeletedCardIds.contains(id)) continue;

      final double amt = parseAmount(card['availableAmount'] ?? card['amount']);
      if (id.isNotEmpty) {
        card['id'] = id;
        card['cardId'] = id;
      }
      final String title =
      (card['cardName'] ?? card['title'] ?? card['name'] ?? 'My Card')
          .toString()
          .trim();
      card['cardName'] = title;
      card['title'] = title;
      card['name'] = title;
      card['availableAmount'] = amt;
      card['amount'] = amt;
      card['isHide'] = false;

      if (id.isNotEmpty &&
          (id == newlyUnhiddenCardId ||
              pendingHideOverrides?[id] == false)) {
        _pendingVisibleCardSnapshots[id] = Map<String, dynamic>.from(card);
      }
      normalized.add(card);
    }

    balanceCards = normalized;
    isCardsLoading = false;
    syncCardsOrderAndVisibility();
    _syncPageControllerSelection(preferredPageIndex: safeCurrentPage);
    update();
  }

  void notifyCardRenamedFromHome(String cardId, String newName) {
    final String id = cardId.trim();
    if (id.isEmpty) return;
    if (_pendingVisibleCardSnapshots.containsKey(id)) {
      _pendingVisibleCardSnapshots[id]!['cardName'] = newName;
      _pendingVisibleCardSnapshots[id]!['title'] = newName;
      _pendingVisibleCardSnapshots[id]!['name'] = newName;
    }
  }

  void markServerConfirmedHideState(String cardId, bool serverIsHidden) {
    final String id = cardId.trim();
    if (id.isEmpty) return;
    final Map<String, bool> overrides = readLocalHideOverrides();
    if (overrides.containsKey(id) && overrides[id] == serverIsHidden) {
      overrides.remove(id);
      storage.write('localCardHideOverrides', overrides);
      if (!serverIsHidden) {
        _pendingVisibleCardSnapshots.remove(id);
      }
    }
  }

  String firstName = '';
  String lastName = '';
  String userName = '';
  String userEmail = '';
  String dob = '';
  String gender = '';
  String avatarPath = 'assets/profile.png';
  String userImage = '';

  late PageController pageController;

  final GetStorage storage = GetStorage();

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

  String getCardId(Map<String, dynamic> card) {
    bool isValid(dynamic v) {
      if (v == null) return false;
      final s = v.toString().trim();
      return s.isNotEmpty && s != 'null' && s != '0' && s != '-1';
    }

    final candidates = [
      card['id'],
      card['cardId'],
      card['_id'],
      card['card_id'],
      card['sId'],
      card['CardId'],
      card['Id'],
      card['ID'],
    ];

    for (final val in candidates) {
      if (isValid(val)) return val.toString().trim();
    }

    final nestedMaps = [card['data'], card['card'], card['result']];
    for (final nested in nestedMaps) {
      if (nested is Map) {
        final nestedCandidates = [
          nested['id'],
          nested['cardId'],
          nested['_id'],
          nested['card_id'],
        ];
        for (final val in nestedCandidates) {
          if (isValid(val)) return val.toString().trim();
        }
      }
    }

    for (final entry in card.entries) {
      final key = entry.key.toLowerCase();
      if (key == 'id' ||
          key == '_id' ||
          key == 'cardid' ||
          key == 'card_id' ||
          key == 'sid') {
        if (isValid(entry.value)) {
          return entry.value.toString().trim();
        }
      }
    }

    return '';
  }

  static const String cardNamesKey = 'balance_card_names';
  final TextEditingController CardName = TextEditingController();
  final TextEditingController editCardNameController = TextEditingController();
  double totalIncome = 0.0;
  double totalExpense = 0.0;
  double openingBalance = 0.0;
  double totalBalance = 0.0;
  double todayExpense = 0;
  double todayIncome = 0;
  int nextCardId = 1;
  bool isDashboardLoading = false;
  final TextEditingController cardNameController = TextEditingController();
  String cardName = '';
  bool isLoading = false;
  bool isTransactionsLoading = false;
  int selectedCardIndex = 0;
  List<Map<String, dynamic>> balanceCards = [];
  List<Map<String, dynamic>> transactions = [];
  String selectedCardId = '';
  String transactionType = 'DEBIT';
  String dateOfTranaction = '';
  String transactionCategory = 'Food & Dining';
  String description = '';
  double amount = 0.0;
  Map<String, dynamic> transactionBody = {};
  bool isMoneyDialogOpen = false;
  Timer? _swipeDebounceTimer;

  List<Map<String, dynamic>> allTodayTransactions = [];
  double allTodayIncome = 0.0;
  double allTodayExpense = 0.0;

  final Map<String, List<Map<String, dynamic>>> cardTransactionsCache = {};

  void setCardBalanceFromApi(
      String cardId,
      double newBalance, {
        int? fallbackCardIndex,
      }) {
    if (_isDisposed) return;
    final String cleanId = cardId.trim();

    Map<String, dynamic>? targetCard;
    if (cleanId.isNotEmpty) {
      targetCard = findCard(cleanId);
    }
    if (targetCard == null &&
        fallbackCardIndex != null &&
        fallbackCardIndex >= 0 &&
        fallbackCardIndex < balanceCards.length) {
      targetCard = balanceCards[fallbackCardIndex];
    }

    if (targetCard != null) {
      targetCard['availableAmount'] = newBalance;
      targetCard['amount'] = newBalance;
      final String resolvedId = getCardId(targetCard);
      if (resolvedId.isNotEmpty) {
        _recentBalanceOverrides[resolvedId] = (
        balance: newBalance,
        updatedAt: DateTime.now(),
        );
      }
    }

    if (cleanId.isNotEmpty) {
      _recentBalanceOverrides[cleanId] = (
      balance: newBalance,
      updatedAt: DateTime.now(),
      );
    }

    if (cleanId.isEmpty || cleanId == selectedCardId) {
      totalBalance = newBalance;
    }
    saveCardBalances();
  }

  void _applyRecentBalanceOverrides() {
    if (_recentBalanceOverrides.isEmpty) return;
    final DateTime now = DateTime.now();
    _recentBalanceOverrides.removeWhere(
          (_, entry) => now.difference(entry.updatedAt).inSeconds > 10,
    );
    for (final card in balanceCards) {
      final String id = getCardId(card);
      final override = _recentBalanceOverrides[id];
      if (override != null) {
        card['availableAmount'] = override.balance;
        card['amount'] = override.balance;
      }
    }
  }

  Future<void> _loadInitialCards() async {
    isCardsLoading = true;
    update();
    try {
      await getCards(this, autoSelectFirstCard: true);
      if (_isDisposed) return;
      await getDashboardCards(this);
      if (_isDisposed) return;
      syncCardsOrderAndVisibility();
      _syncPageControllerSelection(preferredPageIndex: 0);
    } finally {
      isCardsLoading = false;
      update();
    }
  }

  Future<void> refreshCardsInBackground({int? preferredPageIndex}) async {
    if (_isDisposed) return;
    if (_isRefreshingCardsInBackground) {
      _queuedBackgroundRefresh = true;
      return;
    }
    _isRefreshingCardsInBackground = true;
    try {
      final int savedIndex = preferredPageIndex ?? safeCurrentPage;
      await getCards(this, autoSelectFirstCard: false);
      if (_isDisposed) return;

      syncCardsOrderAndVisibility();
      _syncPageControllerSelection(preferredPageIndex: savedIndex);
      update();
    } catch (e) {
      debugPrint('Background getCards error: $e');
    } finally {
      _isRefreshingCardsInBackground = false;
      if (!_isDisposed && _queuedBackgroundRefresh) {
        _queuedBackgroundRefresh = false;
        unawaited(refreshCardsInBackground(preferredPageIndex: safeCurrentPage));
      }
    }
  }

  void onCardChanged(int index) {
    if (_isDisposed) return;
    _swipeDebounceTimer?.cancel();
    selectedCardIndex = index;

    if (index < 0 || index >= balanceCards.length) {
      selectedCardId = '';
      transactions = [];
      todayIncome = 0;
      todayExpense = 0;
      isTransactionsLoading = false;
      update();
      return;
    }

    final card = balanceCards[index];
    final String cardId = getCardId(card);
    selectedCardId = cardId;
    totalBalance = parseAmount(card['availableAmount'] ?? card['amount']);

    if (cardId.isEmpty) {
      clearCurrentCardTransactions();
      return;
    }

    if (cardTransactionsCache.containsKey(cardId)) {
      transactions = List<Map<String, dynamic>>.from(
        cardTransactionsCache[cardId] ?? [],
      );
      calculateTodayTotals();
      isTransactionsLoading = false;
      update();
      return;
    }

    isTransactionsLoading = true;
    transactions = [];
    todayIncome = 0;
    todayExpense = 0;
    update();

    _swipeDebounceTimer = Timer(const Duration(milliseconds: 250), () {
      if (_isDisposed) return;
      fetchTodayTransactions(cardId);
    });
  }

  void onCardsLoaded() {
    if (_isDisposed) return;
    if (balanceCards.isNotEmpty) {
      final firstCardId = getCardId(balanceCards.first);
      if (firstCardId.isNotEmpty) {
        selectedCardId = firstCardId;
        debugPrint('auto-fetching today transactions for Card: $firstCardId');
        fetchTodayTransactions(firstCardId);
      }
    }
  }

  Future<bool> showDeleteTransactionDialog({
    BuildContext? context,
    dynamic item,
  }) async
  {
    final bool? result = await Get.dialog<bool>(
      Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        backgroundColor: Colors.white,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: ColorCode.redColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: ColorCode.redColor,
                  size: 30.sp,
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                'Delete Transaction',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: ColorCode.blacktextColor,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'Are you sure you want to delete this transaction?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: Colors.grey.shade600,
                ),
              ),
              SizedBox(height: 20.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                      ),
                      onPressed: () => Get.back(result: false),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ColorCode.redColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 10.h),
                        elevation: 0,
                      ),
                      onPressed: () => Get.back(result: true),
                      child: Text(
                        'Delete',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );

    return result ?? false;
  }

  void prefetchAllCardsTodayTransactions() {
    if (_isDisposed) return;
    for (final card in balanceCards) {
      final String cardId = getCardId(card);
      if (cardId.isNotEmpty) {
        getTodayTransactionsApi(this, cardId);
      }
    }
  }

  void loadTodayTransactionsFromApi({
    required String cardId,
    required Map<String, dynamic> response,
  })
  {
    if (_isDisposed) return;
    debugPrint('Parsing response for card: $cardId');
    bool hasServerTotals = false;

    List<Map<String, dynamic>> extractList(
        dynamic source, {
          String? fallbackType,
        }) {
      if (source is List) {
        return source.whereType<Map>().map((e) {
          final map = Map<String, dynamic>.from(e);
          if (fallbackType != null &&
              (map['type'] == null || map['type'].toString().trim().isEmpty) &&
              (map['transactionType'] == null ||
                  map['transactionType'].toString().trim().isEmpty)) {
            map['transactionType'] = fallbackType;
          }
          return map;
        }).toList();
      }
      return [];
    }

    final List<Map<String, dynamic>> parsedList = [];

    final Map<String, dynamic>? transactionMap = response['transaction'] is Map
        ? Map<String, dynamic>.from(response['transaction'] as Map)
        : (response['data'] is Map && response['data']['transaction'] is Map)
        ? Map<String, dynamic>.from(response['data']['transaction'] as Map)
        : null;

    final Map<String, dynamic>? dataMap = response['data'] is Map
        ? Map<String, dynamic>.from(response['data'] as Map)
        : null;

    if (transactionMap != null) {
      final dynamic txNode = transactionMap['transactions'];
      if (txNode is List) {
        parsedList.addAll(extractList(txNode));
      } else if (txNode is Map) {
        parsedList.addAll(
          extractList(
            txNode['credit'] ?? txNode['credits'] ?? txNode['income'],
            fallbackType: 'CREDIT',
          ),
        );
        parsedList.addAll(
          extractList(
            txNode['debit'] ??
                txNode['debits'] ??
                txNode['expense'] ??
                txNode['expenses'],
            fallbackType: 'DEBIT',
          ),
        );
      }

      parsedList.addAll(
        extractList(
          transactionMap['creditTransactions'] ??
              transactionMap['credits'] ??
              transactionMap['incomeTransactions'] ??
              transactionMap['income'],
          fallbackType: 'CREDIT',
        ),
      );
      parsedList.addAll(
        extractList(
          transactionMap['debitTransactions'] ??
              transactionMap['debits'] ??
              transactionMap['expenseTransactions'] ??
              transactionMap['expenses'] ??
              transactionMap['debit'],
          fallbackType: 'DEBIT',
        ),
      );

      final credit = transactionMap['total_credit_amount'];
      final debit = transactionMap['total_debit_amount'];
      if (credit != null || debit != null) {
        hasServerTotals = true;
        if (selectedCardId == cardId) {
          todayIncome = double.tryParse(credit?.toString() ?? '0') ?? 0.0;
          todayExpense = double.tryParse(debit?.toString() ?? '0') ?? 0.0;
        }
      }
    } else if (dataMap != null) {
      parsedList.addAll(
        extractList(dataMap['transactions'] ?? dataMap['history']),
      );
      parsedList.addAll(
        extractList(
          dataMap['creditTransactions'] ??
              dataMap['credits'] ??
              dataMap['credit'] ??
              dataMap['income'],
          fallbackType: 'CREDIT',
        ),
      );
      parsedList.addAll(
        extractList(
          dataMap['debitTransactions'] ??
              dataMap['debits'] ??
              dataMap['debit'] ??
              dataMap['expenses'] ??
              dataMap['expense'],
          fallbackType: 'DEBIT',
        ),
      );
    } else if (response['data'] is List) {
      parsedList.addAll(extractList(response['data']));
    } else {
      parsedList.addAll(
        extractList(response['transactions'] ?? response['body']),
      );
    }

    final dynamic rawTotalBalance = transactionMap?['available_Amount'] ??
        transactionMap?['totalBalance'] ??
        transactionMap?['total_balance'] ??
        transactionMap?['availableAmount'] ??
        transactionMap?['available_amount'] ??
        dataMap?['available_Amount'] ??
        dataMap?['totalBalance'] ??
        dataMap?['total_balance'] ??
        dataMap?['availableAmount'] ??
        dataMap?['available_amount'] ??
        response['available_Amount'] ??
        response['totalBalance'] ??
        response['total_balance'] ??
        response['availableAmount'];

    if (rawTotalBalance != null) {
      final double apiTotalBalance = parseAmount(rawTotalBalance);
      setCardBalanceFromApi(cardId, apiTotalBalance);
    }

    cardTransactionsCache[cardId] = parsedList;
    if (selectedCardId == cardId) {
      transactions = parsedList;
      if (!hasServerTotals) {
        calculateTodayTotals();
      }
      isTransactionsLoading = false;
      update();
    }
  }

  void clearCurrentCardTransactions() {
    transactions = [];
    todayIncome = 0;
    todayExpense = 0;
    isTransactionsLoading = false;
    update();
  }

  void fetchTodayTransactions(String cardId) {
    if (_isDisposed) return;
    getTodayTransactionsApi(this, cardId);
  }

  void clearTodayTransactions() {
    transactions.clear();
    todayIncome = 0;
    todayExpense = 0;
    update();
  }

  void prepareTransactionBody(int index) {
    if (index < 0 || index >= balanceCards.length) return;

    final Map<String, dynamic> card = balanceCards[index];
    selectedCardId = (card['cardId'] ?? card['id'] ?? '').toString();

    transactionBody = {
      'cardId': selectedCardId,
      'transactionType': transactionType,
      'dateOfTranaction': dateOfTranaction,
      'transactionCategory': transactionCategory,
      'description': description,
      'amount': amount,
    };
  }

  double parseAmount(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    final text =
    value.toString().replaceAll(RegExp(r'[₹$€£,\s]'), '').trim();
    return double.tryParse(text) ?? 0.0;
  }

  void sortCardsWithDefaultFirst() {
    balanceCards.sort((a, b) {
      bool isDef(Map<String, dynamic> c) {
        final dynamic raw = c['isDefault'] ??
            c['is_default'] ??
            c['default'] ??
            c['isDefaultCard'] ??
            c['is_default_card'];
        final String title = (c['cardName'] ?? c['title'] ?? c['name'] ?? '')
            .toString()
            .toLowerCase()
            .trim();
        final String type =
        (c['type'] ?? c['cardType'] ?? '').toString().toLowerCase().trim();

        return raw == true ||
            raw == 1 ||
            raw?.toString().toLowerCase() == 'true' ||
            raw?.toString() == '1' ||
            title == 'default card' ||
            title == 'default' ||
            type == 'default';
      }

      final bool aDef = isDef(a);
      final bool bDef = isDef(b);
      if (aDef && !bDef) return -1;
      if (!aDef && bDef) return 1;
      return 0;
    });
  }

  void calculateTodayTotals() {
    todayExpense = 0.0;
    todayIncome = 0.0;

    for (final item in transactions) {
      final double amount = parseAmount(item['amount']);
      final String type = (item['type'] ?? item['transactionType'] ?? '')
          .toString()
          .toLowerCase()
          .trim();

      if (type == 'income' || type == 'credit') {
        todayIncome += amount;
      } else if (type == 'expense' || type == 'debit') {
        todayExpense += amount;
      }
    }
  }

  void loadUserProfile() {
    final String loginType =
    (storage.read('loginType')?.toString() ?? '').toLowerCase();

    firstName = storage.read('firstName')?.toString() ?? '';
    lastName = storage.read('lastName')?.toString() ?? '';
    userEmail = storage.read('userEmail')?.toString() ?? '';

    final String savedPhoto = (storage.read('googlePhoto') ??
        storage.read('photoURL') ??
        storage.read('photoUrl') ??
        '')
        .toString()
        .trim();

    if (loginType == 'google') {
      userName = storage.read('googleName')?.toString() ?? '';
      avatarPath = savedPhoto.isNotEmpty ? savedPhoto : 'assets/profile.png';
      userImage = avatarPath;

      if (userName.trim().isEmpty) {
        userName = '$firstName $lastName'.trim();
      }
    } else {
      userName = storage.read('fullName')?.toString() ?? '';
      if (userName.trim().isEmpty) {
        userName = '$firstName $lastName'.trim();
      }
      avatarPath = savedPhoto.isNotEmpty
          ? savedPhoto
          : (storage.read('avatarPath')?.toString() ?? 'assets/profile.png');
      userImage = avatarPath;
    }

    update();
  }

  Map<String, dynamic>? findCard(String cardId) {
    final String searchId = cardId.trim();
    for (final card in balanceCards) {
      if (getCardId(card) == searchId) {
        return card;
      }
    }
    return null;
  }

  void addIncome(double amount) {
    totalIncome += amount;
    update();
  }

  void addExpense(double amount) {
    totalExpense += amount;
    update();
  }

  void openMoneyBottomSheet(int index) {
    if (index < 0 || index >= balanceCards.length) return;
    final card = balanceCards[index];
    if (card['type'] != 'custom') return;
    if (isMoneyDialogOpen) return;

    isMoneyDialogOpen = true;
    try {
      Get.dialog<void>(
        Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Container(
            decoration: BoxDecoration(
              color: ColorCode.backgroundColor,
              borderRadius: BorderRadius.circular(28.r),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.10),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 25,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: MoneyBottomSheet(
              initialAmount: parseAmount(card['amount']),
              onSave: (amount) {
                final double limit = double.tryParse(
                  GetStorage().read('cardPriceLimit')?.toString() ?? '',
                ) ??
                    50000.0;
                final double enteredAmount = parseAmount(amount);
                if (enteredAmount > limit) {
                  _showToast(
                    'Amount cannot exceed ${limit.toStringAsFixed(0)}',
                  );
                  return;
                }
                card['amount'] = enteredAmount;
                update();
                Get.back();
              },
            ),
          ),
        ),
        barrierDismissible: true,
        barrierColor: Colors.black.withValues(alpha: 0.65),
      ).whenComplete(() {
        isMoneyDialogOpen = false;
      });
    } catch (e) {
      isMoneyDialogOpen = false;
      debugPrint('Error opening money dialog: $e');
    }
  }

  void addTransaction(Map<String, dynamic> transaction) {
    if (_isDisposed) return;
    final savedTransaction = Map<String, dynamic>.from(transaction);

    final type = (savedTransaction['type'] ??
        savedTransaction['transactionType'] ??
        '')
        .toString()
        .toUpperCase();

    final amount = parseAmount(savedTransaction['amount']);
    final cardId = (savedTransaction['cardId'] ?? '').toString().trim();

    if (cardId.isEmpty) return;

    final card = findCard(cardId);
    if (card == null) return;

    final currentBalance = parseAmount(card['availableAmount'] ?? card['amount']);

    if (type == 'CREDIT' || type == 'INCOME') {
      final double updated = currentBalance + amount;
      setCardBalanceFromApi(cardId, updated);
      final incomeList = List<Map<String, dynamic>>.from(card['income'] ?? []);
      incomeList.add(savedTransaction);
      card['income'] = incomeList;
    } else if (type == 'DEBIT' || type == 'EXPENSE') {
      final double updated = currentBalance - amount;
      setCardBalanceFromApi(cardId, updated);
      final expenseList =
      List<Map<String, dynamic>>.from(card['expense'] ?? []);
      expenseList.add(savedTransaction);
      card['expense'] = expenseList;
    }

    transactions.insert(0, savedTransaction);
    allTodayTransactions.insert(0, savedTransaction);
    cardTransactionsCache[cardId] =
    List<Map<String, dynamic>>.from(transactions);
    calculateTodayTotals();
    saveCardBalances();
    update();
    getTodayTransactionsApi(this, cardId);
  }

  List<Map<String, dynamic>> getIncome(String cardId) {
    final card = findCard(cardId);
    if (card == null) return [];
    return List<Map<String, dynamic>>.from(card['income'] ?? []);
  }

  List<Map<String, dynamic>> getExpenses(String cardId) {
    final card = findCard(cardId);
    if (card == null) return [];
    return List<Map<String, dynamic>>.from(card['expense'] ?? []);
  }

  void loadTransactionsFromApi(List<Map<String, dynamic>> apiTransactions) {
    transactions
      ..clear()
      ..addAll(apiTransactions);

    allTodayTransactions = List<Map<String, dynamic>>.from(apiTransactions);
    calculateTodayTotals();
    allTodayIncome = todayIncome;
    allTodayExpense = todayExpense;

    cardTransactionsCache['all'] = allTodayTransactions;
    update();
  }

  void saveCardNames() {
    final names = balanceCards
        .where((card) => card['type'] == 'custom')
        .map((card) => card['title'].toString())
        .toList();
    storage.write(cardNamesKey, names);
  }

  void loadCardNames() {
    storage.remove(cardNamesKey);
    balanceCards.removeWhere((card) => card['type'] == 'custom');
    update();
  }

  void openUpdateCardDialog({
    required int index,
    String? cardId,
    required Map<String, dynamic> card,
  }) {
    Map<String, dynamic>? targetCard;
    if (cardId != null && cardId.isNotEmpty) {
      targetCard = findCard(cardId);
    }
    if (targetCard == null && index >= 0 && index < balanceCards.length) {
      targetCard = balanceCards[index];
    }
    if (targetCard == null) return;

    final String resolvedCardId = (cardId != null && cardId.isNotEmpty)
        ? cardId
        : getCardId(targetCard);
    final String currentCardName = (targetCard['cardName'] ??
        targetCard['title'] ??
        targetCard['name'] ??
        '')
        .toString()
        .trim();
    if (resolvedCardId.isEmpty) {
      _showToast('This card cannot be renamed because it has no API card ID.');
      return;
    }

    editCardNameController.text = currentCardName;

    Get.dialog(
      Dialog(
        backgroundColor: ColorCode.fieldColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Rename Card',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: editCardNameController,
                  autofocus: true,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Card Name',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Get.back(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          final String newName =
                          editCardNameController.text.trim();

                          if (newName.isEmpty) {
                            _showToast('Please enter a card name.');
                            return;
                          }
                          if (newName == currentCardName) {
                            Get.back();
                            return;
                          }

                          Get.back();

                          final bool success = await updateCardApi(
                            this,
                            resolvedCardId,
                            newName,
                          );
                          if (_isDisposed) return;

                          if (success) {
                            targetCard!['cardName'] = newName;
                            targetCard['title'] = newName;
                            targetCard['name'] = newName;
                            notifyCardRenamedFromHome(resolvedCardId, newName);
                            update();
                            _showToast('Card name updated successfully.');
                          } else {
                            _showToast('Failed to update card name.');
                          }
                        },
                        child: const Text('Update'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }

  String getGreeting() {
    int hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return "good morning";
    if (hour >= 12 && hour < 16) return "good afternoon";
    if (hour >= 16 && hour < 19) return "good evening";
    return "good night";
  }

  static const String savedCardBalancesKey = 'saved_card_balances';

  void saveCardBalances() {
    final Map<String, double> savedBalances = {};
    for (final card in balanceCards) {
      final String cardId = getCardId(card);
      if (cardId.isNotEmpty) {
        savedBalances[cardId] =
            parseAmount(card['availableAmount'] ?? card['amount']);
      }
    }
    storage.write(savedCardBalancesKey, savedBalances);
  }

  void restoreCardBalances() {
    final dynamic savedData = storage.read(savedCardBalancesKey);
    if (savedData is! Map) return;
    for (final card in balanceCards) {
      final String cardId = getCardId(card);
      if (cardId.isNotEmpty && savedData.containsKey(cardId)) {
        final double val = parseAmount(savedData[cardId]);
        card['availableAmount'] ??= val;
        card['amount'] ??= val;
      }
    }
    update();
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
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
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
                      onTap: () => Get.back(),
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

  Future<void> refreshAllData() async {
    if (_isDisposed) return;
    if (_isRefreshingAllData) {
      _queuedRefreshAllData = true;
      return;
    }
    _isRefreshingAllData = true;
    try {
      _swipeDebounceTimer?.cancel();

      final int activeIndex = safeCurrentPage;
      final String activeCardId = selectedCardId;
      cardTransactionsCache.clear();

      await getCards(this, autoSelectFirstCard: false);
      if (_isDisposed) return;
      await getDashboardCards(this);
      if (_isDisposed) return;

      syncCardsOrderAndVisibility();

      if (balanceCards.isNotEmpty) {
        int targetIndex = activeIndex;
        if (activeCardId.isNotEmpty) {
          final int foundIndex =
          balanceCards.indexWhere((c) => getCardId(c) == activeCardId);
          if (foundIndex != -1) {
            targetIndex = foundIndex;
          }
        }
        targetIndex = targetIndex.clamp(0, balanceCards.length - 1);

        selectedCardIndex = targetIndex;
        final currentCard = balanceCards[targetIndex];
        final String currentCardId = getCardId(currentCard);
        selectedCardId = currentCardId;
        totalBalance =
            parseAmount(currentCard['availableAmount'] ?? currentCard['amount']);

        if (!_isDisposed &&
            pageController.hasClients &&
            pageController.positions.length == 1) {
          final int currentPage = safeCurrentPage;
          if (currentPage != targetIndex) {
            pageController.jumpToPage(targetIndex);
          }
        }

        if (currentCardId.isNotEmpty) {
          await getTodayTransactionsApi(this, currentCardId);
          if (_isDisposed) return;
        }
      } else {
        selectedCardIndex = 0;
        selectedCardId = '';
        transactions = [];
        todayIncome = 0;
        todayExpense = 0;
      }

      update();
    } catch (e) {
      debugPrint("Error in refreshAllData: $e");
    } finally {
      isCardsLoading = false;
      _isRefreshingAllData = false;
      if (!_isDisposed && _queuedRefreshAllData) {
        _queuedRefreshAllData = false;
        unawaited(refreshAllData());
      }
    }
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
    _uriSub?.cancel();
    _swipeDebounceTimer?.cancel();
    _disposePageControllerWhenDetached();
    CardName.dispose();
    editCardNameController.dispose();
    cardNameController.dispose();
    super.onClose();
  }
}
