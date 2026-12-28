///|
fn approx(a : Double, b : Double) -> Bool {
  let diff = a - b
  diff < 0.0001 && diff > -0.0001
}

///|
test "premium_rate: 513310 example price 3.481 nav 3.2130" {
  let rate = @etf_premium_calc.premium_rate(3.481, 3.2130)
  assert_true(approx(rate, 0.0834))
}

///|
test "premium_rate: discount is negative" {
  let rate = @etf_premium_calc.premium_rate(0.95, 1.0)
  assert_true(approx(rate, -0.05))
}

///|
test "premium_rate: invalid input returns 0" {
  assert_true(approx(@etf_premium_calc.premium_rate(3.481, 0.0), 0.0))
  assert_true(approx(@etf_premium_calc.premium_rate(0.0, 3.2130), 0.0))
}

///|
test "premium_reversion_drop: premium back to zero" {
  // 净值不变、溢价回落到 0：市价从 3.481 回到 3.2130，跌幅约 7.70%
  let drop = @etf_premium_calc.premium_reversion_drop(3.481, 3.2130, 0.0)
  assert_true(approx(drop, 0.0770))
}

///|
test "premium_level buckets" {
  assert_eq(@etf_premium_calc.premium_level(-0.01), "折价")
  assert_eq(@etf_premium_calc.premium_level(0.01), "正常")
  assert_eq(@etf_premium_calc.premium_level(0.03), "偏高")
  assert_eq(@etf_premium_calc.premium_level(0.06), "高")
  assert_eq(@etf_premium_calc.premium_level(0.0834), "极高")
}

///|
test "breakeven_gain: 10000 to 17000 needs 70%" {
  assert_true(approx(@etf_premium_calc.breakeven_gain(10000.0, 17000.0), 0.70))
}

///|
test "breakeven_gain_partial: half position needs 140%" {
  let g = @etf_premium_calc.breakeven_gain_partial(10000.0, 7000.0, 0.5)
  assert_true(approx(g, 1.40))
  let full = @etf_premium_calc.breakeven_gain_partial(10000.0, 7000.0, 1.0)
  assert_true(approx(full, 0.70))
}

///|
test "recovery_progress clamps to 0..1" {
  assert_true(approx(@etf_premium_calc.recovery_progress(7000.0, 7000.0), 0.0))
  assert_true(approx(@etf_premium_calc.recovery_progress(7000.0, 3500.0), 0.5))
  assert_true(approx(@etf_premium_calc.recovery_progress(7000.0, 0.0), 1.0))
  assert_true(approx(@etf_premium_calc.recovery_progress(7000.0, -100.0), 1.0))
}

///|
test "trade_fee respects minimum fee" {
  // 10000 元、费率万分之 0.5（0.00005）= 0.5 元，高于最低 0.1 元
  assert_true(approx(@etf_premium_calc.trade_fee(10000.0, 0.00005, 0.1), 0.5))
  // 1000 元同费率 = 0.05 元，低于最低收费，按 0.1 元收
  assert_true(approx(@etf_premium_calc.trade_fee(1000.0, 0.00005, 0.1), 0.1))
}

///|
test "t_trade cost and breakeven spread" {
  let cost = @etf_premium_calc.t_trade_round_trip_cost(10000.0, 0.00005, 0.1)
  assert_true(approx(cost, 1.0))
  let spread = @etf_premium_calc.t_trade_breakeven_spread(10000.0, 0.00005, 0.1)
  assert_true(approx(spread, 0.0001))
}

///|
test "t_trade_net_profit: buy 3.40 sell 3.481 with 10000 yuan" {
  let profit = @etf_premium_calc.t_trade_net_profit(
    10000.0, 3.40, 3.481, 0.00005, 0.1,
  )
  // 毛收益约 238.24 元，费用约 1.01 元，净收益约 237.23 元
  assert_true(profit > 237.0 && profit < 237.5)
}

///|
test "t_trade_net_profit: flat price loses fees" {
  let profit = @etf_premium_calc.t_trade_net_profit(
    10000.0, 3.481, 3.481, 0.00005, 0.1,
  )
  assert_true(approx(profit, -1.0))
}

///|
test "position_value and format_percent" {
  assert_true(approx(@etf_premium_calc.position_value(2800.0, 3.481), 9746.8))
  assert_eq(@etf_premium_calc.format_percent(0.0834), "8.34%")
  assert_eq(@etf_premium_calc.format_percent(0.70), "70.00%")
  assert_eq(@etf_premium_calc.format_percent(-0.0208), "-2.08%")
  assert_eq(@etf_premium_calc.format_percent(0.0001), "0.01%")
}

///|
test "iopv premium and nav-vs-iopv gap" {
  // 市价 3.481、IOPV 3.2115：IOPV 口径溢价约 8.39%
  assert_true(approx(@etf_premium_calc.iopv_premium_rate(3.481, 3.2115), 0.0839))
  // 净值 3.2130 口径 8.34%，与 IOPV 口径差约 -0.05 个百分点
  let gap = @etf_premium_calc.premium_gap_nav_vs_iopv(3.481, 3.2130, 3.2115)
  assert_true(gap < 0.0 && gap > -0.001)
  assert_true(approx(@etf_premium_calc.iopv_premium_rate(3.481, 0.0), 0.0))
}

