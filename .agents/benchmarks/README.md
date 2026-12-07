# Benchmark 方案与成绩

研究者首次启用 benchmark 时，在 `.agents/benchmarks/<bench>/` 建立方案，复制训练与评测模板。

## 每个 bench 的文件

| 文件 | 内容 |
|---|---|
| [training.md](templates/training.md) | 任务、更新步数、batch、预计训练时间，以及数据与选模规则 |
| [evaluation.md](templates/evaluation.md) | 任务与环境配置、seed、episode 数、步数上限、部署和计分规则 |
| `results.md` | 取得正式成绩后创建，表格使用「版本」「成绩」两列 |

## 确定公平方案

1. 查阅相关论文及对应版本的官方 baseline，核对训练数据、预算和评测协议。采用官方默认值时，填写实际取值或引用固定版本的配置。
2. 在聊天中与研究者确认比较基线、固定条件和实验变量，再填写训练与评测表。只做评测时，训练页记录权重来源或已有配方，预算填 `N/A`。
3. 后续实验沿用已确认的配置和评测样本。协议调整经研究者确认，旧成绩保留原口径。逐 episode 的样本、结果和实际权重版本保存在运行产物中。

## 上游协议参考

以下取值用于核对所选的上游版本与赛道。

| Benchmark | 配置与口径 | 官方来源 |
|---|---|---|
| RoboTwin 2.0 | 排行榜用 `demo_clean` 每任务 50 条示范训练。`demo_clean` 和 `demo_randomized` 各评测 100 回合/任务。分别记录训练数据、评测 `task_config` 和两种场景的成绩。 | [排行榜设置](https://robotwin-platform.github.io/leaderboard) · [评测入口](https://robotwin-platform.github.io/doc/usage/xpolicylab.html) |
| LIBERO | 记录 suite、`task_id`、`init_states` 文件及索引。终身学习还要记录 `task_order_index`。官方评测配置示例为 `n_eval: 20`、`max_steps: 600`。 | [评测入口](https://github.com/Lifelong-Robot-Learning/LIBERO/blob/master/libero/lifelong/evaluate.py) · [默认配置](https://github.com/Lifelong-Robot-Learning/LIBERO/blob/master/libero/configs/eval/default.yaml) |
| RoboDojo | 完整仿真评测示例用 `--seed` 依次取 `0`、`1`、`2`，`--eval-num native` 按任务配置逐 seed 跑 25 或 50 回合。记录布局与任务变体。Generalization 汇总时合并原任务和对应的 `_random` 变体。 | [完整评测](https://robodojo-benchmark.com/doc/usage/quick-evaluation/#complete-evaluation) · [汇总规则](https://robodojo-benchmark.com/doc/usage/quick-evaluation/#benchmark-rules) |
| RoboCasa365 | 记录训练数据集组合、评测任务集和场景 split（`pretrain` / `target`）。官方协议每任务评测 50 个场景，v1.0.1 将回合步数上限延长至原来的 1.5 倍。排行榜按 Atomic-Seen、Composite-Seen、Composite-Unseen 报告成绩。 | [训练与评测协议](https://github.com/robocasa/robocasa/blob/main/docs/benchmarking/benchmarking_overview.md) · [排行榜](https://github.com/robocasa-benchmark/leaderboard) |
