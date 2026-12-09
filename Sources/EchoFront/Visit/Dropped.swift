import Foundation

/// What was let go on a visit's picture: files on this device, or files an app promised, as Photos and Mail hand over
/// what is dragged from them.
package enum Dropped {
  /// Files and folders on this device.
  case files([URL])
  /// Files an app promised: the first one's name, how many promises there are, and receiving them into a folder of
  /// Echo's own, which gives the files that came, the folder to remove once they are sent and how many never came; nil
  /// when none came.
  case promised(name: String, count: Int, receive: () async -> (files: [URL], folder: URL, missed: Int)?)
}
