#!/usr/bin/env bash
set -euo pipefail

TIMEOUT_SECONDS="${SMOKE_TIMEOUT_SECONDS:-45}"

PASS_COUNT=0
FAIL_COUNT=0
SKIP_COUNT=0

report() {
  local provider="$1"
  local status="$2"
  local details="$3"
  printf '%-10s %-6s %s\n' "$provider" "$status" "$details"
}

pass() {
  PASS_COUNT=$((PASS_COUNT + 1))
  report "$1" "PASS" "$2"
}

fail() {
  FAIL_COUNT=$((FAIL_COUNT + 1))
  report "$1" "FAIL" "$2"
}

skip() {
  SKIP_COUNT=$((SKIP_COUNT + 1))
  report "$1" "SKIP" "$2"
}

run_openai_compatible() {
  local provider="$1"
  local endpoint="$2"
  local model="$3"
  local auth_mode="$4"
  local key="$5"
  local url="$6"

  if [[ -z "$model" ]]; then
    skip "$provider" "missing model"
    return
  fi

  if [[ "$auth_mode" != "none" && -z "$key" ]]; then
    skip "$provider" "missing API key"
    return
  fi

  local body
  body="$(cat <<JSON
{"model":"$model","messages":[{"role":"user","content":"Reply with exactly: OK"}],"temperature":0,"max_tokens":16}
JSON
)"

  local response
  local curl_exit=0
  local -a headers=(
    -H "Content-Type: application/json"
  )

  case "$auth_mode" in
    bearer)
      headers+=(-H "Authorization: Bearer $key")
      ;;
    api-key)
      headers+=(-H "api-key: $key")
      ;;
    none)
      ;;
    *)
      fail "$provider" "unknown auth mode: $auth_mode"
      return
      ;;
  esac

  set +e
  response="$(curl -sS --max-time "$TIMEOUT_SECONDS" -X POST "$url" "${headers[@]}" -d "$body" 2>&1)"
  curl_exit=$?
  set -e
  if [[ $curl_exit -ne 0 ]]; then
    if [[ "$provider" == "Ollama" && "${SMOKE_REQUIRE_OLLAMA:-0}" != "1" ]]; then
      skip "$provider" "local service unavailable"
      return
    fi
    fail "$provider" "curl failed: $response"
    return
  fi

  if [[ "$response" == *"\"error\""* ]]; then
    if [[ "$provider" == "Ollama" && "${SMOKE_REQUIRE_OLLAMA:-0}" != "1" && "$response" == *"model '"* && "$response" == *"' not found"* ]]; then
      skip "$provider" "model not pulled (set OLLAMA_MODEL or pull model)"
      return
    fi
    fail "$provider" "API error: $(echo "$response" | tr '\n' ' ' | cut -c1-180)"
    return
  fi

  if [[ "$response" == *"OK"* ]]; then
    pass "$provider" "model=$model"
  else
    fail "$provider" "unexpected response: $(echo "$response" | tr '\n' ' ' | cut -c1-180)"
  fi
}

run_anthropic() {
  local endpoint="${ANTHROPIC_ENDPOINT:-https://api.anthropic.com/v1}"
  local model="${ANTHROPIC_MODEL:-claude-opus-4-6}"
  local key="${ANTHROPIC_API_KEY:-}"
  local url="${endpoint%/}/messages"

  if [[ -z "$key" ]]; then
    skip "Anthropic" "missing ANTHROPIC_API_KEY"
    return
  fi

  local body
  body="$(cat <<JSON
{"model":"$model","max_tokens":16,"messages":[{"role":"user","content":"Reply with exactly: OK"}]}
JSON
)"

  local response
  local curl_exit=0
  set +e
  response="$(curl -sS --max-time "$TIMEOUT_SECONDS" -X POST "$url" \
    -H "Content-Type: application/json" \
    -H "x-api-key: $key" \
    -H "anthropic-version: 2023-06-01" \
    -d "$body" 2>&1)"
  curl_exit=$?
  set -e
  if [[ $curl_exit -ne 0 ]]; then
    fail "Anthropic" "curl failed: $response"
    return
  fi

  if [[ "$response" == *"\"error\""* ]]; then
    fail "Anthropic" "API error: $(echo "$response" | tr '\n' ' ' | cut -c1-180)"
    return
  fi

  if [[ "$response" == *"OK"* ]]; then
    pass "Anthropic" "model=$model"
  else
    fail "Anthropic" "unexpected response: $(echo "$response" | tr '\n' ' ' | cut -c1-180)"
  fi
}

echo "Provider smoke checks (timeout=${TIMEOUT_SECONDS}s)"
echo
printf '%-10s %-6s %s\n' "Provider" "Status" "Details"
printf '%-10s %-6s %s\n' "--------" "------" "-------"

OPENAI_ENDPOINT="${OPENAI_ENDPOINT:-https://api.openai.com/v1}"
OPENAI_MODEL="${OPENAI_MODEL:-gpt-4o-mini}"
OPENAI_API_KEY="${OPENAI_API_KEY:-}"
run_openai_compatible "OpenAI" "$OPENAI_ENDPOINT" "$OPENAI_MODEL" "bearer" "$OPENAI_API_KEY" "${OPENAI_ENDPOINT%/}/chat/completions"

GEMINI_ENDPOINT="${GEMINI_ENDPOINT:-https://generativelanguage.googleapis.com/v1beta/openai}"
GEMINI_MODEL="${GEMINI_MODEL:-gemini-2.5-flash}"
GEMINI_API_KEY="${GEMINI_API_KEY:-}"
run_openai_compatible "Gemini" "$GEMINI_ENDPOINT" "$GEMINI_MODEL" "bearer" "$GEMINI_API_KEY" "${GEMINI_ENDPOINT%/}/chat/completions"

OLLAMA_ENDPOINT="${OLLAMA_ENDPOINT:-http://localhost:11434/v1}"
OLLAMA_MODEL="${OLLAMA_MODEL:-llama3.2}"
OLLAMA_API_KEY="${OLLAMA_API_KEY:-}"
run_openai_compatible "Ollama" "$OLLAMA_ENDPOINT" "$OLLAMA_MODEL" "none" "$OLLAMA_API_KEY" "${OLLAMA_ENDPOINT%/}/chat/completions"

DIAL_ENDPOINT="${DIAL_ENDPOINT:-}"
DIAL_MODEL="${DIAL_MODEL:-}"
DIAL_API_KEY="${DIAL_API_KEY:-}"
DIAL_API_VERSION="${DIAL_API_VERSION:-2024-02-01}"
if [[ -z "$DIAL_ENDPOINT" ]]; then
  skip "DIAL" "missing DIAL_ENDPOINT"
else
  run_openai_compatible "DIAL" "$DIAL_ENDPOINT" "$DIAL_MODEL" "api-key" "$DIAL_API_KEY" "${DIAL_ENDPOINT%/}/openai/deployments/${DIAL_MODEL}/chat/completions?api-version=${DIAL_API_VERSION}"
fi

run_anthropic

echo
echo "Summary: PASS=$PASS_COUNT FAIL=$FAIL_COUNT SKIP=$SKIP_COUNT"

if [[ "$FAIL_COUNT" -gt 0 ]]; then
  exit 1
fi
