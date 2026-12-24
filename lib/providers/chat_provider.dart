import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../repositories/chat_repository.dart';
import '../services/api_service.dart';
import 'auth_provider.dart';
import 'settings_provider.dart';

final apiServiceProvider = Provider<ApiService>((ref) {
  final service = ApiService();
  ref.onDispose(service.dispose);
  return service;
});

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final firebaseService = ref.watch(firebaseServiceProvider);
  return ChatRepository(firebaseService);
});

class ChatState {
  final List<ChatModel> chats;
  final ChatModel? activeChat;
  final List<MessageModel> messages;
  final bool isLoading;
  final bool isGenerating;
  final bool webSearchEnabled;
  final List<ChatAttachment> currentAttachments;
  final StreamSubscription? activeSubscription;
  final String? activeAiMessageId;

  const ChatState({
    this.chats = const [],
    this.activeChat,
    this.messages = const [],
    this.isLoading = false,
    this.isGenerating = false,
    this.webSearchEnabled = false,
    this.currentAttachments = const [],
    this.activeSubscription,
    this.activeAiMessageId,
  });

  ChatState copyWith({
    List<ChatModel>? chats,
    ChatModel? activeChat,
    List<MessageModel>? messages,
    bool? isLoading,
    bool? isGenerating,
    bool? webSearchEnabled,
    List<ChatAttachment>? currentAttachments,
    StreamSubscription? activeSubscription,
    String? activeAiMessageId,
    bool clearActiveSubscription = false,
    bool clearActiveChat = false,
    bool clearActiveAiMessageId = false,
  }) {
    return ChatState(
      chats: chats ?? this.chats,
      activeChat: clearActiveChat ? null : (activeChat ?? this.activeChat),
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isGenerating: isGenerating ?? this.isGenerating,
      webSearchEnabled: webSearchEnabled ?? this.webSearchEnabled,
      currentAttachments: currentAttachments ?? this.currentAttachments,
      activeSubscription: clearActiveSubscription
          ? null
          : (activeSubscription ?? this.activeSubscription),
      activeAiMessageId: clearActiveAiMessageId
          ? null
          : (activeAiMessageId ?? this.activeAiMessageId),
    );
  }

  List<ChatModel> get pinnedChats =>
      chats.where((c) => c.isPinned && !c.isArchived).toList();
  List<ChatModel> get recentChats =>
      chats.where((c) => !c.isPinned && !c.isArchived).toList();
  List<ChatModel> get archivedChats =>
      chats.where((c) => c.isArchived).toList();
}

class ChatNotifier extends StateNotifier<ChatState> {
  final ChatRepository _repository;
  final ApiService _apiService;
  final Ref _ref;
  Timer? _flushTimer;

  ChatNotifier(this._repository, this._apiService, this._ref)
      : super(const ChatState()) {
    loadChats();
  }

  @override
  void dispose() {
    _flushTimer?.cancel();
    state.activeSubscription?.cancel();
    super.dispose();
  }

