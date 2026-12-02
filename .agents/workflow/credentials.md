# 服务凭据

服务凭据放置在 `.agents/credentials.env`。研究者参照模板手动填写需要的字段，使用 UTF-8 编码，每行写成 `变量名=值`，等号后的文本按原样读取。凭据文件由 `.agents/.gitignore` 排除，同一机器上的独立工作区可复用这份文件。 [凭据模板](../credentials.env.example)

## 按需加载

Agent 以 `python3 .agents/with-credentials.py 变量名 -- 命令及参数` 调用需要认证的命令。多个变量名用空格分开。加载器只从凭据文件注入指定字段，通过环境变量传给目标命令。字段缺失或为空时，加载器只提示要填写的字段名。

Agent 通过加载器使用凭据，排错时只查看字段名。目标命令能读取收到的凭据，应选用可信的认证客户端或项目入口。凭据文件的访问权限由系统决定，拥有文件读取权限的 Agent 仍可直接读取文件。

GitHub CLI 直接读取 `GH_TOKEN`。经 HTTPS 同步私有仓库时，可在该次 Git 命令中使用 `gh` 作为凭据助手。先按[网络约定](machines.md#网络与代理)设置代理，再运行命令。

```sh
python3 .agents/with-credentials.py GH_TOKEN -- git \
  -c credential.https://github.com.helper= \
  -c 'credential.https://github.com.helper=!gh auth git-credential' pull --ff-only
```

ModelScope、Hugging Face 和 W&B 按凭据模板加载对应字段。项目代码需要显式传入令牌时，从进程环境读取。远端训练在 tmux 会话内调用加载器并启动项目入口。

同机独立工作区可在运行加载器时用 `AGENT_CREDENTIALS_FILE` 指定已登记项目代码目录下的凭据文件绝对路径。
