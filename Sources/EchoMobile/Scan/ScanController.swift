import EchoFront
import EchoLink
import EchoUI
import EchoWire
import Observation

/// The sheet for adding a Mac and its camera: whether Echo may use the camera, asked the first time the sheet goes up
/// to scan and read again as the scene becomes active; whether the sheet is up and its camera runs, only as
/// ``ScanSheetRule`` says; what the camera reads, as ``ScanRule`` says, a read that isn't a code to act on said over
/// the camera; and the Mac just scanned, which the sheet waits on. A code that is taken is felt and said, then handed
/// to the window (``accepted``), which opens its Mac. Nothing of a code is logged.
@Observable
final class ScanController {
  // Whether the sheet is up and its camera runs.
  private var sheet = ScanSheetRule()
  // Whether Echo may use the camera, as the system last said; nil where the device can't scan.
  private var cameraAccess: CameraAccess?
  /// The last read that wasn't a code to act on, while the sheet says so.
  private(set) var refused: ScanRead?
  // Whether the system keeps the camera from Echo, as another app shares the screen with it.
  private var isInterrupted = false
  // What the Mac just scanned is called, which the sheet says while it waits on it.
  private var scanned: String?
  // How many times the person chose, in the sheet up now, to type a Mac's name rather than scan.
  private var nameAsks = 0
  @ObservationIgnored private let camera: ScanCamera
  // What the person feels of a code read.
  @ObservationIgnored private let haptics: Haptics
  @ObservationIgnored private let announce: @MainActor @Sendable (String) -> Void
  #if DEBUG
    // How long a read waits before its dial: nothing, unless the build was launched to hold it.
    @ObservationIgnored private let hold: Duration
    @ObservationIgnored private let clock: any Clock<Duration>
  #endif
  /// Takes away what the sheet says of a read after its moment; stopped as another read comes or the sheet goes.
  @ObservationIgnored let noting: Hold
  // The wait for the person's answer about the camera before the sheet goes up, cancelled as the sheet is put away or
  // asked for again.
  @ObservationIgnored private var askingCamera: Task<Void, Never>?
  /// Opens the Mac a code taken is for, paired or not: the window's, which then tells the sheet whether to wait on
  /// the visit (``wait(on:)``) or come down (``close()``).
  @ObservationIgnored var accepted: (Invite, PairedMac?) -> Void = { _, _ in }

  /// Creates the controller, the sheet down.
  ///
  /// - Parameters:
  ///   - seams: The camera that scans a Mac's code, the clock a read's note is timed on and what VoiceOver says.
  ///   - haptics: What the person feels of a code read.
  init(seams: MobileSeams, haptics: Haptics) {
    camera = seams.camera
    noting = Hold(on: seams.clock)
    self.haptics = haptics
    announce = seams.announce
    #if DEBUG
      hold = seams.scanHold
      clock = seams.clock
    #endif
    cameraAccess = seams.camera.isSupported() ? seams.camera.access() : nil
  }

  isolated deinit {
    noting.stop()
  }

  /// What the window shows of scanning.
  var facts: ScanFacts {
    ScanFacts(
      camera: cameraAccess,
      isUp: sheet.isUp,
      showsCamera: sheet.showsCamera,
      interrupted: interrupted,
      nameAsks: nameAsks,
      refused: refused,
      waitsFor: sheet.waits ? scanned : nil
    )
  }

  /// Whether the system took the camera away while the sheet shows it.
  var interrupted: Bool {
    isInterrupted && sheet.showsCamera
  }

  /// Whether the sheet is up.
  var isUp: Bool {
    sheet.isUp
  }

  /// Whether the sheet waits on the Mac just scanned.
  var waits: Bool {
    sheet.waits
  }

  /// Whether the sheet's camera runs now.
  var cameraRuns: Bool {
    sheet.cameraRuns
  }

  /// What a Mac just scanned is called: as the person knows a paired Mac, else as its code names it.
  ///
  /// - Parameters:
  ///   - invite: The code read.
  ///   - mac: The paired Mac it is for; nil for a Mac it pairs.
  /// - Returns: The name.
  static func name(_ invite: Invite, of mac: PairedMac?) -> String {
    mac?.name ?? (invite.name.isEmpty ? MobileWords.yourMac : invite.name)
  }

  /// The scene's phase changed: the sheet's camera runs only while the scene is active, and whether Echo may use the
  /// camera is read again as it becomes so, as the person may have changed it in the system's Settings: the sheet shows
  /// the camera, or goes on without it, as it says.
  ///
  /// - Parameter active: Whether the scene is active now.
  func scene(active: Bool) {
    sheet.scene(active: active)
    // The camera starts afresh as the scene comes back, and is taken away again if it still can't run.
    isInterrupted = false
    if active {
      readCamera()
      sheet.camera(cameraAccess == .allowed)
    }
  }

