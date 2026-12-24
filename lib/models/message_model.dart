class SearchCitation {
  final String title;
  final String snippet;
  final String link;

  SearchCitation({
    required this.title,
    required this.snippet,
    required this.link,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'snippet': snippet,
        'link': link,
      };

  factory SearchCitation.fromJson(Map<String, dynamic> json) => SearchCitation(
        title: json['title'] ?? '',
        snippet: json['snippet'] ?? '',
        link: json['link'] ?? '',
      );
}

class ChatAttachment {
  final String fileName;
  final String mimeType;
  final String? base64Data;
  final String? textContext;
  final String? path;

  ChatAttachment({
    required this.fileName,
    required this.mimeType,
    this.base64Data,
    this.textContext,
    this.path,
  });

  Map<String, dynamic> toJson() => {
        'fileName': fileName,
        'mimeType': mimeType,
        'textContext': textContext,
      };

  /// Full payload sent to the Cloudflare Worker API (includes base64Data for vision/OCR).
  Map<String, dynamic> toApiJson() => {
        'fileName': fileName,
        'mimeType': mimeType,
        if (base64Data != null) 'base64Data': base64Data,
        if (textContext != null) 'textContext': textContext,
      };

  factory ChatAttachment.fromJson(Map<String, dynamic> json) => ChatAttachment(
        fileName: json['fileName'] ?? '',
        mimeType: json['mimeType'] ?? '',
        textContext: json['textContext'],
      );
}

class MessageModel {
  final String id;
  final String chatId;
  final String sender; // 'user' | 'ai'
  final String content;
  final DateTime timestamp;
  final List<SearchCitation> citations;
  final List<ChatAttachment> attachments;
  final bool isStreaming;

  MessageModel({
    required this.id,
    required this.chatId,
    required this.sender,
    required this.content,
    required this.timestamp,
    this.citations = const [],
    this.attachments = const [],
    this.isStreaming = false,
  });

  MessageModel copyWith({
    String? id,
    String? chatId,
    String? sender,
    String? content,
    DateTime? timestamp,
    List<SearchCitation>? citations,
    List<ChatAttachment>? attachments,
    bool? isStreaming,
  }) {
    return MessageModel(
      id: id ?? this.id,
      chatId: chatId ?? this.chatId,
      sender: sender ?? this.sender,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      citations: citations ?? this.citations,
      attachments: attachments ?? this.attachments,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'chatId': chatId,
      'sender': sender,
      'content': content,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'citations': citations.map((c) => c.toJson()).toList(),
      'attachments': attachments.map((a) => a.toJson()).toList(),
    };
  }

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'] ?? '',
      chatId: json['chatId'] ?? '',
      sender: json['sender'] ?? 'user',
      content: json['content'] ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp'] ?? DateTime.now().millisecondsSinceEpoch),
      citations: (json['citations'] as List<dynamic>?)
              ?.map((c) => SearchCitation.fromJson(Map<String, dynamic>.from(c)))
              .toList() ??
          [],
      attachments: (json['attachments'] as List<dynamic>?)
              ?.map((a) => ChatAttachment.fromJson(Map<String, dynamic>.from(a)))
              .toList() ??
          [],
    );
  }
}
