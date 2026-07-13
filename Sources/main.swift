import AppKit
import Foundation
import SwiftUI
import IOKit.hid

// MARK: - HID Usage Table (Keyboard/Keypad page 0x07)
// hidutil의 Src/Dst 값은 (0x7 << 32) | usage 형식.

let hidUsages: [String: UInt64] = [
    "left_control": 0xE0, "left_shift": 0xE1, "left_option": 0xE2, "left_command": 0xE3,
    "right_control": 0xE4, "right_shift": 0xE5, "right_option": 0xE6, "right_command": 0xE7,
    "caps_lock": 0x39, "escape": 0x29, "tab": 0x2B, "grave_accent_and_tilde": 0x35,
    "insert": 0x49, "home": 0x4A, "page_up": 0x4B,
    "delete_forward": 0x4C, "end": 0x4D, "page_down": 0x4E,
    "lang1": 0x90, "lang2": 0x91,
    "international2": 0x88, "international4": 0x8A, "international5": 0x8B,
]

func hidValue(_ name: String) -> UInt64? {
    hidUsages[name].map { 0x7_0000_0000 | $0 }
}

// MARK: - 설정

struct Mapping: Codable, Identifiable {
    var id = UUID()
    var from: String
    var to: String

    enum CodingKeys: String, CodingKey { case from, to }
}

extension Mapping: Equatable {
    static func == (lhs: Mapping, rhs: Mapping) -> Bool {
        lhs.from == rhs.from && lhs.to == rhs.to
    }
}

struct DeviceRule: Codable, Identifiable {
    var id = UUID()
    var name: String?
    var vendorID: Int
    var productID: Int
    var macMappings: [Mapping]
    var windowsMappings: [Mapping]

    enum CodingKeys: String, CodingKey {
        case name, vendorID, productID, macMappings, windowsMappings
    }
}

struct Config: Codable {
    var windowsApps: [String]
    var windowsGlobalMappings: [Mapping]
    var deviceRules: [DeviceRule]
    // 메뉴바 아이콘: SF Symbol 이름(예: "pc", "desktopcomputer")이면 심볼로,
    // 아니면 그대로 텍스트/이모지로 표시된다.
    var macIcon: String?
    var windowsIcon: String?
    var pausedIcon: String?
    // UI 언어: "ko" / "ja" / "en", nil이면 시스템 언어를 따른다.
    var language: String?
}

let defaultConfigJSON = """
{
  "macIcon": "🍎",
  "windowsIcon": "square.grid.2x2.fill",
  "pausedIcon": "⏸",
  "windowsApps": [
    "com.microsoft.rdc.macos",
    "com.vmware.fusion",
    "com.parallels.desktop.console"
  ],
  "windowsGlobalMappings": [
    { "from": "left_command", "to": "left_option" },
    { "from": "left_option", "to": "left_command" },
    { "from": "right_command", "to": "right_option" }
  ],
  "deviceRules": []
}
"""

// MARK: - Windows 모드 프리셋 (언어권별 프로파일)

struct Preset {
    let id: String
    let mappings: [Mapping]

    // 이름·설명은 현재 UI 언어로 표시된다.
    var name: String { L("preset.\(id).name") }
    var summary: String { L("preset.\(id).summary") }
}

let presets: [Preset] = [
    Preset(
        id: "korean",
        mappings: [
            Mapping(from: "left_command", to: "left_option"),
            Mapping(from: "left_option", to: "left_command"),
            Mapping(from: "right_command", to: "right_option"),
        ]),
    Preset(
        id: "japanese",
        mappings: [
            Mapping(from: "left_command", to: "left_option"),
            Mapping(from: "left_option", to: "left_command"),
            Mapping(from: "right_command", to: "right_option"),
            Mapping(from: "lang2", to: "international5"),
            Mapping(from: "lang1", to: "international4"),
        ]),
    Preset(
        id: "us",
        mappings: [
            Mapping(from: "left_command", to: "left_option"),
            Mapping(from: "left_option", to: "left_command"),
        ]),
]

// MARK: - hidutil 실행

@discardableResult
func runHidutil(matching: String?, mappings: [Mapping]) -> Bool {
    var entries: [String] = []
    for m in mappings {
        guard let src = hidValue(m.from), let dst = hidValue(m.to) else {
            NSLog("KeySwitcher: 알 수 없는 키 이름: %@ -> %@", m.from, m.to)
            continue
        }
        entries.append("{\"HIDKeyboardModifierMappingSrc\":\(src),\"HIDKeyboardModifierMappingDst\":\(dst)}")
    }
    let payload = "{\"UserKeyMapping\":[\(entries.joined(separator: ","))]}"

    var args = ["property"]
    if let matching = matching {
        args += ["--matching", matching]
    }
    args += ["--set", payload]

    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
    process.arguments = args
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice
    do {
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus == 0
    } catch {
        NSLog("KeySwitcher: hidutil 실행 실패: %@", "\(error)")
        return false
    }
}

enum Mode: String {
    case mac = "Mac"
    case windows = "Windows"
}

