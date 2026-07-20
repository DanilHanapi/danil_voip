// CONTOH INTEGRASI SIP MESSAGE DI CHAT PAGE
// File ini menunjukkan cara mengintegrasikan pengiriman SIP MESSAGE real ke server Asterisk

// PERUBAHAN DI ChatPage WIDGET:
/*
Tambahkan parameter ini ke ChatPage constructor:
  final SIPUAHelper helper;
  final String serverIp;

Lalu gunakan di _sendMessage() method untuk mengirim real SIP MESSAGE ke server.
*/

// GANTI METHOD _sendMessage() MENJADI:
/*
void _sendMessage() {
  if (_messageController.text.isNotEmpty) {
    final text = _messageController.text;
    
    // Buat message object untuk UI
    final message = Message(
      id: DateTime.now().toString(),
      fromExtension: widget.userExtension,
      toExtension: widget.contactExtension,
      text: text,
      timestamp: DateTime.now(),
      type: MessageType.outgoing,
      isRead: true,
    );

    // Update UI dengan pesan outgoing
    widget.onSendMessage(text, widget.contactExtension);

    // Kirim SIP MESSAGE ke server
    final toUri = 'sip:${widget.contactExtension}@${widget.serverIp}';
    
    SIPMessageHelper.sendSIPMessage(
      helper: widget.helper,
      toUri: toUri,
      messageBody: text,
    ).then((_) {
      // Success - pesan terkirim
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Pesan terkirim'),
          duration: Duration(seconds: 1),
        ),
      );
    }).catchError((error) {
      // Error - tampilkan notifikasi
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error: \$error'),
          backgroundColor: Colors.red,
        ),
      );
    });

    _messageController.clear();
    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }
}
*/

// UNTUK MENERIMA PESAN MASUK:
// Di main.dart, ubah method onNewMessage():
/*
@override
void onNewMessage(SIPMessageRequest msg) {
  // Parse pesan masuk
  if (msg.contentType?.contains('text/plain') ?? false) {
    final fromExtension = msg.from?.split(':')[1]?.split('@')[0] ?? 'unknown';
    final toExtension = msg.to?.split(':')[1]?.split('@')[0] ?? 'unknown';
    
    final incomingMessage = Message(
      id: DateTime.now().toString(),
      fromExtension: fromExtension,
      toExtension: toExtension,
      text: msg.body ?? '',
      timestamp: DateTime.now(),
      type: MessageType.incoming,
      isRead: false,
    );

    setState(() {
      messages.add(incomingMessage);
    });

    // Tampilkan notification
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('📨 Pesan dari \$fromExtension: \${msg.body}'),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
*/

// ASTERISK CONFIGURATION EXAMPLE:
/*
=== extensions.conf ===
[from-internal]
exten => _.,1,NoOp(MESSAGE incoming from \${CHANNEL(caller_id_num)})
same => n,Log(NOTICE,Routing MESSAGE to \${EXTEN})
same => n,MessageSend(\${MESSAGE(from)},\${MESSAGE(to)})
same => n,Hangup()

=== sip.conf or pjsip.conf ===
[1001]
type=peer
auth=password123
context=from-internal
disallow=all
allow=ulaw
```

*/

// CATATAN PENTING:
// 1. Pastikan Asterisk dikonfigurasi untuk handle MESSAGE requests
// 2. Package sip_ua versi 1.1.0+ mungkin punya method sendMessage()
// 3. Method onNewMessage() akan dipanggil saat ada MESSAGE masuk dari SIP server
// 4. Untuk testing: gunakan SIP client lain (Linphone, Ekiga) untuk kirim message
// 5. Check Asterisk logs: asterisk -rvvv | grep MESSAGE
