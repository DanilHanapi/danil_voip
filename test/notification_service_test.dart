import 'package:danil_voip/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NotificationService', () {
    test('builds a stable notification id for a call key', () {
      final first = NotificationService.buildIncomingCallNotificationId(
        '1002|sip:1002@server',
      );
      final second = NotificationService.buildIncomingCallNotificationId(
        '1002|sip:1002@server',
      );
      expect(first, second);
      expect(first, isNonZero);
    });
  });
}
