import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sip_ua/sip_ua.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/contact.dart';
import 'models/message.dart';
import 'models/call_record.dart';
import 'pages/call_page.dart';
import 'pages/contacts_page.dart';
import 'pages/chat_page.dart';
import 'pages/chats_list_page.dart';
import 'pages/call_history_page.dart';

void main() {
  runApp(const DanilVoIPApp());
}

class DanilVoIPApp extends StatelessWidget {
  const DanilVoIPApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Danil VoIP',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    implements SipUaHelperListener {
  int _currentIndex = 0;
  final SIPUAHelper _helper = SIPUAHelper();

  // Controllers
  final TextEditingController _serverController = TextEditingController();
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passController = TextEditingController();

  // VoIP Status
  String _status = "Belum Terkoneksi";
  Color _statusColor = Colors.grey;
  Call? _currentCall;
  String _callStatus = "";

  // Data
  List<Contact> contacts = [
    Contact(id: '1', name: 'Admin Asterisk', extension: '100'),
    Contact(id: '2', name: 'Support Team', extension: '101'),
    Contact(id: '3', name: 'Sales Dept', extension: '102'),
  ];

  List<Message> messages = [];
  List<CallRecord> callHistory = [];

  // Navigation State
  String? _selectedChatExtension;
  bool _isLoginDialogShown = false;

  @override
  void initState() {
    super.initState();
    _helper.addSipUaHelperListener(this);
    _loadSettings();
    _showLoginDialog();
  }

  Future<void> _checkPermissions() async {
    if (await Permission.microphone.status.isDenied) {
      await Permission.microphone.request();
    }
  }

