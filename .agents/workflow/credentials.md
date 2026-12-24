# 机器首次配置

日常只需[加载环境](machines.md#加载环境)。Mac 默认沿用已有 Git 认证和 Clash，通常无需配置。

【首次使用时确认：远端执行机的 HTTP 代理地址是什么？已有环境配置可沿用。】

每台机器单独使用 Git 忽略的 `.agents/credentials.env`，已有文件沿用。首次克隆可在远端临时目录用 `env.sh` 加载 Git 凭据和代理，克隆后将配置移入仓库的 `.agents/` 再补充其他服务。

```sh
(umask 077 && cp -n .agents/credentials.env.example .agents/credentials.env)
```

研究者按[模板](../credentials.env.example)填写原始值，不加引号或 `export`。同机工作区可用 `AGENT_CREDENTIALS_FILE` 指向已有文件的绝对路径。

远端使用自定义 Codex 供应商时，成对填写 `CODEX_API_KEY` 和 `CODEX_BASE_URL`，供应商需支持 Responses API。见[CLI 和 Python 调用示例](machines.md#常用服务)。

仅在可信 shell 加载。排错只检查字段是否设置，不输出凭据或完整环境。
