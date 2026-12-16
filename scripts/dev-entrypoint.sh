#!/usr/bin/env bash
set -Eeuo pipefail

cmd="${1:-help}"
shift || true
core=/workspace/stock-reference # Read-only upstream test inputs; not a Core build.
fm=/project
ffmpeg_plugin=/workspace/ffmpeg-plugin
core_mcp=/workspace/core-mcp-plugin
client_extension=/workspace/client-extension-plugin
web_client=/workspace/web-client-plugin
xmltv=/workspace/xmltv-import
tmdb=/workspace/tmdb
container=/workspace/container
logo=/workspace/logo
android=/workspace/android-client
sagemc=/workspace/sagemc
manifest=/workspace/release-manifest
cache_owner=opensagetv-vibe-build-env
case "$cmd" in
  web-client-*) cache_owner=opensagetv-vibe-WebClient-Plugin ;;
  android-*) cache_owner=opensagetv-vibe-android-client ;;
  ffmpeg-plugin-*) cache_owner=opensagetv-vibe-FFmpeg-Plugin ;;
  ffmpeg-*|test-mim) cache_owner=opensagetv-vibe-ffmpeg-mim ;;
  core-mcp-*) cache_owner=opensagetv-vibe-core-MCP-Plugin ;;
  client-extension-*) cache_owner=opensagetv-vibe-client-extension-Plugin ;;
  tmdb-*) cache_owner=opensagetv-vibe-tmdb-Plugin ;;
  xmltv) cache_owner=opensagetv-vibe-Xmltv-Plugin ;;
  sagemc-*) cache_owner=opensagetv-vibe-sagemc-Plugin ;;
  logo-*) cache_owner=opensagetv-vibe-logo ;;
esac
export PYTHONPYCACHEPREFIX="/workspace/$cache_owner/tmp/pycache"
export PYTHONDONTWRITEBYTECODE=1
export SAGETV_CORE_FLAVOR="${SAGETV_CORE_FLAVOR:-stock}"
[[ "$SAGETV_CORE_FLAVOR" == stock ]] || { echo 'Only stock SageTV is supported; custom Core is retired' >&2; exit 2; }
production_image="${OPENSAGETV_VIBE_SERVER_IMAGE:-sagetvopen/sagetv-server-java11-gpu:latest}"
debug_image="${OPENSAGETV_VIBE_SERVER_DEBUG_IMAGE:-sagetvopen/sagetv-server-java11-gpu:debug}"
export SAGETV_STOCK_STV="$core/stvs/SageTV7/SageTV7.xml"
export SAGETV_COMPILE_JAR="$ffmpeg_plugin/../../workspace/opensagetv-vibe-FFmpeg-Plugin/tmp/deps/stock/Sage.jar"