  void _showLoginDialog() {
    if (_isLoginDialogShown) return;
    _isLoginDialogShown = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Login VoIP'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _serverController,
                decoration: const InputDecoration(
                  labelText: 'IP Server',
                  hintText: '192.168.1.10',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _userController,
                decoration: const InputDecoration(
                  labelText: 'Nomor Ekstensi',
                  hintText: '1001',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _register();
            },
            child: const Text('Login'),
          ),
        ],
      ),
    );
  }

  void _register() async {
    await _checkPermissions();
    final prefs = await SharedPreferences.getInstance();

    prefs.setString('server', _serverController.text);
    prefs.setString('user', _userController.text);
    prefs.setString('pass', _passController.text);

    UaSettings settings = UaSettings();
    String ip = _serverController.text;
    String user = _userController.text;
    String pass = _passController.text;

    final localContactHost = await _resolveLocalContactHost();

    settings.uri = 'sip:$user@$ip;transport=udp';
    settings.authorizationUser = user;
    settings.host = ip;
    settings.port = '5060';
    settings.contact_uri = 'sip:$user@$localContactHost:5060;transport=udp';
    settings.displayName = user;
    settings.password = pass;
    settings.transportType = TransportType.UDP;
    settings.userAgent = 'Danil VoIP App';
    settings.register = true;
    settings.register_expires = 300;
    settings.registrarServer = 'sip:$ip';

    _helper.start(settings);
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

  void _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _serverController.text = prefs.getString('server') ?? '';
      _userController.text = prefs.getString('user') ?? '';
      _passController.text = prefs.getString('pass') ?? '';
    });
  }

  void _makeCall(String extension) async {
    if (_statusColor != Colors.green) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum terkoneksi ke server')),
      );
      return;
    }

    String target = 'sip:$extension@${_serverController.text}';
    _helper.call(target);

    // Tambah ke riwayat panggilan
    final record = CallRecord(
      id: DateTime.now().toString(),
      fromExtension: _userController.text,
      toExtension: extension,
      type: CallType.outgoing,
      status: CallStatus.calling,
      startTime: DateTime.now(),
    );
    setState(() {
      callHistory.insert(0, record);
    });
  }

  void _hangup() {
    if (_currentCall != null) {
      _currentCall!.hangup();
    }
  }

  void _sendMessage(String text, String toExtension) {
    final message = Message(
      id: DateTime.now().toString(),
      fromExtension: _userController.text,
      toExtension: toExtension,
      text: text,
      timestamp: DateTime.now(),
      type: MessageType.outgoing,
      isRead: true,
    );

    setState(() {
      messages.add(message);
    });

    // TODO: Implementasi pengiriman SIP MESSAGE ke server
    // Untuk sekarang, simulasi terima pesan balik setelah 2 detik
    Future.delayed(const Duration(seconds: 2), () {
      final reply = Message(
        id: DateTime.now().toString(),
        fromExtension: toExtension,
        toExtension: _userController.text,
        text: 'Pesan diterima! Auto-reply',
        timestamp: DateTime.now(),
        type: MessageType.incoming,
        isRead: false,
      );
      setState(() {
        messages.add(reply);
      });
    });
  }

  void _addContact(Contact contact) {
    setState(() {
      contacts.add(contact);
    });
  }

  Widget _buildCurrentPage() {
    switch (_currentIndex) {
      case 0: // Chats
        if (_selectedChatExtension != null) {
          final filteredMessages = messages.where((m) {
            return (m.fromExtension == _selectedChatExtension &&
                    m.toExtension == _userController.text) ||
                (m.toExtension == _selectedChatExtension &&
                    m.fromExtension == _userController.text);
          }).toList();

          final contactName = contacts
              .firstWhere(
                (c) => c.extension == _selectedChatExtension,
                orElse: () => Contact(
                  id: '',
                  name: 'Unknown',
                  extension: _selectedChatExtension ?? '',
                ),
              )
              .name;

          return Scaffold(
            appBar: AppBar(
              title: Text(contactName),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  setState(() {
                    _selectedChatExtension = null;
                  });
                },
              ),
            ),
            body: ChatPage(
              userExtension: _userController.text,
              contactExtension: _selectedChatExtension!,
              contactName: contactName,
              messages: filteredMessages,
              onSendMessage: _sendMessage,
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Chats'), elevation: 0),
          body: ChatsListPage(
            allMessages: messages,
            contacts: contacts,
            onSelectChat: (extension) {
              setState(() {
                _selectedChatExtension = extension;
              });
            },
          ),
        );

      case 1: // Calls
        return Scaffold(
          appBar: AppBar(title: const Text('Panggilan'), elevation: 0),
          body: CallPage(
            serverIp: _serverController.text,
            userExtension: _userController.text,
            statusColor: _statusColor,
            callStatus: _callStatus,
            currentCall: _currentCall,
            onCallMade: _makeCall,
            onHangup: _hangup,
          ),
        );

      case 2: // Contacts
        return Scaffold(
          appBar: AppBar(
            title: const Text('Kontak'),
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.person_add),
                onPressed: () {
                  _showAddContactDialog();
                },
              ),
            ],
          ),
          body: ContactsPage(
            contacts: contacts,
            onCallContact: _makeCall,
            onMessageContact: (extension) {
              setState(() {
                _currentIndex = 0;
                _selectedChatExtension = extension;
              });
            },
            onAddContact: _addContact,
          ),
        );

      case 3: // Call History
        return Scaffold(
          appBar: AppBar(title: const Text('Riwayat Panggilan'), elevation: 0),
          body: CallHistoryPage(
            callHistory: callHistory,
            contacts: contacts,
            onCallAgain: _makeCall,
          ),
        );

      default:
        return Container();
    }
  }

  void _showAddContactDialog() {
    final nameController = TextEditingController();
    final extensionController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tambah Kontak'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Kontak',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: extensionController,
              decoration: const InputDecoration(
                labelText: 'Nomor Ekstensi',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty &&
                  extensionController.text.isNotEmpty) {
                _addContact(
                  Contact(
                    id: DateTime.now().toString(),
                    name: nameController.text,
                    extension: extensionController.text,
                  ),
                );
                Navigator.pop(context);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Danil VoIP'),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _statusColor.withAlpha(100),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _status,
                      style: TextStyle(
                        color: _statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: _buildCurrentPage(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chats'),
          BottomNavigationBarItem(icon: Icon(Icons.call), label: 'Panggilan'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Kontak'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'Riwayat'),
        ],
        onTap: (index) {
          setState(() {
            _currentIndex = index;
            if (index != 0) {
              _selectedChatExtension = null;
            }
          });
        },
      ),
    );
  }

  @override
  void registrationStateChanged(RegistrationState state) {
    setState(() {
      if (state.state == RegistrationStateEnum.REGISTERED) {
        _status = "ONLINE";
        _statusColor = Colors.green;
      } else if (state.state == RegistrationStateEnum.REGISTRATION_FAILED) {
        _status = "OFFLINE";
        _statusColor = Colors.red;
      } else {
        _status = "Menghubungkan...";
        _statusColor = Colors.orange;
      }
    });
  }

  @override
  void callStateChanged(Call call, CallState state) {
    setState(() {
      _currentCall = call;
      switch (state.state) {
        case CallStateEnum.CALL_INITIATION:
          _callStatus = "Memanggil...";
          break;
        case CallStateEnum.CONFIRMED:
          _callStatus = "TERHUBUNG";
          break;
        case CallStateEnum.ENDED:
        case CallStateEnum.FAILED:
          _callStatus = "Panggilan Berakhir";
          _currentCall = null;
          break;
        case CallStateEnum.STREAM:
          break;
        default:
          _callStatus = state.state.toString();
      }
    });
  }

  @override
  void transportStateChanged(TransportState state) {}
  @override
  void onNewMessage(SIPMessageRequest msg) {}
  @override
  void onNewNotify(dynamic msg) {}
  @override
  void onNewReinvite(dynamic msg) {}

  @override
  void dispose() {
    _serverController.dispose();
    _userController.dispose();
    _passController.dispose();
    super.dispose();
  }
}
