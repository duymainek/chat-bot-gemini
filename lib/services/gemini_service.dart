import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:async';
import '../models/message.dart';
import 'token_manager.dart';
import '../config/context_config.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiService {
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta';
  static const String _model = 'gemini-2.0-flash';

  Future<String> generateContent(
    String prompt, {
    List<Message>? messages,
    List<Map<String, dynamic>>? conversationHistory,
  }) async {
    try {
      final apiKey = dotenv.env['GEMINI_API_KEY'];
      if (apiKey == null || apiKey.trim().isEmpty) {
        throw const GeminiException(
          'Chưa cấu hình GEMINI_API_KEY trong file .env',
          type: GeminiErrorType.badRequest,
        );
      }

      final url = '$_baseUrl/models/$_model:generateContent?key=$apiKey';

      List<Map<String, dynamic>> contents = [];
      String? contextSummary;

      if (messages != null) {
        final context =
            TokenManager.manageConversationContext(messages, prompt);
        contents.addAll(context['history'] as List<Map<String, dynamic>>);
        contextSummary = context['summary'];

        // Log strategy information
        if (ContextConfig.enableGeminiRequestLogging) {
          logStrategyInfo(context, prompt);
        }
      } else if (conversationHistory != null &&
          conversationHistory.isNotEmpty) {
        contents.addAll(conversationHistory);
        print(
            '🔄 [GEMINI] Using provided conversation history: ${conversationHistory.length} messages');
      }

      if (contextSummary != null && contextSummary.isNotEmpty) {
        contents.insert(0, {
          'role': 'user',
          'parts': [
            {'text': contextSummary}
          ]
        });
      }

      contents.add({
        'role': 'user',
        'parts': [
          {'text': prompt}
        ]
      });

      final requestBody = {
        'contents': contents,
        'generationConfig': {
          'temperature': 0.7,
          'topK': 40,
          'topP': 0.95,
          'maxOutputTokens': 8192,
          'stopSequences': [],
        },
        'safetySettings': [
          {
            'category': 'HARM_CATEGORY_HARASSMENT',
            'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
          },
          {
            'category': 'HARM_CATEGORY_HATE_SPEECH',
            'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
          },
          {
            'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
            'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
          },
          {
            'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
            'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
          }
        ]
      };

      // Log request details
      if (ContextConfig.enableGeminiRequestLogging) {
        _logRequestDetails(requestBody, contextSummary);
      }

      final response = await http
          .post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      )
          .timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw TimeoutException('Request timed out after 30 seconds');
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Log successful response
        if (ContextConfig.enableResponseLogging) {
          _logResponse(data, response.statusCode);
        }

        if (data['candidates'] != null &&
            data['candidates'].isNotEmpty &&
            data['candidates'][0]['content'] != null &&
            data['candidates'][0]['content']['parts'] != null &&
            data['candidates'][0]['content']['parts'].isNotEmpty) {
          final responseText = data['candidates'][0]['content']['parts'][0]
                  ['text'] ??
              'Xin lỗi, tôi không thể tạo phản hồi. Vui lòng thử lại.';

          if (ContextConfig.enableGeminiRequestLogging) {
            print('✅ [GEMINI] Response received successfully');
            print(
                '📝 Response length: ${responseText.length} chars (~${TokenManager.estimateTokenCount(responseText)} tokens)');
            print(
                '🔚 ==================== REQUEST COMPLETED ====================\n');
          }

          return responseText;
        } else {
          throw GeminiException('Định dạng phản hồi không hợp lệ từ Gemini API',
              type: GeminiErrorType.invalidResponse);
        }
      } else if (response.statusCode == 429) {
        print('❌ [GEMINI] Quota exceeded - Status: ${response.statusCode}');
        print('🔚 ==================== REQUEST FAILED ====================\n');
        throw GeminiException('Đã vượt quá giới hạn API. Vui lòng thử lại sau.',
            type: GeminiErrorType.quotaExceeded);
      } else if (response.statusCode == 400) {
        final errorData = _parseErrorData(response.body);
        print('❌ [GEMINI] Bad request - Status: ${response.statusCode}');
        print('📄 Error details: ${errorData['message'] ?? 'Unknown error'}');
        print('🔚 ==================== REQUEST FAILED ====================\n');
        throw GeminiException(
            'Yêu cầu không hợp lệ: ${errorData['message'] ?? 'Lỗi không xác định'}',
            type: GeminiErrorType.badRequest);
      } else if (response.statusCode >= 500) {
        print('❌ [GEMINI] Server error - Status: ${response.statusCode}');
        print('🔚 ==================== REQUEST FAILED ====================\n');
        throw GeminiException('Lỗi máy chủ. Vui lòng thử lại sau.',
            type: GeminiErrorType.serverError);
      } else {
        final errorData = _parseErrorData(response.body);
        print('❌ [GEMINI] API error - Status: ${response.statusCode}');
        print('📄 Error details: ${errorData['message'] ?? 'Unknown error'}');
        print('🔚 ==================== REQUEST FAILED ====================\n');
        throw GeminiException(
            'Lỗi API: ${errorData['message'] ?? 'Lỗi không xác định'}',
            type: GeminiErrorType.apiError);
      }
    } on TimeoutException {
      print('⏰ [GEMINI] Request timeout after 30 seconds');
      print('🔚 ==================== REQUEST FAILED ====================\n');
      throw GeminiException(
          'Yêu cầu quá thời gian. Vui lòng kiểm tra kết nối mạng và thử lại.',
          type: GeminiErrorType.timeout);
    } on SocketException {
      print('🌐 [GEMINI] Network error - No internet connection');
      print('🔚 ==================== REQUEST FAILED ====================\n');
      throw GeminiException(
          'Không có kết nối internet. Vui lòng kiểm tra mạng.',
          type: GeminiErrorType.networkError);
    } on HttpException {
      print('🌐 [GEMINI] HTTP error occurred');
      print('🔚 ==================== REQUEST FAILED ====================\n');
      throw GeminiException('Lỗi HTTP xảy ra. Vui lòng thử lại.',
          type: GeminiErrorType.networkError);
    } on FormatException {
      throw GeminiException('Định dạng phản hồi không hợp lệ từ máy chủ.',
          type: GeminiErrorType.invalidResponse);
    } on GeminiException {
      rethrow;
    } catch (e) {
      throw GeminiException('Không thể tạo phản hồi: ${e.toString()}',
          type: GeminiErrorType.unknown);
    }
  }

  List<Map<String, dynamic>> _formatConversationHistory(
      List<Map<String, dynamic>> messages) {
    return messages.map((message) {
      String role = message['type'] == 'user' ? 'user' : 'model';
      return {
        'role': role,
        'parts': [
          {'text': message['content']}
        ]
      };
    }).toList();
  }

  Map<String, dynamic> _parseErrorData(String body) {
    try {
      final data = jsonDecode(body);
      return data['error'] ?? {};
    } catch (e) {
      return {};
    }
  }

  /// Stream generate content with real-time responses
  Stream<String> streamGenerateContent(
    String prompt, {
    List<Message>? messages,
    List<Map<String, dynamic>>? conversationHistory,
  }) async* {
    try {
      final apiKey = dotenv.env['GEMINI_API_KEY'];
      if (apiKey == null || apiKey.trim().isEmpty) {
        throw const GeminiException(
          'Chưa cấu hình GEMINI_API_KEY trong file .env',
          type: GeminiErrorType.badRequest,
        );
      }

      final url =
          '$_baseUrl/models/$_model:streamGenerateContent?alt=sse&key=$apiKey';

      List<Map<String, dynamic>> contents = [];
      String? contextSummary;

      if (messages != null) {
        final context =
            TokenManager.manageConversationContext(messages, prompt);
        contents.addAll(context['history'] as List<Map<String, dynamic>>);
        contextSummary = context['summary'];

        // Log strategy information
        if (ContextConfig.enableGeminiRequestLogging) {
          logStrategyInfo(context, prompt);
        }
      } else if (conversationHistory != null &&
          conversationHistory.isNotEmpty) {
        contents.addAll(conversationHistory);
        print(
            '🔄 [GEMINI] Using provided conversation history: ${conversationHistory.length} messages');
      }

      if (contextSummary != null && contextSummary.isNotEmpty) {
        contents.insert(0, {
          'role': 'user',
          'parts': [
            {'text': contextSummary}
          ]
        });
      }

      contents.add({
        'role': 'user',
        'parts': [
          {'text': prompt}
        ]
      });

      final requestBody = {
        'contents': contents,
        'generationConfig': {
          'temperature': 0.7,
          'topK': 40,
          'topP': 0.95,
          'maxOutputTokens': 8192,
          'stopSequences': [],
        },
        'safetySettings': [
          {
            'category': 'HARM_CATEGORY_HARASSMENT',
            'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
          },
          {
            'category': 'HARM_CATEGORY_HATE_SPEECH',
            'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
          },
          {
            'category': 'HARM_CATEGORY_SEXUALLY_EXPLICIT',
            'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
          },
          {
            'category': 'HARM_CATEGORY_DANGEROUS_CONTENT',
            'threshold': 'BLOCK_MEDIUM_AND_ABOVE'
          }
        ]
      };

      // Log request details
      if (ContextConfig.enableGeminiRequestLogging) {
        _logRequestDetails(requestBody, contextSummary);
      }

      final request = http.Request('POST', Uri.parse(url));
      request.headers.addAll({
        'Content-Type': 'application/json',
        'Accept': 'text/event-stream',
        'Cache-Control': 'no-cache',
      });
      request.body = jsonEncode(requestBody);

      final client = http.Client();
      final streamedResponse = await client.send(request);

      if (streamedResponse.statusCode != 200) {
        final responseBody = await streamedResponse.stream.bytesToString();
        final errorData = _parseErrorData(responseBody);

        if (streamedResponse.statusCode == 429) {
          print(
              '❌ [GEMINI] Quota exceeded - Status: ${streamedResponse.statusCode}');
          throw GeminiException(
              'Đã vượt quá giới hạn API. Vui lòng thử lại sau.',
              type: GeminiErrorType.quotaExceeded);
        } else if (streamedResponse.statusCode == 400) {
          print(
              '❌ [GEMINI] Bad request - Status: ${streamedResponse.statusCode}');
          throw GeminiException(
              'Yêu cầu không hợp lệ: ${errorData['message'] ?? 'Lỗi không xác định'}',
              type: GeminiErrorType.badRequest);
        } else if (streamedResponse.statusCode >= 500) {
          print(
              '❌ [GEMINI] Server error - Status: ${streamedResponse.statusCode}');
          throw GeminiException('Lỗi máy chủ. Vui lòng thử lại sau.',
              type: GeminiErrorType.serverError);
        } else {
          print(
              '❌ [GEMINI] API error - Status: ${streamedResponse.statusCode}');
          throw GeminiException(
              'Lỗi API: ${errorData['message'] ?? 'Lỗi không xác định'}',
              type: GeminiErrorType.apiError);
        }
      }

      await for (final chunk
          in streamedResponse.stream.transform(utf8.decoder)) {
        final lines = chunk.split('\n');

        for (final line in lines) {
          if (line.startsWith('data: ')) {
            final data = line.substring(6).trim();
            if (data.isEmpty || data == '[DONE]') continue;

            try {
              final jsonData = jsonDecode(data);

              if (jsonData['candidates'] != null &&
                  jsonData['candidates'].isNotEmpty &&
                  jsonData['candidates'][0]['content'] != null &&
                  jsonData['candidates'][0]['content']['parts'] != null &&
                  jsonData['candidates'][0]['content']['parts'].isNotEmpty) {
                final text =
                    jsonData['candidates'][0]['content']['parts'][0]['text'];
                if (text != null && text.isNotEmpty) {
                  yield text;
                }
              }
            } catch (e) {
              // Skip malformed JSON chunks
              continue;
            }
          }
        }
      }

      client.close();

      if (ContextConfig.enableGeminiRequestLogging) {
        print('✅ [GEMINI] Streaming completed successfully');
        print(
            '🔚 ==================== STREAMING COMPLETED ====================\n');
      }
    } on TimeoutException {
      print('⏰ [GEMINI] Request timeout');
      throw GeminiException(
          'Yêu cầu quá thời gian. Vui lòng kiểm tra kết nối mạng và thử lại.',
          type: GeminiErrorType.timeout);
    } on SocketException {
      print('🌐 [GEMINI] Network error - No internet connection');
      throw GeminiException(
          'Không có kết nối internet. Vui lòng kiểm tra mạng.',
          type: GeminiErrorType.networkError);
    } on HttpException {
      print('🌐 [GEMINI] HTTP error occurred');
      throw GeminiException('Lỗi HTTP xảy ra. Vui lòng thử lại.',
          type: GeminiErrorType.networkError);
    } on FormatException {
      throw GeminiException('Định dạng phản hồi không hợp lệ từ máy chủ.',
          type: GeminiErrorType.invalidResponse);
    } on GeminiException {
      rethrow;
    } catch (e) {
      throw GeminiException('Không thể tạo phản hồi: ${e.toString()}',
          type: GeminiErrorType.unknown);
    }
  }

  Future<bool> testConnection() async {
    try {
      await generateContent('Hello');
      return true;
    } catch (e) {
      return false;
    }
  }
}

