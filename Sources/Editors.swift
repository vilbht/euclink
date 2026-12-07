// Editing what a button press does.

import AppKit
import SwiftUI
import UniformTypeIdentifiers

extension ActionKind {
    var shortLabel: String {
        switch self {
        case .none: return "None"
        case .keystroke: return "Keystroke"
        case .toggleApp: return "Toggle app"
        case .openApp: return "Open app"
        case .shortcut: return "Shortcut"
        case .url: return "URL"
        case .shell: return "Command"
        }
    }
    var symbol: String {
        switch self {
        case .none: return "circle.slash"
        case .keystroke: return "keyboard"
        case .toggleApp: return "macwindow.on.rectangle"
        case .openApp: return "arrow.up.forward.app"
        case .shortcut: return "square.stack.3d.up.fill"
        case .url: return "link"
        case .shell: return "terminal"
        }
    }
    static let editable: [ActionKind] = [.keystroke, .toggleApp, .openApp, .shortcut, .url, .shell]
}

/// Starting points the guide offers. Each one is an action kind with sensible settings.
enum Preset: CaseIterable, Identifiable {
    case handy, spokenly, wisprFlow, superwhisper, granola
    case pushToTalk, toggleDictation, summonApp, shortcut, other
    var id: Self { self }

    /// Handy, if installed. Its own command starts and stops recording.
    static let handyApp: String? = ["/Applications/Handy.app", NSHomeDirectory() + "/Applications/Handy.app"]
        .first { FileManager.default.fileExists(atPath: $0 + "/Contents/MacOS/handy") }
    static var handyCommand: String {
        "'\((handyApp ?? "/Applications/Handy.app"))/Contents/MacOS/handy' --toggle-transcription"
    }

    /// Presets that start an app through its own command or link. They need no permission to
    /// press keys, on any macOS version.
    var isAppPreset: Bool { appAction != nil }

    /// The action for an app preset. Two links separated by | alternate on each press.
    var appAction: Action? {
        switch self {
        case .handy: return Action(kind: .shell, value: Preset.handyCommand)
        case .spokenly: return Action(kind: .url, value: "spokenly://toggle")
        case .wisprFlow: return Action(kind: .url, value: "wispr-flow://start-hands-free | wispr-flow://stop-hands-free")
        case .superwhisper: return Action(kind: .url, value: "superwhisper://record")
        case .granola: return Action(kind: .url, value: "granola://new-document")
        default: return nil
        }
    }

    /// True when the app is installed: Handy by its command, the others by an app that
    /// registers their link.
    var installed: Bool {
        switch self {
        case .handy: return Preset.handyApp != nil
        case .spokenly: return Preset.handles("spokenly")
        case .wisprFlow: return Preset.handles("wispr-flow")
        case .superwhisper: return Preset.handles("superwhisper")
        case .granola: return Preset.handles("granola")
        default: return true
        }
    }

    /// Where the preset's app is installed, if it is.
    var appURL: URL? {
        switch self {
        case .handy: return Preset.handyApp.map { URL(fileURLWithPath: $0) }
        case .spokenly: return Preset.appFor("spokenly")
        case .wisprFlow: return Preset.appFor("wispr-flow")
        case .superwhisper: return Preset.appFor("superwhisper")
        case .granola: return Preset.appFor("granola")
        default: return nil
        }
    }

    /// The app's own icon, as Finder shows it. Read from the installed app, so the project
    /// ships no other company's artwork.
    var appIcon: NSImage? {
        appURL.map { NSWorkspace.shared.icon(forFile: $0.path) }
    }

    /// The preset whose app action this is, if any.
    static func appPreset(for a: Action) -> Preset? {
        allCases.first { $0.isAppPreset && $0.matches(a) }
    }

    private static func appFor(_ scheme: String) -> URL? {
        URL(string: scheme + "://").flatMap { NSWorkspace.shared.urlForApplication(toOpen: $0) }
    }

    private static func handles(_ scheme: String) -> Bool {
        guard let u = URL(string: scheme + "://") else { return false }
        return NSWorkspace.shared.urlForApplication(toOpen: u) != nil
    }

