# 机器使用

## 加载环境

在仓库根目录，每个 Bash 或 Zsh（含 SSH 和 tmux 会话）加载一次[环境](../env.sh)，随后直接运行命令。凭据和代理自动生效。

```sh
source .agents/env.sh
```

macOS 仅同步 Git 仓库。安装、下载、服务访问、测试和实验都在远端完成。

## 常用服务

加载成功后按下表调用，无需设置代理或在命令中传入密钥。下载示例中的 `ORG/NAME`、`REV` 和 `DIR` 分别替换为仓库 ID、指定版本和远端目标目录。

| 任务 | 调用方式 | 认证与配置 |
|---|---|---|
| 同步 GitHub 仓库 | `git pull --ff-only`，本机提交后用 `git push` | 已有 Git 认证或 `GH_TOKEN` |
| 从 [ModelScope](https://github.com/modelscope/modelscope/blob/master/docs/source/command.md#download) 下载 | `modelscope download --model ORG/NAME --revision REV --local_dir DIR`，下载数据集时将 `--model` 换成 `--dataset` | 按需读取 `MODELSCOPE_API_TOKEN` |
| 从 [Hugging Face](https://huggingface.co/docs/huggingface_hub/guides/cli#hf-download) 下载 | `hf download ORG/NAME --revision REV --local-dir DIR`，下载数据集时追加 `--repo-type dataset` | 按需读取 `HF_TOKEN` |
| 记录 W&B 指标 | 在[训练](training.md)入口调用 `wandb.init()` | `WANDB_API_KEY`，镜像地址自动设置 |
| 用 Codex CLI 执行任务 | `codex exec "任务描述"` | [项目入口](../bin/codex)自动传入供应商配置 |
| 在 Python 中直接调用供应商 API | 按下方示例初始化 [OpenAI 客户端](https://github.com/openai/openai-python#usage) | 显式读取 `CODEX_API_KEY` 和 `CODEX_BASE_URL` |

```python
import os
from openai import OpenAI

client = OpenAI(
    api_key=os.environ["CODEX_API_KEY"],
    base_url=os.environ["CODEX_BASE_URL"],
)

def ask_model(model_id, prompt):
    return client.responses.create(model=model_id, input=prompt).output_text
```

## 远端 GPU 机器

【首次使用时确认：本项目可用的远端 GPU 主机有哪些？逐台记录 SSH 入口和项目代码目录的绝对路径。】

“所有机器”仅指本节列出的机器。分配设备时不得抢占正在运行的任务。

当机器在一段时间内的平均 GPU 利用率低于 50% 时，防木马保护机制会自动断开连接。**正常工作时，尽量让已分配的 GPU 保持满负荷运行。**

- **正式训练**使用研究者为本次任务指定的机器。先看 [CURRENT](../CURRENT.md) 中的有效分配，尚未指定时再问。
- **临时 GPU 测试**由 Agent 从清单中选用空闲资源，无需另行询问。设备选择权限不包含[研究实验授权](README.md#实验授权与预算)。

## GPU 持续训练测试

**本项目已分配的 GPU 一旦空闲，Agent 就立即运行 [DiT_training/train.py](../../DiT_training/train.py)。** 首次接入、接手机器和每项任务结束时都要逐卡检查，确保空闲卡及时开始持续训练。每张卡用一个独立的 tmux 会话，在仓库根目录用项目环境启动。以下以 GPU 0 为例，按实际分配替换卡号和会话名。

```sh
tmux new-session -d -s dit-gpu0 -c "$PWD" \
  bash -c 'source .agents/env.sh && exec "$@"' _ \
  env CUDA_VISIBLE_DEVICES=0 "$(command -v python)" -B DiT_training/train.py
```

测试使用一条固定的合成样本持续训练 30 层 DiT。部署信息、步数、损失和吞吐量仅在终端打印，不写入 CURRENT，不保存日志、权重或其他文件，不接入 W&B。

启动训练、评测或临时测试前，核对目标卡上的进程、脚本路径和 tmux 会话。只可自动停止已确认属于本项目的 DiT 持续训练测试，待显存释放后再启动任务。保留其他进程及用途不明的进程。分配到期前停止对应测试。

## 远端运行

1. SSH 连接选定主机，[加载环境](#加载环境)，按[远端运行版本](git.md#远端运行版本)准备代码和配置。新机器先做[首次配置](credentials.md)。
2. 按[环境约定](#环境存储与传输)在目标机准备项目环境，确认该环境可使用分配的 GPU，核对数据、checkpoint 和输出路径，再通过正式入口启动已交办的任务。
3. 在 [CURRENT](../CURRENT.md) 记录主机、运行目录、代码版本、接管入口和产物位置。在远端查看结果，将结论和远端路径写入仓库。数据、权重和运行产物保留在远端。

## 设备与职责

- **训练和评测是否联跑，由研究者决定。** 只交办训练时，按要求交接权重，不自行启动评测。
- 分侧执行时，训练侧交接权重、接口和评测要求。特殊硬件要求写入对应 benchmark 的方案。

## 环境、存储与传输

**使用执行机时，按当前代码版本的依赖要求准备独立的项目隔离环境。** 复用兼容的环境，按需创建环境或补齐依赖。变更会影响在跑任务时，为本次运行另建环境。原生库安装到项目环境或局部解包至工作区。

- 使用目标环境的 `python -m pip`，禁止 `--user` 安装。保留环境入口设置的 `PYTHONNOUSERSITE=1` 和 `PIP_USER=0`。
- 按项目指定的版本和路径下载模型和数据集。优先使用 ModelScope，缺少资源时使用 Hugging Face。
- 数据和 checkpoint 在远端执行机之间直接交接，注明主机和路径，传输成功即可，不校验 SHA-256。
