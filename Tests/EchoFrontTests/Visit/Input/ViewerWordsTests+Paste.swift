import EchoLink
import Testing

@testable import EchoFront

extension ViewerWordsTests {
  @Test("a paste that sent nothing says why, naming the iPad or the iPhone whose copy it is")
  func onADevice() {
    let said: [(PasteMiss, String)] = [
      (.nothing, "Nothing is copied on this iPad."),
      (.notText, "Echo can't send this kind of copy."),
      (.marked, "The app you copied from keeps this private, so Echo doesn't send it."),
      (.several, "You copied several things. Copy one at a time."),
      (.unreadable, "Echo couldn't read your copy. Allow Paste from Other Apps in Settings › Echo."),
      (.tooLong, "Your copy is too long to send. Copy a smaller part."),
      (.changed, "Your copy changed while Echo read it. Paste again."),
    ]
    for (miss, words) in said {
      #expect(ViewerWords.pasteMissed(miss, here: .iPad, mac: "Studio") == words)
      #expect(
        ViewerWords.pasteMissed(miss, here: .iPhone, mac: "Studio") == words.replacing("this iPad", with: "this iPhone")
      )
    }
  }

  @Test("a paste that sent nothing says so first where no title does, but on a Mac, whose words say it")
  func inOneLine() {
    let line = "Not pasted. Your copy is too long to send. Copy a smaller part."
    #expect(ViewerWords.pasteMissedLine(.tooLong, here: .iPhone, mac: "Studio") == line)
    let onMac = ViewerWords.pasteMissed(.tooLong, here: .mac, mac: "Studio")
    #expect(ViewerWords.pasteMissedLine(.tooLong, here: .mac, mac: "Studio") == onMac)
  }

  @Test("on a Mac, a paste that sent nothing says why in the other Mac's name")
  func onAMac() {
    let said: [(PasteMiss, String)] = [
      (.nothing, "Nothing copied on this Mac to paste."),
      (.notText, "Echo can't send this kind of copy, so nothing was pasted on Studio."),
      (.marked, "Your copy is private, so nothing was pasted on Studio."),
      (.several, "Your copy holds several things, so nothing was pasted on Studio. Copy one at a time."),
      (.unreadable, "Echo couldn't read your copy, so nothing was pasted on Studio."),
      (.tooLong, "Your copy is too long to send, so nothing was pasted on Studio. Copy a smaller part."),
      (.changed, "Your copy changed while Echo read it, so nothing was pasted on Studio. Paste again."),
    ]
    for (miss, words) in said {
      #expect(ViewerWords.pasteMissed(miss, here: .mac, mac: "Studio") == words)
    }
  }
}
