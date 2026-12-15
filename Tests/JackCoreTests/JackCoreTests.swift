import XCTest
@testable import JackCore

final class JackCoreTests: XCTestCase {
    func testLinkCleanerRemovesTracking() {
        XCTAssertEqual(LinkCleaner.clean("https://example.com/a?utm_source=x&id=5&fbclid=abc"), "https://example.com/a?id=5")
        XCTAssertEqual(LinkCleaner.clean("  https://example.com/a?UTM_Medium=mail  "), "https://example.com/a")
        XCTAssertEqual(LinkCleaner.clean("https://example.com/a?id=5&gclid=1#top"), "https://example.com/a?id=5#top")
    }

    func testLinkCleanerLeavesOtherTextAlone() {
        XCTAssertNil(LinkCleaner.clean("https://example.com/a?id=5"))
        XCTAssertNil(LinkCleaner.clean("https://example.com/a"))
        XCTAssertNil(LinkCleaner.clean("hello world"))
        XCTAssertNil(LinkCleaner.clean("see https://example.com/?utm_source=x"))
        XCTAssertNil(LinkCleaner.clean("https://a.example/?utm_source=x https://b.example/"))
    }

    func testPortParser() {
        let output = "p412\ncnode\nf23\nn*:3000\nf24\nn[::1]:3000\np977\ncpostgres\nf7\nn127.0.0.1:5432\n"
        XCTAssertEqual(PortParser.parse(output), [
            ListeningPort(pid: 412, command: "node", port: 3000),
            ListeningPort(pid: 977, command: "postgres", port: 5432),
        ])
        XCTAssertEqual(PortParser.parse(""), [])
    }

    func testClipHistory() {
        var history = ClipHistory(limit: 3)
        history.add("a"); history.add("b"); history.add("a"); history.add("   ")
        XCTAssertEqual(history.items, ["a", "b"])
        history.add("c"); history.add("d")
        XCTAssertEqual(history.items, ["d", "c", "a"])
        history.remove("c")
        XCTAssertEqual(history.items, ["d", "a"])
        history.clear()
        XCTAssertEqual(history.items, [])
    }

    func testFormatting() {
        XCTAssertEqual(Formatting.countdown(seconds: 309), "5:09")
        XCTAssertEqual(Formatting.countdown(seconds: 3909), "1:05:09")
        XCTAssertEqual(Formatting.countdown(seconds: -4), "0:00")
        XCTAssertEqual(Formatting.hex(red: 1, green: 0.5, blue: 0), "#FF8000")
        XCTAssertEqual(Formatting.hex(red: 0, green: 0, blue: 0.02), "#000005")
    }
}
