//+------------------------------------------------------------------+
//|                                            OrderBlock_MA_EA.mq5 |
//|                                   Order Block Strategy EA v1.0  |
//|                                                                  |
//+------------------------------------------------------------------+
#property copyright "Order Block MA Strategy"
#property version   "1.00"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\OrderInfo.mqh>

//--- Input Parameters
input group "=== Time Settings ==="
input int    BrokerGMTOffset = 2;              // Broker GMT Offset (usually 2 or 3)
input int    SessionStartHour = 20;            // NY Session Start (20 = 8 PM)
input int    SessionEndHour = 0;               // NY Session End (0 = Midnight)

input group "=== Indicator Settings ==="
input int    FastMA_Period = 9;                // Fast MA Period
input int    SlowMA_Period = 21;               // Slow MA Period
input int    SwingLookback = 4;                // Swing Point Lookback (candles)
input double MinMA_Separation = 5.0;           // Min MA Separation (pips)

input group "=== Risk Management ==="
input double RiskPercent = 1.5;                // Risk Per Trade (%)
input double MinRiskReward = 2.0;              // Minimum Risk:Reward Ratio
input int    SL_Buffer_Pips = 3;               // SL Buffer Beyond Order Block (pips)
input int    MaxTradesPerSession = 1;          // Max Trades Per Session
input int    MaxTradesPerDay = 2;              // Max Trades Per Day
input double MaxDailyLossPercent = 3.0;        // Max Daily Loss (%)

input group "=== Order Block Settings ==="
input bool   WaitForRejection = true;          // Wait For Rejection Candle
input double OrderBlock_EntryZone = 50.0;      // Entry Zone % (50 = middle half)

input group "=== News Filter ==="
input bool   UseNewsFilter = true;             // Enable News Filter
input int    NewsBufferBefore = 120;           // Minutes Before News (120 = 2hrs)
input int    NewsBufferAfter = 60;             // Minutes After News (60 = 1hr)

input group "=== Advanced Settings ==="
input int    MagicNumber = 789456;             // Magic Number
input double MaxSpreadPips = 3.0;              // Max Allowed Spread (pips)
input bool   ShowVisuals = true;               // Show Chart Objects
input int    MaxMACrossAge = 10;               // Max MA Cross Age (hours)

//--- Global Variables
CTrade trade;
CPositionInfo position;
COrderInfo order;

datetime lastMACrossTime = 0;
int maCrossDirection = 0;  // 1 = bullish, -1 = bearish, 0 = none
double maCrossPrice = 0;

struct OrderBlockData {
    double high;
    double low;
    double entryHigh;
    double entryLow;
    datetime time;
    bool isValid;
    int direction;  // 1 = bullish, -1 = bearish
};

OrderBlockData currentOrderBlock;

int tradesThisSession = 0;
int tradesToday = 0;
datetime lastTradeDate = 0;
double dailyStartBalance = 0;

bool structureBreakDetected = false;
double structureBreakLevel = 0;
datetime structureBreakTime = 0;

