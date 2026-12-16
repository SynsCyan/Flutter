import '../../domain/chat/chat_model.dart';

class ChatService {
  Future<ChatModel> fetchInitialData() async {
    // TODO: API 통신 또는 로컬 저장소 조회 로직 구현
    return const ChatModel();
  }

  ChatModel increment(ChatModel current) {
    return current.copyWith(count: current.count + 1);
  }
}
