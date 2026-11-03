/// App-wide availability, driven by Remote Config.
enum AppStatus {
  ok,

  /// This build is below the minimum supported build: force update.
  updateRequired,

  /// The service is temporarily unavailable.
  maintenance,
}
