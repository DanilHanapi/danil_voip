import 'package:danil_voip/services/webrtc_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WebRTCService media constraints', () {
    test('creates audio-only constraints when video is disabled', () {
      final constraints = WebRTCService.buildMediaConstraints(withVideo: false);

      expect(constraints['audio'], isTrue);
      expect(constraints['video'], isFalse);
    });

    test('creates video-enabled constraints when video is enabled', () {
      final constraints = WebRTCService.buildMediaConstraints(withVideo: true);

      expect(constraints['audio'], isTrue);
      expect(constraints['video'], isA<Map>());
      expect(constraints['video']['facingMode'], 'user');
    });
  });
}
