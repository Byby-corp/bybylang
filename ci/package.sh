#!/usr/bin/env bash
set -euo pipefail

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
nimble_cmd=(nimble --legacy -y --nimbleDir:"$work/nimble")
version=$("${nimble_cmd[@]}" dump --json | python3 -c 'import json,sys; print(json.load(sys.stdin)["version"])')
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ || "${RELEASE_VERSION:-$version}" != "$version" ]]; then
    echo "Set the workflow run-name to the numeric version in the Nimble manifest." >&2
    exit 1
fi
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) target=linux-x86_64 ;;
    Darwin-x86_64) target=macos-x86_64 ;;
    Darwin-arm64) target=macos-arm64 ;;
    *) echo "Unsupported platform" >&2; exit 1 ;;
esac

name="bybylang-$version"
src="$work/$name-nimble"
native="$work/$name-$target"
mkdir -p dist "$native" "$src"
# Build from the same tracked sources that ship in the Nimble archive.
git archive HEAD -- . ':!ci' ':!.github' | tar -xf - -C "$src"
printf 'Based on https://github.com/byby-corp/bybylang\nVersion %s\nCommit %s\n' \
    "$version" "$(git rev-parse HEAD)" > "$src/BUILD.txt"
if [[ "$target" == linux-x86_64 ]]; then
    tar -czf "dist/$name-nimble.tar.gz" -C "$work" "$name-nimble"
fi

export PATH="$work/nimble/bin:$PATH"
(cd "$src" && "${nimble_cmd[@]}" install)
installed=$(cd "$work" && "${nimble_cmd[@]}" path bybylang)
# getAppDir() locates the runtime and GPU sources next to the compiler.
cp -R "$installed/." "$native/"
rm -f "$native/nimblemeta.json"
cp "$src/BUILD.txt" "$src/readme.md" "$native/"
tar -czf "dist/$name-$target.tar.gz" -C "$work" "$name-$target"

cd "$work"
"$native/bybylang" --help
export BYBYLANG_NIMCACHE="$work/cache"
printf 'print 42\n' > hello.bybylang
"$native/bybylang" "$work/hello.bybylang" --aot="$work/hello" --quiet
test "$("$work/hello")" = 42
mkdir -p "$native/tests"
for test in t_shared_library t_object_file; do
    cp "$src/tests/$test.nim" "$native/tests/"
    nim c -r --hints:off --nimcache:"$work/$test-cache" -o:"$work/$test" "$native/tests/$test.nim"
done