///|
test "premium percentile and median" {
  let hist = [0.01, 0.02, 0.03, 0.05, 0.08]
  assert_true(approx(@etf_premium_calc.premium_percentile(0.0834, hist), 1.0))
  assert_true(approx(@etf_premium_calc.premium_percentile(0.03, hist), 0.6))
  assert_true(approx(@etf_premium_calc.premium_percentile(0.005, hist), 0.0))
  assert_true(approx(@etf_premium_calc.premium_percentile(0.03, []), 0.0))
  assert_true(approx(@etf_premium_calc.premium_median(hist), 0.03))
  assert_true(approx(@etf_premium_calc.premium_median([0.04, 0.01, 0.03, 0.02]), 0.025))
  assert_true(approx(@etf_premium_calc.premium_median([]), 0.0))
}

///|
test "lot constraint shares, leftover and t profit" {
  // 10000 元、价 3.481、100 份一手：可买 2800 份，花 9746.8，剩 253.2
  assert_eq(@etf_premium_calc.shares_for_amount(10000.0, 3.481, 100), 2800)
  assert_true(approx(@etf_premium_calc.leftover_cash(10000.0, 3.481, 100), 253.2))
  assert_eq(@etf_premium_calc.shares_for_amount(100.0, 3.481, 100), 0)
  // 10000 元按 3.40 整手可买 2900 份，3.481 卖：毛收益 234.9，费用约 1.0，净约 233.9
  let p = @etf_premium_calc.t_trade_net_profit_lot(
    10000.0, 3.40, 3.481, 0.00005, 0.1, 100,
  )
  assert_true(p > 233.5 && p < 234.2)
}

///|
test "tiered trade fee" {
  assert_true(approx(@etf_premium_calc.trade_fee_tiered(10000.0, 0.1), 0.5))
  assert_true(approx(@etf_premium_calc.trade_fee_tiered(20000.0, 0.1), 0.8))
  assert_true(approx(@etf_premium_calc.trade_fee_tiered(100000.0, 0.1), 3.0))
  assert_true(approx(@etf_premium_calc.trade_fee_tiered(1000.0, 0.1), 0.1))
  // 10 万固定万分之0.5要 5 元，阶梯 3 元，省 2 元
  assert_true(approx(@etf_premium_calc.fee_saving_tiered(100000.0, 0.00005, 0.1), 2.0))
}

///|
test "days to breakeven and required daily return" {
  // 需涨 70%、每天 1%：ln(1.7)/ln(1.01) 约 53.4 天，向上取 54
  assert_eq(@etf_premium_calc.days_to_breakeven(0.70, 0.01), 54)
  assert_eq(@etf_premium_calc.days_to_breakeven(0.70, 0.0), 0)
  // 250 个交易日回本 70%：日均约 0.212%
  let r = @etf_premium_calc.required_daily_return(0.70, 250)
  assert_true(r > 0.0020 && r < 0.0023)
  // 往返校验：按该日收益复利天数应回到 54 天量级
  assert_true(@etf_premium_calc.days_to_breakeven(0.70, r) >= 250)
}

///|
test "edge cases: format_percent rounding and sign" {
  assert_eq(@etf_premium_calc.format_percent(0.0), "0.00%")
  assert_eq(@etf_premium_calc.format_percent(0.12345), "12.35%")
  assert_eq(@etf_premium_calc.format_percent(-0.00004), "0.00%")
  assert_eq(@etf_premium_calc.format_percent(1.40), "140.00%")
}

///|
test "edge cases: invalid inputs return zero" {
  assert_true(approx(@etf_premium_calc.breakeven_gain(0.0, 17000.0), 0.0))
  assert_true(approx(@etf_premium_calc.breakeven_gain_partial(10000.0, 7000.0, 1.5), 0.0))
  assert_true(approx(@etf_premium_calc.breakeven_gain_partial(10000.0, 7000.0, 0.0), 0.0))
  assert_true(approx(@etf_premium_calc.recovery_progress(0.0, 100.0), 0.0))
  assert_true(approx(@etf_premium_calc.trade_fee(0.0, 0.00005, 0.1), 0.0))
  assert_true(approx(@etf_premium_calc.t_trade_breakeven_spread(0.0, 0.00005, 0.1), 0.0))
}

///|
test "edge cases: premium level boundaries" {
  assert_eq(@etf_premium_calc.premium_level(0.0), "正常")
  assert_eq(@etf_premium_calc.premium_level(0.02), "偏高")
  assert_eq(@etf_premium_calc.premium_level(0.05), "高")
  assert_eq(@etf_premium_calc.premium_level(0.08), "极高")
}

///|
test "premium_reversion_drop to partial target" {
  // 溢价从 8.34% 回落到 2%：目标价 3.2130*1.02=3.27726，跌幅约 5.85%
  let drop = @etf_premium_calc.premium_reversion_drop(3.481, 3.2130, 0.02)
  assert_true(approx(drop, 0.0585))
}

///|
test "demo_report contains key figures" {
  let s = @etf_premium_calc.demo_report(3.481, 3.2130, 10000.0, 7000.0)
  assert_true(s.contains("8.34%"))
  assert_true(s.contains("70.00%"))
  assert_true(s.contains("140.00%"))
}
