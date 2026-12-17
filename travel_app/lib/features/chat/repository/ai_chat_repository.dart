import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/ai_chat_message.dart';

class AiChatRepository {
  final FirebaseFirestore _firestore;

  AiChatRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  CollectionReference<Map<String, dynamic>> _messagesCollection(
    String userId,
    String tripId,
  ) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('ai_chats')
        .doc(tripId)
        .collection('messages');
  }

  Stream<List<AiChatMessage>> watchMessages(String userId, String tripId) {
    return _messagesCollection(userId, tripId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(AiChatMessage.fromDocument)
              .toList()
              .reversed
              .toList(),
        );
  }

  Future<AiChatMessage> addMessage({
    required String userId,
    required String tripId,
    required String text,
    required AiChatSender sender,
    Map<String, dynamic>? responseData,
  }) async {
    final normalizedText = text.trim();
    if (normalizedText.isEmpty || normalizedText.length > 8000) {
      throw const FormatException(
        'Chat messages must contain 1–8000 characters',
      );
    }

    final document = _messagesCollection(userId, tripId).doc();
    final timestamp = DateTime.now();
    await document.set({
      'text': normalizedText,
      'sender': sender.name,
      'timestamp': FieldValue.serverTimestamp(),
      'response': ?responseData,
    });

    return AiChatMessage(
      id: document.id,
      text: normalizedText,
      sender: sender,
      timestamp: timestamp,
      responseData: responseData,
    );
  }

  Future<void> deleteHistory(String userId, String tripId) async {
    final collection = _messagesCollection(userId, tripId);
    while (true) {
      final snapshot = await collection.limit(450).get();
      if (snapshot.docs.isEmpty) return;

      final batch = _firestore.batch();
      for (final document in snapshot.docs) {
        batch.delete(document.reference);
      }
      await batch.commit();

      if (snapshot.docs.length < 450) return;
    }
  }
}
