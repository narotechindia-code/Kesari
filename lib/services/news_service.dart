import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/news_model.dart';

class NewsService {
  final http.Client _client;
  static const String _cachePrefix = 'kesari_news_cache_';
  static const String _bookmarksKey = 'kesari_news_bookmarks';

  NewsService({http.Client? client}) : _client = client ?? http.Client();

  static const List<String> categories = [
    'Top Stories',
    'India',
    'Hindi',
    'Business',
    'Technology',
    'Sports',
    'Entertainment',
    'World',
  ];

  static const List<NewsFeedSource> allSources = [
    // Google News India (Top Stories & Categories)
    NewsFeedSource(
      id: 'gnews_top',
      name: 'Google News IN',
      url: 'https://news.google.com/rss?hl=en-IN&gl=IN&ceid=IN:en',
      category: 'Top Stories',
    ),
    NewsFeedSource(
      id: 'toi_top',
      name: 'Times of India',
      url: 'https://timesofindia.indiatimes.com/rssfeedstopstories.cms',
      category: 'Top Stories',
    ),
    NewsFeedSource(
      id: 'ndtv_top',
      name: 'NDTV',
      url: 'https://feeds.feedburner.com/ndtvnews-top-stories',
      category: 'Top Stories',
    ),

    // India / National
    NewsFeedSource(
      id: 'gnews_india',
      name: 'Google News India',
      url: 'https://news.google.com/rss/headlines/section/topic/NATION?hl=en-IN&gl=IN&ceid=IN:en',
      category: 'India',
    ),
    NewsFeedSource(
      id: 'hindu_national',
      name: 'The Hindu',
      url: 'https://www.thehindu.com/news/national/feeder/default.rss',
      category: 'India',
    ),
    NewsFeedSource(
      id: 'ie_india',
      name: 'Indian Express',
      url: 'https://indianexpress.com/section/india/feed/',
      category: 'India',
    ),

    // Hindi
    NewsFeedSource(
      id: 'gnews_hi',
      name: 'Google News Hindi',
      url: 'https://news.google.com/rss?hl=hi&gl=IN&ceid=IN:hi',
      category: 'Hindi',
      language: 'hi',
    ),

    // Business
    NewsFeedSource(
      id: 'gnews_biz',
      name: 'Google News Business',
      url: 'https://news.google.com/rss/headlines/section/topic/BUSINESS?hl=en-IN&gl=IN&ceid=IN:en',
      category: 'Business',
    ),
    NewsFeedSource(
      id: 'mint_news',
      name: 'Livemint',
      url: 'https://www.livemint.com/rss/news',
      category: 'Business',
    ),

    // Technology
    NewsFeedSource(
      id: 'gnews_tech',
      name: 'Google News Tech',
      url: 'https://news.google.com/rss/headlines/section/topic/TECHNOLOGY?hl=en-IN&gl=IN&ceid=IN:en',
      category: 'Technology',
    ),

    // Sports
    NewsFeedSource(
      id: 'gnews_sports',
      name: 'Google News Sports',
      url: 'https://news.google.com/rss/headlines/section/topic/SPORTS?hl=en-IN&gl=IN&ceid=IN:en',
      category: 'Sports',
    ),

    // Entertainment
    NewsFeedSource(
      id: 'gnews_ent',
      name: 'Google News Ent.',
      url: 'https://news.google.com/rss/headlines/section/topic/ENTERTAINMENT?hl=en-IN&gl=IN&ceid=IN:en',
      category: 'Entertainment',
    ),

    // World
    NewsFeedSource(
      id: 'gnews_world',
      name: 'Google News World',
      url: 'https://news.google.com/rss/headlines/section/topic/WORLD?hl=en-IN&gl=IN&ceid=IN:en',
      category: 'World',
    ),
  ];

