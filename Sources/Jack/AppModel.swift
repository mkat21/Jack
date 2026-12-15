import AppKit
import JackCore
import SwiftUI

enum Keys {
    static let note = "note"
    static let autoClean = "autoCleanLinks"
    static let history = "clipboardHistory"
    static let micLevel = "micLevelBeforeMute"
}

struct AppRow: Identifiable {
    let id: pid_t
    let name: String
    let icon: NSImage?
    let app: NSRunningApplication
}

@MainActor
final class AppModel: ObservableObject {
    enum Tab: String, CaseIterable, Identifiable {
        case tools, clipboard, apps, ports, notes, settings

        var id: String { rawValue }

        var title: String {
            switch self {
            case .tools: return "Tools"
            case .clipboard: return "Clipboard history"
            case .apps: return "Quit apps"
            case .ports: return "Ports"
            case .notes: return "Scratchpad"
            case .settings: return "Settings"
            }
        }

        var symbol: String {
            switch self {
            case .tools: return "square.grid.2x2.fill"
            case .clipboard: return "doc.on.clipboard"
            case .apps: return "macwindow"
            case .ports: return "network"
            case .notes: return "note.text"
            case .settings: return "gearshape.fill"
            }
        }
    }

    @Published var tab: Tab = .tools {
        didSet {
            if tab == .ports { loadPorts() }
            if tab == .apps { loadApps() }
        }
    }

    // Keep Awake
    @Published var awakeOn = false
    @Published var awakeUntil: Date?
    @Published var awakeMinutes: Int?
    @Published var now = Date()

    // Switches
    @Published var micMuted = false
    @Published var darkMode = false
    @Published var iconsHidden = false

    // Lists
    @Published var clips = ClipHistory()
    @Published var apps: [AppRow] = []
    @Published var ports: [ListeningPort] = []
    @Published var portsLoading = false

    // Actions that ask for a second click
    @Published var trashArmed = false
    @Published var quitArmed = false

    @Published var toast: String?
    @Published var lastColor: String?
    @Published var launchAtLogin = false

    @Published var note: String {
        didSet { UserDefaults.standard.set(note, forKey: Keys.note) }
    }
    @Published var autoClean: Bool {
        didSet { UserDefaults.standard.set(autoClean, forKey: Keys.autoClean) }
    }
    @Published var historyOn: Bool {
        didSet {
            UserDefaults.standard.set(historyOn, forKey: Keys.history)
            if !historyOn { clips.clear() }
        }
    }

    /// Called when something shown in the menu bar icon changes.
    var onStateChange: (() -> Void)?
    /// Closes the panel, for tools that need the screen.
    var closePanel: (() -> Void)?

    private let keepAwake = KeepAwake()
    private var timer: Timer?
    private var lastChange = 0
    private var toastToken = 0
    private var sampler: NSColorSampler?
    private var lastFrontApp: NSRunningApplication?

    init(preview: Bool = false) {
        let defaults = UserDefaults.standard
        note = defaults.string(forKey: Keys.note) ?? ""
        autoClean = defaults.bool(forKey: Keys.autoClean)
        historyOn = defaults.object(forKey: Keys.history) == nil ? true : defaults.bool(forKey: Keys.history)
        if preview {
            awakeOn = true
            awakeMinutes = 60
            awakeUntil = Date().addingTimeInterval(3540)
            micMuted = true
        }
    }

    // MARK: Lifecycle

