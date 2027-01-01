#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$D/.." && pwd)"
HCN="${HCN:-hcn}"
HRT="${HRT:-$(dirname "$(command -v "$HCN")")/../hc/hrt.h}"
NDK="${ANDROID_NDK:-$(ls -d "${ANDROID_HOME:-$HOME/Android/Sdk}"/ndk/* | sort -V | tail -1)}"
PKG="${GOOSE_GFX:-$HOME/.goose/pkg/github.com/aardappel/goose_gfx/v1}"
C="${HV_BUILD:-$HOME/.cache/haven-helium-android}"
G="${HV_SOURCES:-$HOME/.cache/haven-win-deps/src}"
X="$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin"
JOBS="${JOBS:-$(nproc)}"
ABIS="${ABIS:-arm64-v8a armeabi-v7a x86_64}"
HRT_SDL="${HRT_SDL:-/home/anmire/ai/amni-lang/helium-release/hc/hrt_sdl.h}"
B="$C/arm64-95"
mkdir -p "$B/src"
[ -d "$C/sdl-android" ] || cp -R "$PKG/third_party/SDL" "$C/sdl-android"
cp -f "$PKG/third_party/SDL/src/gpu/vulkan/SDL_gpu_vulkan.c" "$C/sdl-android/src/gpu/vulkan/SDL_gpu_vulkan.c"
cp -f "$PKG/third_party/SDL/src/audio/aaudio/SDL_aaudio.c" "$C/sdl-android/src/audio/aaudio/SDL_aaudio.c"
(cd "$D" && "$HCN" build arm32_runtime.he -o "$B/arm32-runtime")
(cd "$D" && "$HCN" build input_runtime.he -o "$B/input-runtime" && "$B/input-runtime" "${HC_LIB:-$(dirname "$HRT")/lib}" "$B/input-lib" "$C/sdl-android/src/gpu/vulkan/SDL_gpu_vulkan.c" "$HRT" "$C/hrt-android.h")
HRT="$C/hrt-android.h"
(cd "$ROOT/src" && HC_LIB="$B/input-lib" "$HCN" build mob_main.he --c --static -o "$C/mob95.c")
(cd "$ROOT/src" && "$HCN" build host_main.he --c --static -o "$C/host.c")
slim() { awk 'NR==FNR{c[$1];next} /^static [^={]*\);$/&&match($0,/ f[0-9]+_[A-Za-z0-9_]+\(/){n=substr($0,RSTART+1,RLENGTH-2);sub(/^f[0-9]+_/,"",n);if(n in c)$0="__attribute__((minsize)) " $0} 1' "$1" "$2" > "$2.next" && mv -f "$2.next" "$2"; }
slim "$D/cold.txt" "$C/mob95.c"
slim "$D/cold-host.txt" "$C/host.c"
same() { cmp -s "$1" "$2" || cp -f "$1" "$2"; }
part() { local n="$1" s="$2"; shift 2; cmake -S "$s" -B "$W/$n" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" -DANDROID_ABI="$ABI" -DANDROID_PLATFORM=android-26 -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON "$@" && cmake --build "$W/$n" -j"$JOBS"; }
parts() {
W="$C/$ABI-deps"
DEPS="$W/lib"
[ -f "$DEPS/ready" ] && return 0
mkdir -p "$DEPS" "$W/spx/obj"
cp -rf "$G/speexdsp-SpeexDSP-1.2.1/include/speex" "$W/spx/"
part png "$C/src/libpng" -DPNG_SHARED=OFF -DPNG_TESTS=OFF -DPNG_TOOLS=OFF -DCMAKE_INSTALL_PREFIX="$W/png-inst"
cmake --install "$W/png"
cp -f "$W/png-inst/lib/libpng16.a" "$DEPS/"
part ft "$G/freetype" -DFT_DISABLE_BROTLI=TRUE -DFT_DISABLE_HARFBUZZ=TRUE -DPNG_LIBRARY="$DEPS/libpng16.a" -DPNG_PNG_INCLUDE_DIR="$W/png-inst/include"
cp -f "$W/ft/libfreetype.a" "$DEPS/"
part hb "$G/harfbuzz" -DHB_HAVE_FREETYPE=ON -DHB_BUILD_TESTS=OFF -DHB_BUILD_UTILS=OFF -DHB_BUILD_SUBSET=OFF -DFREETYPE_INCLUDE_DIRS="$G/freetype/include" -DFREETYPE_LIBRARY="$DEPS/libfreetype.a"
cp -f "$W/hb/libharfbuzz.a" "$DEPS/"
part opus "$G/opus" -DOPUS_BUILD_PROGRAMS=OFF -DOPUS_BUILD_TESTING=OFF
cp -f "$W/opus/libopus.a" "$DEPS/"
printf '%s\n' '#ifndef __SPEEX_TYPES_H__' '#define __SPEEX_TYPES_H__' '#include <stdint.h>' 'typedef int16_t spx_int16_t;' 'typedef uint16_t spx_uint16_t;' 'typedef int32_t spx_int32_t;' 'typedef uint32_t spx_uint32_t;' '#endif' > "$W/spx/speex/speexdsp_config_types.h"
for s in buffer fftwrap filterbank jitter mdf preprocess resample scal smallft; do "$X/$TRI-clang" -O2 -fPIC -w -DFLOATING_POINT -DUSE_SMALLFT -DEXPORT= -DUSE_ALLOCA -I"$W/spx" -I"$W/spx/speex" -c "$G/speexdsp-SpeexDSP-1.2.1/libspeexdsp/$s.c" -o "$W/spx/obj/$s.o"; done
"$X/llvm-ar" rcs "$DEPS/libspeexdsp.a" "$W"/spx/obj/*.o
touch "$DEPS/ready"
}
same "$C/mob95.c" "$B/src/haven.c"
same "$C/host.c" "$B/src/host.c"
same "$HRT" "$B/src/hrt.h"
native() {
ABI="$1" TRI="$2" VPX="$3"
B="$C/$4"
OUT="$D/app/src/main/jniLibs/$ABI"
mkdir -p "$B/src" "$B/wrap" "$OUT"
same "$C/arm64-95/src/haven.c" "$B/src/haven.c"
same "$C/arm64-95/src/host.c" "$B/src/host.c"
same "$HRT" "$B/src/hrt.h"
SDL_DIR="$C/sdl-android"
EXTRA_C="-DHR_ALIAS=1 -DHR_LOGCAT=1"
if [ "$ABI" = armeabi-v7a ]; then
	[ -d "$B/sdl32" ] || cp -r "$C/sdl-android" "$B/sdl32"
	cp -f "$C/sdl-android/src/gpu/vulkan/SDL_gpu_vulkan.c" "$B/sdl32/src/gpu/vulkan/SDL_gpu_vulkan.c"
	cp -f "$C/sdl-android/src/audio/aaudio/SDL_aaudio.c" "$B/sdl32/src/audio/aaudio/SDL_aaudio.c"
	"$C/arm64-95/arm32-runtime" "$B/src" "$HRT_SDL" "$B/sdl32"
	SDL_DIR="$B/sdl32"
	EXTRA_C="-DHR_ALIAS=1 -DHR_LOGCAT=1 -fmax-type-align=1 -Wno-int-conversion"
fi
[ "$ABI" = arm64-v8a ] && DEPS="${ARM64_DEPS:-$C/arm64-deps/lib}" || { mkdir -p "$C/$ABI-deps"; parts > "$C/$ABI-deps.log" 2>&1; DEPS="$C/$ABI-deps/lib"; }
cat > "$B/wrap/next.txt" <<EOW
cmake_minimum_required(VERSION 3.20)
project(haven_helium95 C CXX)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(SDL_SHARED OFF CACHE BOOL "" FORCE)
set(SDL_STATIC ON CACHE BOOL "" FORCE)
set(SDL_TEST_LIBRARY OFF CACHE BOOL "" FORCE)
set(SDL_CAMERA ON CACHE BOOL "" FORCE)
set(SDL_RENDER ON CACHE BOOL "" FORCE)
set(SDL_RENDER_GPU OFF CACHE BOOL "" FORCE)
set(SDL_RENDER_VULKAN OFF CACHE BOOL "" FORCE)
set(SDL_OPENGL OFF CACHE BOOL "" FORCE)
set(SDL_OPENGLES ON CACHE BOOL "" FORCE)
add_subdirectory("$SDL_DIR" pkg/SDL EXCLUDE_FROM_ALL)
add_library(main SHARED "$B/src/haven.c")
include(ExternalProject)
ExternalProject_Add(haven_vp8
    SOURCE_DIR "$C/src/libvpx-1.15.0"
    BINARY_DIR "$B/vp8"
    CONFIGURE_COMMAND "\${CMAKE_COMMAND}" -E env "CC=$X/$TRI-clang" "CXX=$X/$TRI-clang++" "AS=$X/$TRI-clang" "LD=$X/$TRI-clang++" "AR=\${CMAKE_AR}" "NM=\${CMAKE_NM}" "RANLIB=\${CMAKE_RANLIB}" "STRIP=\${CMAKE_STRIP}" <SOURCE_DIR>/configure --target=$VPX --disable-examples --disable-tools --disable-docs --disable-unit-tests --disable-vp9 --enable-vp8 --enable-pic --enable-static --disable-shared --disable-neon-dotprod --disable-neon-i8mm --disable-sve --disable-sve2 --disable-runtime-cpu-detect --disable-install-bins --disable-install-docs --disable-install-srcs --disable-install-libs
    BUILD_COMMAND make -j3 libvpx.a
    BUILD_BYPRODUCTS "$B/vp8/libvpx.a"
    INSTALL_COMMAND "")
add_dependencies(main haven_vp8)
target_include_directories(main PRIVATE "$B/src")
target_compile_options(main PRIVATE -w ${OPT:--O2} -fwrapv -Dmain=SDL_main $([ "$ABI" = armeabi-v7a ] && echo -DHR_PROTO_libSDL3_so_0) $EXTRA_C)
target_link_options(main PRIVATE -Wl,-z,max-page-size=16384)
target_link_libraries(main PRIVATE SDL3::SDL3-static "-Wl,--start-group" "$DEPS/libharfbuzz.a" "$DEPS/libfreetype.a" "-Wl,-u,png_image_begin_read_from_memory" "$DEPS/libpng16.a" "-Wl,--end-group" "-Wl,--whole-archive" "$DEPS/libopus.a" "$DEPS/libspeexdsp.a" "$B/vp8/libvpx.a" "-Wl,--no-whole-archive" z android log m dl "-Wl,--no-as-needed" camera2ndk mediandk OpenSLES)
set_target_properties(main PROPERTIES LIBRARY_OUTPUT_DIRECTORY "$OUT")
add_library(hostdb OBJECT "$C/src/sqlite/sqlite3.c")
target_compile_options(hostdb PRIVATE -w -O2 $(cat "$D/sqlite.flags"))
add_executable(havenhost "$B/src/host.c")
target_include_directories(havenhost PRIVATE "$B/src")
target_compile_options(havenhost PRIVATE -w -O2 -fwrapv -fPIE $EXTRA_C)
target_link_options(havenhost PRIVATE -pie -Wl,-z,max-page-size=16384)
target_link_libraries(havenhost PRIVATE hostdb z android log m dl)
set_target_properties(havenhost PROPERTIES PREFIX "lib" SUFFIX ".so" RUNTIME_OUTPUT_DIRECTORY "$OUT")
EOW
same "$B/wrap/next.txt" "$B/wrap/CMakeLists.txt"
cmake -S "$B/wrap" -B "$B/cmake" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" -DANDROID_ABI="$ABI" -DANDROID_PLATFORM=android-26 -DANDROID_STL=c++_static > "$B/cmake.log" 2>&1
cmake --build "$B/cmake" --target main havenhost -j"$JOBS" >> "$B/cmake.log" 2>&1
"$X/llvm-strip" "$OUT/libmain.so" "$OUT/libhavenhost.so"
! "$X/llvm-nm" -Du "$OUT/libmain.so" | grep -qE 'opus_|speex_|vpx_'
}
rm -rf "$D/app/src/main/jniLibs"
for a in $ABIS; do case "$a" in
arm64-v8a) native "$a" aarch64-linux-android26 arm64-android-gcc arm64-95;;
armeabi-v7a) native "$a" armv7a-linux-androideabi26 armv7-android-gcc armv7-95;;
x86_64) native "$a" x86_64-linux-android26 generic-gnu x86_64-95;;
esac; done
rm -rf "$D/app/src/main/assets/res/dist" "$D/app/src/main/assets/fonts/NotoColorEmoji.ttf"
mkdir -p "$D/app/src/main/assets/fonts" "$D/app/src/main/assets/certs"
cp -f "$ROOT/app/fonts/"* "$D/app/src/main/assets/fonts/"
(cd "$ROOT/src" && "$HCN" build words_pack.he -o "$C/words-pack")
rm -rf "$C/words" "$D/app/src/main/assets/fonts/words.txt" "$D/app/src/main/assets/fonts/words.zip"
mkdir -p "$C/words" && "$C/words-pack" "$ROOT/app/fonts/words.txt" "$C/words"
(cd "$C/words" && zip -9qX "$D/app/src/main/assets/fonts/words.zip" en *)
cp -f "$ROOT/app/certs/"* "$D/app/src/main/assets/certs/" && rm -f "$D/app/src/main/assets/certs/roots.pem" "$D/app/src/main/assets/certs/SOURCE.txt"
echo "sdk.dir=${ANDROID_HOME:-$HOME/Android/Sdk}" > "$D/local.properties"
KIND="$([ -f "${HV_KEYS:-}" ] && echo release || echo debug)"
APK="$D/app/build/outputs/apk/$KIND/app-$KIND.apk"
AAB="$D/app/build/outputs/bundle/$KIND/app-$KIND.aab"
rm -f "$APK" "$AAB"
TASKS=("assemble${KIND^}")
[ "$KIND" = release ] && TASKS+=("bundleRelease")
(cd "$D" && sh ./gradlew -q --no-daemon -Pabis="${ABIS// /,}" -Phv.code=90603 -Phv.ver=9.6.3 "${TASKS[@]}")
BT="$(ls -d "${ANDROID_HOME:-$HOME/Android/Sdk}"/build-tools/* | sort -V | tail -1)"
"$BT/zipalign" -c -P 16 4 "$APK"
echo "$APK"
[ "$KIND" = release ] && echo "$AAB" || true
