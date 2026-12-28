# etf_premium_calc — ETF 溢价率与回本计算库

用 [MoonBit](https://www.moonbitlang.cn/) 写的纯计算开源库，解决跨境 ETF
（如中韩半导体 ETF）投资者每天都要手算的几个问题：溢价率多高、溢价回归
会跌多少、回本需要涨多少、做 T 的费用和盈亏平衡价差是多少。

> 本项目只做数据计算和风险教育，不提供任何买卖建议，不预测涨跌，
> 不接任何交易接口。

## 功能

| 函数 | 说明 |
| --- | --- |
| `premium_rate(price, nav)` | 溢价率 = (市价 − 净值) / 净值，负数表示折价 |
| `premium_reversion_drop(price, nav, target)` | 净值不变、溢价回归到目标值时市价的下跌空间（纯算术关系） |
| `premium_level(rate)` | 溢价水平分级：折价 / 正常 / 偏高 / 高 / 极高 |
| `breakeven_gain(current, target)` | 回本所需涨幅，如 10000 → 17000 元需要 70% |
| `breakeven_gain_partial(total, gap, fraction)` | 只用一部分资金弥补缺口时这部分需要的涨幅 |
| `recovery_progress(initial_gap, remaining_gap)` | 回本进度（0~1） |
| `trade_fee(amount, fee_rate, min_fee)` | 单边费用 = max(金额 × 费率, 最低收费) |
| `t_trade_round_trip_cost(...)` | 做 T 一买一卖往返总费用 |
| `t_trade_breakeven_spread(...)` | 做 T 盈亏平衡所需的最小价差涨幅 |
| `t_trade_net_profit(amount, buy, sell, ...)` | 做 T 净收益测算（扣双边费用） |
| `position_value(shares, price)` | 持仓市值 |
| `format_percent(rate)` | 小数比率格式化为百分比字符串，如 `0.0834 -> "8.34%"` |
| `iopv_premium_rate(price, iopv)` | IOPV 口径溢价率（盘中实时参考净值） |
| `premium_gap_nav_vs_iopv(price, nav, iopv)` | 净值口径与 IOPV 口径溢价之差，净值滞后时为正 |
| `premium_percentile(current, history)` | 当前溢价在历史序列中的百分位（0~1） |
| `premium_median(history)` | 历史溢价中位数 |
| `shares_for_amount(amount, price, lot)` | 整手约束下可买份额（向下取整） |
| `leftover_cash(amount, price, lot)` | 整手买入后剩余现金 |
| `t_trade_net_profit_lot(...)` | 整手约束下的做 T 净收益 |
| `trade_fee_tiered(amount, min_fee)` | 阶梯费率单边费用（示例档位） |
| `fee_saving_tiered(amount, flat_rate, min_fee)` | 阶梯费率相对固定费率省下的费用 |
| `days_to_breakeven(gain, daily_return)` | 按固定日收益复利回本所需交易日数 |
| `required_daily_return(gain, days)` | 指定天数内回本所需的平均日收益率 |
| `demo_report(price, nav, account, gap)` | 参数化文本测算报告，CLI 演示复用 |

所有比率均以小数表示（`0.0834` 表示 8.34%）。价格、净值、金额须为正数，
不满足时返回 `0.0`。

## 快速开始

安装 MoonBit 工具链（Linux / macOS）：

```bash
curl -fsSL https://cli.moonbitlang.com/install/unix.sh | bash
```

运行演示：

```bash
moon run cmd/main
```

运行测试：

```bash
moon test
```

## 演示输出

示例数字取自中韩半导体 ETF（513310）2026-12-25 收盘价 3.481 元、
净值 3.2130 元，仅用于演示计算方法：

```text
=== ETF 溢价率与回本计算演示 ===
市价 3.481 元，净值 3.213 元
溢价率：8.34%（水平：极高）
若净值不变、溢价回落到 0，市价对应下跌空间：7.70%（纯算术关系，非预测）

账户 10000 元，距离回本还差 7000 元，目标 17000 元
全仓回本所需涨幅：70.00%
只用一半资金回本所需涨幅：140.00%

做 T 测算：投入 10000 元，费率万分之 0.5，最低收费 0.1 元
往返费用：1 元
盈亏平衡最小价差：0.01%
示例：3.40 买入、3.481 卖出，净收益约 237.22338235294097 元
```

## 测试

`calc_test.mbt` 包含 13 个黑盒测试，覆盖溢价率（含折价与无效输入）、
溢价回归下跌空间、分级边界、回本涨幅、部分仓位涨幅、回本进度夹取、
最低收费、做 T 费用/平衡价差/净收益（含平价卖出只亏费用）、格式化等场景。

```text
$ moon test
Total tests: 13, passed: 13, failed: 0.
```

## 项目结构

```text
etf-premium-calc/
├── moon.mod            # 模块配置
├── moon.pkg            # 库包配置
├── calc.mbt            # 全部计算函数
├── calc_test.mbt       # 单元测试（13 个）
├── cmd/main/
│   ├── main.mbt        # 命令行演示入口
│   └── moon.pkg
├── README.md
└── LICENSE
```

## 后续计划

- 支持 IOPV（盘中参考净值）口径的溢价率计算与多口径对比
- 溢价率历史序列统计（均值、百分位）
- 整手（100 份）约束下的做 T 份额与费用精确测算
- 发布到 mooncakes.io 供其他 MoonBit 项目引用

## 许可证

MIT

## 使用场景

1. **盘中看溢价**：市价与 IOPV 算实时溢价，再和历史百分位对比，
   判断当前溢价在历史上处于什么位置。
2. **下单前算账**：整手约束下能买多少份、剩多少现金、做 T 价差
   至少要多少才覆盖费用。
3. **回本规划**：缺口对应全仓/半仓所需涨幅，折算成每天需要多少
   收益、按假设日收益要多少个交易日，把目标量化。
4. **费用对比**：固定费率与阶梯费率在不同成交额下的差额。

## 版本

- v0.2.0：新增 IOPV 口径、溢价百分位/中位数、整手约束、阶梯费率、
  回本天数估算与参数化演示报告，测试扩充至 20+ 个。
- v0.1.0：溢价率、溢价回归、回本涨幅、做 T 成本测算与 CLI 演示。
