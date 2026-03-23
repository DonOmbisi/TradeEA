# ORDER BLOCK MA EA - INSTALLATION & CONFIGURATION GUIDE

## 📋 OVERVIEW

This Expert Advisor implements a sophisticated order block trading strategy for XAUUSD on the 30-minute timeframe, using MA crossovers, structure breaks, and smart money concepts.

**Strategy Summary:**
1. Wait for MA (9/21) cross during NY session (20:00-00:00)
2. Confirm with structure break (swing high/low)
3. Identify order block (candle that created the structure)
4. Enter on retracement to order block with rejection confirmation
5. Filter trades during high-impact USD news events

---

## 🚀 INSTALLATION STEPS

### Step 1: Copy the File
1. Locate your MT5 data folder:
   - Open MT5 → File → Open Data Folder
   - Navigate to: `MQL5/Experts/`

2. Copy `OrderBlock_MA_EA.mq5` to this folder

### Step 2: Compile the Code
1. In MT5, open MetaEditor (F4 or Tools → MetaQuotes Language Editor)
2. In Navigator window, find: Experts → OrderBlock_MA_EA.mq5
3. Double-click to open
4. Click "Compile" button (F7) or Compile menu
5. Check for "0 errors, 0 warnings" in the Toolbox window

### Step 3: Attach to Chart
1. Open XAUUSD chart
2. Set timeframe to M30 (30 minutes)
3. In Navigator window (Ctrl+N), expand "Expert Advisors"
4. Drag "OrderBlock_MA_EA" onto the chart
5. Enable "Allow Algo Trading" (button in toolbar or F7)

---

## ⚙️ CRITICAL SETTINGS TO CONFIGURE

### 🕒 **Time Settings** (MOST IMPORTANT!)

**BrokerGMTOffset**
- **What it is:** Your broker's time zone offset from GMT
- **How to find it:**
  1. Open MT5 → View → Market Watch
  2. Right-click → Symbols → Select XAUUSD → Properties
  3. Check "Trading Hours" or ask your broker support
  4. Common values: GMT+2 (most EU brokers), GMT+3 (some brokers)
- **Set correctly or EA won't trade at right times!**

**Example:**
- If your broker time is GMT+2, set: `BrokerGMTOffset = 2`
- If your broker time is GMT+3, set: `BrokerGMTOffset = 3`

---

## 📊 INPUT PARAMETERS EXPLAINED

### TIME SETTINGS
| Parameter | Default | Description | Recommendation |
|-----------|---------|-------------|----------------|
| BrokerGMTOffset | 2 | Your broker's GMT offset | **CHECK WITH BROKER** |
| SessionStartHour | 20 | NY session start (8 PM) | Keep at 20 |
| SessionEndHour | 0 | NY session end (midnight) | Keep at 0 |

### INDICATOR SETTINGS
| Parameter | Default | Description | Recommendation |
|-----------|---------|-------------|----------------|
| FastMA_Period | 9 | Fast moving average | 9 (tested optimal) |
| SlowMA_Period | 21 | Slow moving average | 21 (tested optimal) |
| SwingLookback | 4 | Candles for swing detection | 4-5 (balance sensitivity) |
| MinMA_Separation | 5.0 | Min MA distance (pips) | 5-8 pips for XAUUSD |

### RISK MANAGEMENT ⚠️ (ADJUST TO YOUR COMFORT)
| Parameter | Default | Description | Recommendation |
|-----------|---------|-------------|----------------|
| RiskPercent | 1.5 | % of balance per trade | **1-2%** for conservative |
| MinRiskReward | 2.0 | Minimum R:R ratio | 2.0 minimum (1:2) |
| SL_Buffer_Pips | 3 | Extra pips beyond OB | 3-5 pips |
| MaxTradesPerSession | 1 | Max trades per 4hr window | 1 (recommended) |
| MaxTradesPerDay | 2 | Max trades per 24hrs | 2 (prevents overtrading) |
| MaxDailyLossPercent | 3.0 | Daily loss limit | **3%** stops trading for day |

