import SwiftUI

extension View {
  /// Asks before a way a Mac is paired ends, with what follows; the answer sends its own event. On iOS it asks with an
  /// alert, which names the Mac and offers Cancel in any room: in a wide room the system's dialog there is a bubble
  /// that shows neither.
  ///
  /// - Parameters:
  ///   - forgetting: What was chosen to end, while its question is up.
  ///   - send: Receives its event once the person confirms.
  /// - Returns: The view, asking while there is something to end.
  func forgetQuestion(
    _ forgetting: Binding<MacForgetState?>,
    send: @escaping (SettingsEvent) -> Void
  ) -> some View {
    let question = forgetting.wrappedValue?.question ?? ""
    let isAsking = Binding(get: { forgetting.wrappedValue != nil }, set: { if !$0 { forgetting.wrappedValue = nil } })
    func answer(_ forget: MacForgetState) -> some View {
      Button(forget.confirm, role: .destructive) { send(forget.event) }
    }
    func detail(_ forget: MacForgetState) -> some View {
      Text(forget.detail)
    }
    #if os(iOS)
      return alert(
        question,
        isPresented: isAsking,
        presenting: forgetting.wrappedValue,
        actions: answer,
        message: detail
      )
    #else
      return confirmationDialog(
        question,
        isPresented: isAsking,
        presenting: forgetting.wrappedValue,
        actions: answer,
        message: detail
      )
    #endif
  }
}
