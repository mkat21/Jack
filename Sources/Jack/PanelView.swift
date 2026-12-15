import AppKit
import JackCore
import SwiftUI

struct PanelView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 0) {
            header
            Group {
                switch model.tab {
                case .tools: ToolsView()
                case .clipboard: ClipboardView()
                case .apps: AppsView()
                case .ports: PortsView()
                case .notes: NotesView()
                case .settings: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            Text(model.toast ?? " ")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 28)
        }
        .frame(width: 380, height: 600)
    }

    private var header: some View {
        HStack(spacing: 4) {
            Text("Jack")
                .font(.system(size: 17, weight: .bold, design: .rounded))
            Spacer()
            ForEach(AppModel.Tab.allCases) { tab in
                Button {
                    model.tab = tab
                } label: {
                    Image(systemName: tab.symbol)
                        .font(.system(size: 13, weight: .medium))
                        .frame(width: 30, height: 28)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(model.tab == tab ? Color.accentColor.opacity(0.18) : Color.clear)
                        )
                        .foregroundStyle(model.tab == tab ? Color.accentColor : Color.secondary)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(tab.title)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 14)
        .padding(.bottom, 10)
    }
}

// MARK: - Building blocks

struct Tile: View {
    let icon: String
    let title: String
    let subtitle: String
    var on = false
    var warn = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 32, height: 32)
                    .background(Circle().fill(filled ? Color.white.opacity(0.22) : Color.primary.opacity(0.08)))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .opacity(0.75)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(warn ? Color.red : (on ? Color.accentColor : Color.primary.opacity(0.06)))
            )
            .foregroundStyle(filled ? Color.white : Color.primary)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var filled: Bool { on || warn }
}

struct Chip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(selected ? Color.white : Color.white.opacity(0.22)))
                .foregroundStyle(selected ? Color.accentColor : Color.white)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 4) { content }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.06)))
    }
}

struct EmptyNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 40)
            .padding(.horizontal, 20)
    }
}

struct PageTitle<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack {
            Text(title).font(.system(size: 13, weight: .semibold))
            Spacer()
            trailing
        }
    }
}

// MARK: - Tools

struct ToolsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 8) {
            awake
            HStack(spacing: 8) {
                Tile(
                    icon: model.micMuted ? "mic.slash.fill" : "mic.fill",
                    title: "Mute Mic",
                    subtitle: model.micMuted ? "Muted in every app" : "Mic is live",
                    on: model.micMuted
                ) { model.toggleMic() }
                Tile(
                    icon: model.darkMode ? "moon.fill" : "sun.max.fill",
                    title: "Dark Mode",
                    subtitle: model.darkMode ? "Dark" : "Light",
                    on: model.darkMode
                ) { model.toggleDark() }
            }
            HStack(spacing: 8) {
                Tile(
                    icon: "eye.slash.fill",
                    title: "Hide Desktop",
                    subtitle: model.iconsHidden ? "Icons hidden" : "Icons showing",
                    on: model.iconsHidden
                ) { model.toggleDesktopIcons() }
                Tile(icon: "link", title: "Clean Link", subtitle: "Strip tracking") { model.cleanLink() }
            }
            HStack(spacing: 8) {
                Tile(
                    icon: "eyedropper",
                    title: "Pick Color",
                    subtitle: model.lastColor.map { "Last: \($0)" } ?? "Copy any color"
                ) { model.pickColor() }
                Tile(icon: "textformat", title: "Plain Text", subtitle: "Strip formatting") { model.plainText() }
            }
            HStack(spacing: 8) {
                Tile(icon: "display", title: "Sleep Display", subtitle: "Screen off now") { model.sleepDisplay() }
                Tile(icon: "eject.fill", title: "Eject Disks", subtitle: "All at once") { model.ejectDisks() }
            }
            HStack(spacing: 8) {
                Tile(
                    icon: "trash.fill",
                    title: "Empty Trash",
                    subtitle: model.trashArmed ? "Click again to confirm" : "Delete for good",
                    warn: model.trashArmed
                ) { model.emptyTrash() }
                Tile(
                    icon: "xmark.circle.fill",
                    title: "Quit All Apps",
                    subtitle: model.quitArmed ? "Click again to confirm" : "Close everything",
                    warn: model.quitArmed
                ) { model.quitAll(exceptFront: false) }
            }
        }
        .padding(.horizontal, 12)
    }

    private var awake: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                model.toggleAwake()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 32, height: 32)
                        .background(
                            Circle().fill(model.awakeOn ? Color.white.opacity(0.22) : Color.primary.opacity(0.08))
                        )
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Keep Awake").font(.system(size: 13, weight: .semibold))
                        Text(model.awakeLabel)
                            .font(.system(size: 11))
                            .monospacedDigit()
                            .opacity(0.75)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if model.awakeOn {
                HStack(spacing: 6) {
                    Chip(title: "1 hour", selected: model.awakeMinutes == 60) { model.setAwake(minutes: 60) }
                    Chip(title: "2 hours", selected: model.awakeMinutes == 120) { model.setAwake(minutes: 120) }
                    Chip(title: "No limit", selected: model.awakeMinutes == nil) { model.setAwake(minutes: nil) }
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(model.awakeOn ? Color.accentColor : Color.primary.opacity(0.06))
        )
        .foregroundStyle(model.awakeOn ? Color.white : Color.primary)
    }
}

