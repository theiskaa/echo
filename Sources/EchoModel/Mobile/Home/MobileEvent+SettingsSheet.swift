extension MobileEvent {
  /// What the window does for `event`, done in Settings on iOS.
  ///
  /// - Parameter event: What the person did in Settings.
  public init(_ event: SettingsSheetEvent) {
    switch event {
    case .close: self = .closeSettings
    case .path(let pages): self = .settingsPath(pages)
    case .deviceName: self = .deviceName
    case .settings(let event): self = .settings(event)
    case .remaps(let on): self = .remaps(on)
    case .showKeys(let place): self = .showKeys(place)
    case .haptics(let on): self = .haptics(on)
    case .zoomToType(let on): self = .zoomToType(on)
    case .lineTyping(let on): self = .lineTyping(on)
    case .talkSize(let step): self = .talkSize(step)
    case .talkLanguage(let place): self = .talkLanguage(place)
    case .keyEditor(let event, let place): self = .keyEditor(event, place)
    case .shortcutEditor(let event): self = .shortcutEditor(event)
    case .periodEscapes(let on): self = .periodEscapes(on)
    case .swipeKey(let place): self = .swipeKey(place)
    case .pointing(let place): self = .pointing(place)
    case .mac(let id): self = .macPage(id)
    case .macPointing(let id, let place): self = .macPointing(id, place)
    case .trackingSpeed(let step): self = .trackingSpeed(step)
    case .leftHanded(let on): self = .leftHanded(on)
    case .dragging(let place): self = .dragging(place)
    case .sentFiles(let place): self = .sentFiles(place)
    case .fullScreen(let event): self = .fullScreen(event)
    case .showLesson: self = .showLesson
    }
  }
}