//--- Handles
int fastMA_handle;
int slowMA_handle;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
    // Initialize MA handles
    fastMA_handle = iMA(_Symbol, PERIOD_M30, FastMA_Period, 0, MODE_SMA, PRICE_CLOSE);
    slowMA_handle = iMA(_Symbol, PERIOD_M30, SlowMA_Period, 0, MODE_SMA, PRICE_CLOSE);
    
    if(fastMA_handle == INVALID_HANDLE || slowMA_handle == INVALID_HANDLE)
    {
        Print("Error creating MA indicators");
        return(INIT_FAILED);
    }
    
    // Set trade parameters
    trade.SetExpertMagicNumber(MagicNumber);
    trade.SetDeviationInPoints(10);
    trade.SetTypeFilling(ORDER_FILLING_FOK);
    
    // Initialize daily tracking
    dailyStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
    lastTradeDate = TimeCurrent();
    
    // Initialize order block
    currentOrderBlock.isValid = false;
    
    Print("=== Order Block MA EA Initialized ===");
    Print("Symbol: ", _Symbol);
    Print("Timeframe: M30");
    Print("Risk Per Trade: ", RiskPercent, "%");
    Print("MA Periods: ", FastMA_Period, "/", SlowMA_Period);
    Print("=====================================");
    
    return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    // Release indicator handles
    IndicatorRelease(fastMA_handle);
    IndicatorRelease(slowMA_handle);
    
    // Clean up chart objects
    if(ShowVisuals)
        CleanupChartObjects();
    
    Print("EA Deinitialized. Reason: ", reason);
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
    // Wait for new bar
    static datetime lastBarTime = 0;
    datetime currentBarTime = iTime(_Symbol, PERIOD_M30, 0);
    
    if(currentBarTime == lastBarTime)
        return;
    
    lastBarTime = currentBarTime;
    
    // Check if new day - reset daily counters
    ResetDailyCounters();
    
    // Check daily loss limit
    if(CheckDailyLossLimit())
    {
        Comment("DAILY LOSS LIMIT REACHED - Trading Stopped");
        return;
    }
    
    // Check spread
    if(!CheckSpread())
    {
        Comment("Spread too high: ", GetCurrentSpread(), " pips");
        return;
    }
    
    // Check if we have open position
    if(HasOpenPosition())
    {
        ManageOpenPosition();
        return;
    }
    
    // Check trade limits
    if(tradesThisSession >= MaxTradesPerSession)
    {
        Comment("Max trades per session reached");
        return;
    }
    
    if(tradesToday >= MaxTradesPerDay)
    {
        Comment("Max trades per day reached");
        return;
    }
    
    // Main trading logic
    datetime nyTime = GetNewYorkTime();
    
    // Step 1: Check if we're in NY session (20:00-00:00)
    if(!IsNYSessionActive(nyTime))
    {
        // Check for MA cross outside session (for delayed confirmation)
        CheckMACross();
        Comment("Waiting for NY Session (20:00-00:00 NY Time)\nCurrent NY Time: ", TimeToString(nyTime, TIME_MINUTES));
        return;
    }
    
    // Step 2: Check for news events
    if(UseNewsFilter && IsNewsTime())
    {
        Comment("NEWS FILTER ACTIVE - No trading during high-impact news");
        return;
    }
    
    // Step 3: Check for MA cross
    CheckMACross();
    
    // Step 4: Validate MA cross age
    if(!IsValidMACross())
    {
        Comment("Waiting for valid MA cross signal...");
        return;
    }
    
    // Step 5: Check for structure break
    if(!structureBreakDetected)
    {
        CheckStructureBreak();
    }
    
    // Step 6: If structure broken, identify order block
    if(structureBreakDetected && !currentOrderBlock.isValid)
    {
        IdentifyOrderBlock();
    }
    
    // Step 7: Check for retracement to order block and entry
    if(currentOrderBlock.isValid)
    {
        CheckRetracementEntry();
    }
    
    // Update comment
    UpdateComment();
}

