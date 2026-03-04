class Note {
  final String id;
  final String title;
  final String content;
  final DateTime? reminder;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? imageUrl;
  final String? summary;
  final List<String>? sharedWith;
  final bool isPrivate;
  final String? calendarEventId;
  final String? userId; // Añadimos userId

  Note({
    required this.id,
    required this.title,
    required this.content,
    this.reminder,
    required this.createdAt,
    this.updatedAt,
    this.imageUrl,
    this.summary,
    this.sharedWith,
    this.isPrivate = false,
    this.calendarEventId,
    this.userId, // Nuevo campo
  });

  // Convertir a Map para Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'reminder': reminder,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? DateTime.now(),
      'imageUrl': imageUrl,
      'summary': summary,
      'sharedWith': sharedWith ?? [],
      'isPrivate': isPrivate,
      'calendarEventId': calendarEventId,
      if (userId != null) 'userId': userId, // Incluir si existe
    };
  }

  // Crear desde Map de Firestore
  factory Note.fromMap(String id, Map<String, dynamic> map) {
    return Note(
      id: id,
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      reminder: (map['reminder'] as Timestamp?)?.toDate(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
      imageUrl: map['imageUrl'],
      summary: map['summary'],
      sharedWith: List<String>.from(map['sharedWith'] ?? []),
      isPrivate: map['isPrivate'] ?? false,
      calendarEventId: map['calendarEventId'],
      userId: map['userId'], // Leer userId
    );
  }
}