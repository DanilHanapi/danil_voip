import 'package:sip_ua/sip_ua.dart';

/// Helper class untuk menangani SIP MESSAGE (chat functionality)
class SIPMessageHelper {
  static Future<void> sendSIPMessage({
    required SIPUAHelper helper,
    required String toUri,
    required String messageBody,
    String fromUri = 'sip:unknown',
  }) async {
    try {
      // Format: sip:1002@192.168.1.10
      // TODO: Implementasi pengiriman via helper.sendMessage() atau method lain
      // Tunggu versi terbaru dari package sip_ua yang fully support SIP MESSAGE.
    } catch (e) {
      rethrow;
    }
  }
}

/// Model untuk SIP MESSAGE Request
class SIPMessageRequest {
  final String to;
  final String from;
  final String body;
  final String contentType;
  final DateTime? timestamp;

  SIPMessageRequest({
    required this.to,
    required this.from,
    required this.body,
    this.contentType = 'text/plain',
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'to': to,
      'from': from,
      'body': body,
      'contentType': contentType,
      'timestamp': timestamp?.toIso8601String(),
    };
  }
}
