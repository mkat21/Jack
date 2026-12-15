import AppKit
import JackCore
import SwiftUI

/// Quick checks the build runs against the finished app.
enum SelfTest {
    static func run() -> Int32 {
        var failures = 0
        func check(_ name: String, _ passed: Bool) {
            print((passed ? "ok    " : "FAIL  ") + name)
            if !passed { failures += 1 }
        }

        check("link cleaner removes tracking",
              LinkCleaner.clean("https://example.com/a?utm_source=x&id=5") == "https://example.com/a?id=5")
        check("link cleaner ignores plain text", LinkCleaner.clean("hello") == nil)
        check("port parser", PortParser.parse("p1\ncnode\nn*:3000\n") == [ListeningPort(pid: 1, command: "node", port: 3000)])
        var history = ClipHistory(limit: 2)
        history.add("a"); history.add("b"); history.add("c")
        check("clipboard history keeps newest", history.items == ["c", "b"])
        check("countdown", Formatting.countdown(seconds: 3909) == "1:05:09")
        check("hex color", Formatting.hex(red: 1, green: 0.5, blue: 0) == "#FF8000")

        // These touch the real system but change nothing.
        let awake = KeepAwake()
        awake.start()
        check("keep awake can be held", awake.active)
        awake.stop()
        check("keep awake can be released", !awake.active)
        check("lsof runs", Shell.run("/usr/sbin/lsof", ["-v"]).status != -1)
        check("defaults runs", Shell.run("/usr/bin/defaults", ["read", "-g", "AppleLocale"]).status != -1)

        print(failures == 0 ? "All checks passed" : "\(failures) check(s) failed")
        return failures == 0 ? 0 : 1
    }
}

/// Draws the Tools page to a PNG so the build can show what the panel looks like.
@MainActor
enum Snapshot {
    static func write(to path: String) -> Bool {
        _ = NSApplication.shared
        let view = PanelView()
            .environmentObject(AppModel(preview: true))
            .background(Color(nsColor: .windowBackgroundColor))
        let frame = NSRect(x: 0, y: 0, width: 380, height: 600)
        let host = NSHostingView(rootView: view)
        host.frame = frame
        // An off-screen window gives the view a real layout pass.
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else {
            print("Could not draw the panel")
            return false
        }
        host.cacheDisplay(in: host.bounds, to: bitmap)
        guard let png = bitmap.representation(using: .png, properties: [:]) else {
            print("Could not encode the picture")
            return false
        }
        do {
            try png.write(to: URL(fileURLWithPath: path))
            print("Wrote \(path)")
            return true
        } catch {
            print("Could not write \(path)")
            return false
        }
    }
}