class GeminiException implements Exception {
  final String message;
  final GeminiErrorType type;
  final String? details;

  const GeminiException(this.message, {required this.type, this.details});

  @override
  String toString() => message;

  String get userFriendlyMessage {
    switch (type) {
      case GeminiErrorType.networkError:
        return 'Lỗi kết nối mạng. Vui lòng kiểm tra internet và thử lại.';
      case GeminiErrorType.timeout:
        return 'Yêu cầu quá thời gian. Vui lòng thử lại.';
      case GeminiErrorType.quotaExceeded:
        return 'Đã vượt quá giới hạn sử dụng. Vui lòng thử lại sau.';
      case GeminiErrorType.badRequest:
        return 'Yêu cầu không hợp lệ. Vui lòng thử với nội dung khác.';
      case GeminiErrorType.serverError:
        return 'Lỗi máy chủ tạm thời. Vui lòng thử lại sau vài phút.';
      case GeminiErrorType.invalidResponse:
        return 'Phản hồi không hợp lệ từ AI. Vui lòng thử lại.';
      case GeminiErrorType.apiError:
      case GeminiErrorType.unknown:
      default:
        return 'Có lỗi xảy ra. Vui lòng thử lại sau.';
    }
  }
}

/// Log detailed strategy information
void logStrategyInfo(Map<String, dynamic> context, String prompt) {
  if (!ContextConfig.enableGeminiRequestLogging) return;
  final strategy = context['strategy'];
  final strategyInfo = context['strategyInfo'] as Map<String, dynamic>;
  final tokenUsage = context['tokenUsage'] as Map<String, dynamic>;
  final history = context['history'] as List<Map<String, dynamic>>;
  final summary = context['summary'] as String?;

  print(
      '\n🎯 ==================== GEMINI REQUEST STRATEGY ====================');
  print('📋 Strategy: $strategy');
  print('📝 Description: ${strategyInfo['description'] ?? 'N/A'}');
  print('📊 Message Count: ${strategyInfo['messageCount'] ?? 0}');
  print('🔢 Recent Count: ${strategyInfo['recentCount'] ?? 'N/A'}');
  print('📄 Summarized Count: ${strategyInfo['summarizedCount'] ?? 'N/A'}');
  print(
      '🎯 Token Usage Percent: ${strategyInfo['tokenUsagePercent'] ?? 'N/A'}%');

  print('\n💾 TOKEN USAGE DETAILS:');
  print('  • Prompt Tokens: ${tokenUsage['promptTokens']}');
  print('  • History Tokens: ${tokenUsage['historyTokens']}');
  print('  • Summary Tokens: ${tokenUsage['summaryTokens'] ?? 0}');
  print('  • Total Input Tokens: ${tokenUsage['totalInputTokens']}');
  print('  • Available Budget: ${tokenUsage['availableBudget']}');
  print('  • Efficiency: ${tokenUsage['efficiency']}%');
  print(
      '  • Usage Ratio: ${((tokenUsage['totalInputTokens'] as int) / (tokenUsage['availableBudget'] as int) * 100).toStringAsFixed(1)}%');

  print('\n📚 CONTEXT COMPOSITION:');
  print('  • History Messages: ${history.length}');
  print('  • Has Summary: ${summary != null && summary.isNotEmpty}');
  if (summary != null && summary.isNotEmpty) {
    print(
        '  • Summary Length: ${summary.length} chars (${TokenManager.estimateTokenCount(summary)} tokens)');
    print(
        '  • Summary Preview: ${summary.length > 100 ? '${summary.substring(0, 100)}...' : summary}');
  }

  print(
      '  • Prompt Length: ${prompt.length} chars (${TokenManager.estimateTokenCount(prompt)} tokens)');
  print(
      '  • Prompt Preview: ${prompt.length > 100 ? '${prompt.substring(0, 100)}...' : prompt}');
  print('================================================================\n');
}

