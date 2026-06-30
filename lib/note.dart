class Note {
  final int? id;
  final String note;

  Note({this.id, required this.note});

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'] is int ? map['id'] as int : int.tryParse(map['id']?.toString() ?? ''),
      note: map['note'] as String? ?? map['text'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'note': note,
    };
  }
}
