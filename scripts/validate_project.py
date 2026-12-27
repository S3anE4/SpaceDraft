"""
Windows 本機專案完整性靜態驗證工具。
在沒有 macOS / Xcode 的環境下，預先捕捉會導致 GitHub Actions macOS 編譯或 App Store 審核失敗的常見問題。
"""
import json
import plistlib
import re
import struct
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ERRORS: list[str] = []
WARNINGS: list[str] = []


def check_swift_files() -> int:
    swift_files = sorted(ROOT.glob("SpaceDraft/**/*.swift")) + sorted(ROOT.glob("SpaceDraftTests/**/*.swift"))
    if not swift_files:
        ERRORS.append("找不到任何 .swift 原始碼檔案")
        return 0

    for path in swift_files:
        rel = path.relative_to(ROOT)
        try:
            text = path.read_text(encoding="utf-8")
        except UnicodeDecodeError as exc:
            ERRORS.append(f"{rel}: 非 UTF-8 編碼 ({exc})")
            continue

        # 檢查基本括號平衡（忽略字串與單行/多行註解）
        cleaned = strip_swift_comments_and_strings(text)
        stack: list[str] = []
        pairs = {")": "(", "]": "[", "}": "{"}
        for ch in cleaned:
            if ch in "([{":
                stack.append(ch)
            elif ch in ")]}":
                if not stack or stack[-1] != pairs[ch]:
                    ERRORS.append(f"{rel}: 括號配對錯誤，多出 '{ch}'")
                    break
                stack.pop()
        else:
            if stack:
                ERRORS.append(f"{rel}: 括號未閉合，殘留 {stack[-3:]}")

        # 檢查常見 RoomCaptureViewDelegate 踩雷：若實作 RoomCaptureViewDelegate 必須包含 @objc 與 init?(coder:)
        if "RoomCaptureViewDelegate" in text:
            if "@objc(" not in text:
                ERRORS.append(f"{rel}: 實作 RoomCaptureViewDelegate 缺少 @objc(ClassName) 標記")
            if "init?(coder" not in text:
                ERRORS.append(f"{rel}: 實作 RoomCaptureViewDelegate 缺少 NSCoding 要求的 required init?(coder:)")

        # 檢查不存在的 SF Symbol
        if '"lidar.sensor"' in text:
            ERRORS.append(f"{rel}: 使用了不存在的 SF Symbol 'lidar.sensor'")

    return len(swift_files)


def strip_swift_comments_and_strings(src: str) -> str:
    out: list[str] = []
    i = 0
    n = len(src)
    in_line_comment = False
    block_comment_depth = 0
    in_string = False

    while i < n:
        ch = src[i]
        nxt = src[i + 1] if i + 1 < n else ""

        if in_line_comment:
            if ch == "\n":
                in_line_comment = False
                out.append(ch)
            i += 1
            continue

        if block_comment_depth > 0:
            if ch == "/" and nxt == "*":
                block_comment_depth += 1
                i += 2
            elif ch == "*" and nxt == "/":
                block_comment_depth -= 1
                i += 2
            else:
                i += 1
            continue

        if in_string:
            if ch == "\\":
                i += 2
                continue
            if ch == '"':
                in_string = False
            i += 1
            continue

        if ch == "/" and nxt == "/":
            in_line_comment = True
            i += 2
            continue
        if ch == "/" and nxt == "*":
            block_comment_depth = 1
            i += 2
            continue
        if ch == '"':
            in_string = True
            i += 1
            continue

        out.append(ch)
        i += 1

    return "".join(out)


def check_info_plist() -> None:
    plist_path = ROOT / "SpaceDraft" / "Resources" / "Info.plist"
    if not plist_path.exists():
        ERRORS.append("缺少 SpaceDraft/Resources/Info.plist")
        return

    try:
        with plist_path.open("rb") as f:
            data = plistlib.load(f)
    except Exception as exc:
        ERRORS.append(f"Info.plist 格式解析失敗: {exc}")
        return

    required_keys = [
        "CFBundleDisplayName",
        "NSCameraUsageDescription",
        "ITSAppUsesNonExemptEncryption",
        "UILaunchScreen",
    ]
    for key in required_keys:
        if key not in data:
            ERRORS.append(f"Info.plist 缺少 App Store 必填欄位: {key}")

    if not str(data.get("NSCameraUsageDescription", "")).strip():
        ERRORS.append("Info.plist 的 NSCameraUsageDescription 不可為空")


def check_assets_and_icon() -> None:
    assets_root = ROOT / "SpaceDraft" / "Resources" / "Assets.xcassets"
    for json_file in assets_root.rglob("*.json"):
        try:
            json.loads(json_file.read_text(encoding="utf-8"))
        except Exception as exc:
            ERRORS.append(f"{json_file.relative_to(ROOT)}: JSON 無效 ({exc})")

    icon_path = assets_root / "AppIcon.appiconset" / "AppIcon.png"
    if not icon_path.exists():
        ERRORS.append("缺少 1024x1024 AppIcon.png")
        return

    raw = icon_path.read_bytes()
    if raw[:8] != b"\x89PNG\r\n\x1a\n":
        ERRORS.append("AppIcon.png 不是合法 PNG 檔")
        return

    width, height, bit_depth, color_type = struct.unpack(">IIBB", raw[16:26])
    if (width, height) != (1024, 1024):
        ERRORS.append(f"AppIcon.png 尺寸為 {width}x{height}，必須為 1024x1024")
    if color_type != 2:
        ERRORS.append(f"AppIcon.png color_type={color_type}（含透明通道或非 RGB），App Store 要求 color_type=2 (RGB)")


def check_project_and_workflows() -> None:
    project_yml = ROOT / "project.yml"
    if not project_yml.exists():
        ERRORS.append("缺少 project.yml (XcodeGen)")
    else:
        txt = project_yml.read_text(encoding="utf-8")
        for token in ["name: SpaceDraft", "SpaceDraftTests:", "IPHONEOS_DEPLOYMENT_TARGET: \"17.0\"", "SWIFT_VERSION:", "NSCameraUsageDescription:"]:
            if token not in txt:
                ERRORS.append(f"project.yml 缺少關鍵設定: {token}")

    for wf_name in ["ios-sideload-ipa.yml", "ios-ci.yml", "ios-release.yml"]:
        wf = ROOT / ".github" / "workflows" / wf_name
        if not wf.exists():
            ERRORS.append(f"缺少 GitHub Actions Workflow: .github/workflows/{wf_name}")


def check_docs() -> None:
    required_docs = [
        "GLOSSARY.md",
        "docs/WINDOWS-DEV-SETUP.md",
        "docs/APP-STORE-RELEASE-GUIDE.md",
        "docs/PRIVACY-POLICY.md",
    ]
    for rel in required_docs:
        if not (ROOT / rel).exists():
            WARNINGS.append(f"尚未建立文件: {rel}")


def main() -> int:
    swift_count = check_swift_files()
    check_info_plist()
    check_assets_and_icon()
    check_project_and_workflows()
    check_docs()

    print(f"=== SpaceDraft 專案靜態驗證完成（已檢查 {swift_count} 個 Swift 檔案）===")
    for w in WARNINGS:
        print(f"[WARN]  {w}")
    for e in ERRORS:
        print(f"[ERROR] {e}")

    if ERRORS:
        print(f"驗證失敗：共發現 {len(ERRORS)} 個錯誤。")
        return 1

    print("驗證通過：0 個錯誤！")
    return 0


if __name__ == "__main__":
    sys.exit(main())
