# `<benchmark>` 训练方案

| task name | steps | 卡数 × 每卡 bs × grad accu | 预计训练时间 |
|---|---:|---|---|
| `<task name / suite>` | `<优化器更新次数>` | `<卡数>` × `<每卡 bs>` × `<grad accu>` | `<小时 / seed>` |

- 按独立训练配置逐行填写，任务使用官方名称或 ID。联合训练用 suite 名或任务清单，整次训练共用一行预算。
- `steps` 是优化器更新次数。`grad accu` 是每次更新累积的 microbatch 数。每卡一个数据并行副本时，三项乘积为有效 global batch size。
- 预计训练时间按单个 seed 的墙钟耗时填写，注明 GPU 型号、吞吐依据，以及是否包含验证和 checkpoint 保存。缺少估算依据时填 `待估`。

## 训练配置

| 关键字 | 值 | 填写说明 |
|---|---|---|
| `baseline` | | 对照基线、来源与训练方式（单任务、联合训练、顺序学习等）。顺序学习记录任务顺序。 |
| `dataset` | | 数据集版本、训练和验证 split、每任务示范数。混合数据时记录各来源及采样比例。 |
| `init_checkpoint` | | 初始权重版本或 `scratch`，微调时注明可训练模块。 |
| `model_version` | | 所训练模型版本号。 |
| `selection` | | 允许调整的参数和范围、验证数据、指标与选模规则。固定配方时注明使用哪个 checkpoint。正式测试不参与选择。 |
