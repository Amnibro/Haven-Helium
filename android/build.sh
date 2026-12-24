#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$D/.." && pwd)"
HCN="${HCN:-hcn}"
HRT="${HRT:-$(dirname "$(command -v "$HCN")")/../hc/hrt.h}"
NDK="${ANDROID_NDK:-$(ls -d "${ANDROID_HOME:-$HOME/Android/Sdk}"/ndk/* | sort -V | tail -1)}"
PKG="${GOOSE_GFX:-$HOME/.goose/pkg/github.com/aardappel/goose_gfx/v1}"
C="${HV_BUILD:-$HOME/.cache/haven-helium-android}"
DEPS="${ARM64_DEPS:-$C/arm64-deps/lib}"
B="$C/arm64-95"
OUT="$D/app/src/main/jniLibs/arm64-v8a"
mkdir -p "$B/src" "$B/wrap" "$OUT"
(cd "$D" && "$HCN" build input_runtime.he -o "$B/input-runtime" && "$B/input-runtime" "${HC_LIB:-$(dirname "$HRT")/lib}" "$B/input-lib")
(cd "$ROOT/src" && HC_LIB="$B/input-lib" "$HCN" build mob_main.he --c --static -o "$C/mob95.c")
(cd "$ROOT/src" && "$HCN" build host_main.he --c --static -o "$C/host.c")
same() { cmp -s "$1" "$2" || cp -f "$1" "$2"; }
same "$C/mob95.c" "$B/src/haven.c"
same "$C/host.c" "$B/src/host.c"
same "$HRT" "$B/src/hrt.h"
cat > "$B/wrap/next.txt" <<EOW
cmake_minimum_required(VERSION 3.20)
project(haven_helium95 C CXX)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(SDL_SHARED OFF CACHE BOOL "" FORCE)
set(SDL_STATIC ON CACHE BOOL "" FORCE)
set(SDL_TEST_LIBRARY OFF CACHE BOOL "" FORCE)
set(SDL_CAMERA ON CACHE BOOL "" FORCE)
set(SDL_RENDER OFF CACHE BOOL "" FORCE)
set(SDL_OPENGL OFF CACHE BOOL "" FORCE)
set(SDL_OPENGLES OFF CACHE BOOL "" FORCE)
add_subdirectory("$PKG/third_party/SDL" pkg/SDL EXCLUDE_FROM_ALL)
add_library(main SHARED "$B/src/haven.c")
include(ExternalProject)
ExternalProject_Add(haven_vp8
    SOURCE_DIR "$C/src/libvpx-1.15.0"
    BINARY_DIR "$B/vp8"
    CONFIGURE_COMMAND "\${CMAKE_COMMAND}" -E env "CC=$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android26-clang" "CXX=$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android26-clang++" "AS=$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android26-clang" "LD=$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android26-clang++" "AR=\${CMAKE_AR}" "NM=\${CMAKE_NM}" "RANLIB=\${CMAKE_RANLIB}" "STRIP=\${CMAKE_STRIP}" <SOURCE_DIR>/configure --target=arm64-android-gcc --disable-examples --disable-tools --disable-docs --disable-unit-tests --disable-vp9 --enable-vp8 --enable-pic --enable-static --disable-shared --disable-neon-dotprod --disable-neon-i8mm --disable-sve --disable-sve2 --disable-runtime-cpu-detect --disable-install-bins --disable-install-docs --disable-install-srcs --disable-install-libs
    BUILD_COMMAND make -j3 libvpx.a
    BUILD_BYPRODUCTS "$B/vp8/libvpx.a"
    INSTALL_COMMAND "")
add_dependencies(main haven_vp8)
target_include_directories(main PRIVATE "$B/src")
target_compile_options(main PRIVATE -w ${OPT:--O2} -fwrapv -Dmain=SDL_main -DHR_ALIAS=1)
target_link_options(main PRIVATE -Wl,-z,max-page-size=16384)
target_link_libraries(main PRIVATE SDL3::SDL3-static "-Wl,--start-group" "$DEPS/libharfbuzz.a" "$DEPS/libfreetype.a" "-Wl,-u,png_image_begin_read_from_memory" "$DEPS/libpng16.a" "-Wl,--end-group" "-Wl,--whole-archive" "$DEPS/libopus.a" "$DEPS/libspeexdsp.a" "$B/vp8/libvpx.a" "-Wl,--no-whole-archive" z android log m dl "-Wl,--no-as-needed" camera2ndk mediandk OpenSLES)
set_target_properties(main PROPERTIES LIBRARY_OUTPUT_DIRECTORY "$OUT")
add_library(hostdb OBJECT "$C/src/sqlite/sqlite3.c")
target_compile_options(hostdb PRIVATE -w -O2 $(cat "$D/sqlite.flags"))
add_executable(havenhost "$B/src/host.c")
target_include_directories(havenhost PRIVATE "$B/src")
target_compile_options(havenhost PRIVATE -w -O2 -fwrapv -fPIE)
target_link_options(havenhost PRIVATE -pie -Wl,-z,max-page-size=16384)
target_link_libraries(havenhost PRIVATE hostdb z android log m dl)
set_target_properties(havenhost PROPERTIES PREFIX "lib" SUFFIX ".so" RUNTIME_OUTPUT_DIRECTORY "$OUT")
EOW
same "$B/wrap/next.txt" "$B/wrap/CMakeLists.txt"
cmake -S "$B/wrap" -B "$B/cmake" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-26 -DANDROID_STL=c++_static > "$B/cmake.log" 2>&1
cmake --build "$B/cmake" --target main havenhost -j"${JOBS:-$(nproc)}" >> "$B/cmake.log" 2>&1
"$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip" "$OUT/libmain.so" "$OUT/libhavenhost.so"
! "$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-nm" -Du "$OUT/libmain.so" | grep -qE 'opus_|speex_|vpx_'
rm -rf "$D/app/src/main/assets/res/dist" "$D/app/src/main/assets/fonts/NotoColorEmoji.ttf"
mkdir -p "$D/app/src/main/assets/fonts" "$D/app/src/main/assets/certs"
cp -f "$ROOT/app/fonts/"* "$D/app/src/main/assets/fonts/"
cp -f "$ROOT/app/certs/"* "$D/app/src/main/assets/certs/"
echo "sdk.dir=${ANDROID_HOME:-$HOME/Android/Sdk}" > "$D/local.properties"
KIND="$([ -f "${HV_KEYS:-}" ] && echo release || echo debug)"
APK="$D/app/build/outputs/apk/$KIND/app-$KIND.apk"
rm -f "$APK"
(cd "$D" && sh ./gradlew -q --no-daemon -Pabis=arm64-v8a -Phv.code=90405 -Phv.ver=9.4.5 "assemble${KIND^}")
BT="$(ls -d "${ANDROID_HOME:-$HOME/Android/Sdk}"/build-tools/* | sort -V | tail -1)"
"$BT/zipalign" -c -P 16 4 "$APK"
echo "$APK"
