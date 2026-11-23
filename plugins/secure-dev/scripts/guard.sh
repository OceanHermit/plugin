#!/usr/bin/env bash
# secure-dev プラグインの PreToolUse フック（Bash / Write / Edit の前に毎回呼ばれる）
#
#  止める（exit 2）:
#   - .env・秘密鍵・サービスアカウント JSON を作る・書き換える
#   - 強制プッシュ（git push --force / -f）
#   - ネットのスクリプトをそのまま実行（curl ... | bash など）
#   - git commit / git push の前のセキュリティチェックが NG
#  ユーザーに確認する（permissionDecision: ask）:
#   - パッケージの追加（npm / pnpm / yarn / pip / npx など）
#   - スキル・MCP・プラグインの追加
#   - rm -rf、git reset --hard、git clean -f
#
# exit 2 で止めると、stderr の内容が Claude に返る。
input=$(cat)

ask() {
  local reason="$1"
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"%s"}}\n' "$reason"
  exit 0
}
deny() { echo "$1" >&2; exit 2; }

tool=$(echo "$input" | grep -oE '"tool_name"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed -E 's/.*"([^"]*)"$/\1/')
cmd=$(echo "$input" | grep -oE '"command"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' | head -1)

# ---- 1. 秘密情報のファイルを作らない（Write / Edit） ------------------------
if echo "$input" | grep -qiE '"file_path"[[:space:]]*:[[:space:]]*"[^"]*(/|\\\\)(\.env(\.[a-z]+)?|id_rsa|id_ed25519|credentials\.json|[^"/]*service[-_]?account[^"/]*\.json|[^"/]*firebase-adminsdk[^"/]*\.json|[^"/]*\.(pem|key|p12|pfx))"'; then
  if ! echo "$input" | grep -qE '\.env\.example"'; then
    deny "secure-dev: 秘密情報のファイル（.env・鍵・サービスアカウント JSON）はリポジトリ内に作らない。必要ならユーザーに手元で作ってもらい、.gitignore で除外すること。"
  fi
fi

[ "$tool" = "Bash" ] || exit 0

# ---- 2. 危ないコマンド ---------------------------------------------------
if echo "$cmd" | grep -qE 'git[[:space:]]+push[^|;&]*[[:space:]](--force([^-]|$)|-f([[:space:]]|$)|--force-with-lease)'; then
  deny "secure-dev: 強制プッシュは禁止（履歴を消してしまう）。どうしても必要なら、ユーザーが自分で行う。"
fi
if echo "$cmd" | grep -qE '(curl|wget)[^|]*\|[[:space:]]*(sudo[[:space:]]+)?(ba|z)?sh'; then
  deny "secure-dev: ネットのスクリプトをそのまま実行しない（中身を読んでから、ファイルに保存して実行する）。"
fi
if echo "$cmd" | grep -qE '(^|[;&|[:space:]"])(npm|pnpm|yarn|bun)[[:space:]]+(i|install|add)([[:space:]]|"|$)|(^|[;&|[:space:]"])(pip3?|uv[[:space:]]+pip|poetry)[[:space:]]+(install|add)|(^|[;&|[:space:]"])(npx|pnpx|bunx)[[:space:]]'; then
  ask "secure-dev: パッケージを入れる前に確認。実在する公式のものか（AI が作った偽の名前ではないか）、出たばかりの版ではないかを確かめる。"
fi
if echo "$cmd" | grep -qE 'claude[[:space:]]+(mcp[[:space:]]+add|plugin[[:space:]]+(install|i|marketplace[[:space:]]+add))'; then
  ask "secure-dev: スキル・MCP・プラグインを追加する前に確認。野良のものは入れない。"
fi
if echo "$cmd" | grep -qE 'rm[[:space:]]+-[a-zA-Z]*r[a-zA-Z]*f|rm[[:space:]]+-[a-zA-Z]*f[a-zA-Z]*r|git[[:space:]]+reset[[:space:]]+--hard|git[[:space:]]+clean[[:space:]]+-[a-zA-Z]*f'; then
  ask "secure-dev: まとめて消す操作。何が消えるかを確かめてから。"
fi

# ---- 3. git commit / git push の前にセキュリティチェック -------------------
if echo "$cmd" | grep -qE 'git[[:space:]]+(-[^"]*[[:space:]]+)?(commit|push)'; then
  # コマンドが実際に走る場所（サブエージェントの作業コピーなど）で調べる
  cwd=$(echo "$input" | grep -oE '"cwd"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed -E 's/^"cwd"[[:space:]]*:[[:space:]]*"(.*)"$/\1/')
  cd_target=$(echo "$cmd" | grep -oE '"command"[[:space:]]*:[[:space:]]*"cd[[:space:]]+[^ ;&|"]+' | sed -E 's/.*cd[[:space:]]+//')
  [ -n "$cd_target" ] && [ -d "$cd_target" ] && cwd="$cd_target"
  root=$(cd "${cwd:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null)
  [ -n "$root" ] || exit 0
  # リポジトリに専用のチェックがあればそれを、なければプラグインのものを使う
  check="$root/scripts/security-check.sh"
  [ -f "$check" ] || check="${CLAUDE_PLUGIN_ROOT}/scripts/security-check.sh"
  [ -f "$check" ] || exit 0
  out=$(cd "$root" && bash "$check" 2>&1)
  if [ $? -ne 0 ]; then
    echo "$out" >&2
    echo "" >&2
    deny "secure-dev: 公開前セキュリティチェックで止めた。上の問題を直してからコミット/プッシュすること。誤検知ならユーザーに相談し、了承を得て .security-allow に書く。チェックを無効化・回避してはいけない。"
  fi
fi
exit 0
