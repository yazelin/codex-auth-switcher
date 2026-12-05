#!/usr/bin/env bash
# 共享登入檔是別的帳號時，換帳號不能把它存進 current 指的帳號（2026-12-05 yaze-us 被蓋成另一個帳號的分身）。
# 用法：tests/cx-save-identity-guard.sh [cx 路徑]
CX="${1:-$(dirname "$0")/../bin/cx}"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
jwt() { local p; p="$(printf '{"sub":"%s","https://api.openai.com/auth":{"chatgpt_account_id":"%s","chatgpt_user_id":"%s"}}' "$2" "$1" "$2" | base64 -w0 | tr '+/' '-_' | tr -d '=')"; printf 'e30.%s.sig' "$p"; }
auth() { printf '{"tokens":{"account_id":"%s","id_token":"%s","refresh_token":"%s"}}\n' "$1" "$(jwt "$1" "$2")" "$3"; }
mkdir -p "$T/profiles/alice" "$T/profiles/bob" "$T/profiles/carol" "$T/home"
auth ws-a user-a ra > "$T/profiles/alice/auth.json"
auth ws-b user-b rb > "$T/profiles/bob/auth.json"
auth ws-a user-c rc > "$T/profiles/carol/auth.json"   # 同工作區、不同人
printf '#!/bin/sh\nexit 0\n' > "$T/fakecodex"; chmod +x "$T/fakecodex"
# 這台機器上可能有真的 codex 在跑；測試用自己的暫存家目錄，daemon 也只看暫存目錄，不會動到真的。
export CX_PROFILES_DIR="$T/profiles" CX_CODEX_HOME="$T/home" CX_CODEX_BIN="$T/fakecodex" CX_ALLOW_ACTIVE_CODEX=1
bad=0; check() { if [ "$1" = "$2" ]; then echo "OK: $3"; else echo "FAIL: $3（得到 $1）"; bad=1; fi; }
rb() { jq -r .tokens.refresh_token "$T/profiles/$1/auth.json"; }

# 1. current=bob，但共享檔是 alice 的登入 → 換到 carol 時 bob 不能被蓋
echo bob > "$T/profiles/current"; cp "$T/profiles/alice/auth.json" "$T/home/auth.json"
"$CX" use carol >/dev/null 2>"$T/err1"
check "$(rb bob)" rb "共享檔是別人的登入時，不覆蓋 current 帳號"
grep -q "different account" "$T/err1"; check $? 0 "有印出警告"

# 2. 同一個人的登入（權杖刷新過）照常存回
echo bob > "$T/profiles/current"; auth ws-b user-b rb2 > "$T/home/auth.json"
"$CX" use alice >/dev/null 2>&1
check "$(rb bob)" rb2 "同一個人刷新過的權杖照常存回"

# 3. 同工作區不同人也算不同帳號
echo carol > "$T/profiles/current"; cp "$T/profiles/alice/auth.json" "$T/home/auth.json"
"$CX" use bob >/dev/null 2>&1
check "$(rb carol)" rc "同工作區、不同使用者不覆蓋"
exit "$bad"
