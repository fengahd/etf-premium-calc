///|
/// 命令行演示：用一组真实场景数字演示计算库。
/// 数字为示例（中韩半导体 ETF 513310 于 2026-12-25 的收盘价与净值），
/// 仅用于演示计算方法，不构成任何投资建议。
fn main {
  let price = 3.481
  let nav = 3.2130
  let rate = @lib.premium_rate(price, nav)
  println("=== ETF 溢价率与回本计算演示 ===")
  println("市价 \{price} 元，净值 \{nav} 元")
  println(
    "溢价率：\{@lib.format_percent(rate)}（水平：\{@lib.premium_level(rate)}）",
  )
  let drop = @lib.premium_reversion_drop(price, nav, 0.0)
  println(
    "若净值不变、溢价回落到 0，市价对应下跌空间：\{@lib.format_percent(drop)}（纯算术关系，非预测）",
  )
  println("")
  let account = 10000.0
  let gap = 7000.0
  let target = account + gap
  println(
    "账户 \{account} 元，距离回本还差 \{gap} 元，目标 \{target} 元",
  )
  println(
    "全仓回本所需涨幅：\{@lib.format_percent(@lib.breakeven_gain(account, target))}",
  )
  println(
    "只用一半资金回本所需涨幅：\{@lib.format_percent(@lib.breakeven_gain_partial(account, gap, 0.5))}",
  )
  println("")
  let amount = 10000.0
  let fee_rate = 0.00005
  let min_fee = 0.1
  println(
    "做 T 测算：投入 \{amount} 元，费率万分之 0.5，最低收费 \{min_fee} 元",
  )
  println(
    "往返费用：\{@lib.t_trade_round_trip_cost(amount, fee_rate, min_fee)} 元",
  )
  println(
    "盈亏平衡最小价差：\{@lib.format_percent(@lib.t_trade_breakeven_spread(amount, fee_rate, min_fee))}",
  )
  let profit = @lib.t_trade_net_profit(amount, 3.40, price, fee_rate, min_fee)
  println("示例：3.40 买入、\{price} 卖出，净收益约 \{profit} 元")
}
