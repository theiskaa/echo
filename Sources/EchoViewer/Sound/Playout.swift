/// The decoded sound waiting to play, kept a little ahead of the speaker, which takes it a chunk at a time on its own
/// clock. It starts only once ``target`` frames wait, so a late packet doesn't starve it at once; the target may be
/// moved as the network shows how unevenly it delivers, and is taken up as sound starts again. What it plays never
/// jumps: it fades in where sound starts, out where it stops or runs dry, and across a cut. It never falls further
/// behind than ``most``: past that it drops the oldest sound, down to the target, as the freshest is what the picture
/// shows. The two Macs' clocks drift apart by a little; it follows by playing a thousandth faster or slower, too little
/// to hear, until the sound waiting is back near the target. A run that ended plays out whole, however little of it
/// waits, so a short sound is never held back for the next.
struct Playout: Sendable {
  /// Frames a fade lasts: 2.5 ms at 48 kHz, short enough to keep a word whole, long enough not to click.
  static let fade = 120
  /// How much faster or slower it plays to follow the other Mac's clock: a thousandth, under any pitch change heard.
  static let drift = 0.001
  // How quickly the level it steers by follows the level now, for each 10 ms played: over about half a second.
  private static let smoothing = 0.02
  private static let smoothingFrames = 480.0

  /// The channels, interleaved.
  let channels: Int
  /// The frames that wait before it starts, and that it steers back to.
  private(set) var target: Int
  /// The most frames that wait: past this the oldest goes.
  private(set) var most: Int

  private var samples: [Float] = []
  private var start = 0
  // Where between two frames the next read begins.
  private var phase = 0.0
  private var playing = false
  // Frames of the fade in still to play from the next read.
  private var fadingIn = 0
  // Whether what is pushed next starts where sound was cut, so it fades in.
  private var cut = false
  // Whether the sound waiting is the end of a run, which plays out whole however little waits.
  private var ending = false
  private var smoothed = 0.0
  private var steering = 1.0

  /// What it did to keep sound going, for the session's record.
  private(set) var counts = PlayoutCounts()

  /// A playout of this many channels, waiting for `target` frames, never more than `most`.
  ///
  /// - Parameters:
  ///   - channels: The channels, 1 or more.
  ///   - target: The frames to start with and steer to.
  ///   - most: The most frames that wait, at least the target.
  init(channels: Int, target: Int, most: Int) {
    self.channels = max(channels, 1)
    self.target = max(target, 1)
    self.most = max(most, self.target)
    samples.reserveCapacity((self.most + self.target) * self.channels)
  }

  /// Aims to keep this many frames waiting from now: sound that plays steers towards it, and sound that ran dry waits
  /// for it before it starts again. Twice as many may wait before the oldest goes, but a lower aim never cuts what
  /// already waits: that drains as it steers.
  ///
  /// - Parameter frames: The frames, 1 or more.
  mutating func aim(_ frames: Int) {
    target = max(frames, 1)
    most = max(2 * target, min(most, level + target))
  }

  /// Whether sound plays now, rather than waiting for enough to start.
  var isPlaying: Bool {
    playing
  }

  /// The frames waiting to play.
  var level: Int {
    (samples.count - start) / channels
  }

  /// Takes sound decoded in order, interleaved: after a cut it fades in.
  ///
  /// - Parameter sound: The samples, a whole number of frames.
  mutating func push(_ sound: [Float]) {
    let frames = sound.count / channels
    guard frames > 0 else {
      return
    }
    let from = samples.count
    samples.append(contentsOf: sound[0..<(frames * channels)])
    ending = false
    if cut {
      cut = false
      ramp(from: from, frames: min(Self.fade, frames), up: true)
    }
    if level > most {
      trim()
    }
  }

  /// A packet's time with no sound, as one missing or that couldn't be decoded: the sound before it fades out, the
  /// time is silent, and the sound after it fades in, so it costs the same time and never clicks.
  ///
  /// - Parameter frames: The frames it lasts.
  mutating func gap(_ frames: Int) {
    fadeOutTail()
    samples.append(contentsOf: repeatElement(0, count: max(frames, 0) * channels))
    cut = true
    counts.concealed += max(frames, 0)
    if level > most {
      trim()
    }
  }

  /// The sound fell silent there: what waits fades out at its end and plays out, however little it is, and the next
  /// sound starts afresh.
  mutating func end() {
    fadeOutTail()
    cut = true
    ending = level > 0
  }

  /// Fills a chunk the speaker plays next: silence until enough waits, then sound, a little faster or slower to
  /// follow the other Mac's clock. Running dry, it fades out what is left and waits for enough again.
  ///
  /// - Parameter chunk: The chunk to fill, interleaved; its length says how many frames.
  mutating func pull(into chunk: inout [Float]) {
    pull(into: &chunk, frames: chunk.count / channels)
  }