    /// The presets to offer: app presets only when their app is installed.
    static var available: [Preset] { allCases.filter { $0.installed } }

    /// True for presets that press keys, which needs a permission (see keysAllowed).
    var pressesKeys: Bool { self == .pushToTalk || self == .toggleDictation }

    var title: String {
        switch self {
        case .handy: return "Handy"
        case .spokenly: return "Spokenly"
        case .wisprFlow: return "Wispr Flow"
        case .superwhisper: return "Superwhisper"
        case .granola: return "Granola"
        case .pushToTalk: return "Push-to-talk dictation"
        case .toggleDictation: return "Tap to start and stop"
        case .summonApp: return "Summon an app"
        case .shortcut: return "Run a Shortcut"
        case .other: return "Something else"
        }
    }
    var detail: String {
        switch self {
        case .handy: return "Tap to start and stop, through Handy's own command. No key permission needed."
        case .spokenly: return "Tap to start and stop, through Spokenly's own link. No key permission needed."
        case .wisprFlow: return "Tap to start hands-free dictation, tap again to stop, through Wispr Flow's links. Not officially documented yet."
        case .superwhisper: return "Tap to start recording, through Superwhisper's link. Not officially documented yet."
        case .granola: return "Tap to start a new Granola note, through Granola's own link."
        case .pushToTalk: return "Hold the button to talk, by pressing the dictation app's shortcut." + keysNote
        case .toggleDictation: return "Tap to start, tap to stop, by pressing the dictation app's shortcut." + keysNote
        case .summonApp: return "Bring a chat app forward. Press again to hide it."
        case .shortcut: return "Anything the Shortcuts app can do, with no code."
        case .other: return "Open a URL or run a shell command."
        }
    }
    var symbol: String {
        switch self {
        case .handy, .spokenly, .wisprFlow, .superwhisper: return "mic.circle.fill"
        case .granola: return "note.text"
        case .pushToTalk: return "mic.fill"
        case .toggleDictation: return "waveform"
        case .summonApp: return "macwindow"
        case .shortcut: return "square.stack.3d.up.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
    func matches(_ a: Action) -> Bool {
        if let mine = appAction { return a.kind == mine.kind && a.value == mine.value }
        switch self {
        case .pushToTalk: return a.kind == .keystroke && a.hold
        case .toggleDictation: return a.kind == .keystroke && !a.hold
        case .summonApp: return a.kind == .toggleApp || a.kind == .openApp
        case .shortcut: return a.kind == .shortcut
        case .other:
            return (a.kind == .url || a.kind == .shell) && !Preset.allCases.contains { $0.isAppPreset && $0.matches(a) }
        default: return false
        }
    }
    /// Applies the preset, keeping a recorded keystroke when switching between the two
    /// keystroke presets.
    func apply(to a: Action) -> Action {
        if let mine = appAction { return mine }
        switch self {
        case .pushToTalk, .toggleDictation:
            var k = a.kind == .keystroke ? a : Action(kind: .keystroke)
            k.hold = self == .pushToTalk
            return k
        case .summonApp: return a.kind == .toggleApp ? a : Action(kind: .toggleApp)
        case .shortcut: return a.kind == .shortcut ? a : Action(kind: .shortcut)
        default: return Preset.other.matches(a) ? a : Action(kind: .url, value: "https://")
        }
    }
}

struct PresetCard: View {
    let preset: Preset
    let selected: Bool
    let onTap: () -> Void
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let icon = preset.appIcon {
                Image(nsImage: icon)
                    .resizable().interpolation(.high)
                    .frame(width: 34, height: 34)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: preset.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(selected ? Color.white : Brand.accent)
                    .frame(width: 34, height: 34)
                    .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(selected ? AnyShapeStyle(Brand.gradient) : AnyShapeStyle(Brand.accent.opacity(0.12))))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(preset.title).font(.system(size: 13, weight: .semibold))
                Text(preset.detail).font(.system(size: 11)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 66, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Brand.card))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .stroke(selected ? Brand.accent : Brand.stroke, lineWidth: selected ? 2 : 1))
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

/// Kind chips plus the fields for the chosen kind.
struct ActionEditor: View {
    @Binding var action: Action
    var showKinds = true
    /// The guide sets hold through its presets, so it hides the switch.
    var showHold = true

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if showKinds {
                HStack(spacing: 6) {
                    ForEach(ActionKind.editable, id: \.self) { kind in
                        KindChip(kind: kind, selected: action.kind == kind) {
                            if action.kind != kind { action = Action(kind: kind) }
                        }
                    }
                }
            }
            switch action.kind {
            case .keystroke: KeystrokeEditor(action: $action, showHold: showHold)
            case .toggleApp, .openApp: AppEditor(action: $action)
            case .shortcut: ShortcutEditor(action: $action)
            case .url:
                TextActionEditor(action: $action, label: "URL", placeholder: "https://claude.ai/new",
                                 help: "Any link works, including app links such as shortcuts:// or raycast://. App links open in the background, so the app you are typing in stays in front. Two links separated by | take turns on each press.")
            case .shell:
                TextActionEditor(action: $action, label: "Command", placeholder: "open -a Notes",
                                 help: "Runs with /bin/sh. A failure shows up under Activity.")
            case .none:
                Text("Choose what the button does.").font(.system(size: 12)).foregroundStyle(.secondary)
            }
        }
    }
}

