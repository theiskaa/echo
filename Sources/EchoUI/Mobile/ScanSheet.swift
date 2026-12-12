import SwiftUI

/// The sheet that scans a Mac's code on iOS: a bar with its title and Cancel, the camera, and under it how to scan, or
/// for a moment what was wrong with the last read. It is generic over the camera's view, as ``MobileMainView`` is over
/// the picture: the camera is the front end's. Its bar is the one Help › Gestures' sheet has.
struct ScanSheet<Camera: View>: View {
  let state: ScanSheetState
  let cancel: () -> Void
  @ViewBuilder let camera: Camera

  var body: some View {
    VStack(spacing: 0) {
      SheetBar(title: state.title, done: state.cancel, close: cancel)
      camera
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: Radius.group))
        .padding(.horizontal, SettingsLayout.columnInset.leading)
      under
        .font(Typography.small)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
        .padding(SettingsLayout.columnInset)
    }
    .background(Palette.page)
  }

  @ViewBuilder private var under: some View {
    switch state.under {
    case .aim(let line):
      Text(line)
        .foregroundStyle(.secondary)
    case .note(let note):
      Text(note)
    }
  }
}

#if DEBUG
  #Preview("How to scan, and a read that isn't Echo's, light and dark") {
    LightAndDark(alignment: .top) {
      VStack(spacing: Spacing.l) {
        ForEach(PreviewStates.scanSheets, id: \.name) { sample in
          ScanSheet(state: sample.state) {
          } camera: {
            ScanStandIn()
          }
          .frame(width: 390, height: 600)
        }
      }
    }
  }
#endif
