import SwiftUI
import AppKit
import IOKit.hid
import UniformTypeIdentifiers

// MARK: - 키 선택 목록 (Picker에 표시)

var keyChoices: [(name: String, label: String)] { [
    ("left_command", "\(L("key.left")) ⌘ command"),
    ("left_option", "\(L("key.left")) ⌥ option"),
    ("left_control", "\(L("key.left")) ⌃ control"),
    ("left_shift", "\(L("key.left")) ⇧ shift"),
    ("right_command", "\(L("key.right")) ⌘ command"),
    ("right_option", "\(L("key.right")) ⌥ option"),
    ("right_control", "\(L("key.right")) ⌃ control"),
    ("right_shift", "\(L("key.right")) ⇧ shift"),
    ("caps_lock", "⇪ caps lock"),
    ("escape", "⎋ esc"),
    ("tab", "⇥ tab"),
    ("grave_accent_and_tilde", "` ~"),
    ("home", "↖ home"),
    ("end", "↘ end"),
    ("page_up", "⇞ page up"),
    ("page_down", "⇟ page down"),
    ("insert", "insert"),
    ("delete_forward", "⌦ delete (forward)"),
    ("lang1", "한/영·かな (lang1)"),
    ("lang2", "英数 (lang2)"),
    ("international4", "変換 henkan (int'l 4)"),
    ("international5", "無変換 muhenkan (int'l 5)"),
    ("international2", "カタカナ/ひらがな (int'l 2)"),
] }

// MARK: - 연결된 키보드 검색 (IOKit HID)

struct KeyboardDevice: Identifiable {
    let name: String
    let vendorID: Int
    let productID: Int
    var id: String { "\(vendorID)-\(productID)" }
}

func connectedKeyboards() -> [KeyboardDevice] {
    let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    let matching = [
        kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
        kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard,
    ] as CFDictionary
    IOHIDManagerSetDeviceMatching(manager, matching)
    guard let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice> else { return [] }

    var seen = Set<String>()
    var result: [KeyboardDevice] = []
    for device in devices {
        let vendorID = IOHIDDeviceGetProperty(device, kIOHIDVendorIDKey as CFString) as? Int ?? 0
        let productID = IOHIDDeviceGetProperty(device, kIOHIDProductIDKey as CFString) as? Int ?? 0
        let name = IOHIDDeviceGetProperty(device, kIOHIDProductKey as CFString) as? String ?? L("devices.unnamed")
        guard vendorID != 0 || productID != 0 else { continue }
        if seen.insert("\(vendorID)-\(productID)").inserted {
            result.append(KeyboardDevice(name: name, vendorID: vendorID, productID: productID))
        }
    }
    return result.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
}

// MARK: - 설정 창

struct SettingsView: View {
    @State private var draft: Config
    @State private var savedFlash = false
    let onSave: (Config) -> Void

    init(initial: Config, onSave: @escaping (Config) -> Void) {
        _draft = State(initialValue: initial)
        self.onSave = onSave
    }

    var body: some View {
        VStack(spacing: 0) {
            TabView {
                AppsTab(apps: $draft.windowsApps)
                    .tabItem { Text(L("settings.tab.apps")) }
                MappingsTab(mappings: $draft.windowsGlobalMappings)
                    .tabItem { Text(L("settings.tab.mappings")) }
                DevicesTab(rules: $draft.deviceRules)
                    .tabItem { Text(L("settings.tab.devices")) }
                GeneralTab(draft: $draft)
                    .tabItem { Text(L("settings.tab.general")) }
            }
            .padding(12)

            Divider()
            HStack {
                if savedFlash {
                    Text(L("settings.saved")).foregroundColor(.secondary)
                }
                Spacer()
                Button(L("settings.save")) {
                    onSave(draft)
                    savedFlash = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) { savedFlash = false }
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(12)
        }
        .frame(minWidth: 640, minHeight: 560)
    }
}

// MARK: - 탭 1: 대상 앱

struct AppsTab: View {
    @Binding var apps: [String]
    @State private var manualEntry = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("apps.header"))
                .font(.callout).foregroundColor(.secondary)

