class AdminUserModel {
  final String id;
  final String phone;
  final String fullName;
  final String username;
  final String city;
  final String kycStatus;
  final bool isActive;
  final double balance;
  final double totalWon;

  AdminUserModel({
    required this.id,
    required this.phone,
    required this.fullName,
    required this.username,
    required this.city,
    required this.kycStatus,
    required this.isActive,
    required this.balance,
    required this.totalWon,
  });

  factory AdminUserModel.fromJson(Map<String, dynamic> json) {
    final wallet = json['wallet'] as Map<String, dynamic>? ?? {};
    return AdminUserModel(
      id: json['id']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      kycStatus: json['kycStatus']?.toString() ?? 'NOT_SUBMITTED',
      isActive: json['isActive'] as bool? ?? true,
      balance: double.tryParse(wallet['balance']?.toString() ?? '0') ?? 0,
      totalWon: double.tryParse(wallet['totalWon']?.toString() ?? '0') ?? 0,
    );
  }
}