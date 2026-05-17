import 'package:intl/intl.dart';

class AppConstants {
  static const String baseUrl     = 'http://localhost:8080/api';
  static const String wsUrl       = 'ws://localhost:8080/ws/chat';
  static const int    pageSize    = 30;
  static const int    typingDebounceMs = 1000;
}

class DateUtils {
  static String formatMessageTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(dt.year, dt.month, dt.day);

    if (msgDay == today) {
      return DateFormat('hh:mm a').format(dt);
    } else if (today.difference(msgDay).inDays == 1) {
      return 'Yesterday ${DateFormat('hh:mm a').format(dt)}';
    } else {
      return DateFormat('dd MMM, hh:mm a').format(dt);
    }
  }

  static String formatRoomTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1)  return 'Just now';
    if (diff.inHours < 1)    return '${diff.inMinutes}m ago';
    if (diff.inDays < 1)     return DateFormat('hh:mm a').format(dt);
    if (diff.inDays < 7)     return DateFormat('EEE').format(dt);
    return DateFormat('dd/MM/yy').format(dt);
  }
}

class Validators {
  static String? email(String? value) {
    if (value == null || value.isEmpty) return 'Email is required';
    final regex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    if (!regex.hasMatch(value)) return 'Enter a valid email';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Minimum 6 characters';
    return null;
  }

  static String? required(String? value, [String field = 'This field']) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }
}
