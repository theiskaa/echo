import EchoWire

/// The Mac's limits for sound, in one place. None is measured on devices yet.
enum SoundLimits {
  /// How long a capture's start is waited for, as long as the viewer waits for it: ScreenCaptureKit may never answer.
  static let startLasts = SoundWaits.captureStart
  /// How long a capture's stop is waited for before it runs on alone, as the picture's.
  static let stopLasts = Duration.seconds(2)
  /// How often the lease is checked while sound goes.
  static let leaseCheck = Duration.seconds(1)
  /// How many lease checks the viewer may go unheard on the control lane before its sound stops: a mute that can't
  /// reach this Mac ends the capture within this many seconds. Its probe replies come every 250 ms while it listens
  /// (``ProbeBeat``), twenty a lease, on a stream that sends a lost one again.
  static let leaseChecks = 5
  /// How many lease checks go between two log lines of what was sent so far: one every 10 s.
  static let checksPerLog = 10
  /// How many datagrams in a row the connection may refuse before sound is unavailable for the ask.
  static let failuresInARow = 50
  /// How many capture callbacks' batches wait for the sender, the newest kept: about 85 ms at ScreenCaptureKit's
  /// 1,024 frames a callback, so what waits never plays later than the viewer's queue would keep it.
  static let waitingBatches = 4
}
