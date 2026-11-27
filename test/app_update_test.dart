import 'package:flutter_test/flutter_test.dart';
import 'package:zakat_calculator/core/services/app_update_service.dart';

void main() {
  test('version comparison', () {
    expect(AppUpdateService.isVersionLower('1.0.0', '1.0.1'), isTrue);
    expect(AppUpdateService.isVersionLower('1.0.0+2', '1.0.0'), isFalse);
    expect(AppUpdateService.isVersionLower('1.2', '1.10.0'), isTrue);
    expect(AppUpdateService.isVersionLower('2.0.0', '1.9.9'), isFalse);
    expect(AppUpdateService.isVersionLower('1.0.0', ''), isFalse);
  });
}
