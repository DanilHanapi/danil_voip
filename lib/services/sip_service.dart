import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' hide MessageType;
import 'package:permission_handler/permission_handler.dart';
import 'package:sip_ua/sip_ua.dart';
import '../models/message.dart';
import '../models/call_record.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

typedef SipRegistrationCallback =
    void Function(String status, bool isRegistered);
typedef SipCallStatusCallback = void Function(String status, Call? call);
typedef SipMessageCallback = void Function(Message message);

class SipService implements SipUaHelperListener {
  SipService._privateConstructor() {
    _helper.addSipUaHelperListener(this);
  }

  static final SipService instance = SipService._privateConstructor();

  final SIPUAHelper _helper = SIPUAHelper();
  String lastServer = '';
  String lastExtension = '';
  String lastPassword = '';

  final ValueNotifier<bool> isRegistered = ValueNotifier<bool>(false);
  final ValueNotifier<String> registrationStatus = ValueNotifier<String>(
    'OFFLINE',
  );
  final ValueNotifier<Call?> currentCall = ValueNotifier<Call?>(null);
  final ValueNotifier<String> callStatus = ValueNotifier<String>('Ready');
  final ValueNotifier<MediaStream?> localStream = ValueNotifier<MediaStream?>(null);
  final ValueNotifier<MediaStream?> remoteStream = ValueNotifier<MediaStream?>(null);

  final Map<String, DateTime> _callStartTimes = {};
  final Map<String, bool> _callConnected = {};

  final StreamController<Message> incomingMessageStream =
      StreamController<Message>.broadcast();

  Completer<bool>? _registrationCompleter;

  SipRegistrationCallback? onRegistrationChanged;
  SipCallStatusCallback? onCallStatusChanged;
  SipMessageCallback? onMessageReceived;

  Future<bool> register({
    required String extension,
    required String password,
    required String server,
  }) async {
    lastExtension = extension;
    lastPassword = password;
    lastServer = server;

    await Permission.microphone.request();
    await Permission.camera.request();

    final settings = UaSettings();
    final localContactHost = await _resolveLocalContactHost();

    settings.uri = 'sip:$extension@$server;transport=tcp';
    settings.authorizationUser = extension;
    settings.host = server;
    settings.port = '5060';
    settings.contact_uri =
        'sip:$extension@$localContactHost:5060;transport=tcp';
    settings.displayName = extension;
    settings.password = password;
    settings.transportType = TransportType.TCP;
    settings.userAgent = 'DanilVoIP App';
    settings.register = true;
    settings.register_expires = 300;
    settings.registrarServer = 'sip:$server';

    _registrationCompleter = Completer<bool>();
    _helper.start(settings);

    try {
      final success = await _registrationCompleter!.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          return false; // Timeout returns false
        },
      );