validate_environment() {
  grep -q '^VERSION_ID="26.04"$' /etc/os-release
  test "${JAVA_HOME:-}" = /usr/lib/jvm/java-11-openjdk-amd64
  test "${SAGETV_FFMPEG_TAG:-}" = n9.0.1
  test "${SAGETV_FFMPEG_COMMIT:-}" = bf1b838f2ab88b4f8fd83443325c782ea0e0f7fa
  for key in linux64 win64; do
    test -d "/opt/sagetv/targets/$key/ct-ng"
    test -d "/opt/sagetv/targets/$key/ffbuild"
    test -s "/opt/sagetv/targets/$key/env.sh"
  done
  test -s /opt/sagetv/src/ffmpeg/configure
  test -f "$container/sagetv-server-java11-gpu/Dockerfile"
  test -x /opt/java/jdk17/bin/java
  test -x /opt/java/jdk8/bin/java
  test -x /opt/android-sdk/cmdline-tools/latest/bin/sdkmanager
  test -x /opt/android-sdk/platform-tools/adb
  test -s "${BUNDLETOOL_JAR:?BUNDLETOOL_JAR is not configured}"
  test "$(/opt/java/jdk17/bin/java -jar "$BUNDLETOOL_JAR" version)" = 1.18.3
  for package in \
    build-tools/29.0.2 build-tools/36.0.0 \
    platforms/android-29 platforms/android-36 ndk/21.0.6113669; do
    test -d "/opt/android-sdk/$package"
  done
  test -x /opt/opensagetv-vibe/android-python/bin/python3
  test -x /opt/opensagetv-vibe/logo-python/bin/python3
  test -x /opt/opensagetv-vibe/web-python/bin/python3
  test -x /usr/local/bin/vibe-chromium
  test -f /usr/share/java/servlet-api.jar
  test -f "$logo/scripts/logo_pipeline.py"
  /opt/opensagetv-vibe/logo-python/bin/python3 -c 'import cairosvg, PIL'
  test -f "$android/dev.sh"
  test -f "$android/docker/entrypoint.sh"
  test -f "$android/source/dev/gradlew"
  test -f "$sagemc/source/dev/SageMC_169.xml"
  test -f "$tmdb/source/main/java/org/opensagetv/vibe/tmdb/TmdbMetadataService.java"
  test -f "$ffmpeg_plugin/src/main/java/org/opensagetv/vibe/ffmpeg/SageTVFFmpegPlugin.java"
  test -f "$core_mcp/src/main/java/org/opensagetv/vibe/coremcp/SageTVCoreMcpPlugin.java"
  command -v docker >/dev/null
  docker buildx version >/dev/null
  command -v smbclient >/dev/null
  command -v ccache >/dev/null
  for command in ffmpeg ffprobe dvdauthor spumux spuunmux convert identify fc-match; do
    command -v "$command" >/dev/null
  done
  test -S /var/run/docker.sock
  docker info >/dev/null
}

android_environment() {
  env \
    JAVA_HOME=/opt/java/jdk17 \
    JDK_HOME=/opt/java/jdk17 \
    GRADLE_USER_HOME=/work/.gradle/android \
    ANDROID_USER_HOME="$android/../../workspace/opensagetv-vibe-android-client/persistent/adb" \
    ADB_VENDOR_KEYS="$android/../../workspace/opensagetv-vibe-android-client/persistent/adb/adbkey" \
    SAGETV_WORKSPACE="$android" \
    SAGETV_DEV_SOURCE="$android/source/dev" \
    SAGETV_EXISTING_SOURCE="$android/source/existing" \
    SAGETV_MCP_CONFIG="$android/../../workspace/opensagetv-vibe-android-client/persistent/config/firetv.toml" \
    SAGETV_ARTIFACT_DIR="/workspace/opensagetv-vibe-android-client/tmp/active/legacy-captures" \
    OPENSAGETV_VIBE_BUILD_ENV_ROOT="$manifest" \
    PYTHONPATH="$android/mcp/src" \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONPYCACHEPREFIX="$android/../../workspace/opensagetv-vibe-android-client/tmp/pycache" \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/java/jdk17/bin:/opt/opensagetv-vibe/android-python/bin:$PATH" \
    "$@"
}

logo_environment() {
  env \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/opensagetv-vibe/logo-python/bin:$PATH" \
    "$@"
}

logo_pipeline() {
  logo_environment /opt/opensagetv-vibe/logo-python/bin/python3 \
    "$logo/scripts/logo_pipeline.py" "$@" --android-root "$android"
}

logo_build_install() {
  logo_pipeline all
}

android_prepare() {
  logo_build_install
  android_environment python3 "$android/scripts/repair_dev_gradle.py" --workspace "$android"
}

android_command() {
  local action="$1"
  shift
  android_environment bash "$android/docker/entrypoint.sh" "$action" "$@"
}

