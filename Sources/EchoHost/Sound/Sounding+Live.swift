extension Sounding {
  /// What this Mac plays, through ScreenCaptureKit and Apple's Opus encoder.
  static var live: Sounding {
    Sounding { profile, carry in
      guard let capture = SoundCapture(profile: profile, carry: carry) else {
        return nil
      }
      return Listening(cookie: capture.cookie, start: { await capture.start() }, stop: { await capture.stop() })
    }
  }
}