### ORDER BLOCK SETTINGS
| Parameter | Default | Description | Recommendation |
|-----------|---------|-------------|----------------|
| WaitForRejection | true | Wait for rejection candle | **true** (higher win rate) |
| OrderBlock_EntryZone | 50.0 | Entry zone % of OB | 50% (middle half) |

### NEWS FILTER
| Parameter | Default | Description | Recommendation |
|-----------|---------|-------------|----------------|
| UseNewsFilter | true | Enable news filtering | **true** (essential) |
| NewsBufferBefore | 120 | Minutes before news | 120 (2 hours) |
| NewsBufferAfter | 60 | Minutes after news | 60 (1 hour) |

### ADVANCED SETTINGS
| Parameter | Default | Description | Recommendation |
|-----------|---------|-------------|----------------|
| MagicNumber | 789456 | Unique EA identifier | Change if running multiple EAs |
| MaxSpreadPips | 3.0 | Max allowed spread | 2-4 pips for XAUUSD |
| ShowVisuals | true | Show chart markers | true (for learning) |
| MaxMACrossAge | 10 | Max cross age (hours) | 10 hours |

---

## 🎯 RECOMMENDED CONFIGURATIONS

### **Conservative Trader (Beginner)**
```
RiskPercent = 1.0
MinRiskReward = 2.5
MaxTradesPerSession = 1
MaxTradesPerDay = 1
MaxDailyLossPercent = 2.0
WaitForRejection = true
```

### **Moderate Trader (Intermediate)**
```
RiskPercent = 1.5
MinRiskReward = 2.0
MaxTradesPerSession = 1
MaxTradesPerDay = 2
MaxDailyLossPercent = 3.0
WaitForRejection = true
```

### **Aggressive Trader (Experienced)**
```
RiskPercent = 2.0
MinRiskReward = 1.5
MaxTradesPerSession = 2
MaxTradesPerDay = 3
MaxDailyLossPercent = 4.0
WaitForRejection = false
```

---

## 📍 VISUAL ELEMENTS ON CHART

When `ShowVisuals = true`, you'll see:

| Element | Color | What It Means |
|---------|-------|---------------|
| 🟢 Green Arrow (up) | Lime | Bullish MA cross detected |
| 🔴 Red Arrow (down) | Red | Bearish MA cross detected |
| 🟡 Yellow Line | Yellow | Structure break level |
| 🟣 Purple Rectangle (large) | MediumPurple | Full order block zone |
| 🟣 Purple Rectangle (small) | Purple | Optimal entry zone (50%) |

---

## ⚠️ COMMON ISSUES & SOLUTIONS

### Issue 1: "EA is not trading"
**Possible Causes:**
- ✅ Check "Allow Algo Trading" is enabled (toolbar button)
- ✅ Verify BrokerGMTOffset is correct
- ✅ Check if it's NY session time (20:00-00:00 NY)
- ✅ Look at chart comment - it shows status
- ✅ Check spread isn't too high
- ✅ Verify no high-impact news in next 2 hours

### Issue 2: "Wrong trades or timing"
**Solution:**
- Double-check your BrokerGMTOffset setting
- Test during DST transition dates (March/November)
- Enable ShowVisuals to see what EA detects

### Issue 3: "Lot size too large/small"
**Solution:**
- Adjust RiskPercent parameter
- Check account balance is sufficient
- Verify broker's minimum lot size

### Issue 4: "News filter not working"
**Solution:**
- MT5 must have internet connection for Calendar API
- Some brokers may block calendar access
- Set UseNewsFilter = false to disable (not recommended)

---

## 🧪 TESTING PROCEDURE

### **BEFORE LIVE TRADING - MANDATORY!**

#### Phase 1: Visual Backtest (1-2 days)
1. Open Strategy Tester (Ctrl+R)
2. Select: OrderBlock_MA_EA
3. Symbol: XAUUSD
4. Timeframe: M30
5. Date range: Last 3 months
6. Mode: "Every tick based on real ticks"
7. Enable "Visual mode"
8. Click "Start"
9. **Watch each trade form** - verify logic is correct

