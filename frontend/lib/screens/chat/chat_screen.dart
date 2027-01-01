import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/websocket_service.dart';
import '../../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  final ChatRoomModel room;
  const ChatScreen({super.key, required this.room});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _msgCtrl      = TextEditingController();
  final _scrollCtrl   = ScrollController();
  bool _isTyping      = false;
  bool _otherTyping   = false;
  String? _typingUser;
  int? _ttlSeconds;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  void _init() {
    final chat = context.read<ChatService>();
    final ws   = context.read<WebSocketService>();

    chat.loadMessages(widget.room.id);
    ws.subscribeToRoom(widget.room.id);
    chat.markRead(widget.room.id);

    ws.onMessage = (payload) {
      if (payload['type'] != 'NEW_MESSAGE') return;
      final msg = MessageModel.fromJson(payload);
      if (msg.roomId == widget.room.id) {
        chat.addIncomingMessage(msg);
      }
    };

    ws.onTyping = (payload) {
      final auth = context.read<AuthService>();
      if (payload['roomId'] == widget.room.id &&
          payload['userId'] != auth.userId) {
        setState(() {
          _otherTyping = payload['typing'] == true;
          _typingUser  = payload['username'];
        });
      }
    };
  }

  void _sendMessage() {
    final content = _msgCtrl.text.trim();
    if (content.isEmpty) return;
    _msgCtrl.clear();
    context.read<ChatService>().sendMessage(widget.room.id, content, ttlSeconds: _ttlSeconds);
    _scrollToBottom();
  }

  void _pickTtl() {
    showModalBottomSheet<int?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: const Text('Disappearing: Never'),
              onTap: () { Navigator.pop(ctx); setState(() => _ttlSeconds = null); },
            ),
            const Divider(),
            _ttlTile(ctx, '10 seconds', 10),
            _ttlTile(ctx, '1 minute', 60),
            _ttlTile(ctx, '5 minutes', 300),
            _ttlTile(ctx, '1 hour', 3600),
          ],
        ),
      ),
    );
  }

  String _formatTtl(int seconds) {
    if (seconds < 60) return '$seconds s';
    if (seconds < 3600) return '${seconds ~/ 60} min';
    return '${seconds ~/ 3600} h';
  }

  Widget _ttlTile(BuildContext ctx, String label, int seconds) {
    return ListTile(
      leading: const Icon(Icons.timer_outlined),
      title: Text('Disappear after $label'),
      trailing: _ttlSeconds == seconds ? const Icon(Icons.check) : null,
      onTap: () {
        Navigator.pop(ctx);
        setState(() => _ttlSeconds = seconds);
      },
    );
  }

  void _onTypingChanged(String value) {
    final ws = context.read<WebSocketService>();
    if (value.isNotEmpty && !_isTyping) {
      _isTyping = true;
      ws.sendTyping(widget.room.id, true);
    } else if (value.isEmpty && _isTyping) {
      _isTyping = false;
      ws.sendTyping(widget.room.id, false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth     = context.read<AuthService>();
    final chat     = context.watch<ChatService>();
    final messages = chat.messagesFor(widget.room.id);
    final roomName = widget.room.displayName(auth.userId ?? 0);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(roomName, style: const TextStyle(fontWeight: FontWeight.bold)),
            if (_otherTyping && _typingUser != null)
              Text('$_typingUser is typing...',
                  style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.video_call_outlined), onPressed: () {}),
          IconButton(icon: const Icon(Icons.info_outline), onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? const Center(child: Text('No messages yet. Say hello! 👋'))
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg     = messages[index];
                      final isMe    = msg.senderId == auth.userId;
                      final showName = !isMe && widget.room.roomType == 'GROUP';
                      return MessageBubble(
                        message: msg,
                        isMe: isMe,
                        showSenderName: showName,
                      );
                    },
                  ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.attach_file), onPressed: () {}),
          IconButton(
            icon: Icon(
              _ttlSeconds == null ? Icons.timer_outlined : Icons.timer,
              color: _ttlSeconds == null ? null : Colors.orange,
            ),
            tooltip: _ttlSeconds == null
                ? 'Set disappearing timer'
                : 'Disappearing: ${_formatTtl(_ttlSeconds!)}',
            onPressed: _pickTtl,
          ),
          Expanded(
            child: TextField(
              controller: _msgCtrl,
              onChanged: _onTypingChanged,
              decoration: InputDecoration(
                hintText: 'Type a message...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                isDense: true,
              ),
              maxLines: null,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _sendMessage,
            style: FilledButton.styleFrom(
              shape: const CircleBorder(),
              padding: const EdgeInsets.all(12),
            ),
            child: const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}
