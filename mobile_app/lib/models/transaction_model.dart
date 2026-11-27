class PaymentAccountModel {
  final String method;
  final String accountName;
  final String accountPhone;

  PaymentAccountModel({
    required this.method,
    required this.accountName,
    required this.accountPhone,
  });

  factory PaymentAccountModel.fromJson(Map<String, dynamic> json) {
    return PaymentAccountModel(
      method: json['method']?.toString() ?? '',
      accountName: json['accountName']?.toString() ?? '',
      accountPhone: json['accountPhone']?.toString() ?? '',
    );
  }
}

class TransactionModel {
  final String id;
  final String type;
  final String method;
  final double amount;
  final String status;
  final String? externalRef;
  final String? targetPhone;
  final String? adminNote;
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    required this.type,
    required this.method,
    required this.amount,
    required this.status,
    this.externalRef,
    this.targetPhone,
    this.adminNote,
    required this.createdAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      method: json['method']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '0') ?? 0.0,
      status: json['status']?.toString() ?? 'PENDING',
      externalRef: json['externalRef']?.toString(),
      targetPhone: json['targetPhone']?.toString(),
      adminNote: json['adminNote']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}