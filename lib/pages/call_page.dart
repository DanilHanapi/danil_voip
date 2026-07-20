import 'package:flutter/material.dart';
import 'package:sip_ua/sip_ua.dart';

class CallPage extends StatefulWidget {
  final String serverIp;
  final String userExtension;
  final Color statusColor;
  final String callStatus;
  final Call? currentCall;
  final Function(String) onCallMade;
  final Function() onHangup;

  const CallPage({
    super.key,
    required this.serverIp,
    required this.userExtension,
    required this.statusColor,
    required this.callStatus,
    required this.currentCall,
    required this.onCallMade,
    required this.onHangup,
  });

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  final TextEditingController _dialController = TextEditingController();
  String _displayNumber = '';

  void _addDigit(String digit) {
    setState(() {
      _displayNumber += digit;
      _dialController.text = _displayNumber;
    });
  }

  void _backspace() {
    setState(() {
      if (_displayNumber.isNotEmpty) {
        _displayNumber = _displayNumber.substring(0, _displayNumber.length - 1);
        _dialController.text = _displayNumber;
      }
    });
  }

  void _clearDisplay() {
    setState(() {
      _displayNumber = '';
      _dialController.text = '';
    });
  }

  void _makeCall() {
    if (_displayNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan nomor terlebih dahulu')),
      );
      return;
    }

    widget.onCallMade(_displayNumber);
    // Jangan clear display saat call sedang berlangsung
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 10.0),
      child: Column(
        children: [
          // Display Number/Call Status
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  _displayNumber.isEmpty ? 'Siap Panggil' : _displayNumber,
                  style: TextStyle(
                    fontSize: _displayNumber.isEmpty ? 13 : 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.callStatus,
                  style: TextStyle(
                    fontSize: 12,
                    color: widget.statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Numpad (Compact)
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.0,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
            children: [
              // Nomor 1-9
              ...['1', '2', '3', '4', '5', '6', '7', '8', '9'].map((digit) {
                return _buildNumpadButton(digit, () => _addDigit(digit));
              }),
              // Tombol * (0 row, left)
              _buildNumpadButton('*', () => _addDigit('*')),
              // Tombol 0 (0 row, center)
              _buildNumpadButton('0', () => _addDigit('0')),
              // Tombol # (0 row, right)
              _buildNumpadButton('#', () => _addDigit('#')),
            ],
          ),
          const SizedBox(height: 10),

          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              FloatingActionButton(
                mini: true,
                onPressed: _backspace,
                backgroundColor: Colors.amber,
                child: const Icon(Icons.backspace, size: 18),
              ),
              FloatingActionButton(
                onPressed: _makeCall,
                backgroundColor: Colors.green,
                child: const Icon(Icons.call, size: 26),
              ),
              FloatingActionButton(
                mini: true,
                onPressed: _clearDisplay,
                backgroundColor: Colors.grey,
                child: const Icon(Icons.clear, size: 18),
              ),
            ],
          ),
          if (widget.currentCall != null)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: SizedBox(
                width: double.infinity,
                height: 45,
                child: FloatingActionButton(
                  onPressed: widget.onHangup,
                  backgroundColor: Colors.red,
                  child: const Icon(Icons.call_end, size: 20),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNumpadButton(String label, VoidCallback onPressed) {
    return Material(
      color: Colors.blue[50],
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue, width: 0.8),
          ),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _dialController.dispose();
    super.dispose();
  }
}
