class AdminTransactionModel {
  final String id;
  final String type;
  final String method;
  final double amount;
  final String status;
  final String? externalRef;
  final String? targetPhone;
  final String? proofImageUrl;
  final String? adminNote;
  final String userFullName;
  final String userUsername;
  final String userPhone;
  final DateTime createdAt;

  AdminTransactionModel({
    required this.id,
    required this.type,
    required this.method,
    required this.amount,
    required this.status,
    this.externalRef,
    this.targetPhone,
    this.proofImageUrl,
    this.adminNote,
    required this.userFullName,
    required this.userUsername,
    required this.userPhone,
    required this.createdAt,
  });

  factory AdminTransactionModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? {};
    return AdminTransactionModel(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      method: json['method']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      status: json['status']?.toString() ?? 'PENDING',
      externalRef: json['externalRef']?.toString(),
      targetPhone: json['targetPhone']?.toString(),
      proofImageUrl: json['proofImageUrl']?.toString(),
      adminNote: json['adminNote']?.toString(),
      userFullName: user['fullName']?.toString() ?? '',
      userUsername: user['username']?.toString() ?? '',
      userPhone: user['phone']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}