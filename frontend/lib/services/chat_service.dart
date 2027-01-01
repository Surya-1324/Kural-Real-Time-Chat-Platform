import 'package:flutter/foundation.dart';
import '../models/models.dart';
import 'api_service.dart';

class ChatService extends ChangeNotifier {
  final ApiService _api;

  List<ChatRoomModel> _rooms = [];
  Map<int, List<MessageModel>> _messages = {};

  List<ChatRoomModel> get rooms => _rooms;

  ChatService(this._api);

  List<MessageModel> messagesFor(int roomId) => _messages[roomId] ?? [];

  Future<void> loadRooms() async {
    final data = await _api.get('/rooms') as List;
    _rooms = data.map((r) => ChatRoomModel.fromJson(r)).toList();
    notifyListeners();
  }

  Future<List<MessageModel>> loadMessages(int roomId, {int page = 0}) async {
    final data = await _api.get(
      '/messages/room/$roomId',
      params: {'page': page.toString(), 'size': '30'},
    );
    final msgs = (data['content'] as List)
        .map((m) => MessageModel.fromJson(m))
        .toList()
        .reversed
        .toList();

    if (page == 0) {
      _messages[roomId] = msgs;
    } else {
      _messages[roomId] = [...msgs, ...(_messages[roomId] ?? [])];
    }
    notifyListeners();
    return msgs;
  }

  Future<ChatRoomModel> openDirectRoom(int targetUserId) async {
    final data = await _api.post('/rooms/direct/$targetUserId', {});
    await loadRooms();
    return _rooms.firstWhere((r) => r.id == data['roomId']);
  }

  Future<ChatRoomModel> createGroup(String name, List<int> memberIds) async {
    final data = await _api.post('/rooms/group', {
      'roomName': name,
      'memberIds': memberIds,
    });
    await loadRooms();
    return _rooms.firstWhere((r) => r.id == data['roomId']);
  }

  Future<void> sendMessage(int roomId, String content, {int? ttlSeconds}) async {
    await _api.post('/messages/room/$roomId', {
      'content': content,
      'messageType': 'TEXT',
      if (ttlSeconds != null) 'ttlSeconds': ttlSeconds,
    });
  }

  void addIncomingMessage(MessageModel message) {
    final list = _messages[message.roomId] ?? [];
    _messages[message.roomId] = [...list, message];
    notifyListeners();
  }

  Future<void> markRead(int roomId) async {
    await _api.post('/messages/room/$roomId/read', {});
  }
}
