# TESTING & VALIDATION CHECKLIST

## 📋 PRE-DEPLOYMENT TESTING PROTOCOL

Complete ALL steps before live trading. Check each box as you complete it.

---

## PHASE 1: CODE COMPILATION & BASIC CHECKS ✅

### Compilation Check
- [ ] EA compiles with **0 errors**
- [ ] EA compiles with **0 warnings**
- [ ] File saved in correct folder: `MQL5/Experts/`
- [ ] MT5 version is up to date (Build 3000+)

### Chart Setup Verification
- [ ] Symbol: XAUUSD
- [ ] Timeframe: M30 (30 minutes)
- [ ] "Allow Algo Trading" button is **GREEN**
- [ ] EA shows green smiley face in top-right corner
- [ ] Chart comment displays EA information

---

## PHASE 2: PARAMETER VALIDATION 🔧

### Critical Settings Confirmed
- [ ] **BrokerGMTOffset** matches broker's timezone
  - Test method: Check if current NY time matches actual NY time
  - Current Broker Time: ___________
  - Calculated NY Time: ___________
  - Actual NY Time: ___________
  - Match? Yes / No

- [ ] Risk settings are conservative for testing:
  - [ ] RiskPercent ≤ 1.5%
  - [ ] MinRiskReward ≥ 2.0
  - [ ] MaxDailyLossPercent = 3.0%

- [ ] Trade limits are restrictive:
  - [ ] MaxTradesPerSession = 1
  - [ ] MaxTradesPerDay ≤ 2

- [ ] News filter enabled:
  - [ ] UseNewsFilter = true
  - [ ] NewsBufferBefore = 120
  - [ ] NewsBufferAfter = 60

---

## PHASE 3: VISUAL BACKTEST (Strategy Logic Validation) 👀

**Objective:** Verify EA correctly identifies signals

### Setup
- [ ] Strategy Tester opened (Ctrl+R)
- [ ] Expert: OrderBlock_MA_EA selected
- [ ] Symbol: XAUUSD
- [ ] Timeframe: M30
- [ ] Period: **January 2024 - March 2024** (3 months)
- [ ] Model: "Every tick based on real ticks"
- [ ] **Visual mode ENABLED**
- [ ] Optimization: Disabled
- [ ] ShowVisuals input parameter: true

### Validation Tests

#### Test 1: MA Cross Detection
- [ ] Run backtest in visual mode
- [ ] **PAUSE when you see a MA cross**
- [ ] Verify green arrow appears for bullish cross
- [ ] Verify red arrow appears for bearish cross
- [ ] Check Experts log shows "MA CROSS detected"
- [ ] Take screenshot and save as `Test1_MACross.png`

#### Test 2: Structure Break Detection
- [ ] Continue visual backtest
- [ ] After MA cross, watch for structure break
- [ ] Verify yellow horizontal line appears at break level
- [ ] Check log shows "STRUCTURE BREAK detected"
- [ ] Verify break happened AFTER MA cross (not before)
- [ ] Take screenshot and save as `Test2_StructureBreak.png`

#### Test 3: Order Block Identification
- [ ] After structure break, watch for purple rectangles
- [ ] Large purple box = full order block
- [ ] Smaller purple box = entry zone (50%)
- [ ] Verify order block is the candle that created the swing point
- [ ] Check log shows "ORDER BLOCK identified"
- [ ] Take screenshot and save as `Test3_OrderBlock.png`

#### Test 4: Trade Entry
- [ ] Watch price retrace to order block
- [ ] If WaitForRejection = true, entry should be AFTER rejection candle
- [ ] Verify trade opens in correct direction
- [ ] Check SL is below/above order block boundary
- [ ] Check TP is at least 2x SL distance
- [ ] Log shows "TRADE EXECUTED"
- [ ] Take screenshot and save as `Test4_TradeEntry.png`

#### Test 5: Time Filter
- [ ] Note timestamp of trades that were taken
- [ ] Convert to NY time using your BrokerGMTOffset
- [ ] **ALL trades should be between 20:00-00:00 NY time**
- [ ] List 3 trade times here:
  1. Trade 1: ___________
  2. Trade 2: ___________
  3. Trade 3: ___________

### Visual Backtest Results
- [ ] At least 3 trades executed during 3-month period
- [ ] No trades taken outside 20:00-00:00 NY window
- [ ] All signals follow correct sequence: Cross → Break → OB → Entry
- [ ] Visual elements (arrows, lines, boxes) appear correctly

**If ANY test fails, DO NOT proceed. Debug the issue first.**

---

## PHASE 4: FULL BACKTEST (Performance Validation) 📊

### Setup
- [ ] Strategy Tester settings same as Phase 3
- [ ] **Visual mode DISABLED** (faster)
- [ ] Period: **2 years** (e.g., March 2022 - March 2024)
- [ ] Initial deposit: $10,000
- [ ] All parameters set to conservative values

### Run Backtest
- [ ] Click "Start"
- [ ] Wait for completion (may take 10-30 minutes)
- [ ] No errors in Experts log

