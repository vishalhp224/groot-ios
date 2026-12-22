class ReferralResponseModel {
  final int statusCode;
  final String message;
  final ReferralDataModel? data;

  ReferralResponseModel({
    required this.statusCode,
    required this.message,
    this.data,
  });

  factory ReferralResponseModel.fromJson(Map<String, dynamic> json) {
    return ReferralResponseModel(
      statusCode: int.tryParse('${json['statusCode'] ?? 0}') ?? 0,
      message: (json['message'] ?? '').toString(),
      data: json['data'] is Map
          ? ReferralDataModel.fromJson(Map<String, dynamic>.from(json['data']))
          : null,
    );
  }
}

class ReferralDataModel {
  final int totalReferred;
  final int myRewardPoints;
  final List<ReferredUserModel> referredUsers;

  ReferralDataModel({
    required this.totalReferred,
    required this.myRewardPoints,
    required this.referredUsers,
  });

  factory ReferralDataModel.fromJson(Map<String, dynamic> json) {
    final rawList = json['referredUsers'] is List ? json['referredUsers'] as List : [];
    return ReferralDataModel(
      totalReferred: int.tryParse('${json['totalReferred'] ?? 0}') ?? 0,
      myRewardPoints: int.tryParse('${json['myRewardPoints'] ?? 0}') ?? 0,
      referredUsers: rawList
          .whereType()
          .map((e) => ReferredUserModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class ReferredUserModel {
  final String id;
  final String status;
  final String rewardedAt;
  final String email;
  final String name;
  final int rewardPoints;

  ReferredUserModel({
    required this.id,
    required this.status,
    required this.rewardedAt,
    required this.email,
    required this.name,
    required this.rewardPoints,
  });

  factory ReferredUserModel.fromJson(Map<String, dynamic> json) {
    final receiver = json['receiver'] is Map
        ? Map<String, dynamic>.from(json['receiver'])
        : <String, dynamic>{};

    return ReferredUserModel(
      id: (json['id'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      rewardedAt: (json['rewardedAt'] ?? '').toString(),
      email: (receiver['email'] ?? json['email'] ?? '').toString(),
      name: (receiver['name'] ?? receiver['fullName'] ?? json['name'] ?? '').toString(),
      rewardPoints:
      int.tryParse('${receiver['rewardPoints'] ?? json['rewardPoints'] ?? 0}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'status': status,
    'rewardedAt': rewardedAt,
    'email': email,
    'name': name,
    'rewardPoints': rewardPoints,
  };
}