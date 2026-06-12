import 'user_model.dart';

class Message {
  final String id;
  final String content;
  final User sender;
  final DateTime timestamp;
  final String? roomId;
  final bool isRead;

  Message({
    required this.id,
    required this.content,
    required this.sender,
    required this.timestamp,
    this.roomId,
    this.isRead = false,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] ?? '',
      content: json['content'] ?? '',
      sender: User.fromJson(json['sender'] ?? {}),
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'])
          : DateTime.now(),
      roomId: json['roomId'],
      isRead: json['isRead'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'sender': sender.toJson(),
      'timestamp': timestamp.toIso8601String(),
      'roomId': roomId,
      'isRead': isRead,
    };
  }
}
