#if DEBUG
  /// The device the window's samples are drawn for: its name and its system's, which their sentences say, its symbol,
  /// whether it has a menu bar, which decides what the bar's View menu holds, and whether fingers point on it as a
  /// trackpad's, which makes a controlled picture's room a trackpad and the View menu offer Use Touch. The gallery
  /// draws them for the device it runs on (``current``); a preview draws them for an iPad.
  public struct SampleDevice: Sendable {
    /// Its name, as a sentence says it: "this iPad".
    let name: String
    /// Its system's name.
    let system: String
    /// The symbol it is drawn with.
    let symbol: String
    /// Whether it has a menu bar.
    let menuBar: Bool
    /// Whether fingers point on it as a trackpad's while it controls a Mac, as its room's size says they do.
    let trackpad: Bool
    /// What Settings › Touch says Automatically picks on it.
    let automatically: String
    /// Whether the keys row's tools card holds Actions before the arrows, as an iPhone's does.
    let actionsKey: Bool

    /// An iPad.
    public static let iPad = SampleDevice(
      name: "iPad",
      system: "iPadOS",
      symbol: MacIcon.iPad.symbol,
      menuBar: true,
      trackpad: false,
      automatically: """
        Trackpad on this iPad, or Touch when it's upright and the Mac's screen leaves no room for the trackpad
        """,
      actionsKey: false
    )
    /// An iPhone.
    public static let iPhone = SampleDevice(
      name: "iPhone",
      system: "iOS",
      symbol: MacIcon.iPhone.symbol,
      menuBar: false,
      trackpad: true,
      automatically: "Trackpad on this iPhone",
      actionsKey: true
    )

    /// The device with fingers pointing as asked, as a sample launched to show one way of pointing has it.
    ///
    /// - Parameter trackpad: Whether fingers point as a trackpad's.
    /// - Returns: The device.
    public func pointing(trackpad: Bool) -> SampleDevice {
      SampleDevice(
        name: name,
        system: system,
        symbol: symbol,
        menuBar: menuBar,
        trackpad: trackpad,
        automatically: automatically,
        actionsKey: actionsKey
      )
    }

    /// The device the samples being made are for.
    @TaskLocal static var current = SampleDevice.iPad

    /// Makes samples for this device.
    ///
    /// - Parameter make: Makes them, reading ``current``.
    /// - Returns: What it made.
    func samples<Made>(_ make: () -> Made) -> Made {
      Self.$current.withValue(self, operation: make)
    }
  }
#endif