  /// The sheet goes up without the camera, for the other ways to add a Mac: the person asked for one of them, so they
  /// aren't asked for the camera.
  func openOtherWays() {
    nameAsks = 0
    isInterrupted = false
    askingCamera?.cancel()
    sheet.openOtherWays()
  }

  /// The sheet goes up: the person is asked for the camera the first time, and the sheet scans if the scanner can
  /// start; if it can't, the sheet says why in the camera's place, also when the camera is allowed and still can't
  /// scan. A device with no camera has the sheet without one at once.
  func open() {
    nameAsks = 0
    askingCamera?.cancel()
    guard cameraAccess != nil else {
      sheet.open(camera: false)
      return
    }
    // Unstructured: waits for the person's answer about the camera the first time, then opens the sheet, unless it was
    // put away or asked for again meanwhile.
    askingCamera = Task { [weak self, camera] in
      if !Task.isCancelled, camera.access() == .notAsked {
        await camera.ask()
      }
      guard let self, !Task.isCancelled else {
        return
      }
      readCamera()
      if cameraAccess == .allowed, !camera.isAvailable() {
        cameraAccess = .unavailable
      }
      sheet.open(camera: cameraAccess == .allowed)
    }
  }

  /// The sheet comes down with nothing read, and what it said of the last read goes with it.
  func close() {
    askingCamera?.cancel()
    noting.stop()
    refused = nil
    scanned = nil
    nameAsks = 0
    isInterrupted = false
    sheet.close()
  }

  /// The camera failed with the sheet up: the sheet goes on without it, saying so.
  func failed() {
    cameraAccess = .unavailable
    sheet.camera(false)
  }

  /// The system took the camera away, as another app shares the screen with Echo, or gave it back: the sheet stays at
  /// the camera, saying so until it is back.
  ///
  /// - Parameter isAway: Whether the camera is away now.
  func interrupted(_ isAway: Bool) {
    isInterrupted = isAway
  }

  /// The person chose to type a Mac's name: rather than scan, in the sheet, or on the page of a Mac out of reach, for
  /// which the sheet goes up with the field for it alone.
  func typeName() {
    if !sheet.isUp {
      openOtherWays()
    }
    nameAsks += 1
  }

  /// The camera read a code while it ran: one read as the sheet is down, the scene isn't active or the person chose to
  /// type the Mac's name counts for nothing. One that isn't a code to act on is said over the camera, a newer Echo's
  /// until the next read and anything else for a moment, and nothing is opened for it. One that is stops the camera,
  /// is felt and said, and is handed to the window (``accepted``), the sheet staying up to wait on its Mac.
  ///
  /// - Parameters:
  ///   - text: What the camera read.
  ///   - paired: The paired Macs.
  func read(_ text: String, paired: [PairedMac]) {
    guard sheet.cameraRuns, nameAsks == 0 else {
      return
    }
    let read = ScanRule.read(text, paired: paired)
    sheet.read(read)
    noting.stop()
    refused = read.opensVisit ? nil : read
    switch read {
    case .notEcho:
      noting.start(for: Motion.scanNote) { [weak self] in
        self?.refused = nil
      }
    case .newer:
      break
    case .open(let mac, let invite):
      take(invite, of: mac)
    case .pair(let invite):
      take(invite, of: nil)
    }
  }

  /// The visit the sheet waits on changed, or went: the sheet follows it, and comes down as it is let in, ends or goes
  /// (``ScanSheetRule``).
  ///
  /// - Parameter visit: The visit as the sheet follows it; nil with none.
  func wait(on visit: ScanVisit?) {
    // Told with every change of what the visit shows, so a sheet that stays as it was is not written again and the
    // window isn't drawn for it.
    var moved = sheet
    moved.visit(visit)
    if moved != sheet {
      sheet = moved
    }
  }

  // A code was read and taken: it is felt and said, and handed to the window.
  private func take(_ invite: Invite, of mac: PairedMac?) {
    haptics.feel(.scanRead)
    let name = Self.name(invite, of: mac)
    scanned = name
    announce(MobileWords.scanned(name))
    #if DEBUG
      if hold > .zero {
        // Unstructured: a debug launch holds the dial this long after the read, so a code can run out with one
        // camera.
        Task { [weak self, clock, hold] in
          try? await clock.sleep(for: hold)
          if let self, sheet.waits {
            accepted(invite, mac)
          }
        }
        return
      }
    #endif
    accepted(invite, mac)
  }

  // Whether Echo may use the camera, as the system says now, kept only when it changed. An allowed camera whose
  // scanner can't start counts as one that can't scan, so Scan Code isn't offered only to fail.
  private func readCamera() {
    guard cameraAccess != nil else {
      return
    }
    let access = camera.access()
    let now = access == .allowed && !camera.isAvailable() ? .unavailable : access
    if cameraAccess != now {
      cameraAccess = now
    }
  }
}
