// lib/gemini_page.dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:ai_sidekick/chat_message.dart';
import 'package:flutter/material.dart';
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
  bool _isLoading = false;

  // Regular expression to detect image URLs
  final _imageUrlRegex = RegExp(r'(https?://\S+\.(?:png|jpg|jpeg|webp))');

  Future<void> _sendMessage() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) return;

    _promptController.clear();
    setState(() {
      _isLoading = true;
      // Add user message to chat
      _messages.add(ChatMessage(type: MessageType.text, sender: MessageSender.user, text: prompt));
    });

    // Check if the prompt contains an image URL
    final match = _imageUrlRegex.firstMatch(prompt);

    try {
      if (match != null) {
        final imageUrl = match.group(0)!;
        // Add user's image to chat
        setState(() {
          _messages.add(ChatMessage(type: MessageType.image, sender: MessageSender.user, imageUrl: imageUrl));
        });

        // Call the new image transformation service
        final Map<String, dynamic> transformResult = await _geminiService.transformImage(imageUrl);
        final Uint8List transformedImageBytes = transformResult['imageBytes'];
        final String transformationPrompt = transformResult['prompt'];

        setState(() {
          // Add Gemini's response text
          _messages.add(ChatMessage(type: MessageType.text, sender: MessageSender.gemini, text: transformationPrompt));
          // Add Gemini's transformed image to chat
          _messages.add(ChatMessage(type: MessageType.image, sender: MessageSender.gemini, imageBytes: transformedImageBytes));
        });
      } else {
        // Handle text-based prompts as before
        final String responseJson = await _geminiService.getAsciiArt(prompt);
        final responseData = jsonDecode(responseJson);

        if (responseData.containsKey('error')) {
          throw Exception(responseData['error']);
        }

        setState(() {
          _messages.add(ChatMessage(type: MessageType.text, sender: MessageSender.gemini, text: responseData['content'] ?? 'No content'));
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(type: MessageType.text, sender: MessageSender.gemini, text: "Error: ${e.toString()}"));
      });
    } finally {
      setState(() {
        _isLoading = false;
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
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              reverse: true, // To show latest messages at the bottom
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[_messages.length - 1 - index];
                return _buildMessageBubble(message);
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            ),
          _buildChatInput(),
        ],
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
          color: isUser ? Colors.blue[100] : Colors.grey[200],
          borderRadius: BorderRadius.circular(16.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.type == MessageType.text)
              Text(message.text!)
            else if (message.imageUrl != null)
              Image.network(message.imageUrl!)
            else if (message.imageBytes != null)
              Image.memory(message.imageBytes!)
          ],
        ),
      ),
    );
  }

  Widget _buildChatInput() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _promptController,
              decoration: const InputDecoration(
                hintText: 'Enter a prompt or image URL...',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8.0),
          IconButton(
            icon: const Icon(Icons.send),
            onPressed: _isLoading ? null : _sendMessage,
          ),
        ],
      ),
    );
  }
}
