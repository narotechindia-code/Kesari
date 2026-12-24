import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/news_model.dart';
import '../services/news_service.dart';

final newsServiceProvider = Provider<NewsService>((ref) {
  final service = NewsService();
  ref.onDispose(service.dispose);
  return service;
});

class NewsState {
  final String selectedCategory;
  final List<NewsArticle> articles;
  final List<NewsArticle> bookmarks;
  final bool isLoading;
  final bool isRefreshing;
  final String searchQuery;
  final String? error;

  const NewsState({
    this.selectedCategory = 'Top Stories',
    this.articles = const [],
    this.bookmarks = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.searchQuery = '',
    this.error,
  });

  List<NewsArticle> get filteredArticles {
    if (selectedCategory == 'Saved') {
      return _applySearch(bookmarks);
    }
    return _applySearch(articles);
  }

  List<NewsArticle> _applySearch(List<NewsArticle> list) {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return list;
    return list
        .where((a) =>
            a.title.toLowerCase().contains(q) ||
            a.sourceName.toLowerCase().contains(q) ||
            a.description.toLowerCase().contains(q))
        .toList();
  }

  bool isBookmarked(String link) => bookmarks.any((b) => b.link == link);

  NewsState copyWith({
    String? selectedCategory,
    List<NewsArticle>? articles,
    List<NewsArticle>? bookmarks,
    bool? isLoading,
    bool? isRefreshing,
    String? searchQuery,
    String? error,
    bool clearError = false,
  }) {
    return NewsState(
      selectedCategory: selectedCategory ?? this.selectedCategory,
      articles: articles ?? this.articles,
      bookmarks: bookmarks ?? this.bookmarks,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      searchQuery: searchQuery ?? this.searchQuery,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class NewsNotifier extends StateNotifier<NewsState> {
  final NewsService _service;

  NewsNotifier(this._service) : super(const NewsState()) {
    _init();
  }

  Future<void> _init() async {
    final bookmarks = await _service.loadBookmarks();
    state = state.copyWith(bookmarks: bookmarks);
    await selectCategory('Top Stories');
  }

  Future<void> selectCategory(String category) async {
    if (category == 'Saved') {
      state = state.copyWith(selectedCategory: 'Saved', isLoading: false, clearError: true);
      return;
    }

    // Show cached articles immediately for zero-lag switching
    final cached = await _service.loadCachedArticles(category);
    state = state.copyWith(
      selectedCategory: category,
      articles: cached,
      isLoading: cached.isEmpty,
      isRefreshing: cached.isNotEmpty,
      clearError: true,
    );

    try {
      final fresh = await _service.fetchCategory(category);
      if (state.selectedCategory != category) return;
      state = state.copyWith(
        articles: fresh,
        isLoading: false,
        isRefreshing: false,
        error: fresh.isEmpty ? 'Unable to load feeds. Check your internet connection.' : null,
      );
    } catch (_) {
      if (state.selectedCategory != category) return;
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        error: state.articles.isEmpty ? 'Failed to fetch news.' : null,
      );
    }
  }

  Future<void> refresh() async {
    if (state.selectedCategory == 'Saved') return;
    final category = state.selectedCategory;
    state = state.copyWith(isRefreshing: true, clearError: true);
    try {
      final fresh = await _service.fetchCategory(category);
      if (state.selectedCategory != category) return;
      state = state.copyWith(
        articles: fresh,
        isRefreshing: false,
        error: fresh.isEmpty ? 'No articles available right now.' : null,
      );
    } catch (_) {
      state = state.copyWith(
        isRefreshing: false,
        error: 'Could not refresh feeds.',
      );
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void toggleBookmark(NewsArticle article) {
    final exists = state.bookmarks.any((b) => b.link == article.link);
    final updated = exists
        ? state.bookmarks.where((b) => b.link != article.link).toList()
        : [article, ...state.bookmarks];
    state = state.copyWith(bookmarks: updated);
    unawaited(_service.saveBookmarks(updated));
  }
}

final newsNotifierProvider =
    StateNotifierProvider<NewsNotifier, NewsState>((ref) {
  final service = ref.watch(newsServiceProvider);
  return NewsNotifier(service);
});