  Future<void> loadChats() async {
    try {
      final chats = await _repository.getChats();
      state = state.copyWith(chats: chats, isLoading: false);
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> selectChat(ChatModel chat) async {
    await stopGeneration();
    state = state.copyWith(
      activeChat: chat,
      isLoading: true,
      messages: [],
      currentAttachments: [],
    );
    final messages = await _repository.getMessages(chat.id, chat.isTemporary);
    if (state.activeChat?.id == chat.id) {
      state = state.copyWith(messages: messages, isLoading: false);
    }
  }

  /// Creates a new chat optimistically (instant UI response, background Firebase write).
  Future<ChatModel> createNewChat({bool isTemporary = false}) async {
    await stopGeneration();
    final now = DateTime.now();
    final newChat = ChatModel(
      id: 'chat_${now.millisecondsSinceEpoch}',
      title: isTemporary ? 'Temporary Chat' : 'New Chat',
      isTemporary: isTemporary,
      createdAt: now,
      updatedAt: now,
    );

    state = state.copyWith(
      chats: [newChat, ...state.chats],
      activeChat: newChat,
      messages: [],
      currentAttachments: [],
      isLoading: false,
    );

    // Fire-and-forget persistence so UI stays instant
    unawaited(_repository.saveChat(newChat));
    return newChat;
  }

  void toggleWebSearch() {
    state = state.copyWith(webSearchEnabled: !state.webSearchEnabled);
  }

  void setWebSearch(bool enabled) {
    state = state.copyWith(webSearchEnabled: enabled);
  }

  void addAttachment(ChatAttachment attachment) {
    state = state.copyWith(
      currentAttachments: [...state.currentAttachments, attachment],
    );
  }

  void removeAttachment(int index) {
    final list = [...state.currentAttachments];
    if (index >= 0 && index < list.length) {
      list.removeAt(index);
      state = state.copyWith(currentAttachments: list);
    }
  }

  void clearAttachments() {
    state = state.copyWith(currentAttachments: []);
  }

  Future<void> startChatWithPrompt(String prompt, {bool webSearch = false}) async {
    await createNewChat();
    if (webSearch) {
      state = state.copyWith(webSearchEnabled: true);
    }
    await sendMessage(prompt);
  }

  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty && state.currentAttachments.isEmpty) return;

    await stopGeneration();

    ChatModel currentChat = state.activeChat ?? await createNewChat();
    final now = DateTime.now();
    final attachmentsToSend = List<ChatAttachment>.from(state.currentAttachments);

    final userMessage = MessageModel(
      id: 'msg_${now.millisecondsSinceEpoch}',
      chatId: currentChat.id,
      sender: 'user',
      content: trimmed,
      timestamp: now,
      attachments: attachmentsToSend,
    );

    final bool isDefaultTitle =
        currentChat.title == 'New Chat' || currentChat.title == 'New Conversation';
    final titleText = trimmed.isNotEmpty
        ? (trimmed.length > 36 ? '${trimmed.substring(0, 36)}…' : trimmed)
        : (attachmentsToSend.isNotEmpty ? attachmentsToSend.first.fileName : 'New Chat');

    currentChat = currentChat.copyWith(
      title: (state.messages.isEmpty && isDefaultTitle) ? titleText : currentChat.title,
      lastMessage: trimmed.isNotEmpty ? trimmed : '📎 ${attachmentsToSend.first.fileName}',
      updatedAt: now,
    );

    final updatedChats = _upsertChatInList(state.chats, currentChat);
    final updatedMessages = [...state.messages, userMessage];

    // Update UI immediately — zero blocking Firebase calls before sending to AI!
    final aiMessageId = 'msg_ai_${now.millisecondsSinceEpoch + 1}';
    final aiMessage = MessageModel(
      id: aiMessageId,
      chatId: currentChat.id,
      sender: 'ai',
      content: '',
      timestamp: DateTime.now(),
      isStreaming: true,
    );

    state = state.copyWith(
      chats: updatedChats,
      activeChat: currentChat,
      messages: [...updatedMessages, aiMessage],
      currentAttachments: [],
      isGenerating: true,
      activeAiMessageId: aiMessageId,
    );

    // Persist user message + chat metadata in background
    unawaited(_repository.saveMessage(userMessage, currentChat.isTemporary));
    unawaited(_repository.saveChat(currentChat));

    _streamAiReply(
      chat: currentChat,
      promptHistory: updatedMessages,
      aiMessageId: aiMessageId,
      attachmentsToSend: attachmentsToSend,
    );
  }