android_info() {
  validate_environment
  echo "default_java=$(java -version 2>&1 | head -1)"
  echo "android_java=$(/opt/java/jdk17/bin/java -version 2>&1 | head -1)"
  echo "android_legacy_java=$(/opt/java/jdk8/bin/java -version 2>&1 | head -1)"
  echo "android_sdk_root=$ANDROID_SDK_ROOT"
  android_environment /opt/android-sdk/cmdline-tools/latest/bin/sdkmanager --list_installed \
    | grep -E '^(  )?(build-tools;29\.0\.2|build-tools;36\.0\.0|ndk;21\.0\.6113669|platform-tools|platforms;android-(29|36))([[:space:]]|$)'
  /opt/android-sdk/platform-tools/adb version | head -2
  echo "android_bundletool=$(/opt/java/jdk17/bin/java -jar "$BUNDLETOOL_JAR" version)"
  echo "smbclient=$(smbclient --version)"
  echo "dvd_authoring_dvdauthor=$(dvdauthor --version 2>&1 | head -1)"
  echo "dvd_authoring_spumux=$(spumux --version 2>&1 | head -1)"
  echo "dvd_authoring_imagemagick=$(convert -version 2>&1 | head -1)"
  echo "dvd_authoring_font=$(fc-match 'DejaVu Sans' | head -1)"
  logo_environment python3 -c 'import importlib.metadata as m; print("logo_cairosvg=" + m.version("CairoSVG")); print("logo_pillow=" + m.version("Pillow"))'
  android_environment python3 -c 'import importlib.metadata as m; import mcp; print("android_mcp=" + m.version("mcp"))'
  echo 'android_toolchain=PASS'
}

run_android_suite() {
  mkdir -p "$manifest/../../workspace/opensagetv-vibe-build-env/output/test-results"
  {
    android_prepare
    android_command test
    android_command validate
    android_command build
    android_command bundle
    test -s "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.apk"
    test -s "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.apk.sha256"
    test -s "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.aab"
    test -s "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.apks"
    test -s "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-release-candidate.aab"
    echo 'ANDROID CLIENT SUITE PASSED'
  } | tee "$manifest/../../workspace/opensagetv-vibe-build-env/output/test-results/android-client.log"
}

android_clean() {
  if [[ -x "$android/source/dev/gradlew" ]]; then
    android_environment bash -c "cd '$android/source/dev' && ./gradlew --no-daemon clean"
  fi
  rm -f \
    "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.apk" \
    "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.apk.sha256" \
    "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.aab" \
    "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.aab.sha256" \
    "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.apks" \
    "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.apks.sha256" \
    "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-release-candidate.aab" \
    "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-release-candidate.aab.sha256"
}

ffmpeg_target() {
  local id="$1" key="$2" target="/opt/sagetv/targets/$2"
  rm -rf /opt/ct-ng /opt/ffbuild
  ln -s "$target/ct-ng" /opt/ct-ng
  ln -s "$target/ffbuild" /opt/ffbuild
  # shellcheck disable=SC1090
  source "$target/env.sh"
  export PATH="/opt/ct-ng/bin:$PATH" PKG_CONFIG_LIBDIR=/opt/ffbuild/lib/pkgconfig:/opt/ffbuild/share/pkgconfig
  cd "$fm"
  bash code/docker/build_target_unified.sh "$id"
}

run_mim_suite() {
  cd "$fm"
  mkdir -p "$fm/../../workspace/opensagetv-vibe-ffmpeg-mim/output/test-results"
  {
    bash code/mim/tests/run_init_tests.sh
    bash code/mim/tests/run_mim_tests.sh
    python3 code/mim/tests/run_plugin_runtime_tests.py
    bash code/mim/tests/run_media_tests.sh
  } | tee "$fm/../../workspace/opensagetv-vibe-ffmpeg-mim/output/test-results/non-android-suite.log"
}

