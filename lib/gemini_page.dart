// lib/gemini_page.dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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
  bool _isLoading = false;
  Color _backgroundColor = Colors.white;
  ImageTool _selectedTool = ImageTool.random; // State for selected tool

  final _imageUrlRegex = RegExp(r'(https?://\S+\.(?:png|jpg|jpeg|webp))');

  Color _colorFromHex(String hexColor) {
    hexColor = hexColor.toUpperCase().replaceAll('#', '');
    if (hexColor.length == 6) {
      hexColor = 'FF' + hexColor;
    }
    return Color(int.parse(hexColor, radix: 16));
  }

  Future<void> _sendMessage() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) return;

    _promptController.clear();
    setState(() {
      _isLoading = true;
      _messages.add(ChatMessage(type: MessageType.text, sender: MessageSender.user, text: prompt));
    });

    final match = _imageUrlRegex.firstMatch(prompt);

    try {
      if (match != null) {
        final imageUrl = match.group(0)!;

        final Map<String, dynamic> transformResult = await _geminiService.transformImage(imageUrl, _selectedTool);
        final Uint8List? transformedImageBytes = transformResult['imageBytes'];
        final String? fullPrompt = transformResult['fullPrompt'];
        final String? hexColor = transformResult['color'];

        setState(() {
          if (transformedImageBytes != null && fullPrompt != null) {
            _messages.add(ChatMessage(
              type: MessageType.comparison,
              sender: MessageSender.gemini,
              originalImageUrl: imageUrl,
              transformedImageBytes: transformedImageBytes,
              modelPrompt: fullPrompt,
            ));
          }
          if (hexColor != null) {
            _backgroundColor = _colorFromHex(hexColor);
          }
        });
      } else {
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
    return AnimatedContainer(
      duration: const Duration(seconds: 1),
      color: _backgroundColor,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: Text(widget.title),
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(16.0),
                reverse: true,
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
            _buildToolPalette(), // Add tool palette
            _buildChatInput(),
          ],
        ),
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
          color: isUser ? Colors.blue[100] : Colors.grey[200],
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
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Original vs. Transformed', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Image.network(message.originalImageUrl!)),
                const SizedBox(width: 8),
                Expanded(child: Image.memory(message.transformedImageBytes!)),
              ],
            ),
            const SizedBox(height: 8),
            const Text('Model Prompt:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(message.modelPrompt!, style: const TextStyle(fontStyle: FontStyle.italic)),
          ],
        );
    }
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