#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [[ "$(uname)" != "Darwin" ]]; then
  echo "Hata: .ipa dosyası yalnızca macOS ve Xcode yüklü bir ortamda derlenebilir."
  echo "Alternatif olarak .github/workflows/ios-ipa.yml ile GitHub Actions macOS runner üzerinden otomatik .ipa üretebilirsiniz."
  exit 1
fi

DERIVED_DATA="$SCRIPT_DIR/build/DerivedData"
rm -rf "$SCRIPT_DIR/build" "$SCRIPT_DIR/MeydanTurkiye.ipa"

xcodebuild \
  -project "$SCRIPT_DIR/MeydanTurkiye.xcodeproj" \
  -scheme MeydanTurkiye \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  clean build

APP_PATH="$DERIVED_DATA/Build/Products/Release-iphoneos/MeydanTurkiye.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Hata: MeydanTurkiye.app üretilemedi."
  exit 1
fi

PAYLOAD_DIR="$SCRIPT_DIR/build/Payload"
mkdir -p "$PAYLOAD_DIR"
cp -R "$APP_PATH" "$PAYLOAD_DIR/"

(cd "$SCRIPT_DIR/build" && zip -qry "$SCRIPT_DIR/MeydanTurkiye.ipa" Payload)
echo "Başarılı: $SCRIPT_DIR/MeydanTurkiye.ipa oluşturuldu."
