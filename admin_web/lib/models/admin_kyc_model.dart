class AdminKycModel {
  final String id;
  final String userId;
  final String documentType;
  final String documentNumber;
  final String idFrontUrl;
  final String selfieUrl;
  final String status;
  final String? rejectionReason;
  final String userFullName;
  final String userPhone;
  final String userCity;
  final String userBirthDate;
  final DateTime createdAt;

  AdminKycModel({
    required this.id,
    required this.userId,
    required this.documentType,
    required this.documentNumber,
    required this.idFrontUrl,
    required this.selfieUrl,
    required this.status,
    this.rejectionReason,
    required this.userFullName,
    required this.userPhone,
    required this.userCity,
    required this.userBirthDate,
    required this.createdAt,
  });

  factory AdminKycModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>? ?? {};
    return AdminKycModel(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      documentType: json['documentType']?.toString() ?? '',
      documentNumber: json['documentNumber']?.toString() ?? '',
      idFrontUrl: json['idFrontUrl']?.toString() ?? '',
      selfieUrl: json['selfieUrl']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      rejectionReason: json['rejectionReason']?.toString(),
      userFullName: user['fullName']?.toString() ?? '',
      userPhone: user['phone']?.toString() ?? '',
      userCity: user['city']?.toString() ?? '',
      userBirthDate: user['birthDate']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}