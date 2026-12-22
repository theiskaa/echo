#if DEBUG
  import SwiftUI

  extension PreviewStates {
    /// Connecting to Office, with the message's words: its Cancel is the bar's button, and the page has none.
    static func mobileConnecting(_ message: ViewerMessage) -> MobileMainState {
      var state = mobileHome
      var message = message
      state.bar = headerConnecting
      state.bar?.leave = message.secondary?.title
      message.secondary = nil
      state.stage = .connecting(message)
      return choosing("Office", saying: "Connecting…", action: .busy, in: state)
    }

    /// A visit to Studio with no picture: its message under the bar, which says where the visit stands and
    /// has its Close.
    static func mobileVisit(_ message: ViewerMessage, bar: HeaderState) -> MobileMainState {
      var state = mobileHome
      state.selected = .mac("studio")
      let (page, close) = message.asPage
      state.stage = .message(page)
      state.bar = bar
      state.bar?.close = close
      state.bar?.name = "Studio"
      return state
    }

    /// Comparing the code as iOS says it: a question, with no label over the digits, and They Match is tapped.
    static var mobileCompare: ViewerMessage {
      var message = compare
      message.title = "Does Studio show this code?"
      message.body = "Tap They Match, then click Allow on Studio."
      message.codeLabel = nil
      return message
    }

    /// The Mac's messages that name this device, as iOS says them: they name the device in hand, and draw it.
    static var mobileNotAllowed: ViewerMessage {
      var message = notAllowed
      message.title = "Studio didn't allow this \(SampleDevice.current.name)"
      return message
    }

    static var mobileLostPairing: ViewerMessage {
      var message = lostPairing
      message.title = "Pair with Studio again"
      message.body = "Studio still has the old pairing. Remove it there, then come back."
      message.steps = [
        AttributedString(localized: "On Studio, open **Echo Settings**, then **Macs**."),
        AttributedString(localized: "Click **···** beside **\(SampleDevice.current.name)**, then **Forget**."),
        AttributedString(localized: "Come back here and pair."),
      ]
      message.action?.title = "Pair Again"
      (message.help, message.helpPath) = (nil, nil)
      return message
    }

    static var mobileOlder: ViewerMessage {
      var message = older
      message.body = "Studio has an older Echo than this \(SampleDevice.current.name). Update it there, then try again."
      return message
    }

    static var mobileCodesDiffer: ViewerMessage {
      var message = codesDiffer
      message.body = """
        The codes didn't match, so this \(SampleDevice.current.name) didn't connect. That Mac may not be Studio.
        """
      return message
    }

    static let mobileStopped = variant(ended) { $0.body = "You can open it again while Studio is shared." }

    static let mobilePictureStopped = variant(pictureStopped) {
      $0.title = "The picture stopped"
      $0.body = "Something went wrong on Studio."
      $0.help = "If it keeps stopping, quit and reopen Echo there."
    }

    static let mobileRecordingOff = variant(screenRecordingOff) {
      $0.body = "Someone on Studio needs to turn on Screen Recording for Echo. Echo picks up by itself."
    }

    static let mobileReopening = variant(reopening) {
      $0.body = "Screen Recording is on. The picture comes as soon as Echo is back."
    }

    static var mobileCantDecode: ViewerMessage {
      var message = cantDecode
      message.device = SampleDevice.current.symbol
      message.title = "This \(SampleDevice.current.name) can't show Studio's picture"
      message.help = "If it keeps failing, restart this \(SampleDevice.current.name)."
      return message
    }

    static var mobileCantDraw: ViewerMessage {
      var message = cantDraw
      message.device = SampleDevice.current.symbol
      message.title = "This \(SampleDevice.current.name) can't draw other screens"
      return message
    }

    /// The wait for Allow as iOS says it: the title is what to do.
    static var mobileMatched: ViewerMessage {
      var message = matched
      message.title = "Click Allow on Studio"
      message.body = "Studio is asking the person there to let this \(SampleDevice.current.name) in."
      return message
    }

    /// The bar while Studio has yet to let this device in, its state in the one word iOS says.
    static var mobileHeaderChecking: HeaderState {
      var bar = headerChecking
      bar.status = "Waiting"
      return bar
    }

    /// Pairing with Studio, which has yet to let this device in: Cancel in the bar.
    static func mobilePairing(_ message: ViewerMessage) -> MobileMainState {
      var bar = mobileHeaderChecking
      bar.status = message.code == nil ? "Waiting" : "Check the code"
      return choosing(
        "studio",
        saying: "Pairing",
        dot: .caution,
        action: .busy,
        in: mobileVisit(message, bar: bar)
      )
    }

    /// A visit Studio let in, while it has no picture to show: Disconnect in the bar.
    static func mobileLetIn(_ message: ViewerMessage, _ status: String, dot: ViewerDot = .resting) -> MobileMainState {
      var bar = headerOnStage
      bar.status = status
      bar.dot = dot
      bar.controls = nil
      return visiting(status, in: mobileVisit(message, bar: bar))
    }

    /// A visit to Studio that ended: a grey dot before why, and Close in the bar of a wide window.
    static func mobileEnded(_ message: ViewerMessage, _ status: String, dot: ViewerDot = .resting) -> MobileMainState {
      var bar = headerHome
      bar.status = status
      bar.dot = dot
      return mobileVisit(message, bar: bar)
    }

    /// Studio's visit after its first picture, with `message` in the picture's place: the visit keeps the whole window.
    static func mobileMidVisit(
      _ message: ViewerMessage,
      _ status: String,
      dot: ViewerDot = .resting
    ) -> MobileMainState {
      var state = mobileLetIn(message, status, dot: dot)
      state.isOnStage = true
      state.columns = .page
      return state
    }

    /// Studio's Echo is newer, as iOS says it: the button opens the app Echo is updated in.
    static var mobileNewer: MobileMainState {
      var message = newer
      message.device = SampleDevice.current.symbol
      message.title = "Update Echo on this \(SampleDevice.current.name)"
      message.body = "Studio has a newer Echo. Once Echo here is updated, open Studio again."
      message.action?.title = "Open TestFlight"
      return mobileEnded(message, "Needs an update")
    }
  }
#endif
