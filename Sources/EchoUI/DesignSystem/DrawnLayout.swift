import SwiftUI

/// What a drawn device's screen shows, in shares of the screen's width, or of its height where it says so.
enum DrawnLayout {
  /// A desktop's menu bar, and its dock with the apps in it.
  static let menuBar: CGFloat = 0.03
  static let barOpacity = 0.4
  static let dock = CGSize(width: 0.5, height: 0.07)
  static let dockFoot: CGFloat = 0.015
  static let dockCorner: CGFloat = 0.022
  static let dockInset: CGFloat = 0.011
  static let dockApps = 9
  static let dockAppOpacity = 0.85

  /// A window on a desktop, its height a share of the screen's; its corner; and in it, by its own width, its sidebar,
  /// its inset and its lines, whose height and gap are shares of the screen's height.
  static let window = CGSize(width: 0.6, height: 0.56)
  static let windowCorner: CGFloat = 0.018
  static let windowSide: CGFloat = 0.28
  static let windowInset: CGFloat = 0.06
  static let windowLines: [CGFloat] = [0.52, 0.36, 0.46, 0.28]
  static let windowLine: CGFloat = 0.03
  static let windowLineGap: CGFloat = 0.05
  /// Echo's window, its height and the band over the picture in it shares of the screen's height, and the picture's
  /// inset in it.
  static let echo = CGSize(width: 0.76, height: 0.76)
  static let echoBand: CGFloat = 0.075
  static let echoInset: CGFloat = 0.012

  /// This Mac's screen in Echo on an iPad, and on an iPhone with the trackpad under it: from the sides and from the
  /// top, how tall it is, both by the screen's height, and its corner. The trackpad is as wide, a gap under it.
  static let padScreen = CGRect(x: 0.07, y: 0.105, width: 0.86, height: 0.8)
  static let padCorner: CGFloat = 0.03
  static let phoneScreen = CGRect(x: 0.03, y: 0.13, width: 0.94, height: 0.276)
  static let phoneTouch = CGRect(x: 0.03, y: 0.45, width: 0.94, height: 0.4)
  static let phoneCorner: CGFloat = 0.08

  /// The pointer on this Mac's drawn screen: its size, its edge, where on the screen it rests, and from how far away it
  /// comes.
  static let pointer: CGFloat = 20
  static let pointerEdge: CGFloat = 0.5
  static let pointerAt = UnitPoint(x: 0.46, y: 0.42)
  static let pointerFrom = CGSize(width: -30, height: 34)
}
