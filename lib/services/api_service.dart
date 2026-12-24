import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants/api_constants.dart';
import '../core/constants/app_strings.dart';
import '../core/security/app_auth_signer.dart';
import '../models/message_model.dart';
import '../models/user_profile.dart';

class ApiService {
  final http.Client _client;
  static const int _maxHistoryMessages = 16;

  ApiService({http.Client? client}) : _client = client ?? http.Client();

  /// Streams or fetches AI chat response from Cloudflare Worker with fast timeouts.
  Stream<Map<String, dynamic>> sendChatRequest({
    required List<MessageModel> history,
    required String language,
    required String thinkingMode,
    required bool webSearch,
    required UserProfile profile,
    bool emojiUsage = true,
    String aiCharacter = 'Helpful Assistant',
    List<ChatAttachment>? attachments,
  }) async* {
    final uri = Uri.parse(ApiConstants.workerBaseUrl);

    // Keep history compact for faster time-to-first-token
    final trimmed = history.length > _maxHistoryMessages
        ? history.sublist(history.length - _maxHistoryMessages)
        : history;

    final formattedMessages = trimmed
        .where((m) => m.content.trim().isNotEmpty)
        .map((m) => {
              'role': m.sender == 'user' ? 'user' : 'assistant',
              'content': m.content,
            })
        .toList();

    final hasAttachments = attachments != null && attachments.isNotEmpty;
    final langCode = AppStrings(language).languageCode;

    final bodyPayload = {
      'action': hasAttachments ? 'vision' : 'chat',
      'stream': !hasAttachments,
      'messages': formattedMessages,
      'prompt': history.isNotEmpty ? history.last.content : '',
      'language': language,
      'languageCode': langCode,
      'thinkingMode': thinkingMode,
      'webSearch': webSearch,
      'emojiUsage': emojiUsage,
      'aiCharacter': aiCharacter,
      'profileContext': profile.toJson(),
      'attachments': attachments?.map((a) => a.toApiJson()).toList() ?? [],
    };

    final rawBody = jsonEncode(bodyPayload);
    final authHeaders = AppAuthSigner.signRequest(rawBody);

    final httpRequest = http.Request('POST', uri)
      ..headers.addAll(ApiConstants.headers)
      ..headers.addAll(authHeaders)
      ..body = rawBody;

    try {
      final streamedResponse = await _client
          .send(httpRequest)
          .timeout(const Duration(seconds: 25));

      if (streamedResponse.statusCode != 200) {
        final errBody = await streamedResponse.stream.bytesToString();
        String msg = 'The AI service returned an error (${streamedResponse.statusCode}). Please try again.';
        try {
          final parsed = jsonDecode(errBody);
          if (parsed is Map && parsed['error'] is String && (parsed['error'] as String).isNotEmpty) {
            msg = '${parsed['error']}';
          }
        } catch (_) {}
        yield {
          'text': msg,
          'isError': true,
          'isDone': true,
        };
        return;
      }

      final contentType = streamedResponse.headers['content-type'] ?? '';

      // Server-Sent Events (streaming)
      if (contentType.contains('text/event-stream')) {
        final stream = streamedResponse.stream.transform(utf8.decoder);
        String buffer = '';

        await for (final chunk in stream.timeout(const Duration(seconds: 30))) {
          buffer += chunk;
          final events = buffer.split('\n\n');
          buffer = events.removeLast();

          for (final event in events) {
            for (final rawLine in event.split('\n')) {
              final trimmedLine = rawLine.trim();
              if (!trimmedLine.startsWith('data:')) continue;
              final jsonStr = trimmedLine.substring(5).trim();
              if (jsonStr.isEmpty) continue;
              if (jsonStr == '[DONE]') {
                yield {'isDone': true};
                return;
              }

              try {
                final parsed = jsonDecode(jsonStr) as Map<String, dynamic>;
                if (parsed['citations'] != null) {
                  yield {'citations': parsed['citations']};
                } else if (parsed['error'] != null) {
                  yield {
                    'chunk': '\n\n*(Stream interrupted: ${parsed['error']})*',
                    'isDone': true,
                  };
                  return;
                } else if (parsed['choices'] is List &&
                    (parsed['choices'] as List).isNotEmpty) {
                  final first = (parsed['choices'] as List).first;
                  final delta = first['delta'];
                  final content = delta?['content'];
                  if (content is String && content.isNotEmpty) {
                    yield {'chunk': content};
                  }
                }
              } catch (_) {
                // Skip malformed partial SSE lines
              }
            }
          }
        }
        yield {'isDone': true};
      } else {
        // Non-streaming JSON response (Gemini vision or legacy worker)
        final responseStr = await streamedResponse.stream
            .bytesToString()
            .timeout(const Duration(seconds: 30));
        final parsed = jsonDecode(responseStr) as Map<String, dynamic>;
        yield {
          'text': parsed['text'] ?? 'No response received.',
          'citations': parsed['citations'],
          'isDone': true,
        };
      }
    } on TimeoutException {
      yield {
        'text': 'Request timed out. Please check your connection and try again.',
        'isError': true,
        'isDone': true,
      };
    } catch (_) {
      yield {
        'text': 'Network error: Unable to reach KESARI AI right now. Please try again.',
        'isError': true,
        'isDone': true,
      };
    }
  }

  void dispose() {
    _client.close();
  }
}
