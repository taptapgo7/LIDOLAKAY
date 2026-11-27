class AdminStatsModel {
  final int totalUsers;
  final int activeMatches;
  final int pendingDeposits;
  final int pendingWithdrawals;
  final int pendingKycs;
  final int completedMatchesCount;
  final double totalPlatformRevenue;
  final double totalVolumeWagered;
  final double totalDeposits;
  final double totalWithdrawals;

  AdminStatsModel({
    required this.totalUsers,
    required this.activeMatches,
    required this.pendingDeposits,
    required this.pendingWithdrawals,
    required this.pendingKycs,
    required this.completedMatchesCount,
    required this.totalPlatformRevenue,
    required this.totalVolumeWagered,
    required this.totalDeposits,
    required this.totalWithdrawals,
  });

  factory AdminStatsModel.fromJson(Map<String, dynamic> json) {
    return AdminStatsModel(
      totalUsers: json['totalUsers'] as int? ?? 0,
      activeMatches: json['activeMatches'] as int? ?? 0,
      pendingDeposits: json['pendingDeposits'] as int? ?? 0,
      pendingWithdrawals: json['pendingWithdrawals'] as int? ?? 0,
      pendingKycs: json['pendingKycs'] as int? ?? 0,
      completedMatchesCount: json['completedMatchesCount'] as int? ?? 0,
      totalPlatformRevenue: double.tryParse(json['totalPlatformRevenue']?.toString() ?? '0') ?? 0,
      totalVolumeWagered: double.tryParse(json['totalVolumeWagered']?.toString() ?? '0') ?? 0,
      totalDeposits: double.tryParse(json['totalDeposits']?.toString() ?? '0') ?? 0,
      totalWithdrawals: double.tryParse(json['totalWithdrawals']?.toString() ?? '0') ?? 0,
    );
  }
}