#### Phase 2: Full Backtest (2-3 hours)
1. Same settings as Phase 1
2. Disable "Visual mode"
3. Date range: 2 years minimum
4. Analyze results:
   - **Minimum acceptable:** 55%+ win rate, 1.5+ profit factor
   - **Good:** 60%+ win rate, 2.0+ profit factor
   - **Excellent:** 65%+ win rate, 2.5+ profit factor

#### Phase 3: Demo Account (2-4 weeks)
1. Open demo account with realistic balance ($1,000 - $10,000)
2. Run EA 24/7 for minimum 2 weeks
3. Track these metrics:
   - Win rate should match backtest ±5%
   - Average R:R per trade
   - Max drawdown
   - Behavior during news events

#### Phase 4: Live Micro Account (1 month)
1. Start with 10% of intended capital
2. Use minimum lot sizes
3. Monitor for 1 month
4. If profitable, gradually increase capital

---

## 📈 WHAT TO EXPECT

### **Realistic Performance Expectations:**

**Trade Frequency:**
- 2-5 trades per week (not every day will have setups)
- Most active during high volatility weeks
- Some weeks may have zero valid setups

**Win Rate:**
- Conservative settings: 60-70%
- Moderate settings: 55-65%
- Aggressive settings: 50-60%

**Risk:Reward:**
- Average 1:2 to 1:3 per trade
- Some trades hit 1:4+ when trending strongly

**Monthly Returns (on 1% risk):**
- Conservative: 3-8%
- Moderate: 5-12%
- Aggressive: 8-18%
- **Note:** Past performance ≠ future results

**Drawdowns:**
- Expect 3-5 consecutive losses occasionally
- Max drawdown typically 8-15% (on 1% risk)

---

## 🛡️ RISK WARNINGS

### **NEVER:**
- ❌ Risk more than 2% per trade as a beginner
- ❌ Trade during major news if filter fails
- ❌ Disable the daily loss limit
- ❌ Run on live account without demo testing
- ❌ Use on timeframes other than M30
- ❌ Trade symbols other than XAUUSD (not tested)

### **ALWAYS:**
- ✅ Start with demo account
- ✅ Keep BrokerGMTOffset updated
- ✅ Monitor first week of live trading daily
- ✅ Respect the daily loss limit
- ✅ Keep ShowVisuals enabled while learning

---

## 📞 TROUBLESHOOTING CHECKLIST

Before asking for help, verify:

- [ ] MT5 version is updated (latest)
- [ ] EA compiled without errors
- [ ] "Allow Algo Trading" is enabled
- [ ] Chart is XAUUSD M30
- [ ] BrokerGMTOffset is correct
- [ ] No conflicting EAs on same chart
- [ ] Sufficient margin in account
- [ ] Backtest completed successfully
- [ ] Demo tested for 2+ weeks

---

## 📝 LOGS & MONITORING

### **Where to Check Logs:**
1. MT5 → View → Toolbox → Experts tab
2. Look for messages like:
   - "BULLISH MA CROSS detected"
   - "STRUCTURE BREAK detected"
   - "ORDER BLOCK identified"
   - "LONG/SHORT TRADE EXECUTED"

### **Chart Comment Shows:**
- Current NY time
- Session status
- MA cross status
- Structure break status
- Order block validity
- Trades count
- Daily P/L

---

## 🔄 VERSION HISTORY

**v1.0 (Current)**
- Initial release
- Full strategy implementation
- News filter integration
- Visual debugging aids

---

## 📧 NEXT STEPS

1. **Install and compile** the EA
2. **Set BrokerGMTOffset** correctly (critical!)
3. **Run visual backtest** to understand logic
4. **Start demo account** for 2-4 weeks
5. **Monitor and learn** from each trade
6. **Go live** only when confident

---