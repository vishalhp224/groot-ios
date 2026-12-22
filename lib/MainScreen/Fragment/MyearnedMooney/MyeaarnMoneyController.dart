import 'package:get/get.dart';
import 'package:groot/MainScreen/Fragment/MyearnedMooney/Api/totalBalanceAPi.dart';
import 'package:groot/Model/ReferralModel.dart';

class MyEarnMoneyController extends GetxController {
  bool isLoading = false;
  bool _isDisposed = false;
  String errorMessage = '';
  bool isLoadingData = false;
  int totalBalance = 0;
  String currencySymbol = '';
  int totalReferred = 0;
  int totalReferredUsers = 0;
  int completedReferredUsers = 0;
  int myRewardPoints = 0;


  ReferralResponseModel? referralResponse;
  List<ReferredUserModel> referredUsers = [];

  @override
  void onInit() {
    super.onInit();
    fetchReferredUsers();
  }

  @override
  void onClose() {
    _isDisposed = true;
    super.onClose();
  }

  @override
  void update([List<Object>? ids, bool condition = true]) {
    if (_isDisposed) return;
    super.update(ids, condition);
  }

  Future<void> fetchReferredUsers() async {
    await getReferralUsers(this);
  }

  void onWithdrawTap() {}
}