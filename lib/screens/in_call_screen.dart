import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:sip_ua/sip_ua.dart';
import '../services/sip_service.dart';

class InCallScreen extends StatefulWidget {
  final String contactExtension;
  final String userExtension;
  final String serverIp;
  final bool isVideoCall;

  const InCallScreen({
    super.key,
    required this.contactExtension,
    required this.userExtension,
    required this.serverIp,
    required this.isVideoCall,
  });

  @override
  State<InCallScreen> createState() => _InCallScreenState();
}

class _InCallScreenState extends State<InCallScreen> {
  final SipService _sipService = SipService.instance;
  Timer? _timer;
  Timer? _closeTimer;
  Duration _callDuration = Duration.zero;
  bool _isClosing = false;
  bool _hasConnected = false;
  bool _timerStarted = false;
  String _callStatusText = 'Berdering';
  SipCallStatusCallback? _previousCallStatusCallback;

  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
  bool _isMuted = false;
  bool _isCameraOn = true;
  bool _isSpeakerEnabled = true;
  bool _renderersInitialized = false;

  @override
  void initState() {
    super.initState();
    _initRenderers();
    _previousCallStatusCallback = _sipService.onCallStatusChanged;
    _sipService.onCallStatusChanged = (status, call) {
      _handleCallStatusChanged(status, call);
      _previousCallStatusCallback?.call(status, call);
    };
    
    _sipService.localStream.addListener(_onLocalStreamChanged);
    _sipService.remoteStream.addListener(_onRemoteStreamChanged);

    // Check if call is already connected
    final currentCall = _sipService.currentCall.value;
    if (currentCall != null) {
      _handleCallStatusChanged(_sipService.callStatus.value, currentCall);
    }
  }

  void _onLocalStreamChanged() {
    if (mounted && widget.isVideoCall && _renderersInitialized) {
      _localRenderer.srcObject = _sipService.localStream.value;
      setState(() {});
    }
  }

  void _onRemoteStreamChanged() {
    if (mounted && widget.isVideoCall && _renderersInitialized) {
      _remoteRenderer.srcObject = _sipService.remoteStream.value;
      setState(() {});
    }
  }

  Future<void> _initRenderers() async {
    if (widget.isVideoCall) {
      try {
        await _localRenderer.initialize();
        await _remoteRenderer.initialize();
        if (mounted) {
          setState(() {
            _renderersInitialized = true;
          });
          
          if (_sipService.localStream.value != null) {
            _localRenderer.srcObject = _sipService.localStream.value;
          }
          if (_sipService.remoteStream.value != null) {
            _remoteRenderer.srcObject = _sipService.remoteStream.value;
          }

          final currentCall = _sipService.currentCall.value;
          if (currentCall != null) {
             _handleCallStatusChanged(_sipService.callStatus.value, currentCall);
          }
        }
      } catch (e) {
        print("Error initializing renderers: $e");
      }
    }
  }

  void _handleCallStatusChanged(String status, Call? call) {
    if (!mounted || _isClosing) return;

    setState(() {
      _callStatusText = _mapCallStatus(status);
    });

    if (SipService.isActiveCallStatus(status)) {
      _hasConnected = true;
      _closeTimer?.cancel();
      _startCallTimer();
      return;
    }

    if (SipService.isTerminalCallStatus(status)) {
      _stopCallTimer();
      _closeTimer?.cancel();
      _closeTimer = Timer(const Duration(milliseconds: 1500), () {
        if (mounted && !_isClosing) {
          _closeCallScreen();
        }
      });
    }
  }

