import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/message.dart';
import '../services/chat_api_service.dart';
import '../services/database_service.dart';
import '../services/file_upload_service.dart';
import '../services/sip_service.dart';

class ChatDetailScreen extends StatefulWidget {
  final String userExtension;
  final String contactExtension;
  final Future<void> Function(String messageText, String contactExtension)
  onSendMessage;

  const ChatDetailScreen({
    super.key,
    required this.userExtension,
    required this.contactExtension,
    required this.onSendMessage,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late List<Message> _messages;
  bool _loading = true;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _loadConversation();
    SipService.instance.incomingMessageStream.stream.listen((message) {
      if ((message.fromExtension == widget.contactExtension &&
              message.toExtension == widget.userExtension) ||
          (message.fromExtension == widget.userExtension &&
              message.toExtension == widget.contactExtension)) {
        setState(() {
          _messages.add(message);
        });
        _scrollToBottom();
      }
    });
  }

  Future<void> _loadConversation() async {
    final localMessages = await DatabaseService.instance.fetchMessagesBetween(
      widget.userExtension,
      widget.contactExtension,
    );

    try {
      final apiMessages = await ChatApiService.instance.fetchMessages(
        userExtension: widget.userExtension,
        contactExtension: widget.contactExtension,
      );
      final mergedMessages = _mergeMessages(localMessages, apiMessages);
      for (final message in apiMessages) {
        await DatabaseService.instance.saveMessage(message);
      }
      if (mounted) {
        setState(() {
          _messages = mergedMessages;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _messages = localMessages;
          _loading = false;
        });
      }
    }

    _scrollToBottom();
  }

  Future<void> _pickAndSendFile() async {
    if (_isUploading) return;

    final result = await FilePicker.pickFiles(
      allowMultiple: false,
      withData: false,
    );

    if (result == null || result.files.isEmpty) {
      return;
    }

    final filePath = result.files.single.path;
    if (filePath == null) {
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      final file = File(filePath);
      final uploadService = FileUploadService(
        uploadEndpoint: '${ChatApiService.instance.baseUrl}/upload_file.php',
      );
      final uploadedUrl = await uploadService.uploadFile(file);
      final linkText = uploadedUrl;
      _messageController.text = linkText;
      await _send();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengunggah berkas: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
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

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    _messageController.clear();

    final outgoingMessage = Message(
      id: DateTime.now().toString(),
      fromExtension: widget.userExtension,
      toExtension: widget.contactExtension,
      text: text,
      timestamp: DateTime.now(),
      type: MessageType.outgoing,
      ownerExtension: widget.userExtension,
      isRead: true,
      status: 'sent',
    );

    setState(() {
      _messages.add(outgoingMessage);
    });
    _scrollToBottom();

    try {
      await widget.onSendMessage(text, widget.contactExtension);
    } catch (_) {
      // Keep the message visible even if send fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Chat ${widget.contactExtension}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isOutgoing = message.type == MessageType.outgoing;
                      return Row(
                        mainAxisAlignment: isOutgoing
                            ? MainAxisAlignment.end
                            : MainAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.7,
                            ),
                            decoration: BoxDecoration(
                              color: isOutgoing
                                  ? Colors.green[400]
                                  : Colors.grey[300],
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: isOutgoing
                                    ? const Radius.circular(16)
                                    : const Radius.circular(0),
                                bottomRight: isOutgoing
                                    ? const Radius.circular(0)
                                    : const Radius.circular(16),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: isOutgoing
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                              children: [
                                _buildMessageContent(message, isOutgoing),
                                const SizedBox(height: 6),
                                Text(
                                  _formatTimestamp(message.timestamp),
                                  style: TextStyle(
                                    color: isOutgoing
                                        ? Colors.white70
                                        : Colors.black54,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  color: Colors.grey[100],
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _pickAndSendFile,
                        icon: _isUploading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.attach_file),
                        tooltip: 'Kirim berkas',
                      ),
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: 'Ketik pesan...',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FloatingActionButton.small(
                        onPressed: _send,
                        child: const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildMessageContent(Message message, bool isOutgoing) {
    final url = _extractFirstUrl(message.text);
    final isOnlyUrl = url != null && url == message.text.trim();
    final textColor = isOutgoing ? Colors.white : Colors.black87;

    if (url != null && _isImageUrl(url)) {
      return Column(
        crossAxisAlignment: isOutgoing
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: () => _openUrl(url),
            child: Container(
              margin: EdgeInsets.only(bottom: isOnlyUrl ? 0 : 8),
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.black12,
              ),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return SizedBox(
                    width: 180,
                    height: 120,
                    child: Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: 180,
                    height: 120,
                    alignment: Alignment.center,
                    color: Colors.black12,
                    child: const Icon(Icons.broken_image, size: 40),
                  );
                },
              ),
            ),
          ),
          if (!isOnlyUrl) Text(message.text, style: TextStyle(color: textColor)),
        ],
      );
    }

    if (isOnlyUrl) {
      final fileName = Uri.parse(url).pathSegments.last;
      return GestureDetector(
        onTap: () => _openUrl(url),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insert_drive_file, color: textColor),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                fileName.isNotEmpty ? fileName : 'Lampiran',
                style: TextStyle(
                  color: textColor,
                  decoration: TextDecoration.underline,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: url != null ? () => _openUrl(url) : null,
      child: Text(
        message.text,
        style: TextStyle(
          color: textColor,
          decoration: url != null
              ? TextDecoration.underline
              : TextDecoration.none,
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }

  String? _extractFirstUrl(String text) {
    final match = RegExp(r'https?://[^\s]+').firstMatch(text);
    return match?.group(0);
  }

  bool _isImageUrl(String url) {
    final lower = url.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp');
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await canLaunchUrl(uri)) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
