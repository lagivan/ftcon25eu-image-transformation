// lib/gemini_page.dart
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ai_sidekick/chat_message.dart';
import 'package:ai_sidekick/image_tool.dart';
import 'gemini_service.dart';

class MyGeminiPage extends StatefulWidget {
  const MyGeminiPage({super.key, required this.title});

  final String title;

  @override
  State<MyGeminiPage> createState() => _MyGeminiPageState();
}

class _MyGeminiPageState extends State<MyGeminiPage> {
  final TextEditingController _promptController = TextEditingController();
  final GeminiService _geminiService = GeminiService();
  final List<ChatMessage> _messages = [];
  ImageTool _selectedTool = ImageTool.random;
  final ImagePicker _picker = ImagePicker();

  final _imageUrlRegex = RegExp(r'(https?://\S+\.(?:png|jpg|jpeg|webp|avif))');

  final _transformationPrompts = [
    "Apply a vintage sepia tone to this image.",
    "Convert this image to a high-contrast black and white photo.",
    "Give this image a futuristic, neon-noir aesthetic.",
    "Reimagine this image in a vibrant, pop-art style.",
    "Make this image look like an oil painting.",
    "Apply a grainy, old film effect to this image.",
    "Transform this image into a pixel art version.",
  ];

  String _getPromptForTool(ImageTool tool) {
    switch (tool) {
      case ImageTool.superhero:
        return 'Your task is to transform an image. Identify the living being in the user\'s image and redraw them as a superhero. The output should be the new image.';
      case ImageTool.random:
        return _transformationPrompts[Random().nextInt(_transformationPrompts.length)];
    }
  }

  Future<void> _pickAndTransformImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    final prompt = _getPromptForTool(_selectedTool);
    final Uint8List imageBytes = await image.readAsBytes();

    final message = ChatMessage(
      type: MessageType.comparison,
      sender: MessageSender.gemini,
      originalImageBytes: imageBytes,
      modelPrompt: prompt,
      isLoading: true,
    );

    setState(() {
      _messages.add(message);
    });

    try {
      final mimeType = image.mimeType ?? 'image/jpeg';
      final transformResult = await _geminiService.transformImageFromBytes(imageBytes, prompt, mimeType);

      setState(() {
        message.isLoading = false;
        message.transformedImageBytes = transformResult['imageBytes'];
      });
    } catch (e) {
      setState(() {
        message.isLoading = false;
        message.errorMessage = e.toString();
      });
    }
  }

  Future<void> _sendMessage() async {
    final url = _promptController.text.trim();
    if (url.isEmpty) return;

    _promptController.clear();
    setState(() {
      _messages.add(ChatMessage(type: MessageType.text, sender: MessageSender.user, text: url));
    });

    final match = _imageUrlRegex.firstMatch(url);

    if (match != null) {
      final imageUrl = match.group(0)!;
      final prompt = _getPromptForTool(_selectedTool);

      final message = ChatMessage(
        type: MessageType.comparison,
        sender: MessageSender.gemini,
        originalImageUrl: imageUrl,
        modelPrompt: prompt,
        isLoading: true,
      );
      setState(() {
        _messages.add(message);
      });

      try {
        final transformResult = await _geminiService.transformImage(imageUrl, prompt);
        setState(() {
          message.isLoading = false;
          message.transformedImageBytes = transformResult['imageBytes'];
        });
      } catch (e) {
        setState(() {
          message.isLoading = false;
          message.errorMessage = e.toString();
        });
      }
    } else {
      setState(() {
        _messages.add(ChatMessage(
          type: MessageType.text,
          sender: MessageSender.gemini,
          text: 'Please provide a valid image URL.',
        ));
      });
    }
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.grey[200],
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: Text(widget.title),
        ),
        body: Column(
          children: [
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  reverse: false,
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    return _buildMessageBubble(message);
                  },
                ),
              ),
            ),
            _buildToolPalette(),
            _buildChatInput(),
          ],
        ),
      );
  }

  Widget _buildToolPalette() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: Wrap(
        spacing: 8.0,
        children: ImageTool.values.map((tool) {
          return FilterChip(
            label: Text(tool.name[0].toUpperCase() + tool.name.substring(1)),
            selected: _selectedTool == tool,
            onSelected: (selected) {
              if (selected) {
                setState(() {
                  _selectedTool = tool;
                });
              }
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isUser = message.sender == MessageSender.user;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4.0),
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: isUser ? Colors.blue[100] : Colors.white,
          borderRadius: BorderRadius.circular(16.0),
        ),
        child: _buildMessageContent(message),
      ),
    );
  }

  Widget _buildMessageContent(ChatMessage message) {
    switch (message.type) {
      case MessageType.text:
        return Text(message.text!);
      case MessageType.image:
        if (message.imageUrl != null) return Image.network(message.imageUrl!);
        if (message.imageBytes != null) return Image.memory(message.imageBytes!);
        return const SizedBox.shrink();
      case MessageType.comparison:
        Widget transformedContent;
        if (message.isLoading) {
          transformedContent = const Center(child: CircularProgressIndicator());
        } else if (message.errorMessage != null) {
          transformedContent = Text(message.errorMessage!, style: const TextStyle(color: Colors.red));
        } else if (message.transformedImageBytes != null) {
          transformedContent = Image.memory(message.transformedImageBytes!);
        } else {
          transformedContent = const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Model Prompt:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(message.modelPrompt ?? '', style: const TextStyle(fontStyle: FontStyle.italic)),
            const SizedBox(height: 8),
            const Text('Original vs. Transformed', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: message.originalImageBytes != null
                      ? Image.memory(message.originalImageBytes!)
                      : Image.network(message.originalImageUrl!),
                ),
                const SizedBox(width: 8),
                Expanded(child: transformedContent),
              ],
            ),
          ],
        );
    }
  }

  Widget _buildChatInput() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.add_photo_alternate_outlined),
            onPressed: _pickAndTransformImage,
          ),
          Expanded(
            child: TextField(
              controller: _promptController,
              decoration: const InputDecoration(
                hintText: 'Paste the image URL...',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8.0),
          IconButton(
            icon: const Icon(Icons.send),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
}