### Analyze Results - MINIMUM ACCEPTABLE THRESHOLDS

#### Overall Performance
- [ ] **Total Trades:** _____ (should be 50-200 for 2 years)
- [ ] **Profit Factor:** _____ (minimum: **1.5**)
- [ ] **Win Rate:** _____% (minimum: **55%**)
- [ ] **Total Net Profit:** $_____ (should be positive)
- [ ] **Max Drawdown:** _____% (should be < **20%**)

#### Trade Analysis
- [ ] **Average Win:** $_____ 
- [ ] **Average Loss:** $_____ 
- [ ] **Avg Win / Avg Loss ratio:** _____ (should be > **1.5**)
- [ ] **Largest Win:** $_____
- [ ] **Largest Loss:** $_____
- [ ] **Max Consecutive Losses:** _____ (note this number)

#### Risk Metrics
- [ ] **Sharpe Ratio:** _____ (if shown, should be > **1.0**)
- [ ] **Recovery Factor:** _____ (Net Profit / Max DD, should be > **2.0**)
- [ ] **Expected Payoff:** $_____ (should be positive)

### Red Flags (STOP if any of these occur)
- [ ] Profit factor < 1.3
- [ ] Win rate < 50%
- [ ] Max drawdown > 25%
- [ ] More than 8 consecutive losses
- [ ] Negative total net profit

**Backtest Result:** PASS / FAIL

**If FAIL, adjust parameters and retest. Do NOT proceed to demo.**

---

## PHASE 5: DST TRANSITION TESTING 🌍

**Critical:** Verify EA handles daylight saving time correctly

### Test Dates (Check 2024 Calendar)
- [ ] **March DST Start:** March 10, 2024, 2:00 AM
  - Backtest period: March 8-12, 2024
  - Verify trades still occur at correct NY times
  - No duplicate or missed sessions

- [ ] **November DST End:** November 3, 2024, 2:00 AM
  - Backtest period: November 1-5, 2024
  - Same verification as above

### DST Test Results
- [ ] Trades during DST week match 20:00-00:00 NY time
- [ ] Trades after DST change match 20:00-00:00 NY time
- [ ] No 1-hour offset errors detected

---

## PHASE 6: NEWS FILTER TESTING 📰

**Objective:** Verify EA avoids trading during high-impact news

### Manual Test (if possible)
- [ ] Find a date with major USD news (e.g., NFP day)
- [ ] Run backtest covering that date
- [ ] Check Experts log for "High impact USD news detected"
- [ ] Verify no trades taken within 2hrs before / 1hr after news

### Expected Behavior
- [ ] EA logs news detection messages
- [ ] Chart comment shows "NEWS FILTER ACTIVE"
- [ ] No trades during blackout period

**Note:** If news filter doesn't work, it may be due to broker's Calendar API access. Consider manual news avoidance.

---

## PHASE 7: DEMO ACCOUNT TESTING 🎮

**Duration:** Minimum 2 weeks (4 weeks recommended)

### Demo Account Setup
- [ ] Account type: Standard or ECN (match intended live account)
- [ ] Balance: Realistic ($1,000 - $10,000)
- [ ] Broker: Same as intended live account
- [ ] EA attached to XAUUSD M30 chart
- [ ] "Allow Algo Trading" enabled
- [ ] Computer/VPS running 24/7

### Week 1: Observation
- [ ] **Day 1-2:** Check EA every 4 hours
  - [ ] Verify NY session detection working
  - [ ] Check chart comment updates correctly
  - [ ] No error messages in Experts log

- [ ] **Day 3-7:** Daily monitoring
  - [ ] Check for trade entries (expect 0-2 trades this week)
  - [ ] Verify entry logic matches backtested behavior
  - [ ] Screenshot any trades taken

### Week 2-4: Performance Tracking

**Document Each Trade:**
| Trade # | Date | Direction | Entry | SL | TP | Result | R:R | Notes |
|---------|------|-----------|-------|----|----|--------|-----|-------|
| 1 | | | | | | | | |
| 2 | | | | | | | | |
| 3 | | | | | | | | |
| 4 | | | | | | | | |

### Week 2-4: Checklist
- [ ] Total trades: _____ (expect 4-12 trades per month)
- [ ] Wins: _____ | Losses: _____
- [ ] Win rate: _____% (should match backtest ±10%)
- [ ] Largest win: $_____ 
- [ ] Largest loss: $_____
- [ ] Total P/L: $_____
- [ ] Max drawdown: _____%

### Demo Period Issues Log
List any issues, unexpected behavior, or questions:
1. _______________________________________
2. _______________________________________
3. _______________________________________

### Demo Account Result
- [ ] **Win rate within 10% of backtest:** Yes / No
- [ ] **No major errors or crashes:** Yes / No
- [ ] **Daily loss limit worked correctly:** Yes / No
- [ ] **Comfortable with EA behavior:** Yes / No

**Demo Test Result:** PASS / FAIL

**If FAIL, identify issues and retest. DO NOT go live.**

