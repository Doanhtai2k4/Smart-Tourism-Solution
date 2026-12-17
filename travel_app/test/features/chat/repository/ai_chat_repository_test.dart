import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_app/features/chat/models/ai_chat_message.dart';
import 'package:travel_app/features/chat/repository/ai_chat_repository.dart';

void main() {
  group('AiChatRepository', () {
    test('persists and streams messages by user and trip', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = AiChatRepository(firestore: firestore);

      await repository.addMessage(
        userId: 'user-1',
        tripId: 'trip-1',
        text: '  Lên lịch trình giúp tôi  ',
        sender: AiChatSender.user,
      );
      await repository.addMessage(
        userId: 'user-1',
        tripId: 'trip-1',
        text: 'Tôi sẽ giúp bạn.',
        sender: AiChatSender.ai,
        responseData: {'reply': 'Tôi sẽ giúp bạn.', 'places': []},
      );
      await repository.addMessage(
        userId: 'user-2',
        tripId: 'trip-1',
        text: 'Lịch sử khác',
        sender: AiChatSender.user,
      );

      final messages = await repository.watchMessages('user-1', 'trip-1').first;
      expect(messages, hasLength(2));
      expect(messages.first.text, 'Lên lịch trình giúp tôi');
      expect(messages.first.sender, AiChatSender.user);
      expect(messages.last.responseData?['reply'], 'Tôi sẽ giúp bạn.');
      expect(messages.first.toHistoryMap()['sender'], 'user');
      expect(messages.last.toHistoryMap()['sender'], 'ai');
    });

    test('deletes only the selected user and trip conversation', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = AiChatRepository(firestore: firestore);
      await repository.addMessage(
        userId: 'user-1',
        tripId: 'trip-1',
        text: 'Xóa tôi',
        sender: AiChatSender.user,
      );
      await repository.addMessage(
        userId: 'user-1',
        tripId: 'trip-2',
        text: 'Giữ lại chuyến khác',
        sender: AiChatSender.user,
      );

      await repository.deleteHistory('user-1', 'trip-1');

      expect(await repository.watchMessages('user-1', 'trip-1').first, isEmpty);
      expect(
        (await repository.watchMessages('user-1', 'trip-2').first).single.text,
        'Giữ lại chuyến khác',
      );
    });

    test('deletes conversations larger than a Firestore write batch', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = AiChatRepository(firestore: firestore);
      final messages = firestore
          .collection('users')
          .doc('user-1')
          .collection('ai_chats')
          .doc('trip-1')
          .collection('messages');

      for (var start = 0; start < 451; start += 450) {
        final batch = firestore.batch();
        final end = start == 0 ? 450 : 451;
        for (var index = start; index < end; index++) {
          batch.set(messages.doc('message-$index'), {
            'text': 'message $index',
            'sender': 'user',
            'timestamp': Timestamp.fromDate(DateTime(2026, 1, 1)),
          });
        }
        await batch.commit();
      }

      await repository.deleteHistory('user-1', 'trip-1');

      expect(await repository.watchMessages('user-1', 'trip-1').first, isEmpty);
    });
  });
}
