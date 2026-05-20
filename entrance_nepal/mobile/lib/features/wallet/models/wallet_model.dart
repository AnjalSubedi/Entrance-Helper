class CreditGrant {
  final String id;
  final int credits;
  final String examType;
  final DateTime expiresAt;

  CreditGrant({
    required this.id,
    required this.credits,
    required this.examType,
    required this.expiresAt,
  });

  factory CreditGrant.fromJson(Map<String, dynamic> json) {
    return CreditGrant(
      id: json['id'] as String,
      credits: json['credits'] as int,
      examType: json['exam_type'] as String,
      expiresAt: DateTime.parse(json['expires_at'] as String),
    );
  }
}

class WalletModel {
  final int ioeCredits;
  final int kuCredits;
  final int comboCredits;
  final List<CreditGrant> grants;

  WalletModel({
    required this.ioeCredits,
    required this.kuCredits,
    required this.comboCredits,
    required this.grants,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    var list = json['grants'] as List? ?? [];
    List<CreditGrant> grantList = list.map((i) => CreditGrant.fromJson(i)).toList();

    return WalletModel(
      ioeCredits: json['ioeCredits'] as int? ?? 0,
      kuCredits: json['kuCredits'] as int? ?? 0,
      comboCredits: json['comboCredits'] as int? ?? 0,
      grants: grantList,
    );
  }
}
