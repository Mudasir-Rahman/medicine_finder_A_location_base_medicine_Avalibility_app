import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:rx_locator/core/keys/app_secret.dart';
import 'package:rx_locator/core/constant/app_color.dart';

class AiAssistantPage extends StatefulWidget {
  const AiAssistantPage({super.key});

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  late GenerativeModel _model;
  late ChatSession _chat;
  final TextEditingController _controller = TextEditingController();
  final List<_Message> _messages = [];
  bool _sending = false;
  final List<String> _modelCandidates = [
    'gemini-2.5-flash',
    'gemini-1.5-flash-latest',
    'gemini-1.5-pro-latest',
  ];
  int _modelIndex = 0;

  void _initModel() {
    _model = GenerativeModel(model: _modelCandidates[_modelIndex], apiKey: GeminiKeys.apiKey);
    _chat = _model.startChat();
  }

  @override
  void initState() {
    super.initState();
    _initModel();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _messages.add(_Message.role('You', text));
      _controller.clear();
    });
    try {
      final response = await _chat.sendMessage(Content.text(text));
      final reply = response.text ?? '(no response)';
      setState(() {
        _messages.add(_Message.role('Assistant', reply));
      });
    } catch (e) {
      final err = e.toString();
      final isModelIssue = err.contains('not found') || err.contains('not supported');
      if (isModelIssue && _modelIndex + 1 < _modelCandidates.length) {
        _modelIndex += 1;
        _initModel();
        try {
          final response = await _chat.sendMessage(Content.text(text));
          final reply = response.text ?? '(no response)';
          setState(() {
            _messages.add(_Message.role('Assistant', reply));
          });
        } catch (e2) {
          setState(() {
            _messages.add(_Message.role('Assistant', 'Error: $e2'));
          });
        }
      } else {
        setState(() {
          _messages.add(_Message.role('Assistant', 'Error: $e'));
        });
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant'),
        backgroundColor: AppColor.kPatientPrimary,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                final isMe = m.author == 'You';
                return Align(
                  alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(12),
                    constraints: const BoxConstraints(maxWidth: 600),
                    decoration: BoxDecoration(
                      color: isMe ? AppColor.kPatientPrimary.withOpacity(0.1) : Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.author,
                          style: TextStyle(
                            fontSize: 12,
                            color: isMe ? AppColor.kPatientPrimary : Colors.grey[700],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(m.text),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        hintText: 'Ask me anything... ',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send),
                    label: const Text('Send'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColor.kPatientPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message {
  final String author;
  final String text;
  _Message.role(this.author, this.text);
}
