import SwiftUI

/// How large a shortcut's keys are drawn (``ShortcutKeys``).
enum ShortcutKeysLook {
  /// Alone on a panel, as on iOS, raised on an edge.
  case large
  /// In a drawing in the Mac's Settings, flat, and fainter than a row's buttons.
  case small
  /// Alone on Keyboard in the Mac's Settings, as large as a real key, raised on an edge, with a plus between two.
  case grand

  /// A key's height, its least width, and its words' inset.
  var height: CGFloat {
    switch self {
    case .large: SettingsLayout.keyHeight
    case .small: SettingsLayout.smallKeySide
    case .grand: SettingsLayout.grandKeyHeight
    }
  }

  var least: CGFloat {
    switch self {
    case .large: SettingsLayout.keyLeast
    case .small: SettingsLayout.smallKeySide
    case .grand: SettingsLayout.grandKeyLeast
    }
  }

  var inset: CGFloat {
    switch self {
    case .large: SettingsLayout.keyInset
    case .small: SettingsLayout.smallKeyInset
    case .grand: SettingsLayout.grandKeyInset
    }
  }

  /// Between two keys.
  var gap: CGFloat {
    switch self {
    case .large: SettingsLayout.keyGap
    case .small: SettingsLayout.smallKeyGap
    case .grand: SettingsLayout.grandKeyGap
    }
  }

  /// A key's symbol, and its word.
  var symbol: Font {
    switch self {
    case .large: Typography.keySymbol
    case .small: Typography.smallKeySymbol
    case .grand: Typography.grandKeySymbol
    }
  }

  var word: Font {
    switch self {
    case .large: Typography.keyWord
    case .small: Typography.smallKeyWord
    case .grand: Typography.grandKeyWord
    }
  }

  /// A key's face, and its edge.
  var face: Color {
    switch self {
    case .large: Colors.listGround
    case .small: Colors.fillSoft
    case .grand: Colors.settingsKey
    }
  }

  var foot: Color {
    switch self {
    case .large, .grand: Colors.groupStroke
    case .small: .clear
    }
  }

  /// How far the edge shows under a key.
  var edge: CGFloat {
    switch self {
    case .large: SettingsLayout.keyEdge
    case .small: 0
    case .grand: SettingsLayout.grandKeyEdge
    }
  }

  /// A key's corner.
  var radius: CGFloat {
    switch self {
    case .large, .small: SettingsLayout.keyRadius
    case .grand: SettingsLayout.grandKeyRadius
    }
  }

  /// Whether a plus stands between two keys.
  var hasPlus: Bool {
    switch self {
    case .large, .small: false
    case .grand: true
    }
  }
}
