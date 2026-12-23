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
    #expect(heard.address(typed: "Studio") == "Studio.local")
    #expect(heard.address(typed: "Ada's MacBook Pro") == "adas-macbook-pro.local")
    #expect(heard.address(typed: "Office") == "office")
    #expect(heard.address(typed: "studio.example.ts.net") == "studio.example.ts.net")
    let away = MacDirectory()
    #expect(away.address(typed: "Studio") == "studio")
    #expect(away.address(typed: "Ada's MacBook Pro") == "adas-macbook-pro")
  }
}
