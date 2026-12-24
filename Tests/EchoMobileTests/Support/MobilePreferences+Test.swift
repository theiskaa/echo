import EchoFront

@testable import EchoMobile

extension MobilePreferences {
  /// The choices kept in `store` of someone who has been through the introduction, as every window here starts but in
  /// the introduction's own tests.
  static func introduced(_ store: PreferenceStore, kind: DeviceKind) -> MobilePreferences {
    let preferences = MobilePreferences(store, kind: kind)
    preferences.introduction.resolve(paired: true)
    return preferences
  }
}
