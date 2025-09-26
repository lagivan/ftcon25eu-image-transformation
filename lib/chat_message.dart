// lib/chat_message.dart
import 'dart:typed_data';

enum MessageType { text, image, comparison }

enum MessageSender { user, gemini }

class ChatMessage {
  final MessageType type;
  final MessageSender sender;
  final String? text;
  final Uint8List? imageBytes;
  final String? imageUrl;

  // Fields for comparison view
  final String? originalImageUrl;
  final Uint8List? transformedImageBytes;
  final String? modelPrompt;

  ChatMessage({
    required this.type,
    required this.sender,
    this.text,
    this.imageBytes,
    this.imageUrl,
    this.originalImageUrl,
    this.transformedImageBytes,
    this.modelPrompt,
  }) : assert(
          (type == MessageType.text && text != null) ||
              (type == MessageType.image && (imageBytes != null || imageUrl != null)) ||
              (type == MessageType.comparison && originalImageUrl != null && transformedImageBytes != null && modelPrompt != null),
          'Correct data must be provided for each message type.',
        );
}
