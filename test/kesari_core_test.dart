import 'package:flutter_test/flutter_test.dart';
import 'package:kesari/models/message_model.dart';
import 'package:kesari/models/news_model.dart';
import 'package:kesari/services/news_service.dart';
import 'package:kesari/services/update_service.dart';

void main() {
  group('ChatAttachment serialization', () {
    test('toApiJson includes base64Data while toJson omits it', () {
      final att = ChatAttachment(
        fileName: 'photo.jpg',
        mimeType: 'image/jpeg',
        base64Data: 'QUJDREVGRw==',
      );

      final dbJson = att.toJson();
      final apiJson = att.toApiJson();

      expect(dbJson.containsKey('base64Data'), isFalse);
      expect(apiJson['base64Data'], equals('QUJDREVGRw=='));
      expect(apiJson['mimeType'], equals('image/jpeg'));
      expect(apiJson['fileName'], equals('photo.jpg'));
    });
  });

  group('NewsService RSS parser', () {
    test('parses Google News RSS items and splits trailing source name', () {
      const sampleXml = '''
      <?xml version="1.0" encoding="UTF-8"?>
      <rss version="2.0">
        <channel>
          <title>Top Stories - Google News</title>
          <item>
            <title>ISRO announces new lunar mission milestone - The Hindu</title>
            <link>https://example.com/isro-mission</link>
            <description><![CDATA[<p>Major update from Bengaluru headquarters.</p>]]></description>
            <pubDate>Sun, 20 Dec 2026 00:30:00 GMT</pubDate>
          </item>
        </channel>
      </rss>
      ''';

      const source = NewsFeedSource(
        id: 'gnews_top',
        name: 'Google News IN',
        url: 'https://news.google.com/rss?hl=en-IN&gl=IN&ceid=IN:en',
        category: 'Top Stories',
      );

      final items = NewsService.parseRssXml(sampleXml, source);
      expect(items.length, equals(1));
      expect(items.first.title, equals('ISRO announces new lunar mission milestone'));
      expect(items.first.sourceName, equals('The Hindu'));
      expect(items.first.link, equals('https://example.com/isro-mission'));
      expect(items.first.description, contains('Bengaluru headquarters'));
    });
  });

  group('UpdateService version comparison', () {
    test('detects newer semver tags accurately', () {
      expect(UpdateService.isNewerVersion('v26.12.25', '26.12.24'), isTrue);
      expect(UpdateService.isNewerVersion('26.12.24', '26.12.24'), isFalse);
      expect(UpdateService.isNewerVersion('v26.12.23', '26.12.24'), isFalse);
    });
  });
}
