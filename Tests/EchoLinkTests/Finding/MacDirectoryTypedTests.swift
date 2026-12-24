import Testing

@testable import EchoLink

struct MacDirectoryTypedTests {
  @Test("a name typed goes to this network where the last look heard it there, and else out as the tailnet's")
  func goesWhereHeard() {
    let heard = MacDirectory(
      onNetwork: [
        FoundMac(name: "Studio", address: "Studio.local", online: true),
        FoundMac(name: "Ada's MacBook Pro", address: "adas-macbook-pro.local", online: true),
      ]
    )
    #expect(heard.address(typed: "Studio", hasTunnel: true) == "Studio.local")
    #expect(heard.address(typed: "Ada's MacBook Pro", hasTunnel: true) == "adas-macbook-pro.local")
    #expect(heard.address(typed: "Office", hasTunnel: true) == "office")
    #expect(heard.address(typed: "studio.example.ts.net", hasTunnel: true) == "studio.example.ts.net")
    let away = MacDirectory()
    #expect(away.address(typed: "Studio", hasTunnel: true) == "studio")
    #expect(away.address(typed: "Ada's MacBook Pro", hasTunnel: true) == "adas-macbook-pro")
  }

  @Test("a name typed goes on to the Mac heard on this network once a visit found nobody at it, never to a tailnet's")
  func silentStaysHere() {
    var heard = MacDirectory(onNetwork: [FoundMac(name: "Office", address: "office.local", online: true)])
    heard.fellSilent("office.local")
    #expect(heard.address(typed: "Office", hasTunnel: true) == "office.local")
  }

  @Test("with no tunnel to a tailnet a name of one label goes to this network, and any other address as typed")
  func noTunnel() {
    let directory = MacDirectory(onNetwork: [FoundMac(name: "Studio", address: "Studio.local", online: true)])
    let dialled = { directory.address(typed: $0, hasTunnel: false) }
    #expect(dialled("Studio") == "Studio.local")
    #expect(dialled("Ada's MacBook Pro") == "adas-macbook-pro.local")
    #expect(dialled("office.local") == "office.local")
    #expect(dialled("studio.example.ts.net") == "studio.example.ts.net")
    #expect(dialled("192.168.1.7") == "192.168.1.7")
    #expect(dialled("fd7a:115c:a1e0::7") == "fd7a:115c:a1e0::7")
  }
}
