class WalletModel {
  final String id;
  final double balance;
  final double lockedBalance;
  final double totalWon;
  final double totalWagered;

  WalletModel({
    required this.id,
    required this.balance,
    required this.lockedBalance,
    required this.totalWon,
    required this.totalWagered,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id']?.toString() ?? '',
      balance: double.tryParse(json['balance']?.toString() ?? '0') ?? 0.0,
      lockedBalance: double.tryParse(json['lockedBalance']?.toString() ?? '0') ?? 0.0,
      totalWon: double.tryParse(json['totalWon']?.toString() ?? '0') ?? 0.0,
      totalWagered: double.tryParse(json['totalWagered']?.toString() ?? '0') ?? 0.0,
    );
  }
}

class UserModel {
  final String id;
  final String phone;
  final String fullName;
  final bool emailVerified;
  final int level;
  final int xp;
  final int wins;
  final int losses;
  final String username;
  final String city;
  final String birthDate;
  final String? avatarUrl;
  final String role;
  final String kycStatus;
  final String boardTheme;
  final String appTheme;
  final String referralCode;
  final WalletModel? wallet;

  UserModel({
    required this.id,
    required this.phone,
    required this.fullName,
    this.emailVerified = false,
    this.level = 0,
    this.xp = 0,
    this.wins = 0,
    this.losses = 0,
    required this.username,
    required this.city,
    required this.birthDate,
    this.avatarUrl,
    required this.role,
    required this.kycStatus,
    required this.boardTheme,
    required this.appTheme,
    required this.referralCode,
    this.wallet,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      emailVerified: json['emailVerified'] == true,
      level: (json['level'] as num?)?.toInt() ?? 0,
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      losses: (json['losses'] as num?)?.toInt() ?? 0,
      username: json['username']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      birthDate: json['birthDate']?.toString() ?? '',
      avatarUrl: json['avatarUrl']?.toString(),
      role: json['role']?.toString() ?? 'PLAYER',
      kycStatus: json['kycStatus']?.toString() ?? 'NOT_SUBMITTED',
      boardTheme: json['boardTheme']?.toString() ?? 'royal_blue',
      appTheme: json['appTheme']?.toString() ?? 'dark_gold',
      referralCode: json['referralCode']?.toString() ?? '',
      wallet: json['wallet'] != null ? WalletModel.fromJson(json['wallet']) : null,
    );
  }
}