---

## PHASE 8: STRESS TEST SCENARIOS 🔥

### Scenario 1: Rapid MA Crosses (Choppy Market)
- [ ] Backtest during known choppy period (low volatility week)
- [ ] Verify EA doesn't overtrade
- [ ] MaxTradesPerDay limit respected

### Scenario 2: Strong Trend (High Volatility)
- [ ] Backtest during major trend (e.g., Fed decision week)
- [ ] Verify order blocks are identified correctly
- [ ] TP targets reached appropriately

### Scenario 3: Gap Opening (Weekend Gap)
- [ ] Find period with large Sunday gap
- [ ] Verify EA doesn't enter on gap candle
- [ ] Spread filter blocks trade if spread too high

### Scenario 4: Slippage Test
- [ ] On demo, note requested entry vs. actual entry
- [ ] Slippage should be < 5 pips typically
- [ ] If slippage consistently > 10 pips, reconsider broker

---

## PHASE 9: LIVE MICRO ACCOUNT (Optional but Recommended) 💰

**Duration:** 1 month minimum

### Setup
- [ ] Deposit: **10% of intended full capital** (e.g., $500 if planning $5,000)
- [ ] Risk settings: **Extra conservative** (RiskPercent = 1.0%)
- [ ] Same broker as demo
- [ ] VPS or reliable computer 24/7

### Week 1-4 Monitoring
- [ ] **Daily check:** Review Experts log and trades
- [ ] **Weekly review:** Calculate P/L, win rate, R:R
- [ ] **Emotional check:** Am I comfortable with drawdowns?

### Micro Account Results
- [ ] Total trades: _____
- [ ] Win rate: _____%
- [ ] Total P/L: $_____
- [ ] Max drawdown: _____%
- [ ] Emotional comfort: High / Medium / Low

**Micro Account Result:** PASS / FAIL

---

## FINAL PRE-LIVE CHECKLIST ✅

Before depositing full capital and going live:

### Technical Validation
- [X] All compilation checks passed
- [X] Visual backtest: All 5 tests passed
- [X] Full backtest: Meets minimum thresholds
- [X] DST testing: Time handling correct
- [X] News filter: Working or manual plan in place
- [X] Demo account: 2-4 weeks, performance acceptable
- [X] Stress tests: EA behaves logically

### Risk Management Validation
- [ ] I understand maximum possible loss per trade
- [ ] I understand daily loss limit will stop trading
- [ ] I have calculated maximum drawdown I can tolerate
- [ ] I am risking only **money I can afford to lose**
- [ ] I have emergency stop plan if EA malfunctions

### Psychological Readiness
- [ ] I can handle 5+ consecutive losses without panic
- [ ] I will NOT interfere with EA's trades (manual intervention)
- [ ] I will NOT increase risk after losses (revenge trading)
- [ ] I will review performance weekly, not daily
- [ ] I understand trading is probabilistic, not guaranteed

### Documentation
- [ ] Screenshots saved from all testing phases
- [ ] Backtest reports exported and saved
- [ ] Demo account statement downloaded
- [ ] This checklist completed and dated

---

## 🚦 GO-LIVE DECISION

**I have completed ALL sections above and:**

- [ ] ALL technical tests PASSED
- [ ] Backtest performance meets/exceeds minimums
- [ ] Demo account matches backtest expectations
- [ ] I am psychologically prepared for losses
- [ ] I have 24/7 monitoring plan (VPS or dedicated computer)
- [ ] I commit to reviewing performance weekly, not daily

**Date Completed:** ___________________

**Signature:** ___________________

---

## 📝 POST-LIVE MONITORING (First Month)

### Week 1
- [ ] Check EA 3x per day
- [ ] Verify trades match expected logic
- [ ] No error messages

### Week 2-4
- [ ] Daily check once per day
- [ ] Weekly performance review
- [ ] Compare to backtest/demo

### Monthly Review Questions
1. Does live performance match demo? _______
2. Any unexpected behavior? _______
3. Win rate within expected range? _______
4. Comfortable continuing? Yes / No

---

## ⚠️ EMERGENCY STOP CONDITIONS

**STOP EA IMMEDIATELY if:**
- [ ] Win rate drops below 40% after 20+ trades
- [ ] Max drawdown exceeds 25%
- [ ] Consistent slippage > 15 pips
- [ ] EA opens trades outside NY session
- [ ] Any coding errors appear in log
- [ ] Daily loss limit fails to activate
- [ ] You feel emotionally distressed

**Stop Method:**
1. Disable "Allow Algo Trading" (red button)
2. Close any open positions manually if needed
3. Remove EA from chart
4. Review logs and identify issue

---

## 📞 SUPPORT CHECKLIST

Before seeking help, provide:
- [ ] MT5 build number
- [ ] Broker name
- [ ] BrokerGMTOffset setting used
- [ ] Screenshot of chart with EA
- [ ] Experts log (last 100 lines)
- [ ] Description of issue
- [ ] Testing phase where issue occurred

---