      if (success) {
        await AuthService.instance.saveCredentials(
          extension: extension,
          password: password,
          server: server,
        );
      }
      return success;
    } catch (e) {
      return false;
    }
  }

  Future<String> _resolveLocalContactHost() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );

      for (final interface in interfaces) {
        for (final address in interface.addresses) {
          if (!address.isLoopback && address.address.contains('.')) {
            return address.address;
          }
        }
      }
    } catch (_) {}

    return '127.0.0.1';
  }

  Future<void> unregister() async {
    try {
      await _helper.unregister();
      isRegistered.value = false;
      registrationStatus.value = 'OFFLINE';
    } catch (_) {
      isRegistered.value = false;
      registrationStatus.value = 'OFFLINE';
    }
  }

  Future<void> makeCall(String extension, {bool isVideoCall = false}) async {
    if (!isRegistered.value) {
      throw StateError('SIP not registered');
    }

    // Ensure extension is just the number part, not a full URI
    final extClean = extension.contains('@')
        ? extension.split('@').first
        : extension;

    final target = 'sip:$extClean@$lastServer';

    print(
      '[SIP] Attempting call to: $target (from: $lastExtension@$lastServer:5060)',
    );

    MediaStream? localStream;
    try {
      localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': isVideoCall,
      });
      if (isVideoCall && localStream.getVideoTracks().isEmpty) {
        throw StateError('Kamera tidak menghasilkan gambar. Cek izin Privasi Kamera di Windows/Android Anda.');
      }
    } catch (e) {
      print('[SIP] Failed to get local media stream: $e');
      throw StateError('Gagal mengakses mikrofon/kamera: $e');
    }

    final started = await _helper.call(
      target, 
      mediaStream: localStream,
      voiceOnly: !isVideoCall, // Mencegah codec video masuk ke SDP jika ini panggian suara
    );
    this.localStream.value = localStream; // Mencegah kotak kecil hitam karena event tidak terkirim

    if (!started) {
      print('[SIP] Failed to initiate call to $extClean');
      throw StateError('Gagal memulai panggilan ke $extClean (Server menolak)');
    }

    print('[SIP] Call initiated successfully to $extClean');
    callStatus.value = 'Memanggil...';
  }

  Future<void> answerCall(Call call, {bool isVideoCall = false}) async {
    MediaStream? localStream;
    try {
      localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': isVideoCall,
      });
      if (isVideoCall && localStream.getVideoTracks().isEmpty) {
        throw StateError('Kamera tidak menghasilkan gambar. Cek izin Privasi Kamera Anda.');
      }
    } catch (e) {
      print('[SIP] Failed to get local media stream for answer: $e');
      throw StateError('Gagal mengakses mikrofon/kamera: $e');
    }

    try {
      bool voiceOnly = !isVideoCall;
      Map<String, dynamic> options = _helper.buildCallOptions(voiceOnly);
      options['mediaStream'] = localStream;
      
      call.answer(options);
      this.localStream.value = localStream; // Pastikan kotak kecil terisi
      callStatus.value = 'Terhubung';
    } catch (e) {
      print('[SIP] Error during call.answer: $e');
    }
  }

  Future<void> hangup() async {
    final call = currentCall.value;
    if (call != null) {
      call.hangup();
    }
  }

  Future<void> sendMessage(String toExtension, String text) async {
    final toUri = 'sip:$toExtension@$lastServer';

    try {
      // Package sip_ua versi 1.1.0+ mungkin menyediakan method sendMessage.
      final dynamic result = _helper.sendMessage(toUri, text);
      if (result is Future) {
        await result;
      }
      final message = Message(
        id: DateTime.now().toString(),
        fromExtension: lastExtension,
        toExtension: toExtension,
        text: text,
        timestamp: DateTime.now(),
        type: MessageType.outgoing,
        ownerExtension: lastExtension,
        isRead: true,
        status: 'sent',
      );
      await DatabaseService.instance.saveMessage(message);
    } catch (error) {
      final failedMessage = Message(
        id: DateTime.now().toString(),
        fromExtension: lastExtension,
        toExtension: toExtension,
        text: text,
        timestamp: DateTime.now(),
        type: MessageType.outgoing,
        ownerExtension: lastExtension,
        isRead: true,
        status: 'failed',
      );
      await DatabaseService.instance.saveMessage(failedMessage);
      rethrow;
    }
  }

  void dispose() {
    incomingMessageStream.close();
  }

  static bool isRingingCallStatus(String status) {
    final normalized = status.toLowerCase();
    return normalized == 'berdering' ||
        normalized == 'memanggil...' ||
        normalized == 'calling' ||
        normalized == 'trying' ||
        normalized == 'connecting' ||
        normalized == 'ringing' ||
        normalized.contains('berdering') ||
        normalized.contains('memanggil') ||
        normalized.contains('calling') ||
        normalized.contains('trying') ||
        normalized.contains('connecting') ||
        normalized.contains('ringing') ||
        normalized.contains('progress');
  }

  static bool isActiveCallStatus(String status) {
    final normalized = status.toLowerCase();
    return normalized == 'terhubung' ||
        normalized == 'media aktif' ||
        normalized.contains('terhubung') ||
        normalized.contains('media') ||
        normalized.contains('confirmed') ||
        normalized.contains('stream') ||
        normalized.contains('connected');
  }

  static bool isTerminalCallStatus(String status) {
    final normalized = status.toLowerCase();
    return normalized == 'panggilan berakhir' ||
        normalized == 'failed' ||
        normalized.contains('ended') ||
        normalized.contains('failed');
  }

  static String mapCallStateToStatus(CallStateEnum state) {
    switch (state) {
      case CallStateEnum.CALL_INITIATION:
        return 'Berdering';
      case CallStateEnum.CONFIRMED:
        return 'Terhubung';
      case CallStateEnum.STREAM:
        return 'Media Aktif';
      case CallStateEnum.ENDED:
      case CallStateEnum.FAILED:
        return 'Panggilan Berakhir';
      default:
        return 'Berdering';
    }
  }

  @override
  void callStateChanged(Call call, CallState state) {
    currentCall.value = call;
    callStatus.value = mapCallStateToStatus(state.state);

    if (state.state == CallStateEnum.STREAM) {
      if (state.originator == 'local') {
        localStream.value = state.stream;
      } else {
        remoteStream.value = state.stream;
      }
    }

    if (state.state == CallStateEnum.CALL_INITIATION) {
      _callStartTimes[call.id!] = DateTime.now();
      _callConnected[call.id!] = false;
    } else if (state.state == CallStateEnum.CONFIRMED) {
      _callConnected[call.id!] = true;
    }

    print(
      '[SIP] Call state changed: ${state.state} for ${call.remote_identity}',
    );

    if (state.state == CallStateEnum.ENDED ||
        state.state == CallStateEnum.FAILED) {
      
      _saveCallHistory(call, state.state);

      // Stop all media tracks to turn off camera hardware
      final stream = localStream.value;
      if (stream != null) {
        for (var track in stream.getTracks()) {
          track.stop();
        }
        stream.dispose();
      }

      currentCall.value = null;
      localStream.value = null;
      remoteStream.value = null;
      print('[SIP] Call ended or failed: ${call.remote_identity}');
    }

    onCallStatusChanged?.call(callStatus.value, call);
  }

  @override
  void onNewMessage(dynamic msg) {
    final fromUri = msg.from ?? '';
    final toUri = msg.to ?? '';
    final fromExtension = fromUri.replaceAll(RegExp(r'sip:|@.*'), '');
    final toExtension = toUri.replaceAll(RegExp(r'sip:|@.*'), '');
    final text = msg.body ?? '';

    final message = Message(
      id: DateTime.now().toString(),
      fromExtension: fromExtension,
      toExtension: toExtension,
      text: text,
      timestamp: DateTime.now(),
      type: MessageType.incoming,
      ownerExtension: toExtension,
      isRead: false,
      status: 'received',
    );

    incomingMessageStream.add(message);
    onMessageReceived?.call(message);
    DatabaseService.instance.saveMessage(message);

    // Trigger notifikasi pesan masuk
    NotificationService.instance.showIncomingMessageNotification(
      fromExtension: fromExtension,
      messageText: text,
    );
  }

  @override
  void onNewNotify(dynamic msg) {}

  @override
  void onNewReinvite(dynamic msg) {}

  @override
  void registrationStateChanged(RegistrationState state) {
    if (state.state == RegistrationStateEnum.REGISTERED) {
      registrationStatus.value = 'ONLINE';
      isRegistered.value = true;
      _registrationCompleter?.complete(true);
      _registrationCompleter = null;
    } else if (state.state == RegistrationStateEnum.REGISTRATION_FAILED) {
      registrationStatus.value = 'OFFLINE';
      isRegistered.value = false;
      _registrationCompleter?.complete(false);
      _registrationCompleter = null;
    } else {
      registrationStatus.value = 'CONNECTING';
      isRegistered.value = false;
    }
    onRegistrationChanged?.call(registrationStatus.value, isRegistered.value);
  }

  @override
  void transportStateChanged(TransportState state) {}

  Future<void> _saveCallHistory(Call call, CallStateEnum endState) async {
    try {
      final callId = call.id ?? '';
      if (callId.isEmpty) return;

      final startTime = _callStartTimes[callId] ?? DateTime.now();
      final endTime = DateTime.now();
      final isConnected = _callConnected[callId] ?? false;
      final duration = isConnected ? endTime.difference(startTime) : null;

      final direction = call.direction;
      final isIncoming = direction == 'INCOMING' || direction == 'incoming';
      
      CallType type;
      if (isIncoming) {
        type = isConnected ? CallType.incoming : CallType.missed;
      } else {
        type = CallType.outgoing;
      }

      String remoteExt = call.remote_identity ?? 'Unknown';
      if (remoteExt.contains('sip:')) {
        remoteExt = remoteExt.split('sip:')[1].split('@')[0];
      } else if (remoteExt.contains('@')) {
        remoteExt = remoteExt.split('@')[0];
      }
      
      remoteExt = remoteExt.replaceAll(RegExp(r'[^0-9]'), '');
      if (remoteExt.isEmpty) remoteExt = 'Unknown';

      // Kita butuh tau nomor kita sendiri. Ambil dari database login.
      final loginData = await DatabaseService.instance.getLastLogin();
      final localExt = loginData?['extension'] as String? ?? 'Me';

      final record = CallRecord(
        id: callId,
        fromExtension: isIncoming ? remoteExt : localExt,
        toExtension: isIncoming ? localExt : remoteExt,
        type: type,
        status: endState == CallStateEnum.ENDED ? CallStatus.ended : CallStatus.failed,
        startTime: startTime,
        endTime: endTime,
        duration: duration,
      );

      await DatabaseService.instance.saveCallRecord(record);
      
      // Memberitahu UI (HomeScreen) bahwa riwayat baru saja ditambahkan
      onCallStatusChanged?.call('HISTORY_UPDATED', call);
      
    } catch (e) {
      print('[SIP] Failed to save call history: $e');
    }
  }
}
