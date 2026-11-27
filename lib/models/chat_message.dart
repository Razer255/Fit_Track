enum ChatRole { user, assistant }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.suggestedExerciseNames = const [],
    this.isError = false,
  });

  final String id;
  final ChatRole role;
  final String text;
  final DateTime timestamp;
  final List<String> suggestedExerciseNames;
  final bool isError;

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
        'suggestedExerciseNames': suggestedExerciseNames,
        'isError': isError,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String? ?? '',
      role: json['role'] == 'user' ? ChatRole.user : ChatRole.assistant,
      text: json['text'] as String? ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      suggestedExerciseNames: (json['suggestedExerciseNames'] as List?)
              ?.map((e) => e.toString())
              .toList(growable: false) ??
          const [],
      isError: json['isError'] as bool? ?? false,
    );
  }
}
