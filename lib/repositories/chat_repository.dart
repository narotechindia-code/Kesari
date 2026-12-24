import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../services/firebase_service.dart';

class ChatRepository {
  final FirebaseService _firebaseService;
  final List<ChatModel> _localTemporaryChats = [];
  final Map<String, List<MessageModel>> _localTemporaryMessages = {};
  final Map<String, List<MessageModel>> _memoryMessagesCache = {};

  ChatRepository(this._firebaseService);

  Future<List<ChatModel>> getChats() async {
    final firebaseChats = await _firebaseService.fetchChats();
    final combined = [..._localTemporaryChats, ...firebaseChats];
    combined.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return combined;
  }

  Future<List<MessageModel>> getMessages(String chatId, bool isTemporary) async {
    if (isTemporary) {
      return List<MessageModel>.from(_localTemporaryMessages[chatId] ?? const []);
    }
    final cached = _memoryMessagesCache[chatId];
    if (cached != null && cached.isNotEmpty) {
      return List<MessageModel>.from(cached);
    }
    final remote = await _firebaseService.fetchMessages(chatId);
    _memoryMessagesCache[chatId] = List<MessageModel>.from(remote);
    return remote;
  }

  Future<void> saveChat(ChatModel chat) async {
    if (chat.isTemporary) {
      final index = _localTemporaryChats.indexWhere((c) => c.id == chat.id);
      if (index != -1) {
        _localTemporaryChats[index] = chat;
      } else {
        _localTemporaryChats.insert(0, chat);
      }
    } else {
      await _firebaseService.saveChat(chat);
    }
  }

  Future<void> saveMessage(MessageModel message, bool isTemporary) async {
    if (isTemporary) {
      final list = _localTemporaryMessages.putIfAbsent(message.chatId, () => []);
      final idx = list.indexWhere((m) => m.id == message.id);
      if (idx != -1) {
        list[idx] = message;
      } else {
        list.add(message);
      }
    } else {
      final cached = _memoryMessagesCache.putIfAbsent(message.chatId, () => []);
      final idx = cached.indexWhere((m) => m.id == message.id);
      if (idx != -1) {
        cached[idx] = message;
      } else {
        cached.add(message);
      }
      await _firebaseService.saveMessage(message, false);
    }
  }

  Future<void> deleteChat(String chatId, bool isTemporary) async {
    if (isTemporary) {
      _localTemporaryChats.removeWhere((c) => c.id == chatId);
      _localTemporaryMessages.remove(chatId);
    } else {
      _memoryMessagesCache.remove(chatId);
      await _firebaseService.deleteChat(chatId);
    }
  }

  Future<void> clearAllChats() async {
    _localTemporaryChats.clear();
    _localTemporaryMessages.clear();
    _memoryMessagesCache.clear();
    await _firebaseService.deleteAllChatsOnly();
  }
}
