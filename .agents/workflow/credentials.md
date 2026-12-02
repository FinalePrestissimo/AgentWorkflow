# 服务凭据

服务凭据放置在 `.agents/credentials.env`。研究者手动填写需要的字段，每行写成 `变量名=值`，值直接填在等号后。凭据文件由 `.agents/.gitignore` 排除，同一机器上的独立工作区可复用这份文件。

## 按需加载

Agent 执行需要认证的命令时，从 `.agents/credentials.env` 读取指定字段，注入命令的环境变量。多个字段用空格分开。缺少字段时请研究者在该文件填写，凭据值只在执行进程中使用。

GitHub CLI 直接读取 `GH_TOKEN`。经 HTTPS 同步私有仓库时，可在该次 Git 命令中使用 `gh` 作为凭据助手。先按[网络约定](machines.md#网络与代理)设置代理，再运行命令。

```sh
python3 .agents/with-credentials.py GH_TOKEN -- git \
  -c credential.https://github.com.helper= \
  -c 'credential.https://github.com.helper=!gh auth git-credential' pull --ff-only
```

ModelScope、Hugging Face 和 W&B 按所用客户端加载表中的字段。项目代码需要显式传入令牌时，从进程环境读取。远端训练在 tmux 会话内调用加载器并启动项目入口。

同机独立工作区可在运行加载器时用 `AGENT_CREDENTIALS_FILE` 指定已登记项目代码目录下的凭据文件绝对路径。
