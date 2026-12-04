/// Formats the version read from the running build for Settings → About.
///
/// `version: 4.1.2+3` in pubspec.yaml arrives as [version] `4.1.2` and
/// [buildNumber] `3`, and is shown as `4.1.2 (build 3)`. An empty
/// [version] gives an empty label, which the About row shows as "—".
String appVersionLabel(String version, String buildNumber) {
  final trimmedVersion = version.trim();
  final trimmedBuild = buildNumber.trim();
  if (trimmedVersion.isEmpty) {
    return '';
  }
  if (trimmedBuild.isEmpty) {
    return trimmedVersion;
  }
  return '$trimmedVersion (build $trimmedBuild)';
}