//+------------------------------------------------------------------+
//| Check for MA Cross                                               |
//+------------------------------------------------------------------+
void CheckMACross()
{
    double fastMA[], slowMA[];
    ArraySetAsSeries(fastMA, true);
    ArraySetAsSeries(slowMA, true);
    
    if(CopyBuffer(fastMA_handle, 0, 0, 3, fastMA) < 3) return;
    if(CopyBuffer(slowMA_handle, 0, 0, 3, slowMA) < 3) return;
    
    // Check for bullish cross (fast crosses above slow)
    if(fastMA[1] > slowMA[1] && fastMA[2] <= slowMA[2])
    {
        if(maCrossDirection != 1 || (TimeCurrent() - lastMACrossTime) > 3600) // New cross or > 1 hour old
        {
            lastMACrossTime = iTime(_Symbol, PERIOD_M30, 1);
            maCrossDirection = 1;
            maCrossPrice = fastMA[1];
            
            // Reset structure break detection for new cross
            structureBreakDetected = false;
            currentOrderBlock.isValid = false;
            
            if(ShowVisuals)
                DrawArrow("MA_Cross_" + TimeToString(lastMACrossTime), lastMACrossTime, maCrossPrice, clrLime, 233);
            
            Print("BULLISH MA CROSS detected at ", TimeToString(lastMACrossTime));
        }
    }
    // Check for bearish cross (fast crosses below slow)
    else if(fastMA[1] < slowMA[1] && fastMA[2] >= slowMA[2])
    {
        if(maCrossDirection != -1 || (TimeCurrent() - lastMACrossTime) > 3600)
        {
            lastMACrossTime = iTime(_Symbol, PERIOD_M30, 1);
            maCrossDirection = -1;
            maCrossPrice = fastMA[1];
            
            structureBreakDetected = false;
            currentOrderBlock.isValid = false;
            
            if(ShowVisuals)
                DrawArrow("MA_Cross_" + TimeToString(lastMACrossTime), lastMACrossTime, maCrossPrice, clrRed, 234);
            
            Print("BEARISH MA CROSS detected at ", TimeToString(lastMACrossTime));
        }
    }
}

