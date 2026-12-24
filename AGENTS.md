# 科研项目 Agent 导读

**研究者确定科学问题和本轮范围，Agent 在范围内自主执行。** 按[三层研究记录](.agents/research/README.md)推进工作。文档中的例子只帮助理解原则，既不限定可选方法，也不要求逐项尝试。

- **观点与问题**　研究者从观察中提出问题，Agent 记录观察、洞见和研究动机。
- **研究方案**　Agent 沿指定方向广泛调研，向研究者汇总可选方案，在交办范围内自主试验和组合，用整体效果支持研究者取舍。交办[广义调参](.agents/research/README.md#广义调参)后，保持系统总体输入输出和模块职责分工不变，遵守研究者的明确约束，其余实现均可自主调整。
- **假说与机制**　Agent 自主设计对照，实测内部变化。一条思路难以推进时换个解释检验，证据足以回答问题时及时汇报并收尾。

**研究以回答科学问题为目标。** 不钻研 benchmark 缺陷来提分。负结果和证据不足也可交付。下一轮方向由研究者决定。

**科研监察（可选）**　默认由工作 Agent 独立推进。研究者指定监察 Agent 时，双方按[科研监察](.agents/workflow/supervision.md)平行协作。监察 Agent 从研究者的长期目标出发，结合实验进展和工作 Agent 的看法，把握研究方向，广泛调研文献，独立分析并提出新思路。工作 Agent 主动分享关键进展，按原授权连续推进。

## 开工与交付

1. 必须先从[工作流导航](.agents/workflow/README.md)阅读相关规范，按 Git 规范[拉取更新](.agents/workflow/git.md#开工前拉取)，再读 [CURRENT](.agents/CURRENT.md)。进入子目录或其他仓库时遵循当地的 `AGENTS.md`。
2. **本机（macOS）只维护和同步 Git 仓库。** 每个新 shell 在仓库根目录先执行 `source .agents/env.sh`，脚本自动识别 macOS。安装依赖、访问 W&B 等实验服务、下载模型和数据集、处理数据及运行测试均经 SSH 在[远端执行机](.agents/workflow/machines.md)完成。
3. **研究者明确授权后才在远端启动训练或评测。** 按授权和预算连续推进，无需逐组请示。
4. 本地与执行机通过同一 GitHub 仓库同步。更新后在本地[提交并推送](.agents/workflow/git.md#更新后推送)。发现额外维护事项先与研究者商量，另开会话前在 CURRENT 留下接续点。

## 项目初始化

确认 [GitHub 仓库和分支](.agents/workflow/git.md#同步目标)。使用远端时确认[机器和代码目录](.agents/workflow/machines.md#远端-gpu-机器)，按[机器配置](.agents/workflow/credentials.md)一次性配置代理和服务凭据。

遇到 `【首次使用时确认：…】`，用到再问，就地替换。已有答案直接沿用。其他入口见[文档导航](.agents/README.md)。