            List {
                ForEach(apps, id: \.self) { bundleID in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(appDisplayName(for: bundleID))
                            Text(bundleID).font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        Button {
                            apps.removeAll { $0 == bundleID }
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
            .frame(minHeight: 160)

            HStack {
                Menu(L("apps.addRunning")) {
                    ForEach(runningApps(), id: \.1) { name, bundleID in
                        Button("\(name) — \(bundleID)") { add(bundleID) }
                    }
                }
                .frame(width: 220)
                Button(L("apps.pickFile")) { pickAppFile() }
            }
            HStack {
                TextField(L("apps.manualPlaceholder"), text: $manualEntry)
                Button(L("apps.add")) {
                    add(manualEntry)
                    manualEntry = ""
                }
                .disabled(manualEntry.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(4)
    }

    private func add(_ bundleID: String) {
        let trimmed = bundleID.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !apps.contains(trimmed) else { return }
        apps.append(trimmed)
    }

    private func runningApps() -> [(String, String)] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app in app.bundleIdentifier.map { (app.localizedName ?? $0, $0) } }
            .sorted { $0.0.localizedCaseInsensitiveCompare($1.0) == .orderedAscending }
    }

    private func appDisplayName(for bundleID: String) -> String {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            return FileManager.default.displayName(atPath: url.path)
        }
        return bundleID
    }

    private func pickAppFile() {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url,
           let bundleID = Bundle(url: url)?.bundleIdentifier {
            add(bundleID)
        }
    }
}

// MARK: - 탭 2: 전역 키 매핑

struct MappingsTab: View {
    @Binding var mappings: [Mapping]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("mappings.header"))
                .font(.callout).foregroundColor(.secondary)
            HStack {
                Menu(L("mappings.loadPreset")) {
                    ForEach(presets, id: \.id) { preset in
                        Button("\(preset.name) — \(preset.summary)") {
                            mappings = preset.mappings
                        }
                    }
                }
                .frame(width: 230)
                Text(L("mappings.presetHint"))
                    .font(.caption).foregroundColor(.secondary)
            }
            MappingListEditor(title: L("mappings.title"), mappings: $mappings)
            Text(L("mappings.footer"))
                .font(.caption).foregroundColor(.secondary)
            Spacer()
        }
        .padding(4)
    }
}

// MARK: - 탭 3: 장치별 규칙

struct DevicesTab: View {
    @Binding var rules: [DeviceRule]
    @State private var keyboards: [KeyboardDevice] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("devices.header"))
                .font(.callout).foregroundColor(.secondary)

            ScrollView {
                VStack(spacing: 12) {
                    ForEach($rules) { $rule in
                        DeviceRuleEditor(rule: $rule) {
                            rules.removeAll { $0.id == rule.id }
                        }
                    }
                }
            }

            HStack {
                Menu(L("devices.addConnected")) {
                    if keyboards.isEmpty {
                        Text(L("devices.noKeyboards"))
                    }
                    ForEach(keyboards) { keyboard in
                        Button("\(keyboard.name) (VID \(keyboard.vendorID), PID \(keyboard.productID))") {
                            rules.append(DeviceRule(name: keyboard.name,
                                                    vendorID: keyboard.vendorID,
                                                    productID: keyboard.productID,
                                                    macMappings: [],
                                                    windowsMappings: []))
                        }
                    }
                }
                .frame(width: 230)
                Button(L("devices.addEmpty")) {
                    rules.append(DeviceRule(name: L("devices.newDevice"), vendorID: 0, productID: 0,
                                            macMappings: [], windowsMappings: []))
                }
                Spacer()
                Button(L("devices.refresh")) { keyboards = connectedKeyboards() }
            }
        }
        .padding(4)
        .onAppear { keyboards = connectedKeyboards() }
    }
}