//+------------------------------------------------------------------+
//| Validate MA Cross Age and Separation                             |
//+------------------------------------------------------------------+
bool IsValidMACross()
{
    if(maCrossDirection == 0) return false;
    
    // Check cross age
    int hoursSinceCross = (int)((TimeCurrent() - lastMACrossTime) / 3600);
    if(hoursSinceCross > MaxMACrossAge)
    {
        return false;
    }
    
    // Check MA separation
    double fastMA[], slowMA[];
    ArraySetAsSeries(fastMA, true);
    ArraySetAsSeries(slowMA, true);
    
    if(CopyBuffer(fastMA_handle, 0, 1, 1, fastMA) < 1) return false;
    if(CopyBuffer(slowMA_handle, 0, 1, 1, slowMA) < 1) return false;
    
    double separation = MathAbs(fastMA[0] - slowMA[0]) / _Point;
    
    if(separation < MinMA_Separation)
    {
        return false;
    }
    
    // Check MA alignment
    if(maCrossDirection == 1 && fastMA[0] <= slowMA[0]) return false;
    if(maCrossDirection == -1 && fastMA[0] >= slowMA[0]) return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Check for Structure Break                                        |
//+------------------------------------------------------------------+
void CheckStructureBreak()
{
    if(maCrossDirection == 0) return;
    
    double swingLevel = 0;
    
    if(maCrossDirection == 1)
    {
        // Looking for swing low break (bullish)
        swingLevel = FindSwingLow(SwingLookback);
        
        if(swingLevel > 0)
        {
            double close = iClose(_Symbol, PERIOD_M30, 1);
            
            if(close > swingLevel)
            {
                structureBreakDetected = true;
                structureBreakLevel = swingLevel;
                structureBreakTime = iTime(_Symbol, PERIOD_M30, 1);
                
                if(ShowVisuals)
                    DrawHorizontalLine("Structure_Break", swingLevel, clrYellow, STYLE_SOLID, 2);
                
                Print("BULLISH STRUCTURE BREAK detected at ", swingLevel);
            }
        }
    }
    else if(maCrossDirection == -1)
    {
        // Looking for swing high break (bearish)
        swingLevel = FindSwingHigh(SwingLookback);
        
        if(swingLevel > 0)
        {
            double close = iClose(_Symbol, PERIOD_M30, 1);
            
            if(close < swingLevel)
            {
                structureBreakDetected = true;
                structureBreakLevel = swingLevel;
                structureBreakTime = iTime(_Symbol, PERIOD_M30, 1);
                
                if(ShowVisuals)
                    DrawHorizontalLine("Structure_Break", swingLevel, clrYellow, STYLE_SOLID, 2);
                
                Print("BEARISH STRUCTURE BREAK detected at ", swingLevel);
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Find Swing Low                                                   |
//+------------------------------------------------------------------+
double FindSwingLow(int lookback)
{
    int searchBars = 20;
    
    for(int i = lookback; i < searchBars; i++)
    {
        double pivotLow = iLow(_Symbol, PERIOD_M30, i);
        bool isSwing = true;
        
        // Check left and right candles
        for(int j = i - lookback; j <= i + lookback; j++)
        {
            if(j == i || j < 0) continue;
            
            double compareLow = iLow(_Symbol, PERIOD_M30, j);
            if(compareLow < pivotLow)
            {
                isSwing = false;
                break;
            }
        }
        
        if(isSwing)
            return pivotLow;
    }
    
    return 0;
}

//+------------------------------------------------------------------+
//| Find Swing High                                                  |
//+------------------------------------------------------------------+
double FindSwingHigh(int lookback)
{
    int searchBars = 20;
    
    for(int i = lookback; i < searchBars; i++)
    {
        double pivotHigh = iHigh(_Symbol, PERIOD_M30, i);
        bool isSwing = true;
        
        // Check left and right candles
        for(int j = i - lookback; j <= i + lookback; j++)
        {
            if(j == i || j < 0) continue;
            
            double compareHigh = iHigh(_Symbol, PERIOD_M30, j);
            if(compareHigh > pivotHigh)
            {
                isSwing = false;
                break;
            }
        }
        
        if(isSwing)
            return pivotHigh;
    }
    
    return 0;
}

//+------------------------------------------------------------------+
//| Identify Order Block After Structure Break                       |
//+------------------------------------------------------------------+
void IdentifyOrderBlock()
{
    int searchBars = 20;
    
    if(maCrossDirection == 1)
    {
        // Find the bearish candle that created the swing low
        for(int i = 1; i < searchBars; i++)
        {
            double candleLow = iLow(_Symbol, PERIOD_M30, i);
            
            // Check if this is close to our structure break level
            if(MathAbs(candleLow - structureBreakLevel) < 10 * _Point)
            {
                // This is the order block candle
                currentOrderBlock.high = iHigh(_Symbol, PERIOD_M30, i);
                currentOrderBlock.low = candleLow;
                currentOrderBlock.time = iTime(_Symbol, PERIOD_M30, i);
                currentOrderBlock.direction = 1;
                
                // Calculate optimal entry zone (lower 50% for longs)
                double range = currentOrderBlock.high - currentOrderBlock.low;
                currentOrderBlock.entryHigh = currentOrderBlock.low + (range * (OrderBlock_EntryZone / 100.0));
                currentOrderBlock.entryLow = currentOrderBlock.low;
                
                currentOrderBlock.isValid = true;
                
                if(ShowVisuals)
                {
                    DrawRectangle("OrderBlock", currentOrderBlock.time, currentOrderBlock.high, 
                                 TimeCurrent(), currentOrderBlock.low, clrMediumPurple);
                    DrawRectangle("EntryZone", currentOrderBlock.time, currentOrderBlock.entryHigh, 
                                 TimeCurrent(), currentOrderBlock.entryLow, clrPurple);
                }
                
                Print("BULLISH ORDER BLOCK identified: ", currentOrderBlock.low, " - ", currentOrderBlock.high);
                break;
            }
        }
    }
    else if(maCrossDirection == -1)
    {
        // Find the bullish candle that created the swing high
        for(int i = 1; i < searchBars; i++)
        {
            double candleHigh = iHigh(_Symbol, PERIOD_M30, i);
            
            if(MathAbs(candleHigh - structureBreakLevel) < 10 * _Point)
            {
                currentOrderBlock.high = candleHigh;
                currentOrderBlock.low = iLow(_Symbol, PERIOD_M30, i);
                currentOrderBlock.time = iTime(_Symbol, PERIOD_M30, i);
                currentOrderBlock.direction = -1;
                
                // Calculate optimal entry zone (upper 50% for shorts)
                double range = currentOrderBlock.high - currentOrderBlock.low;
                currentOrderBlock.entryLow = currentOrderBlock.high - (range * (OrderBlock_EntryZone / 100.0));
                currentOrderBlock.entryHigh = currentOrderBlock.high;
                
                currentOrderBlock.isValid = true;
                
                if(ShowVisuals)
                {
                    DrawRectangle("OrderBlock", currentOrderBlock.time, currentOrderBlock.high, 
                                 TimeCurrent(), currentOrderBlock.low, clrMediumPurple);
                    DrawRectangle("EntryZone", currentOrderBlock.time, currentOrderBlock.entryHigh, 
                                 TimeCurrent(), currentOrderBlock.entryLow, clrPurple);
                }
                
                Print("BEARISH ORDER BLOCK identified: ", currentOrderBlock.low, " - ", currentOrderBlock.high);
                break;
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Check for Retracement and Entry                                  |
//+------------------------------------------------------------------+
void CheckRetracementEntry()
{
    if(!currentOrderBlock.isValid) return;
    
    double currentClose = iClose(_Symbol, PERIOD_M30, 1);
    double currentHigh = iHigh(_Symbol, PERIOD_M30, 1);
    double currentLow = iLow(_Symbol, PERIOD_M30, 1);
    
    if(currentOrderBlock.direction == 1)  // Bullish setup
    {
        // Check if price has retraced into entry zone
        bool inEntryZone = (currentClose >= currentOrderBlock.entryLow && 
                           currentClose <= currentOrderBlock.entryHigh);
        
        if(inEntryZone)
        {
            if(WaitForRejection)
            {
                // Wait for next candle to close above entry zone (rejection)
                double previousClose = iClose(_Symbol, PERIOD_M30, 2);
                
                // Check if previous candle was in zone and current closed above
                if(previousClose <= currentOrderBlock.entryHigh && currentClose > currentOrderBlock.entryHigh)
                {
                    ExecuteLongTrade();
                }
            }
            else
            {
                // Check for rejection wick (wick into zone, close above)
                double wickLength = currentClose - currentLow;
                double candleRange = currentHigh - currentLow;
                
                if(wickLength > (candleRange * 0.4) && currentClose > currentOrderBlock.entryHigh)
                {
                    ExecuteLongTrade();
                }
            }
        }
    }
    else if(currentOrderBlock.direction == -1)  // Bearish setup
    {
        bool inEntryZone = (currentClose <= currentOrderBlock.entryHigh && 
                           currentClose >= currentOrderBlock.entryLow);
        
        if(inEntryZone)
        {
            if(WaitForRejection)
            {
                double previousClose = iClose(_Symbol, PERIOD_M30, 2);
                
                if(previousClose >= currentOrderBlock.entryLow && currentClose < currentOrderBlock.entryLow)
                {
                    ExecuteShortTrade();
                }
            }
            else
            {
                double wickLength = currentHigh - currentClose;
                double candleRange = currentHigh - currentLow;
                
                if(wickLength > (candleRange * 0.4) && currentClose < currentOrderBlock.entryLow)
                {
                    ExecuteShortTrade();
                }
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Execute Long Trade                                               |
//+------------------------------------------------------------------+
void ExecuteLongTrade()
{
    double entry = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    double sl = currentOrderBlock.low - (SL_Buffer_Pips * _Point);
    double slDistance = entry - sl;
    double tp = entry + (slDistance * MinRiskReward);
    
    double lotSize = CalculateLotSize(slDistance);
    
    if(lotSize > 0)
    {
        if(trade.Buy(lotSize, _Symbol, entry, sl, tp, "OB Long"))
        {
            Print("LONG TRADE EXECUTED: Entry=", entry, " SL=", sl, " TP=", tp, " Lots=", lotSize);
            
            tradesThisSession++;
            tradesToday++;
            
            // Invalidate order block after entry
            currentOrderBlock.isValid = false;
            structureBreakDetected = false;
        }
        else
        {
            Print("Trade execution failed: ", trade.ResultRetcodeDescription());
        }
    }
}

//+------------------------------------------------------------------+
//| Execute Short Trade                                              |
//+------------------------------------------------------------------+
void ExecuteShortTrade()
{
    double entry = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    double sl = currentOrderBlock.high + (SL_Buffer_Pips * _Point);
    double slDistance = sl - entry;
    double tp = entry - (slDistance * MinRiskReward);
    
    double lotSize = CalculateLotSize(slDistance);
    
    if(lotSize > 0)
    {
        if(trade.Sell(lotSize, _Symbol, entry, sl, tp, "OB Short"))
        {
            Print("SHORT TRADE EXECUTED: Entry=", entry, " SL=", sl, " TP=", tp, " Lots=", lotSize);
            
            tradesThisSession++;
            tradesToday++;
            
            currentOrderBlock.isValid = false;
            structureBreakDetected = false;
        }
        else
        {
            Print("Trade execution failed: ", trade.ResultRetcodeDescription());
        }
    }
}

//+------------------------------------------------------------------+
//| Calculate Lot Size Based on Risk                                 |
//+------------------------------------------------------------------+
double CalculateLotSize(double slDistance)
{
    double balance = AccountInfoDouble(ACCOUNT_BALANCE);
    double riskAmount = balance * (RiskPercent / 100.0);
    
    double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
    double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
    
    double slPips = slDistance / _Point;
    double lotSize = (riskAmount / slPips) / tickValue;
    
    // Normalize lot size
    double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
    double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
    double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
    
    lotSize = MathFloor(lotSize / lotStep) * lotStep;
    lotSize = MathMax(minLot, MathMin(maxLot, lotSize));
    
    return lotSize;
}

//+------------------------------------------------------------------+
//| Manage Open Position                                             |
//+------------------------------------------------------------------+
void ManageOpenPosition()
{
    if(!position.Select(_Symbol)) return;
    if(position.Magic() != MagicNumber) return;
    
    // Could add trailing stop logic here
    // For now, let SL/TP handle exits
}

//+------------------------------------------------------------------+
//| Check if we have open position                                   |
//+------------------------------------------------------------------+
bool HasOpenPosition()
{
    for(int i = PositionsTotal() - 1; i >= 0; i--)
    {
        if(position.SelectByIndex(i))
        {
            if(position.Symbol() == _Symbol && position.Magic() == MagicNumber)
                return true;
        }
    }
    return false;
}

//+------------------------------------------------------------------+
//| Get New York Time                                                |
//+------------------------------------------------------------------+
datetime GetNewYorkTime()
{
    datetime brokerTime = TimeCurrent();
    bool isDST = IsDST_NewYork(brokerTime);
    
    int nyOffset = isDST ? -4 : -5;
    datetime nyTime = brokerTime + (nyOffset - BrokerGMTOffset) * 3600;
    
    return nyTime;
}

//+------------------------------------------------------------------+
//| Check if DST active in New York                                  |
//+------------------------------------------------------------------+
bool IsDST_NewYork(datetime checkTime)
{
    MqlDateTime dt;
    TimeToStruct(checkTime, dt);
    
    int year = dt.year;
    
    datetime dstStart = GetSecondSunday(year, 3) + 2 * 3600;
    datetime dstEnd = GetFirstSunday(year, 11) + 2 * 3600;
    
    return (checkTime >= dstStart && checkTime < dstEnd);
}

//+------------------------------------------------------------------+
//| Get second Sunday of month                                       |
//+------------------------------------------------------------------+
datetime GetSecondSunday(int year, int month)
{
    MqlDateTime dt;
    dt.year = year;
    dt.mon = month;
    dt.day = 1;
    dt.hour = 0;
    dt.min = 0;
    dt.sec = 0;
    
    datetime firstDay = StructToTime(dt);
    TimeToStruct(firstDay, dt);
    
    int firstDOW = dt.day_of_week;
    int daysToFirstSunday = (firstDOW == 0) ? 0 : (7 - firstDOW);
    int secondSundayDay = daysToFirstSunday + 7 + 1;
    
    dt.day = secondSundayDay;
    return StructToTime(dt);
}

//+------------------------------------------------------------------+
//| Get first Sunday of month                                        |
//+------------------------------------------------------------------+
datetime GetFirstSunday(int year, int month)
{
    MqlDateTime dt;
    dt.year = year;
    dt.mon = month;
    dt.day = 1;
    dt.hour = 0;
    dt.min = 0;
    dt.sec = 0;
    
    datetime firstDay = StructToTime(dt);
    TimeToStruct(firstDay, dt);
    
    int firstDOW = dt.day_of_week;
    int daysToFirstSunday = (firstDOW == 0) ? 0 : (7 - firstDOW);
    
    dt.day = 1 + daysToFirstSunday;
    return StructToTime(dt);
}

//+------------------------------------------------------------------+
//| Check if NY session active                                       |
//+------------------------------------------------------------------+
bool IsNYSessionActive(datetime nyTime)
{
    MqlDateTime dt;
    TimeToStruct(nyTime, dt);
    
    int hour = dt.hour;
    
    // 20:00 to 23:59 (session ends at midnight)
    return (hour >= SessionStartHour || hour < SessionEndHour);
}

//+------------------------------------------------------------------+
//| Check if news time (placeholder - needs calendar implementation) |
//+------------------------------------------------------------------+
bool IsNewsTime()
{
    if(!UseNewsFilter) return false;
    
    // Use MQL5 Calendar API
    MqlCalendarValue values[];
    datetime startTime = TimeCurrent();
    datetime endTime = startTime + 86400;  // Next 24 hours
    
    if(CalendarValueHistory(values, startTime, endTime, NULL, NULL) > 0)
    {
        for(int i = 0; i < ArraySize(values); i++)
        {
            MqlCalendarEvent event;
            if(CalendarEventById(values[i].event_id, event))
            {
                // Check if high impact USD event
                if(event.importance == CALENDAR_IMPORTANCE_HIGH)
                {
                    MqlCalendarCountry country;
                    if(CalendarCountryById(event.country_id, country))
                    {
                        if(country.code == "US")
                        {
                            datetime eventTime = values[i].time;
                            long timeDiff = (long)(eventTime - TimeCurrent()) / 60;  // Minutes
                            
                            // Check if within buffer window
                            if(timeDiff >= -NewsBufferAfter && timeDiff <= NewsBufferBefore)
                            {
                                Print("High impact USD news detected: ", event.name, " at ", TimeToString(eventTime));
                                return true;
                            }
                        }
                    }
                }
            }
        }
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Check spread                                                     |
//+------------------------------------------------------------------+
bool CheckSpread()
{
    double spread = GetCurrentSpread();
    return (spread <= MaxSpreadPips);
}

//+------------------------------------------------------------------+
//| Get current spread in pips                                       |
//+------------------------------------------------------------------+
double GetCurrentSpread()
{
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    return (ask - bid) / _Point;
}

//+------------------------------------------------------------------+
//| Reset daily counters                                             |
//+------------------------------------------------------------------+
void ResetDailyCounters()
{
    MqlDateTime today, lastDay;
    TimeToStruct(TimeCurrent(), today);
    TimeToStruct(lastTradeDate, lastDay);
    
    if(today.day != lastDay.day)
    {
        tradesToday = 0;
        tradesThisSession = 0;
        dailyStartBalance = AccountInfoDouble(ACCOUNT_BALANCE);
        lastTradeDate = TimeCurrent();
        
        Print("New trading day - Counters reset");
    }
}

//+------------------------------------------------------------------+
//| Check daily loss limit                                           |
//+------------------------------------------------------------------+
bool CheckDailyLossLimit()
{
    double currentBalance = AccountInfoDouble(ACCOUNT_BALANCE);
    double dailyLoss = dailyStartBalance - currentBalance;
    double lossPercent = (dailyLoss / dailyStartBalance) * 100.0;
    
    if(lossPercent >= MaxDailyLossPercent)
    {
        Print("DAILY LOSS LIMIT REACHED: ", lossPercent, "%");
        return true;
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Update chart comment                                             |
//+------------------------------------------------------------------+
void UpdateComment()
{
    string comment = "=== ORDER BLOCK MA EA ===\n";
    comment += "NY Time: " + TimeToString(GetNewYorkTime(), TIME_MINUTES) + "\n";
    comment += "Session Active: " + (IsNYSessionActive(GetNewYorkTime()) ? "YES" : "NO") + "\n";
    comment += "Spread: " + DoubleToString(GetCurrentSpread(), 1) + " pips\n\n";
    
    comment += "MA Cross: ";
    if(maCrossDirection == 1)
        comment += "BULLISH (" + TimeToString(lastMACrossTime, TIME_MINUTES) + ")\n";
    else if(maCrossDirection == -1)
        comment += "BEARISH (" + TimeToString(lastMACrossTime, TIME_MINUTES) + ")\n";
    else
        comment += "NONE\n";
    
    comment += "Structure Break: " + (structureBreakDetected ? "YES" : "NO") + "\n";
    comment += "Order Block Valid: " + (currentOrderBlock.isValid ? "YES" : "NO") + "\n\n";
    
    comment += "Trades This Session: " + IntegerToString(tradesThisSession) + "/" + IntegerToString(MaxTradesPerSession) + "\n";
    comment += "Trades Today: " + IntegerToString(tradesToday) + "/" + IntegerToString(MaxTradesPerDay) + "\n";
    
    double currentBalance = AccountInfoDouble(ACCOUNT_BALANCE);
    double dailyPL = currentBalance - dailyStartBalance;
    comment += "Daily P/L: " + DoubleToString(dailyPL, 2) + " (" + DoubleToString((dailyPL/dailyStartBalance)*100, 2) + "%)\n";
    
    Comment(comment);
}

//+------------------------------------------------------------------+
//| Draw arrow on chart                                              |
//+------------------------------------------------------------------+
void DrawArrow(string name, datetime time, double price, color clr, int code)
{
    ObjectCreate(0, name, OBJ_ARROW, 0, time, price);
    ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
    ObjectSetInteger(0, name, OBJPROP_ARROWCODE, code);
    ObjectSetInteger(0, name, OBJPROP_WIDTH, 2);
}

//+------------------------------------------------------------------+
//| Draw horizontal line                                             |
//+------------------------------------------------------------------+
void DrawHorizontalLine(string name, double price, color clr, ENUM_LINE_STYLE style, int width)
{
    ObjectCreate(0, name, OBJ_HLINE, 0, 0, price);
    ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
    ObjectSetInteger(0, name, OBJPROP_STYLE, style);
    ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
}

//+------------------------------------------------------------------+
//| Draw rectangle                                                   |
//+------------------------------------------------------------------+
void DrawRectangle(string name, datetime time1, double price1, datetime time2, double price2, color clr)
{
    ObjectCreate(0, name, OBJ_RECTANGLE, 0, time1, price1, time2, price2);
    ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
    ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_SOLID);
    ObjectSetInteger(0, name, OBJPROP_WIDTH, 1);
    ObjectSetInteger(0, name, OBJPROP_BACK, true);
    ObjectSetInteger(0, name, OBJPROP_FILL, true);
}

//+------------------------------------------------------------------+
//| Cleanup chart objects                                            |
//+------------------------------------------------------------------+
void CleanupChartObjects()
{
    int totalObjects = ObjectsTotal(0);
    
    for(int i = totalObjects - 1; i >= 0; i--)
    {
        string objName = ObjectName(0, i);
        
        if(StringFind(objName, "MA_Cross_") >= 0 ||
           StringFind(objName, "Structure_Break") >= 0 ||
           StringFind(objName, "OrderBlock") >= 0 ||
           StringFind(objName, "EntryZone") >= 0)
        {
            ObjectDelete(0, objName);
        }
    }
}
