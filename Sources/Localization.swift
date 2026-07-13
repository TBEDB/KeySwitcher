import Foundation

// MARK: - 다국어 지원 (ko / ja / en)

/// 설정에서 언어를 고르면 여기 저장된다. nil이면 시스템 언어를 따른다.
var appLanguageOverride: String?

var currentLanguage: String {
    if let override = appLanguageOverride { return override }
    let preferred = Locale.preferredLanguages.first ?? "en"
    if preferred.hasPrefix("ko") { return "ko" }
    if preferred.hasPrefix("ja") { return "ja" }
    return "en"
}

struct LString {
    let ko: String
    let ja: String
    let en: String
}

func L(_ key: String) -> String {
    guard let s = strings[key] else { return key }
    switch currentLanguage {
    case "ko": return s.ko
    case "ja": return s.ja
    default: return s.en
    }
}

let strings: [String: LString] = [
    // 메뉴바
    "menu.mode": LString(
        ko: "모드: %@", ja: "モード: %@", en: "Mode: %@"),
    "menu.mode.disabled": LString(
        ko: "모드: 사용 안 함", ja: "モード: 無効", en: "Mode: Off"),
    "menu.autoswitch": LString(
        ko: "자동 전환 사용", ja: "自動切り替えを使用", en: "Auto-switch"),
    "menu.profile": LString(
        ko: "Windows 프로파일", ja: "Windowsプロファイル", en: "Windows Profile"),
    "menu.settings": LString(
        ko: "설정…", ja: "設定…", en: "Settings…"),
    "menu.openconfig": LString(
        ko: "설정 파일 열기", ja: "設定ファイルを開く", en: "Open Config File"),
    "menu.reload": LString(
        ko: "설정 다시 읽기", ja: "設定を再読み込み", en: "Reload Config"),
    "menu.reset": LString(
        ko: "모든 리매핑 초기화", ja: "すべてのリマップを解除", en: "Reset All Remappings"),
    "menu.quit": LString(
        ko: "종료", ja: "終了", en: "Quit"),

    // 프리셋
    "preset.korean.name": LString(
        ko: "한국어 Windows", ja: "韓国語 Windows", en: "Korean Windows"),
    "preset.korean.summary": LString(
        ko: "⌘↔⌥ 스왑, 오른쪽 ⌘ = 한/영",
        ja: "⌘↔⌥入れ替え、右⌘ = 한/영",
        en: "Swap ⌘↔⌥, right ⌘ = Hangul/English"),
    "preset.japanese.name": LString(
        ko: "일본어 Windows (JIS)", ja: "日本語 Windows (JIS)", en: "Japanese Windows (JIS)"),
    "preset.japanese.summary": LString(
        ko: "⌘↔⌥ 스왑, 英数→無変換, かな→変換",
        ja: "⌘↔⌥入れ替え、英数→無変換、かな→変換",
        en: "Swap ⌘↔⌥, Eisu→Muhenkan, Kana→Henkan"),
    "preset.us.name": LString(
        ko: "표준 (US/글로벌)", ja: "標準 (US/グローバル)", en: "Standard (US/Global)"),
    "preset.us.summary": LString(
        ko: "⌘↔⌥ 스왑만", ja: "⌘↔⌥入れ替えのみ", en: "Swap ⌘↔⌥ only"),

    // 설정 창 공통
    "settings.title": LString(
        ko: "KeySwitcher 설정", ja: "KeySwitcher 設定", en: "KeySwitcher Settings"),
    "settings.tab.apps": LString(
        ko: "대상 앱", ja: "対象アプリ", en: "Target Apps"),
    "settings.tab.mappings": LString(
        ko: "키 매핑", ja: "キーマッピング", en: "Key Mappings"),
    "settings.tab.devices": LString(
        ko: "장치별 규칙", ja: "デバイス別ルール", en: "Device Rules"),
    "settings.tab.general": LString(
        ko: "일반", ja: "一般", en: "General"),
    "settings.save": LString(
        ko: "저장 및 적용", ja: "保存して適用", en: "Save & Apply"),
    "settings.saved": LString(
        ko: "저장됨 ✓", ja: "保存済み ✓", en: "Saved ✓"),

    // 대상 앱 탭
    "apps.header": LString(
        ko: "아래 앱이 맨 앞에 오면 Windows 모드로 전환됩니다.",
        ja: "以下のアプリが最前面になるとWindowsモードに切り替わります。",
        en: "Switches to Windows mode when one of these apps comes to the front."),
    "apps.addRunning": LString(
        ko: "실행 중인 앱에서 추가", ja: "実行中のアプリから追加", en: "Add from Running Apps"),
    "apps.pickFile": LString(
        ko: "앱 파일에서 선택…", ja: "アプリを選択…", en: "Choose App…"),
    "apps.manualPlaceholder": LString(
        ko: "번들 ID 직접 입력 (예: com.example.app)",
        ja: "バンドルIDを直接入力 (例: com.example.app)",
        en: "Enter bundle ID (e.g. com.example.app)"),
    "apps.add": LString(
        ko: "추가", ja: "追加", en: "Add"),

    // 키 매핑 탭
    "mappings.header": LString(
        ko: "Windows 모드일 때 모든 키보드에 적용되는 매핑입니다. 장치별 규칙이 있는 키보드는 그 규칙이 우선합니다.",
        ja: "Windowsモードのときにすべてのキーボードへ適用されるマッピングです。デバイス別ルールがあるキーボードではそちらが優先されます。",
        en: "Mappings applied to all keyboards in Windows mode. Keyboards with device rules use those instead."),
    "mappings.loadPreset": LString(
        ko: "언어권 프리셋 불러오기", ja: "言語プリセットを読み込む", en: "Load Language Preset"),
    "mappings.presetHint": LString(
        ko: "현재 매핑을 선택한 프리셋으로 교체합니다",
        ja: "現在のマッピングを選択したプリセットに置き換えます",
        en: "Replaces current mappings with the selected preset"),
    "mappings.title": LString(
        ko: "Windows 모드 매핑", ja: "Windowsモードのマッピング", en: "Windows-mode Mappings"),
    "mappings.footer": LString(
        ko: "이 목록을 비워두면 전역 적용 없이, 장치별 규칙에 등록된 키보드에만 매핑이 적용됩니다. 내장 키보드는 그대로 두고 외장 키보드만 바꾸고 싶을 때 유용합니다.",
        ja: "このリストを空にするとグローバル適用は行われず、デバイス別ルールに登録したキーボードにのみ適用されます。内蔵キーボードはそのままで外付けキーボードだけ変えたい場合に便利です。",
        en: "Leave this list empty to skip global remapping — only keyboards with device rules are remapped. Useful for keeping the built-in keyboard untouched while remapping external ones."),
    "preset.short": LString(
        ko: "프리셋…", ja: "プリセット…", en: "Presets…"),
    "mapping.empty": LString(
        ko: "매핑 없음", ja: "マッピングなし", en: "No mappings"),

    // 장치별 규칙 탭
    "devices.header": LString(
        ko: "특정 키보드에만 적용할 매핑입니다. 해당 장치에서는 전역 매핑 대신 이 규칙이 적용됩니다.",
        ja: "特定のキーボードにのみ適用するマッピングです。該当デバイスではグローバルマッピングの代わりにこのルールが適用されます。",
        en: "Mappings for specific keyboards. On those devices these rules replace the global mappings."),
    "devices.addConnected": LString(
        ko: "연결된 키보드에서 추가", ja: "接続中のキーボードから追加", en: "Add from Connected Keyboards"),
    "devices.noKeyboards": LString(
        ko: "키보드를 찾지 못했습니다", ja: "キーボードが見つかりません", en: "No keyboards found"),
    "devices.addEmpty": LString(
        ko: "빈 규칙 추가", ja: "空のルールを追加", en: "Add Empty Rule"),
    "devices.refresh": LString(
        ko: "장치 목록 새로고침", ja: "デバイス一覧を更新", en: "Refresh Devices"),
    "devices.newDevice": LString(
        ko: "새 장치", ja: "新しいデバイス", en: "New Device"),
    "devices.unnamed": LString(
        ko: "이름 없는 장치", ja: "名称不明のデバイス", en: "Unnamed Device"),
    "device.nameField": LString(
        ko: "장치 이름", ja: "デバイス名", en: "Device name"),
    "device.macTitle": LString(
        ko: "Mac 모드 매핑", ja: "Macモードのマッピング", en: "Mac-mode Mappings"),

    // 키 이름
    "key.left": LString(ko: "왼쪽", ja: "左", en: "Left"),
    "key.right": LString(ko: "오른쪽", ja: "右", en: "Right"),

    // 일반 탭
    "general.language": LString(
        ko: "언어", ja: "言語", en: "Language"),
    "general.langSystem": LString(
        ko: "시스템 설정 따름", ja: "システム設定に従う", en: "Follow System"),
    "icons.mac": LString(
        ko: "Mac 모드 아이콘", ja: "Macモードのアイコン", en: "Mac Mode Icon"),
    "icons.windows": LString(
        ko: "Windows 모드 아이콘", ja: "Windowsモードのアイコン", en: "Windows Mode Icon"),
    "icons.paused": LString(
        ko: "일시정지 아이콘", ja: "一時停止のアイコン", en: "Paused Icon"),
    "icons.hint": LString(
        ko: "SF Symbol 이름(예: pc, desktopcomputer, display, macwindow, applelogo)을 입력하면 메뉴바 시스템 아이콘과 같은 단색 스타일로, 이모지·텍스트는 그대로 표시됩니다.",
        ja: "SF Symbol名（例: pc, desktopcomputer, display, macwindow, applelogo）を入力するとメニューバーのシステムアイコンと同じモノクロスタイルで表示され、絵文字・テキストはそのまま表示されます。",
        en: "Enter an SF Symbol name (e.g. pc, desktopcomputer, display, macwindow, applelogo) for a monochrome system-style icon; emoji and text are shown as-is."),
]
