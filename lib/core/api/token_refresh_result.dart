import 'token_refresh_outcome.dart';

class TokenRefreshResult {
  final TokenRefreshOutcome outcome;
  final String? token;
  const TokenRefreshResult(this.outcome, [this.token]);

  bool get ok => outcome == TokenRefreshOutcome.refreshed;
}
