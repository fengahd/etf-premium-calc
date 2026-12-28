///|
/// ETF 溢价率与回本计算库（纯计算，无网络、无交易功能）。
///
/// 所有比率均以小数表示：0.0834 表示 8.34%。
/// 输入约定：价格、净值、账户金额必须为正数；不满足时返回 0.0，
/// 调用方应先用 `is_positive` 校验，或把 0.0 视为无效结果。

///|
/// 判断一个数值是否为可用的正数（非 NaN 且大于 0）。
pub fn is_positive(x : Double) -> Bool {
  x > 0.0
}

///|
/// 溢价率 = (市价 - 净值) / 净值。
/// 正数表示溢价，负数表示折价。
/// 例：市价 3.481、净值 3.2130 时约为 0.0834（8.34%）。
pub fn premium_rate(price : Double, nav : Double) -> Double {
  if !is_positive(price) || !is_positive(nav) {
    return 0.0
  }
  (price - nav) / nav
}

///|
/// 溢价回归到目标溢价率时，市价对应的下跌空间（小数，正数表示下跌）。
///
/// 假设净值不变，目标市价 = 净值 * (1 + 目标溢价率)，
/// 下跌空间 = 1 - 目标市价 / 当前市价。
/// 这是纯算术关系，不是涨跌预测。
pub fn premium_reversion_drop(
  price : Double,
  nav : Double,
  target_premium : Double,
) -> Double {
  if !is_positive(price) || !is_positive(nav) {
    return 0.0
  }
  let target_price = nav * (1.0 + target_premium)
  1.0 - target_price / price
}

///|
/// 溢价水平分级（仅作风险提示分档，不构成买卖建议）：
/// 折价 / 正常（<2%）/ 偏高（2%~5%）/ 高（5%~8%）/ 极高（>=8%）。
pub fn premium_level(rate : Double) -> String {
  if rate < 0.0 {
    "折价"
  } else if rate < 0.02 {
    "正常"
  } else if rate < 0.05 {
    "偏高"
  } else if rate < 0.08 {
    "高"
  } else {
    "极高"
  }
}

///|
/// 回本所需涨幅 = 目标金额 / 当前金额 - 1。
/// 例：账户 10000 元、目标 17000 元时为 0.70（70%）。
pub fn breakeven_gain(current_value : Double, target_value : Double) -> Double {
  if !is_positive(current_value) || !is_positive(target_value) {
    return 0.0
  }
  target_value / current_value - 1.0
}

///|
/// 只用账户的一部分资金（fraction，0~1）去弥补缺口 gap 时，
/// 这部分资金需要实现的涨幅 = gap / (账户总额 * fraction)。
/// 例：账户 10000、缺口 7000、只用一半资金时为 1.40（140%）。
pub fn breakeven_gain_partial(
  total_value : Double,
  gap : Double,
  fraction : Double,
) -> Double {
  if !is_positive(total_value) || !is_positive(fraction) || fraction > 1.0 {
    return 0.0
  }
  gap / (total_value * fraction)
}

///|
/// 回本进度 = 1 - 剩余缺口 / 初始缺口，结果夹在 0~1 之间。
pub fn recovery_progress(
  initial_gap : Double,
  remaining_gap : Double,
) -> Double {
  if !is_positive(initial_gap) {
    return 0.0
  }
  let p = 1.0 - remaining_gap / initial_gap
  if p < 0.0 {
    0.0
  } else if p > 1.0 {
    1.0
  } else {
    p
  }
}

///|
/// 单边交易费用 = max(成交金额 * 费率, 最低收费)。
pub fn trade_fee(
  amount : Double,
  fee_rate : Double,
  min_fee : Double,
) -> Double {
  if !is_positive(amount) {
    return 0.0
  }
  let fee = amount * fee_rate
  if fee < min_fee {
    min_fee
  } else {
    fee
  }
}

///|
/// 做 T 一买一卖（往返）的总费用。
/// 买入金额为 amount，卖出金额近似按 amount 计算；
/// 如需精确值请用 `t_trade_net_profit`。
pub fn t_trade_round_trip_cost(
  amount : Double,
  fee_rate : Double,
  min_fee : Double,
) -> Double {
  trade_fee(amount, fee_rate, min_fee) * 2.0
}

