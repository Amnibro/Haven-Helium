#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$D/.." && pwd)"
HCN="${HCN:-hcn}"
HRT="${HRT:-$(dirname "$(command -v "$HCN")")/../hc/hrt.h}"
C="${HV_BUILD:-$HOME/.cache/haven-helium-ios}"
STAGE="${IOS_STAGE:-$C/stage}"
SIM_DEST="${IOS_DEST:-generic/platform=iOS Simulator}"
mkdir -p "$C"
(cd "$ROOT/src" && "$HCN" build mob_main.he --c --static -o "$C/mob95-ios.c")
if [ -n "${MAC_HOST:-}" ]; then
	RSTAGE="${MAC_STAGE:-~/build/haven-helium/app95}"
	ssh "$MAC_HOST" "mkdir -p $RSTAGE/src && rm -rf $RSTAGE/certs $RSTAGE/fonts"
	scp "$C/mob95-ios.c" "$MAC_HOST:$RSTAGE/src/haven.c"
	scp "$HRT" "$MAC_HOST:$RSTAGE/src/hrt.h"
	scp "$D/ios_main.c" "$D/ios_bridge.m" "$MAC_HOST:$RSTAGE/src/"
	scp -r "$ROOT/app/certs" "$ROOT/app/fonts" "$MAC_HOST:$RSTAGE/"
	ssh "$MAC_HOST" "set -euo pipefail; cd $RSTAGE; xcodegen generate; xcodebuild -project HavenHelium.xcodeproj -scheme HavenHelium -sdk iphonesimulator -configuration Debug -destination \"$SIM_DEST\" -derivedDataPath build/sim CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=\"-\" build"
else
	mkdir -p "$STAGE/src"
	cp -f "$C/mob95-ios.c" "$STAGE/src/haven.c"
	cp -f "$HRT" "$STAGE/src/hrt.h"
	cp -f "$D/ios_main.c" "$D/ios_bridge.m" "$STAGE/src/"
	cp -f "$D/project.yml" "$STAGE/project.yml"
	rm -rf "$STAGE/certs" "$STAGE/fonts"
	cp -r "$ROOT/app/certs" "$ROOT/app/fonts" "$STAGE/"
	(cd "$STAGE" && xcodegen generate && xcodebuild -project HavenHelium.xcodeproj -scheme HavenHelium -sdk iphonesimulator -configuration Debug -destination "$SIM_DEST" -derivedDataPath build/sim CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY="-" build)
fi
