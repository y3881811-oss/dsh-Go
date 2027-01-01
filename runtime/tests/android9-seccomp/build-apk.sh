#!/usr/bin/env bash
# Build the tiny API 28 x86_64 APK used by .github/workflows/android9-seccomp.yml.
#
# The APK contains MainActivity (runs the checks inside an app process) and two
# executable ELF files in lib/x86_64: the ptrace SIGSYS runner built by
# runtime/sigsys-probe/build.py and the seccomp trap test compiled here.
set -euo pipefail

out=${1:?usage: build-apk.sh <outdir>}
here=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$here/../../.." && pwd)
sdk=${ANDROID_HOME:?ANDROID_HOME is not set}
ndk=${ANDROID_NDK_HOME:?ANDROID_NDK_HOME is not set}
api=28

mkdir -p "$out/classes" "$out/dex" "$out/apkroot/lib/x86_64"
android_jar="$sdk/platforms/android-$api/android.jar"
[ -f "$android_jar" ] || { echo "missing $android_jar" >&2; exit 1; }

build_tools=$(ls -1 "$sdk/build-tools" | sort -V | tail -n1)
bt="$sdk/build-tools/$build_tools"

runner="$repo/runtime/out-sigsys/jniLibs/x86_64/libdsh-sigsys-runner.so"
[ -f "$runner" ] || { echo "missing $runner; run runtime/sigsys-probe/build.py first" >&2; exit 1; }
cp "$runner" "$out/apkroot/lib/x86_64/libdsh-sigsys-runner.so"

clang="$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin/clang"
"$clang" --target=x86_64-linux-android$api -O2 -fPIE -pie -Wall -Wextra -Werror \
  -Wl,--build-id=none -Wl,-z,noexecstack -fuse-ld=lld \
  "$repo/runtime/sigsys-probe/seccomp_trap_test.c" \
  -o "$out/apkroot/lib/x86_64/libdsh-seccomp-trap.so"
# Named libproot.so on purpose: the runner detaches that executable name so
# PRoot can install its own ptrace tracer.
"$clang" --target=x86_64-linux-android$api -O2 -fPIE -pie -Wall -Wextra -Werror \
  -Wl,--build-id=none -Wl,-z,noexecstack -fuse-ld=lld \
  "$repo/runtime/sigsys-probe/ptrace_client_test.c" \
  -o "$out/apkroot/lib/x86_64/libproot.so"

javac -source 8 -target 8 -Xlint:-options -classpath "$android_jar" -d "$out/classes" "$here/MainActivity.java"
"$bt/d8" --lib "$android_jar" --min-api $api --output "$out/dex" $(find "$out/classes" -name '*.class' -print)
mv "$out/dex/classes.dex" "$out/apkroot/classes.dex"

"$bt/aapt2" link --manifest "$here/AndroidManifest.xml" -I "$android_jar" \
  --min-sdk-version $api --target-sdk-version $api -o "$out/base.apk"
(cd "$out/apkroot" && zip -q -X "$out/base.apk" classes.dex \
  lib/x86_64/libdsh-sigsys-runner.so lib/x86_64/libdsh-seccomp-trap.so lib/x86_64/libproot.so)
"$bt/zipalign" -f -p 4 "$out/base.apk" "$out/aligned.apk"

keytool -genkeypair -keystore "$out/debug.jks" -storepass android -keypass android \
  -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
  -dname 'CN=Android Debug,O=Android,C=US' -noprompt >/dev/null 2>&1
"$bt/apksigner" sign --ks "$out/debug.jks" --ks-pass pass:android --key-pass pass:android \
  --ks-key-alias androiddebugkey --out "$out/seccomp-test.apk" "$out/aligned.apk"
"$bt/apksigner" verify --verbose "$out/seccomp-test.apk" | head -5
echo "built $out/seccomp-test.apk"
