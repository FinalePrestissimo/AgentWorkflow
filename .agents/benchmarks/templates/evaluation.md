# `<benchmark>` 评测协议

- **研究问题与证据范围**　〈希望检验什么能力？哪些任务、场景或样本未参与开发？哪些捷径也可能得到高分？〉
- **数据用途**　〈分别标明开发、验证和正式测试清单及重叠情况。正式测试不参与调参或选模。〉

| task name | suite / split / task_config | eval seed / 初始状态 | episodes / task | max_steps / episode |
|---|---|---|---:|---:|
| `<task name / suite>` | `<suite、split、场景配置>` | `<seed 清单或初始状态、布局清单>` | `<单任务回合总数>` | `<每回合环境控制步数>` |

- 同一设置可按 suite 合并一行，注明任务清单。各任务的 episode 数或上限不同时，逐任务填写或引用固定版本的逐任务配置。
- `episodes / task` 填该任务在本行设置下用于计分的总回合数，并注明各 seed 或场景的回合数。例如 3 个 seed 各跑 25 回合，填 `75（25 × 3）`。
- 按官方脚本抽样时，写明采样或筛选规则，并保存实际计分的 seed、初始状态索引或布局 ID。
- `max_steps / episode` 以环境控制步计，注明初始化等待步数及其计入方式。按时间限制的协议注明秒数。

## 评测配置

| 关键字 | 值 | 填写说明 |
|---|---|---|
| `environment` | | 评测赛道（含仿真 / 真机）、benchmark 版本或 commit、仿真器版本、机器人型号、场景和资产版本、随机化配置。 |
| `eval_config` | | 评测入口、评测与部署代码 commit、配置及覆盖参数。 |
| `checkpoint` | | 权重来源或[训练方案](training.md)中的选模规则。每次运行记录实际权重版本及 checkpoint step 或 ID。 |
| `observation` | | 策略可用的输入、相机视角、分辨率、RGB / depth / proprioception，以及指令或 prompt 的来源与采样方式。注明仅供评测器使用的信息。 |
| `action` | | 控制方式（关节 / 末端等）、动作归一化、控制频率、预测的 action chunk 长度和每次推理后实际执行的步数。 |
| `policy_seed` | | 推理有随机性时记录策略随机种子和相关采样参数。 |
| `success_criteria` | | 成功条件、提前终止条件、超时如何计分，以及适用时的阶段分。 |
| `aggregation` | | 主指标、分组方式和 seed、任务、split 的汇总顺序。注明按任务等权或按 episode 汇总。 |

评测完成后按预定的任务和样本清单核对覆盖情况。 [补测与成绩](../../workflow/evaluation.md#补测与成绩)
