/// How a Chromium app is asked for its accessibility tree, which it builds only once an assistive app asks, so until
/// then Accessibility finds no text field and no caret in it: Electron's apps by `AXManualAccessibility`, Chromium's
/// browsers by `AXEnhancedUserInterface`. Pure.
enum WebTree: String, Codable, Sendable {
  /// An Electron app, as Slack, Discord or Visual Studio Code.
  case electron
  /// A Chromium browser, as Google Chrome.
  case browser

  /// Electron's framework, by its name in an app's `Contents/Frameworks`.
  static let electronFramework = "Electron Framework.framework"

  /// The attribute set on the app's element to ask for the tree.
  var attribute: String {
    switch self {
    case .electron:
      "AXManualAccessibility"
    case .browser:
      "AXEnhancedUserInterface"
    }
  }

  /// What an app's bundle says it is from the frameworks in it: Electron's by its name, else a Chromium browser where
  /// one holds Chromium's crash handler, as every Chromium framework does whatever the browser calls it; nil for any
  /// other app, which is never asked.
  ///
  /// - Parameters:
  ///   - frameworks: The names of the frameworks in its `Contents/Frameworks`.
  ///   - holdsChromium: Whether the framework named holds Chromium's crash handler.
  init?(frameworks: [String], holdsChromium: (String) -> Bool) {
    if frameworks.contains(Self.electronFramework) {
      self = .electron
    } else if frameworks.contains(where: holdsChromium) {
      self = .browser
    } else {
      return nil
    }
  }
}