  void _startCallTimer() {
    if (_timerStarted) return;
    _timerStarted = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isClosing) return;
      setState(() {
        _callDuration = _callDuration + const Duration(seconds: 1);
      });
    });
  }

  void _stopCallTimer() {
    if (!_timerStarted) return;
    _timerStarted = false;
    _timer?.cancel();
    _timer = null;
  }

  String _mapCallStatus(String status) {
    switch (status) {
      case 'Memanggil...':
      case 'Calling':
      case 'Berdering':
      case 'Trying':
      case 'Connecting':
      case 'Ringing':
      case 'Progress':
        return 'Berdering';
      case 'Terhubung':
      case 'Media Aktif':
        return 'Terhubung';
      case 'Panggilan Berakhir':
      case 'Failed':
        return 'Panggilan Berakhir';
      default:
        return status;
    }
  }

  void _closeCallScreen() {
    if (_isClosing || !mounted) return;
    _isClosing = true;
    _closeTimer?.cancel();
    if (Navigator.canPop(context)) {
      Navigator.of(context).pop();
    }
  }

  void _toggleMute() {
    final call = _sipService.currentCall.value;
    if (call != null) {
      _isMuted = !_isMuted;
      if (_isMuted) {
        call.mute(true, false);
      } else {
        call.unmute(true, false);
      }
      setState(() {});
    }
  }

  Future<void> _toggleCamera() async {
    final call = _sipService.currentCall.value;
    if (call != null) {
      _isCameraOn = !_isCameraOn;
      if (!_isCameraOn) {
         call.mute(false, true);
      } else {
         call.unmute(false, true);
      }
      setState(() {});
    }
  }

  void _toggleSpeaker() {
    setState(() {
      _isSpeakerEnabled = !_isSpeakerEnabled;
    });
  }

  Future<void> _endCall() async {
    await _sipService.hangup();
    _closeCallScreen();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('In Call: ${widget.contactExtension}'),
        backgroundColor: Colors.red,
      ),
      body: Stack(
        children: [
          if (widget.isVideoCall && _renderersInitialized)
            Positioned.fill(
              child: Container(
                color: Colors.black,
                child: RTCVideoView(_remoteRenderer, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
              ),
            ),
          
          if (widget.isVideoCall && !_renderersInitialized)
            Positioned.fill(
              child: Container(
                color: Colors.black,
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Colors.white),
                      SizedBox(height: 16),
                      Text('Menyiapkan Kamera...', style: TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ),

          if (!widget.isVideoCall)
            Positioned.fill(
              child: Center(
                child: Opacity(
                  opacity: 0.15,
                  child: Image.asset(
                    'assets/logo.png',
                    width: 250,
                    height: 250,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            
          Column(
            children: [
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const SizedBox(height: 40),
                      Text(
                        widget.contactExtension,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: widget.isVideoCall ? Colors.white : Colors.black,
                          shadows: widget.isVideoCall ? [const Shadow(color: Colors.black, blurRadius: 4)] : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _callStatusText,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: widget.isVideoCall ? Colors.blue[200] : Colors.blueAccent,
                          shadows: widget.isVideoCall ? [const Shadow(color: Colors.black, blurRadius: 2)] : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _formatDuration(_callDuration),
                        style: TextStyle(
                          fontSize: 18, 
                          color: widget.isVideoCall ? Colors.white70 : Colors.grey,
                          shadows: widget.isVideoCall ? [const Shadow(color: Colors.black, blurRadius: 2)] : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildControlButton(
                      icon: Icons.mic_off,
                      label: _isMuted ? 'Unmute' : 'Mute',
                      color: _isMuted ? Colors.red : Colors.blue,
                      onPressed: _toggleMute,
                    ),
                    _buildControlButton(
                      icon: Icons.volume_up,
                      label: _isSpeakerEnabled ? 'Speaker' : 'Earpiece',
                      color: Colors.orange,
                      onPressed: _toggleSpeaker,
                    ),
                    if (widget.isVideoCall)
                      _buildControlButton(
                        icon: Icons.videocam,
                        label: _isCameraOn ? 'Video Off' : 'Video On',
                        color: _isCameraOn ? Colors.blueGrey : Colors.red,
                        onPressed: _toggleCamera,
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 20.0),
                child: FloatingActionButton(
                  onPressed: _endCall,
                  backgroundColor: Colors.red,
                  child: const Icon(Icons.call_end),
                ),
              ),
            ],
          ),
          
          if (widget.isVideoCall && _renderersInitialized)
            Positioned(
              right: 20,
              bottom: 150,
              child: Container(
                width: 100,
                height: 150,
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: RTCVideoView(_localRenderer, mirror: true, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Column(
      children: [
        ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            shape: const CircleBorder(),
            backgroundColor: color,
            padding: const EdgeInsets.all(16),
          ),
          child: Icon(icon, size: 28, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 12, color: widget.isVideoCall ? Colors.white : Colors.black)),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _sipService.localStream.removeListener(_onLocalStreamChanged);
    _sipService.remoteStream.removeListener(_onRemoteStreamChanged);
    _sipService.onCallStatusChanged = _previousCallStatusCallback;
    _closeTimer?.cancel();
    _timer?.cancel();
    if (widget.isVideoCall) {
      _localRenderer.dispose();
      _remoteRenderer.dispose();
    }
    super.dispose();
  }
}
