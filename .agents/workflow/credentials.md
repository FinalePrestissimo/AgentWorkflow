# 机器配置

日常只需在当前 shell [加载环境](machines.md#加载环境)。入口通过 `uname -s` 识别 macOS，无需配置机器角色。本机只配置 Git，在远端执行机上填写实验服务凭据。

## 每台机器配置一次

在仓库根目录用[模板](../credentials.env.example)创建 `.agents/credentials.env`，已有文件直接沿用。该文件已由 [.gitignore](../.gitignore) 排除。

```sh
(umask 077 && cp -n .agents/credentials.env.example .agents/credentials.env)
```

研究者填写需要的字段。使用 UTF-8 编码，每行写 `变量名=值`，等号后的内容按原样读取，不加 `export` 或引号。空值沿用该机已有环境。同机独立工作区可在初始化时将 `AGENT_CREDENTIALS_FILE` 设为原配置文件的绝对路径。

### Git 同步

两端均可使用已有 Git 认证，或填写 `GH_TOKEN` 供 GitHub HTTPS 同步。脚本只设置当前进程树的 Git 配置。macOS 默认使用 Clash 的 `http://127.0.0.1:7897`，可通过文件中的 `HTTPS_PROXY` 或 `HTTP_PROXY` 更换 Git 代理。沿用默认值和已有认证时，本机无需创建配置文件。

### 远端执行

远端在文件中填写该机可达的代理，或沿用登录环境的 HTTP、HTTPS 代理。入口自动导出大小写两套代理变量。

| 字段 | 作用 |
|---|---|
| `HTTP_PROXY` | 该机的 HTTP 代理地址，含协议和端口。默认同时用于 HTTP 和 HTTPS |
| `HTTPS_PROXY` | HTTPS 请求需要单独的代理时填写 |
| `SOCKS_PROXY` | 供 SOCKS 客户端使用 |
| `NO_PROXY` | 额外直连的主机或域名，以逗号分隔。自动合并已有名单和[内置直连项](machines.md#网络与代理) |
| `MODELSCOPE_API_TOKEN`、`HF_TOKEN` | ModelScope 和 Hugging Face 的访问令牌 |
| `WANDB_API_KEY`、`WANDB_PROJECT`、`WANDB_ENTITY` | W&B 认证和项目归属 |

## 凭据保护

加载后的子进程可以读取已配置的凭据。只在可信的项目 shell 中加载，避免输出环境、凭据文件或令牌值。排错时只检查字段是否已设置，缺项时请研究者在该机补填。