package_mim_plugin_runtime() {
  cd "$fm"
  local version
  version="$(sed -n 's/^VERSION=//p' release.properties 2>/dev/null || true)"
  if [[ -z "$version" ]]; then
    version="$(grep -Eo 'v?[0-9]+\.[0-9]+\.[0-9]+' code/mim/sagetv_ffmpeg_mim.cpp | head -1 | sed 's/^v//')"
  fi
  : "${version:?Unable to determine MIM version}"
  python3 code/tools/package_sagetv_plugin_runtime.py --target linux-x64 --version "$version"
  python3 code/tools/package_sagetv_plugin_runtime.py --target windows-x64 --version "$version"
  python3 code/mim/tests/run_plugin_runtime_tests.py
}

runtime_stage() {
  python3 "$container/scripts/stage-stock-core.py"
  python3 "$manifest/scripts/prepare-stock-references.py"
}

runtime_images() {
  python3 "$container/buildJava11Gpu.py" build --target production --image "$production_image"
}

runtime_image_status() {
  docker image inspect "$production_image" --format 'image={{.Id}} source={{index .Config.Labels "org.opencontainers.image.source"}} stock={{index .Config.Labels "org.sagetv.core.flavor"}}'
  echo 'Rebuild only for Docker/system-library changes, not client/plugin updates.'
}

runtime_test() {
  mkdir -p "$manifest/../../workspace/opensagetv-vibe-build-env/output/test-results"
  python3 "$container/sagetv-server-java11-gpu/tests/runtime.py" --image "$production_image" \
    --runner-container "${HOSTNAME:?}" --output "$manifest/../../workspace/opensagetv-vibe-build-env/output/test-results/stock-runtime-$(date -u +%Y%m%dT%H%M%S)-$$.json"
}

runtime_update_package() {
  echo 'Component-copy installation is retired. Use SageTV plugin manager.' >&2
  return 2
}

runtime_update_test() {
  runtime_update_package
}

release_package() {
  echo 'The custom-Core bundle is retired. Clients/plugins release independently; upstream maintains GPU Docker publication.' >&2
  return 2
}

declare -a report_rows=()
current_stage=""
report="$manifest/../../workspace/opensagetv-vibe-build-env/output/BUILD_REPORT.md"

add_result() {
  report_rows+=("$1|$2")
}

write_report() {
  local status="$1" rc="${2:-0}" release_path="not assembled" opendct="not run" android_apk="not built"
  [[ ! -s "$manifest/../../workspace/opensagetv-vibe-build-env/output/RELEASE_PATH" ]] || release_path="$(cat "$manifest/../../workspace/opensagetv-vibe-build-env/output/RELEASE_PATH")"
  [[ ! -s "$manifest/../../workspace/opensagetv-vibe-build-env/output/test-results/opendct-live.status" ]] || opendct="$(cat "$manifest/../../workspace/opensagetv-vibe-build-env/output/test-results/opendct-live.status")"
  if [[ -s "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.apk" ]]; then
    android_apk="$(sha256sum "/workspace/opensagetv-vibe-android-client/output/packages/OpenSageTV-Vibe-Android-Client-debug.apk" | cut -d' ' -f1)"
  fi
  {
    echo '# OpenSageTV Vibe unified build report'
    echo
    echo "$status"
    echo
    echo "- Base: Ubuntu 26.04 (linux/amd64)"
    echo "- Kernel: $(uname -srmo)"
    echo "- GCC: $(gcc --version | head -1)"
    echo "- G++: $(g++ --version | head -1)"
    echo "- Java: $(java -version 2>&1 | head -1)"
    echo "- Android Java: $(/opt/java/jdk17/bin/java -version 2>&1 | head -1)"
    echo "- Android client: $(cat "$android/VERSION")"
    echo "- Android APK SHA-256: $android_apk"
    echo "- Docker client: $(docker --version)"
    echo "- Build environment: ${OPENSAGETV_VIBE_BUILD_ENV_VERSION:-unknown}"
    echo "- FFmpeg: ${SAGETV_FFMPEG_TAG:-unknown} (${SAGETV_FFMPEG_COMMIT:-unknown})"
    echo "- Production image: $production_image"
    echo "- Debug image: $debug_image"
    echo "- Release directory: $release_path"
    echo "- OpenDCT live channel scan: $opendct"
    [[ "$rc" == 0 ]] || echo "- Exit code: $rc"
    echo
    echo '| Component | Result |'
    echo '|---|---|'
    local row label result
    for row in "${report_rows[@]}"; do
      label="${row%%|*}"; result="${row#*|}"
      echo "| $label | $result |"
    done
  } > "$report"
}