  /// Fills the first frames of a chunk the speaker plays next, as ``pull(into:)`` does; what is after them is left.
  ///
  /// - Parameters:
  ///   - chunk: The chunk to fill, interleaved.
  ///   - frames: How many frames, at most what the chunk holds.
  mutating func pull(into chunk: inout [Float], frames: Int) {
    let frames = max(min(frames, chunk.count / channels), 0)
    for index in 0..<(frames * channels) {
      chunk[index] = 0
    }
    guard frames > 0 else {
      return
    }
    let weight = min(Self.smoothing * Double(frames) / Self.smoothingFrames, 1)
    smoothed += weight * (Double(level) - smoothed)
    if !playing {
      guard level >= target || ending else {
        return
      }
      playing = true
      fadingIn = Self.fade
      smoothed = Double(level)
    }
    steer()
    let ratio = steering
    // The frames read, and the furthest frame the line from the last read reaches for.
    let reads = Int(phase + Double(frames) * ratio)
    let furthest = Int(phase + Double(frames - 1) * ratio) + 1
    guard level > max(reads, furthest) else {
      runDry(into: &chunk, frames: frames)
      return
    }
    for frame in 0..<frames {
      let place = phase + Double(frame) * ratio
      let whole = Int(place)
      let part = Float(place - Double(whole))
      let at = start + whole * channels
      for channel in 0..<channels {
        let here = samples[at + channel]
        let next = samples[at + channels + channel]
        chunk[frame * channels + channel] = here + (next - here) * part
      }
    }
    phase = phase + Double(frames) * ratio - Double(reads)
    start += reads * channels
    if ratio != 1 {
      counts.steered += abs(reads - frames)
    }
    fadeIn(&chunk, frames: frames)
    compact()
  }

  // Plays what is left, fading it out, and waits for the target again.
  private mutating func runDry(into chunk: inout [Float], frames: Int) {
    let left = min(level, frames)
    for index in 0..<(left * channels) {
      chunk[index] = samples[start + index]
    }
    let fading = min(Self.fade, left)
    for frame in 0..<fading {
      let gain = Float(fading - frame) / Float(fading + 1)
      for channel in 0..<channels {
        chunk[(left - fading + frame) * channels + channel] *= gain
      }
    }
    samples.removeAll(keepingCapacity: true)
    start = 0
    phase = 0
    playing = false
    // A run that ended played out as it should; only sound that stopped coming ran dry.
    if !ending {
      counts.underruns += 1
    }
    ending = false
  }

  // Following the other Mac's clock: faster while too much waits, slower while too little, until it is back near
  // the target. A quarter of the target either way is left alone, as the network moves the level more than that.
  private mutating func steer() {
    let band = Double(target) / 4
    let off = smoothed - Double(target)
    // Within a little of the target, or steering away from it once the target moved: plain speed again.
    if abs(off) < band / 4 || (steering - 1) * off < 0 {
      steering = 1
    }
    if off > band {
      steering = 1 + Self.drift
    } else if off < -band {
      steering = 1 - Self.drift
    }
  }

  private mutating func fadeIn(_ chunk: inout [Float], frames: Int) {
    guard fadingIn > 0 else {
      return
    }
    let done = Self.fade - fadingIn
    let fading = min(fadingIn, frames)
    for frame in 0..<fading {
      let gain = Float(done + frame + 1) / Float(Self.fade + 1)
      for channel in 0..<channels {
        chunk[frame * channels + channel] *= gain
      }
    }
    fadingIn -= fading
  }

  // The sound waiting fades out over its last frames, as nothing follows it straight on.
  private mutating func fadeOutTail() {
    let fading = min(Self.fade, level)
    ramp(from: samples.count - fading * channels, frames: fading, up: false)
  }

  private mutating func ramp(from: Int, frames: Int, up: Bool) {
    guard frames > 0 else {
      return
    }
    for frame in 0..<frames {
      let step = Float(frame + 1) / Float(frames + 1)
      let gain = up ? step : 1 - step
      for channel in 0..<channels {
        samples[from + frame * channels + channel] *= gain
      }
    }
  }

  // Too much waits: the oldest goes, down to the target, the sound that was to play next fading into what plays now.
  private mutating func trim() {
    let dropped = level - target
    let to = start + dropped * channels
    let fading = min(Self.fade, target)
    for frame in 0..<fading {
      let gain = Float(frame + 1) / Float(fading + 1)
      for channel in 0..<channels {
        let index = frame * channels + channel
        samples[to + index] = samples[start + index] * (1 - gain) + samples[to + index] * gain
      }
    }
    start = to
    counts.trimmed += dropped
    compact()
  }

  // What was played goes once it is half the store, so the store never grows and is moved only now and then.
  private mutating func compact() {
    guard start > 0, start * 2 >= samples.count else {
      return
    }
    samples.removeFirst(start)
    start = 0
  }
}
