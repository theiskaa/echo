#if DEBUG
  import SwiftUI

  /// One of the iPad's sample states by its name, drawn as the window draws it, with a stand-in for the Mac's picture.
  /// A debug build launched to show a state draws this in place of the app, so every state can be looked at on a
  /// device with no Mac to open. Of what the person does it answers three things itself, so the ways between the list
  /// and a page can be tried: choosing a row puts the sample's page in front, going back puts the list there, and the
  /// system's sidebar button shows the list or puts it away. Everything else goes nowhere.
  public struct MobileGallery: View {
    let name: String
    // The sample as it stands now, or nil when no sample has the name.
    @State private var state: MobileMainState?

    /// The names of the samples it can show.
    static var names: [String] {
      PreviewStates.mobileMains.map(\.name)
    }

    /// Creates the gallery.
    ///
    /// - Parameter name: The name of the sample to show.
    public init(name: String) {
      self.name = name
      _state = State(initialValue: PreviewStates.mobileMains.first { $0.name == name }?.state)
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
