# Bash / Zsh，在执行命令的 shell 中 source .agents/env.sh
_agent_workflow_git_config() {
    local n=${GIT_CONFIG_COUNT:-0}
    export "GIT_CONFIG_KEY_$n=$1" "GIT_CONFIG_VALUE_$n=$2" GIT_CONFIG_COUNT=$((n + 1))
}

_agent_workflow_load_env() {
    local system script file line key value http= https= socks= extra= git_proxy
    local codex_key= codex_url= bin
    system=$(uname -s) || return 1
    local -a remote_env
    remote_env=(PYTHONNOUSERSITE=1 PIP_USER=0)
    if [[ -n ${ZSH_VERSION:-} ]]; then
        script=${(%):-%x}
    else
        script=${BASH_SOURCE[0]}
    fi
    if [[ -n ${AGENT_CREDENTIALS_FILE:-} ]]; then
        file=$AGENT_CREDENTIALS_FILE
        if [[ $file != /* || ! -f $file ]]; then
            printf '%s\n' 'AGENT_CREDENTIALS_FILE 需要指向已有文件的绝对路径。' >&2
            return 1
        fi
    else
        file="$(dirname "$script")/credentials.env"
    fi

    # 按原样读取白名单字段，不执行配置文件中的内容。
    if [[ -e $file ]]; then
        if [[ ! -f $file || ! -r $file ]]; then
            printf '%s\n' '无法读取机器配置，请检查文件权限。' >&2
            return 1
        fi
        while IFS= read -r line || [[ -n $line ]]; do
            line=${line#$'\xef\xbb\xbf'}
            line=${line%$'\r'}
            [[ $line == *=* ]] || continue
            key=${line%%=*}
            value=${line#*=}
            [[ -n $value ]] || continue
            case "$key" in
                GH_TOKEN) export GH_TOKEN="$value" ;;
                HTTP_PROXY|http_proxy) http=$value ;;
                HTTPS_PROXY|https_proxy) https=$value ;;
            esac
            [[ $system == Darwin ]] && continue
            case "$key" in
                SOCKS_PROXY|socks_proxy) socks=$value ;;
                NO_PROXY|no_proxy) extra="$extra,$value" ;;
                CODEX_API_KEY) codex_key=$value ;;
                CODEX_BASE_URL) codex_url=$value ;;
                MODELSCOPE_API_TOKEN|HF_TOKEN|WANDB_API_KEY|WANDB_PROJECT|WANDB_ENTITY)
                    remote_env+=("$key=$value") ;;
            esac
        done < "$file" || return 1
    fi

    local direct=localhost,127.0.0.1,::1
    unset WANDB_HTTP_PROXY WANDB_HTTPS_PROXY WANDB__PROXIES WANDB_X_PROXIES WANDB_PROXIES
    if [[ $system == Darwin ]]; then
        # 仅 GitHub 的 Git HTTPS 请求走 Clash。其他遵循代理变量的请求止于回环地址。
        git_proxy=${https:-${http:-http://127.0.0.1:7897}}
        http=http://127.0.0.1:0
        https=$http
        unset SOCKS_PROXY socks_proxy HF_TOKEN HUGGING_FACE_HUB_TOKEN HUGGINGFACE_HUB_TOKEN MODELSCOPE_API_TOKEN
        unset WANDB_API_KEY WANDB_BASE_URL WANDB_PROJECT WANDB_ENTITY WANDB_IDENTITY_TOKEN_FILE
        unset CODEX_API_KEY CODEX_BASE_URL OPENAI_API_KEY OPENAI_BASE_URL
        export WANDB_MODE=disabled HF_HUB_OFFLINE=1 HF_DATASETS_OFFLINE=1 GIT_LFS_SKIP_SMUDGE=1
        export PIP_NO_INDEX=1 UV_OFFLINE=1
    else
        if [[ -z $http && -z $https ]]; then
            http=${http_proxy:-${HTTP_PROXY:-}}
            https=${https_proxy:-${HTTPS_PROXY:-}}
        fi
        http=${http:-$https}
        https=${https:-$http}
        if [[ -z $https ]]; then
            printf '%s\n' '请先在远端机器配置中填写 HTTP_PROXY。' >&2
            return 1
        fi
        git_proxy=$https
        if [[ -n $socks ]]; then
            export socks_proxy="$socks" SOCKS_PROXY="$socks"
        fi
        export "${remote_env[@]}" WANDB_BASE_URL=https://api.bandw.top
        direct+=,api.bandw.top,bandw.top,.bandw.top,modelscope.cn,.modelscope.cn,modelscope.com,.modelscope.com
        local entries="${NO_PROXY:-},${no_proxy:-},$extra," host
        while [[ -n $entries ]]; do
            host=${entries%%,*}
            entries=${entries#*,}
            host=${host//[[:space:]]/}
            if [[ -n $host && ,$direct, != *,"$host",* ]]; then
                direct+=",$host"
            fi
        done

        # 文件中的供应商地址和密钥只成对使用，避免把旧会话的密钥发给新供应商。
        if [[ -n $codex_key || -n $codex_url ]]; then
            export CODEX_API_KEY="$codex_key" CODEX_BASE_URL="$codex_url"
        fi
        if [[ -n ${CODEX_BASE_URL:-} || -n $codex_key ]]; then
            bin=$(CDPATH= cd "$(dirname "$script")/bin" && pwd -P) || return 1
            if [[ :$PATH: != *":$bin:"* ]]; then
                export PATH="$bin:$PATH"
            fi
        fi
    fi
    export NO_PROXY="$direct" no_proxy="$direct"
    export http_proxy="$http" HTTP_PROXY="$http" https_proxy="$https" HTTPS_PROXY="$https"
    export all_proxy="$http" ALL_PROXY="$http"

    # Git 配置只对当前 shell 及其子进程生效。令牌不出现在 URL、命令行或 Git 配置中。
    if [[ ${GIT_CONFIG_COUNT:-0} == *[!0-9]* ]]; then
        printf '%s\n' 'GIT_CONFIG_COUNT 格式错误。' >&2
        return 1
    fi
    local proxy_key=http.https://github.com.proxy helper=credential.https://github.com.helper
    if [[ $(git config --get "$proxy_key" 2>/dev/null) != "$git_proxy" ]]; then
        _agent_workflow_git_config "$proxy_key" "$git_proxy"
    fi
    if [[ -n ${GH_TOKEN:-} ]]; then
        local auth='!f() { if test "$1" = get; then printf "username=x-access-token\npassword=%s\n" "$GH_TOKEN"; fi; }; f'
        if [[ $(git config --get "$helper" 2>/dev/null) != "$auth" ]]; then
            _agent_workflow_git_config "$helper" ''
            _agent_workflow_git_config "$helper" "$auth"
        fi
    fi
}

# 避免 shell 跟踪打印凭据，加载结束后恢复调用方的跟踪设置。
_agent_workflow_source() {
    local flags=$- result=0
    set +x
    _agent_workflow_load_env || result=$?
    unset -f _agent_workflow_git_config _agent_workflow_load_env _agent_workflow_source
    if [[ $flags == *x* ]]; then set -x; fi
    return "$result"
}
_agent_workflow_source
