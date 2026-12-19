import EchoMobile
import UIKit

extension DeviceKind {
  /// The device the app runs on: an iPhone, a Duo among them, or an iPad. Read here alone, so nothing after asks.
  @MainActor static var current: DeviceKind {
    UIDevice.current.userInterfaceIdiom == .phone ? .iPhone : .iPad
  }
}