handle_error() {
  local rc="$1"
  trap - ERR
  [[ -z "$current_stage" ]] || add_result "$current_stage" FAIL
  write_report 'BUILD FAILED' "$rc"
  echo "BUILD FAILED during: ${current_stage:-unknown stage}" >&2
  exit "$rc"
}

run_stage() {
  current_stage="$1"
  shift
  echo "===== $current_stage ====="
  "$@"
  add_result "$current_stage" PASS
  current_stage=""
}

run_runtime_all() {
  runtime_stage
  runtime_images
  runtime_test
}

configure_safe_directories() {
  local path
  for path in "$core" "$fm" "$ffmpeg_plugin" "$core_mcp" "$web_client" "$xmltv" "$tmdb" "$container" "$logo" "$android" "$sagemc" "$manifest"; do
    [[ -d "$path/.git" ]] || continue
    if ! git config --global --get-all safe.directory 2>/dev/null | grep -Fqx "$path"; then
      git config --global --add safe.directory "$path"
    fi
  done
}

configure_safe_directories
if [[ "$cmd" != help && "$cmd" != shell && "$cmd" != core && "$cmd" != clean && "$cmd" != release && "$cmd" != runtime-update-* ]]; then
  python3 "$manifest/scripts/prepare-stock-references.py"
fi

