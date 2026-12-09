#if DEBUG
  import SwiftUI

  /// One of the window's sample states on iOS by its name, drawn as the window draws it, with a stand-in for the Mac's
  /// picture.
  /// A debug build launched to show a state draws this in place of the app, so every state can be looked at on a
  /// device with no Mac to open. Of what the person does it answers a few things itself, so they can be tried.
  /// Choosing a row puts the sample's page in front and going back puts the list there, as in a window one column
  /// wide. The system's sidebar button shows the list or puts it away. The gear shows Settings and Done takes it
  /// away. Everything else goes nowhere.
  public struct MobileGallery: View {
    let name: String
    // The sample as it stands now, or nil when no sample has the name.
    @State private var state: MobileMainState?
    // What the gear shows: the sample's own Settings, or the usual one when the sample has none.
    private let settings: MobileSettingsState

    /// The names of the samples it can show.
    static var names: [String] {
      PreviewStates.mobileMains.map(\.name)
    }

    /// Creates the gallery.
    ///
    /// - Parameter name: The name of the sample to show.
    public init(name: String) {
      self.name = name
      let sample = PreviewStates.mobileMains.first { $0.name == name }?.state
      _state = State(initialValue: sample)
      settings = sample?.settings ?? PreviewStates.mobileSettings
    }

    /// The view's content.
    public var body: some View {
      if let state {
        MobileMainView(state: state, send: answer) {
          PreviewStates.mobileStandIn
        }
      } else {
        Text(verbatim: "No sample is named \(name). The samples: \(Self.names.joined(separator: ", ")).")
          .font(Typography.body)
          .foregroundStyle(.secondary)
          .padding(Spacing.xl)
      }
    }

    private func answer(_ event: MobileEvent) {
      switch event {
      case .main(.select):
        state?.front = .page
      case .goBack:
        state?.front = .list
      case .columns(let columns):
        state?.columns = columns
      case .openSettings:
        state?.settings = settings
      case .closeSettings:
        state?.settings = nil
      default:
        break
      }
    }
  }

  #Preview("Watching") {
    MobileGallery(name: "watching")
      .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
  }

  #Preview("A name no sample has, dark") {
    MobileGallery(name: "nothing")
      .frame(width: PreviewStates.iPadSize.width, height: PreviewStates.iPadSize.height)
      .preferredColorScheme(.dark)
  }
#endif