struct DeviceRuleEditor: View {
    @Binding var rule: DeviceRule
    let onDelete: () -> Void

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    TextField(L("device.nameField"), text: Binding(
                        get: { rule.name ?? "" },
                        set: { rule.name = $0.isEmpty ? nil : $0 }
                    ))
                    Button(role: .destructive) { onDelete() } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                }
                HStack {
                    Text("VendorID")
                    TextField("", value: $rule.vendorID, format: .number.grouping(.never))
                        .frame(width: 80)
                    Text("ProductID")
                    TextField("", value: $rule.productID, format: .number.grouping(.never))
                        .frame(width: 80)
                    Spacer()
                }
                .font(.callout)
                MappingListEditor(title: L("device.macTitle"), mappings: $rule.macMappings)
                MappingListEditor(title: L("mappings.title"), mappings: $rule.windowsMappings,
                                  showPresets: true)
            }
            .padding(6)
        }
    }
}

// MARK: - 탭 4: 일반 (언어 + 아이콘)

struct GeneralTab: View {
    @Binding var draft: Config

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L("general.language")).frame(width: 130, alignment: .leading)
                Picker("", selection: Binding(
                    get: { draft.language ?? "system" },
                    set: { draft.language = $0 == "system" ? nil : $0 }
                )) {
                    Text(L("general.langSystem")).tag("system")
                    Text("한국어").tag("ko")
                    Text("日本語").tag("ja")
                    Text("English").tag("en")
                }
                .labelsHidden()
                .frame(width: 220)
            }

            Divider()

            IconRow(title: L("icons.mac"), value: binding(\.macIcon, default: "🍎"))
            IconRow(title: L("icons.windows"), value: binding(\.windowsIcon, default: "square.grid.2x2.fill"))
            IconRow(title: L("icons.paused"), value: binding(\.pausedIcon, default: "⏸"))
            Text(L("icons.hint"))
                .font(.callout).foregroundColor(.secondary)
            Spacer()
        }
        .padding(4)
    }

    private func binding(_ keyPath: WritableKeyPath<Config, String?>, default defaultValue: String) -> Binding<String> {
        Binding(
            get: { draft[keyPath: keyPath] ?? defaultValue },
            set: { draft[keyPath: keyPath] = $0.isEmpty ? nil : $0 }
        )
    }
}

struct IconRow: View {
    let title: String
    @Binding var value: String

    var body: some View {
        HStack {
            Text(title).frame(width: 130, alignment: .leading)
            TextField("", text: $value).frame(width: 220)
            Group {
                if let image = NSImage(systemSymbolName: value, accessibilityDescription: nil) {
                    Image(nsImage: image)
                } else {
                    Text(value)
                }
            }
            .frame(width: 40)
        }
    }
}

// MARK: - 공용: 매핑 목록 편집기

struct MappingListEditor: View {
    let title: String
    @Binding var mappings: [Mapping]
    var showPresets = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                if showPresets {
                    Menu(L("preset.short")) {
                        ForEach(presets, id: \.id) { preset in
                            Button("\(preset.name) — \(preset.summary)") {
                                mappings = preset.mappings
                            }
                        }
                    }
                    .frame(width: 110)
                }
                Button {
                    mappings.append(Mapping(from: "left_command", to: "left_option"))
                } label: {
                    Image(systemName: "plus.circle")
                }
                .buttonStyle(.borderless)
            }
            if mappings.isEmpty {
                Text(L("mapping.empty")).font(.caption).foregroundColor(.secondary)
            }
            ForEach($mappings) { $mapping in
                HStack(spacing: 8) {
                    KeyPicker(selection: $mapping.from)
                    Image(systemName: "arrow.right").foregroundColor(.secondary)
                    KeyPicker(selection: $mapping.to)
                    Button {
                        mappings.removeAll { $0.id == mapping.id }
                    } label: {
                        Image(systemName: "minus.circle")
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }
}

struct KeyPicker: View {
    @Binding var selection: String

    var body: some View {
        Picker("", selection: $selection) {
            ForEach(keyChoices, id: \.name) { choice in
                Text(choice.label).tag(choice.name)
            }
            // 목록에 없는 키 이름이 설정 파일에 들어 있어도 깨지지 않도록 표시
            if !keyChoices.contains(where: { $0.name == selection }) {
                Text(selection).tag(selection)
            }
        }
        .labelsHidden()
        .frame(width: 190)
    }
}