case "$cmd" in
  core) echo 'Custom Core builds are retired; use official SageTV.' >&2; exit 2 ;;
  ffmpeg-linux) ffmpeg_target linux-x64 linux64 ;;
  ffmpeg-windows) ffmpeg_target windows-x64 win64 ;;
  ffmpeg-info)
    validate_environment
    echo "build_environment=${OPENSAGETV_VIBE_BUILD_ENV_VERSION:-unknown}"
    echo "ffmpeg_toolchain=${OPENSAGETV_VIBE_FFMPEG_TOOLCHAIN:-unknown}"
    echo "ffmpeg_tag=${SAGETV_FFMPEG_TAG:-unknown}"
    echo "ffmpeg_commit=${SAGETV_FFMPEG_COMMIT:-unknown}"
    for key in linux64 win64; do
      test -d "/opt/sagetv/targets/$key/ct-ng"
      test -d "/opt/sagetv/targets/$key/ffbuild"
      echo "$key=PASS"
    done
    docker info --format 'docker_server={{.ServerVersion}}'
    echo 'runtime_container_source=PASS'
    ;;
  test-mim) run_mim_suite ;;
  ffmpeg-runtime-package) package_mim_plugin_runtime ;;
  ffmpeg-plugin-test) cd "$ffmpeg_plugin"; exec bash scripts/test.sh ;;
  ffmpeg-plugin-validate) cd "$ffmpeg_plugin"; exec bash scripts/validate.sh ;;
  ffmpeg-plugin-build) cd "$ffmpeg_plugin"; exec env MIM_REPO_ROOT="$fm" bash scripts/package-dev.sh ;;
  ffmpeg-plugin-all)
    cd "$ffmpeg_plugin"
    bash scripts/test.sh
    bash scripts/validate.sh
    env MIM_REPO_ROOT="$fm" bash scripts/package-dev.sh
    ;;
  web-client-build)
    cd "$web_client"
    bash scripts/build-local.sh
    exec python3 scripts/package-local-plugin.py
    ;;
  web-client-test)
    cd "$web_client"
    bash scripts/build-local.sh
    python3 scripts/package-local-plugin.py
    exec env PATH="/opt/opensagetv-vibe/web-python/bin:$PATH" CHROMIUM_PATH=/usr/local/bin/vibe-chromium TEST_FFMPEG=/usr/bin/ffmpeg RUN_BROWSER_TESTS=0 bash scripts/validate.sh
    ;;
  web-client-validate)
    cd "$web_client"
    bash scripts/build-local.sh
    python3 scripts/package-local-plugin.py
    exec env PATH="/opt/opensagetv-vibe/web-python/bin:$PATH" CHROMIUM_PATH=/usr/local/bin/vibe-chromium TEST_FFMPEG=/usr/bin/ffmpeg RUN_BROWSER_TESTS=0 bash scripts/validate.sh
    ;;
  web-client-all)
    cd "$web_client"
    bash scripts/build-local.sh
    python3 scripts/package-local-plugin.py
    exec env PATH="/opt/opensagetv-vibe/web-python/bin:$PATH" CHROMIUM_PATH=/usr/local/bin/vibe-chromium TEST_FFMPEG=/usr/bin/ffmpeg RUN_BROWSER_TESTS=1 bash scripts/validate.sh
    ;;
  core-mcp-test)
    cd "$core_mcp"
    exec env SAGETV_JAR="$ffmpeg_plugin/../../workspace/opensagetv-vibe-FFmpeg-Plugin/tmp/deps/stock/Sage.jar" python3 scripts/project.py test
    ;;
  core-mcp-validate) cd "$core_mcp"; exec python3 scripts/project.py validate ;;
  core-mcp-build)
    cd "$core_mcp"
    exec env SAGETV_JAR="$ffmpeg_plugin/../../workspace/opensagetv-vibe-FFmpeg-Plugin/tmp/deps/stock/Sage.jar" python3 scripts/project.py package
    ;;
  core-mcp-all)
    cd "$core_mcp"
    exec env SAGETV_JAR="$ffmpeg_plugin/../../workspace/opensagetv-vibe-FFmpeg-Plugin/tmp/deps/stock/Sage.jar" python3 scripts/project.py all
    ;;
  client-extension-test)
    cd "$client_extension"
    exec env SAGETV_JAR="$ffmpeg_plugin/../../workspace/opensagetv-vibe-FFmpeg-Plugin/tmp/deps/stock/Sage.jar" bash scripts/test.sh
    ;;
  client-extension-validate)
    cd "$client_extension"
    exec bash scripts/validate.sh
    ;;
  client-extension-build)
    cd "$client_extension"
    exec env SAGETV_JAR="$ffmpeg_plugin/../../workspace/opensagetv-vibe-FFmpeg-Plugin/tmp/deps/stock/Sage.jar" bash scripts/build.sh
    ;;
  client-extension-package)
    cd "$client_extension"
    env SAGETV_JAR="$ffmpeg_plugin/../../workspace/opensagetv-vibe-FFmpeg-Plugin/tmp/deps/stock/Sage.jar" bash scripts/build.sh
    exec python3 scripts/package.py
    ;;
  client-extension-all)
    cd "$client_extension"
    env SAGETV_JAR="$ffmpeg_plugin/../../workspace/opensagetv-vibe-FFmpeg-Plugin/tmp/deps/stock/Sage.jar" bash scripts/test.sh
    bash scripts/validate.sh
    python3 scripts/package.py
    echo 'PASS: Vibe Client Extension affected build and source gates'
    ;;
  xmltv) cd "$xmltv"; exec bash scripts/build.sh ;;
  tmdb-test) cd "$tmdb"; exec bash scripts/build.sh ;;
  tmdb-validate)
    cd "$tmdb"
    find . -type f \( -name 'tmdb_config.toml' -o -name '*.sqlite3' -o -name '*.sqlite3-wal' -o -name '*.sqlite3-shm' \) \
      -not -path './.deps/*' -not -path './output/*' -print -quit | grep -q . && {
        echo 'ERROR: private TMDB configuration/cache in publishable source' >&2; exit 1; }
    echo 'PASS: no private TMDB configuration/cache in publishable source'
    ;;
  tmdb-build) cd "$tmdb"; exec bash scripts/build.sh ;;
  tmdb-all)
    cd "$tmdb"
    bash /workspace/release-manifest/scripts/dev-entrypoint.sh tmdb-validate
    bash scripts/build.sh
    echo 'PASS: TMDB package is ready for component-only install/update/rollback'
    ;;
  tmdb-consumer-test)
    CORE_SOURCE="$core" TMDB_SOURCE="$tmdb" XMLTV_SOURCE="$xmltv" SAGEMC_SOURCE="$sagemc" \
      exec bash "$manifest/tests/tmdb-consumer-stress.sh"
    ;;
  logo-info)
    validate_environment
    logo_environment python3 -c 'import importlib.metadata as m; print("cairosvg=" + m.version("CairoSVG")); print("pillow=" + m.version("Pillow"))'
    test "$(find "$logo/M_PLUS_Rounded_1c" -maxdepth 1 -type f -name '*.ttf' | wc -l)" = 7
    fc-scan --format 'logo_font=%{family}\n' \
      "$logo/M_PLUS_Rounded_1c/MPLUSRounded1c-ExtraBold.ttf" | head -1
    echo 'logo_toolchain=PASS'
    ;;
  logo-test)
    logo_environment python3 -m unittest discover -s "$logo/tests" -p 'test_*.py' -v
    ;;
  logo-validate) logo_pipeline validate ;;
  logo-build) logo_pipeline build ;;
  logo-install) logo_pipeline install ;;
  logo-all)
    logo_environment python3 -m unittest discover -s "$logo/tests" -p 'test_*.py' -v
    logo_build_install
    ;;
  android-info) android_info ;;
  android-test) android_prepare; android_command test "$@" ;;
  android-validate) android_prepare; android_command validate "$@" ;;
  android-build) android_prepare; android_command build "$@" ;;
  android-bundle) android_prepare; android_command bundle "$@" ;;
  android-bundle-install) android_command bundle-install "$@" ;;
  android-all) run_android_suite ;;
  android-mcp) android_command mcp "$@" ;;
  sagemc-test) cd "$sagemc"; exec env SAGETV_CORE_ROOT="$core" bash scripts/test.sh "$@" ;;
  sagemc-validate) cd "$sagemc"; exec env SAGETV_CORE_ROOT="$core" bash scripts/validate.sh "$@" ;;
  sagemc-build) cd "$sagemc"; exec env SAGETV_CORE_ROOT="$core" bash scripts/build.sh "$@" ;;
  sagemc-all)
    cd "$sagemc"
    env SAGETV_CORE_ROOT="$core" bash scripts/test.sh "$@"
    env SAGETV_CORE_ROOT="$core" bash scripts/build.sh "$@"
    ;;
  runtime-stage) runtime_stage ;;
  runtime-images) runtime_images ;;
  runtime-image-status) runtime_image_status ;;
  runtime-test) runtime_test ;;
  runtime-update-package) runtime_update_package "$@" ;;
  runtime-update-test) runtime_update_test "$@" ;;
  release) release_package ;;
  runtime-all) run_runtime_all ;;
  clean)
    echo 'Blanket deletion is retired. Use guarded retirement; preserve active evidence and rollback.' >&2
    exit 2
    ;;
  all)
    mkdir -p "$manifest/../../workspace/opensagetv-vibe-build-env/output/test-results"
    rm -f "$report" "$manifest/../../workspace/opensagetv-vibe-build-env/output/CORE_BUILD_REPORT.md" "$manifest/../../workspace/opensagetv-vibe-build-env/output/RELEASE_PATH"
    trap 'handle_error $?' ERR
    run_stage 'Unified environment validation' validate_environment
    run_stage 'Official stock compatibility reference verification' runtime_stage
    run_stage 'FFmpeg/MIM Linux x64 build' ffmpeg_target linux-x64 linux64
    run_stage 'FFmpeg/MIM Windows x64 build' ffmpeg_target windows-x64 win64
    run_stage 'MIM lifecycle and media-integrity tests' run_mim_suite
    run_stage 'MIM SageTV plugin runtime packages' package_mim_plugin_runtime
    run_stage 'Stock-server FFmpeg Standard plugin and STVi' bash -c "cd '$ffmpeg_plugin' && bash scripts/test.sh && bash scripts/validate.sh && MIM_REPO_ROOT='$fm' bash scripts/package-dev.sh"
    run_stage 'Stock-server Core MCP Standard plugin' bash -c "cd '$core_mcp' && SAGETV_JAR='$ffmpeg_plugin/../../workspace/opensagetv-vibe-FFmpeg-Plugin/tmp/deps/stock/Sage.jar' python3 scripts/project.py all"
    run_stage 'Stock-server Web Client plugin' bash -c "cd '$web_client' && bash scripts/build-local.sh && python3 scripts/package-local-plugin.py && PATH='/opt/opensagetv-vibe/web-python/bin:$PATH' CHROMIUM_PATH=/usr/local/bin/vibe-chromium TEST_FFMPEG=/usr/bin/ffmpeg RUN_BROWSER_TESTS=1 bash scripts/validate.sh"
    run_stage 'XMLTV compile, regression tests, and package' bash -c "cd '$xmltv' && bash scripts/build.sh"
    run_stage 'Reusable TMDB service compile, cache/HTTP tests, and package' bash -c "cd '$tmdb' && bash scripts/build.sh"
    run_stage 'SageMC Studio graph tests, validation, and package' bash -c "cd '$sagemc' && SAGETV_CORE_ROOT='$core' bash scripts/test.sh && SAGETV_CORE_ROOT='$core' bash scripts/build.sh"
    run_stage 'Simultaneous SageMC/XMLTV shared-TMDB adapter stress' \
      env CORE_SOURCE="$core" TMDB_SOURCE="$tmdb" XMLTV_SOURCE="$xmltv" SAGEMC_SOURCE="$sagemc" \
      bash "$manifest/tests/tmdb-consumer-stress.sh"
    run_stage 'Android client tests, validation, deterministic APK/AAB builds, and bundletool checks' run_android_suite
    run_stage 'Runtime artifact staging and integrity' runtime_stage
    run_stage 'Production and debug runtime image builds' runtime_images
    run_stage 'Clean runtime, restart soak, discovery, XMLTV, OpenDCT, and cleanup validation' runtime_test
    # Clients/plugins publish independently; no custom-Core or seeded bundle.
    write_report 'BUILD PASSED'
    trap - ERR
    echo 'BUILD PASSED'
    ;;
  shell) exec bash "$@" ;;
  help|*)
    echo 'Commands: all core core-mcp-test core-mcp-validate core-mcp-build core-mcp-all ffmpeg-linux ffmpeg-windows ffmpeg-info test-mim ffmpeg-runtime-package ffmpeg-plugin-test ffmpeg-plugin-validate ffmpeg-plugin-build ffmpeg-plugin-all web-client-test web-client-validate web-client-build web-client-all xmltv tmdb-test tmdb-validate tmdb-build tmdb-all tmdb-consumer-test logo-info logo-test logo-validate logo-build logo-install logo-all android-info android-test android-validate android-build android-bundle android-bundle-install android-all android-mcp sagemc-test sagemc-validate sagemc-build sagemc-all runtime-stage runtime-images runtime-image-status runtime-test runtime-update-package runtime-update-test release runtime-all clean shell'
    ;;
esac
