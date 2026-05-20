class ResourceModel {
  final String id;
  final String title;
  final String subject;
  final String examType;
  final int? year;
  final String type; // PDF | NOTE | PAST_PAPER
  final String storageUrl;
  final int? fileSize;

  ResourceModel({
    required this.id,
    required this.title,
    required this.subject,
    required this.examType,
    this.year,
    required this.type,
    required this.storageUrl,
    this.fileSize,
  });

  factory ResourceModel.fromJson(Map<String, dynamic> json) {
    return ResourceModel(
      id: json['id'] as String,
      title: json['title'] as String,
      subject: json['subject'] as String? ?? 'General',
      examType: json['exam_type'] as String? ?? 'ALL',
      year: json['year'] as int?,
      type: json['type'] as String? ?? 'PDF',
      storageUrl: json['storage_url'] as String? ?? '',
      fileSize: json['file_size'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subject': subject,
      'exam_type': examType,
      'year': year,
      'type': type,
      'storage_url': storageUrl,
      'file_size': fileSize,
    };
  }
}
