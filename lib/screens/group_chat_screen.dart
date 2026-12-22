import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_model.dart';
import '../providers/auth_provider.dart';
import '../services/chat_service.dart';
class GroupChatScreen extends StatefulWidget {
  /// The course document ID. It is the shared chat room ID.
  final String courseId;
  final String courseName;

  const GroupChatScreen({
    super.key,
    required this.courseId,
    required this.courseName,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _controller = TextEditingController();
  final _service = ChatService();
  late final Stream<List<ChatModel>> _messages =
      _service.getMessagesStream(widget.courseId);
  bool _busy = false;

  String? get _name => context.read<AuthProvider>().user?.name;

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on FormatException catch (e) {
      _toast(e.message);
    } on FirebaseException catch (e) {
      _toast(e.code == 'permission-denied'
          ? 'Not allowed. Check the Firebase rules for chats.'
          : 'Could not send. Please try again.');
    } catch (_) {
      _toast('Could not send. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendText() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    await _run(() => _service.sendTextMessage(
          chatId: widget.courseId,
          text: text,
          senderName: _name,
        ));
  }

  Future<void> _sendImage() => _run(() => _service.sendImageMessage(
        chatId: widget.courseId,
        senderName: _name,
      ));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2FF),
      appBar: AppBar(
        title: Text(widget.courseName),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatModel>>(
              stream: _messages,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Could not load messages. Check your connection and the Firebase rules.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snap.data!;
                if (items.isEmpty) {
                  return const Center(child: Text('No messages yet. Say hi!'));
                }
                return ListView.builder(
                  reverse: true, // newest first from Firestore
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, i) =>
                      _Bubble(message: items[i], mine: items[i].senderId == myUid),
                );
              },
            ),
          ),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Send photo',
                    onPressed: _busy ? null : _sendImage,
                    icon: const Icon(Icons.image_outlined,
                        color: Color(0xFF56CCF2)),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendText(),
                      decoration: const InputDecoration(
                        hintText: 'Write a message...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: _busy ? null : _sendText,
                    icon: const Icon(Icons.send, color: Color(0xFF6C63FF)),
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

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});
  final ChatModel message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final name = mine ? 'Me' : (message.senderName ?? 'Student');
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.75,
        ),
        child: Card(
          color: mine ? const Color(0xFFE0F2FE) : Colors.white,
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6C63FF),
                  ),
                ),
                const SizedBox(height: 4),
                if (message.type == 'image' && message.imageUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      message.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Text('Image unavailable'),
                    ),
                  )
                else
                  Text(message.text ?? ''),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