struct KindChip: View {
    let kind: ActionKind
    let selected: Bool
    let onTap: () -> Void
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: kind.symbol).font(.system(size: 11, weight: .semibold))
            Text(kind.shortLabel).font(.system(size: 12, weight: .medium))
        }
        .foregroundStyle(selected ? Color.white : Color.primary)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Capsule().fill(selected ? AnyShapeStyle(Brand.gradient) : AnyShapeStyle(Color.primary.opacity(0.07))))
        .contentShape(Capsule())
        .onTapGesture(perform: onTap)
    }
}

/// Records one shortcut. While it records it sees every key press, so it never stays on:
/// it stops after the first shortcut, after ten seconds, or as soon as EucLink is no
/// longer the app in front.
final class RecorderBox: ObservableObject {
    static let limit = 10
    @Published var recording = false
    @Published var failed = false
    @Published var secondsLeft = 0
    private let recorder = KeyRecorder()
    private var timer: Timer?
    private var resign: NSObjectProtocol?

    func start(_ done: @escaping (Int, CGEventFlags, String) -> Void) {
        recorder.onKey = { [weak self] code, flags, name in
            self?.stop()
            done(code, flags, name)
        }
        failed = !recorder.start()
        recording = !failed
        guard recording else { return }
        secondsLeft = Self.limit
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.secondsLeft -= 1
            if self.secondsLeft <= 0 { self.stop() }
        }
        resign = NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification,
                                                        object: nil, queue: .main) { [weak self] _ in self?.stop() }
    }

    func stop() {
        recorder.stop()
        recording = false
        secondsLeft = 0
        timer?.invalidate()
        timer = nil
        if let resign { NotificationCenter.default.removeObserver(resign) }
        resign = nil
    }

    deinit { stop() }
}

