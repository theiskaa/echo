#if DEBUG
  extension PreviewStates {
    /// Connecting to isswork, with the message's words: its Cancel is the bar's button, and the page has none.
    static func mobileConnecting(_ message: ViewerMessage) -> MobileMainState {
      var state = mobileHome
      var message = message
      state.bar = headerConnecting
      state.bar?.leave = message.secondary?.title
      message.secondary = nil
      state.stage = .connecting(message)
      return choosing("isswork", saying: "Connecting…", action: .busy, in: state)
    }

    /// A visit to Studio with no picture: its message under the bar, which says where the visit stands.
    static func mobileVisit(_ message: ViewerMessage, bar: HeaderState) -> MobileMainState {
      var state = mobileHome
      state.selected = .mac("studio")
      state.stage = .message(message)
      state.bar = bar
      state.bar?.name = "Studio"
      return state
    }

    /// Comparing the code as iOS says it: the label over the digits names this device, and They Match is tapped.
    static var mobileCompare: ViewerMessage {
      var message = compare
      message.body = "If Studio shows the same code, tap They Match, then click Allow on Studio."
      message.codeLabel = "This \(SampleDevice.current.name) shows"
      return message
    }

    /// The Mac's messages that name this device, as iOS says them: they name the device in hand, and draw it.
    static var mobileNotAllowed: ViewerMessage {
      var message = notAllowed
      message.title = "Studio didn't allow this \(SampleDevice.current.name)"
      return message
    }

    static var mobileLostPairing: ViewerMessage {
      let device = SampleDevice.current.name
      var message = lostPairing
      message.body = "This \(device) lost its pairing. On Studio, forget \(device.inSentence), then try again."
      message.helpPath = "Echo Settings › Macs › \(device.inSentence) › Forget"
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
        The codes didn't match, so this \(SampleDevice.current.name) didn't connect. If they differ again, the Mac at \
        that address may not be Studio.
        """
      return message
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

    /// Pairing with Studio, which has yet to let this device in: Cancel in the bar.
    static func mobilePairing(_ message: ViewerMessage) -> MobileMainState {
      choosing("studio", saying: "Waiting for approval", action: .busy, in: mobileVisit(message, bar: headerChecking))
    }

    /// A visit Studio let in, while it has no picture to show: Disconnect in the bar.
    static func mobileLetIn(_ message: ViewerMessage, _ status: String, dot: ViewerDot = .resting) -> MobileMainState {
      var bar = headerOnStage
      bar.status = status
      bar.dot = dot
      bar.controls = nil
      return visiting(status, in: mobileVisit(message, bar: bar))
    }

    /// A visit to Studio that ended: a grey dot before why, and no button in the bar.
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

    /// Studio's Echo is newer, as iOS says it: iOS has nowhere to download the Mac's update from, so the words ask
    /// for Echo to be updated, and Close, the only button, is the next step.
    static var mobileNewer: MobileMainState {
      var message = newer
      message.device = SampleDevice.current.symbol
      message.body = "Studio has a newer Echo than this \(SampleDevice.current.name). Update Echo, then try again."
      message.action = ViewerAction(title: "Close", event: .close, isDefault: true)
      message.secondary = nil
      return mobileEnded(message, "Needs an update")
    }
  }
#endif