  /// Regenerates a specific AI response using the exact conversation up to that turn.
  Future<void> regenerateResponse(String aiMessageId) async {
    final currentChat = state.activeChat;
    if (currentChat == null) return;

    final idx = state.messages.indexWhere((m) => m.id == aiMessageId);
    if (idx <= 0) return;

    await stopGeneration();

    final promptHistory = state.messages.sublist(0, idx);
    final lastUserIdx = promptHistory.lastIndexWhere((m) => m.sender == 'user');
    if (lastUserIdx == -1) return;

    final updatedMessages = [...promptHistory];
    final newAiMessage = MessageModel(
      id: aiMessageId,
      chatId: currentChat.id,
      sender: 'ai',
      content: '',
      timestamp: DateTime.now(),
      isStreaming: true,
    );

    state = state.copyWith(
      messages: [...updatedMessages, newAiMessage],
      isGenerating: true,
      activeAiMessageId: aiMessageId,
    );

    _streamAiReply(
      chat: currentChat,
      promptHistory: updatedMessages,
      aiMessageId: aiMessageId,
      attachmentsToSend: promptHistory[lastUserIdx].attachments,
    );
  }

  void _streamAiReply({
    required ChatModel chat,
    required List<MessageModel> promptHistory,
    required String aiMessageId,
    required List<ChatAttachment> attachmentsToSend,
  }) {
    final settingsState = _ref.read(settingsNotifierProvider);
    final settings = settingsState.settings;
    final profile = settingsState.profile;

    final accumulatedText = StringBuffer();
    final List<SearchCitation> accumulatedCitations = [];
    bool dirty = false;

    void flushToState({bool isDone = false}) {
      _flushTimer?.cancel();
      _flushTimer = null;
      dirty = false;

      final currentList = [...state.messages];
      final aiIdx = currentList.indexWhere((m) => m.id == aiMessageId);
      if (aiIdx == -1) return;

      final updatedAi = currentList[aiIdx].copyWith(
        content: accumulatedText.toString(),
        citations: List<SearchCitation>.from(accumulatedCitations),
        isStreaming: !isDone,
      );
      currentList[aiIdx] = updatedAi;

      state = state.copyWith(
        messages: currentList,
        isGenerating: !isDone,
        clearActiveSubscription: isDone,
        clearActiveAiMessageId: isDone,
      );

      if (isDone) {
        unawaited(_repository.saveMessage(updatedAi, chat.isTemporary));
      }
    }

    final stream = _apiService.sendChatRequest(
      history: promptHistory,
      language: settings.language,
      thinkingMode: settings.thinkingMode,
      webSearch: state.webSearchEnabled,
      profile: profile,
      emojiUsage: settings.emojiUsage,
      aiCharacter: settings.aiCharacter,
      attachments: attachmentsToSend.isNotEmpty ? attachmentsToSend : null,
    );

    final sub = stream.listen(
      (data) {
        if (data['citations'] != null) {
          final list = (data['citations'] as List)
              .map((c) => SearchCitation.fromJson(Map<String, dynamic>.from(c)))
              .toList();
          accumulatedCitations
            ..clear()
            ..addAll(list);
          dirty = true;
        }

        if (data['chunk'] != null) {
          accumulatedText.write(data['chunk']);
          dirty = true;
        } else if (data['text'] != null) {
          accumulatedText.write(data['text']);
          dirty = true;
        }

        final isDone = data['isDone'] == true;
        if (isDone) {
          flushToState(isDone: true);
        } else if (dirty && _flushTimer == null) {
          // Batch SSE updates to ~25fps so Markdown rendering stays silky smooth
          _flushTimer = Timer(const Duration(milliseconds: 40), () {
            if (dirty) flushToState(isDone: false);
          });
        }
      },
      onError: (_) {
        if (accumulatedText.isEmpty) {
          accumulatedText.write('Something went wrong. Please try again.');
        }
        flushToState(isDone: true);
      },
      onDone: () {
        if (state.isGenerating && state.activeAiMessageId == aiMessageId) {
          flushToState(isDone: true);
        }
      },
      cancelOnError: false,
    );

    state = state.copyWith(activeSubscription: sub);
  }

