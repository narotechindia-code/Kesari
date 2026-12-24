class NewsFeedSource {
  final String id;
  final String name;
  final String url;
  final String category;
  final String language;

  const NewsFeedSource({
    required this.id,
    required this.name,
    required this.url,
    required this.category,
    this.language = 'en',
  });
}

class NewsArticle {
  final String id;
  final String title;
  final String description;
  final String link;
  final String sourceName;
  final String category;
  final DateTime publishedAt;
  final String? imageUrl;

  const NewsArticle({
    required this.id,
    required this.title,
    required this.description,
    required this.link,
    required this.sourceName,
    required this.category,
    required this.publishedAt,
    this.imageUrl,
  });

  String get relativeTime {
    final diff = DateTime.now().difference(publishedAt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${publishedAt.day}/${publishedAt.month}/${publishedAt.year}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'link': link,
        'sourceName': sourceName,
        'category': category,
        'publishedAt': publishedAt.millisecondsSinceEpoch,
        'imageUrl': imageUrl,
      };

  factory NewsArticle.fromJson(Map<String, dynamic> json) => NewsArticle(
        id: json['id'] ?? '',
        title: json['title'] ?? '',
        description: json['description'] ?? '',
        link: json['link'] ?? '',
        sourceName: json['sourceName'] ?? 'News',
        category: json['category'] ?? 'Top Stories',
        publishedAt: DateTime.fromMillisecondsSinceEpoch(
          json['publishedAt'] ?? DateTime.now().millisecondsSinceEpoch,
        ),
        imageUrl: json['imageUrl'],
      );
}
