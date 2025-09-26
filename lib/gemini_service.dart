// lib/gemini_service.dart
import 'dart:typed_data';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:http/http.dart' as http;

class GeminiService {
  // Model for our ASCII art converter
  final _asciiArtModel = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-2.5-flash',
    systemInstruction: Content.system('You are an ASCII art converter. Respond with only the ASCII art for the user\'s prompt, without any additional text or explanation.'),
  );

  // A separate model for general multimodal tasks
  final _multimodalModel = FirebaseAI.googleAI().generativeModel(model: 'gemini-2.5-flash');

  Future<String> getAsciiArt(String prompt) async {
    try {
      final response = await _asciiArtModel.generateContent([Content.text(prompt)]);
      return response.text ?? 'No response received from Gemini.';
    } catch (e) {
      return 'Error: ${e.toString()}';
    }
  }

  Future<String> describeImage(String imageUrl) async {
    try {
      final http.Response response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        return 'Failed to load image from URL.';
      }

      final Uint8List imageBytes = response.bodyBytes;

      final content = [
        Content.multi([
          TextPart('Describe this image in detail, including the main subject, setting, colors, and any visible text or objects.'),
          InlineDataPart('image/jpeg', imageBytes),
        ])
      ];

      final modelResponse = await _multimodalModel.generateContent(content);
      return modelResponse.text ?? 'Could not describe the image.';
    } catch (e) {
      return 'Error analyzing image: ${e.toString()}';
    }
  }
}