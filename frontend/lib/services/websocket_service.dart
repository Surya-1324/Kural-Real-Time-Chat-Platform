import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../utils/utils.dart';

class WebSocketService extends ChangeNotifier {
  WebSocketChannel? _channel;
  bool _connected = false;

  // Callbacks
  Function(Map<String, dynamic>)? onMessage;
  Function(Map<String, dynamic>)? onTyping;
  Function(Map<String, dynamic>)? onPresence;
  Function(Map<String, dynamic>)? onReadReceipt;

  bool get isConnected => _connected;

  void connect(String token) {
    final uri = Uri.parse('${AppConstants.wsUrl}?token=$token');
    _channel = WebSocketChannel.connect(uri);
    _connected = true;
    notifyListeners();

    _channel!.stream.listen(
      (data) {
        final payload = jsonDecode(data as String) as Map<String, dynamic>;
        _handleIncoming(payload);
      },
      onError: (error) {
        _connected = false;
        notifyListeners();
        _reconnect(token);
      },
      onDone: () {
        _connected = false;
        notifyListeners();
      },
    );
  }

  void subscribeToRoom(int roomId) {
    _send({'type': 'SUBSCRIBE_ROOM', 'roomId': roomId});
  }

  void sendTyping(int roomId, bool isTyping) {
    _send({'type': 'TYPING', 'roomId': roomId, 'typing': isTyping});
  }

  void sendReadReceipt(int roomId, int messageId) {
    _send({'type': 'READ_RECEIPT', 'roomId': roomId, 'messageId': messageId});
  }

  void _send(Map<String, dynamic> data) {
    if (_connected && _channel != null) {
      _channel!.sink.add(jsonEncode(data));
    }
  }

  void _handleIncoming(Map<String, dynamic> payload) {
    final type = payload['type'] as String?;
    switch (type) {
      case 'NEW_MESSAGE':
        onMessage?.call(payload);
      case 'TYPING':
        onTyping?.call(payload);
      case 'PRESENCE':
        onPresence?.call(payload);
      case 'READ_RECEIPT':
        onReadReceipt?.call(payload);
    }
  }

  void _reconnect(String token) async {
    await Future.delayed(const Duration(seconds: 3));
    connect(token);
  }

  void disconnect() {
    _channel?.sink.close();
    _connected = false;
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}
