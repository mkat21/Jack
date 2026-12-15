import AppKit
import Carbon.HIToolbox
import IOKit.pwr_mgt
import JackCore
import ServiceManagement

/// Runs command line tools that ship with macOS.
enum Shell {
    @discardableResult
    static func run(_ path: String, _ arguments: [String]) -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return (-1, "")
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(data: data, encoding: .utf8) ?? "")
    }

    @discardableResult
    static func appleScript(_ source: String) -> (status: Int32, output: String) {
        run("/usr/bin/osascript", ["-e", source])
    }
}

/// Stops the Mac and its display from sleeping while active.
final class KeepAwake {
    private var assertion: IOPMAssertionID = 0
    private(set) var active = false

    func start() {
        guard !active else { return }
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "Jack Keep Awake" as CFString,
            &assertion
        )
        active = result == kIOReturnSuccess
    }

    func stop() {
        guard active else { return }
        IOPMAssertionRelease(assertion)
        active = false
    }
}

enum Microphone {
    /// Input level from 0 to 100, or nil when the current microphone has no level control.
    static func level() -> Int? {
        let result = Shell.appleScript("input volume of (get volume settings)")
        return Int(result.output.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    static func setLevel(_ level: Int) {
        Shell.appleScript("set volume input volume \(min(100, max(0, level)))")
    }
}

enum SystemToggles {
    static var isDark: Bool {
        UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark"
    }

    static func toggleDark() -> Bool {
        Shell.appleScript(
            "tell application \"System Events\" to tell appearance preferences to set dark mode to not dark mode"
        ).status == 0
    }

    static var desktopIconsHidden: Bool {
        let result = Shell.run("/usr/bin/defaults", ["read", "com.apple.finder", "CreateDesktop"])
        guard result.status == 0 else { return false }
        let value = result.output.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return ["0", "false", "no"].contains(value)
    }

    static func setDesktopIconsHidden(_ hidden: Bool) {
        Shell.run("/usr/bin/defaults", ["write", "com.apple.finder", "CreateDesktop", "-bool", hidden ? "false" : "true"])
        Shell.run("/usr/bin/killall", ["Finder"])
    }

    static func sleepDisplay() {
        Shell.run("/usr/bin/pmset", ["displaysleepnow"])
    }

    static func emptyTrash() -> Bool {
        Shell.appleScript("tell application \"Finder\" to empty trash").status == 0
    }

    /// Ejects every removable or ejectable volume and returns how many were ejected.
    static func ejectDisks() -> Int {
        let keys: [URLResourceKey] = [.volumeIsEjectableKey, .volumeIsRemovableKey]
        let volumes = FileManager.default.mountedVolumeURLs(
            includingResourceValuesForKeys: keys,
            options: [.skipHiddenVolumes]
        ) ?? []
        var count = 0
        for volume in volumes {
            guard let values = try? volume.resourceValues(forKeys: Set(keys)) else { continue }
            guard values.volumeIsEjectable == true || values.volumeIsRemovable == true else { continue }
            do {
                try NSWorkspace.shared.unmountAndEjectDevice(at: volume)
                count += 1
            } catch {
                continue
            }
        }
        return count
    }
}

enum LoginItem {
    static var isOn: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func set(_ on: Bool) -> Bool {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return true
        } catch {
            return false
        }
    }
}

enum Ports {
    static func list() -> [ListeningPort] {
        PortParser.parse(Shell.run("/usr/sbin/lsof", ["-nP", "-iTCP", "-sTCP:LISTEN", "-F", "pcn"]).output)
    }

    static func stop(_ port: ListeningPort) -> Bool {
        guard port.pid > 1, port.pid != Int(ProcessInfo.processInfo.processIdentifier) else { return false }
        return kill(pid_t(port.pid), SIGTERM) == 0
    }
}

/// One system-wide keyboard shortcut. Needs no special permission.
final class HotKey {
    private static var action: (() -> Void)?
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?

    init(keyCode: UInt32, modifiers: UInt32, action: @escaping () -> Void) {
        HotKey.action = action
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, _ in
                DispatchQueue.main.async { HotKey.action?() }
                return noErr
            },
            1,
            &eventType,
            nil,
            &handlerRef
        )
        let identifier = EventHotKeyID(signature: OSType(0x4A41_434B), id: 1)
        RegisterEventHotKey(keyCode, modifiers, identifier, GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    /// Control + Option + Space.
    static func openPanel(_ action: @escaping () -> Void) -> HotKey {
        HotKey(keyCode: UInt32(kVK_Space), modifiers: UInt32(controlKey | optionKey), action: action)
    }
}