// MARK: - Clipboard

struct ClipboardView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 8) {
            PageTitle(title: "Clipboard history") {
                Button("Clear") { model.clearClips() }
                    .controlSize(.small)
                    .disabled(model.clips.items.isEmpty)
            }
            if model.clips.items.isEmpty {
                EmptyNote(
                    text: model.historyOn
                        ? "Text you copy shows up here. Click a line to copy it again."
                        : "History is off. Turn it on in settings."
                )
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(model.clips.items, id: \.self) { item in
                            HStack(spacing: 6) {
                                Button {
                                    model.copyClip(item)
                                } label: {
                                    Text(item.trimmingCharacters(in: .whitespacesAndNewlines))
                                        .font(.system(size: 12))
                                        .lineLimit(2)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                Button {
                                    model.removeClip(item)
                                } label: {
                                    Image(systemName: "xmark").font(.system(size: 9, weight: .bold))
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.secondary)
                                .help("Remove")
                            }
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.06))
                            )
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
    }
}

// MARK: - Apps

struct AppsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 8) {
            PageTitle(title: "Open apps") {
                Button(model.quitArmed ? "Click again" : "All but front") { model.quitAll(exceptFront: true) }
                    .controlSize(.small)
                Button(model.quitArmed ? "Click again" : "Quit all") { model.quitAll(exceptFront: false) }
                    .controlSize(.small)
            }
            if model.apps.isEmpty {
                EmptyNote(text: "No apps are open.")
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(model.apps) { row in
                            HStack(spacing: 10) {
                                if let icon = row.icon {
                                    Image(nsImage: icon).resizable().frame(width: 24, height: 24)
                                }
                                Text(row.name).font(.system(size: 12, weight: .medium)).lineLimit(1)
                                Spacer()
                                Button("Quit") { model.quit(row) }.controlSize(.small)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.06))
                            )
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
    }
}

// MARK: - Ports

struct PortsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 8) {
            PageTitle(title: "Ports in use") {
                Button("Refresh") { model.loadPorts() }.controlSize(.small)
            }
            if model.ports.isEmpty {
                EmptyNote(text: model.portsLoading ? "Looking…" : "None of your apps are listening on a port.")
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(model.ports) { port in
                            HStack(spacing: 10) {
                                Text(String(port.port))
                                    .font(.system(size: 12, weight: .semibold))
                                    .monospacedDigit()
                                    .frame(width: 52, alignment: .leading)
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(port.command).font(.system(size: 12, weight: .medium)).lineLimit(1)
                                    Text("process \(port.pid)").font(.system(size: 10)).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("Stop") { model.stop(port) }.controlSize(.small)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.06))
                            )
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
    }
}

// MARK: - Notes

struct NotesView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 8) {
            PageTitle(title: "Scratchpad") {
                Text("Saved as you type").font(.system(size: 11)).foregroundStyle(.secondary)
            }
            TextEditor(text: $model.note)
                .font(.system(size: 13))
                .scrollContentBackground(.hidden)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.06)))
        }
        .padding(.horizontal, 14)
    }
}

// MARK: - Settings

struct SettingsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 8) {
            PageTitle(title: "Settings") { EmptyView() }
            Card {
                Toggle(
                    "Open Jack when I log in",
                    isOn: Binding(get: { model.launchAtLogin }, set: { model.setLaunchAtLogin($0) })
                )
            }
            Card {
                Toggle("Keep clipboard history", isOn: $model.historyOn)
                Text("Kept in memory only and forgotten when Jack quits. Passwords copied from password managers are skipped.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Card {
                Toggle("Clean links as soon as I copy them", isOn: $model.autoClean)
                Text("Removes tracking from any link you copy, without clicking Clean Link.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Card {
                HStack {
                    Text("Open Jack from anywhere")
                    Spacer()
                    Text("⌃ ⌥ Space").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            HStack {
                Text("Jack \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Quit Jack") { NSApp.terminate(nil) }.controlSize(.small)
            }
        }
        .toggleStyle(.switch)
        .controlSize(.small)
        .font(.system(size: 12))
        .padding(.horizontal, 14)
    }
}