/// Log request details sent to Gemini API
void _logRequestDetails(
    Map<String, dynamic> requestBody, String? contextSummary) {
  if (!ContextConfig.enableGeminiRequestLogging) return;
  final contents = requestBody['contents'] as List<Map<String, dynamic>>;
  final generationConfig =
      requestBody['generationConfig'] as Map<String, dynamic>;

  print('🚀 ==================== GEMINI API REQUEST ====================');
  print('📡 Model: 2.0-flash');
  print('🔧 Generation Config:');
  print('  • Temperature: ${generationConfig['temperature']}');
  print('  • Top K: ${generationConfig['topK']}');
  print('  • Top P: ${generationConfig['topP']}');
  print('  • Max Output Tokens: ${generationConfig['maxOutputTokens']}');

  print('\n📨 Request Contents (${contents.length} parts):');
  for (int i = 0; i < contents.length; i++) {
    final content = contents[i];
    final role = content['role'];
    final text = content['parts'][0]['text'] as String;
    final tokenCount = TokenManager.estimateTokenCount(text);

    String contentType = '';
    if (i == 0 && contextSummary != null && contextSummary.isNotEmpty) {
      contentType = ' [SUMMARY]';
    } else if (role == 'user' && i == contents.length - 1) {
      contentType = ' [CURRENT PROMPT]';
    } else {
      contentType = ' [HISTORY]';
    }

    print('  ${i + 1}. Role: $role$contentType');
    print('     Length: ${text.length} chars (~$tokenCount tokens)');
    print(
        '     Preview: ${text.length > 150 ? '${text.substring(0, 150)}...' : text}');
    print('');
  }

  final totalRequestTokens = contents
      .map((c) =>
          TokenManager.estimateTokenCount(c['parts'][0]['text'] as String))
      .fold<int>(0, (sum, tokens) => sum + tokens);

  print('📊 Total Request Tokens: ~$totalRequestTokens');
  print('================================================================\n');
}

