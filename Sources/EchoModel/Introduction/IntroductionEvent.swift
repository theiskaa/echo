/// What the person does in the introduction, beyond what the window's other events say already.
public enum IntroductionEvent: Equatable, Sendable {
  /// The main button: Get Started, Continue, Not Now, Done.
  case next
  /// The round button at the page's leading corner.
  case back
  /// Not Now on the welcome, which leaves the introduction for Echo itself.
  case skip
  /// Finish setting up, from the sidebar's row.
  case resume
  /// Picks what this Mac is for: shared, or only for seeing others. It takes effect on Continue.
  case share(Bool)
  /// On iOS: opens the sheet for adding a Mac with every way in it, scanning its code one of them, as the home's Other
  /// Ways to Add a Device does.
  case otherWays
  /// On iOS: opens Echo's page in the system's settings, as Local Network is off.
  case openSystemSettings
  /// On a Mac: what a row of Settings does where the page shows it, as Allow…, Reopen, Show Code and Tailscale's.
  case settings(SettingsEvent)
}