///|
/// 做 T 盈亏平衡所需的最小价差涨幅（小数）：
/// 价差收益至少覆盖往返费用，即 往返费用 / 投入金额。
pub fn t_trade_breakeven_spread(
  amount : Double,
  fee_rate : Double,
  min_fee : Double,
) -> Double {
  if !is_positive(amount) {
    return 0.0
  }
  t_trade_round_trip_cost(amount, fee_rate, min_fee) / amount
}

///|
/// 做 T 净收益测算：投入 amount 元以 buy_price 买入、sell_price 卖出，
/// 扣除买卖两边费用后的净收益（元）。份额按可分割近似，不考虑整手限制。
pub fn t_trade_net_profit(
  amount : Double,
  buy_price : Double,
  sell_price : Double,
  fee_rate : Double,
  min_fee : Double,
) -> Double {
  if !is_positive(amount) || !is_positive(buy_price) || !is_positive(sell_price) {
    return 0.0
  }
  let shares = amount / buy_price
  let sell_amount = shares * sell_price
  let fees = trade_fee(amount, fee_rate, min_fee) +
    trade_fee(sell_amount, fee_rate, min_fee)
  sell_amount - amount - fees
}

///|
/// 持仓市值 = 份额 * 价格。
pub fn position_value(shares : Double, price : Double) -> Double {
  shares * price
}

///|
/// 把小数比率格式化为百分比字符串，保留两位小数，如 0.0834 -> "8.34%"。
pub fn format_percent(rate : Double) -> String {
  let scaled = rate * 10000.0
  let rounded = if scaled >= 0.0 {
    (scaled + 0.5).to_int()
  } else {
    (scaled - 0.5).to_int()
  }
  let sign = if rounded < 0 { "-" } else { "" }
  let abs_val = if rounded < 0 { -rounded } else { rounded }
  let int_part = abs_val / 100
  let frac_part = abs_val % 100
  let frac_str = if frac_part < 10 { "0\{frac_part}" } else { "\{frac_part}" }
  "\{sign}\{int_part}.\{frac_str}%"
}

///|
/// IOPV 口径溢价率 = (市价 - IOPV) / IOPV。
/// 盘中 IOPV 是实时参考净值，比昨日公布净值更适合看当下溢价；
/// 收盘后公布净值口径用 `premium_rate`。两者口径不同，不要混比。
pub fn iopv_premium_rate(price : Double, iopv : Double) -> Double {
  premium_rate(price, iopv)
}

///|
/// 两种口径溢价率之差（净值口径 - IOPV 口径），小数。
/// 差为正说明用昨日净值算出的溢价比盘中实时口径更高，
/// 常见于底层市场休市、净值滞后时。
pub fn premium_gap_nav_vs_iopv(
  price : Double,
  nav : Double,
  iopv : Double,
) -> Double {
  if !is_positive(price) || !is_positive(nav) || !is_positive(iopv) {
    return 0.0
  }
  premium_rate(price, nav) - iopv_premium_rate(price, iopv)
}

///|
/// 当前溢价在历史溢价序列中的百分位（0~1）：
/// 历史值中小于等于当前值的占比。0.9 表示比历史上 90% 的时候都高。
/// 历史为空时返回 0.0。
pub fn premium_percentile(current : Double, history : Array[Double]) -> Double {
  if history.length() == 0 {
    return 0.0
  }
  let mut count = 0
  for v in history {
    if v <= current {
      count = count + 1
    }
  }
  count.to_double() / history.length().to_double()
}

///|
/// 历史溢价序列的中位数。空序列返回 0.0。不修改入参顺序（内部拷贝排序）。
pub fn premium_median(history : Array[Double]) -> Double {
  let n = history.length()
  if n == 0 {
    return 0.0
  }
  let sorted = history.copy()
  // 插入排序，序列通常为近 N 日溢价，长度不大
  for i in 1..<n {
    let key = sorted[i]
    let mut j = i - 1
    while j >= 0 && sorted[j] > key {
      sorted[j + 1] = sorted[j]
      j = j - 1
    }
    sorted[j + 1] = key
  }
  if n % 2 == 1 {
    sorted[n / 2]
  } else {
    (sorted[n / 2 - 1] + sorted[n / 2]) / 2.0
  }
}

///|
/// 整手约束下用 amount 元按 price 能买到的份额：
/// A 股 ETF 通常 100 份一手，向下取整到整手。lot 为每手份额。
pub fn shares_for_amount(amount : Double, price : Double, lot : Int) -> Int {
  if !is_positive(amount) || !is_positive(price) || lot <= 0 {
    return 0
  }
  let lots = (amount / price).to_int() / lot
  lots * lot
}

