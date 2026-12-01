#!/usr/bin/env bash
# Sunucuda imzalı Android paketi (.aab) üretir.
# Kullanım: ./tools/android-derle.sh 1 1.0
#   1   = versionCode (her Play Console yüklemesinde bir öncekinden büyük olmalı)
#   1.0 = oyuncuların gördüğü sürüm adı (isteğe bağlı)
# İlk çalıştırmada Godot ve export şablonları ~/.local altına indirilir (~1 GB).
# Gerekenler: Java (JDK 17+), ANDROID_HOME (Android SDK) ve android-imza.cfg (bkz. README_TR.md).
set -euo pipefail
cd "$(dirname "$0")/.."
# Önce güncel betiği çek, sonra onu baştan çalıştır (çalışan betik değişirse bash eski satırlarla devam eder)
if [ -z "${DERLE_GUNCEL:-}" ]; then git pull --ff-only || true; DERLE_GUNCEL=1 exec bash "$(pwd)/tools/android-derle.sh" "$@"; fi
VC="${1:?versionCode ver: ./tools/android-derle.sh 1}"
VN="${2:-1.$((VC - 1))}"
PKG_DEFAULT="com.mrtunahan.kutburc"
SDK=36   # Google Play'in istediği en düşük hedef API düzeyi
GV="4.5.1"
GODOT_DIR="$HOME/.local/godot-$GV"
GODOT="$GODOT_DIR/Godot_v${GV}-stable_linux.x86_64"
TPL="$HOME/.local/share/godot/export_templates/${GV}.stable"
URL="https://github.com/godotengine/godot/releases/download/${GV}-stable"

[ -f android-imza.cfg ] || { echo "android-imza.cfg yok. README_TR.md 'Sunucuda Android derleme' bölümüne bak."; exit 1; }
# shellcheck disable=SC1091
. ./android-imza.cfg
PKG="${PKG:-$PKG_DEFAULT}"
: "${KEYSTORE:?android-imza.cfg içinde KEYSTORE yok}" "${KEY_ALIAS:?KEY_ALIAS yok}" "${KEY_PASS:?KEY_PASS yok}"
: "${ANDROID_HOME:?ANDROID_HOME tanımlı değil (ör. export ANDROID_HOME=\$HOME/android-sdk)}"
command -v java >/dev/null || { echo "Java bulunamadı (JDK 17 kur: sudo apt install openjdk-17-jdk)"; exit 1; }
export JAVA_HOME="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}"
[ -f "$KEYSTORE" ] || { echo "Anahtar dosyası yok: $KEYSTORE"; exit 1; }
if ! keytool -list -keystore "$KEYSTORE" -storepass "$KEY_PASS" >/dev/null 2>&1; then
  echo "KEY_PASS anahtar dosyasının şifresiyle uyuşmuyor (android-imza.cfg). Şifrede \$ ya da boşluk varsa tek tırnak içine yaz: KEY_PASS='şifre'"; exit 1; fi
if ! keytool -list -keystore "$KEYSTORE" -storepass "$KEY_PASS" -alias "$KEY_ALIAS" >/dev/null 2>&1; then
  echo "KEY_ALIAS bu anahtar dosyasında yok. Dosyadaki adlar:"; keytool -list -keystore "$KEYSTORE" -storepass "$KEY_PASS" 2>/dev/null | grep -i "entry" ; exit 1; fi

export GODOT_SILENCE_ROOT_WARNING=1
grep -q "import_etc2_astc=true" project.godot || sed -i "/^\[rendering\]/a textures/vram_compression/import_etc2_astc=true" project.godot

if [ ! -x "$GODOT" ]; then
  echo "Godot $GV indiriliyor..."
  mkdir -p "$GODOT_DIR"
  curl -fL -o /tmp/godot.zip "$URL/Godot_v${GV}-stable_linux.x86_64.zip"
  unzip -oq /tmp/godot.zip -d "$GODOT_DIR" && rm /tmp/godot.zip
fi
if [ ! -f "$TPL/android_source.zip" ]; then
  echo "Export şablonları indiriliyor (büyük dosya)..."
  mkdir -p "$TPL"
  curl -fL -o /tmp/godot-tpl.tpz "$URL/Godot_v${GV}-stable_export_templates.tpz"
  unzip -oq /tmp/godot-tpl.tpz -d /tmp/godot-tpl && cp -r /tmp/godot-tpl/templates/. "$TPL/" && rm -rf /tmp/godot-tpl /tmp/godot-tpl.tpz
fi

# Godot editör ayarlarına SDK ve Java yolunu yaz
ES_DIR="$HOME/.config/godot"; mkdir -p "$ES_DIR"
for f in "$ES_DIR/editor_settings-${GV%.*}.tres" "$ES_DIR/editor_settings-4.tres"; do
  if [ -f "$f" ]; then
    sed -i '/^export\/android\/android_sdk_path/d;/^export\/android\/java_sdk_path/d' "$f"
    printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$ANDROID_HOME" "$JAVA_HOME" >> "$f"
  else
    printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' "$ANDROID_HOME" "$JAVA_HOME" > "$f"
  fi
done

# Dışa aktarma ayarı (git'e girmez; her derlemede yeniden yazılır)
cat > export_presets.cfg <<EOF
[preset.0]

name="Android"
platform="Android"
runnable=true
dedicated_server=false
custom_features=""
export_filter="all_resources"
include_filter=""
exclude_filter="android-imza.cfg, build/*, tools/*, docs/*"
export_path="build/kutburc-savunma.aab"

[preset.0.options]

gradle_build/use_gradle_build=true
gradle_build/export_format=1
gradle_build/min_sdk=""
gradle_build/target_sdk="$SDK"
architectures/armeabi-v7a=true
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
keystore/release="$KEYSTORE"
keystore/release_user="$KEY_ALIAS"
keystore/release_password="$KEY_PASS"
version/code=$VC
version/name="$VN"
package/unique_name="$PKG"
package/name="KUTBURC Savunma"
package/signed=true
package/show_in_android_tv=false
screen/immersive_mode=true
permissions/internet=false
EOF

# Gradle derleme şablonu (android/ klasörü git'e girmez)
if [ ! -f android/.build_version ] || [ "$(cat android/.build_version)" != "${GV}.stable" ]; then
  rm -rf android && mkdir -p android/build
  unzip -oq "$TPL/android_source.zip" -d android/build
  echo "${GV}.stable" > android/.build_version
  touch android/build/.gdignore
fi

# Gradle şablonunu hedef API düzeyiyle derle (config.gradle'daki compileSdk/targetSdk)
sed -i -E "s/(compileSdk *: *)[0-9]+/\1$SDK/; s/(targetSdk *: *)[0-9]+/\1$SDK/" android/build/config.gradle 2>/dev/null || true
[ -d "$ANDROID_HOME/platforms/android-$SDK" ] || yes | "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" "platforms;android-$SDK" >/dev/null
mkdir -p build
"$GODOT" --headless --path . --import || true
"$GODOT" --headless --path . --export-release "Android" "build/kutburc-savunma.aab"
echo
echo "Hazır (versionCode $VC, sürüm $VN):"
echo "  $(pwd)/build/kutburc-savunma.aab"
