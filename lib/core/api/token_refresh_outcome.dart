/// The result of attempting to renew the access token with the refresh token.
enum TokenRefreshOutcome {
  /// A new access token was obtained (and persisted).
  refreshed,

  /// There is no refresh token stored — nothing to renew with.
  noRefreshToken,

  /// The server rejected the refresh token (401) — the session is truly over.
  rejected,

  /// A transient failure (offline, timeout, 5xx) — keep the session and retry.
  unavailable,
}
