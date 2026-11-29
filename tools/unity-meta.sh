#!/bin/sh
# src/OrdoMemory (UPM パッケージ) の .meta を生成・検査する。
# git で入れたパッケージは読み取り専用で Unity が .meta を作れないため、リポジトリに同梱する必要がある。
#
#   tools/unity-meta.sh          足りない .meta を生成し、対応するファイルが無い .meta を削除する
#   tools/unity-meta.sh --check  過不足があれば一覧を出して失敗する (CI 用)
set -eu

cd "$(dirname "$0")/.."
package=src/OrdoMemory
check=false
[ "${1:-}" = "--check" ] && check=true

guid() {
    od -An -tx1 -N16 /dev/urandom | tr -d ' \n'
}

importer() {
    case "$1" in
        *.cs) printf 'MonoImporter:\n  externalObjects: {}\n  serializedVersion: 2\n  defaultReferences: []\n  executionOrder: 0\n  icon: {instanceID: 0}\n' ;;
        *.asmdef) printf 'AssemblyDefinitionImporter:\n  externalObjects: {}\n' ;;
        */package.json) printf 'PackageManifestImporter:\n  externalObjects: {}\n' ;;
        *.md | *.txt | *.json | *.xml) printf 'TextScriptImporter:\n  externalObjects: {}\n' ;;
        *) printf 'DefaultImporter:\n  externalObjects: {}\n' ;;
    esac
    printf '  userData: \n  assetBundleName: \n  assetBundleVariant: \n'
}

assets=$(git ls-files --cached --others --exclude-standard -- "$package" | grep -v '\.meta$' | sort -u)
dirs=$(printf '%s\n' "$assets" | xargs -n1 dirname | grep -v "^$package\$" | sort -u)
failed=false

for path in $assets $dirs; do
    [ -e "$path.meta" ] && continue
    case "$path" in
        *.dll)
            # Generator などの DLL は RoslynAnalyzer ラベルやプラットフォーム設定が必要なため自動生成しない
            echo "missing (write by hand): $path.meta"
            failed=true
            continue
            ;;
    esac
    if $check; then
        echo "missing: $path.meta"
        failed=true
        continue
    fi
    {
        printf 'fileFormatVersion: 2\nguid: %s\n' "$(guid)"
        if [ -d "$path" ]; then
            printf 'folderAsset: yes\n'
            importer "$path/"
        else
            importer "$path"
        fi
    } > "$path.meta"
    echo "created: $path.meta"
done

for meta in $(git ls-files --cached --others --exclude-standard -- "$package" | grep '\.meta$'); do
    [ -e "${meta%.meta}" ] && continue
    if $check; then
        echo "orphan: $meta"
        failed=true
    else
        rm "$meta"
        echo "removed: $meta"
    fi
done

if $failed; then
    $check && echo "run tools/unity-meta.sh to fix" >&2
    exit 1
fi
