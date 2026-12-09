#!/usr/bin/env bash
# 速く結果が返る検査（作業の近くで、何度でも動かします）
# Codex にも作業の終わりに実行させます。ネットワークを使わずに動きます
set -uo pipefail
cd "$(git rev-parse --show-toplevel)"
export PATH="$HOME/.local/bin:$PATH"
# Codex のサンドボックスの中ではホームの下に書けないため、semgrep の設定とログを一時フォルダに置く
tmp_semgrep=$(mktemp -d)
export SEMGREP_SETTINGS_FILE="$tmp_semgrep/settings.yml" SEMGREP_LOG_FILE="$tmp_semgrep/semgrep.log" SEMGREP_ENABLE_VERSION_CHECK=0
fail=0

echo "== 1/3 秘密情報の検査（betterleaks）"
betterleaks dir app --no-banner --redact --config .betterleaks.toml || fail=1

echo "== 2/3 危ない書き方の検査（semgrep、ルールは scripts/semgrep-rules.yml）"
semgrep scan --quiet --error --metrics=off --config scripts/semgrep-rules.yml app || fail=1

echo "== 3/3 テスト（pytest）"
if [ -d app/tests ]; then
  (cd app && python3 -m pytest -q) || fail=1
else
  echo "app/tests がありません。docs/testing.md に沿ってテストを書いてください"; fail=1
fi

if [ "$fail" -ne 0 ]; then echo "検査に失敗した項目があります"; exit 1; fi
echo "すべての検査を通りました"
