import AppKit

@main
enum JackApp {
    @MainActor
    static func main() {
        let arguments = CommandLine.arguments

        // Used by the build to check the app before it is packaged.
        if arguments.contains("--selftest") {
            exit(SelfTest.run())
        }
        if let index = arguments.firstIndex(of: "--snapshot"), index + 1 < arguments.count {
            exit(Snapshot.write(to: arguments[index + 1]) ? 0 : 1)
        }

        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}
