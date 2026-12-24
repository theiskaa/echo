import Testing

@testable import EchoModel

struct ViewerMessagePageTests {
  private let close = ViewerAction(title: "Close", event: .close)
  private let again = ViewerAction(title: "Try Again", event: .again)

  @Test("a message as a page keeps what goes on, and hands Close to the bar")
  func closeLeaves() {
    var onward = again
    onward.isDefault = true
    let (page, title) = ViewerMessage(title: "Ended", body: "Why.", secondary: close, action: onward).asPage
    #expect(title == "Close")
    #expect(page.action == onward)
    #expect(page.secondary == nil)
  }

  @Test("a message whose answer was Close goes on with the quiet button it had, still quiet, and one alone with none")
  func warningStaysQuiet() {
    var answer = close
    answer.isDefault = true
    let (page, _) = ViewerMessage(title: "Careful", body: "Why.", secondary: again, action: answer).asPage
    #expect(page.secondary == again)
    #expect(page.action == nil)
    #expect(ViewerMessage(title: "Over", body: "Why.", action: answer).asPage.message.action == nil)
  }

  @Test("two answers with no Close among them both stay, and the bar gets none")
  func answersStay() {
    let differ = ViewerAction(title: "They Don't Match", event: .codesDiffer)
    let match = ViewerAction(title: "They Match", event: .codesMatch, isDefault: true)
    let message = ViewerMessage(title: "Check the code", body: "Look.", secondary: differ, action: match)
    #expect(message.asPage.message == message)
    #expect(message.asPage.close == nil)
  }

  @Test("a help line that is a sentence joins the words over it; one with a path to follow stays its own")
  func helpJoins() {
    let sentence = ViewerMessage(title: "Stopped", body: "It broke.", help: "Open Echo again.").asPage.message
    #expect(sentence.body == "It broke. Open Echo again.")
    #expect(sentence.help == nil)
    let path = ViewerMessage(title: "Locked", body: "Wait.", help: "On Studio:", helpPath: "Settings").asPage.message
    #expect(path.body == "Wait.")
    #expect(path.help == "On Studio:")
  }
}
