import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sip_ua/sip_ua.dart';
import '../models/call_record.dart';
import '../models/message.dart';
import '../services/auth_service.dart';
import '../services/chat_api_service.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/sip_service.dart';
import '../screens/chat_detail_screen.dart';
import 'login_screen.dart';
import '../screens/chat_list_screen.dart';
import '../screens/dialpad_screen.dart';
import '../screens/history_screen.dart';
import '../screens/in_call_screen.dart';
import '../screens/contacts_screen.dart';

class HomeScreen extends StatefulWidget {
  final String userExtension;
  final String serverIp;

  const HomeScreen({
    super.key,
    required this.userExtension,
    required this.serverIp,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SipService _sipService = SipService.instance;
  List<Message> _messages = [];
  List<CallRecord> _callHistory = [];
  int _currentIndex = 0;
  bool _isDialing = false;
  bool _isVideoCallInProgress = false;
  bool _hasSeenOutgoingProgress = false;
  String? _dialingExtension;
  String? _activeIncomingCallKey;
  Timer? _outgoingCallResetTimer;
  Timer? _chatSyncTimer;

  @override
  void initState() {
    super.initState();
    ChatApiService.instance.configureBaseUrl(_buildApiBaseUrl(widget.serverIp));
    _loadData();
    _chatSyncTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      unawaited(_syncMessagesFromApi());
    });
    _sipService.onMessageReceived = _onIncomingMessage;
    _sipService.onCallStatusChanged = _onCallStatusChanged;
    _sipService.onRegistrationChanged = (_, _) {
      if (mounted) setState(() {});
    };
  }

  @override
  void dispose() {
    _chatSyncTimer?.cancel();
    _outgoingCallResetTimer?.cancel();
    _sipService.onMessageReceived = null;
    _sipService.onCallStatusChanged = null;
    _sipService.onRegistrationChanged = null;
    super.dispose();
  }

  Future<void> _loadData() async {
    await DatabaseService.instance.init();
    final messages = await DatabaseService.instance.fetchAllMessages(
      widget.userExtension,
    );
    final callHistory = await DatabaseService.instance.fetchCallHistory();
    setState(() {
      _messages = messages;
      _callHistory = callHistory;
    });
    await _syncMessagesFromApi();
  }

  Future<void> _syncMessagesFromApi() async {
    try {
      final apiMessages = await ChatApiService.instance.fetchMessages(
        userExtension: widget.userExtension,
      );
      if (apiMessages.isEmpty) {
        return;
      }

      final mergedMessages = _mergeMessages(_messages, apiMessages);
      for (final message in apiMessages) {
        await DatabaseService.instance.saveMessage(message);
      }

      if (!mounted) return;
      setState(() {
        _messages = mergedMessages;
      });
    } catch (e) {
      print('API Sync Error: $e');
      // Ignore sync errors and keep local cache working.
    }
  }

  List<Message> _mergeMessages(List<Message> existing, List<Message> incoming) {
    final merged = <String, Message>{};
    for (final message in [...existing, ...incoming]) {
      merged[message.id] = message;
    }
    final result = merged.values.toList();
    result.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return result;
  }

  Future<void> _onIncomingMessage(Message message) async {
    if (message.toExtension == widget.userExtension ||
        message.fromExtension == widget.userExtension) {
      // Ensure message has correct owner_extension
      final ownedMessage = Message(
        id: message.id,
        fromExtension: message.fromExtension,
        toExtension: message.toExtension,
        text: message.text,
        timestamp: message.timestamp,
        type: message.type,
        ownerExtension: widget.userExtension,
        isRead: message.isRead,
        status: message.status,
      );

      // Save to local database
      await DatabaseService.instance.saveMessage(ownedMessage);

      setState(() {
        _messages.add(ownedMessage);
      });
    }
  }

