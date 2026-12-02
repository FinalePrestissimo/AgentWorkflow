# 科研项目 Agent 导读

**这是一个科研项目。** 研究者决定研究方向和实验安排，Agent 协助设计、实现和分析。研究讨论留在聊天中，已确定的长期安排记入[研究计划](.agents/plan/README.md)。Agent 在收到明确的实验指令后启动训练或评测。

## 执行方式

Agent 在本地项目仓库运行，维护代码、配置和文档。**正式训练和评测通过 SSH 在约定的远端 GPU 服务器上执行。** 本地和执行机通过同一个 GitHub 仓库同步。

### 项目初始化

首次接入项目时确认 [GitHub 仓库与同步分支](.agents/workflow/git.md#同步目标)。用到远端服务器的项目在初始化时确认[可用机器和远端代码目录](.agents/workflow/machines.md#远端-gpu-机器)，确定实际访问外网所需的[代理](.agents/workflow/machines.md#网络与代理)。按需创建[服务凭据文件](.agents/workflow/credentials.md)供研究者填写。

通用规则跨项目沿用。遇到 `【首次使用时确认：…】`，**用到再问，就地替换**。研究者已给出答案时直接填写，后续会话沿用。

## 工作流导读

**执行任务前，必须从[工作流导航](.agents/workflow/README.md)找到并阅读本次任务涉及的规范，按规范执行。**

1. 开工或接续时，按 Git 规范[先拉取更新](.agents/workflow/git.md#开工前拉取)，再读 [CURRENT](.agents/CURRENT.md) 核对在跑和待收尾的事项。仓库有更新时按规范[提交并推送](.agents/workflow/git.md#更新后推送)。
2. **发现额外维护事项，先和研究者商量。** 例如以往评测已有成绩但漏记，经同意后优先补登。另开会话时，在 CURRENT 留下原任务的接续点。
3. 进入子目录或其他仓库时，遵循当地适用的 `AGENTS.md`。

研究计划、benchmark 方案与成绩、研究记录等入口见[文档导航](.agents/README.md)。
