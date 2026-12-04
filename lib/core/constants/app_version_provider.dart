import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../logging/app_logger.dart';
import 'app_version_label.dart';

/// The version of the running build, e.g. `4.1.2 (build 3)`.
///
/// Read from the program itself (on Windows, the version resource that
/// `flutter build` stamps from pubspec.yaml), so bumping `version:` in
/// pubspec.yaml is the only step: there is no constant to keep in step.
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return appVersionLabel(info.version, info.buildNumber);
  } catch (error) {
    AppLog.w('app', 'Could not read the app version', error.toString());
    return '';
  }
});
