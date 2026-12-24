#!/usr/bin/env bash
# 仅检查环境和 Git 配置。两个分支都使用隔离目录和假凭据，不连接任何服务。
set -eu
work=$(mktemp -d)
cleanup_env_check() {
    rm "$work/env.sh" "$work/credentials.env" "$work/partial.env" "$work/bin/codex" "$work/mock/codex" "$work/mock/uname"
    rmdir "$work/bin" "$work/mock" "$work"
}
trap cleanup_env_check EXIT
mkdir "$work/bin" "$work/mock"
cp "$(dirname "$0")/env.sh" "$work/"
cp "$(dirname "$0")/bin/codex" "$work/bin/"
cd "$work"
cat > mock/uname <<'EOF'
#!/bin/sh
echo "$TEST_SYSTEM"
EOF
cat > mock/codex <<'EOF'
#!/usr/bin/env bash
set -eu
[[ $CODEX_API_KEY == codex-test && $CODEX_BASE_URL == https://provider.invalid/v1 ]]
[[ $* != *codex-test* && $2 == 'model_provider="agent_workflow"' ]]
[[ $4 == *"base_url='$CODEX_BASE_URL'"* && $4 == *"env_key='CODEX_API_KEY'"* ]]
[[ $# == 6 && $5 == exec && $6 == "test prompt" ]]
EOF
chmod +x mock/codex mock/uname
printf 'CODEX_BASE_URL=https://other.invalid/v1\n' > partial.env
cat > credentials.env <<'EOF'
GH_TOKEN=git-test
CODEX_API_KEY=codex-test
CODEX_BASE_URL=https://provider.invalid/v1
WANDB_API_KEY=test$literal=value
MODELSCOPE_API_TOKEN=modelscope-test
HF_TOKEN=hf-test
HTTP_PROXY=http://proxy.invalid:8888
NO_PROXY=cluster.invalid,localhost
EOF

for shell in bash zsh; do
    command -v "$shell" >/dev/null || continue
    for system in Darwin Linux; do
        env -i PATH="$work/mock:$PATH" HOME="$work" TEST_SYSTEM="$system" \
            GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 \
            GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=test.existing GIT_CONFIG_VALUE_0=yes \
            WANDB_BASE_URL=https://old.invalid WANDB_HTTPS_PROXY=http://old.invalid \
            WANDB_API_KEY=old HF_TOKEN=old MODELSCOPE_API_TOKEN=old \
            CODEX_API_KEY=old CODEX_BASE_URL=https://old.invalid OPENAI_API_KEY=old \
            NO_PROXY=first.invalid no_proxy=second.invalid https_proxy=http://old.invalid \
            "$shell" -euc '
                source ./env.sh
                original=$NO_PROXY
                original_path=$PATH
                source ./env.sh
                [[ $PATH == "$original_path" ]]
                [[ $NO_PROXY == "$original" && $no_proxy == "$NO_PROXY" ]]
                [[ $HTTPS_PROXY == "$https_proxy" && -z ${WANDB_HTTPS_PROXY:-} ]]
                [[ $GIT_CONFIG_COUNT == 4 && $(git config test.existing) == yes ]]
                [[ $(git config --get-urlmatch http.proxy https://github.com) == http://proxy.invalid:8888 ]]
                [[ $(printf "url=https://github.com/test/repo\n\n" | git credential fill) == *password=git-test* ]]
                if printf "url=https://other.invalid\n\n" | git credential fill >/dev/null 2>&1; then exit 1; fi

                if [[ $TEST_SYSTEM == Darwin ]]; then
                    [[ -z ${CODEX_API_KEY:-}${CODEX_BASE_URL:-}${OPENAI_API_KEY:-} ]]
                    [[ $PIP_NO_INDEX == 1 && $UV_OFFLINE == 1 && $(command -v codex) -ef mock/codex ]]
                    [[ -z ${HF_TOKEN:-}${MODELSCOPE_API_TOKEN:-}${WANDB_API_KEY:-}${WANDB_BASE_URL:-} ]]
                    [[ $WANDB_MODE == disabled && $HF_HUB_OFFLINE == 1 && $GIT_LFS_SKIP_SMUDGE == 1 ]]
                    [[ $NO_PROXY == localhost,127.0.0.1,::1 && $https_proxy == http://127.0.0.1:0 ]]
                else
                    [[ $(command -v codex) -ef bin/codex ]]
                    codex exec "test prompt"
                    if CODEX_API_KEY="" codex exec "test prompt" 2>/dev/null; then exit 1; fi
                    if CODEX_BASE_URL="https://provider.invalid/?key=bad" codex exec "test prompt" 2>/dev/null; then exit 1; fi
                    [[ $WANDB_BASE_URL == https://api.bandw.top && $WANDB_API_KEY == "test\$literal=value" ]]
                    [[ $HF_TOKEN == hf-test && $MODELSCOPE_API_TOKEN == modelscope-test ]]
                    [[ $https_proxy == http://proxy.invalid:8888 && $http_proxy == "$https_proxy" ]]
                    for host in api.bandw.top modelscope.cn first.invalid second.invalid cluster.invalid; do
                        [[ ,$no_proxy, == *,"$host",* ]]
                    done
                    [[ $no_proxy != *github.com* && $no_proxy != *huggingface.co* ]]
                    AGENT_CREDENTIALS_FILE="$PWD/partial.env"
                    source ./env.sh
                    [[ -z $CODEX_API_KEY && $CODEX_BASE_URL == https://other.invalid/v1 ]]
                fi
            '
        printf '%s %s OK\n' "$shell" "$system"
    done
done
