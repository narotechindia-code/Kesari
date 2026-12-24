class ChatModel {
  final String id;
  final String title;
  final bool isPinned;
  final bool isArchived;
  final bool isTemporary;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String lastMessage;

  ChatModel({
    required this.id,
    required this.title,
    this.isPinned = false,
    this.isArchived = false,
    this.isTemporary = false,
    required this.createdAt,
    required this.updatedAt,
    this.lastMessage = '',
  });

  ChatModel copyWith({
    String? id,
    String? title,
    bool? isPinned,
    bool? isArchived,
    bool? isTemporary,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? lastMessage,
  }) {
    return ChatModel(
      id: id ?? this.id,
      title: title ?? this.title,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      isTemporary: isTemporary ?? this.isTemporary,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastMessage: lastMessage ?? this.lastMessage,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'isPinned': isPinned,
      'isArchived': isArchived,
      'isTemporary': isTemporary,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
      'lastMessage': lastMessage,
    };
  }

  factory ChatModel.fromJson(Map<String, dynamic> json) {
    return ChatModel(
      id: json['id'] ?? '',
      title: json['title'] ?? 'New Chat',
      isPinned: json['isPinned'] ?? false,
      isArchived: json['isArchived'] ?? false,
      isTemporary: json['isTemporary'] ?? false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] ?? DateTime.now().millisecondsSinceEpoch),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] ?? DateTime.now().millisecondsSinceEpoch),
      lastMessage: json['lastMessage'] ?? '',
    );
  }
}
