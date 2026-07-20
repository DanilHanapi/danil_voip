import 'package:danil_voip/services/sip_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sip_ua/sip_ua.dart';

void main() {
  group('SipService call state mapping', () {
    test('maps confirmed state to connected status', () {
      expect(
        SipService.mapCallStateToStatus(CallStateEnum.CONFIRMED),
        'Terhubung',
      );
    });

    test('maps stream state to media active status', () {
      expect(
        SipService.mapCallStateToStatus(CallStateEnum.STREAM),
        'Media Aktif',
      );
    });

    test('maps initiation state to ringing status', () {
      expect(
        SipService.mapCallStateToStatus(CallStateEnum.CALL_INITIATION),
        'Berdering',
      );
    });

    test('treats connected-like status as active', () {
      expect(SipService.isActiveCallStatus('Media Aktif'), isTrue);
      expect(SipService.isActiveCallStatus('CallStateEnum.CONFIRMED'), isTrue);
    });

    test('treats terminal status as ended', () {
      expect(SipService.isTerminalCallStatus('Panggilan Berakhir'), isTrue);
      expect(SipService.isTerminalCallStatus('Failed'), isTrue);
    });

    test('treats progress status as ringing before active', () {
      expect(SipService.isRingingCallStatus('Trying'), isTrue);
      expect(SipService.isRingingCallStatus('Connecting'), isTrue);
      expect(SipService.isActiveCallStatus('Trying'), isFalse);
      expect(SipService.isActiveCallStatus('Connecting'), isFalse);
    });
  });
}
