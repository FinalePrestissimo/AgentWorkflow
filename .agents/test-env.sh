#!/usr/bin/env bash
# 仅检查环境和 Git 配置。两个分支都使用隔离目录和假凭据，不连接任何服务。
set -eu
work=$(mktemp -d)
trap 'rm "$work/env.sh" "$work/credentials.env" && rmdir "$work"' EXIT
cp "$(dirname "$0")/env.sh" "$work/"
cd "$work"
cat > credentials.env <<'EOF'
GH_TOKEN=git-test
WANDB_API_KEY=test$literal=value
MODELSCOPE_API_TOKEN=modelscope-test
HF_TOKEN=hf-test
HTTP_PROXY=http://proxy.invalid:8888
NO_PROXY=cluster.invalid,localhost
EOF

for shell in bash zsh; do
    command -v "$shell" >/dev/null || continue
    for system in Darwin Linux; do
        env -i PATH="$PATH" HOME="$work" TEST_SYSTEM="$system" \
            GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 \
            GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=test.existing GIT_CONFIG_VALUE_0=yes \
            WANDB_BASE_URL=https://old.invalid WANDB_HTTPS_PROXY=http://old.invalid \
            WANDB_API_KEY=old HF_TOKEN=old MODELSCOPE_API_TOKEN=old \
            NO_PROXY=first.invalid no_proxy=second.invalid https_proxy=http://old.invalid \
            "$shell" -euc '
                uname() { printf "%s\n" "$TEST_SYSTEM"; }
                source ./env.sh
                original=$NO_PROXY
                source ./env.sh
                [[ $NO_PROXY == "$original" && $no_proxy == "$NO_PROXY" ]]
                [[ $HTTPS_PROXY == "$https_proxy" && -z ${WANDB_HTTPS_PROXY:-} ]]
                [[ $GIT_CONFIG_COUNT == 4 && $(git config test.existing) == yes ]]
                [[ $(git config --get-urlmatch http.proxy https://github.com) == http://proxy.invalid:8888 ]]
                [[ $(printf "url=https://github.com/test/repo\n\n" | git credential fill) == *password=git-test* ]]
                if printf "url=https://other.invalid\n\n" | git credential fill >/dev/null 2>&1; then exit 1; fi

                if [[ $TEST_SYSTEM == Darwin ]]; then
                    [[ -z ${HF_TOKEN:-}${MODELSCOPE_API_TOKEN:-}${WANDB_API_KEY:-}${WANDB_BASE_URL:-} ]]
                    [[ $WANDB_MODE == disabled && $HF_HUB_OFFLINE == 1 && $GIT_LFS_SKIP_SMUDGE == 1 ]]
                    [[ $NO_PROXY == localhost,127.0.0.1,::1 && $https_proxy == http://127.0.0.1:0 ]]
                else
                    [[ $WANDB_BASE_URL == https://api.bandw.top && $WANDB_API_KEY == "test\$literal=value" ]]
                    [[ $HF_TOKEN == hf-test && $MODELSCOPE_API_TOKEN == modelscope-test ]]
                    [[ $https_proxy == http://proxy.invalid:8888 && $http_proxy == "$https_proxy" ]]
                    for host in api.bandw.top modelscope.cn first.invalid second.invalid cluster.invalid; do
                        [[ ,$no_proxy, == *,"$host",* ]]
                    done
                    [[ $no_proxy != *github.com* && $no_proxy != *huggingface.co* ]]
                fi
            '
        printf '%s %s OK\n' "$shell" "$system"
    done
done
