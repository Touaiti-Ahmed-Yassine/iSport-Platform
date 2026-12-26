import 'package:flutter/material.dart';

import '../services/faq_chat_service.dart';
import '../theme.dart';

class _FaqMessage {
  final String role;
  final String content;
  final bool isError;

  const _FaqMessage({
    required this.role,
    required this.content,
    this.isError = false,
  });

  bool get isUser => role == 'user';
}

class FaqChatScreen extends StatefulWidget {
  const FaqChatScreen({super.key});

  @override
  State<FaqChatScreen> createState() => _FaqChatScreenState();
}

class _FaqChatScreenState extends State<FaqChatScreen> {
  final FaqChatService _service = FaqChatService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  bool _isLoading = false;

  List<String> _suggestions = [
    'How do I create an account?',
    'How do I create an event?',
    'How do I join an event?',
    'How do I change my password?',
  ];

  final List<_FaqMessage> _messages = [
    const _FaqMessage(
      role: 'assistant',
      content: 'Hello! I am the iSport assistant. How can I help you?',
    ),
  ];

  @override
  void dispose() {
    _service.dispose();
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage([String? suggestedQuestion]) async {
    final question = (suggestedQuestion ?? _controller.text).trim();

    if (question.isEmpty || _isLoading) return;

    // Keep the previous conversation as context for the backend.
    final history = _messages
        .take(_messages.length)
        .toList()
        .reversed
        .take(10)
        .toList()
        .reversed
        .map((message) => {
              'role': message.role,
              'content': message.content,
            })
        .toList();

    setState(() {
      _controller.clear();
      _messages.add(
        _FaqMessage(role: 'user', content: question),
      );
      _isLoading = true;
      _suggestions = [];
    });

    _scrollToBottom();

    try {
      final result = await _service.sendQuestion(
        question: question,
        history: history,
      );

      if (!mounted) return;

      setState(() {
        _messages.add(
          _FaqMessage(
            role: 'assistant',
            content: result.answer.isNotEmpty
                ? result.answer
                : 'I could not generate an answer.',
          ),
        );
        _suggestions = result.suggestions;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _messages.add(
          _FaqMessage(
            role: 'assistant',
            content: error.toString().replaceFirst('FaqChatException: ', ''),
            isError: true,
          ),
        );
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                color: AppColors.lime,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Text(
                'i',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'iSport Assistant',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.circle, color: AppColors.lime, size: 8),
                    SizedBox(width: 5),
                    Text(
                      'Here to help',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              children: [
                const Center(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 22),
                    child: Text(
                      'ISPORT SUPPORT',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                ),
                ..._messages.map(_buildMessage),
                if (_isLoading) _buildTypingIndicator(),
                if (_suggestions.isNotEmpty && !_isLoading) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'QUICK QUESTIONS',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._suggestions.map(
                    (suggestion) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildSuggestion(suggestion),
                    ),
                  ),
                ],
              ],
            ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessage(_FaqMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: message.isUser
              ? AppColors.teal
              : message.isError
                  ? AppColors.dangerSoft
                  : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(message.isUser ? 14 : 3),
            bottomRight: Radius.circular(message.isUser ? 3 : 14),
          ),
          border: message.isUser
              ? null
              : Border.all(
                  color: message.isError
                      ? AppColors.danger.withValues(alpha: 0.25)
                      : AppColors.line,
                ),
        ),
        child: Text(
          message.content,
          style: TextStyle(
            color: message.isUser
                ? Colors.white
                : message.isError
                    ? AppColors.danger
                    : AppColors.ink,
            fontSize: 14,
            height: 1.55,
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestion(String suggestion) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: _isLoading ? null : () => _sendMessage(suggestion),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  suggestion,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: AppColors.limeInk,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(
          horizontal: 17,
          vertical: 15,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const SizedBox(
          width: 35,
          height: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _TypingDot(),
              _TypingDot(),
              _TypingDot(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        12,
        12,
        12 + MediaQuery.of(context).viewInsets.bottom * 0,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.line),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              minLines: 1,
              maxLines: 4,
              maxLength: 1000,
              enabled: !_isLoading,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
              decoration: InputDecoration(
                hintText: 'Ask me anything about iSport...',
                counterText: '',
                filled: true,
                fillColor: const Color(0xFFF8FAFB),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.line),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.line),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.teal,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 9),
          SizedBox(
            width: 48,
            height: 48,
            child: FilledButton(
              onPressed: _isLoading ? null : () => _sendMessage(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      size: 21,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingDot extends StatelessWidget {
  const _TypingDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
        color: AppColors.muted,
        shape: BoxShape.circle,
      ),
    );
  }
}
