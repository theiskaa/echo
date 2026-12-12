/// How long a visit left, switched from or paused still lets what was copied on the other Mac reach this device, before
/// its session and files are let go.
enum LastCopyRule {
  /// A last copy made there arrives after the let go a disconnect sends, within this.
  static let copy = Duration.milliseconds(500)
  /// A copy that came by itself as the visit was left is let finish within this from leaving: the most that comes by
  /// itself, 32 MiB, at the 1.1 MB/s measured over the internet.
  static let fetch = Duration.seconds(30)
}
