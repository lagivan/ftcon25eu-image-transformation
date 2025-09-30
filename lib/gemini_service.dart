// lib/gemini_service.dart
import 'dart:math';
import 'dart:typed_data';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:http/http.dart' as http;
import 'package:ai_sidekick/image_tool.dart';

class GeminiService {
  late final GenerativeModel _multimodalModel;

  final _transformationPrompts = [
    "Apply a vintage sepia tone to this image.",
    "Convert this image to a high-contrast black and white photo.",
    "Give this image a futuristic, neon-noir aesthetic.",
    "Reimagine this image in a vibrant, pop-art style.",
    "Make this image look like an oil painting.",
    "Apply a grainy, old film effect to this image.",
    "Transform this image into a pixel art version.",
  ];

  GeminiService() {
    _multimodalModel = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-2.5-flash-image-preview',
    );
  }

  Future<Map<String, dynamic>> transformImage(String imageUrl, ImageTool tool) async {
    try {
      final http.Response httpResponse = await http.get(Uri.parse(imageUrl));
      if (httpResponse.statusCode != 200) {
        throw Exception('Failed to load image from URL.');
      }
      final Uint8List imageBytes = httpResponse.bodyBytes;
      return await transformImageFromBytes(imageBytes, tool);
    } catch (e) {
      throw Exception('Error transforming image: ${e.toString()}');
    }
  }

  Future<Map<String, dynamic>> transformImageFromBytes(Uint8List imageBytes, ImageTool tool) async {
    try {
      String transformationPrompt;
      switch (tool) {
        case ImageTool.superhero:
          transformationPrompt = 'Your task is to transform an image. Identify the living being in the user\'s image and redraw them as a superhero. The output should be the new image.';
          break;
        case ImageTool.random:
          transformationPrompt = _transformationPrompts[Random().nextInt(_transformationPrompts.length)];
          break;
      }

      final fullPrompt = transformationPrompt;

      final content = [
        Content.multi([
          TextPart(fullPrompt),
          InlineDataPart('image/jpeg', imageBytes),
        ])
      ];

      final modelResponse = await _multimodalModel.generateContent(content);

      final inlineData = modelResponse.candidates.first.content.parts
          .whereType<InlineDataPart>()
          .firstOrNull;

      if (inlineData != null) {
        return {
          'imageBytes': inlineData.bytes,
          'prompt': transformationPrompt,
          'fullPrompt': fullPrompt,
        };
      } else {
        throw Exception('Model did not return an image.');
      }
    } catch (e) {
      throw Exception('Error transforming image: ${e.toString()}');
    }
  }
}
