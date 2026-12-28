///|
/// 命令行演示：参数化调用计算库，可换任意市价/净值/账户数字。
/// 示例为中韩半导体 ETF 513310 于 2026-12-25 的收盘价与净值，
/// 仅演示计算方法，不构成任何投资建议。
fn main {
  println("=== ETF 溢价率与回本计算演示 ===")
  println(@lib.demo_report(3.481, 3.2130, 10000.0, 7000.0))
  println("")
  println("--- 换一组数字（市价 1.05、净值 1.00、账户 5000、缺口 1000）---")
  println(@lib.demo_report(1.05, 1.00, 5000.0, 1000.0))
  println("")
  let amount = 10000.0
  println(
    "做 T 测算：投入 \{amount} 元，往返费用 \{@lib.t_trade_round_trip_cost(amount, 0.00005, 0.1)} 元，" +
    "盈亏平衡最小价差 \{@lib.format_percent(@lib.t_trade_breakeven_spread(amount, 0.00005, 0.1))}",
  )
  println(
    "整手约束：\{amount} 元按 3.481 元可买 \{@lib.shares_for_amount(amount, 3.481, 100)} 份，" +
    "剩余现金 \{@lib.leftover_cash(amount, 3.481, 100)} 元",
  )
}
