import 'package:cloud_firestore/cloud_firestore.dart';

enum AiChatSender { user, ai }

class AiChatMessage {
  final String id;
  final String text;
  final AiChatSender sender;
  final DateTime timestamp;
  final Map<String, dynamic>? responseData;

  const AiChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.timestamp,
    this.responseData,
  });

  factory AiChatMessage.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final senderValue = data['sender'];
    final sender = switch (senderValue) {
      'user' => AiChatSender.user,
      'ai' => AiChatSender.ai,
      _ => throw FormatException('Unknown AI chat sender: $senderValue'),
    };
    final timestampValue = data['timestamp'];
    final timestamp = switch (timestampValue) {
      Timestamp value => value.toDate(),
      DateTime value => value,
      null => DateTime.now(),
      _ => throw const FormatException('Invalid AI chat timestamp'),
    };
    final rawResponse = data['response'];

    return AiChatMessage(
      id: document.id,
      text: data['text'] as String,
      sender: sender,
      timestamp: timestamp,
      responseData: rawResponse is Map
          ? Map<String, dynamic>.from(rawResponse)
          : null,
    );
  }

  Map<String, dynamic> toHistoryMap() => {
    'id': id,
    'text': text,
    'sender': sender.name,
    'timestamp': timestamp.toIso8601String(),
  };
}
