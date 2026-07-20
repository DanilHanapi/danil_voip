import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DialpadScreen extends StatefulWidget {
  final void Function(String number) onVoiceCall;
  final void Function(String number) onVideoCall;

  const DialpadScreen({
    super.key,
    required this.onVoiceCall,
    required this.onVideoCall,
  });

  @override
  State<DialpadScreen> createState() => _DialpadScreenState();
}

class _DialpadScreenState extends State<DialpadScreen> {
  final TextEditingController _dialController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String _number = '';

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  void _append(String value) {
    setState(() {
      _number += value;
      _dialController.text = _number;
    });
  }

  void _remove() {
    if (_number.isEmpty) return;
    setState(() {
      _number = _number.substring(0, _number.length - 1);
      _dialController.text = _number;
    });
  }

  void _clear() {
    setState(() {
      _number = '';
      _dialController.clear();
    });
  }

  void _call(bool video) {
    if (_number.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nomor tujuan terlebih dahulu')),
      );
      return;
    }
    if (video) {
      widget.onVideoCall(_number);
    } else {
      widget.onVoiceCall(_number);
    }
  }

  void _handleKeyEvent(RawKeyEvent event) {
    if (event.isKeyPressed(LogicalKeyboardKey.digit0)) {
      _append('0');
    } else if (event.isKeyPressed(LogicalKeyboardKey.digit1)) {
      _append('1');
    } else if (event.isKeyPressed(LogicalKeyboardKey.digit2)) {
      _append('2');
    } else if (event.isKeyPressed(LogicalKeyboardKey.digit3)) {
      _append('3');
    } else if (event.isKeyPressed(LogicalKeyboardKey.digit4)) {
      _append('4');
    } else if (event.isKeyPressed(LogicalKeyboardKey.digit5)) {
      _append('5');
    } else if (event.isKeyPressed(LogicalKeyboardKey.digit6)) {
      _append('6');
    } else if (event.isKeyPressed(LogicalKeyboardKey.digit7)) {
      _append('7');
    } else if (event.isKeyPressed(LogicalKeyboardKey.digit8)) {
      _append('8');
    } else if (event.isKeyPressed(LogicalKeyboardKey.digit9)) {
      _append('9');
    } else if (event.isKeyPressed(LogicalKeyboardKey.asterisk)) {
      _append('*');
    } else if (event.isKeyPressed(LogicalKeyboardKey.equal)) {
      _append('#');
    } else if (event.isKeyPressed(LogicalKeyboardKey.backspace)) {
      _remove();
    } else if (event.isKeyPressed(LogicalKeyboardKey.delete)) {
      _clear();
    } else if (event.isKeyPressed(LogicalKeyboardKey.enter) ||
        event.isKeyPressed(LogicalKeyboardKey.numpadEnter)) {
      _call(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWindows = Platform.isWindows;
    final windowsPadding = isWindows ? 16.0 : 24.0;
    final buttonSize = isWindows ? 60.0 : 75.0;

    return RawKeyboardListener(
      focusNode: _focusNode,
      onKey: _handleKeyEvent,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(windowsPadding),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(height: 10),
              // Display Area
              Column(
                children: [
                  Text(
                    _number.isEmpty ? 'Ketik Nomor' : _number,
                    style: TextStyle(
                      fontSize: _number.isEmpty ? 24 : 36,
                      color: _number.isEmpty ? Colors.grey : Colors.black87,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 2.0,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  const Divider(indent: 40, endIndent: 40),
                ],
              ),
              
              // Keypad Area
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 350),
                    child: GridView.count(
                      shrinkWrap: true,
                      crossAxisCount: 3,
                      childAspectRatio: 1.0,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        ...['1', '2', '3', '4', '5', '6', '7', '8', '9', '*', '0', '#'].map(
                          (digit) => Material(
                            color: Colors.grey.shade100,
                            shape: const CircleBorder(),
                            clipBehavior: Clip.hardEdge,
                            child: InkWell(
                              onTap: () => _append(digit),
                              child: Center(
                                child: Text(
                                  digit,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Action Buttons Area
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Voice Call Button
                    FloatingActionButton(
                      heroTag: 'voice_call',
                      onPressed: () => _call(false),
                      backgroundColor: Colors.green,
                      elevation: 4,
                      child: const Icon(Icons.call, color: Colors.white, size: 28),
                    ),
                    // Video Call Button
                    FloatingActionButton(
                      heroTag: 'video_call',
                      onPressed: () => _call(true),
                      backgroundColor: const Color(0xFF1E88E5),
                      elevation: 4,
                      child: const Icon(Icons.videocam, color: Colors.white, size: 28),
                    ),
                    // Backspace Button
                    Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.hardEdge,
                      child: InkWell(
                        onTap: _number.isNotEmpty ? _remove : null,
                        onLongPress: _number.isNotEmpty ? _clear : null,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Icon(
                            Icons.backspace_outlined,
                            color: _number.isNotEmpty ? Colors.grey.shade600 : Colors.grey.shade300,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _dialController.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}
