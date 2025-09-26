// lib/chat_message.dart
import 'dart:typed_data';

enum MessageType { text, image }

enum MessageSender { user, gemini }

class ChatMessage {
  final MessageType type;
  final MessageSender sender;
  final String? text;
  final Uint8List? imageBytes;
  final String? imageUrl;

  ChatMessage({
    required this.type,
    required this.sender,
    this.text,
    this.imageBytes,
    this.imageUrl,
  }) : assert(
          (type == MessageType.text && text != null) ||
              (type == MessageType.image && (imageBytes != null || imageUrl != null)),
          'Text must be provided for text messages, and imageBytes or imageUrl for image messages.',
        );
}
