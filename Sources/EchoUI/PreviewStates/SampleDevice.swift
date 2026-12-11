#if DEBUG
  /// The device the window's samples are drawn for: its name and its system's, which their sentences say, its symbol,
  /// and whether it has a menu bar, which decides what the bar's View menu holds. The gallery draws them for the device
  /// it runs on (``current``); a preview draws them for an iPad.
  public struct SampleDevice: Sendable {
    /// Its name, as a sentence says it: "this iPad".
    let name: String
    /// Its system's name.
    let system: String
    /// The symbol it is drawn with.
    let symbol: String
    /// Whether it has a menu bar.
    let menuBar: Bool

    /// An iPad.
    public static let iPad = SampleDevice(name: "iPad", system: "iPadOS", symbol: MacIcon.iPad.symbol, menuBar: true)
    /// An iPhone.
    public static let iPhone = SampleDevice(
      name: "iPhone",
      system: "iOS",
      symbol: MacIcon.iPhone.symbol,
      menuBar: false
    )

    /// The device the samples being made are for.
    @TaskLocal static var current = SampleDevice.iPad
  }
#endif