struct KeystrokeEditor: View {
    @Binding var action: Action
    var showHold = true
    @StateObject private var box = RecorderBox()
    @State private var showTyped = false
    @State private var typed = ""
    @State private var typedError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                if box.recording {
                    HStack(spacing: 8) {
                        Circle().fill(Brand.bad).frame(width: 8, height: 8)
                        Text("Press the shortcut now. Listening for \(box.secondsLeft) more seconds.")
                            .font(.system(size: 13, weight: .medium))
                    }
                    Spacer()
                    Button("Cancel") { box.stop() }.buttonStyle(SecondaryButtonStyle())
                } else if !action.value.isEmpty {
                    KeyCaps(text: action.value)
                    Spacer()
                    Button("Record Again", action: record).buttonStyle(SecondaryButtonStyle())
                } else {
                    Text("No shortcut yet").font(.system(size: 13)).foregroundStyle(.secondary)
                    Spacer()
                    Button("Record Shortcut", action: record).buttonStyle(PrimaryButtonStyle())
                }
            }
            if box.failed {
                Label("Recording needs Input Monitoring. Type the shortcut instead.", systemImage: "exclamationmark.triangle.fill")
                    .font(.system(size: 12)).foregroundStyle(Brand.warn)
            }
            if showHold {
            Toggle(isOn: $action.hold) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Hold while the button is held").font(.system(size: 13, weight: .medium))
                    Text("Push-to-talk: the key goes down when you press and up when you let go.")
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            .toggleStyle(SwitchStyle())
            }
            Button(showTyped ? "Hide typing" : "Type it instead") { showTyped.toggle() }
                .buttonStyle(TextLinkStyle())
            if showTyped {
                HStack(spacing: 8) {
                    TextField("cmd+shift+space, fn, right option", text: $typed)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit(useTyped)
                    Button("Use", action: useTyped).buttonStyle(SecondaryButtonStyle())
                }
                if let e = typedError {
                    Text(e).font(.system(size: 11)).foregroundStyle(Brand.bad)
                }
            }
            Text("Find the shortcut in the other app's settings first. Recording it makes that app react once; that is expected.")
                .font(.system(size: 11)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .onDisappear { box.stop() }
    }

    private func record() {
        let hold = action.hold
        box.start { code, flags, name in
            action = Action(kind: .keystroke, value: name, keyCode: code, flags: flags.rawValue, hold: hold)
        }
    }

    private func useTyped() {
        guard let p = parseKeystroke(typed) else {
            typedError = "Use names like cmd, shift, option, ctrl, fn, right option, and a key such as space, k or f5."
            return
        }
        typedError = nil
        action = Action(kind: .keystroke, value: p.name, keyCode: p.keyCode, flags: p.flags.rawValue, hold: action.hold)
        showTyped = false
    }
}

struct AppEditor: View {
    @Binding var action: Action
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                if action.value.isEmpty {
                    Text("No app chosen").font(.system(size: 13)).foregroundStyle(.secondary)
                } else {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: action.value))
                        .resizable().frame(width: 34, height: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(action.appName).font(.system(size: 13, weight: .semibold))
                        Text(action.kind == .toggleApp ? "Press to bring it forward, press again to hide it."
                                                        : "Press to open it or bring it forward.")
                            .font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Button(action.value.isEmpty ? "Choose App…" : "Change…", action: choose)
                    .buttonStyle(AdaptiveButtonStyle(prominent: action.value.isEmpty))
            }
            Toggle(isOn: Binding(get: { action.kind == .toggleApp },
                                 set: { action.kind = $0 ? .toggleApp : .openApp })) {
                Text("Hide the app when it is already in front").font(.system(size: 13, weight: .medium))
            }
            .toggleStyle(SwitchStyle())
        }
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.title = "Choose an app"
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            action.value = url.path
        }
    }
}

struct ShortcutEditor: View {
    @Binding var action: Action
    @State private var names: [String] = []
    @State private var loading = true

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if loading {
                Text("Loading your Shortcuts…").font(.system(size: 12)).foregroundStyle(.secondary)
            } else if names.isEmpty {
                Text("No Shortcuts found. Create one in the Shortcuts app, then come back.")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            } else {
                Picker("Shortcut", selection: $action.value) {
                    if action.value.isEmpty { Text("Choose…").tag("") }
                    ForEach(names, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.menu)
                .frame(maxWidth: 320)
            }
            HStack(spacing: 14) {
                Button("Open Shortcuts") {
                    NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Shortcuts.app"))
                }
                .buttonStyle(TextLinkStyle())
                Button("Reload list") { Task { await load() } }.buttonStyle(TextLinkStyle())
            }
        }
        .task { await load() }
    }

    private func load() async {
        loading = true
        names = await Task.detached { listShortcuts() }.value
        loading = false
    }
}

struct TextActionEditor: View {
    @Binding var action: Action
    let label: String
    let placeholder: String
    let help: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.system(size: 12, weight: .semibold))
            TextField(placeholder, text: $action.value)
                .textFieldStyle(.roundedBorder)
                .font(.system(size: 13, design: .monospaced))
            Text(help).font(.system(size: 11)).foregroundStyle(.secondary)
        }
    }
}

/// Added to the keystroke presets' descriptions where pressing keys needs the all-access
/// override.
private let keysNote = keysPermissionMoved ? " On macOS 27.3 this needs System & App Protection Override." : ""
