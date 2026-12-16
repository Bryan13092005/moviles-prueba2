import '../../domain/entities/chat_message.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_remote_data_source.dart';

class ChatRepositoryImpl implements ChatRepository {
  const ChatRepositoryImpl(this._remoteDataSource);

  final ChatRemoteDataSource _remoteDataSource;

  @override
  Future<List<ChatMessage>> getHistory() => _remoteDataSource.getHistory();

  @override
  Future<void> sendMessage({
    required ChatRole senderRole,
    required String senderId,
    required String content,
  }) {
    return _remoteDataSource.insertMessage(
      senderRole: senderRole.value,
      senderId: senderId,
      content: content,
    );
  }

  @override
  Stream<ChatMessage> watchMessages() => _remoteDataSource.watchMessages();
}
