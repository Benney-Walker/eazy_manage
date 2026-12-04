import 'package:eazy_manage/core/constants/app_version_label.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shows the version with its build number', () {
    expect(appVersionLabel('4.1.2', '3'), '4.1.2 (build 3)');
  });

  test('shows the version alone when there is no build number', () {
    expect(appVersionLabel('4.1.2', ''), '4.1.2');
  });

  test('is empty when the version could not be read', () {
    expect(appVersionLabel('', '3'), '');
  });

  test('ignores surrounding spaces', () {
    expect(appVersionLabel(' 4.1.2 ', ' 3 '), '4.1.2 (build 3)');
  });
}
