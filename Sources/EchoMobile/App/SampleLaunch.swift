#if DEBUG
  import CoreGraphics
  import Foundation

  /// A debug build launched to draw one of the window's sample states in place of the app, read once from the
  /// launch's arguments alone, so nothing kept in the defaults can turn the app into a sample: `-sample <name>` names
  /// the sample, `-width <points>` draws it that wide, as in a narrower window, `-compact YES` as one column wide,
  /// `-keyboard YES` brings the keyboard up over it, or `-keyboard other` another app's, `-screen white` or
  /// `-screen black` shows the Mac's screen all white or all black, and `-stage touch` or `-stage trackpad` stands a
  /// live stage over the sample's picture, controlling a Mac that isn't there, fingers pointing so.
  /// A narrower window is approximate: the sample is narrowed inside the device's whole window.
  struct SampleLaunch {
    /// The sample's name.
    let name: String
    /// How wide it is drawn, in points; nil for the window's width.
    let width: CGFloat?
    /// Whether it is drawn one column wide.
    let compact: Bool
    /// Whether the keyboard comes up over it: "YES" for one of Echo's own, "other" for another app's.
    let keyboard: String?
    /// The Mac's screen as one colour, "white" or "black"; nil for the sample's own picture.
    let screen: String?
    /// How fingers point on a live stage over the picture, "touch" or "trackpad"; nil for no stage.
    let stage: String?

    /// The launch's sample, if it asked for one.
    static let current: SampleLaunch? = {
      let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
      guard let name = arguments["sample"] as? String else {
        return nil
      }
      let width = (arguments["width"] as? String)
        .flatMap(Double.init)
        .map { CGFloat($0) }
      return SampleLaunch(
        name: name,
        width: width,
        compact: arguments["compact"] as? String == "YES",
        keyboard: arguments["keyboard"] as? String,
        screen: arguments["screen"] as? String,
        stage: arguments["stage"] as? String
      )
    }()
  }
#endif
