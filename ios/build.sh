#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$D/.." && pwd)"
HCN="${HCN:-hcn}"
HRT="${HRT:-$(dirname "$(command -v "$HCN")")/../hc/hrt.h}"
C="${HV_BUILD:-$HOME/.cache/haven-helium-ios}"
STAGE="${IOS_STAGE:-$C/stage}"
KIND="${1:-simulator}"
LIBS="${IOS_LIBS:?point IOS_LIBS at the folder holding libs-iphoneos and libs-iphonesimulator}"
CLOUD="${IOS_CLOUD:-}"
PKGS="${IOS_PACKAGES:-packages}"
mkdir -p "$C" "$STAGE/src"
(cd "$ROOT/android" && "$HCN" build input_runtime.he -o "$C/input-runtime" && "$C/input-runtime" "${HC_LIB:-$(dirname "$HRT")/lib}" "$C/input-lib")
(cd "$ROOT/src" && HC_LIB="$C/input-lib" "$HCN" build mob_main.he --c --static -o "$C/haven-ios.c")
cp -f "$C/haven-ios.c" "$STAGE/src/haven.c"
cp -f "$HRT" "$STAGE/src/hrt.h"
cp -f "$D"/ios_*.c "$D"/ios_*.m "$D"/ios_*.h "$D"/ios_*.swift "$STAGE/src/"
rm -rf "$STAGE/certs" "$STAGE/fonts" "$STAGE/share" "$STAGE/push" "$STAGE/broadcast" "$STAGE/widgets" "$STAGE/Assets.xcassets"
cp -r "$ROOT/app/certs" "$ROOT/app/fonts" "$D/share" "$D/push" "$D/broadcast" "$D/widgets" "$D/Assets.xcassets" "$STAGE/"
rm -f "$STAGE/fonts/NotoColorEmoji.ttf"
cp -f "$D/project.yml" "$STAGE/project.yml"
case "$KIND" in
	simulator) BUILD="xcodebuild build -sdk iphonesimulator -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGN_IDENTITY=-";;
	device) BUILD="xcodebuild archive -destination 'generic/platform=iOS' -configuration Release -archivePath build/Haven.xcarchive CODE_SIGN_STYLE=Manual CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= PROVISIONING_PROFILE_SPECIFIER=";;
	*) echo "use simulator or device"; exit 2;;
esac
RUN="set -e; export PATH=/opt/homebrew/bin:\$PATH; ln -sfn $LIBS/libs-iphoneos libs-iphoneos; ln -sfn $LIBS/libs-iphonesimulator libs-iphonesimulator; [ -z '$CLOUD' ] || cp $CLOUD GoogleService-Info.plist; xcodegen generate -q; $BUILD -project HavenHelium.xcodeproj -scheme Haven -derivedDataPath build/derived -clonedSourcePackagesDirPath $PKGS -quiet"
if [ -n "${MAC_HOST:-}" ]; then
	FAR="${MAC_STAGE:?name a folder on the Mac}"
	ssh "$MAC_HOST" "mkdir -p $FAR"
	rsync -a --delete --exclude build --exclude packages --exclude 'libs-*' --exclude GoogleService-Info.plist --exclude '*.xcodeproj' "$STAGE/" "$MAC_HOST:$FAR/"
	ssh "$MAC_HOST" "cd $FAR; $RUN"
else
	(cd "$STAGE" && bash -c "$RUN")
fi
