import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/websocket_service.dart';
import '../../models/models.dart';
import '../../widgets/online_indicator.dart';
import 'chat_screen.dart';
import 'user_search_screen.dart';
import 'create_group_screen.dart';
import 'profile_screen.dart';

class RoomListScreen extends StatefulWidget {
  const RoomListScreen({super.key});

  @override
  State<RoomListScreen> createState() => _RoomListScreenState();
}

class _RoomListScreenState extends State<RoomListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  void _init() async {
    final auth = context.read<AuthService>();
    final ws   = context.read<WebSocketService>();
    final chat = context.read<ChatService>();

    chat.loadRooms();

    if (!ws.isConnected && auth.isLoggedIn) {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      ws.connect(token);

      ws.onMessage = (payload) {
        final msg = MessageModel.fromJson(payload);
        chat.addIncomingMessage(msg);
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth  = context.read<AuthService>();
    final chat  = context.watch<ChatService>();
    final rooms = chat.rooms;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kural', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserSearchScreen()))),
          PopupMenuButton(
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'profile', child: Text('My Profile')),
              const PopupMenuItem(value: 'logout',  child: Text('Logout')),
            ],
            onSelected: (value) {
              if (value == 'profile') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
              } else if (value == 'logout') {
                context.read<AuthService>().logout();
              }
            },
          ),
        ],
      ),
      body: rooms.isEmpty
          ? const Center(child: Text('No conversations yet.\nStart a new chat!',
              textAlign: TextAlign.center))
          : ListView.separated(
              itemCount: rooms.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final room = rooms[index];
                return _RoomTile(
                  room: room,
                  currentUserId: auth.userId ?? 0,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => ChatScreen(room: room))),
                );
              },
            ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'group',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const CreateGroupScreen())),
            tooltip: 'New Group',
            child: const Icon(Icons.group_add),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'chat',
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const UserSearchScreen())),
            tooltip: 'New Chat',
            child: const Icon(Icons.chat_bubble_outline),
          ),
        ],
      ),
    );
  }
}

class _RoomTile extends StatelessWidget {
  final ChatRoomModel room;
  final int currentUserId;
  final VoidCallback onTap;

  const _RoomTile({required this.room, required this.currentUserId, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = room.displayName(currentUserId);
    final isGroup = room.roomType == 'GROUP';

    return ListTile(
      onTap: onTap,
      leading: AvatarWithPresence(
        name: name,
        isOnline: room.roomType == 'DIRECT' &&
            room.members.any((m) => m.id != currentUserId && m.isOnline),
        radius: 22,
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        isGroup ? 'Group · ${room.members.length} members' : 'Direct message',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        timeago.format(room.createdAt),
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
