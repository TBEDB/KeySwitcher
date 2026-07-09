# KeySwitcher for macOS

**한국어** | [English](README.md)

![macOS](https://img.shields.io/badge/macOS-13.0%2B-black?logo=apple)
![Swift](https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white)
![License](https://img.shields.io/badge/license-MIT-blue)

🍎 **Mac 사용자를 위한 메뉴바 앱** — Mac에서 Windows 원격 데스크톱이나 가상머신을 쓸 때,
창을 클릭하는 것만으로 키보드 배열이 자동 전환된다.

Windows 원격/가상머신 앱(Windows App, VMware Fusion, Parallels Desktop) 창을 클릭하면
**자동으로 command ↔ option이 스왑**되고, 맥 앱으로 돌아오면 원래 Mac 배열로 복원된다.
더 이상 원격 창에 들어갈 때마다 손으로 설정을 바꿀 필요가 없다.

- **100% 네이티브**: 순수 Swift + macOS 내장 API만 사용
- **드라이버 설치 없음**: 커널 확장도, 가상 키보드 드라이버도 필요 없다
- **권한 요구 없음**: 손쉬운 사용·입력 모니터링 권한을 요구하지 않는다
- **언어권 프로파일 내장**: 한국어(한/영 키), 일본어(英数/かな), US 배열을 원클릭 전환
- **다국어 UI**: 시스템 언어에 따라 한국어·日本語·English 자동 적용 (설정에서 변경 가능)

## 이런 분들께 유용합니다

- **원격 데스크톱/VDI로 일하는 Mac 사용자** — 회사 Windows에 Windows App(RDP),
  Citrix, 각종 원격 도구로 접속할 때. 특히 한국어/일본어 Windows의 IME 전환 키 문제 해결
- **Parallels · VMware · UTM으로 가상머신을 쓰는 개발자** — VM 창 안에서는 Windows/Linux
  단축키, 맥에서는 Mac 단축키가 창 클릭만으로 전환
- **CrossOver/Wine으로 Windows 전용 앱을 돌리는 사용자** — 해당 앱의 번들 ID만 추가하면 동일 적용
- **게임 스트리밍(Moonlight, Steam Link 등) 사용자** — 원격 게임 PC의 Alt/Ctrl 위치 그대로
- **Windows 배열 기계식 키보드를 Mac에 쓰는 사용자** — 원격과 무관하게, 장치별 규칙으로
  "이 키보드만 항상 ⌘↔⌥ 스왑"이 가능 (Karabiner 설치 불필요)

## 언어권 프로파일

메뉴바 → **"Windows 프로파일"** 에서 원클릭으로 전환할 수 있다
(설정 GUI의 "키 매핑" 탭 → "언어권 프리셋 불러오기"에서도 동일):

| 프로파일 | 매핑 | 설명 |
|---|---|---|
| 한국어 Windows | `⌘↔⌥` 스왑, `오른쪽 ⌘→오른쪽 ⌥` | 한국어 Windows에서 오른쪽 Alt = **한/영**, 오른쪽 Ctrl = 한자 |
| 日本語 Windows (JIS) | `⌘↔⌥` 스왑, `英数→無変換`, `かな→変換` | Mac JIS 키보드의 英数/かな로 Windows MS-IME 전환. Windows 11 IME 설정에서 無変換/変換에 IME 끄기/켜기를 할당하면 Mac과 같은 감각 |
| 표준 (US/글로벌) | `⌘↔⌥` 스왑만 | IME 키가 필요 없는 배열 |

프리셋을 불러온 뒤 개별 매핑을 자유롭게 수정해도 된다 — 프리셋은 시작점일 뿐이다.

## 동작 원리

- `NSWorkspace.didActivateApplicationNotification`으로 맨 앞 앱이 바뀌는 순간(= 창 클릭)을 감지한다. 별도 권한(손쉬운 사용 등)이 필요 없다.
- 키 리매핑은 macOS 내장 `hidutil`(IOHIDFamily의 `UserKeyMapping`)로 시스템 레벨에서 적용한다.
  Karabiner의 Simple Modifications와 같은 계층이라 모든 앱·모든 입력에 즉시 반영된다.
- 전역 매핑을 먼저 적용한 뒤, 장치별(VendorID/ProductID) 매핑으로 덮어쓴다.

## 빌드 & 실행

```bash
./build.sh
open build/KeySwitcher.app
```

메뉴바에 🍎(Mac 모드) / 田(Windows 모드) 아이콘이 표시된다.

### 로그인 시 자동 실행

시스템 설정 → 일반 → 로그인 항목에 `KeySwitcher.app`을 추가.

## ⚠️ Karabiner-Elements와 같이 쓰면 안 됨

Karabiner는 키보드 장치를 독점(grab)해서 원시 입력을 직접 읽기 때문에,
Karabiner가 장치를 잡고 있는 동안에는 `hidutil` 리매핑이 적용되지 않거나 이중 적용될 수 있다.
이 앱을 쓸 때는 다음 중 하나를 할 것:

- Karabiner-Elements 설정 → **Devices에서 모든 장치의 "Modify events" 체크 해제**, 또는
- Karabiner-Elements 제거

## 설정

**메뉴바 → "설정…"** 에서 GUI로 모든 항목을 편집할 수 있다 (재빌드 불필요):

- **대상 앱**: Windows 모드로 전환할 앱 목록. 실행 중인 앱 목록에서 고르거나,
  /Applications에서 앱 파일을 선택하거나, 번들 ID를 직접 입력.
  기본값: Windows App, VMware Fusion, Parallels Desktop
- **키 매핑**: Windows 모드에서 모든 키보드에 적용할 from → to 매핑 (드롭다운으로 키 선택)
- **장치별 규칙**: 특정 키보드(VID/PID)에만 적용할 Mac/Windows 모드 매핑.
  "연결된 키보드에서 추가"를 누르면 현재 연결된 키보드가 자동으로 잡힌다.
- **일반**: UI 언어(시스템 따름/한국어/日本語/English)와 메뉴바 아이콘(SF Symbol 이름 또는 이모지)

"저장 및 적용"을 누르면 즉시 반영된다.

설정은 `~/Library/Application Support/KeySwitcher/config.json`에 저장되며,
파일을 직접 수정한 뒤 메뉴바 → "설정 다시 읽기"로 반영할 수도 있다.

### 기본 지원 앱 (번들 ID)

| 앱 | 번들 ID |
|---|---|
| Windows App (구 Microsoft Remote Desktop) | `com.microsoft.rdc.macos` |
| VMware Fusion | `com.vmware.fusion` |
| Parallels Desktop | `com.parallels.desktop.console` |

다른 원격/가상머신 앱을 추가하려면 설정 GUI의 "대상 앱" 탭에서 실행 중인 앱을 고르거나,
아래 명령으로 번들 ID를 확인해 직접 입력한다:

```bash
mdls -name kMDItemCFBundleIdentifier "/Applications/앱이름.app"
```

### 다른 Mac에서 쓰기

`build/KeySwitcher.app`을 그대로 복사하면 된다. 임시 서명(ad-hoc)이라 처음 실행할 때
Gatekeeper에 막히면 우클릭 → 열기로 통과시킨다. 설정 파일은 Mac마다 따로 생성되므로
장치별 규칙(VID/PID)은 그쪽 Mac에서 "연결된 키보드에서 추가"로 다시 잡아주는 게 좋다.

### 설정 파일 형식

```jsonc
{
  "language": "ko",                  // UI 언어 ("ko"/"ja"/"en", 없으면 시스템 언어)
  "macIcon": "🍎",                   // 메뉴바 아이콘 — SF Symbol 이름 또는 이모지/텍스트
  "windowsIcon": "square.grid.2x2.fill",
  "pausedIcon": "⏸",
  "windowsApps": [ ... ],            // 이 번들 ID가 맨 앞에 오면 Windows 모드
  "windowsGlobalMappings": [ ... ],  // Windows 모드에서 모든 키보드에 적용
  "deviceRules": [                   // 장치별 매핑 (전역 매핑을 덮어씀)
    {
      "vendorID": 1234, "productID": 5678,
      "macMappings": [ ... ],        // Mac 모드에서 이 장치에 적용
      "windowsMappings": [ ... ]     // Windows 모드에서 이 장치에 적용
    }
  ]
}
```

- 아이콘: SF Symbol 이름을 쓰면 메뉴바 시스템 아이콘과 같은 단색 스타일로 표시된다.
  Windows 모드 후보: `square.grid.2x2.fill`(윈도우 로고 모양, 기본값), `pc`, `desktopcomputer`,
  `display`, `macwindow`. Mac 모드 후보: `applelogo`(단색 사과), 또는 그냥 이모지(🍎, 💻, 🖥️ 등).
  전체 심볼 목록은 Apple의 "SF Symbols" 앱에서 볼 수 있다.
- 앱의 번들 ID 확인: `mdls -name kMDItemCFBundleIdentifier /Applications/앱이름.app`
- 연결된 키보드의 VendorID/ProductID 확인: `hidutil list`
- 사용 가능한 키 이름: `left_command`, `left_option`, `left_control`, `left_shift`,
  `right_command`, `right_option`, `right_control`, `right_shift`, `caps_lock`, `escape`,
  `tab`, `grave_accent_and_tilde`, `insert`, `home`, `end`, `page_up`, `page_down`,
  `delete_forward`, `lang1`(한/영·かな), `lang2`(英数), `international2`(カタカナ/ひらがな),
  `international4`(変換), `international5`(無変換) — 추가가 필요하면 `Sources/main.swift`의
  `hidUsages` 테이블에 HID usage 코드를 넣으면 된다.

기본값은 Windows 모드에서의 전역 스왑(`L⌘↔L⌥`, `R⌘→R⌥`)만 포함하며 장치별 규칙은
비어 있다. 특정 키보드에만 다른 매핑이 필요하면 설정 GUI의 "장치별 규칙" 탭에서 추가할 것.

## 리매핑이 남았을 때 수동 초기화

앱이 정상 종료되면 자동으로 해제되지만(시그널 핸들러 포함), 강제 종료(kill -9)나 크래시 시
시스템에 리매핑이 남을 수 있다. 그 경우:

```bash
# 전역 매핑 해제
hidutil property --set '{"UserKeyMapping":[]}'
# 장치별 규칙을 쓰고 있었다면 해당 장치도 해제 (VID/PID는 본인 설정값)
hidutil property --matching '{"VendorID":<VID>,"ProductID":<PID>}' --set '{"UserKeyMapping":[]}'
```

(재부팅해도 사라진다.)

## 보안 · 프라이버시

- **키 입력을 읽지 않는다.** 이벤트 탭이나 입력 모니터링 API를 사용하지 않으며,
  손쉬운 사용(Accessibility) 권한도 요구하지 않는다. 하는 일은 macOS 내장 `hidutil`에
  키 치환 테이블을 설정하는 것뿐이고, 치환은 OS가 수행한다.
- **네트워크 통신이 없다.** 어떤 데이터도 외부로 전송하지 않는다.
- 관리자 권한이 필요 없고, 설정은 `~/Library/Application Support/KeySwitcher/`에만 저장된다.

## 한계 및 향후 과제

- Chrome Remote Desktop처럼 브라우저 안에서 도는 원격은 브라우저 앱 전체와 구분할 수 없다.
  (탭/창 제목까지 보려면 손쉬운 사용 권한 + Accessibility API가 필요 — 향후 과제)
- `hidutil` 리매핑은 단순 1:1 키 치환만 가능하다. 조합키 조건부 매핑 같은 복잡한 규칙이
  필요하면 CGEventTap 방식(입력 모니터링 권한 필요)으로 확장해야 한다.

## 감사의 말

이 프로젝트는 [Karabiner-Elements](https://github.com/pqrs-org/Karabiner-Elements)의
앱 조건부 키 리매핑(`frontmost_application_if`) 기능에서 영감을 받았습니다.
훌륭한 도구를 퍼블릭 도메인으로 공개해 준 pqrs-org에 감사드립니다.
