import Foundation

extension PreferenceStore {
  /// The app's own user defaults.
  package static var standard: PreferenceStore {
    live(.standard)
  }

  /// Kept in user defaults.
  ///
  /// - Parameter defaults: The user defaults.
  /// - Returns: The store.
  package static func live(_ defaults: UserDefaults) -> PreferenceStore {
    PreferenceStore(
      value: defaults.object(forKey:),
      keep: defaults.set(_:forKey:),
      register: defaults.register(defaults:),
      domain: defaults.persistentDomain(forName:),
      isOn: defaults.bool(forKey:)
    )
  }
}