/// Log response details from Gemini API
void _logResponse(Map<String, dynamic> data, int statusCode) {
  if (!ContextConfig.enableResponseLogging) return;
  print('📨 ==================== GEMINI API RESPONSE ====================');
  print('🔢 Status Code: $statusCode');

  if (data['candidates'] != null && data['candidates'].isNotEmpty) {
    final candidates = data['candidates'] as List;
    print('🎯 Candidates: ${candidates.length}');

    for (int i = 0; i < candidates.length; i++) {
      final candidate = candidates[i];
      print('  Candidate ${i + 1}:');

      if (candidate['finishReason'] != null) {
        print('    • Finish Reason: ${candidate['finishReason']}');
      }

      if (candidate['safetyRatings'] != null) {
        final safetyRatings = candidate['safetyRatings'] as List;
        print('    • Safety Ratings: ${safetyRatings.length} categories');
      }

      if (candidate['content'] != null &&
          candidate['content']['parts'] != null &&
          candidate['content']['parts'].isNotEmpty) {
        final text = candidate['content']['parts'][0]['text'] as String;
        final tokenCount = TokenManager.estimateTokenCount(text);
        print(
            '    • Response Length: ${text.length} chars (~$tokenCount tokens)');
        print(
            '    • Response Preview: ${text.length > 200 ? '${text.substring(0, 200)}...' : text}');
      }
    }
  }

  if (data['usageMetadata'] != null) {
    final usage = data['usageMetadata'];
    print('\n📊 USAGE METADATA:');
    if (usage['promptTokenCount'] != null) {
      print('  • Prompt Token Count: ${usage['promptTokenCount']}');
    }
    if (usage['candidatesTokenCount'] != null) {
      print('  • Candidates Token Count: ${usage['candidatesTokenCount']}');
    }
    if (usage['totalTokenCount'] != null) {
      print('  • Total Token Count: ${usage['totalTokenCount']}');
    }
  }

  print('================================================================\n');
}

enum GeminiErrorType {
  networkError,
  timeout,
  quotaExceeded,
  badRequest,
  serverError,
  invalidResponse,
  apiError,
  unknown,
}