  Future<void> stopGeneration() async {
    _flushTimer?.cancel();
    _flushTimer = null;
    await state.activeSubscription?.cancel();

    final aiId = state.activeAiMessageId;
    final currentChat = state.activeChat;
    if (aiId != null) {
      final list = [...state.messages];
      final idx = list.indexWhere((m) => m.id == aiId);
      if (idx != -1) {
        final stopped = list[idx].copyWith(isStreaming: false);
        list[idx] = stopped;
        state = state.copyWith(
          messages: list,
          isGenerating: false,
          clearActiveSubscription: true,
          clearActiveAiMessageId: true,
        );
        if (currentChat != null && stopped.content.isNotEmpty) {
          unawaited(_repository.saveMessage(stopped, currentChat.isTemporary));
        }
        return;
      }
    }

    if (state.isGenerating || state.activeSubscription != null) {
      state = state.copyWith(
        isGenerating: false,
        clearActiveSubscription: true,
        clearActiveAiMessageId: true,
      );
    }
  }

  Future<void> togglePin(ChatModel chat) async {
    final updated = chat.copyWith(isPinned: !chat.isPinned);
    state = state.copyWith(
      chats: _upsertChatInList(state.chats, updated),
      activeChat: state.activeChat?.id == updated.id ? updated : state.activeChat,
    );
    unawaited(_repository.saveChat(updated));
  }

  Future<void> toggleArchive(ChatModel chat) async {
    final updated = chat.copyWith(isArchived: !chat.isArchived);
    state = state.copyWith(
      chats: _upsertChatInList(state.chats, updated),
      activeChat: state.activeChat?.id == updated.id ? updated : state.activeChat,
    );
    unawaited(_repository.saveChat(updated));
  }

  Future<void> renameChat(ChatModel chat, String newTitle) async {
    final updated = chat.copyWith(title: newTitle.trim());
    state = state.copyWith(
      chats: _upsertChatInList(state.chats, updated),
      activeChat: state.activeChat?.id == updated.id ? updated : state.activeChat,
    );
    unawaited(_repository.saveChat(updated));
  }

  Future<void> duplicateChat(ChatModel chat) async {
    final now = DateTime.now();
    final duplicated = ChatModel(
      id: 'chat_${now.millisecondsSinceEpoch}',
      title: '${chat.title} (Copy)',
      isPinned: false,
      isArchived: false,
      isTemporary: chat.isTemporary,
      createdAt: now,
      updatedAt: now,
      lastMessage: chat.lastMessage,
    );

    state = state.copyWith(chats: [duplicated, ...state.chats]);
    await _repository.saveChat(duplicated);
    final msgs = await _repository.getMessages(chat.id, chat.isTemporary);
    for (int i = 0; i < msgs.length; i++) {
      final copyMsg = msgs[i].copyWith(
        id: 'msg_${now.millisecondsSinceEpoch}_$i',
        chatId: duplicated.id,
      );
      await _repository.saveMessage(copyMsg, duplicated.isTemporary);
    }
  }

  Future<void> deleteChat(ChatModel chat) async {
    final remaining = state.chats.where((c) => c.id != chat.id).toList();
    final clearingActive = state.activeChat?.id == chat.id;
    state = state.copyWith(
      chats: remaining,
      clearActiveChat: clearingActive,
      messages: clearingActive ? [] : state.messages,
    );
    unawaited(_repository.deleteChat(chat.id, chat.isTemporary));
  }

  Future<void> archiveAllChats() async {
    final archivedList = state.chats.map((c) => c.copyWith(isArchived: true)).toList();
    state = state.copyWith(chats: archivedList);
    for (final chat in archivedList) {
      unawaited(_repository.saveChat(chat));
    }
  }

  Future<void> deleteAllChats() async {
    await stopGeneration();
    state = state.copyWith(clearActiveChat: true, messages: [], chats: []);
    await _repository.clearAllChats();
  }

  List<ChatModel> _upsertChatInList(List<ChatModel> list, ChatModel updated) {
    final next = list.where((c) => c.id != updated.id).toList()..add(updated);
    next.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return next;
  }
}

final chatNotifierProvider =
    StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final repository = ref.watch(chatRepositoryProvider);
  final apiService = ref.watch(apiServiceProvider);
  return ChatNotifier(repository, apiService, ref);
});
