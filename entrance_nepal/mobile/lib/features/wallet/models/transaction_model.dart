class TransactionModel {
  final String id;
  final int amount;
  final String? esewaRefId;
  final String bundleType;
  final String status;
  final String transactionUuid;
  final DateTime createdAt;

  TransactionModel({
    required this.id,
    required this.amount,
    this.esewaRefId,
    required this.bundleType,
    required this.status,
    required this.transactionUuid,
    required this.createdAt,
  });

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'] as String,
      amount: json['amount'] as int,
      esewaRefId: json['esewa_ref_id'] as String?,
      bundleType: json['bundle_type'] as String,
      status: json['status'] as String,
      transactionUuid: json['transaction_uuid'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
