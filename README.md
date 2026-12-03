# MT4 Strategy Panel（MQL4 多策略管理面板）

一个 MetaTrader 4（MT4）MQL4 面板 EA，用可视化面板管理多条策略：选择因子类型、方向、出场方式，配置手数 / 魔数，并通过 CSV 文件持久化配置。纯原生 MQL4、无 DLL，已在 MetaEditor 编译通过（0 错误 0 警告）。

## 收录版本（Versions）

| 文件 | 说明 |
| --- | --- |
| `StrategyPanel.mq4` | 模块化分区版：按 `===== 模块 =====` 分区组织，便于后续把各模块剪切到同名 `.mqh` 分层库；含策略列表、因子选择、方向、出场方式与 CSV 持久化。 |
| `StrategyPanel2.mq4` | 增强版：全变量统一 `ddgl_` 前缀、全行中文注释；主面板 + 可拖动配置子面板，列数与配置项更完整。 |

## 策略因子与规则（Factors & Rules）

- **因子类型（factor）**：均线交叉（MA cross）、RSI 水平（RSI level）、突破（breakout）、MACD。
- **方向（direction）**：做多（long）、做空（short）、双向（both）。
- **出场方式（exit）**：止损（SL）、止盈+止损（TP/SL）、移动止损（trail）、时间（time）、反手（reverse）。
- **持久化**：配置写入 `StrategyPanel.csv`，重新加载后恢复。

## 界面适配（UI）

- 基准字号输入参数，所有尺寸以字号为基准。
- 自动 DPI 缩放开关；高 DPI 屏幕按比例适配。
- 面板可见策略行数可调，超出部分滚动查看。

## 使用方法（Usage）

1. 将对应 `.mq4` 复制到 MT4 数据目录的 `MQL4/Experts/` 下。
2. 在 MetaEditor 中编译，把 EA 挂到图表。
3. 在面板中增删策略、选择因子与方向，配置保存到 CSV。

## 环境要求（Requirements）

- MetaTrader 4 终端
- MQL4 编译器（MetaEditor 4）
- 纯原生 MQL4，**无 DLL 依赖**

## 风险声明（Disclaimer）

本仓库为面板与策略管理的学习研究示例，不构成任何投资建议。交易存在亏损风险，实盘前请在策略测试器中充分回测并自行承担风险。

## 许可证（License）

MIT License，详见 [LICENSE](LICENSE)。
