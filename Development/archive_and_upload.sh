#!/usr/bin/env bash
# Запускать НА MAC: bash Development/archive_and_upload.sh
# Собирает Release-архив (DictionaryApp + виджет) и загружает его в App Store Connect (TestFlight / отправка на проверку делается уже в браузере).
# Нужен вход в Apple ID в Xcode (Settings → Accounts) и сетевой доступ.
set -euo pipefail
cd "$(dirname "$0")/.."
# xcodebuild живёт в Xcode.app, а не в Command Line Tools
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
[ -x "$DEVELOPER_DIR/usr/bin/xcodebuild" ] || { echo "STOP: не найден Xcode в $DEVELOPER_DIR"; exit 1; }
VERSION=$(grep -m1 'MARKETING_VERSION' DictionaryApp.xcodeproj/project.pbxproj | sed 's/[^0-9.]//g')
BUILD=$(grep -m1 'CURRENT_PROJECT_VERSION' DictionaryApp.xcodeproj/project.pbxproj | sed 's/[^0-9]//g')
echo "Версия $VERSION (сборка $BUILD), ветка $(git branch --show-current)"
[ "$VERSION" = "1.4.1" ] || { echo "STOP: ожидалась версия 1.4.1"; exit 1; }
[ -z "$(git status --porcelain --untracked-files=no)" ] || { echo "STOP: есть незакоммиченные изменения"; git status --short; exit 1; }
ARCHIVE="$HOME/Desktop/Wen-$VERSION-$BUILD.xcarchive"
OPTIONS="$(mktemp -t wen-export).plist"
cat > "$OPTIONS" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>275PHVN34L</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
</dict></plist>
PLIST
echo "== 1/2 архив =="
xcodebuild -project DictionaryApp.xcodeproj -scheme DictionaryApp -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$ARCHIVE" -allowProvisioningUpdates archive 2>&1 | tail -n 12
[ -d "$ARCHIVE" ] || { echo "STOP: архив не создан"; exit 1; }
echo "== 2/2 загрузка в App Store Connect =="
xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OPTIONS" -allowProvisioningUpdates 2>&1 | tail -n 15
echo "Готово. Сборка $VERSION ($BUILD) появится в App Store Connect → TestFlight через 5–15 минут (после обработки)."
