/// Feature flags for optional or not-yet-ready features.
/// Toggle these when you have the required setup (e.g. domain, SendGrid).
class FeatureFlags {
  FeatureFlags._();

  /// Parent email on first screen + "Notify parent via email" in share sheet.
  /// Set true when you have a domain and SendGrid.
  static const bool showParentEmailSetup = false;

  /// Topic text field(s) on the first screen ("Enter a topic..." + add more).
  /// Set false to hide; Generate will use "My topic" when empty.
  static const bool showTopicField = true;

  /// "Notify parent via email" option in the share bottom sheet (topic screen).
  /// Set true when you have SendGrid; requires showParentEmailSetup for saved email.
  static const bool showNotifyParentOption = false;
}
