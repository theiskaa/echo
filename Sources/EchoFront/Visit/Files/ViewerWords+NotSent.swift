import EchoLink
import EchoModel
import EchoWire
import Foundation

/// The words of the card for files that didn't go from an iPhone or iPad: which, why under it, and what to do. `name`
/// is the other Mac's name.
extension ViewerWords {
  static let sendAgain = String(
    localized: "Send Again",
    comment: "Viewer: the card's button that sends files again after they failed"
  )

  static let dismissTransfer = String(
    localized: "Close",
    comment: "Viewer, VoiceOver: the ✕ on the card of files that failed, which puts it away and lets the files go"
  )

  static func notSent(_ file: String, count: Int) -> String {
    count == 1
      ? String(
        localized: "\(file) not sent",
        comment: "Viewer: a file didn't go to the other Mac; the reason is under it"
      )
      : String(localized: "\(count) items not sent", comment: "Viewer: files didn’t go; the reason is under it")
  }

  /// Why nothing of the files went, in a few words under which they are.
  ///
  /// - Parameters:
  ///   - end: How the transfer ended.
  ///   - bytes: The bytes of every file.
  ///   - name: The other Mac's name.
  /// - Returns: Why; nil for an end that isn't said so.
  static func whyNotSent(_ end: FileEnd, bytes: UInt64, name: String) -> String? {
    switch end {
    case .cut, .dropped:
      return String(
        localized: "The connection dropped",
        comment: "Viewer: why files weren't sent, under which they are"
      )
    case .notOpened:
      return String(
        localized: "\(name) didn’t answer in time",
        comment: "Viewer: why files weren't sent, under which they are; the name is the other Mac's"
      )
    case .refused(.locked):
      return String(
        localized: "\(name) was locked",
        comment: "Viewer: why files weren't sent, under which they are; the name is the other Mac's"
      )
    case .refused(.cantUseFolder):
      return String(
        localized: "\(name) couldn’t take files",
        comment: "Viewer: why files weren't sent, under which they are; the name is the other Mac's"
      )
    case .refused(.noRoom):
      let size = ByteCountFormatter.string(fromByteCount: Int64(clamping: bytes), countStyle: .file)
        .inSentence
      return String(
        localized: "\(name) has no room for \(size)",
        comment: "Viewer: why files weren't sent, under which they are: the other Mac, by name, is full"
      )
    case .landed, .unanswered, .refused, .failed, .displayChanged, .notKept, .notControlled:
      return nil
    }
  }
}
