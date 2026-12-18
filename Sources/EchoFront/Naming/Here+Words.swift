import Foundation

/// How a sentence names the device the person is at, so each sentence is written once and says every device's own.
extension Here {
  /// The device inside a sentence: "this Mac", "this iPad" or "this iPhone".
  package var named: String {
    switch self {
    case .mac: String(localized: "this Mac", comment: "The Mac the person is at, inside a sentence")
    case .iPad: String(localized: "this iPad", comment: "The iPad the person holds, inside a sentence")
    case .iPhone: String(localized: "this iPhone", comment: "The iPhone the person holds, inside a sentence")
    }
  }

  /// The device as a sentence begins with it: "This Mac", "This iPad" or "This iPhone".
  package var namedFirst: String {
    switch self {
    case .mac: String(localized: "This Mac", comment: "The Mac the person is at, as a sentence's first words")
    case .iPad: String(localized: "This iPad", comment: "The iPad the person holds, as a sentence's first words")
    case .iPhone: String(localized: "This iPhone", comment: "The iPhone the person holds, as a sentence's first words")
    }
  }

  /// The kind of device alone: "Mac", "iPad" or "iPhone".
  package var kind: String {
    switch self {
    case .mac: String(localized: "Mac", comment: "The kind of device a Mac is, inside a sentence")
    case .iPad: String(localized: "iPad", comment: "The kind of device an iPad is, inside a sentence")
    case .iPhone: String(localized: "iPhone", comment: "The kind of device an iPhone is, inside a sentence")
    }
  }

  /// The device's system, by Apple's name for it: "macOS", "iPadOS" or "iOS".
  package var system: String {
    switch self {
    case .mac: String(localized: "macOS", comment: "A Mac's system, inside a sentence")
    case .iPad: String(localized: "iPadOS", comment: "An iPad's system, inside a sentence")
    case .iPhone: String(localized: "iOS", comment: "An iPhone's system, inside a sentence")
    }
  }

  /// The device a sentence names when only a device held in the hand says it, as of scanning a code or of saving
  /// energy: itself, and for a Mac, which never says one, an iPad.
  package var inHand: Here {
    switch self {
    case .mac: .iPad
    case .iPad, .iPhone: self
    }
  }

  /// Whether the person taps the device's glass, where a Mac's pointer clicks.
  package var isTapped: Bool {
    switch self {
    case .mac: false
    case .iPad, .iPhone: true
    }
  }
}
