import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/message.dart';

class ChatApiService {
  ChatApiService._();

  static final ChatApiService instance = ChatApiService._();

  String _baseUrl = 'https://10.10.10.2/api';

  String get baseUrl => _baseUrl;

  void configureBaseUrl(String url) {
    _baseUrl = url.replaceAll(RegExp(r'/+$'), '');
  }

  Uri _buildSendMessageUri() => Uri.parse('$_baseUrl/send_message.php');

  Uri _buildGetMessagesUri({String? userExtension, String? contactExtension}) {
    final uri = Uri.parse('$_baseUrl/get_messages.php');
    final queryParameters = <String, String>{};

    if (userExtension != null && userExtension.isNotEmpty) {
      queryParameters['userExtension'] = userExtension;
    }
    if (contactExtension != null && contactExtension.isNotEmpty) {
      queryParameters['contactExtension'] = contactExtension;
    }

    return uri.replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
  }

  Future<Message> sendMessage({
    required String fromExtension,
    required String toExtension,
    required String text,
  }) async {
    final response = await http.post(
      _buildSendMessageUri(),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'fromExtension': fromExtension,
        'toExtension': toExtension,
        'text': text,
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Respons chat tidak valid');
    }

    final messageJson = decoded['message'];
    if (messageJson is! Map<String, dynamic>) {
      throw FormatException('Respons chat tidak berisi message');
    }

    final msg = Message.fromJson(messageJson);
    // Set ownerExtension to sender for local storage
    return Message(
      id: msg.id,
      fromExtension: msg.fromExtension,
      toExtension: msg.toExtension,
      text: msg.text,
      timestamp: msg.timestamp,
      type: msg.type,
      ownerExtension: fromExtension,
      isRead: msg.isRead,
      status: msg.status,
    );
  }

  Future<List<Message>> fetchMessages({
    required String userExtension,
    String? contactExtension,
  }) async {
    final response = await http.get(
      _buildGetMessagesUri(
        userExtension: userExtension,
        contactExtension: contactExtension,
      ),
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Respons chat tidak valid');
    }

    final items = decoded['messages'];
    if (items is! List) {
      return <Message>[];
    }

    return items.whereType<Map<String, dynamic>>().map((item) {
      final msg = Message.fromJson(item);
      // Set ownerExtension to current user for local storage
      return Message(
        id: msg.id,
        fromExtension: msg.fromExtension,
        toExtension: msg.toExtension,
        text: msg.text,
        timestamp: msg.timestamp,
        type: msg.type,
        ownerExtension: userExtension,
        isRead: msg.isRead,
        status: msg.status,
      );
    }).toList();
  }
}