///|
/// 整手买入后剩余的现金（元）= amount - 份额 * 价格。
pub fn leftover_cash(amount : Double, price : Double, lot : Int) -> Double {
  if !is_positive(amount) || !is_positive(price) || lot <= 0 {
    return 0.0
  }
  amount - shares_for_amount(amount, price, lot).to_double() * price
}

///|
/// 整手约束下的做 T 净收益：份额按整手向下取整，
/// 实际投入为份额*买价（不超过 amount），其余同 `t_trade_net_profit`。
pub fn t_trade_net_profit_lot(
  amount : Double,
  buy_price : Double,
  sell_price : Double,
  fee_rate : Double,
  min_fee : Double,
  lot : Int,
) -> Double {
  let shares = shares_for_amount(amount, buy_price, lot).to_double()
  if shares <= 0.0 || !is_positive(sell_price) {
    return 0.0
  }
  let buy_amount = shares * buy_price
  let sell_amount = shares * sell_price
  let fees = trade_fee(buy_amount, fee_rate, min_fee) +
    trade_fee(sell_amount, fee_rate, min_fee)
  sell_amount - buy_amount - fees
}

///|
/// 阶梯费率单边费用（示例档位，实际以券商为准）：
/// 成交额 <= 1 万：万分之 0.5；<= 5 万：万分之 0.4；> 5 万：万分之 0.3。
/// 仍受最低收费 min_fee 约束。
pub fn trade_fee_tiered(amount : Double, min_fee : Double) -> Double {
  if !is_positive(amount) {
    return 0.0
  }
  let rate = if amount <= 10000.0 {
    0.00005
  } else if amount <= 50000.0 {
    0.00004
  } else {
    0.00003
  }
  trade_fee(amount, rate, min_fee)
}

///|
/// 阶梯费率相对固定费率省下的费用（元，正数表示更省）。
pub fn fee_saving_tiered(
  amount : Double,
  flat_rate : Double,
  min_fee : Double,
) -> Double {
  trade_fee(amount, flat_rate, min_fee) - trade_fee_tiered(amount, min_fee)
}

///|
/// 按固定日收益率 daily_return 复利，回本（涨幅 gain_needed）需要的交易日数。
/// 纯算术估算，不预测收益；日收益非正或涨幅非正时返回 0，上限 10000 天。
pub fn days_to_breakeven(gain_needed : Double, daily_return : Double) -> Int {
  if !is_positive(gain_needed) || !is_positive(daily_return) {
    return 0
  }
  let target = 1.0 + gain_needed
  let mut value = 1.0
  let mut days = 0
  while value < target && days < 10000 {
    value = value * (1.0 + daily_return)
    days = days + 1
  }
  days
}

///|
/// 在 days 个交易日内回本（涨幅 gain_needed）所需的平均日收益率（小数），
/// 二分求解 (1+r)^days = 1+gain_needed。参数无效返回 0.0。
pub fn required_daily_return(gain_needed : Double, days : Int) -> Double {
  if !is_positive(gain_needed) || days <= 0 {
    return 0.0
  }
  let target = 1.0 + gain_needed
  let mut lo = 0.0
  let mut hi = gain_needed
  for _ in 0..<80 {
    let mid = (lo + hi) / 2.0
    let mut value = 1.0
    for _ in 0..<days {
      value = value * (1.0 + mid)
    }
    if value < target {
      lo = mid
    } else {
      hi = mid
    }
  }
  (lo + hi) / 2.0
}

///|
/// 参数化演示报告：给定市价、净值、账户与缺口，生成一段文本测算。
/// CLI 演示和后续接入都复用它，数字只作计算演示，不构成投资建议。
pub fn demo_report(
  price : Double,
  nav : Double,
  account : Double,
  gap : Double,
) -> String {
  let rate = premium_rate(price, nav)
  let drop = premium_reversion_drop(price, nav, 0.0)
  let target = account + gap
  "市价 \{price} 元，净值 \{nav} 元\n" +
  "溢价率：\{format_percent(rate)}（水平：\{premium_level(rate)}）\n" +
  "溢价回落到 0 的下跌空间：\{format_percent(drop)}（纯算术关系，非预测）\n" +
  "账户 \{account} 元，缺口 \{gap} 元，全仓回本需涨 " +
  "\{format_percent(breakeven_gain(account, target))}，半仓需涨 " +
  "\{format_percent(breakeven_gain_partial(account, gap, 0.5))}"
}
