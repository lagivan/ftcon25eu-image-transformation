// lib/gemini_service.dart
import 'dart:math';
import 'dart:typed_data';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:http/http.dart' as http;
import 'package:ai_sidekick/image_tool.dart';

class GeminiService {
  late final GenerativeModel _asciiArtModel;
  late final GenerativeModel _multimodalModel;

  // Add a list of transformation prompts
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
    // 1. Define a universal JSON schema for all responses
    final responseSchema = Schema.object(
      properties: {
        'title': Schema.string(description: "A creative, short title for the content."),
        'content': Schema.string(description: "The main generated content (e.g., ASCII art or image description)."),
      },
    );

    // 2. Create a single generation config to enforce JSON output
    final config = GenerationConfig(
      responseMimeType: 'application/json',
      responseSchema: responseSchema,
    );

    // 3. Initialize the ASCII art model with the config
    _asciiArtModel = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-2.5-flash-image-preview',
      systemInstruction: Content.system('You are an ASCII art converter. You must respond in JSON format that adheres to the provided schema, providing a title and the ASCII art as content.'),
      generationConfig: config,
    );

    // 4. Initialize the multimodal model with a different config for image output
    _multimodalModel = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-2.5-flash-image-preview',
      // For image transformation, we expect image data back, not JSON.
    );
  }

  Future<String> getAsciiArt(String prompt) async {
    try {
      final response = await _asciiArtModel.generateContent([Content.text(prompt)]);
      // Return the raw JSON string
      return response.text ?? '{"error": "No response from model"}';
    } catch (e) {
      return '{"error": "${e.toString()}"}';
    }
  }

  Future<String> describeImage(String imageUrl) async {
    try {
      final http.Response response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        return '{"error": "Failed to load image from URL."}';
      }

      final Uint8List imageBytes = response.bodyBytes;

      final content = [
        Content.multi([
          // Update the text part to ask for JSON
          TextPart('Describe this image in detail. You must respond in JSON format that adheres to the provided schema, providing a title and the description as content.'),
          InlineDataPart('image/jpeg', imageBytes),
        ])
      ];

      // Re-use the multimodal model but expect a text (JSON) response here
      final modelResponse = await FirebaseAI.googleAI().generativeModel(
        model: 'gemini-2.5-flash-image-preview',
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: Schema.object(
            properties: {
              'title': Schema.string(description: "A creative, short title for the content."),
              'content': Schema.string(description: "The main generated content (e.g., ASCII art or image description)."),
            },
          ),
        ),
      ).generateContent(content);

      // Return the raw JSON string
      return modelResponse.text ?? '{"error": "Could not describe the image."}';
    } catch (e) {
      return '{"error": "Error analyzing image: ${e.toString()}"}';
    }
  }

  // New method to transform an image
  Future<Map<String, dynamic>> transformImage(String imageUrl, ImageTool tool) async {
    try {
      final http.Response httpResponse = await http.get(Uri.parse(imageUrl));
      if (httpResponse.statusCode != 200) {
        throw Exception('Failed to load image from URL.');
      }
      final Uint8List imageBytes = httpResponse.bodyBytes;

      String transformationPrompt;
      switch (tool) {
        case ImageTool.random:
          transformationPrompt = _transformationPrompts[Random().nextInt(_transformationPrompts.length)];
          break;
        case ImageTool.superhero:
          transformationPrompt = 'Your task is to transform an image. Identify the living being in the user\'s image and redraw them as a superhero. The output should be the new image.';
          break;
      }

      final fullPrompt = '$transformationPrompt Also, tell me the dominant hex color of the new image.';

      final content = [
        Content.multi([
          TextPart(fullPrompt),
          InlineDataPart('image/jpeg', imageBytes),
        ])
      ];

      final modelResponse = await _multimodalModel.generateContent(content);

      // Extract the image data and text from the response
      final inlineData = modelResponse.candidates.first.content.parts
          .whereType<InlineDataPart>()
          .firstOrNull;
      final colorPart = modelResponse.candidates.first.content.parts
          .whereType<TextPart>()
          .firstOrNull;

      // Regex to find a hex color code
      final hexColorRegex = RegExp(r'#(?:[0-9a-fA-F]{3}){1,2}');
      final hexColor = colorPart != null ? hexColorRegex.firstMatch(colorPart.text)?.group(0) : null;

      if (inlineData != null) {
        return {
          'imageBytes': inlineData.bytes,
          'prompt': transformationPrompt, // Return the original prompt
          'fullPrompt': fullPrompt, // Return the full prompt sent to the model
          'color': hexColor, // Return the extracted color
        };
      } else {
        throw Exception('Model did not return an image.');
      }
    } catch (e) {
      throw Exception('Error transforming image: ${e.toString()}');
    }
  }
}