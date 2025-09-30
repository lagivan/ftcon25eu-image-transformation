// lib/gemini_service.dart
import 'dart:typed_data';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:http/http.dart' as http;
import 'package:mime/mime.dart';

class GeminiService {
  late final GenerativeModel _multimodalModel;

  GeminiService() {
    _multimodalModel = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-2.5-flash-image-preview',
    );
  }

  Future<Map<String, dynamic>> transformImage(String imageUrl, String prompt) async {
    try {
      final http.Response httpResponse = await http.get(Uri.parse(imageUrl));
      if (httpResponse.statusCode != 200) {
        throw Exception('Failed to load image from URL.');
      }
      final Uint8List imageBytes = httpResponse.bodyBytes;
      final mimeType = lookupMimeType(imageUrl, headerBytes: imageBytes) ?? 'image/jpeg';
      return await transformImageFromBytes(imageBytes, prompt, mimeType);
    } catch (e) {
      throw Exception('Error transforming image: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>> transformImageFromBytes(Uint8List imageBytes, String prompt, String mimeType) async {
    try {
      final content = [
        Content.multi([
          TextPart(prompt),
          InlineDataPart(mimeType, imageBytes),
        ])
      ];

      final modelResponse = await _multimodalModel.generateContent(content);

      final inlineData = modelResponse.candidates.first.content.parts
          .whereType<InlineDataPart>()
          .firstOrNull;

      if (inlineData != null) {
        return {
          'imageBytes': inlineData.bytes,
        };
      } else {
        throw Exception('Model did not return an image.');
      }
    } catch (e) {
      throw Exception('Error transforming image: ${e.toString()}');
    }
  }
}