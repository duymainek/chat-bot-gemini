import 'dart:io';
import 'lib/services/gemini_service.dart';
import 'lib/models/message.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  // Load environment variables
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    print('Warning: Could not load .env file: $e');
  }

  final geminiService = GeminiService();

  print('Testing streaming functionality...');
  print('Prompt: "Tell me a short story about a robot"');
  print('Response:');
  print('---');

  String fullResponse = '';
  try {
    await for (final chunk in geminiService.streamGenerateContent(
      'Tell me a short story about a robot',
    )) {
      fullResponse += chunk;
      // Print each chunk as it comes
      stdout.write(chunk);
      // Add a small delay to see the streaming effect
      await Future.delayed(Duration(milliseconds: 50));
    }

    print('\n---');
    print('Streaming completed!');
    print('Total response length: ${fullResponse.length} characters');
  } catch (e) {
    print('Error during streaming: $e');
  }
}