  Future<List<NewsArticle>> loadCachedArticles(String category) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_cachePrefix$category');
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => NewsArticle.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveCache(String category, List<NewsArticle> articles) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final slim = articles.take(40).map((a) => a.toJson()).toList();
      await prefs.setString('$_cachePrefix$category', jsonEncode(slim));
    } catch (_) {}
  }

  Future<List<NewsArticle>> fetchCategory(String category) async {
    final sources = allSources.where((s) => s.category == category).toList();
    if (sources.isEmpty) return [];

    final results = await Future.wait(sources.map(_fetchSingleFeed));
    final merged = <NewsArticle>[];
    final seen = <String>{};

    for (final list in results) {
      for (final article in list) {
        final key = article.title.toLowerCase().trim();
        if (key.isEmpty || seen.contains(key)) continue;
        seen.add(key);
        merged.add(article);
      }
    }

    merged.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

    if (merged.isNotEmpty) {
      unawaited(_saveCache(category, merged));
      return merged;
    }

    return loadCachedArticles(category);
  }

  Future<List<NewsArticle>> _fetchSingleFeed(NewsFeedSource source) async {
    try {
      final response = await _client
          .get(
            Uri.parse(source.url),
            headers: {
              'User-Agent': 'KESARI/1.0 (Android RSS Reader)',
              'Accept': 'application/rss+xml, application/xml, text/xml, */*',
            },
          )
          .timeout(const Duration(seconds: 7));

      if (response.statusCode != 200) return [];
      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      return parseRssXml(body, source);
    } catch (_) {
      return [];
    }
  }

  /// Parses RSS 2.0 XML into [NewsArticle] items. Public for unit testing.
  static List<NewsArticle> parseRssXml(String xml, NewsFeedSource source) {
    final articles = <NewsArticle>[];
    final itemRegex = RegExp(r'<item\b[^>]*>([\s\S]*?)</item>', caseSensitive: false);

    for (final match in itemRegex.allMatches(xml)) {
      final block = match.group(1) ?? '';

      String title = _extractTag(block, 'title');
      final link = _extractTag(block, 'link');
      final rawDesc = _extractTag(block, 'description');
      final pubDateRaw = _extractTag(block, 'pubDate');
      final sourceTag = _extractTag(block, 'source');

      if (title.isEmpty || link.isEmpty) continue;

      String resolvedSource = sourceTag.isNotEmpty ? sourceTag : source.name;

      // Google News titles often end with " - Source Name"
      if (sourceTag.isEmpty && title.contains(' - ')) {
        final lastDash = title.lastIndexOf(' - ');
        if (lastDash > 10) {
          resolvedSource = title.substring(lastDash + 3).trim();
          title = title.substring(0, lastDash).trim();
        }
      }

      final description = _stripHtml(rawDesc);
      final imageUrl = _extractImageUrl(block, rawDesc);
      final publishedAt = _parseDate(pubDateRaw);
      final id = '${source.id}_${link.hashCode}';

      articles.add(
        NewsArticle(
          id: id,
          title: title,
          description: description,
          link: link,
          sourceName: resolvedSource,
          category: source.category,
          publishedAt: publishedAt,
          imageUrl: imageUrl,
        ),
      );
      if (articles.length >= 25) break;
    }

    return articles;
  }

  static String _extractTag(String block, String tag) {
    final regex = RegExp(
      '<$tag(?:\\s[^>]*)?>([\\s\\S]*?)</$tag>',
      caseSensitive: false,
    );
    final m = regex.firstMatch(block);
    if (m == null) return '';
    return _decodeXmlEntities(_stripCdata(m.group(1) ?? '')).trim();
  }

  static String _stripCdata(String input) {
    var out = input.trim();
    if (out.startsWith('<![CDATA[') && out.endsWith(']]>')) {
      out = out.substring(9, out.length - 3);
    }
    return out;
  }

  static String _stripHtml(String input) {
    final withoutTags = input.replaceAll(RegExp(r'<[^>]*>'), ' ');
    return withoutTags.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _decodeXmlEntities(String input) {
    return input
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
          final code = int.tryParse(m.group(1) ?? '');
          return code != null ? String.fromCharCode(code) : m.group(0)!;
        });
  }

  static String? _extractImageUrl(String block, String rawDesc) {
    final mediaMatch = RegExp(
      r'<(?:media:content|media:thumbnail|enclosure)\b[^>]*url=["' "'" r']([^"' "'" r']+)["' "'" r']',
      caseSensitive: false,
    ).firstMatch(block);
    if (mediaMatch != null) {
      final url = mediaMatch.group(1);
      if (url != null && url.startsWith('http')) return url;
    }

    final imgMatch = RegExp(
      r'<img\b[^>]*src=["' "'" r']([^"' "'" r']+)["' "'" r']',
      caseSensitive: false,
    ).firstMatch(rawDesc);
    if (imgMatch != null) {
      final url = imgMatch.group(1);
      if (url != null && url.startsWith('http')) return url;
    }
    return null;
  }

  static DateTime _parseDate(String raw) {
    if (raw.isEmpty) return DateTime.now();
    try {
      return HttpDate.parse(raw).toLocal();
    } catch (_) {
      return DateTime.tryParse(raw)?.toLocal() ?? DateTime.now();
    }
  }

  // Bookmarks persistence
  Future<List<NewsArticle>> loadBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_bookmarksKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => NewsArticle.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveBookmarks(List<NewsArticle> bookmarks) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _bookmarksKey,
        jsonEncode(bookmarks.map((a) => a.toJson()).toList()),
      );
    } catch (_) {}
  }

  void dispose() {
    _client.close();
  }
}
