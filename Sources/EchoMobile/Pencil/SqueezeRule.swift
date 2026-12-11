import CoreGraphics

/// Where a squeeze of the Pencil clicks with the secondary button: where it hovers, or where its tip last was when it
/// doesn't, as the person's squeeze setting allows. Set to run a shortcut or to do nothing, it clicks nowhere, so the
/// system's own shortcut runs alone. Pure.
nonisolated enum SqueezeRule {
  /// Where a squeeze clicks.
  ///
  /// - Parameters:
  ///   - setting: What the person set a squeeze to do.
  ///   - hovering: Where the Pencil hovers over the picture, in its own points, if it does.
  ///   - tip: Where its tip last was on the picture, in its own points, if it touched yet.
  /// - Returns: The point; nil for none.
  static func click(_ setting: SqueezeSetting, hovering: CGPoint?, tip: CGPoint?) -> CGPoint? {
    setting == .secondaryClick ? hovering ?? tip : nil
  }
}
