import Foundation

/// What the app reads of its bundle and its launch, once, as the scene is made: the version and build Settings shows
/// at its foot, and in a debug build what the launch's arguments ask for; and the splash, which a launch has once. Only
/// the launch's arguments are read, so nothing kept in the defaults can turn the app into a sample, pin a step, scan,
/// ask for a Mac or check the speaker.
struct MobileConfiguration {
  /// The app's version and build, as Settings shows them at its foot.
  let version: (number: String, build: String)
  /// Whether the launch has the splash, until the first window takes it, so a window made again later has none.
  var splash: Bool? = true
  #if DEBUG
    /// The sample the launch draws in place of the app (``SampleLaunch``).
    let sample: SampleLaunch?
    /// The scan the launch runs with no camera, or the read it holds (``ScanPin``).
    let scan: ScanPin?
    /// The saving step the launch holds (``SavingPin``).
    let saving: SavingPin?
    /// The Mac the launch asks for, until the first window takes it (``GlancePin``).
    var glance: GlancePin?
    /// The speaker check the launch runs, until the first window starts it (``SpeakerProbeLaunch``).
    var speakerProbe: SpeakerProbeLaunch?
  #endif

  /// A configuration from what the bundle and the launch say.
  ///
  /// - Parameters:
  ///   - version: The app's version and build.
  ///   - arguments: The launch's arguments, by name; a release build reads none.
  init(version: (number: String, build: String), arguments: [String: Any]) {
    self.version = version
    #if DEBUG
      sample = SampleLaunch(arguments: arguments)
      scan = ScanPin(arguments: arguments)
      saving = SavingPin(arguments: arguments)
      glance = GlancePin(arguments: arguments)
      speakerProbe = SpeakerProbeLaunch(arguments: arguments)
    #endif
  }

  /// The app's own: the version and build in its bundle, and in a debug build its launch's arguments. A release build
  /// never reads them, so the argument domain isn't in its binary at all.
  ///
  /// - Returns: The configuration.
  static func live() -> MobileConfiguration {
    #if DEBUG
      let arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
    #else
      let arguments: [String: Any] = [:]
    #endif
    return MobileConfiguration(
      version: (
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
      ),
      arguments: arguments
    )
  }
}