    func start() {
        lastChange = NSPasteboard.general.changeCount
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.tick() }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            Task { @MainActor [weak self] in
                if let app, app.processIdentifier != ProcessInfo.processInfo.processIdentifier {
                    self?.lastFrontApp = app
                }
            }
        }
        refresh()
    }

    /// Re-reads system state. Called each time the panel opens.
    func refresh() {
        darkMode = SystemToggles.isDark
        launchAtLogin = LoginItem.isOn
        loadApps()
        if tab == .ports { loadPorts() }
        background({ (Microphone.level(), SystemToggles.desktopIconsHidden) }) { [weak self] result in
            if let level = result.0 { self?.micMuted = level == 0 }
            self?.iconsHidden = result.1
            self?.onStateChange?()
        }
    }

    private func tick() {
        if awakeOn, let until = awakeUntil {
            if Date() >= until {
                stopAwake()
                say("Keep Awake finished")
            } else {
                now = Date()
            }
        }
        pollPasteboard()
    }

    private func background<T: Sendable>(
        _ work: @escaping @Sendable () -> T,
        then: @escaping @MainActor (T) -> Void
    ) {
        Task.detached(priority: .userInitiated) {
            let result = work()
            await then(result)
        }
    }

    func say(_ message: String) {
        toastToken += 1
        let token = toastToken
        toast = message
        Task {
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            if token == self.toastToken { self.toast = nil }
        }
    }

    // MARK: Keep Awake

    var awakeLabel: String {
        guard awakeOn else { return "Mac sleeps as usual" }
        guard let until = awakeUntil else { return "On until you turn it off" }
        return Formatting.countdown(seconds: Int(until.timeIntervalSince(now))) + " left"
    }

    func toggleAwake() {
        if awakeOn {
            stopAwake()
        } else {
            setAwake(minutes: nil)
        }
    }

    func setAwake(minutes: Int?) {
        keepAwake.start()
        guard keepAwake.active else {
            say("Could not keep the Mac awake")
            return
        }
        awakeOn = true
        awakeMinutes = minutes
        now = Date()
        awakeUntil = minutes.map { Date().addingTimeInterval(Double($0) * 60) }
        onStateChange?()
    }

    func stopAwake() {
        keepAwake.stop()
        awakeOn = false
        awakeUntil = nil
        awakeMinutes = nil
        onStateChange?()
    }

    // MARK: Switches

    func toggleMic() {
        let saved = UserDefaults.standard.integer(forKey: Keys.micLevel)
        background({ () -> Bool? in
            guard let level = Microphone.level() else { return nil }
            if level > 0 {
                UserDefaults.standard.set(level, forKey: Keys.micLevel)
                Microphone.setLevel(0)
                return true
            }
            Microphone.setLevel(saved > 0 ? saved : 75)
            return false
        }) { [weak self] muted in
            guard let self else { return }
            guard let muted else {
                self.say("This microphone has no level control")
                return
            }
            self.micMuted = muted
            self.say(muted ? "Microphone muted" : "Microphone on")
            self.onStateChange?()
        }
    }

    func toggleDark() {
        background({ SystemToggles.toggleDark() }) { [weak self] ok in
            guard let self else { return }
            if ok {
                self.darkMode.toggle()
            } else {
                self.say("Allow Jack under Privacy & Security → Automation")
            }
        }
    }

    func toggleDesktopIcons() {
        let hide = !iconsHidden
        iconsHidden = hide
        background({ SystemToggles.setDesktopIconsHidden(hide) }) { [weak self] _ in
            self?.say(hide ? "Desktop icons hidden" : "Desktop icons shown")
        }
    }

    // MARK: One-shot actions

    func cleanLink() {
        guard let text = NSPasteboard.general.string(forType: .string) else {
            say("Copy a link first")
            return
        }
        if let cleaned = LinkCleaner.clean(text) {
            writeClipboard(cleaned)
            if historyOn { clips.add(cleaned) }
            say("Tracking removed from the copied link")
        } else {
            say("Nothing to remove from what you copied")
        }
    }

    func plainText() {
        guard let text = NSPasteboard.general.string(forType: .string) else {
            say("Copy some text first")
            return
        }
        writeClipboard(text)
        say("Formatting removed. Paste as usual.")
    }

    func pickColor() {
        closePanel?()
        let sampler = NSColorSampler()
        self.sampler = sampler
        sampler.show { [weak self] color in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.sampler = nil
                guard let picked = color?.usingColorSpace(.sRGB) else { return }
                let hex = Formatting.hex(
                    red: Double(picked.redComponent),
                    green: Double(picked.greenComponent),
                    blue: Double(picked.blueComponent)
                )
                self.writeClipboard(hex)
                self.lastColor = hex
                self.say("Copied \(hex)")
            }
        }
    }

    func sleepDisplay() {
        closePanel?()
        background({ SystemToggles.sleepDisplay() }) { _ in }
    }

    func ejectDisks() {
        let count = SystemToggles.ejectDisks()
        say(count == 0 ? "No disks to eject" : "Ejected \(count) disk\(count == 1 ? "" : "s")")
    }

    func emptyTrash() {
        guard trashArmed else {
            trashArmed = true
            Task {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                self.trashArmed = false
            }
            return
        }
        trashArmed = false
        background({ SystemToggles.emptyTrash() }) { [weak self] ok in
            self?.say(ok ? "Trash emptied" : "Could not empty the Trash. Check Privacy & Security → Automation.")
        }
    }

    // MARK: Apps

    func loadApps() {
        let own = ProcessInfo.processInfo.processIdentifier
        apps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.processIdentifier != own }
            .map { AppRow(id: $0.processIdentifier, name: $0.localizedName ?? "App", icon: $0.icon, app: $0) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func reloadAppsSoon() {
        Task {
            try? await Task.sleep(nanoseconds: 800_000_000)
            self.loadApps()
        }
    }

    func quit(_ row: AppRow) {
        row.app.terminate()
        reloadAppsSoon()
    }

    /// Finder is left running because macOS relaunches it anyway.
    func quitAll(exceptFront: Bool) {
        var targets = apps.filter { $0.app.bundleIdentifier != "com.apple.finder" }
        if exceptFront, let front = lastFrontApp?.processIdentifier {
            targets.removeAll { $0.id == front }
        }
        guard !targets.isEmpty else {
            say("No other apps are open")
            return
        }
        guard quitArmed else {
            quitArmed = true
            Task {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                self.quitArmed = false
            }
            return
        }
        quitArmed = false
        targets.forEach { $0.app.terminate() }
        say("Asked \(targets.count) app\(targets.count == 1 ? "" : "s") to quit")
        reloadAppsSoon()
    }

    // MARK: Ports

    func loadPorts() {
        portsLoading = true
        background({ Ports.list() }) { [weak self] list in
            self?.ports = list
            self?.portsLoading = false
        }
    }

    func stop(_ port: ListeningPort) {
        if Ports.stop(port) {
            say("Stopped \(port.command) on port \(port.port)")
        } else {
            say("Could not stop \(port.command). It may belong to the system.")
        }
        Task {
            try? await Task.sleep(nanoseconds: 600_000_000)
            self.loadPorts()
        }
    }

    // MARK: Clipboard

    private func writeClipboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        lastChange = pasteboard.changeCount
    }

    private func pollPasteboard() {
        let pasteboard = NSPasteboard.general
        guard pasteboard.changeCount != lastChange else { return }
        lastChange = pasteboard.changeCount
        // Password managers mark what they copy; never keep or touch it.
        let concealed = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
        if pasteboard.types?.contains(concealed) == true { return }
        guard var text = pasteboard.string(forType: .string) else { return }
        if autoClean, let cleaned = LinkCleaner.clean(text) {
            writeClipboard(cleaned)
            text = cleaned
        }
        if historyOn { clips.add(text) }
    }

    func copyClip(_ text: String) {
        writeClipboard(text)
        clips.add(text)
        say("Copied")
    }

    func removeClip(_ text: String) {
        clips.remove(text)
    }

    func clearClips() {
        clips.clear()
    }

    // MARK: Settings

    func setLaunchAtLogin(_ on: Bool) {
        if !LoginItem.set(on) {
            say("Could not change this. Move Jack to Applications first.")
        }
        launchAtLogin = LoginItem.isOn
    }
}
