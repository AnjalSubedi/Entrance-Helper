class TestModel {
  final String id;
  final String title;
  final String examType;
  final int durationMinutes;
  final bool isFree;
  final bool isMock;
  final int questionCount;

  TestModel({
    required this.id,
    required this.title,
    required this.examType,
    required this.durationMinutes,
    required this.isFree,
    required this.isMock,
    required this.questionCount,
  });

  factory TestModel.fromJson(Map<String, dynamic> json) {
    return TestModel(
      id: json['id'] as String,
      title: json['title'] as String,
      examType: json['examType'] as String,
      durationMinutes: json['durationMinutes'] as int,
      isFree: json['isFree'] as bool,
      isMock: json['isMock'] as bool,
      questionCount: json['questionCount'] as int? ?? 0,
    );
  }
}

class QuestionModel {
  final String id;
  final String subject;
  final String chapter;
  final String difficulty;
  final int? year;
  final String questionText;
  final String optionA;
  final String optionB;
  final String optionC;
  final String optionD;
  final int? correctAnswer; // Nullable to protect pre-submission leakage

  QuestionModel({
    required this.id,
    required this.subject,
    required this.chapter,
    required this.difficulty,
    this.year,
    required this.questionText,
    required this.optionA,
    required this.optionB,
    required this.optionC,
    required this.optionD,
    this.correctAnswer,
  });

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    return QuestionModel(
      id: json['id'] as String,
      subject: json['subject'] as String,
      chapter: json['chapter'] as String,
      difficulty: json['difficulty'] as String,
      year: json['year'] as int?,
      questionText: json['questionText'] as String,
      optionA: json['optionA'] as String,
      optionB: json['optionB'] as String,
      optionC: json['optionC'] as String,
      optionD: json['optionD'] as String,
      correctAnswer: json['correctAnswer'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subject': subject,
      'chapter': chapter,
      'difficulty': difficulty,
      'year': year,
      'questionText': questionText,
      'optionA': optionA,
      'optionB': optionB,
      'optionC': optionC,
      'optionD': optionD,
      if (correctAnswer != null) 'correctAnswer': correctAnswer,
    };
  }
}
