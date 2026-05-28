class UserModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String? profilePhoto;
  final double walletBalance;
  final String referralCode;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    this.profilePhoto,
    this.walletBalance = 0.0,
    required this.referralCode,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
        id: map['id'] ?? '',
        name: map['name'] ?? '',
        phone: map['phone'] ?? '',
        email: map['email'] ?? '',
        profilePhoto: map['profile_photo'],
        walletBalance: (map['wallet_balance'] ?? 0).toDouble(),
        referralCode: map['referral_code'] ?? '',
        createdAt: map['created_at'] != null
            ? DateTime.tryParse(map['created_at']) ?? DateTime.now()
            : DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'email': email,
        'profile_photo': profilePhoto,
        'wallet_balance': walletBalance,
        'referral_code': referralCode,
        'created_at': createdAt.toIso8601String(),
      };
}
