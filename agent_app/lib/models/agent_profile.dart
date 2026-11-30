class AgentProfile {
  final String docId;
  final String name;
  final String code;
  final String username;
  final String tier;
  final String status;
  final double appBalance;
  final double cashBoxBalance;

  const AgentProfile({
    required this.docId,
    required this.name,
    required this.code,
    required this.username,
    required this.tier,
    required this.status,
    required this.appBalance,
    required this.cashBoxBalance,
  });

  String get tierLabel {
    switch (tier.toUpperCase()) {
      case 'BRONZE':
        return 'Bwonz';
      case 'SILVER':
        return 'Silver';
      case 'GOLD':
        return 'Gold';
      case 'PLATINUM':
        return 'Platinum';
      default:
        return tier.toUpperCase();
    }
  }

  factory AgentProfile.fromFirestore(String docId, Map<String, dynamic> data, {String? fallbackTier, String? fallbackName, String? fallbackCode}) {
    final rawTier = (data['tier'] ?? fallbackTier ?? 'BRONZE').toString().trim().toUpperCase();
    final resolvedTier = rawTier.isEmpty ? 'BRONZE' : rawTier;
    final appBal = ((data['appBalance'] as num?) ?? _defaultAppBal(resolvedTier)).toDouble();
    final cashBal = ((data['cashBoxBalance'] as num?) ?? _defaultCashBal(resolvedTier)).toDouble();
    return AgentProfile(
      docId: docId,
      name: (data['name'] ?? fallbackName ?? 'Ajan').toString().trim(),
      code: (data['code'] ?? fallbackCode ?? '').toString().trim().toUpperCase(),
      username: (data['username'] ?? '').toString().trim().toLowerCase(),
      tier: resolvedTier,
      status: (data['status'] ?? 'APWOUVE').toString().trim().toUpperCase(),
      appBalance: appBal,
      cashBoxBalance: cashBal,
    );
  }

  static double _defaultAppBal(String tier) {
    switch (tier) {
      case 'SILVER':
        return 60000;
      case 'GOLD':
        return 125000;
      case 'PLATINUM':
        return 250000;
      default:
        return 25000;
    }
  }

  static double _defaultCashBal(String tier) {
    switch (tier) {
      case 'SILVER':
        return 60000;
      case 'GOLD':
        return 125000;
      case 'PLATINUM':
        return 250000;
      default:
        return 25000;
    }
  }
}