class MaterialModel {
  final String id;
  final String title;
  final String courseName;
  final String fileType;
  final String fileUrl;
  final String uploadedBy;

  const MaterialModel({
    required this.id,
    required this.title,
    required this.courseName,
    required this.fileType,
    required this.fileUrl,
    required this.uploadedBy,
  });

  factory MaterialModel.fromMap(Map<String, dynamic> map, {String? documentId}) {
    return MaterialModel(
      id: documentId ?? map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      courseName: map['courseName']?.toString() ?? '',
      fileType: map['fileType']?.toString() ?? '',
      fileUrl: map['fileUrl']?.toString() ?? '',
      uploadedBy: map['uploadedBy']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'courseName': courseName,
      'fileType': fileType,
      'fileUrl': fileUrl,
      'uploadedBy': uploadedBy,
    };
  }
}