  void _onCallStatusChanged(String status, Call? call) {
    if (status == 'HISTORY_UPDATED') {
      _loadData();
      return;
    }

    if (call != null && _isIncomingCall(call)) {
      if (SipService.isRingingCallStatus(status)) {
        final fromExtension = _extractExtension(call);
        final incomingCallKey = _buildIncomingCallKey(call, fromExtension);

        if (_activeIncomingCallKey == incomingCallKey) {
          return;
        }

        _activeIncomingCallKey = incomingCallKey;
        NotificationService.instance.showIncomingCallNotification(
          fromExtension: fromExtension,
          notificationId: NotificationService.buildIncomingCallNotificationId(
            incomingCallKey,
          ),
        );
        _showIncomingCallDialog(call, fromExtension);
      } else if (SipService.isTerminalCallStatus(status)) {
        _activeIncomingCallKey = null;
      }
      return;
    }

    if (_isDialing && SipService.isRingingCallStatus(status)) {
      final extension = _dialingExtension ?? 'Unknown';
      _hasSeenOutgoingProgress = true;
      setState(() {
        _isDialing = false;
        _dialingExtension = null;
      });
      if (!mounted) return;
      final bool isVideo = _isVideoCallInProgress;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => InCallScreen(
            contactExtension: extension,
            userExtension: widget.userExtension,
            serverIp: widget.serverIp,
            isVideoCall: isVideo,
          ),
        ),
      );
      _isVideoCallInProgress = false;
      return;
    }

    if (_isDialing && SipService.isActiveCallStatus(status)) {
      // Fallback in case Ringing was skipped
      final extension = _dialingExtension ?? 'Unknown';
      _hasSeenOutgoingProgress = true;
      setState(() {
        _isDialing = false;
        _dialingExtension = null;
      });
      if (!mounted) return;
      final bool isVideo = _isVideoCallInProgress;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => InCallScreen(
            contactExtension: extension,
            userExtension: widget.userExtension,
            serverIp: widget.serverIp,
            isVideoCall: isVideo,
          ),
        ),
      );
      _isVideoCallInProgress = false;
      return;
    }

    if (_isDialing && SipService.isTerminalCallStatus(status)) {
      if (!_hasSeenOutgoingProgress) {
        _outgoingCallResetTimer?.cancel();
        _outgoingCallResetTimer = Timer(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          setState(() {
            _isDialing = false;
            _dialingExtension = null;
            _hasSeenOutgoingProgress = false;
            _isVideoCallInProgress = false;
          });
        });
        return;
      }

      setState(() {
        _isDialing = false;
        _dialingExtension = null;
        _hasSeenOutgoingProgress = false;
        _isVideoCallInProgress = false;
      });
    }
  }

  bool _isIncomingCall(Call call) {
    return call.direction == Direction.incoming;
  }

  String _buildIncomingCallKey(Call call, String fromExtension) {
    // Menggunakan hashCode dari object Call untuk memastikan ID yang benar-benar stabil 
    // selama siklus panggilan, menghindari notifikasi ganda jika remote_identity berubah.
    return call.hashCode.toString();
  }

  void _resetIncomingCallTracking() {
    _activeIncomingCallKey = null;
  }

  String _extractExtension(Call call) {
    final raw = call.remote_identity ?? '';
    if (raw.isEmpty) {
      return 'Unknown';
    }

    final cleaned = raw.replaceAll(RegExp(r'^sip:', caseSensitive: false), '');
    final match = RegExp(r'([^@]+)@').firstMatch(cleaned);
    if (match != null) {
      return match.group(1) ?? cleaned;
    }

    return cleaned;
  }

  void _showIncomingCallDialog(Call call, String fromExtension) {
    String displayName = 'Panggilan Masuk';

    if (fromExtension != 'Unknown') {
      displayName = 'Dari Ext $fromExtension';
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Panggilan Masuk'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.phone, size: 64, color: Colors.blue),
            const SizedBox(height: 16),
            Text(
              displayName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('Ext: $fromExtension', style: const TextStyle(fontSize: 14)),
          ],
        ),
        actions: [
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              call.hangup();
            },
            icon: const Icon(Icons.call_end),
            label: const Text('Tolak'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              bool hasVideo = call.remote_has_video;
              try {
                await SipService.instance.answerCall(call, isVideoCall: hasVideo);
                if (!mounted) return;
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => InCallScreen(
                      contactExtension: fromExtension,
                      userExtension: widget.userExtension,
                      serverIp: widget.serverIp,
                      isVideoCall: hasVideo,
                    ),
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Gagal menjawab: $e')),
                );
              }
            },
            icon: const Icon(Icons.call),
            label: const Text('Terima'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          ),
        ],
      ),
    );
  }

  Future<void> _performCall(String extension, {required bool video}) async {
    try {
      _outgoingCallResetTimer?.cancel();
      setState(() {
        _isDialing = true;
        _dialingExtension = extension;
        _isVideoCallInProgress = video;
        _hasSeenOutgoingProgress = false;
      });

      // Make the SIP call immediately
      await _sipService.makeCall(extension, isVideoCall: video);

    } catch (error) {
      if (mounted) {
        _outgoingCallResetTimer?.cancel();
        setState(() {
          _isDialing = false;
          _dialingExtension = null;
          _hasSeenOutgoingProgress = false;
          _isVideoCallInProgress = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tidak dapat melakukan panggilan: $error')),
        );
      }
    }
  }

  Future<void> _cancelOutgoingCall() async {
    try {
      await _sipService.hangup();
    } catch (_) {}
    if (!mounted) return;
    _outgoingCallResetTimer?.cancel();
    setState(() {
      _isDialing = false;
      _dialingExtension = null;
      _hasSeenOutgoingProgress = false;
      _isVideoCallInProgress = false;
    });
  }

  void _openChat(String contactExtension) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          userExtension: widget.userExtension,
          contactExtension: contactExtension,
          onSendMessage: _sendMessage,
        ),
      ),
    );
  }

  String _buildApiBaseUrl(String serverIp) {
    var sanitized = serverIp.trim();
    if (!sanitized.startsWith('http://') && !sanitized.startsWith('https://')) {
      sanitized = 'http://$sanitized';
    }
    return sanitized.replaceAll(RegExp(r'/+$'), '') + '/api';
  }

  Future<void> _sendMessage(String messageText, String contactExtension) async {
    try {
      final sentMessage = await ChatApiService.instance.sendMessage(
        fromExtension: widget.userExtension,
        toExtension: contactExtension,
        text: messageText,
      );
      // Ensure message has correct owner_extension
      final ownedSentMessage = Message(
        id: sentMessage.id,
        fromExtension: sentMessage.fromExtension,
        toExtension: sentMessage.toExtension,
        text: sentMessage.text,
        timestamp: sentMessage.timestamp,
        type: sentMessage.type,
        ownerExtension: widget.userExtension,
        isRead: sentMessage.isRead,
        status: sentMessage.status,
      );
      await DatabaseService.instance.saveMessage(ownedSentMessage);
      if (!mounted) return;
      setState(() {
        _messages = _mergeMessages(_messages, [ownedSentMessage]);
      });
    } catch (e) {
      print('API Send Message Error: $e');
      try {
        await _sipService.sendMessage(contactExtension, messageText);
        final fallbackMessage = Message(
          id: DateTime.now().toString(),
          fromExtension: widget.userExtension,
          toExtension: contactExtension,
          text: messageText,
          timestamp: DateTime.now(),
          type: MessageType.outgoing,
          ownerExtension: widget.userExtension,
          isRead: true,
          status: 'sent',
        );
        await DatabaseService.instance.saveMessage(fallbackMessage);
        if (!mounted) return;
        setState(() {
          _messages = _mergeMessages(_messages, [fallbackMessage]);
        });
      } catch (fallbackError) {
        final failed = Message(
          id: DateTime.now().toString(),
          fromExtension: widget.userExtension,
          toExtension: contactExtension,
          text: messageText,
          timestamp: DateTime.now(),
          type: MessageType.outgoing,
          ownerExtension: widget.userExtension,
          isRead: true,
          status: 'failed',
        );
        await DatabaseService.instance.saveMessage(failed);
        if (!mounted) return;
        setState(() {
          _messages = _mergeMessages(_messages, [failed]);
        });
        rethrow;
      }
    }
  }

  Widget _buildBody() {
    final body = switch (_currentIndex) {
      0 => ChatListScreen(
        messages: _messages,
        userExtension: widget.userExtension,
        onSelectChat: _openChat,
      ),
      1 => DialpadScreen(
        onVoiceCall: (number) => _performCall(number, video: false),
        onVideoCall: (number) => _performCall(number, video: true),
      ),
      2 => HistoryScreen(
        callHistory: _callHistory,
        userExtension: widget.userExtension,
        onCallAgain: (extension) => _performCall(extension, video: false),
      ),
      3 => const ContactsScreen(),
      _ => const SizedBox.shrink(),
    };

    if (!_isDialing) {
      return body;
    }

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: Colors.blue.shade50,
          child: Row(
            children: [
              const Icon(Icons.call, color: Colors.blue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Berdering ke ${_dialingExtension ?? "..."}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton(
                onPressed: _cancelOutgoingCall,
                child: const Text('Batalkan'),
              ),
            ],
          ),
        ),
        Expanded(child: body),
      ],
    );
  }

  Future<void> _logout() async {
    try {
      await _sipService.unregister();
    } catch (_) {
      // ignore logout errors
    }

    // Delete saved credentials
    try {
      await AuthService.instance.deleteCredentials();
    } catch (_) {
      // ignore deletion errors
    }

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/logo.png', height: 28),
            const SizedBox(width: 10),
            const Text(
              'Danil VoIP',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
            ),
          ],
        ),
        actions: [
          ValueListenableBuilder<String>(
            valueListenable: _sipService.registrationStatus,
            builder: (context, status, child) {
              final color = status == 'ONLINE'
                  ? Colors.green
                  : status == 'CONNECTING'
                  ? Colors.orange
                  : Colors.red;
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        status,
                        style: TextStyle(color: color, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        backgroundColor: Colors.white,
        elevation: 8,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.dialpad_outlined),
            selectedIcon: Icon(Icons.dialpad),
            label: 'Dialpad',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.contacts_outlined),
            selectedIcon: Icon(Icons.contacts),
            label: 'Contacts',
          ),
        ],
      ),
    );
  }
}
