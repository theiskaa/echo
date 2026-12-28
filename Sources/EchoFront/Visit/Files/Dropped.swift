import Foundation

/// What was let go on a visit's picture: files on this device, or files an app promised, as Photos and Mail hand over
/// what is dragged from them.
package enum Dropped {
  /// Files and folders on this device.
  case files([URL])
  /// Files an app promised: what the card calls them, the name of one or how many, how many promises there are, and
  /// waiting for the app to hand them over into a folder of Echo's own; nil when none came.
  case promised(name: String, count: Int, handOver: () async -> HandedOver?)
}
