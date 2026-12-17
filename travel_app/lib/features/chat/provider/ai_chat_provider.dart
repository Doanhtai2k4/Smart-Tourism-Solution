import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../auth/provider/auth_providers.dart';
import '../models/ai_chat_message.dart';
import '../repository/ai_chat_repository.dart';

part 'ai_chat_provider.g.dart';

@riverpod
AiChatRepository aiChatRepository(Ref ref) {
  return AiChatRepository(firestore: ref.watch(firebaseFirestoreProvider));
}

@riverpod
Stream<List<AiChatMessage>> aiChatMessages(
  Ref ref,
  String userId,
  String tripId,
) {
  return ref.watch(aiChatRepositoryProvider).watchMessages(userId, tripId);
}