/// 전역 매핑을 먼저 깔고(모든 장치 덮어씀), 그 다음 장치별 매핑으로 override한다.
func apply(mode: Mode, config: Config) {
    runHidutil(matching: nil, mappings: mode == .windows ? config.windowsGlobalMappings : [])
    for rule in config.deviceRules {
        let mappings = mode == .windows ? rule.windowsMappings : rule.macMappings
        runHidutil(matching: "{\"VendorID\":\(rule.vendorID),\"ProductID\":\(rule.productID)}",
                   mappings: mappings)
    }
}

/// 앱이 만든 모든 시스템 리매핑을 제거 (종료 시 반드시 호출)
func clearAllMappings(config: Config) {
    runHidutil(matching: nil, mappings: [])
    for rule in config.deviceRules {
        runHidutil(matching: "{\"VendorID\":\(rule.vendorID),\"ProductID\":\(rule.productID)}",
                   mappings: [])
    }
}

// MARK: - 앱 본체

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var modeMenuItem: NSMenuItem!
    var enabledMenuItem: NSMenuItem!
    var profileMenu: NSMenu!

    var config: Config = {
        try! JSONDecoder().decode(Config.self, from: defaultConfigJSON.data(using: .utf8)!)
    }()
    var enabled = true
    var currentMode: Mode = .mac
    var signalSources: [DispatchSourceSignal] = []

    var configURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("KeySwitcher", isDirectory: true)
        return dir.appendingPathComponent("config.json")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        loadOrCreateConfig()
        setupStatusItem()
        installSignalHandlers()
        startKeyboardWatcher()

        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(appActivated(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
        syncToFrontmost(force: true)
    }

    // MARK: 키보드 연결 감지

    // hidutil의 장치별(--matching) 매핑은 이미 연결된 장치에만 적용되므로,
    // 키보드가 새로 연결되면 현재 모드의 매핑을 다시 적용해 준다.
    var hidWatcher: IOHIDManager?
    var reapplyWork: DispatchWorkItem?

    func startKeyboardWatcher() {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching = [
            kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
            kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard,
        ] as CFDictionary
        IOHIDManagerSetDeviceMatching(manager, matching)

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(manager, { context, _, _, _ in
            guard let context else { return }
            let delegate = Unmanaged<AppDelegate>.fromOpaque(context).takeUnretainedValue()
            delegate.scheduleReapply()
        }, context)
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        hidWatcher = manager
    }

    /// 연결 이벤트가 몰릴 수 있으므로(초기 열거·동글 재연결) 0.8초 디바운스 후 한 번만 재적용
    func scheduleReapply() {
        reapplyWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.enabled else { return }
            apply(mode: self.currentMode, config: self.config)
        }
        reapplyWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: work)
    }

    func applicationWillTerminate(_ notification: Notification) {
        clearAllMappings(config: config)
    }

    // MARK: 설정 파일

    func loadOrCreateConfig() {
        let fm = FileManager.default
        let dir = configURL.deletingLastPathComponent()
        if !fm.fileExists(atPath: configURL.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            try? defaultConfigJSON.write(to: configURL, atomically: true, encoding: .utf8)
        }
        do {
            let data = try Data(contentsOf: configURL)
            config = try JSONDecoder().decode(Config.self, from: data)
        } catch {
            NSLog("KeySwitcher: 설정 파일을 읽지 못해 기본값을 사용합니다: %@", "\(error)")
        }
        appLanguageOverride = config.language
    }

    // MARK: 메뉴바

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        rebuildMenu()
    }

    /// 메뉴를 현재 UI 언어로 (다시) 만든다. 언어 변경 시에도 호출된다.
    func rebuildMenu() {
        let menu = NSMenu()

        modeMenuItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        modeMenuItem.isEnabled = false
        menu.addItem(modeMenuItem)
        menu.addItem(.separator())

        enabledMenuItem = NSMenuItem(title: L("menu.autoswitch"), action: #selector(toggleEnabled), keyEquivalent: "")
        enabledMenuItem.target = self
        enabledMenuItem.state = enabled ? .on : .off
        menu.addItem(enabledMenuItem)

        profileMenu = NSMenu()
        for preset in presets {
            let item = NSMenuItem(title: "\(preset.name) — \(preset.summary)",
                                  action: #selector(selectPreset(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = preset.id
            profileMenu.addItem(item)
        }
        let profileItem = NSMenuItem(title: L("menu.profile"), action: nil, keyEquivalent: "")
        menu.addItem(profileItem)
        menu.setSubmenu(profileMenu, for: profileItem)

        let settings = NSMenuItem(title: L("menu.settings"), action: #selector(openSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)

        let openConfig = NSMenuItem(title: L("menu.openconfig"), action: #selector(openConfigFile), keyEquivalent: "")
        openConfig.target = self
        menu.addItem(openConfig)

        let reload = NSMenuItem(title: L("menu.reload"), action: #selector(reloadConfig), keyEquivalent: "")
        reload.target = self
        menu.addItem(reload)

        let reset = NSMenuItem(title: L("menu.reset"), action: #selector(resetMappings), keyEquivalent: "")
        reset.target = self
        menu.addItem(reset)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: L("menu.quit"), action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
        updateUI()
    }

    /// SF Symbol 이름이면 단색 템플릿 이미지로, 아니면 텍스트/이모지 그대로 표시한다.
    func setIcon(_ name: String) {
        if let image = NSImage(systemSymbolName: name, accessibilityDescription: "KeySwitcher") {
            image.isTemplate = true
            statusItem.button?.image = image
            statusItem.button?.title = ""
        } else {
            statusItem.button?.image = nil
            statusItem.button?.title = name
        }
    }

    func updateUI() {
        if !enabled {
            setIcon(config.pausedIcon ?? "⏸")
            modeMenuItem.title = L("menu.mode.disabled")
        } else {
            setIcon(currentMode == .windows ? (config.windowsIcon ?? "square.grid.2x2.fill")
                                            : (config.macIcon ?? "🍎"))
            modeMenuItem.title = String(format: L("menu.mode"), currentMode.rawValue)
        }
        enabledMenuItem.state = enabled ? .on : .off
        for item in profileMenu.items {
            guard let id = item.representedObject as? String,
                  let preset = presets.first(where: { $0.id == id }) else { continue }
            item.state = config.windowsGlobalMappings == preset.mappings ? .on : .off
        }
    }

    // MARK: 모드 전환

    @objc func appActivated(_ note: Notification) {
        guard enabled,
              let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              let bundleID = app.bundleIdentifier,
              bundleID != Bundle.main.bundleIdentifier
        else { return }
        switchMode(to: config.windowsApps.contains(bundleID) ? .windows : .mac)
    }

    func syncToFrontmost(force: Bool = false) {
        let bundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? ""
        switchMode(to: config.windowsApps.contains(bundleID) ? .windows : .mac, force: force)
    }

    func switchMode(to mode: Mode, force: Bool = false) {
        guard force || mode != currentMode else { return }
        currentMode = mode
        apply(mode: mode, config: config)
        updateUI()
        NSLog("KeySwitcher: %@ 모드로 전환", mode.rawValue)
    }

    // MARK: 설정 창 (GUI)

    var settingsWindow: NSWindow?

    @objc func openSettings() {
        // 열 때마다 현재 설정으로 새 화면을 구성한다 (저장 전까지는 draft로만 존재).
        let view = SettingsView(initial: config) { [weak self] newConfig in
            self?.applyNewConfig(newConfig)
        }
        let hosting = NSHostingController(rootView: view)
        if let window = settingsWindow {
            window.contentViewController = hosting
        } else {
            let window = NSWindow(contentViewController: hosting)
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 660, height: 580))
            window.center()
            settingsWindow = window
        }
        settingsWindow?.title = L("settings.title")
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    /// 설정 창에서 "저장 및 적용"을 눌렀을 때: 파일 저장 + 이전 매핑 정리 + 재적용
    func applyNewConfig(_ newConfig: Config) {
        let oldConfig = config
        config = newConfig
        appLanguageOverride = config.language
        saveConfigToDisk()
        clearAllMappings(config: oldConfig)
        if enabled {
            syncToFrontmost(force: true)
        }
        rebuildMenu()
        // 언어가 바뀌었으면 열려 있는 설정 창도 새 언어로 다시 그린다.
        if oldConfig.language != config.language,
           let window = settingsWindow, window.isVisible {
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                window.title = L("settings.title")
                window.contentViewController = NSHostingController(
                    rootView: SettingsView(initial: self.config) { [weak self] cfg in
                        self?.applyNewConfig(cfg)
                    })
            }
        }
    }

    func saveConfigToDisk() {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        do {
            try FileManager.default.createDirectory(
                at: configURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try encoder.encode(config).write(to: configURL)
        } catch {
            NSLog("KeySwitcher: 설정 저장 실패: %@", "\(error)")
        }
    }

    // MARK: 메뉴 액션

    @objc func selectPreset(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String,
              let preset = presets.first(where: { $0.id == id }) else { return }
        var newConfig = config
        newConfig.windowsGlobalMappings = preset.mappings
        applyNewConfig(newConfig)
    }

    @objc func toggleEnabled() {
        enabled.toggle()
        if enabled {
            syncToFrontmost(force: true)
        } else {
            clearAllMappings(config: config)
            updateUI()
        }
    }

    @objc func openConfigFile() {
        loadOrCreateConfig()
        NSWorkspace.shared.open(configURL)
    }

    @objc func reloadConfig() {
        loadOrCreateConfig()
        if enabled { syncToFrontmost(force: true) }
        rebuildMenu()
    }

    @objc func resetMappings() {
        clearAllMappings(config: config)
        enabled = false
        updateUI()
    }

    @objc func quit() {
        NSApp.terminate(nil)
    }

    // MARK: 종료 시 정리 (kill 당해도 리매핑이 남지 않도록)

    func installSignalHandlers() {
        for sig in [SIGINT, SIGTERM] {
            signal(sig, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            source.setEventHandler { [weak self] in
                if let self { clearAllMappings(config: self.config) }
                exit(0)
            }
            source.resume()
            signalSources.append(source)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
