// lib/gemini_service.dart
import 'package:firebase_ai/firebase_ai.dart';

class GeminiService {
  final model = FirebaseAI.googleAI().generativeModel(model: 'gemini-2.5-flash');

  Future<String> generateContent(String prompt) async {
    try {
      final response = await model.generateContent([Content.text(prompt)]);
      return response.text ?? 'No response received from Gemini.';
    } catch (e) {
      return 'Error: ${e.toString()}';
    }
  }
}