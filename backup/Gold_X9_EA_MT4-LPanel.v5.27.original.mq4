//+------------------------------------------------------------------+
//|                                            Gold_X9_EA_MT4-v4.60_MagmaWarRoom_LPanel.mq4 |
//|                                    Copyright 2026, Gold X9 System |
//|                                   Gold Multi-Strategy Breakout EA |
//+------------------------------------------------------------------+
#property copyright "Copyright 2026, Gold X9 System"
#property link      "https://example.com"
#property version   "5.27"
#property strict
#property description "Gold X9 Multi-Strategy Breakout EA for MetaTrader 4"
#property description "BUILD 5.27 - no duplicated panels, one bottom line on any window size"

//--- Enums
enum ENUM_LOT_SIZING
  {
   LOT_FIXED         = 1, // Fixed Lots
   LOT_TIERED        = 2, // Tiered Lot Sizing (1-100)
   LOT_RISK_FACTOR   = 3, // Risk Scale Factor (Legacy %)
   LOT_TRUE_RISK_PCT = 4, // True % Risk by SL Distance
   LOT_COMPOUND      = 5  // Compound Ladder (each account doubling = +1 step)
  };

enum ENUM_TRADE_FREQ
  {
   FREQ_EXTREMELY_LOW = 1, // Strategies 1-3 (D1)
   FREQ_LOW           = 2, // Strategies 1-5 (D1 + H4 + H1)
   FREQ_MODERATE      = 3, // Strategies 1-7 (D1 + H4 + H1)
   FREQ_HIGH          = 4, // Strategies 1-8 (D1 + H4 + H1)
   FREQ_VERY_HIGH     = 5, // All 9 Strategies (D1 + H4 + H1 + M15)
   FREQ_MANUAL        = 6  // Manual Selection Below
  };

//--- Sub-Strategy Configuration Struct
struct SubStrategyConfig
  {
   int               id;
   string            name;
   string            short_name;
   ENUM_TIMEFRAMES   tf;
   int               fractal_left;
   int               fractal_right;
   double            buy_offset_pct;
   double            sell_offset_pct;
   double            stop_loss_pct;
   double            take_profit_pct;
   double            breakeven_trigger_pct;
   double            breakeven_lock_pct;
   double            trailing_trigger_pct;
   double            trailing_dist_pct;
   double            max_trailing_pct;
   double            salvage_trigger_pct;
   double            salvage_target_pct;
   double            risk_weight;
   bool              active;
  };

//--- Per-Strategy Runtime Cache
struct StrategyRuntime
  {
   datetime          last_bar_time;
   double            cached_swing_high;
   double            cached_swing_low;
   bool              cached_valid;
   datetime          last_close_time;
  };

//--- In-Panel Equity Curve Sample Struct
struct EquityPoint
  {
   datetime          time;
   double            balance;
   double            equity;
   double            hwm;
  };

//--- Profit Analyser Tracker Daily Row Struct
struct DailyProfitRow
  {
   int               day_id;       // YYYYMMDD
   double            lots;         // Total closed lots
   double            profit;       // Net realized P/L (profit + swap + comm)
   double            gain_pct;     // Daily % gain vs day start balance
   double            start_balance;// Balance at the start of the day
   int               trades;       // Closed trades in the day (wins + losses + flat)
   int               wins;         // Winning closed trades
   int               losses;       // Losing closed trades
   double            win_rate;     // Daily win rate %
  };

//--- Profit Analyser period aggregates (TODAY / WEEK / MONTH / TOTAL)
struct PeriodStat
  {
   int               trades;
   int               wins;
   int               losses;
   int               longs;
   int               shorts;
   double            net;
   double            gp;           // Gross profit
   double            gl;           // Gross loss (absolute)
   double            cum;          // Running cumulative within the period
   double            peak;         // Cumulative peak
   double            dd;           // Max drawdown inside the period (money)
   double            best;
   double            worst;
   double            lots;
  };

//--- Input Parameters
extern string           InpHeader0             = "=== 0. Visual Dashboard Panel (Solid Raised Neon Pro) ===";
extern bool             InpShowPanel           = true;           // Enable Left Command HUD Panel
extern bool             InpShowEquityPanel     = true;           // Enable In-Panel Equity Curve Widget
extern bool             InpShowProfitPanel     = true;           // Enable Profit Analyser Tracker Panel
extern bool             InpEnableNeonEffect    = true;           // Enable Solid Raised + Neon Glow Style
extern bool             InpShowSwingLines      = true;           // Draw Fractal Swing Lines on Chart
extern bool             InpApplyChartTheme     = true;           // Apply TradingView Slate Chart Theme on Init
extern color            InpPanelBgColor        = C'20,24,36';    // Panel Background Color (#141824)
extern color            InpPanelCardColor      = C'28,34,50';    // Inner Card Background Color (#1C2232)
extern color            InpPanelHeaderColor    = C'41,98,255';   // Panel Primary Accent Color (#2962FF)
extern color            InpPanelTextColor      = C'232,240,252'; // Primary Text Color (#E8F0FC)
extern color            InpPanelMutedColor     = C'145,158,180'; // Muted Label Color (#919EB4)
extern int              InpPanelX              = 0;              // Left Panel X Position (Pixels)
extern int              InpPanelY              = 0;              // Left Panel Y Position (Pixels)
extern int              InpEqPanelMarginX      = 0;              // Right Panels Right Margin (Pixels)
extern int              InpEqPanelMarginY      = 0;              // Equity Panel Bottom Margin (Pixels)
extern int              InpPaPanelY            = 0;              // Profit Analyser Top Y Position (Pixels)
extern bool             InpPaShowPeriodStats   = true;           // Profit Analyser: Day/Week/Month/Total Analytics Block
extern bool             InpShowCandleCountdown = true;           // Candle Countdown Box (Solid Raised, Follows Current Candle)
extern string           InpHeader0b            = "--- Image Skin (3D Bitmap UI) ---";
extern bool             InpUseImageSkin        = false;          // Use Image Skin (copy assets to MQL4\Images\GoldX9 first)
extern string           InpSkinFolder          = "";             // Sub-folder inside MQL4\Images ("" = Images root)
extern string           InpSkinExt             = ".bmp";          // Skin File Format (.bmp is native for MT4)
extern bool             InpSkinButtonHover     = true;           // Highlight Buttons on Mouse Hover
extern color            InpCountdownBgColor    = C'20,24,36';    // Countdown Box Background
extern color            InpCountdownTextColor  = C'0,230,200';   // Countdown Box Accent / Digits Color

extern string           InpHeader1             = "=== 1. Trade Setup ===";
extern int              InpMagicNumber         = 909090;         // EA Base Magic Number
extern string           InpTradeComment        = "Gold_X9_MT4";    // Order Comment
extern double           InpMaxSpreadPoints     = 100.0;          // Max Allowed Spread (Points)
extern int              InpSlippagePoints      = 30;             // Max Slippage (Points)
extern int              InpFractalMaxSearch    = 200;            // Max Lookback Bars for Swing Points
extern bool             InpCancelOppositePend  = true;           // OCO: Cancel Opposite Pending on Fill
extern int              InpCooldownMinutes     = 5;              // Re-entry Cooldown After Close (Min)
extern int              InpMaxOpenPositions    = 3;              // Max Concurrent Open Positions (0=Unlimited)
extern double           InpMinOrderSpacingPct  = 0.05;           // Min Price Spacing Between Same-Side Orders (%)

extern string           InpHeader2             = "=== 2. Strategy Activation ===";
extern ENUM_TRADE_FREQ  InpTradeFrequency      = FREQ_VERY_HIGH; // Frequency Profile
extern bool             InpRunStrategy1        = true;           // Run Strategy 1 (D1 Swing 25/3)
extern bool             InpRunStrategy2        = true;           // Run Strategy 2 (D1 Swing 15/3)
extern bool             InpRunStrategy3        = true;           // Run Strategy 3 (D1 Swing 7/2)
extern bool             InpRunStrategy4        = true;           // Run Strategy 4 (H4 Trend 12/8)
extern bool             InpRunStrategy5        = true;           // Run Strategy 5 (H1 Room 10/6)
extern bool             InpRunStrategy6        = true;           // Run Strategy 6 (H1 Room 8/5)
extern bool             InpRunStrategy7        = true;           // Run Strategy 7 (H1 Leash 6/4)
extern bool             InpRunStrategy8        = true;           // Run Strategy 8 (H1 Leash 5/3)
extern bool             InpRunStrategy9        = true;           // Run Strategy 9 (M15 Scalp 5/5)

extern string           InpHeader3             = "=== 3. Money Management ===";
extern ENUM_LOT_SIZING  InpLotSizingMethod     = LOT_FIXED;      // Lot Sizing Method
extern int              InpTieredLotsValue     = 50;             // Tiered Meter (1-100)
extern double           InpFixedLotSize        = 0.01;           // Fixed Lot Size
extern double           InpRiskScaleFactor     = 1.0;            // Risk Scale / True Risk (%)
extern double           InpMaxLotCap           = 50.0;           // Maximum Lot Cap Per Order

extern string           InpHeader3b            = "--- Compound Ladder (LOT_COMPOUND) ---";
extern double           InpCompoundBaseLot     = 0.01;           // Starting Lot of the Ladder
extern double           InpCompoundStepLot     = 0.01;           // Lot Added at Every Account Doubling
extern double           InpCompoundStartBalance= 0.0;            // Ladder Base Balance (0 = Auto: Balance at First Run)
extern double           InpCompoundDownBufferPct = 3.0;          // Step-Down Buffer (% Below Level Before Reducing)
extern bool             InpCompoundPersist     = true;           // Remember Base/Level Across Restarts

extern string           InpHeader4             = "=== 4. Risk Safeguards ===";
extern double           InpMaxDailyDDPercent   = 10.0;           // Max Daily Equity Drawdown (%)
extern double           InpMaxTotalDDPercent   = 50.0;           // Max Total/HWM Equity Drawdown (%)
extern bool             InpEnableRandomizer    = false;          // Prop Firm Randomizer Offsets
extern int              InpRandomMaxPoints     = 15;             // Random Point Variation (+/- Points)
extern double           InpPendingExpiryHours  = 4.0;            // Pending Order Expiration (Hours)
extern double           InpMinClearancePct     = 0.02;           // Min Clearance from Swing %

extern string           InpHeader5             = "=== 5. HTML Backtest Report ===";
extern bool             InpGenerateHtmlReport  = true;           // Write HTML report when Tester finishes
extern string           InpHtmlReportName      = "GoldX9_Backtest"; // HTML report file name (no extension)
extern bool             InpHtmlCsvExport       = true;           // Also export ALL trades to CSV
extern string           InpHtmlStressPoints    = "10,25,50";     // Slippage stress levels (points)

extern string           InpHeader6             = "=== 6. Analysis Filters (from 11-month study) ===";
extern string           InpDisableStrategies   = "2,3,9";        // Hard-disable strategies by number (e.g. 2,3,9)
extern string           InpBlockHours          = "11,12,19";     // Blocked entry hours, server time (e.g. 11,12,19)
extern double           InpMaxLossPerTradeUSD  = 14.0;           // Hard money stop per trade in account currency (0=OFF)

//--- Equity Curve & Profit Analyser Constants
#define EQ_MAX_POINTS    500
#define EQ_PANEL_W       486
#define EQ_PANEL_H       250
#define EQ_BMP_W         462
#define EQ_BMP_H         168
#define PA_PANEL_W       566
#define PA_ROWS_SHOWN    5
#define PA_AN_BLOCK_H    108
#define PA_SHORT_H       (PA_ROWS_SHOWN * 24 + 130)
#define PA_FULL_H        (PA_SHORT_H + PA_AN_BLOCK_H + 12)
#define PA_PERIODS       4

//--- BUILD 5.25: one common bottom line for every panel (tile-asset layout)
#define PA_HEAD_H        60        // profit analyser header slice
#define PA_FOOT_H        190       // summary strip + analytics + footnote slice
#define PA_BODY_TILE     96        // seam-free body tile height
#define HUD_TOP_H        586       // main panel content slice
#define HUD_BODY_TILE    96
#define HUD_CAP_H        18
#define LAYOUT_GAP       12

#define CD_PREFIX        "GoldX9_CD_"
#define SKIN_BTN_MAX     40

//--- Global Variables
SubStrategyConfig m_strategies[9];
bool              m_hour_blocked[24];   // Analysis filter: blocked entry hours (server time)
int               m_blocked_count = 0;  // Number of blocked hours parsed at init
StrategyRuntime   m_runtime[9];
EquityPoint       m_eq_points[EQ_MAX_POINTS];
int               m_eq_count             = 0;
int               m_eq_closed_trades     = 0;
int               m_last_history_total   = -1;
bool              m_eq_dirty             = true;
double            m_eq_start_balance     = 0.0;
int               m_eq_filter_mode       = 0;     // 0=ALL, 1=TODAY
bool              m_eq_show_hwm          = true;
bool              m_eq_minimized         = false;
uint              m_eq_pixels[];
string            m_eq_res_name          = "";
DailyProfitRow    m_pa_days[];
int               m_pa_day_count         = 0;
int               m_pa_last_hist         = -1;
datetime          m_pa_last_day          = 0;
bool              m_pa_built             = false;
int               m_rep_tickets[];
datetime          m_rep_ct[];
datetime          m_rep_ot[];
double            m_rep_net[];
double            m_rep_lots[];
double            m_rep_dur[];
int               m_rep_type[];
int               m_rep_magic[];
int               m_rep_n               = 0;
int               m_rep_hist_seen       = -1;
int               m_rep_other_sym       = 0;
int               m_rep_bad_magic       = 0;
int               m_rep_pending         = 0;
int               m_rep_hist_total      = 0;
uint              m_rep_snap_ms         = 0;
double            m_comp_base            = 0.0;   // Compound ladder: base balance of the current ladder
int               m_comp_level           = 0;     // Compound ladder: current step (0 = base lot)

//--- Image skin registry (bitmap buttons + hover / pressed states)
string            m_sk_btn_name[SKIN_BTN_MAX];
string            m_sk_btn_slug[SKIN_BTN_MAX];
int               m_sk_btn_x[SKIN_BTN_MAX];
int               m_sk_btn_y[SKIN_BTN_MAX];
int               m_sk_btn_w[SKIN_BTN_MAX];
int               m_sk_btn_h[SKIN_BTN_MAX];
int               m_sk_btn_n            = 0;
int               m_sk_hover            = -1;
string            m_sk_last_click       = "";
uint              m_sk_last_click_ms    = 0;
string            m_sk_press            = "";
uint              m_sk_press_ms         = 0;
bool              m_sk_clean            = false;
bool              m_pa_minimized         = false;
double            m_pa_total_lots        = 0.0;
double            m_pa_total_profit      = 0.0;
double            m_pa_total_gain_pct    = 0.0;
int               m_pa_total_wins        = 0;
int               m_pa_total_losses      = 0;
PeriodStat        m_pa_period[PA_PERIODS];   // 0=TODAY 1=WEEK 2=MONTH 3=TOTAL
bool              m_pp_built             = false;
int               m_pp_hist              = -1;
datetime          m_pp_day               = 0;
int               m_last_chart_w         = 0;
int               m_last_chart_h         = 0;

//--- 5.25 shared layout (recomputed on every chart change)
int               m_lay_bot             = 0;     // common bottom line of HUD / EQ / PA
int               m_lay_hud_h           = 600;
int               m_lay_eq_x            = 0;
int               m_lay_eq_y            = 0;
int               m_lay_pa_x            = 0;
int               m_lay_pa_w            = PA_PANEL_W;
int               m_lay_pa_h            = 0;
int               m_lay_pa_rows         = 5;
double            m_lay_pa_pitch        = 24.0;
int               m_lay_cw             = 0;     // chart size the layout was built for
int               m_lay_ch             = 0;
string            m_sig_hud            = "";    // geometry signatures: a change
string            m_sig_pa             = "";    // wipes the panel before redrawing
string            m_sig_eq             = "";    // (kills stale / duplicated panels)

//--- 5.25 countdown card that rides the live price line
double            m_cd_y                = -1.0;  // smoothed Y (px)
int               m_cd_x                = -1;
double            m_initial_daily_equity = 0.0;
double            m_peak_equity          = 0.0;
datetime          m_last_day_bar         = 0;
bool              m_daily_halted         = false;
bool              m_total_halted         = false;
bool              m_user_paused          = false;
bool              m_panel_minimized      = false;
bool              m_show_swing_lines     = true;
datetime          m_last_panel_update    = 0;
string            m_gv_prefix            = "";

//--- GUI Object Prefixes
#define GUI_PREFIX    "GoldX9_GUI_"
#define GUI_EQ_PREFIX "GoldX9_EQ_"
#define GUI_PA_PREFIX "GoldX9_PA_"
#define SWING_PREFIX  "GoldX9_SWING_"

//--- Solid Raised Neon Pro Theme Colors (100% MT4-safe RGB)
#define CLR_POSITIVE      C'0,235,160'    // #00EBA0 Neon Bull Emerald
#define CLR_NEGATIVE      C'255,46,91'    // #FF2E5B Neon Bear Crimson
#define CLR_WARNING       C'255,184,0'    // #FFB800 Neon Amber
#define CLR_INFO          C'56,189,248'   // #38BDF8 Neon Sky Cyan
#define CLR_LIME          C'0,255,163'    // #00FFA3 Electric Equity Emerald
#define CLR_CYAN          C'0,229,255'    // #00E5FF Electric Neon Cyan
#define CLR_ORANGE        C'255,168,0'    // #FFA800 Salvage Neon Amber
#define CLR_MUTED         C'145,158,180'  // #919EB4 Muted Slate
#define CLR_WHITE         C'255,255,255'  // #FFFFFF Pure White
#define CLR_CARD2         C'34,41,60'     // #22293C Raised Sub-Card Surface
#define CLR_ROW_ALT       C'24,30,45'     // #181E2D Table Alternate Row
#define CLR_BORDER        C'58,72,102'    // #3A4866 Crisp Raised Slate Border
#define CLR_BTN_BG        C'32,39,58'     // #20273A Raised Button Surface
#define CLR_BTN_BORDER    C'0,170,210'    // #00AAD2 Subtle Neon Button Border
#define CLR_BTN_RED       C'68,20,34'     // #441422 Kill Button BG
#define CLR_BTN_RED_BD    C'255,46,91'    // #FF2E5B Neon Kill Button Border
#define CLR_BTN_RED_FG    C'255,110,138'  // #FF6E8A Kill Button Text
#define CLR_BTN_RST_BG    C'14,66,58'     // #0E423A Reset Halt Active BG
#define CLR_BTN_RST_HALT  C'120,24,48'    // #781830 Reset Halt Alert BG
#define CLR_TRACK_BG      C'14,18,28'     // #0E121C Sunken Meter Track BG
#define CLR_CANVAS_BG     C'16,20,32'     // #101420 Equity Canvas BG
#define CLR_BUY_BTN_FG    C'56,189,248'   // #38BDF8 Close Buy Text
#define CLR_SELL_BTN_FG   C'255,95,130'   // #FF5F82 Close Sell Text

//--- Multi-Layer Native MQL4 Neon Halo Colors
#define CLR_NEON_CYAN      C'0,229,255'   // #00E5FF Outer HUD Neon Tube
#define CLR_NEON_CYAN_MID  C'0,148,188'   // Mid Cyan Glow Rim
#define CLR_NEON_CYAN_DIM  C'10,58,82'    // Outer Cyan Halo
#define CLR_NEON_CORE_CYN  C'198,248,255' // Inner Cyan Filament

#define CLR_NEON_GRN       C'0,255,163'   // #00FFA3 Equity Neon Tube
#define CLR_NEON_GRN_MID   C'0,168,112'   // Mid Emerald Glow Rim
#define CLR_NEON_GRN_DIM   C'10,64,50'    // Outer Emerald Halo
#define CLR_NEON_CORE_GRN  C'200,255,234' // Inner Emerald Filament

#define CLR_NEON_RED       C'255,46,91'   // #FF2E5B Halt/Loss Neon Tube
#define CLR_NEON_RED_MID   C'175,30,65'   // Mid Red Glow Rim
#define CLR_NEON_RED_DIM   C'72,18,34'    // Outer Red Halo
#define CLR_NEON_CORE_RED  C'255,198,214' // Inner Red Filament

#define CLR_NEON_VIO       C'168,85,247'  // #A855F7 Profit Analyser Neon Tube
#define CLR_NEON_VIO_MID   C'118,52,186'  // Mid Violet Glow Rim
#define CLR_NEON_VIO_DIM   C'48,22,82'    // Outer Violet Halo
#define CLR_NEON_CORE_VIO  C'236,214,255' // Inner Violet Filament

//+------------------------------------------------------------------+
//| Analysis filters: "2,3,9" / "11,12,19" CSV parsing                |
//+------------------------------------------------------------------+
bool CsvHasInt(string csv, int value)
  {
   int    len = StringLen(csv);
   string tok = "";
   for(int i = 0; i <= len; i++)
     {
      string ch = (i < len) ? StringSubstr(csv, i, 1) : ",";
      if(ch == "," || ch == ";" || ch == " " || ch == "|" || ch == "/")
        {
         if(StringLen(tok) > 0)
           {
            if((int)StringToInteger(tok) == value)
               return true;
            tok = "";
           }
        }
      else
         tok = tok + ch;
     }
   return false;
  }

//+------------------------------------------------------------------+
//| Parse a CSV int list into an array (returns element count)        |
//+------------------------------------------------------------------+
int ParseCsvInts(string csv, int &out[])
  {
   ArrayResize(out, 0);
   int    len = StringLen(csv);
   int    cnt = 0;
   string tok = "";
   for(int i = 0; i <= len; i++)
     {
      string ch = (i < len) ? StringSubstr(csv, i, 1) : ",";
      if(ch == "," || ch == ";" || ch == " " || ch == "|" || ch == "/")
        {
         if(StringLen(tok) > 0)
           {
            ArrayResize(out, cnt + 1);
            out[cnt] = (int)StringToInteger(tok);
            cnt++;
            tok = "";
           }
        }
      else
         tok = tok + ch;
     }
   return cnt;
  }

//+------------------------------------------------------------------+
//| Apply strategy disable list + hour blacklist (called from OnInit) |
//+------------------------------------------------------------------+
void ApplyAnalysisFilters()
  {
   for(int h = 0; h < 24; h++)
      m_hour_blocked[h] = false;
   m_blocked_count = 0;
   for(int h = 0; h < 24; h++)
     {
      if(CsvHasInt(InpBlockHours, h))
        {
         m_hour_blocked[h] = true;
         m_blocked_count++;
        }
     }

   string dis = "";
   for(int i = 1; i <= 9; i++)
     {
      if(!CsvHasInt(InpDisableStrategies, i))
         continue;
      m_strategies[i - 1].active = false;
      dis = dis + ((StringLen(dis) > 0) ? "," : "") + "S" + IntegerToString(i);
     }

   if(!IsOptimization())
     {
      string s_dis = "none", s_hrs = "none", s_stop = "OFF";
      if(StringLen(dis) > 0)          s_dis = dis;
      if(m_blocked_count > 0)         s_hrs = InpBlockHours;
      if(InpMaxLossPerTradeUSD > 0.0) s_stop = "$" + DoubleToString(InpMaxLossPerTradeUSD, 2);
      Print("Gold X9 analysis filters -> disabled=[", s_dis, "] blocked hours=[", s_hrs,
            "] money stop=", s_stop, " pending expiry=", DoubleToString(InpPendingExpiryHours, 1),
            "h slippage=", IntegerToString(InpSlippagePoints), "pts");
     }
  }

//+------------------------------------------------------------------+
//| Is the current server hour blacklisted for new entries?           |
//+------------------------------------------------------------------+
bool IsEntryHourBlocked()
  {
   if(m_blocked_count <= 0)
      return false;
   int h = TimeHour(TimeCurrent());
   if(h < 0 || h > 23)
      return false;
   return m_hour_blocked[h];
  }

//+------------------------------------------------------------------+
//| Blocked hours: remove leftover EA pendings so they cannot fill    |
//+------------------------------------------------------------------+
void CancelPendingsInBlockedHours()
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != Symbol()) continue;
      int mg = OrderMagicNumber();
      if(mg <= InpMagicNumber || mg > InpMagicNumber + 9) continue;
      int t = OrderType();
      if(t == OP_BUY || t == OP_SELL) continue;
      bool del_ok = OrderDelete(OrderTicket());
      if(!del_ok) { /* pending already filled or gone - nothing to do */ }
     }
  }

//+------------------------------------------------------------------+
//| Hard money stop: close any EA position whose P/L breaches the cap |
//+------------------------------------------------------------------+
void EnforceMoneyStop()
  {
   if(InpMaxLossPerTradeUSD <= 0.0)
      return;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != Symbol()) continue;
      int mg = OrderMagicNumber();
      if(mg <= InpMagicNumber || mg > InpMagicNumber + 9) continue;
      int t = OrderType();
      if(t != OP_BUY && t != OP_SELL) continue;
      double pl = OrderProfit() + OrderSwap() + OrderCommission();
      if(pl > -InpMaxLossPerTradeUSD) continue;

      double px  = (t == OP_BUY) ? NormalizeDouble(Bid, Digits) : NormalizeDouble(Ask, Digits);
      double lot = OrderLots();
      int    tk  = OrderTicket();
      double cap = InpMaxLossPerTradeUSD;
      if(OrderClose(tk, lot, px, InpSlippagePoints, (t == OP_BUY) ? clrOrangeRed : clrDeepSkyBlue))
        {
         if(!IsOptimization())
            Print("Gold X9 money stop: closed #", tk, " P/L=", DoubleToString(pl, 2),
                  " (cap -", DoubleToString(cap, 2), ")");
        }
     }
  }

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
  {
   MathSrand((uint)(GetTickCount() + AccountNumber() + InpMagicNumber));

   //--- BUILD 5.27: a .set / template saved by an older build can carry silly
   //--- margins (e.g. 145 px).  Anything outside 0..60 is treated as 0 so the
   //--- three panels can never end up off the shared bottom line again.
   if(InpPanelX < 0 || InpPanelX > 60)                 InpPanelX = 0;
   if(InpPanelY < 0 || InpPanelY > 60)                 InpPanelY = 0;
   if(InpEqPanelMarginX < 0 || InpEqPanelMarginX > 60) InpEqPanelMarginX = 0;
   if(InpEqPanelMarginY < 0 || InpEqPanelMarginY > 60) InpEqPanelMarginY = 0;

   if(!IsOptimization())
      Print("=== Gold X9 EA BUILD 5.19 loaded (compile-clean, filters + CSV export) ===");

   if(InpApplyChartTheme)
      ApplySlateChartTheme();

   if(IsTesting() && InpGenerateHtmlReport && !IsOptimization())
     {
      Print("Gold X9 HTML report will be saved as: ", ReportBaseName(), ".html");
      Print("  -> ", TerminalInfoString(TERMINAL_DATA_PATH), "\\MQL4\\Files\\");
      Print("  -> ", TerminalInfoString(TERMINAL_COMMONDATA_PATH), "\\Files\\");
     }

   m_gv_prefix        = StringFormat("GX9_%d_%s_%d_", AccountNumber(), Symbol(), InpMagicNumber);
   m_eq_res_name      = "::GoldX9_Eq_" + IntegerToString(ChartID()) + "_" + IntegerToString(InpMagicNumber);
   m_show_swing_lines = InpShowSwingLines;

   //--- Clean any stale GUI or legacy chart-space EQ trend lines from previous versions
   ObjectsDeleteAll(0, GUI_PREFIX);
   ObjectsDeleteAll(0, GUI_EQ_PREFIX);
   ObjectsDeleteAll(0, GUI_PA_PREFIX);

   ArrayResize(m_eq_pixels, EQ_BMP_W * EQ_BMP_H);
   EqClearCanvas(EqMakeARGB(255, 16, 20, 32));

   LoadOrInitEquityState();
   InitSubStrategies();
   ApplyAnalysisFilters();
   InitCompoundLadder();
   ResetRuntimeCache();
   SeedEquityHistory();

   m_last_chart_w = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   m_last_chart_h = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   m_lay_bot      = 0;                 // force the shared layout to be computed
   LayoutRecalc();

   bool can_render = (!IsTesting() || IsVisualMode());
   if(can_render)
     {
      if(InpShowPanel)
         RenderDashboard();
      if(InpShowProfitPanel)
         RenderProfitAnalyserPanel();
      if(InpShowEquityPanel)
         RenderEquityCurvePanel();
      ChartRedraw(0);
     }

   if(!IsTesting() && !IsOptimization())
      EventSetMillisecondTimer(250);   // 4 Hz: smooth price-line countdown + hover states

   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
   if(InpUseImageSkin)
      Print("Gold X9 image skin ON -> MQL4\\Images\\", InpSkinFolder,
            " *", InpSkinExt, "   (expected files: hud", InpSkinExt, ", pa", InpSkinExt,
            ", eq", InpSkinExt, ", btn_*", InpSkinExt, ")");
   else
      Print("Gold X9 image skin OFF - vector HUD in use. Copy assets/ui to MQL4\\Images\\GoldX9 and set InpUseImageSkin=true.");

   Print("Gold X9 EA MT4 v5.27 (self-healing layout: one bottom line, no duplicated panels) Initialized.");
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   //--- Auto HTML backtest report (also covered by OnTester, guarded once)
   if(IsTesting())
      MaybeWriteBacktestHtmlReport();

   ObjectsDeleteAll(0, GUI_PREFIX);
   ObjectsDeleteAll(0, GUI_EQ_PREFIX);
   ObjectsDeleteAll(0, GUI_PA_PREFIX);
   ObjectsDeleteAll(0, CD_PREFIX);
   ObjectsDeleteAll(0, SWING_PREFIX);
   EventKillTimer();
   if(StringLen(m_eq_res_name) > 0)
      ResourceFree(m_eq_res_name);
   ChartRedraw(0);
   Print("Gold X9 EA MT4 Deinitialized (Reason: ", reason, ").");
  }

//+------------------------------------------------------------------+
//| 1-second timer: keep the candle countdown exact between ticks    |
//+------------------------------------------------------------------+
void OnTimer()
  {
   SkinPressTick();
   if(!InpShowCandleCountdown)
      return;
   RenderCandleCountdown();
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| Strategy Tester completion hook                                  |
//+------------------------------------------------------------------+
double OnTester()
  {
   MaybeWriteBacktestHtmlReport();
   return(0.0);
  }

//+------------------------------------------------------------------+
//| Apply TradingView Slate Pro MT4 Chart Theme                      |
//+------------------------------------------------------------------+
void ApplySlateChartTheme()
  {
   ChartSetInteger(0, CHART_MODE, CHART_CANDLES);
   ChartSetInteger(0, CHART_SHOW_GRID, false);
   ChartSetInteger(0, CHART_AUTOSCROLL, true);
   ChartSetInteger(0, CHART_SHIFT, true);
   ChartSetInteger(0, CHART_FOREGROUND, false);

   color bg   = C'19,23,34';    // #131722 Deep TradingView Slate
   color fg   = C'139,149,168'; // #8B95A8 Crisp Scale Labels
   color grid = C'30,36,51';    // #1E2433 Subtle Grid
   color bull = C'8,153,129';   // #089981 Institutional Bull Teal
   color bear = C'242,54,69';   // #F23645 Institutional Bear Red

   ChartSetInteger(0, CHART_COLOR_BACKGROUND, bg);
   ChartSetInteger(0, CHART_COLOR_FOREGROUND, fg);
   ChartSetInteger(0, CHART_COLOR_GRID, grid);
   ChartSetInteger(0, CHART_COLOR_CHART_UP, bull);
   ChartSetInteger(0, CHART_COLOR_CHART_DOWN, bear);
   ChartSetInteger(0, CHART_COLOR_CANDLE_BULL, bull);
   ChartSetInteger(0, CHART_COLOR_CANDLE_BEAR, bear);
   ChartSetInteger(0, CHART_COLOR_CHART_LINE, fg);
   ChartSetInteger(0, CHART_COLOR_VOLUME, C'54,60,78');
   ChartSetInteger(0, CHART_COLOR_BID, bull);
   ChartSetInteger(0, CHART_COLOR_ASK, bear);
  }

//+------------------------------------------------------------------+
//| Chart Event Handler (Interactive HUD Buttons & Chart Resize)     |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   //--- Image skin: hover highlight
   if(id == CHARTEVENT_MOUSE_MOVE)
     {
      SkinMouseMove((int)lparam, (int)dparam);
      return;
     }

   //--- Image skin: bitmap buttons answer plain chart clicks too
   if(id == CHARTEVENT_CLICK && InpUseImageSkin)
     {
      int hx = (int)lparam, hy = (int)dparam;
      int hit = SkinHitTest(hx, hy);
      if(hit >= 0)
        {
         long   lp = 0;
         double dp = 0.0;
         string sp = m_sk_btn_name[hit];
         OnChartEvent(CHARTEVENT_OBJECT_CLICK, lp, dp, sp);
        }
      return;
     }

   //--- Reposition Right-Side Panels cleanly on chart resize
   if(id == CHARTEVENT_CHART_CHANGE)
     {
      int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
      int ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
      if(cw > 0 && ch > 0 && (cw != m_last_chart_w || ch != m_last_chart_h))
        {
         m_last_chart_w = cw;
         m_last_chart_h = ch;
         LayoutRecalc();                  // BUILD 5.25: one layout for all three panels
         m_cd_y = -1.0;                   // re-seat the countdown, no long glide
         if(InpShowPanel)
            RenderDashboard();
         if(InpShowProfitPanel)
            RenderProfitAnalyserPanel();
         if(InpShowEquityPanel)
            RenderEquityCurvePanel();
         RenderCandleCountdown();
         ChartRedraw(0);
        }
      return;
     }

   if(id != CHARTEVENT_OBJECT_CLICK)
      return;

   if(InpUseImageSkin)
     {
      //--- a bitmap click may arrive twice (OBJECT_CLICK + CLICK): run it once
      if(m_sk_last_click == sparam && GetTickCount() - m_sk_last_click_ms < 300)
         return;
      m_sk_last_click    = sparam;
      m_sk_last_click_ms = GetTickCount();
      SkinPressStart(sparam);
     }

   //--- Left Command HUD Buttons
   if(sparam == GUI_PREFIX + "BtnMin")
     {
      m_panel_minimized = !m_panel_minimized;
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ObjectsDeleteAll(0, GUI_PREFIX);
      RenderDashboard();
      ChartRedraw(0);
     }
   else if(sparam == GUI_PREFIX + "BtnPause")
     {
      m_user_paused = !m_user_paused;
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      RenderDashboard();
      ChartRedraw(0);
      Print(m_user_paused ? "Gold X9: Trading PAUSED by user." : "Gold X9: Trading RESUMED by user.");
     }
   else if(sparam == GUI_PREFIX + "BtnLevels")
     {
      m_show_swing_lines = !m_show_swing_lines;
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      if(!m_show_swing_lines)
         ObjectsDeleteAll(0, SWING_PREFIX);
      else
         RenderSwingLines();
      RenderDashboard();
      ChartRedraw(0);
     }
   else if(sparam == GUI_PREFIX + "BtnCloseAll")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      CloseAllPositionsAndOrders();
      SyncClosedTradeEquityCurve(true);
      RenderDashboard();
      if(InpShowProfitPanel) RenderProfitAnalyserPanel();
      if(InpShowEquityPanel) RenderEquityCurvePanel();
      ChartRedraw(0);
      Print("Gold X9: Emergency CLOSE ALL triggered from Dashboard.");
     }
   else if(sparam == GUI_PREFIX + "BtnCloseBuys")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ClosePositionsByType(OP_BUY);
      SyncClosedTradeEquityCurve(true);
      RenderDashboard();
      if(InpShowProfitPanel) RenderProfitAnalyserPanel();
      if(InpShowEquityPanel) RenderEquityCurvePanel();
      ChartRedraw(0);
     }
   else if(sparam == GUI_PREFIX + "BtnCloseSells")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ClosePositionsByType(OP_SELL);
      SyncClosedTradeEquityCurve(true);
      RenderDashboard();
      if(InpShowProfitPanel) RenderProfitAnalyserPanel();
      if(InpShowEquityPanel) RenderEquityCurvePanel();
      ChartRedraw(0);
     }
   else if(sparam == GUI_PREFIX + "BtnDelPend")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      DeleteAllPendingOrders();
      RenderDashboard();
      ChartRedraw(0);
     }
   else if(sparam == GUI_PREFIX + "BtnBEAll")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ApplyBreakevenAll();
      RenderDashboard();
      ChartRedraw(0);
     }
   else if(sparam == GUI_PREFIX + "BtnTrailAll")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ApplyTrailingAll();
      RenderDashboard();
      ChartRedraw(0);
     }
   else if(sparam == GUI_PREFIX + "BtnResetHalt")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ResetHaltAndResumeTrading();
      ObjectsDeleteAll(0, GUI_PREFIX);
      if(InpShowPanel) RenderDashboard();
      if(InpShowProfitPanel) RenderProfitAnalyserPanel();
      if(InpShowEquityPanel) RenderEquityCurvePanel();
      ChartRedraw(0);
     }
   else if(sparam == GUI_PREFIX + "BtnSaveReport")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      GenerateBacktestHtmlReport(true);
      ChartRedraw(0);
     }
   else if(sparam == GUI_PREFIX + "BtnRefresh")
     {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ObjectsDeleteAll(0, GUI_PREFIX);
      ObjectsDeleteAll(0, GUI_EQ_PREFIX);
      ObjectsDeleteAll(0, GUI_PA_PREFIX);
      SeedEquityHistory();
      BuildDailyProfitStats(true);
      if(InpShowPanel) RenderDashboard();
      if(InpShowProfitPanel) RenderProfitAnalyserPanel();
      if(InpShowEquityPanel) RenderEquityCurvePanel();
      ChartRedraw(0);
     }
   //--- Bottom-Right Equity Curve Widget Buttons
   else if(sparam == GUI_EQ_PREFIX + "BtnAll")
     {
      m_eq_filter_mode = 0;
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      RenderEquityCurvePanel();
      ChartRedraw(0);
     }
   else if(sparam == GUI_EQ_PREFIX + "BtnToday")
     {
      m_eq_filter_mode = 1;
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      RenderEquityCurvePanel();
      ChartRedraw(0);
     }
   else if(sparam == GUI_EQ_PREFIX + "BtnHWM")
     {
      m_eq_show_hwm = !m_eq_show_hwm;
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      RenderEquityCurvePanel();
      ChartRedraw(0);
     }
   else if(sparam == GUI_EQ_PREFIX + "BtnEqMin")
     {
      m_eq_minimized = !m_eq_minimized;
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ObjectsDeleteAll(0, GUI_EQ_PREFIX);
      RenderEquityCurvePanel();
      ChartRedraw(0);
     }
   //--- Top-Right Profit Analyser Tracker Button (minimize only, no paging)
   else if(sparam == GUI_PA_PREFIX + "BtnPaMin")
     {
      m_pa_minimized = !m_pa_minimized;
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ObjectsDeleteAll(0, GUI_PA_PREFIX);
      RenderProfitAnalyserPanel();
      ChartRedraw(0);
     }
  }

//+------------------------------------------------------------------+
//| Load or Initialize Persistent Equity & HWM State                 |
//+------------------------------------------------------------------+
void LoadOrInitEquityState()
  {
   datetime today_bar = iTime(Symbol(), PERIOD_D1, 0);
   double eq = AccountEquity();

   if(IsTesting() || IsOptimization())
     {
      m_last_day_bar = today_bar;
      m_initial_daily_equity = eq;
      m_peak_equity = MathMax(AccountBalance(), eq);
      return;
     }

   string gv_day    = m_gv_prefix + "DAY";
   string gv_day_eq = m_gv_prefix + "DAY_EQ";
   string gv_peak   = m_gv_prefix + "PEAK_EQ";

   if(GlobalVariableCheck(gv_day) && GlobalVariableCheck(gv_day_eq) && (datetime)GlobalVariableGet(gv_day) == today_bar)
     {
      m_last_day_bar = today_bar;
      m_initial_daily_equity = GlobalVariableGet(gv_day_eq);
     }
   else
     {
      m_last_day_bar = today_bar;
      m_initial_daily_equity = eq;
      GlobalVariableSet(gv_day, (double)today_bar);
      GlobalVariableSet(gv_day_eq, eq);
     }

   if(GlobalVariableCheck(gv_peak))
      m_peak_equity = MathMax(GlobalVariableGet(gv_peak), eq);
   else
      m_peak_equity = MathMax(AccountBalance(), eq);

   GlobalVariableSet(gv_peak, m_peak_equity);
  }

//+------------------------------------------------------------------+
//| Reset Runtime Cache                                              |
//+------------------------------------------------------------------+
void ResetRuntimeCache()
  {
   for(int i = 0; i < 9; i++)
     {
      m_runtime[i].last_bar_time = 0;
      m_runtime[i].cached_swing_high = 0.0;
      m_runtime[i].cached_swing_low  = 0.0;
      m_runtime[i].cached_valid      = false;
      m_runtime[i].last_close_time   = 0;
     }
  }

//+------------------------------------------------------------------+
//| Initialize Sub-Strategy Presets                                  |
//+------------------------------------------------------------------+
void InitSubStrategies()
  {
   // Strategy 1 (D1 Heavy Swing)
   m_strategies[0].id = 1; m_strategies[0].name = "D1 Heavy Swing"; m_strategies[0].short_name = "S1 D1"; m_strategies[0].tf = PERIOD_D1;
   m_strategies[0].fractal_left = 25; m_strategies[0].fractal_right = 3;
   m_strategies[0].buy_offset_pct = -0.15; m_strategies[0].sell_offset_pct = 0.15;
   m_strategies[0].stop_loss_pct = 3.5; m_strategies[0].take_profit_pct = 1.2;
   m_strategies[0].breakeven_trigger_pct = 0.3; m_strategies[0].breakeven_lock_pct = 0.05;
   m_strategies[0].trailing_trigger_pct = 0.5; m_strategies[0].trailing_dist_pct = 0.4;
   m_strategies[0].max_trailing_pct = 2.0; m_strategies[0].salvage_trigger_pct = 1.5;
   m_strategies[0].salvage_target_pct = -0.20; m_strategies[0].risk_weight = 0.15;

   // Strategy 2 (D1 Mid Swing)
   m_strategies[1].id = 2; m_strategies[1].name = "D1 Mid Swing"; m_strategies[1].short_name = "S2 D1"; m_strategies[1].tf = PERIOD_D1;
   m_strategies[1].fractal_left = 15; m_strategies[1].fractal_right = 3;
   m_strategies[1].buy_offset_pct = -0.12; m_strategies[1].sell_offset_pct = 0.12;
   m_strategies[1].stop_loss_pct = 3.0; m_strategies[1].take_profit_pct = 1.0;
   m_strategies[1].breakeven_trigger_pct = 0.25; m_strategies[1].breakeven_lock_pct = 0.04;
   m_strategies[1].trailing_trigger_pct = 0.4; m_strategies[1].trailing_dist_pct = 0.35;
   m_strategies[1].max_trailing_pct = 1.8; m_strategies[1].salvage_trigger_pct = 1.2;
   m_strategies[1].salvage_target_pct = -0.18; m_strategies[1].risk_weight = 0.13;

   // Strategy 3 (D1 Fast Swing)
   m_strategies[2].id = 3; m_strategies[2].name = "D1 Fast Swing"; m_strategies[2].short_name = "S3 D1"; m_strategies[2].tf = PERIOD_D1;
   m_strategies[2].fractal_left = 7; m_strategies[2].fractal_right = 2;
   m_strategies[2].buy_offset_pct = -0.10; m_strategies[2].sell_offset_pct = 0.10;
   m_strategies[2].stop_loss_pct = 2.5; m_strategies[2].take_profit_pct = 0.85;
   m_strategies[2].breakeven_trigger_pct = 0.2; m_strategies[2].breakeven_lock_pct = 0.03;
   m_strategies[2].trailing_trigger_pct = 0.35; m_strategies[2].trailing_dist_pct = 0.3;
   m_strategies[2].max_trailing_pct = 1.5; m_strategies[2].salvage_trigger_pct = 1.0;
   m_strategies[2].salvage_target_pct = -0.15; m_strategies[2].risk_weight = 0.12;

   // Strategy 4 (H4 Trend Breakout)
   m_strategies[3].id = 4; m_strategies[3].name = "H4 Trend Breakout"; m_strategies[3].short_name = "S4 H4"; m_strategies[3].tf = PERIOD_H4;
   m_strategies[3].fractal_left = 12; m_strategies[3].fractal_right = 8;
   m_strategies[3].buy_offset_pct = -0.09; m_strategies[3].sell_offset_pct = 0.09;
   m_strategies[3].stop_loss_pct = 2.2; m_strategies[3].take_profit_pct = 0.8;
   m_strategies[3].breakeven_trigger_pct = 0.15; m_strategies[3].breakeven_lock_pct = 0.03;
   m_strategies[3].trailing_trigger_pct = 0.3; m_strategies[3].trailing_dist_pct = 0.25;
   m_strategies[3].max_trailing_pct = 1.2; m_strategies[3].salvage_trigger_pct = 1.0;
   m_strategies[3].salvage_target_pct = -0.15; m_strategies[3].risk_weight = 0.12;

   // Strategy 5 (H1 Room Wide)
   m_strategies[4].id = 5; m_strategies[4].name = "H1 Room Wide"; m_strategies[4].short_name = "S5 H1"; m_strategies[4].tf = PERIOD_H1;
   m_strategies[4].fractal_left = 10; m_strategies[4].fractal_right = 6;
   m_strategies[4].buy_offset_pct = -0.08; m_strategies[4].sell_offset_pct = 0.08;
   m_strategies[4].stop_loss_pct = 2.0; m_strategies[4].take_profit_pct = 0.75;
   m_strategies[4].breakeven_trigger_pct = 0.12; m_strategies[4].breakeven_lock_pct = 0.025;
   m_strategies[4].trailing_trigger_pct = 0.25; m_strategies[4].trailing_dist_pct = 0.2;
   m_strategies[4].max_trailing_pct = 1.0; m_strategies[4].salvage_trigger_pct = 1.0;
   m_strategies[4].salvage_target_pct = -0.15; m_strategies[4].risk_weight = 0.11;

   // Strategy 6 (H1 Room Mid)
   m_strategies[5].id = 6; m_strategies[5].name = "H1 Room Mid"; m_strategies[5].short_name = "S6 H1"; m_strategies[5].tf = PERIOD_H1;
   m_strategies[5].fractal_left = 8; m_strategies[5].fractal_right = 5;
   m_strategies[5].buy_offset_pct = -0.08; m_strategies[5].sell_offset_pct = 0.08;
   m_strategies[5].stop_loss_pct = 2.0; m_strategies[5].take_profit_pct = 0.7;
   m_strategies[5].breakeven_trigger_pct = 0.1; m_strategies[5].breakeven_lock_pct = 0.025;
   m_strategies[5].trailing_trigger_pct = 0.2; m_strategies[5].trailing_dist_pct = 0.2;
   m_strategies[5].max_trailing_pct = 1.0; m_strategies[5].salvage_trigger_pct = 1.0;
   m_strategies[5].salvage_target_pct = -0.15; m_strategies[5].risk_weight = 0.10;

   // Strategy 7 (H1 Tight Leash)
   m_strategies[6].id = 7; m_strategies[6].name = "H1 Tight Leash"; m_strategies[6].short_name = "S7 H1"; m_strategies[6].tf = PERIOD_H1;
   m_strategies[6].fractal_left = 6; m_strategies[6].fractal_right = 4;
   m_strategies[6].buy_offset_pct = -0.07; m_strategies[6].sell_offset_pct = 0.07;
   m_strategies[6].stop_loss_pct = 1.8; m_strategies[6].take_profit_pct = 0.65;
   m_strategies[6].breakeven_trigger_pct = 0.1; m_strategies[6].breakeven_lock_pct = 0.02;
   m_strategies[6].trailing_trigger_pct = 0.18; m_strategies[6].trailing_dist_pct = 0.18;
   m_strategies[6].max_trailing_pct = 0.9; m_strategies[6].salvage_trigger_pct = 0.9;
   m_strategies[6].salvage_target_pct = -0.12; m_strategies[6].risk_weight = 0.09;

   // Strategy 8 (H1 Scalp Leash)
   m_strategies[7].id = 8; m_strategies[7].name = "H1 Scalp Leash"; m_strategies[7].short_name = "S8 H1"; m_strategies[7].tf = PERIOD_H1;
   m_strategies[7].fractal_left = 5; m_strategies[7].fractal_right = 3;
   m_strategies[7].buy_offset_pct = -0.06; m_strategies[7].sell_offset_pct = 0.06;
   m_strategies[7].stop_loss_pct = 1.5; m_strategies[7].take_profit_pct = 0.6;
   m_strategies[7].breakeven_trigger_pct = 0.08; m_strategies[7].breakeven_lock_pct = 0.02;
   m_strategies[7].trailing_trigger_pct = 0.15; m_strategies[7].trailing_dist_pct = 0.15;
   m_strategies[7].max_trailing_pct = 0.8; m_strategies[7].salvage_trigger_pct = 0.8;
   m_strategies[7].salvage_target_pct = -0.10; m_strategies[7].risk_weight = 0.08;

   // Strategy 9 (M15 Benchmark Base)
   m_strategies[8].id = 9; m_strategies[8].name = "M15 Base Benchmark"; m_strategies[8].short_name = "S9 M15"; m_strategies[8].tf = PERIOD_M15;
   m_strategies[8].fractal_left = 5; m_strategies[8].fractal_right = 5;
   m_strategies[8].buy_offset_pct = -0.08; m_strategies[8].sell_offset_pct = 0.08;
   m_strategies[8].stop_loss_pct = 2.0; m_strategies[8].take_profit_pct = 0.7;
   m_strategies[8].breakeven_trigger_pct = 0.1; m_strategies[8].breakeven_lock_pct = 0.025;
   m_strategies[8].trailing_trigger_pct = 0.2; m_strategies[8].trailing_dist_pct = 0.2;
   m_strategies[8].max_trailing_pct = 1.0; m_strategies[8].salvage_trigger_pct = 1.0;
   m_strategies[8].salvage_target_pct = -0.15; m_strategies[8].risk_weight = 0.10;

   // Profile Activation
   for(int i = 0; i < 9; i++)
     {
      if(InpTradeFrequency == FREQ_EXTREMELY_LOW)      m_strategies[i].active = (i < 3);
      else if(InpTradeFrequency == FREQ_LOW)           m_strategies[i].active = (i < 5);
      else if(InpTradeFrequency == FREQ_MODERATE)      m_strategies[i].active = (i < 7);
      else if(InpTradeFrequency == FREQ_HIGH)          m_strategies[i].active = (i < 8);
      else if(InpTradeFrequency == FREQ_VERY_HIGH)     m_strategies[i].active = true;
      else
        {
         if(i == 0) m_strategies[i].active = InpRunStrategy1;
         if(i == 1) m_strategies[i].active = InpRunStrategy2;
         if(i == 2) m_strategies[i].active = InpRunStrategy3;
         if(i == 3) m_strategies[i].active = InpRunStrategy4;
         if(i == 4) m_strategies[i].active = InpRunStrategy5;
         if(i == 5) m_strategies[i].active = InpRunStrategy6;
         if(i == 6) m_strategies[i].active = InpRunStrategy7;
         if(i == 7) m_strategies[i].active = InpRunStrategy8;
         if(i == 8) m_strategies[i].active = InpRunStrategy9;
        }
     }
  }

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
  {
   //--- Keep an independent record of every closed EA trade (tester + live)
   HarvestClosedTrades(false);
   if(IsTesting())
      MaybeSnapshotReport();

   datetime today_bar = iTime(Symbol(), PERIOD_D1, 0);
   if(today_bar != m_last_day_bar && today_bar > 0)
     {
      m_initial_daily_equity = AccountEquity();
      m_last_day_bar = today_bar;
      m_daily_halted = false;
      m_eq_dirty = true;
      if(!IsTesting() && !IsOptimization())
        {
         GlobalVariableSet(m_gv_prefix + "DAY", (double)today_bar);
         GlobalVariableSet(m_gv_prefix + "DAY_EQ", m_initial_daily_equity);
        }
     }

   double eq = AccountEquity();
   if(eq > m_peak_equity)
     {
      m_peak_equity = eq;
      if(!IsTesting() && !IsOptimization())
         GlobalVariableSet(m_gv_prefix + "PEAK_EQ", m_peak_equity);
     }

   bool can_render = (!IsTesting() || IsVisualMode());
   if(can_render)
      RenderCandleCountdown();
   bool eq_updated = SyncClosedTradeEquityCurve(false);

   if(CheckDrawdownBreach())
     {
      if(SyncClosedTradeEquityCurve(false))
         eq_updated = true;
      if(can_render && (eq_updated || m_eq_dirty || (TimeCurrent() - m_last_panel_update >= 1)))
        {
         if(InpShowPanel) RenderDashboard();
         if(eq_updated || m_eq_dirty)
           {
            if(InpShowProfitPanel) RenderProfitAnalyserPanel();
            if(InpShowEquityPanel) RenderEquityCurvePanel();
            m_eq_dirty = false;
           }
         ChartRedraw(0);
         m_last_panel_update = TimeCurrent();
        }
      return;
     }

   SkinPressTick();
   UpdateCompoundLadder();
   ManageOpenPositions();
   EnforceMoneyStop();
   CleanExpiredPendingOrders();
   if(InpCancelOppositePend)
      CancelOppositePendingOnFill();

   bool hour_blocked = IsEntryHourBlocked();
   if(hour_blocked)
      CancelPendingsInBlockedHours();

   double spread_points = (Ask - Bid) / Point;
   if(!m_user_paused && !hour_blocked && spread_points <= InpMaxSpreadPoints)
     {
      for(int i = 0; i < 9; i++)
        {
         if(!m_strategies[i].active)
            continue;

         int magic = InpMagicNumber + m_strategies[i].id;
         ProcessStrategy(i, m_strategies[i], magic);
        }
     }

   //--- Re-check history after trade management in case a trade just closed
   if(SyncClosedTradeEquityCurve(false))
      eq_updated = true;

   if(can_render && (eq_updated || m_eq_dirty || (TimeCurrent() - m_last_panel_update >= 1)))
     {
      if(m_show_swing_lines)
         RenderSwingLines();
      if(InpShowPanel)
         RenderDashboard();
      if(eq_updated || m_eq_dirty)
        {
         if(InpShowProfitPanel) RenderProfitAnalyserPanel();
         if(InpShowEquityPanel) RenderEquityCurvePanel();
         m_eq_dirty = false;
        }
      ChartRedraw(0);
      m_last_panel_update = TimeCurrent();
     }
  }

//+------------------------------------------------------------------+
//| Drawdown Safeguard Check (Daily & HWM Total DD)                  |
//+------------------------------------------------------------------+
bool CheckDrawdownBreach()
  {
   if(m_daily_halted || m_total_halted)
      return true;

   double current_equity = AccountEquity();
   double daily_dd = (m_initial_daily_equity > 0.0) ? ((m_initial_daily_equity - current_equity) / m_initial_daily_equity) * 100.0 : 0.0;
   if(daily_dd >= InpMaxDailyDDPercent)
     {
      Print(StringFormat("CRITICAL: Daily Drawdown limit hit (%.2f%%). Halting trading today.", daily_dd));
      CloseAllPositionsAndOrders();
      m_daily_halted = true;
      return true;
     }

   double ref_peak = (m_peak_equity > 0.0) ? m_peak_equity : MathMax(AccountBalance(), current_equity);
   double total_dd = (ref_peak > 0.0) ? ((ref_peak - current_equity) / ref_peak) * 100.0 : 0.0;
   if(total_dd >= InpMaxTotalDDPercent)
     {
      Print(StringFormat("CRITICAL: Total HWM Drawdown limit hit (%.2f%%). Halting trading.", total_dd));
      CloseAllPositionsAndOrders();
      m_total_halted = true;
      return true;
     }

   return false;
  }

//+------------------------------------------------------------------+
//| Manual Halt Reset — Re-Anchor DD Baselines & Resume Trading      |
//+------------------------------------------------------------------+
void ResetHaltAndResumeTrading()
  {
   double eq = AccountEquity();
   datetime today_bar = iTime(Symbol(), PERIOD_D1, 0);

   m_daily_halted         = false;
   m_total_halted         = false;
   m_user_paused          = false;
   m_initial_daily_equity = eq;
   m_peak_equity          = eq;
   if(today_bar > 0)
      m_last_day_bar = today_bar;

   for(int i = 0; i < 9; i++)
      m_runtime[i].last_close_time = 0;

   if(!IsTesting() && !IsOptimization())
     {
      GlobalVariableSet(m_gv_prefix + "DAY", (double)m_last_day_bar);
      GlobalVariableSet(m_gv_prefix + "DAY_EQ", m_initial_daily_equity);
      GlobalVariableSet(m_gv_prefix + "PEAK_EQ", m_peak_equity);
     }

   Print(StringFormat("Gold X9: HALT RESET by user — Daily & HWM DD baselines re-anchored to $%.2f. Trading ACTIVE.", eq));
  }

//+------------------------------------------------------------------+
//| Close All EA Orders and Positions (MT4)                          |
//+------------------------------------------------------------------+
void CloseAllPositionsAndOrders()
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;

      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;

      RefreshRates();
      int type = OrderType();
      if(type == OP_BUY)
        {
         if(!OrderClose(OrderTicket(), OrderLots(), NormalizeDouble(Bid, Digits), InpSlippagePoints, clrRed))
            Print("Error closing buy order #", OrderTicket(), ": ", GetLastError());
        }
      else if(type == OP_SELL)
        {
         if(!OrderClose(OrderTicket(), OrderLots(), NormalizeDouble(Ask, Digits), InpSlippagePoints, clrRed))
            Print("Error closing sell order #", OrderTicket(), ": ", GetLastError());
        }
      else if(type > OP_SELL)
        {
         if(!OrderDelete(OrderTicket()))
            Print("Error deleting pending order #", OrderTicket(), ": ", GetLastError());
        }
     }
  }

//+------------------------------------------------------------------+
//| Close Positions By Type (OP_BUY or OP_SELL)                      |
//+------------------------------------------------------------------+
void ClosePositionsByType(int close_type)
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      if(OrderType() != close_type)
         continue;

      RefreshRates();
      if(close_type == OP_BUY)
        {
         if(!OrderClose(OrderTicket(), OrderLots(), NormalizeDouble(Bid, Digits), InpSlippagePoints, clrRed))
            Print("Close BUY error #", OrderTicket(), ": ", GetLastError());
        }
      else if(close_type == OP_SELL)
        {
         if(!OrderClose(OrderTicket(), OrderLots(), NormalizeDouble(Ask, Digits), InpSlippagePoints, clrRed))
            Print("Close SELL error #", OrderTicket(), ": ", GetLastError());
        }
     }
  }

//+------------------------------------------------------------------+
//| Delete All Pending Orders for EA                                 |
//+------------------------------------------------------------------+
void DeleteAllPendingOrders()
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
        {
         if(!OrderDelete(OrderTicket()))
            Print("Delete pending error #", OrderTicket(), ": ", GetLastError());
        }
     }
  }

//+------------------------------------------------------------------+
//| Apply Breakeven to All Eligible Open Positions                   |
//+------------------------------------------------------------------+
void ApplyBreakevenAll()
  {
   double stop_level = MathMax((double)MarketInfo(Symbol(), MODE_STOPLEVEL), 1.0) * Point;
   double freeze_level = (double)MarketInfo(Symbol(), MODE_FREEZELEVEL) * Point;
   double min_dist = MathMax(stop_level, freeze_level);

   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      int type = OrderType();
      if(type > OP_SELL)
         continue;

      int strat_index = (magic - InpMagicNumber) - 1;
      SubStrategyConfig strat = m_strategies[strat_index];
      RefreshRates();
      double open_price = OrderOpenPrice();
      double current_sl = NormalizeDouble(OrderStopLoss(), Digits);
      double current_tp = NormalizeDouble(OrderTakeProfit(), Digits);

      if(type == OP_BUY)
        {
         double profit_pct = ((Bid - open_price) / open_price) * 100.0;
         if(profit_pct >= strat.breakeven_trigger_pct)
           {
            double new_sl = NormalizeDouble(open_price * (1.0 + (strat.breakeven_lock_pct / 100.0)), Digits);
            if(new_sl <= Bid - min_dist && (current_sl == 0.0 || new_sl >= current_sl + Point))
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrDodgerBlue))
                  Print("BE All Buy Error #", OrderTicket(), ": ", GetLastError());
           }
        }
      else if(type == OP_SELL)
        {
         double profit_pct = ((open_price - Ask) / open_price) * 100.0;
         if(profit_pct >= strat.breakeven_trigger_pct)
           {
            double new_sl = NormalizeDouble(open_price * (1.0 - (strat.breakeven_lock_pct / 100.0)), Digits);
            if(new_sl >= Ask + min_dist && (current_sl == 0.0 || new_sl <= current_sl - Point))
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrDodgerBlue))
                  Print("BE All Sell Error #", OrderTicket(), ": ", GetLastError());
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Apply Trailing to All Eligible Open Positions                    |
//+------------------------------------------------------------------+
void ApplyTrailingAll()
  {
   double stop_level = MathMax((double)MarketInfo(Symbol(), MODE_STOPLEVEL), 1.0) * Point;
   double freeze_level = (double)MarketInfo(Symbol(), MODE_FREEZELEVEL) * Point;
   double min_dist = MathMax(stop_level, freeze_level);

   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      int type = OrderType();
      if(type > OP_SELL)
         continue;

      int strat_index = (magic - InpMagicNumber) - 1;
      SubStrategyConfig strat = m_strategies[strat_index];
      RefreshRates();
      double open_price = OrderOpenPrice();
      double current_sl = NormalizeDouble(OrderStopLoss(), Digits);
      double current_tp = NormalizeDouble(OrderTakeProfit(), Digits);

      if(type == OP_BUY)
        {
         double profit_pct = ((Bid - open_price) / open_price) * 100.0;
         if(profit_pct >= strat.trailing_trigger_pct)
           {
            double max_sl = NormalizeDouble(open_price * (1.0 + (strat.max_trailing_pct / 100.0)), Digits);
            double new_sl = NormalizeDouble(Bid * (1.0 - (strat.trailing_dist_pct / 100.0)), Digits);
            if(new_sl > max_sl) new_sl = max_sl;
            if(new_sl <= Bid - min_dist && (current_sl == 0.0 || new_sl >= current_sl + Point))
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrLimeGreen))
                  Print("Trail All Buy Error #", OrderTicket(), ": ", GetLastError());
           }
        }
      else if(type == OP_SELL)
        {
         double profit_pct = ((open_price - Ask) / open_price) * 100.0;
         if(profit_pct >= strat.trailing_trigger_pct)
           {
            double min_sl = NormalizeDouble(open_price * (1.0 - (strat.max_trailing_pct / 100.0)), Digits);
            double new_sl = NormalizeDouble(Ask * (1.0 + (strat.trailing_dist_pct / 100.0)), Digits);
            if(new_sl < min_sl) new_sl = min_sl;
            if(new_sl >= Ask + min_dist && (current_sl == 0.0 || new_sl <= current_sl - Point))
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrLimeGreen))
                  Print("Trail All Sell Error #", OrderTicket(), ": ", GetLastError());
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| OCO: Cancel Opposite Pending Order When One Side Fills           |
//+------------------------------------------------------------------+
void CancelOppositePendingOnFill()
  {
   for(int s = 0; s < 9; s++)
     {
      int magic = InpMagicNumber + m_strategies[s].id;
      bool has_open_pos = false;

      for(int i = 0; i < OrdersTotal(); i++)
        {
         if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
           {
            if(OrderSymbol() == Symbol() && OrderMagicNumber() == magic && OrderType() <= OP_SELL)
              {
               has_open_pos = true;
               break;
              }
           }
        }

      if(!has_open_pos)
         continue;

      for(int i = OrdersTotal() - 1; i >= 0; i--)
        {
         if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
           {
            if(OrderSymbol() == Symbol() && OrderMagicNumber() == magic && OrderType() > OP_SELL)
              {
               if(!OrderDelete(OrderTicket()))
                  Print("OCO OrderDelete Error #", OrderTicket(), ": ", GetLastError());
              }
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Process Strategy Logic & Swing Detection                         |
//+------------------------------------------------------------------+
void ProcessStrategy(int idx, SubStrategyConfig &strat, int magic)
  {
   int active_count = 0;
   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
        {
         if(OrderSymbol() == Symbol() && OrderMagicNumber() == magic)
            active_count++;
        }
     }

   if(active_count > 0)
      return;

   if(InpMaxOpenPositions > 0 && CountTotalEAOpenPositions() >= InpMaxOpenPositions)
      return;

   // Cooldown check after recent close on this magic
   if(InpCooldownMinutes > 0)
     {
      datetime last_close = GetLastCloseTimeForMagic(magic);
      if(last_close > 0 && (TimeCurrent() - last_close) < InpCooldownMinutes * 60)
         return;
     }

   double swing_high = 0.0, swing_low = 0.0;
   if(!GetCachedFractalSwing(idx, strat.tf, strat.fractal_left, strat.fractal_right, swing_high, swing_low))
      return;

   RefreshRates();
   double clearance_dist = (InpMinClearancePct / 100.0) * Ask;
   double stop_level = MathMax((double)MarketInfo(Symbol(), MODE_STOPLEVEL), 1.0) * Point;

   // Buy Stop Setup
   if(swing_high > 0.0 && (swing_high - Ask) > clearance_dist)
     {
      double buy_entry = swing_high * (1.0 + (strat.buy_offset_pct / 100.0));
      if(InpEnableRandomizer && InpRandomMaxPoints > 0)
         buy_entry += GetRandomPointOffset() * Point;

      buy_entry = NormalizeDouble(buy_entry, Digits);

      if(buy_entry > Ask + stop_level && !HasNearbyOrder(OP_BUY, buy_entry))
        {
         double sl = NormalizeDouble(buy_entry * (1.0 - (strat.stop_loss_pct / 100.0)), Digits);
         double tp = NormalizeDouble(buy_entry * (1.0 + (strat.take_profit_pct / 100.0)), Digits);
         if((buy_entry - sl) >= stop_level && (tp - buy_entry) >= stop_level)
           {
            double lot_size = CalculateLotSize(strat.risk_weight, buy_entry, sl);
            if(AccountFreeMarginCheck(Symbol(), OP_BUY, lot_size) > 0 && GetLastError() != 134)
              {
               int res = OrderSend(Symbol(), OP_BUYSTOP, lot_size, buy_entry, InpSlippagePoints, sl, tp, InpTradeComment, magic, 0, clrDodgerBlue);
               if(res < 0) Print("OrderSend BuyStop Error (S", strat.id, "): ", GetLastError());
              }
           }
        }
     }

   // Sell Stop Setup
   if(swing_low > 0.0 && (Bid - swing_low) > clearance_dist)
     {
      double sell_entry = swing_low * (1.0 - (strat.sell_offset_pct / 100.0));
      if(InpEnableRandomizer && InpRandomMaxPoints > 0)
         sell_entry += GetRandomPointOffset() * Point;

      sell_entry = NormalizeDouble(sell_entry, Digits);

      if(sell_entry < Bid - stop_level && !HasNearbyOrder(OP_SELL, sell_entry))
        {
         double sl = NormalizeDouble(sell_entry * (1.0 + (strat.stop_loss_pct / 100.0)), Digits);
         double tp = NormalizeDouble(sell_entry * (1.0 - (strat.take_profit_pct / 100.0)), Digits);
         if((sl - sell_entry) >= stop_level && (sell_entry - tp) >= stop_level)
           {
            double lot_size = CalculateLotSize(strat.risk_weight, sell_entry, sl);
            if(AccountFreeMarginCheck(Symbol(), OP_SELL, lot_size) > 0 && GetLastError() != 134)
              {
               int res = OrderSend(Symbol(), OP_SELLSTOP, lot_size, sell_entry, InpSlippagePoints, sl, tp, InpTradeComment, magic, 0, clrTomato);
               if(res < 0) Print("OrderSend SellStop Error (S", strat.id, "): ", GetLastError());
              }
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Random Point Offset in [-InpRandomMaxPoints, +InpRandomMaxPoints]|
//+------------------------------------------------------------------+
int GetRandomPointOffset()
  {
   int span = InpRandomMaxPoints * 2 + 1;
   return (MathRand() % span) - InpRandomMaxPoints;
  }

//+------------------------------------------------------------------+
//| Count Total Open Market Positions Across All 9 EA Strategies     |
//+------------------------------------------------------------------+
int CountTotalEAOpenPositions()
  {
   int cnt = 0;
   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
        {
         int magic = OrderMagicNumber();
         if(OrderSymbol() == Symbol() && magic >= InpMagicNumber + 1 && magic <= InpMagicNumber + 9 && OrderType() <= OP_SELL)
            cnt++;
        }
     }
   return cnt;
  }

//+------------------------------------------------------------------+
//| Prevent Stacking Same-Side Orders at Nearly Identical Prices     |
//+------------------------------------------------------------------+
bool HasNearbyOrder(int dir, double target_price)
  {
   if(InpMinOrderSpacingPct <= 0.0)
      return false;

   double min_gap = target_price * (InpMinOrderSpacingPct / 100.0);
   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      int magic = OrderMagicNumber();
      if(OrderSymbol() != Symbol() || magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;

      int t = OrderType();
      bool same_side = (dir == OP_BUY && (t == OP_BUY || t == OP_BUYSTOP)) ||
                       (dir == OP_SELL && (t == OP_SELL || t == OP_SELLSTOP));
      if(same_side && MathAbs(OrderOpenPrice() - target_price) < min_gap)
         return true;
     }
   return false;
  }

//+------------------------------------------------------------------+
//| Last Closed Order Time for Strategy Magic                        |
//+------------------------------------------------------------------+
datetime GetLastCloseTimeForMagic(int magic)
  {
   datetime latest = 0;
   int total = OrdersHistoryTotal();
   int scan_start = MathMax(0, total - 40);
   for(int i = total - 1; i >= scan_start; i--)
     {
      if(OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
        {
         if(OrderSymbol() == Symbol() && OrderMagicNumber() == magic && OrderType() <= OP_SELL)
           {
            if(OrderCloseTime() > latest)
               latest = OrderCloseTime();
           }
        }
     }
   return latest;
  }

//+------------------------------------------------------------------+
//| Cached Fractal Swing Lookup (Per-Bar Memoization)                |
//+------------------------------------------------------------------+
bool GetCachedFractalSwing(int idx, ENUM_TIMEFRAMES tf, int left, int right, double &out_high, double &out_low)
  {
   datetime cur_bar = iTime(Symbol(), tf, 0);
   if(cur_bar > 0 && m_runtime[idx].last_bar_time == cur_bar)
     {
      out_high = m_runtime[idx].cached_swing_high;
      out_low  = m_runtime[idx].cached_swing_low;
      return m_runtime[idx].cached_valid;
     }

   bool ok = FindFractalSwing(tf, left, right, out_high, out_low);
   m_runtime[idx].last_bar_time     = cur_bar;
   m_runtime[idx].cached_swing_high = out_high;
   m_runtime[idx].cached_swing_low  = out_low;
   m_runtime[idx].cached_valid      = ok;
   return ok;
  }

//+------------------------------------------------------------------+
//| Multi-Bar Scan Fractal Swing Detection Engine (MT4)              |
//+------------------------------------------------------------------+
bool FindFractalSwing(ENUM_TIMEFRAMES tf, int left, int right, double &out_high, double &out_low)
  {
   int search_bars = MathMin(InpFractalMaxSearch, iBars(Symbol(), tf));
   if(search_bars < left + right + 5)
      return false;

   out_high = 0.0;
   out_low = 0.0;

   // Scan Swing High
   for(int c = right + 1; c < search_bars - left; c++)
     {
      bool is_high = true;
      double candidate_high = iHigh(Symbol(), tf, c);

      for(int l = 1; l <= left; l++)
        {
         if(iHigh(Symbol(), tf, c + l) >= candidate_high) { is_high = false; break; }
        }
      if(is_high)
        {
         for(int r = 1; r <= right; r++)
           {
            if(iHigh(Symbol(), tf, c - r) >= candidate_high) { is_high = false; break; }
           }
        }
      if(is_high)
        {
         out_high = candidate_high;
         break;
        }
     }

   // Scan Swing Low
   for(int c = right + 1; c < search_bars - left; c++)
     {
      bool is_low = true;
      double candidate_low = iLow(Symbol(), tf, c);

      for(int l = 1; l <= left; l++)
        {
         if(iLow(Symbol(), tf, c + l) <= candidate_low) { is_low = false; break; }
        }
      if(is_low)
        {
         for(int r = 1; r <= right; r++)
           {
            if(iLow(Symbol(), tf, c - r) <= candidate_low) { is_low = false; break; }
           }
        }
      if(is_low)
        {
         out_low = candidate_low;
         break;
        }
     }

   return (out_high > 0.0 || out_low > 0.0);
  }

//+------------------------------------------------------------------+
//| Manage Open Positions (Breakeven, Trailing, Salvage)              |
//+------------------------------------------------------------------+
void ManageOpenPositions()
  {
   double stop_level = MathMax((double)MarketInfo(Symbol(), MODE_STOPLEVEL), 1.0) * Point;
   double freeze_level = (double)MarketInfo(Symbol(), MODE_FREEZELEVEL) * Point;
   double min_dist = MathMax(stop_level, freeze_level);

   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;

      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;

      int strat_index = (magic - InpMagicNumber) - 1;
      SubStrategyConfig strat = m_strategies[strat_index];
      int type = OrderType();
      if(type > OP_SELL)
         continue;

      RefreshRates();
      double open_price = OrderOpenPrice();
      double current_sl = NormalizeDouble(OrderStopLoss(), Digits);
      double current_tp = NormalizeDouble(OrderTakeProfit(), Digits);

      if(type == OP_BUY)
        {
         double profit_pct = ((Bid - open_price) / open_price) * 100.0;
         double loss_pct   = -profit_pct;

         if(loss_pct >= strat.salvage_trigger_pct)
           {
            double new_tp = NormalizeDouble(open_price * (1.0 + (strat.salvage_target_pct / 100.0)), Digits);
            if(new_tp > Bid + min_dist && MathAbs(current_tp - new_tp) >= Point * 10)
              {
               if(!OrderModify(OrderTicket(), open_price, current_sl, new_tp, 0, clrGold))
                  Print("OrderModify Salvage Buy Error #", OrderTicket(), ": ", GetLastError());
              }
           }
         else if(profit_pct >= strat.trailing_trigger_pct)
           {
            double max_sl = NormalizeDouble(open_price * (1.0 + (strat.max_trailing_pct / 100.0)), Digits);
            double new_sl = NormalizeDouble(Bid * (1.0 - (strat.trailing_dist_pct / 100.0)), Digits);
            if(new_sl > max_sl) new_sl = max_sl;

            if(new_sl <= Bid - min_dist && (current_sl == 0.0 || new_sl >= current_sl + Point))
              {
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrLimeGreen))
                  Print("OrderModify Trailing Buy Error #", OrderTicket(), ": ", GetLastError());
              }
           }
         else if(profit_pct >= strat.breakeven_trigger_pct)
           {
            double new_sl = NormalizeDouble(open_price * (1.0 + (strat.breakeven_lock_pct / 100.0)), Digits);
            if(new_sl <= Bid - min_dist && (current_sl == 0.0 || new_sl >= current_sl + Point))
              {
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrDodgerBlue))
                  Print("OrderModify BE Buy Error #", OrderTicket(), ": ", GetLastError());
              }
           }
        }
      else if(type == OP_SELL)
        {
         double profit_pct = ((open_price - Ask) / open_price) * 100.0;
         double loss_pct   = -profit_pct;

         if(loss_pct >= strat.salvage_trigger_pct)
           {
            double new_tp = NormalizeDouble(open_price * (1.0 - (strat.salvage_target_pct / 100.0)), Digits);
            if(new_tp < Ask - min_dist && new_tp > 0 && MathAbs(current_tp - new_tp) >= Point * 10)
              {
               if(!OrderModify(OrderTicket(), open_price, current_sl, new_tp, 0, clrGold))
                  Print("OrderModify Salvage Sell Error #", OrderTicket(), ": ", GetLastError());
              }
           }
         else if(profit_pct >= strat.trailing_trigger_pct)
           {
            double min_sl = NormalizeDouble(open_price * (1.0 - (strat.max_trailing_pct / 100.0)), Digits);
            double new_sl = NormalizeDouble(Ask * (1.0 + (strat.trailing_dist_pct / 100.0)), Digits);
            if(new_sl < min_sl) new_sl = min_sl;

            if(new_sl >= Ask + min_dist && (current_sl == 0.0 || new_sl <= current_sl - Point))
              {
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrLimeGreen))
                  Print("OrderModify Trailing Sell Error #", OrderTicket(), ": ", GetLastError());
              }
           }
         else if(profit_pct >= strat.breakeven_trigger_pct)
           {
            double new_sl = NormalizeDouble(open_price * (1.0 - (strat.breakeven_lock_pct / 100.0)), Digits);
            if(new_sl >= Ask + min_dist && (current_sl == 0.0 || new_sl <= current_sl - Point))
              {
               if(!OrderModify(OrderTicket(), open_price, new_sl, current_tp, 0, clrDodgerBlue))
                  Print("OrderModify BE Sell Error #", OrderTicket(), ": ", GetLastError());
              }
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Clean Expired Pending Orders                                     |
//+------------------------------------------------------------------+
void CleanExpiredPendingOrders()
  {
   datetime now = TimeCurrent();
   double expiry_seconds = InpPendingExpiryHours * 3600.0;

   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol())
         continue;

      int magic = OrderMagicNumber();
      if(magic >= InpMagicNumber + 1 && magic <= InpMagicNumber + 9)
        {
         if(OrderType() > OP_SELL && (now - OrderOpenTime() >= expiry_seconds))
           {
            if(!OrderDelete(OrderTicket()))
               Print("OrderDelete Expired Pending Error #", OrderTicket(), ": ", GetLastError());
           }
        }
     }
  }

//+------------------------------------------------------------------+
//| Compound Ladder: balance at level N must reach base * 2^N        |
//+------------------------------------------------------------------+
double CompoundThreshold(int level, double base)
  {
   double thr = base;
   for(int i = 0; i < level; i++)
      thr = thr * 2.0;
   return thr;
  }

//+------------------------------------------------------------------+
//| Which ladder level does this balance qualify for?                 |
//+------------------------------------------------------------------+
int CompoundLevelForBalance(double balance, double base)
  {
   if(base <= 0.0)
      return 0;
   int    level = 0;
   double thr   = base;
   while(level < 30 && balance >= thr * 2.0)
     {
      thr = thr * 2.0;
      level++;
     }
   return level;
  }

//+------------------------------------------------------------------+
//| Lot for the current ladder level                                  |
//+------------------------------------------------------------------+
double CompoundLotForLevel(int level)
  {
   if(level < 0) level = 0;
   return InpCompoundBaseLot + InpCompoundStepLot * (double)level;
  }

//+------------------------------------------------------------------+
//| Effective lot right now (used by the panel and the report)        |
//+------------------------------------------------------------------+
double CurrentCompoundLot()
  {
   if(InpLotSizingMethod != LOT_COMPOUND)
      return InpFixedLotSize;
   double base = (m_comp_base > 0.0) ? m_comp_base : AccountBalance();
   int    lvl  = m_comp_level;
   if(lvl <= 0)
      lvl = CompoundLevelForBalance(AccountBalance(), base);
   return CompoundLotForLevel(lvl);
  }

//+------------------------------------------------------------------+
//| Initialise the ladder (base balance + saved level)                |
//+------------------------------------------------------------------+
void InitCompoundLadder()
  {
   m_comp_base  = 0.0;
   m_comp_level = 0;
   if(InpLotSizingMethod != LOT_COMPOUND)
      return;

   double bal = AccountBalance();

   //--- Base balance: input override > saved value > current balance
   if(InpCompoundStartBalance > 0.0)
      m_comp_base = InpCompoundStartBalance;
   else if(InpCompoundPersist && GlobalVariableCheck(m_gv_prefix + "COMP_BASE"))
      m_comp_base = GlobalVariableGet(m_gv_prefix + "COMP_BASE");
   if(m_comp_base <= 0.0)
      m_comp_base = bal;

   if(InpCompoundPersist && GlobalVariableCheck(m_gv_prefix + "COMP_LVL"))
     {
      int saved = (int)GlobalVariableGet(m_gv_prefix + "COMP_LVL");
      int calc  = CompoundLevelForBalance(bal, m_comp_base);
      m_comp_level = (saved > calc) ? saved : calc;   // never lose a reached step on restart
     }
   else
      m_comp_level = CompoundLevelForBalance(bal, m_comp_base);

   if(InpCompoundPersist && !IsOptimization())
     {
      GlobalVariableSet(m_gv_prefix + "COMP_BASE", m_comp_base);
      GlobalVariableSet(m_gv_prefix + "COMP_LVL", (double)m_comp_level);
     }

   if(!IsOptimization())
      Print("Gold X9 compound ladder: base=", DoubleToString(m_comp_base, 2),
            " level=", m_comp_level, " lot=", DoubleToString(CompoundLotForLevel(m_comp_level), 2),
            " next step at=", DoubleToString(CompoundThreshold(m_comp_level + 1, m_comp_base), 2));
  }

//+------------------------------------------------------------------+
//| Step the ladder up on a doubling, down on a buffered retreat      |
//+------------------------------------------------------------------+
void UpdateCompoundLadder()
  {
   if(InpLotSizingMethod != LOT_COMPOUND)
      return;
   if(m_comp_base <= 0.0)
     {
      InitCompoundLadder();
      return;
     }

   double bal = AccountBalance();
   int    raw = CompoundLevelForBalance(bal, m_comp_base);

   if(raw > m_comp_level)
     {
      int old_level = m_comp_level;
      m_comp_level  = raw;
      if(!IsOptimization())
         Print("Gold X9 compound ladder: STEP UP L", old_level, " -> L", m_comp_level,
               "  balance=", DoubleToString(bal, 2),
               "  lot=", DoubleToString(CompoundLotForLevel(m_comp_level), 2));
      if(InpCompoundPersist && !IsOptimization())
         GlobalVariableSet(m_gv_prefix + "COMP_LVL", (double)m_comp_level);
     }
   else if(raw < m_comp_level)
     {
      //--- Step down only after a buffer below the level threshold (anti-chatter)
      double thr   = CompoundThreshold(m_comp_level, m_comp_base);
      double guard = thr * (1.0 - InpCompoundDownBufferPct / 100.0);
      if(bal <= guard)
        {
         int old_level = m_comp_level;
         m_comp_level  = raw;
         if(!IsOptimization())
            Print("Gold X9 compound ladder: STEP DOWN L", old_level, " -> L", m_comp_level,
                  "  balance=", DoubleToString(bal, 2),
                  "  lot=", DoubleToString(CompoundLotForLevel(m_comp_level), 2));
         if(InpCompoundPersist && !IsOptimization())
            GlobalVariableSet(m_gv_prefix + "COMP_LVL", (double)m_comp_level);
        }
     }
  }

//+------------------------------------------------------------------+
//| Human readable ladder description (panel + report)                |
//+------------------------------------------------------------------+
string CompoundLadderText()
  {
   double base = (m_comp_base > 0.0) ? m_comp_base : InpCompoundStartBalance;
   if(base <= 0.0) base = AccountBalance();
   string t = "";
   for(int i = 0; i <= 4; i++)
     {
      t = t + (i > 0 ? "  |  " : "") + DoubleToString(CompoundThreshold(i, base), 0) + " -> " +
          DoubleToString(CompoundLotForLevel(i), 2);
     }
   return t;
  }

//+------------------------------------------------------------------+
//| Calculate Lot Size (Fixed, Tiered, Scale Factor, True Risk, %)   |
//+------------------------------------------------------------------+
double CalculateLotSize(double weight, double entry_price, double sl_price)
  {
   double lot = InpFixedLotSize;
   double balance = AccountBalance();

   if(InpLotSizingMethod == LOT_TIERED)
     {
      lot = (balance / 10000.0) * (InpTieredLotsValue / 50.0) * weight;
     }
   else if(InpLotSizingMethod == LOT_RISK_FACTOR)
     {
      lot = (balance / 100.0) * (InpRiskScaleFactor / 100.0) * weight;
     }
   else if(InpLotSizingMethod == LOT_COMPOUND)
     {
      double cbase = (m_comp_base > 0.0) ? m_comp_base : InpCompoundStartBalance;
      if(cbase <= 0.0) cbase = balance;
      int clvl = m_comp_level;
      if(clvl <= 0)
         clvl = CompoundLevelForBalance(balance, cbase);
      lot = CompoundLotForLevel(clvl);
     }
   else if(InpLotSizingMethod == LOT_TRUE_RISK_PCT)
     {
      double sl_dist = MathAbs(entry_price - sl_price);
      double tick_size  = MarketInfo(Symbol(), MODE_TICKSIZE);
      double tick_value = MarketInfo(Symbol(), MODE_TICKVALUE);
      if(sl_dist > 0 && tick_size > 0 && tick_value > 0)
        {
         double risk_money = balance * (InpRiskScaleFactor / 100.0) * weight;
         double loss_per_lot = (sl_dist / tick_size) * tick_value;
         if(loss_per_lot > 0)
            lot = risk_money / loss_per_lot;
        }
     }

   double min_lot  = MarketInfo(Symbol(), MODE_MINLOT);
   double max_lot  = MarketInfo(Symbol(), MODE_MAXLOT);
   double lot_step = MarketInfo(Symbol(), MODE_LOTSTEP);
   if(lot_step <= 0) lot_step = 0.01;

   lot = MathFloor(lot / lot_step) * lot_step;
   if(lot < min_lot) lot = min_lot;
   if(lot > max_lot) lot = max_lot;
   if(lot > InpMaxLotCap) lot = InpMaxLotCap;

   int lot_digits = (lot_step >= 1.0) ? 0 : (lot_step >= 0.1 ? 1 : 2);
   return NormalizeDouble(lot, lot_digits);
  }

//+------------------------------------------------------------------+
//| Render Subtle On-Chart Fractal Swing Levels                      |
//+------------------------------------------------------------------+
void RenderSwingLines()
  {
   for(int i = 0; i < 9; i++)
     {
      string h_name = StringFormat("%sS%d_H", SWING_PREFIX, m_strategies[i].id);
      string l_name = StringFormat("%sS%d_L", SWING_PREFIX, m_strategies[i].id);

      if(!m_strategies[i].active || !m_runtime[i].cached_valid)
        {
         ObjectDelete(0, h_name);
         ObjectDelete(0, l_name);
         continue;
        }

      if(m_runtime[i].cached_swing_high > 0)
         DrawSwingHLine(h_name, m_runtime[i].cached_swing_high, C'56,189,248', StringFormat("S%d High", m_strategies[i].id));
      else
         ObjectDelete(0, h_name);

      if(m_runtime[i].cached_swing_low > 0)
         DrawSwingHLine(l_name, m_runtime[i].cached_swing_low, C'244,63,94', StringFormat("S%d Low", m_strategies[i].id));
      else
         ObjectDelete(0, l_name);
     }
  }

void DrawSwingHLine(string name, double price, color clr, string tooltip)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_HLINE, 0, 0, price);
      ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_DOT);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, 1);
      ObjectSetInteger(0, name, OBJPROP_BACK, true);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
     }
   ObjectSetDouble(0, name, OBJPROP_PRICE, price);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetString(0, name, OBJPROP_TOOLTIP, tooltip);
  }

//+------------------------------------------------------------------+
//| Left Command HUD — TradingView Slate Pro (Mockup #2, MQL4 Only)  |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| IMAGE SKIN ENGINE  (BUILD 5.22)                                  |
//| Bitmap panels + 3-state buttons, loaded from MQL4\Images\<folder> |
//| Only the changing numbers stay as MQL4 text.                     |
//+------------------------------------------------------------------+
bool SkinOn()
  {
   return InpUseImageSkin;
  }

//--- resolve an asset name to the actual file (MT4 bitmaps must be .bmp)
string SkinPath(string file)
  {
   string base = file;
   int p = StringFind(base, ".png");
   if(p > 0) base = StringSubstr(base, 0, p);
   p = StringFind(base, ".bmp");
   if(p > 0) base = StringSubstr(base, 0, p);
   return InpSkinFolder + base + InpSkinExt;
  }

//--- one-time wipe of the vector HUD so bitmaps are built clean
void SkinCleanOnce()
  {
   if(m_sk_clean)
      return;
   ObjectsDeleteAll(0, GUI_PREFIX);
   ObjectsDeleteAll(0, GUI_EQ_PREFIX);
   ObjectsDeleteAll(0, GUI_PA_PREFIX);
   m_sk_btn_n = 0;
   m_sk_hover = -1;
   m_sk_press = "";
   m_sk_clean = true;
  }

void SkinImage(string name, int x, int y, int w, int h, string file)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_BITMAP_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, name, OBJPROP_XOFFSET, 0);
      ObjectSetInteger(0, name, OBJPROP_YOFFSET, 0);
     }
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   string cur = ObjectGetString(0, name, OBJPROP_BMPFILE, 0);
   if(cur != file)
     {
      ObjectSetString(0, name, OBJPROP_BMPFILE, 0, file);
      ObjectSetString(0, name, OBJPROP_BMPFILE, 1, file);
     }
  }

//--- caption -> asset prefix (btn_<slug>_ / pill_<slug>_)
string SkinSlug(string caption, int btn_w)
  {
   if(caption == "-")              return "btn_minus_";
   if(caption == "+")              return "btn_plus_";
   if(caption == "PAUSE")          return "btn_pause_";
   if(caption == "RESUME")         return "btn_resume_";
   if(caption == "LVLS ON")        return "btn_lvls_on_";
   if(caption == "LVLS OFF")       return "btn_lvls_off_";
   if(caption == "CLS BUY")        return "btn_cls_buy_";
   if(caption == "CLS SELL")       return "btn_cls_sell_";
   if(caption == "DEL PEND")       return "btn_del_pend_";
   if(caption == "CLOSE ALL")      return "btn_close_all_";
   if(caption == "BE ALL")         return "btn_be_all_";
   if(caption == "TRAIL")          return "btn_trail_";
   if(caption == "SAVE HTML")      return "btn_save_html_";
   if(caption == "REFRESH")        return "btn_refresh_";
   if(caption == "ALL")            return "pill_all_";
   if(caption == "TODAY")          return "pill_today_";
   if(caption == "HWM")            return "pill_hwm_";
   if(StringFind(caption, "RESET HALT") == 0)
     {
      if(btn_w < 160)
         return "btn_reset_halt_";
      return (StringFind(caption, "TRADE AGAIN") >= 0) ? "btn_reset_halt_trade_again_"
                                                       : "btn_reset_halt_resume_";
     }
   return "";
  }

int SkinFind(string name)
  {
   for(int i = 0; i < m_sk_btn_n; i++)
      if(m_sk_btn_name[i] == name)
         return i;
   return -1;
  }

void SkinApplyState(int idx, int state)
  {
   if(idx < 0 || idx >= m_sk_btn_n)
      return;
   string st = (state == 2) ? "p" : ((state == 1) ? "h" : "n");
   SkinImage(m_sk_btn_name[idx], m_sk_btn_x[idx], m_sk_btn_y[idx],
             m_sk_btn_w[idx], m_sk_btn_h[idx],
             SkinPath(m_sk_btn_slug[idx] + st + ".png"));
  }

void SkinRegisterButton(string name, string pre, int x, int y, int w, int h)
  {
   int i = SkinFind(name);
   if(i < 0)
     {
      if(m_sk_btn_n >= SKIN_BTN_MAX)
         return;
      i = m_sk_btn_n;
      m_sk_btn_n++;
      m_sk_btn_name[i] = name;
     }
   if(pre == "btn_minus_" || pre == "btn_plus_")
      h = 20;
   m_sk_btn_slug[i] = pre;
   m_sk_btn_x[i]    = x;
   m_sk_btn_y[i]    = y;
   m_sk_btn_w[i]    = w;
   m_sk_btn_h[i]    = h;
   int state = (m_sk_press == name) ? 2 : ((m_sk_hover == i) ? 1 : 0);
   SkinApplyState(i, state);
  }

//--- hit-test a chart pixel against the registered skin buttons
int SkinHitTest(int mx, int my)
  {
   for(int i = 0; i < m_sk_btn_n; i++)
     {
      if(mx >= m_sk_btn_x[i] && mx <= m_sk_btn_x[i] + m_sk_btn_w[i] &&
         my >= m_sk_btn_y[i] && my <= m_sk_btn_y[i] + m_sk_btn_h[i])
         return i;
     }
   return -1;
  }

//--- hover highlight (chart client pixels, same space as OBJPROP_XDISTANCE)
void SkinMouseMove(int mx, int my)
  {
   if(!InpUseImageSkin)
      return;
   int hit = -1;
   if(InpSkinButtonHover)
      hit = SkinHitTest(mx, my);
   if(hit == m_sk_hover)
      return;
   if(m_sk_hover >= 0)
      SkinApplyState(m_sk_hover, 0);
   m_sk_hover = hit;
   if(m_sk_hover >= 0)
      SkinApplyState(m_sk_hover, 1);
   ChartRedraw(0);
  }

//--- flash the pressed bitmap, then fall back to hover/normal
void SkinPressStart(string name)
  {
   int i = SkinFind(name);
   if(i < 0)
      return;
   m_sk_press    = name;
   m_sk_press_ms = GetTickCount();
   SkinApplyState(i, 2);
   ChartRedraw(0);
  }

void SkinPressTick()
  {
   if(StringLen(m_sk_press) == 0)
      return;
   if(GetTickCount() - m_sk_press_ms < 180)
      return;
   m_sk_press = "";
   if(m_sk_hover >= 0)
      SkinApplyState(m_sk_hover, 1);
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| BUILD 5.25 - shared panel layout                                 |
//| Main panel, equity curve and profit analyser all end on ONE line |
//| (the chart bottom). Nothing can overlap or swap places on resize |
//| or when the Strategy Tester window opens / closes.               |
//+------------------------------------------------------------------+
void LayoutRecalc()
  {
   int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(cw <= 0) cw = 1280;
   if(ch <= 0) ch = 760;

   //--- the common bottom line: chart bottom (margin input, default 0)
   m_lay_bot = ch - InpEqPanelMarginY;
   if(m_lay_bot < 360) m_lay_bot = ch;
   if(m_lay_bot < 360) m_lay_bot = 360;

   //--- main panel: width untouched (402), frame extended down to that line
   m_lay_hud_h = m_lay_bot - InpPanelY;
   if(m_lay_hud_h < HUD_TOP_H + HUD_CAP_H)
      m_lay_hud_h = HUD_TOP_H + HUD_CAP_H;   // very short charts: keep the frame intact

   //--- equity panel: untouched 486x250 card, bottom-left right after the HUD
   int eqh = m_eq_minimized ? 34 : EQ_PANEL_H;
   m_lay_eq_x = InpPanelX + 402 + LAYOUT_GAP;
   m_lay_eq_y = m_lay_bot - eqh;
   if(m_lay_eq_y < 0) m_lay_eq_y = 0;

   //--- profit analyser: right column.  Three tiers so a 1366x768 laptop and a
   //--- 1920x1080 desktop both get a sane picture, and never an overlap.
   int pw = PA_PANEL_W;
   int px = cw - pw - InpEqPanelMarginX;
   int eq_right = m_lay_eq_x + EQ_PANEL_W;
   int pa_h = m_lay_bot - InpPaPanelY;

   int narrow = cw - InpEqPanelMarginX - eq_right - LAYOUT_GAP;
   if(narrow >= PA_PANEL_W)
     {                                         // TIER A: full 566 column, bitmap skins
      pw = PA_PANEL_W;
      px = cw - InpEqPanelMarginX - pw;
     }
   else if(narrow >= 340)
     {                                         // TIER B: narrow column, vector skins, SAME bottom line
      pw = narrow;
      px = cw - InpEqPanelMarginX - pw;
     }
   else
     {                                          // TIER C: stack PA above the EQ card, full width
      px = m_lay_eq_x;
      pw = cw - InpEqPanelMarginX - px;
      if(pw > 900) pw = 900;                    // keep it from looking stretched on ultra wide
      if(pw < 300) pw = 300;
      pa_h = m_lay_eq_y - 10 - InpPaPanelY;
     }
   m_lay_pa_x = px;
   if(pw < 340)
     {
      m_lay_pa_w     = 0;
      m_lay_pa_h     = 0;
      m_lay_pa_rows  = 5;
      m_lay_pa_pitch = 24.0;
      m_lay_cw = cw;
      m_lay_ch = ch;
      return;
     }
   m_lay_pa_w = pw;
   m_lay_pa_h = pa_h;
   if(m_lay_pa_h > m_lay_bot - InpPaPanelY)   // never run past the shared bottom line
      m_lay_pa_h = m_lay_bot - InpPaPanelY;
   if(m_lay_pa_h < PA_HEAD_H + PA_FOOT_H + 48)
      m_lay_pa_h = PA_HEAD_H + PA_FOOT_H + 48;

   int rows_area = m_lay_pa_h - PA_HEAD_H - PA_FOOT_H;
   int rows = rows_area / 24;
   if(rows < 3)  rows = 3;
   if(rows > 30) rows = 30;
   m_lay_pa_rows  = rows;
   m_lay_pa_pitch = (double)rows_area / (double)rows;
   m_lay_cw = cw;
   m_lay_ch = ch;
  }

//--- recompute the layout whenever the chart area really changed
void LayoutEnsure()
  {
   int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(cw <= 0) cw = 1280;
   if(ch <= 0) ch = 760;
   if(m_lay_bot <= 0 || cw != m_lay_cw || ch != m_lay_ch)
      LayoutRecalc();
  }

//--- clock tint by trading session (server time)
color SessionClockColor()
  {
   MqlDateTime t;
   TimeToStruct(TimeCurrent(), t);
   if(t.hour >= 0  && t.hour < 7)  return(C'56,189,248');   // Asia     - sky
   if(t.hour >= 7  && t.hour < 12) return(C'34,211,238');   // London   - cyan
   if(t.hour >= 12 && t.hour < 16) return(C'245,158,11');   // Overlap  - amber
   if(t.hour >= 16 && t.hour < 21) return(C'139,92,246');   // New York - violet
   return(C'148,163,184');                                  // closed   - slate
  }

//--- money currently locked in by the trailing stop of one strategy
double GetStrategyTrailUSD(int idx)
  {
   int magic = (int)InpMagicNumber + m_strategies[idx].id;
   double tv = MarketInfo(Symbol(), MODE_TICKVALUE);
   double ts = MarketInfo(Symbol(), MODE_TICKSIZE);
   if(ts <= 0.0) return(0.0);
   double total = 0.0;
   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != Symbol() || OrderMagicNumber() != magic) continue;
      int type = OrderType();
      if(type > OP_SELL) continue;
      double sl = OrderStopLoss();
      if(sl <= 0.0) continue;
      double dist = (type == OP_BUY) ? (Bid - sl) : (sl - Ask);
      if(dist <= 0.0) continue;
      total += dist / ts * tv * OrderLots();
     }
   return(total);
  }

void RenderDashboard()
  {
   int width = 402;
   int x = InpPanelX;
   int y = InpPanelY;

   bool halted = (m_daily_halted || m_total_halted);
   string status_str = halted ? "HALTED" : (m_user_paused ? "PAUSED" : "LIVE");
   color  status_clr = halted ? CLR_NEGATIVE : (m_user_paused ? CLR_WARNING : CLR_POSITIVE);

   //--- Minimized view
   if(m_panel_minimized)
     {
      ObjectsDeleteAll(0, GUI_PREFIX);             // wipe the full frame, then draw the bar
      m_sig_hud = "";
      ObjectsDeleteAll(0, GUI_PREFIX + "Ext");     // BUILD 5.25: drop the extension block
      if(SkinOn())
        {
         SkinCleanOnce();
         SkinImage(GUI_PREFIX + "SkinBg", x, y, width, 34, SkinPath(halted ? "hud_halt_min.png" : "hud_min.png"));
         ObjectDelete(0, GUI_PREFIX + "Title");
         ObjectDelete(0, GUI_PREFIX + "ProBadge");
         ObjectDelete(0, GUI_PREFIX + "ProTxt");
         if(halted)
            ObjectDelete(0, GUI_PREFIX + "MiniStat");   // RESET HALT button takes that space
         else
            CreateOrUpdateText(GUI_PREFIX + "MiniStat", status_str, x + 150, y + 10, status_clr, 9, true, "Segoe UI");
        }
      else
        {
         CreateNeonHalo(GUI_PREFIX, x, y, width, 34, halted ? CLR_NEON_RED : CLR_NEON_CYAN, halted ? CLR_NEON_RED_MID : CLR_NEON_CYAN_MID, halted ? CLR_NEON_RED_DIM : CLR_NEON_CYAN_DIM);
         CreateOrUpdateRect(GUI_PREFIX + "Bg", x, y, width, 34, InpPanelBgColor, halted ? CLR_NEON_RED : CLR_NEON_CYAN);
         CreateOrUpdateRect(GUI_PREFIX + "AccentTop", x, y, width, 3, InpPanelHeaderColor, InpPanelHeaderColor);
         CreateOrUpdateText(GUI_PREFIX + "Title", "GOLD X9", x + 12, y + 9, CLR_WHITE, 10, true, "Segoe UI");
         CreateOrUpdateRect(GUI_PREFIX + "ProBadge", x + 86, y + 9, 40, 17, InpPanelHeaderColor, InpPanelHeaderColor);
         CreateOrUpdateText(GUI_PREFIX + "ProTxt", "PRO", x + 95, y + 11, CLR_WHITE, 8, true, "Segoe UI");
         CreateOrUpdateText(GUI_PREFIX + "MiniStat", status_str, x + 136, y + 10, status_clr, 9, true, "Segoe UI");
        }
      CreateOrUpdateTextAnchored(GUI_PREFIX + "TimeTxt", TimeToString(TimeCurrent(), TIME_SECONDS), x + width - 40, y + 11, SkinOn() ? InpCountdownTextColor : InpPanelMutedColor, SkinOn() ? 9 : 8, SkinOn(), "Consolas", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateButtonEx(GUI_PREFIX + "BtnMin", "+", x + width - 30, y + 7, 22, 20, CLR_BTN_BG, InpPanelTextColor, CLR_BTN_BORDER, 10);
      if(halted)
         CreateOrUpdateButtonEx(GUI_PREFIX + "BtnResetHalt", "RESET HALT", x + 196, y + 7, 110, 20, CLR_BTN_RST_HALT, CLR_WHITE, CLR_NEON_RED, 8);
      else
         ObjectDelete(0, GUI_PREFIX + "BtnResetHalt");
      return;
     }

   LayoutEnsure();
   int height = m_lay_hud_h;
   if(y + height > m_lay_bot) height = m_lay_bot - y;      // never past the shared bottom line
   if(height < HUD_TOP_H) height = HUD_TOP_H;

   //--- geometry signature: any resize wipes the frame first, so a stale
   //--- (or duplicated) panel can never be left behind on the chart
   string hud_sig = StringFormat("%d_%d_%d_%d_%d", x, y, width, height, halted ? 1 : 0);
   if(hud_sig != m_sig_hud)
     {
      ObjectsDeleteAll(0, GUI_PREFIX);
      m_sig_hud = hud_sig;
     }

   //--- Main Panel Frame: Solid Raised + Neon Cyan Halo (Red when halted)
   //--- BUILD 5.25: the frame runs to the shared bottom line -> top slice +
   //--- seam-free body tiles + rounded cap (bitmaps are never stretched)
   if(SkinOn())
     {
      SkinCleanOnce();
      SkinImage(GUI_PREFIX + "SkinBg", x, y, width, HUD_TOP_H, SkinPath(halted ? "hud_halt_top" : "hud_top"));
      int cap_y = y + height - HUD_CAP_H;
      int by = y + HUD_TOP_H;
      int t  = 0;
      while(by < cap_y - 6 && t < 24)
        {
         int th = (int)MathMin((double)HUD_BODY_TILE, (double)(cap_y - by));
         SkinImage(StringFormat("%sSkinBody%d", GUI_PREFIX, t), x, by, width, th, SkinPath("hud_body"));
         by += th;
         t++;
        }
      for(int z = t; z < 24; z++)
         ObjectDelete(0, StringFormat("%sSkinBody%d", GUI_PREFIX, z));
      SkinImage(GUI_PREFIX + "SkinCap", x, cap_y, width, HUD_CAP_H, SkinPath("hud_cap"));
      ObjectDelete(0, GUI_PREFIX + "Title");
      ObjectDelete(0, GUI_PREFIX + "ProBadge");
      ObjectDelete(0, GUI_PREFIX + "ProTxt");
      CreateOrUpdateText(GUI_PREFIX + "StatusTxt", status_str, x + 176, y + 10, status_clr, 9, true, "Segoe UI");
     }
   else
     {
      CreateNeonHalo(GUI_PREFIX, x, y, width, height, halted ? CLR_NEON_RED : CLR_NEON_CYAN, halted ? CLR_NEON_RED_MID : CLR_NEON_CYAN_MID, halted ? CLR_NEON_RED_DIM : CLR_NEON_CYAN_DIM);
      CreateOrUpdateRect(GUI_PREFIX + "Bg", x, y, width, height, InpPanelBgColor, halted ? CLR_NEON_RED : CLR_NEON_CYAN);
      CreateOrUpdateRect(GUI_PREFIX + "AccentTop", x, y, width, 3, InpPanelHeaderColor, InpPanelHeaderColor);

      //--- Header Row
      CreateOrUpdateText(GUI_PREFIX + "Title", "GOLD X9", x + 12, y + 9, CLR_WHITE, 10, true, "Segoe UI");
      CreateOrUpdateRect(GUI_PREFIX + "ProBadge", x + 86, y + 9, 40, 17, InpPanelHeaderColor, InpPanelHeaderColor);
      CreateOrUpdateText(GUI_PREFIX + "ProTxt", "PRO", x + 95, y + 11, CLR_WHITE, 8, true, "Segoe UI");
      CreateOrUpdateText(GUI_PREFIX + "StatusTxt", status_str, x + 136, y + 10, status_clr, 9, true, "Segoe UI");
     }
   //--- Clock card (BUILD 5.25): date above, seconds below, tinted by session
   if(SkinOn())
     {
      CreateOrUpdateText(GUI_PREFIX + "DateTxt", TimeToString(TimeCurrent(), TIME_DATE), x + 270, y + 6, C'150,214,240', 7, false, "Consolas");
      CreateOrUpdateText(GUI_PREFIX + "TimeTxt", TimeToString(TimeCurrent(), TIME_SECONDS), x + 270, y + 15, SessionClockColor(), 9, true, "Consolas");
     }
   else
     {
      ObjectDelete(0, GUI_PREFIX + "DateTxt");
      CreateOrUpdateTextAnchored(GUI_PREFIX + "TimeTxt", TimeToString(TimeCurrent(), TIME_SECONDS), x + width - 40, y + 11, InpPanelMutedColor, 8, false, "Consolas", ANCHOR_RIGHT_UPPER);
     }
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnMin", "-", x + width - 30, y + 8, 22, 20, CLR_BTN_BG, InpPanelTextColor, CLR_BTN_BORDER, 10);

   //--- Account & Performance Data
   double balance         = AccountBalance();
   double equity          = AccountEquity();
   double margin          = AccountMargin();
   double free_margin     = AccountFreeMargin();
   double floating_profit = equity - balance;
   double floating_pct    = (balance > 0.0) ? (floating_profit / balance) * 100.0 : 0.0;
   double ref_peak        = MathMax(m_peak_equity, MathMax(balance, equity));
   int    open_pos        = CountTotalEAOpenPositions();

   double today_realized = 0.0;
   int    today_wins = 0, today_losses = 0;
   GetTodayStats(today_realized, today_wins, today_losses);
   int    today_total = today_wins + today_losses;
   double today_wr    = (today_total > 0) ? (100.0 * (double)today_wins / (double)today_total) : 0.0;

   //--- 2x2 KPI Metric Cards
   int cur_y = y + 36;
   int kpi_w = (width - 28) / 2;
   int kpi_h = 48;
   int kpi_gap_x = 8;
   int kpi_gap_y = 6;
   int kx1 = x + 10;
   int kx2 = kx1 + kpi_w + kpi_gap_x;

   // KPI 1: BALANCE
   if(!SkinOn())
     {
      CreateOrUpdateRect(GUI_PREFIX + "Kpi1Bg", kx1, cur_y, kpi_w, kpi_h, InpPanelCardColor, CLR_BORDER);
      CreateOrUpdateText(GUI_PREFIX + "Kpi1Lbl", "BALANCE", kx1 + 9, cur_y + 4, InpPanelMutedColor, 7, true, "Segoe UI");
     }
   CreateOrUpdateText(GUI_PREFIX + "Kpi1Val", StringFormat("$%.2f", balance), kx1 + 9, cur_y + 16, InpPanelTextColor, 10, true, "Consolas");
   CreateOrUpdateText(GUI_PREFIX + "Kpi1Sub", StringFormat("MGN %s | FREE %s", FormatCompactMoney(margin), FormatCompactMoney(free_margin)), kx1 + 9, cur_y + 33, InpPanelMutedColor, 7, false, "Consolas");

   // KPI 2: EQUITY
   if(!SkinOn())
     {
      CreateOrUpdateRect(GUI_PREFIX + "Kpi2Bg", kx2, cur_y, kpi_w, kpi_h, InpPanelCardColor, CLR_BORDER);
      CreateOrUpdateText(GUI_PREFIX + "Kpi2Lbl", "EQUITY", kx2 + 9, cur_y + 4, InpPanelMutedColor, 7, true, "Segoe UI");
     }
   CreateOrUpdateText(GUI_PREFIX + "Kpi2Val", StringFormat("$%.2f", equity), kx2 + 9, cur_y + 16, CLR_WHITE, 10, true, "Consolas");
   CreateOrUpdateText(GUI_PREFIX + "Kpi2Sub", StringFormat("HWM PEAK $%.2f", ref_peak), kx2 + 9, cur_y + 33, InpPanelMutedColor, 7, false, "Consolas");

   // KPI 3: FLOATING P/L
   int ky2 = cur_y + kpi_h + kpi_gap_y;
   color flt_clr = (floating_profit > 0.001) ? CLR_POSITIVE : (floating_profit < -0.001 ? CLR_NEGATIVE : InpPanelTextColor);
   if(!SkinOn())
     {
      CreateOrUpdateRect(GUI_PREFIX + "Kpi3Bg", kx1, ky2, kpi_w, kpi_h, InpPanelCardColor, CLR_BORDER);
      CreateOrUpdateText(GUI_PREFIX + "Kpi3Lbl", "FLOATING P/L", kx1 + 9, ky2 + 4, InpPanelMutedColor, 7, true, "Segoe UI");
     }
   CreateOrUpdateText(GUI_PREFIX + "Kpi3Val", StringFormat("%s$%.2f", (floating_profit >= 0.0 ? "+" : "-"), MathAbs(floating_profit)), kx1 + 9, ky2 + 16, flt_clr, 10, true, "Consolas");
   CreateOrUpdateText(GUI_PREFIX + "Kpi3Sub", StringFormat("%+.2f%% | %d/%d POS", floating_pct, open_pos, InpMaxOpenPositions), kx1 + 9, ky2 + 33, InpPanelMutedColor, 7, false, "Consolas");

   // KPI 4: TODAY REALIZED
   color day_clr = (today_realized > 0.001) ? CLR_POSITIVE : (today_realized < -0.001 ? CLR_NEGATIVE : InpPanelTextColor);
   if(!SkinOn())
     {
      CreateOrUpdateRect(GUI_PREFIX + "Kpi4Bg", kx2, ky2, kpi_w, kpi_h, InpPanelCardColor, CLR_BORDER);
      CreateOrUpdateText(GUI_PREFIX + "Kpi4Lbl", "TODAY REALIZED", kx2 + 9, ky2 + 4, InpPanelMutedColor, 7, true, "Segoe UI");
     }
   CreateOrUpdateText(GUI_PREFIX + "Kpi4Val", StringFormat("%s$%.2f", (today_realized >= 0.0 ? "+" : "-"), MathAbs(today_realized)), kx2 + 9, ky2 + 16, day_clr, 10, true, "Consolas");
   string day_sub = (today_total > 0) ? StringFormat("%dW / %dL (%.0f%%)", today_wins, today_losses, today_wr) : "NO CLOSED TRADES";
   CreateOrUpdateText(GUI_PREFIX + "Kpi4Sub", day_sub, kx2 + 9, ky2 + 33, InpPanelMutedColor, 7, false, "Consolas");

   //--- Telemetry Strip
   cur_y += 108;
   double spread_points = (Point > 0.0) ? ((Ask - Bid) / Point) : 0.0;
   color  spread_clr    = (spread_points <= InpMaxSpreadPoints) ? InpPanelMutedColor : CLR_NEGATIVE;
   int tele_dx = SkinOn() ? 12 : 0;
   if(!SkinOn())
      CreateOrUpdateRect(GUI_PREFIX + "TeleBar", x + 10, cur_y, width - 20, 22, CLR_CARD2, CLR_BORDER);
   CreateOrUpdateText(GUI_PREFIX + "TeleSpr", StringFormat("SPREAD %.0f/%.0f", spread_points, InpMaxSpreadPoints), x + 18 + tele_dx, cur_y + 5, spread_clr, 7, (spread_points > InpMaxSpreadPoints), "Consolas");
   CreateOrUpdateText(GUI_PREFIX + "TeleCfg", StringFormat("|  OCO:%s  |  CD:%dm  |  EXP:%.0fh", (InpCancelOppositePend ? "ON" : "OFF"), InpCooldownMinutes, InpPendingExpiryHours), x + 122 + tele_dx, cur_y + 5, InpPanelMutedColor, 7, false, "Consolas");

   //--- Risk Limits (Drawdown Meters)
   cur_y += 29;
   double daily_dd  = (m_initial_daily_equity > 0.0) ? MathMax(0.0, ((m_initial_daily_equity - equity) / m_initial_daily_equity) * 100.0) : 0.0;
   double total_dd  = (ref_peak > 0.0) ? MathMax(0.0, ((ref_peak - equity) / ref_peak) * 100.0) : 0.0;
   double daily_rem = MathMax(0.0, m_initial_daily_equity * (InpMaxDailyDDPercent - daily_dd) / 100.0);
   double total_rem = MathMax(0.0, ref_peak * (InpMaxTotalDDPercent - total_dd) / 100.0);

   if(!SkinOn())
     {
      CreateOrUpdateRect(GUI_PREFIX + "DDCard", x + 10, cur_y, width - 20, 78, InpPanelCardColor, CLR_BORDER);
      CreateOrUpdateText(GUI_PREFIX + "DDHdr", "RISK LIMITS", x + 18, cur_y + 6, CLR_INFO, 8, true, "Segoe UI");
     }
   DrawProgressBar(GUI_PREFIX + "DailyDD", x + 18, cur_y + 22, width - 36, "DAILY DD", daily_dd, InpMaxDailyDDPercent, daily_rem, CLR_POSITIVE);
   DrawProgressBar(GUI_PREFIX + "TotalDD", x + 18, cur_y + 49, width - 36, "HWM DD  ", total_dd, InpMaxTotalDDPercent, total_rem, InpPanelHeaderColor);

   //--- Strategy Matrix (3x3 Grid with 2px Top Accent Strip)
   cur_y += 85;
   int active_cnt = 0;
   for(int a = 0; a < 9; a++)
     {
      if(m_strategies[a].active)
         active_cnt++;
     }

   if(!SkinOn())
     {
      CreateOrUpdateRect(GUI_PREFIX + "StratCard", x + 10, cur_y, width - 20, 198, InpPanelCardColor, CLR_BORDER);
      CreateOrUpdateText(GUI_PREFIX + "StratHdr", StringFormat("STRATEGY MATRIX (%d/9)", active_cnt), x + 18, cur_y + 6, CLR_INFO, 8, true, "Segoe UI");
     }
   else
     {
      ObjectDelete(0, GUI_PREFIX + "StratHdr");
      CreateOrUpdateText(GUI_PREFIX + "StratCnt", StringFormat("%d/9 ACTIVE", active_cnt), x + 168, cur_y + 5, CLR_CYAN, 7, true, "Segoe UI");
     }

   int grid_x = x + 18;
   int grid_y = cur_y + 24;
   int gap    = 6;
   int cell_w = (width - 36 - 2 * gap) / 3;
   int cell_h = 50;

   for(int i = 0; i < 9; i++)
     {
      int row = i / 3;
      int col = i % 3;
      int cx  = grid_x + col * (cell_w + gap);
      int cy  = grid_y + row * (cell_h + gap);

      string st_label = "OFF";
      color  st_color = CLR_MUTED;
      double strat_pl = 0.0;
      GetStrategyLiveStatus(i, st_label, st_color, strat_pl);

      color cell_bg     = CLR_CARD2;
      color cell_border = CLR_BORDER;
      color top_strip   = CLR_MUTED;

      if(st_label == "BUY")
        { cell_bg = C'24,52,55'; cell_border = C'30,104,96'; top_strip = CLR_POSITIVE; }
      else if(st_label == "TRAIL")
        { cell_bg = C'26,56,60'; cell_border = C'38,118,112'; top_strip = CLR_LIME; }
      else if(st_label == "BE")
        { cell_bg = C'24,54,68'; cell_border = C'26,120,145'; top_strip = CLR_CYAN; }
      else if(st_label == "SELL" || st_label == "SALV")
        { cell_bg = C'58,34,46'; cell_border = C'138,54,70'; top_strip = (st_label == "SALV") ? CLR_WARNING : CLR_NEGATIVE; }
      else if(StringFind(st_label, "PEND") == 0)
        { cell_bg = C'56,48,34'; cell_border = C'134,102,38'; top_strip = CLR_WARNING; }
      else if(st_label == "WAIT")
        { cell_bg = CLR_CARD2; cell_border = CLR_BORDER; top_strip = CLR_MUTED; }
      else
        { cell_bg = InpPanelBgColor; cell_border = C'40,45,60'; top_strip = C'68,75,92'; }

      string cell_key = "off";
      if(st_label == "BUY")                       cell_key = "buy";
      else if(st_label == "TRAIL")                cell_key = "trail";
      else if(st_label == "BE")                   cell_key = "be";
      else if(st_label == "SALV")                 cell_key = "salv";
      else if(st_label == "SELL")                 cell_key = "sell";
      else if(StringFind(st_label, "PEND") == 0)  cell_key = "pend";
      else if(st_label == "WAIT")                 cell_key = "wait";

      if(SkinOn() && cell_w == 118 && cell_h == 50)
        {
         SkinImage(StringFormat("%sCell%d", GUI_PREFIX, i), cx, cy, cell_w, cell_h,
                   SkinPath("cell_" + cell_key));
         ObjectDelete(0, StringFormat("%sTop%d", GUI_PREFIX, i));
        }
      else
        {
         CreateOrUpdateRect(StringFormat("%sCell%d", GUI_PREFIX, i), cx, cy, cell_w, cell_h, cell_bg, cell_border);
         CreateOrUpdateRect(StringFormat("%sTop%d", GUI_PREFIX, i), cx, cy, cell_w, 2, top_strip, top_strip);
        }

      //--- BUILD 5.25: full name "STRATEGY n" + timeframe chip on row 1,
      //--- state word + money (TRAIL amount in $ when trailing) on row 2
      string tf_name = TFToString(m_strategies[i].tf);
      CreateOrUpdateText(StringFormat("%sS%d_ID", GUI_PREFIX, i), StringFormat("STRATEGY %d", i + 1), cx + 8, cy + 5, InpPanelTextColor, 7, true, "Segoe UI");
      CreateOrUpdateTextAnchored(StringFormat("%sS%d_TF", GUI_PREFIX, i), tf_name, cx + 110, cy + 6, InpPanelMutedColor, 6, false, "Consolas", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateText(StringFormat("%sS%d_ST", GUI_PREFIX, i), st_label, cx + 8, cy + 19, st_color, 8, true, "Segoe UI");

      bool is_open = (st_label == "BUY" || st_label == "SELL" || st_label == "BE" || st_label == "TRAIL" || st_label == "SALV");
      string pl_txt;
      color  pl_clr;
      if(st_label == "TRAIL" || st_label == "BE")
        {
         double trl_usd = GetStrategyTrailUSD(i);
         pl_txt = (trl_usd > 0.001) ? StringFormat("TRL $%.2f", trl_usd) : "TRL  --";
         pl_clr = CLR_LIME;
        }
      else
        {
         pl_txt = is_open
                  ? StringFormat("%s$%.2f", (strat_pl >= 0.0 ? "+" : "-"), MathAbs(strat_pl))
                  : (StringFind(st_label, "PEND") == 0 ? "ARMED" : (st_label == "WAIT" ? "IDLE" : "OFF"));
         pl_clr = is_open
                  ? ((strat_pl > 0.001) ? CLR_POSITIVE : (strat_pl < -0.001 ? CLR_NEGATIVE : InpPanelMutedColor))
                  : InpPanelMutedColor;
        }
      CreateOrUpdateText(StringFormat("%sS%d_PL", GUI_PREFIX, i), pl_txt, cx + 58, cy + 20, pl_clr, 7, is_open, "Consolas");
     }

   //--- Order Execution Bar
   cur_y += 205;
   if(!SkinOn())
     {
      CreateOrUpdateRect(GUI_PREFIX + "ActCard", x + 10, cur_y, width - 20, 126, InpPanelCardColor, CLR_BORDER);
      CreateOrUpdateText(GUI_PREFIX + "ActHdr", "ORDER EXECUTION", x + 18, cur_y + 6, CLR_INFO, 8, true, "Segoe UI");
     }

   int bx     = x + 18;
   int btn_y1 = cur_y + 23;
   int btn_y2 = cur_y + 50;
   int btn_y3 = cur_y + 77;
   int gapb   = 5;
   int bw     = (width - 36 - 3 * gapb) / 4;
   int bh     = 22;

   string pause_lbl = m_user_paused ? "RESUME" : "PAUSE";
   color  pause_fg  = m_user_paused ? CLR_POSITIVE : CLR_WARNING;
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnPause",      pause_lbl,                               bx + 0*(bw+gapb), btn_y1, bw, bh, CLR_BTN_BG, pause_fg, CLR_BTN_BORDER, 8);
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnLevels",     m_show_swing_lines ? "LVLS ON" : "LVLS OFF", bx + 1*(bw+gapb), btn_y1, bw, bh, CLR_BTN_BG, m_show_swing_lines ? CLR_CYAN : InpPanelMutedColor, CLR_BTN_BORDER, 8);
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnCloseBuys",  "CLS BUY",                               bx + 2*(bw+gapb), btn_y1, bw, bh, CLR_BTN_BG, CLR_BUY_BTN_FG, CLR_BTN_BORDER, 8);
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnCloseSells", "CLS SELL",                              bx + 3*(bw+gapb), btn_y1, bw, bh, CLR_BTN_BG, CLR_SELL_BTN_FG, CLR_BTN_BORDER, 8);

   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnDelPend",    "DEL PEND",  bx + 0*(bw+gapb), btn_y2, bw, bh, CLR_BTN_BG,  CLR_WARNING,    CLR_BTN_BORDER, 8);
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnCloseAll",   "CLOSE ALL", bx + 1*(bw+gapb), btn_y2, bw, bh, CLR_BTN_RED, CLR_BTN_RED_FG, CLR_BTN_RED_BD, 8);
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnBEAll",      "BE ALL",    bx + 2*(bw+gapb), btn_y2, bw, bh, CLR_BTN_BG,  CLR_CYAN,       CLR_BTN_BORDER, 8);
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnTrailAll",   "TRAIL",     bx + 3*(bw+gapb), btn_y2, bw, bh, CLR_BTN_BG,  CLR_LIME,       CLR_BTN_BORDER, 8);

   //--- Row 3: HALT RESET (Neon highlighted when halted) + SAVE HTML REPORT + REFRESH
   int big_w = bw * 2 + gapb;
   color reset_bg = halted ? CLR_BTN_RST_HALT : CLR_BTN_RST_BG;
   color reset_fg = halted ? CLR_WHITE : CLR_POSITIVE;
   color reset_bd = halted ? CLR_NEON_RED : C'0,190,160';
   string reset_lbl = halted ? "RESET HALT  |  TRADE AGAIN" : "RESET HALT / RESUME";
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnResetHalt",  reset_lbl, bx, btn_y3, big_w, bh, reset_bg, reset_fg, reset_bd, 8);
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnSaveReport", "SAVE HTML", bx + 2*(bw+gapb), btn_y3, bw, bh, CLR_BTN_BG, CLR_WARNING, C'120,86,10', 7);
   CreateOrUpdateButtonEx(GUI_PREFIX + "BtnRefresh",    "REFRESH",   bx + 3*(bw+gapb), btn_y3, bw, bh, CLR_BTN_BG, InpPanelTextColor, CLR_BTN_BORDER, 7);

   //--- Footer telemetry
   string halt_info = halted ? (m_total_halted ? "HWM DD HALT ACTIVE" : "DAILY DD HALT ACTIVE") : "RISK GUARD ARMED";
   string lot_txt = StringFormat("LOT %.2f", CurrentCompoundLot());
   if(InpLotSizingMethod == LOT_COMPOUND)
      lot_txt = StringFormat("LOT %.2f (L%d)", CurrentCompoundLot(), m_comp_level);
   CreateOrUpdateText(GUI_PREFIX + "FooterInfo", StringFormat("MAGIC: %d  |  %s  |  %s", InpMagicNumber, lot_txt, FreqToString(InpTradeFrequency)), x + 18, btn_y3 + 29, InpPanelMutedColor, 7, false, "Consolas");
   CreateOrUpdateTextAnchored(GUI_PREFIX + "FooterHalt", halt_info, x + width - 18, btn_y3 + 29, halted ? CLR_NEGATIVE : CLR_POSITIVE, 7, halted, "Consolas", ANCHOR_RIGHT_UPPER);

   //--- BUILD 5.25: account/session block that fills the panel down to the shared bottom line
   RenderHudExtension(x, y, width, height, halted);
  }

//+------------------------------------------------------------------+
//| BUILD 5.25 - main panel extension (ACCOUNT & SESSION)            |
//| Lives in the extra height so all three panels end on one line.   |
//+------------------------------------------------------------------+
void RenderHudExtension(int x, int y, int width, int height, bool halted)
  {
   //--- the block uses whatever room is really left inside the frame: on a short
   //--- 1366x768 chart that is the tail of the top slice, on 1080p it is the
   //--- whole area under the slice.  Rows are picked by importance.
   int ext_bottom = y + height - HUD_CAP_H - 8;
   int ext_top    = y + 590;                       // the slice above this is already full
   int ext_avail  = ext_bottom - ext_top;
   if(ext_avail < 34)
     {
      ObjectsDeleteAll(0, GUI_PREFIX + "Ext");
      return;
     }

   int ext_title_h = (ext_avail >= 3 * 24 + 20) ? 22 : 0;
   int ext_area    = ext_avail - ext_title_h;
   int ext_n       = ext_area / 24;
   if(ext_n > 11) ext_n = 11;
   if(ext_n < 1)  ext_n = 1;
   int pitch_e     = ext_area / ext_n;
   if(pitch_e > 40) pitch_e = 40;
   if(pitch_e < 20) pitch_e = 20;

   int y0 = ext_top;
   CreateOrUpdateRect(GUI_PREFIX + "ExtDiv", x + 12, y0, width - 24, 1, C'28,44,68', C'28,44,68');
   if(ext_title_h > 0)
      CreateOrUpdateText(GUI_PREFIX + "ExtTitle", "ACCOUNT & SESSION", x + 18, y0 + 8, CLR_CYAN, 8, true, "Segoe UI");
   else
      ObjectDelete(0, GUI_PREFIX + "ExtTitle");

   string srv = AccountServer();
   if(StringLen(srv) > 26) srv = StringSubstr(srv, 0, 26);
   string acct = StringFormat("%d  |  1:%d", AccountNumber(), AccountLeverage());
   string sess = X9SessionName();
   string btime = TimeToString(TimeCurrent(), TIME_DATE | TIME_SECONDS);
   double spread_pts = (Point > 0.0) ? ((Ask - Bid) / Point) : 0.0;
   string spr = StringFormat("%.0f / %.0f pts", spread_pts, InpMaxSpreadPoints);
   string rmode = halted ? "HALTED" : (m_user_paused ? "PAUSED" : "GUARDED");
   string rmode_v = StringFormat("%s  |  LOT %.2f FIXED", rmode, CurrentCompoundLot());
   string state = halted ? "TRADING HALTED"
                        : (m_user_paused ? "TRADING PAUSED"
                                         : StringFormat("RUNNING  |  %d POS", CountTotalEAOpenPositions()));

   //--- drawdown + performance lines (real numbers, no placeholders)
   double dd_daily = (m_initial_daily_equity > 0.0) ? MathMax(0.0, ((m_initial_daily_equity - AccountEquity()) / m_initial_daily_equity) * 100.0) : 0.0;
   double ref_pk   = MathMax(m_peak_equity, MathMax(AccountBalance(), AccountEquity()));
   double dd_total = (ref_pk > 0.0) ? MathMax(0.0, ((ref_pk - AccountEquity()) / ref_pk) * 100.0) : 0.0;
   double gp = 0.0, gl = 0.0;
   int    wnn = 0, lss = 0;
   GetAllTimeStats(gp, gl, wnn, lss);
   double wr_all = (wnn + lss > 0) ? (100.0 * (double)wnn / (double)(wnn + lss)) : 0.0;
   double pf_all = (gl > 0.001) ? (gp / gl) : (gp > 0.001 ? 9.99 : 0.0);

   string e_lbl[11];
   string e_val[11];
   color  e_clr[11];
   e_lbl[0]  = "SERVER";      e_val[0]  = srv;                    e_clr[0]  = InpPanelTextColor;
   e_lbl[1]  = "ACCOUNT";     e_val[1]  = acct;                   e_clr[1]  = InpPanelTextColor;
   e_lbl[2]  = "SESSION";     e_val[2]  = sess;                   e_clr[2]  = SessionClockColor();
   e_lbl[3]  = "BROKER TIME"; e_val[3]  = btime;                  e_clr[3]  = InpPanelTextColor;
   e_lbl[4]  = "SPREAD";      e_val[4]  = spr;                    e_clr[4]  = (spread_pts > InpMaxSpreadPoints) ? CLR_NEGATIVE : InpPanelTextColor;
   e_lbl[5]  = "DAILY DD";    e_val[5]  = StringFormat("%.2f%% / %.2f%%", dd_daily, InpMaxDailyDDPercent); e_clr[5] = (dd_daily >= InpMaxDailyDDPercent * 0.7) ? CLR_WARNING : CLR_POSITIVE;
   e_lbl[6]  = "HWM DD";      e_val[6]  = StringFormat("%.2f%% / %.2f%%", dd_total, InpMaxTotalDDPercent); e_clr[6] = (dd_total >= InpMaxTotalDDPercent * 0.7) ? CLR_WARNING : CLR_POSITIVE;
   e_lbl[7]  = "WIN RATE";    e_val[7]  = StringFormat("%.1f%%  (%d/%d)", wr_all, wnn, lss); e_clr[7] = (wr_all >= 50.0) ? CLR_POSITIVE : CLR_WARNING;
   e_lbl[8]  = "PROFIT FACTOR"; e_val[8] = (pf_all > 0.0) ? StringFormat("%.2f", pf_all) : "-"; e_clr[8] = (pf_all >= 1.2) ? CLR_POSITIVE : ((pf_all >= 1.0) ? CLR_WARNING : CLR_NEGATIVE);
   e_lbl[9]  = "RISK MODE";   e_val[9]  = rmode_v;                e_clr[9]  = halted ? CLR_NEGATIVE : (m_user_paused ? CLR_WARNING : CLR_POSITIVE);
   e_lbl[10] = "STATE";       e_val[10] = state;                  e_clr[10] = halted ? CLR_NEGATIVE : (m_user_paused ? CLR_WARNING : CLR_POSITIVE);

   //--- priority: the risk numbers matter most, then the rest in natural order
   int ord[11];
   if(ext_n >= 11)
     {
      for(int o = 0; o < 11; o++) ord[o] = o;
     }
   else
     {
      int prio[11] = {5, 6, 10, 7, 8, 0, 1, 2, 3, 9, 4};   // DD, HWM DD, STATE, WR, PF, server...
      for(int o2 = 0; o2 < 11; o2++) ord[o2] = prio[o2];
     }

   int ry = y0 + ext_title_h + 4;
   for(int i = 0; i < ext_n; i++)
     {
      int k = ord[i];
      CreateOrUpdateText(StringFormat("%sExtL%d", GUI_PREFIX, i), e_lbl[k], x + 18, ry, InpPanelMutedColor, 7, true, "Segoe UI");
      CreateOrUpdateTextAnchored(StringFormat("%sExtV%d", GUI_PREFIX, i), e_val[k], x + width - 18, ry, e_clr[k], 8, false, "Consolas", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateRect(StringFormat("%sExtD%d", GUI_PREFIX, i), x + 18, ry + 17, width - 36, 1, C'24,34,52', C'24,34,52');
      ry += pitch_e;
     }
   //--- clear rows left over from a taller panel
   for(int rz = ext_n; rz < 14; rz++)
     {
      ObjectDelete(0, StringFormat("%sExtL%d", GUI_PREFIX, rz));
      ObjectDelete(0, StringFormat("%sExtV%d", GUI_PREFIX, rz));
      ObjectDelete(0, StringFormat("%sExtD%d", GUI_PREFIX, rz));
     }

   CreateOrUpdateTextAnchored(GUI_PREFIX + "ExtBuild", "GOLD X9  |  BUILD 5.27", x + width / 2, y + height - 17, C'96,110,132', 7, false, "Consolas", ANCHOR_CENTER);
  }

//--- trading session label for the account block
string X9SessionName()
  {
   MqlDateTime t;
   TimeToStruct(TimeCurrent(), t);
   if(t.hour >= 0  && t.hour < 7)  return("ASIA  00:00-07:00");
   if(t.hour >= 7  && t.hour < 12) return("LONDON  07:00-12:00");
   if(t.hour >= 12 && t.hour < 16) return("OVERLAP  12:00-16:00");
   if(t.hour >= 16 && t.hour < 21) return("NEW YORK  16:00-21:00");
   return("CLOSED  QUIET HOURS");
  }

//+------------------------------------------------------------------+
//| Helper: Draw Flat Progress Bar (TradingView Slate Pro)           |
//+------------------------------------------------------------------+
void DrawProgressBar(string prefix, int x, int y, int w, string label, double val, double max_val, double rem_money, color safe_clr)
  {
   double ratio = (max_val > 0.0) ? MathMin(1.0, MathMax(0.0, val / max_val)) : 0.0;
   color bar_clr = safe_clr;
   if(ratio >= 0.75)      bar_clr = CLR_NEGATIVE;
   else if(ratio >= 0.45) bar_clr = CLR_WARNING;

   string txt = StringFormat("%s  %.2f%% / %.2f%%", label, val, max_val);
   CreateOrUpdateText(prefix + "_Txt", txt, x, y, InpPanelTextColor, 8, false, "Consolas");
   color rem_clr = (ratio >= 0.75) ? CLR_NEGATIVE : (ratio >= 0.45 ? CLR_WARNING : (safe_clr == CLR_POSITIVE ? CLR_POSITIVE : InpPanelMutedColor));
   CreateOrUpdateTextAnchored(prefix + "_Rem", StringFormat("REM %s", FormatCompactMoney(rem_money)), x + w, y, rem_clr, 8, (ratio >= 0.45 || safe_clr == CLR_POSITIVE), "Consolas", ANCHOR_RIGHT_UPPER);

   int bar_y = y + 15;
   int fill_w = (int)MathMax(0, MathRound((double)(w - 2) * ratio));

   if(SkinOn() && w == 366)
     {
      SkinImage(prefix + "_Track", x, bar_y - 1, 366, 9, SkinPath("bar_track"));
      if(fill_w > 2)
        {
         string fcol = (safe_clr == CLR_POSITIVE) ? "green" : "blue";
         if(ratio >= 0.75)      fcol = "red";
         else if(ratio >= 0.45) fcol = "amber";
         SkinImage(prefix + "_Fill", x + 2, bar_y + 1, fill_w + 2, 5, SkinPath("bar_fill_" + fcol));
        }
      else
         ObjectDelete(0, prefix + "_Fill");
      return;
     }

   CreateOrUpdateRect(prefix + "_Track", x, bar_y, w, 7, CLR_TRACK_BG, CLR_BORDER);
   if(fill_w > 0)
      CreateOrUpdateRect(prefix + "_Fill", x + 1, bar_y + 1, fill_w, 5, bar_clr, bar_clr);
   else
      ObjectDelete(0, prefix + "_Fill");
  }

//+------------------------------------------------------------------+
//| Build Equity Curve Strictly from Closed EA Trades                |
//+------------------------------------------------------------------+
void SeedEquityHistory()
  {
   m_eq_count         = 0;
   m_eq_closed_trades = 0;

   //--- Collect closed trades for this symbol & EA magic range
   datetime close_times[];
   double   trade_nets[];
   int      closed_cnt = 0;
   double   total_closed_net = 0.0;

   int hist_total = OrdersHistoryTotal();
   m_last_history_total = hist_total;

   for(int i = 0; i < hist_total; i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
         continue;

      double net = OrderProfit() + OrderSwap() + OrderCommission();
      ArrayResize(close_times, closed_cnt + 1);
      ArrayResize(trade_nets,  closed_cnt + 1);
      close_times[closed_cnt] = OrderCloseTime();
      trade_nets[closed_cnt]  = net;
      total_closed_net += net;
      closed_cnt++;
     }

   //--- Sort chronologically by close time (insertion sort)
   for(int s = 1; s < closed_cnt; s++)
     {
      datetime kt = close_times[s];
      double   kn = trade_nets[s];
      int      p  = s - 1;
      while(p >= 0 && close_times[p] > kt)
        {
         close_times[p + 1] = close_times[p];
         trade_nets[p + 1]  = trade_nets[p];
         p--;
        }
      close_times[p + 1] = kt;
      trade_nets[p + 1]  = kn;
     }

   double cur_bal   = AccountBalance();
   double start_bal = cur_bal - total_closed_net;
   if(start_bal <= 0.0)
      start_bal = cur_bal;
   m_eq_start_balance = start_bal;
   m_eq_closed_trades = closed_cnt;

   //--- Point 0: Starting Balance before Trade #1 (strictly closed-trade anchor)
   datetime t0 = (closed_cnt > 0) ? (close_times[0] - 60) : TimeCurrent();
   AppendEquityPoint(t0, start_bal, start_bal, start_bal);

   //--- Replay ONLY closed trades (downsample cleanly if > EQ_MAX_POINTS - 2)
   int max_hist_pts   = EQ_MAX_POINTS - 2;
   double running_bal = start_bal;
   double running_hwm = start_bal;

   if(closed_cnt <= max_hist_pts)
     {
      for(int k = 0; k < closed_cnt; k++)
        {
         running_bal += trade_nets[k];
         if(running_bal > running_hwm)
            running_hwm = running_bal;
         AppendEquityPoint(close_times[k], running_bal, running_bal, running_hwm);
        }
     }
   else
     {
      double step  = (double)closed_cnt / (double)max_hist_pts;
      int next_idx = 0;
      for(int k = 0; k < closed_cnt; k++)
        {
         running_bal += trade_nets[k];
         if(running_bal > running_hwm)
            running_hwm = running_bal;
         if(k >= (int)MathFloor(next_idx * step) || k == closed_cnt - 1)
           {
            AppendEquityPoint(close_times[k], running_bal, running_bal, running_hwm);
            next_idx++;
           }
        }
     }

   m_eq_dirty = true;
  }

//+------------------------------------------------------------------+
//| Append Point to Ring Buffer (Shifts Left When Full)              |
//+------------------------------------------------------------------+
void AppendEquityPoint(datetime pt_time, double pt_bal, double pt_eq, double pt_hwm)
  {
   if(m_eq_count >= EQ_MAX_POINTS)
     {
      for(int i = 1; i < EQ_MAX_POINTS; i++)
         m_eq_points[i - 1] = m_eq_points[i];
      m_eq_count = EQ_MAX_POINTS - 1;
     }
   m_eq_points[m_eq_count].time    = pt_time;
   m_eq_points[m_eq_count].balance = pt_bal;
   m_eq_points[m_eq_count].equity  = pt_eq;
   m_eq_points[m_eq_count].hwm     = pt_hwm;
   m_eq_count++;
  }

//+------------------------------------------------------------------+
//| Detect Closed Trade Events & Sync Curve (Zero Tick/Float Noise)  |
//+------------------------------------------------------------------+
bool SyncClosedTradeEquityCurve(bool force)
  {
   int cur_hist = OrdersHistoryTotal();
   if(!force && cur_hist == m_last_history_total)
      return false;

   int prev_closed = m_eq_closed_trades;
   SeedEquityHistory();
   return (force || m_eq_closed_trades != prev_closed);
  }

//+------------------------------------------------------------------+
//| Bottom-Right Equity Curve Analytics Widget (OBJ_BITMAP_LABEL)    |
//| Counts ONLY closed trades; draws 100% INSIDE the panel!          |
//+------------------------------------------------------------------+
void RenderEquityCurvePanel()
  {
   m_eq_dirty = false;

   int chart_w = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int chart_h = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(chart_w <= 0) chart_w = 1280;
   if(chart_h <= 0) chart_h = 760;

   int ew = EQ_PANEL_W;
   int eh = m_eq_minimized ? 34 : EQ_PANEL_H;
   //--- BUILD 5.25: 486x250 untouched, but anchored bottom-LEFT right after the
   //--- main panel; its bottom edge lands on the shared bottom line.
   LayoutEnsure();
   int ex = m_lay_eq_x;
   int ey = m_lay_eq_y;
   if(ex + ew > chart_w) ex = chart_w - ew;
   if(ex < 0) ex = 0;
   if(ey < 0) ey = 0;
   if(ey + eh > m_lay_bot) ey = m_lay_bot - eh;    // sit exactly on the shared bottom line
   string eq_sig = StringFormat("%d_%d_%d_%d_%d", ex, ey, ew, eh, m_eq_minimized ? 1 : 0);
   if(eq_sig != m_sig_eq)
     {
      ObjectsDeleteAll(0, GUI_EQ_PREFIX);
      m_sig_eq = eq_sig;
     }

   //--- Compute closed-trade performance stats
   double hist_gp = 0.0, hist_gl = 0.0;
   int    hist_wins = 0, hist_losses = 0;
   GetAllTimeStats(hist_gp, hist_gl, hist_wins, hist_losses);
   double pf = (hist_gl > 0.001) ? (hist_gp / hist_gl) : (hist_gp > 0.001 ? 9.99 : 0.0);
   double wr = (hist_wins + hist_losses > 0) ? (100.0 * (double)hist_wins / (double)(hist_wins + hist_losses)) : 0.0;

   //--- Minimized Equity Bar (Closed Equity Only)
   if(m_eq_minimized)
     {
      double closed_cur = (m_eq_count > 0) ? m_eq_points[m_eq_count - 1].equity : AccountBalance();
      double base_eq    = (m_eq_start_balance > 0.0) ? m_eq_start_balance : AccountBalance();
      double roi_min    = (base_eq > 0.0) ? ((closed_cur - base_eq) / base_eq) * 100.0 : 0.0;
      color  roi_clr    = (roi_min >= 0.0) ? CLR_POSITIVE : CLR_NEGATIVE;

      if(InpUseImageSkin && ew == EQ_PANEL_W)
        {
         SkinCleanOnce();
         SkinImage(GUI_EQ_PREFIX + "SkinBg", ex, ey, ew, eh, SkinPath("eq_min.png"));
         ObjectDelete(0, GUI_EQ_PREFIX + "Title");
        }
      else
        {
         CreateNeonHalo(GUI_EQ_PREFIX, ex, ey, ew, eh, CLR_NEON_GRN, CLR_NEON_GRN_MID, CLR_NEON_GRN_DIM);
         CreateOrUpdateRect(GUI_EQ_PREFIX + "Bg", ex, ey, ew, eh, InpPanelBgColor, CLR_NEON_GRN_MID);
         CreateOrUpdateRect(GUI_EQ_PREFIX + "AccentTop", ex, ey, ew, 3, CLR_LIME, CLR_LIME);
         CreateOrUpdateText(GUI_EQ_PREFIX + "Title", "EQUITY CURVE (CLOSED)", ex + 12, ey + 10, CLR_WHITE, 9, true, "Segoe UI");
        }
      CreateOrUpdateTextAnchored(GUI_EQ_PREFIX + "MiniROI", StringFormat("$%.2f (%+.2f%% | %dT)", closed_cur, roi_min, m_eq_closed_trades), ex + ew - 40, ey + 10, roi_clr, 8, true, "Consolas", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateButtonEx(GUI_EQ_PREFIX + "BtnEqMin", "+", ex + ew - 30, ey + 7, 22, 20, CLR_BTN_BG, InpPanelTextColor, CLR_BTN_BORDER, 10);
      return;
     }

   //--- Expanded Panel Frame: Solid Raised + Emerald Neon Halo + 3px Accent Bar
   bool skin_eq = (InpUseImageSkin && ew == EQ_PANEL_W);
   if(skin_eq)
     {
      SkinCleanOnce();
      SkinImage(GUI_EQ_PREFIX + "SkinBg", ex, ey, ew, eh, SkinPath("eq.png"));
      ObjectDelete(0, GUI_EQ_PREFIX + "Title");
     }
   else
     {
      CreateNeonHalo(GUI_EQ_PREFIX, ex, ey, ew, eh, CLR_NEON_GRN, CLR_NEON_GRN_MID, CLR_NEON_GRN_DIM);
      CreateOrUpdateRect(GUI_EQ_PREFIX + "Bg", ex, ey, ew, eh, InpPanelBgColor, CLR_NEON_GRN_MID);
      CreateOrUpdateRect(GUI_EQ_PREFIX + "AccentTop", ex, ey, ew, 3, CLR_LIME, CLR_LIME);

      //--- Header & Interactive Filter Buttons (ALL / TODAY / HWM / -)
      CreateOrUpdateText(GUI_EQ_PREFIX + "Title", "EQUITY CURVE (CLOSED TRADES)", ex + 12, ey + 10, CLR_WHITE, 9, true, "Segoe UI");
     }

   color all_bg   = (m_eq_filter_mode == 0) ? InpPanelHeaderColor : CLR_BTN_BG;
   color all_fg   = (m_eq_filter_mode == 0) ? CLR_WHITE : InpPanelMutedColor;
   color all_bd   = (m_eq_filter_mode == 0) ? InpPanelHeaderColor : CLR_BTN_BORDER;

   color tod_bg   = (m_eq_filter_mode == 1) ? InpPanelHeaderColor : CLR_BTN_BG;
   color tod_fg   = (m_eq_filter_mode == 1) ? CLR_WHITE : InpPanelMutedColor;
   color tod_bd   = (m_eq_filter_mode == 1) ? InpPanelHeaderColor : CLR_BTN_BORDER;

   color hwm_bg   = m_eq_show_hwm ? C'56,48,34' : CLR_BTN_BG;
   color hwm_fg   = m_eq_show_hwm ? CLR_WARNING : InpPanelMutedColor;
   color hwm_bd   = m_eq_show_hwm ? C'134,102,38' : CLR_BTN_BORDER;

   CreateOrUpdateButtonEx(GUI_EQ_PREFIX + "BtnAll",   "ALL",   ex + ew - 178, ey + 8, 42, 18, all_bg, all_fg, all_bd, 7);
   CreateOrUpdateButtonEx(GUI_EQ_PREFIX + "BtnToday", "TODAY", ex + ew - 132, ey + 8, 44, 18, tod_bg, tod_fg, tod_bd, 7);
   CreateOrUpdateButtonEx(GUI_EQ_PREFIX + "BtnHWM",   "HWM",   ex + ew - 84,  ey + 8, 48, 18, hwm_bg, hwm_fg, hwm_bd, 7);
   CreateOrUpdateButtonEx(GUI_EQ_PREFIX + "BtnEqMin", "-",     ex + ew - 30,  ey + 8, 22, 18, CLR_BTN_BG, InpPanelTextColor, CLR_BTN_BORDER, 9);

   //--- Build filtered closed-trade slice (ALL or TODAY)
   datetime day_start = iTime(Symbol(), PERIOD_D1, 0);
   double   s_eq[];
   double   s_hwm[];
   int      n = 0;
   int      closed_in_slice = 0;

   if(m_eq_filter_mode == 0)
     {
      // ALL closed trades (Point 0 = start balance, Points 1..N = each trade close)
      for(int i = 0; i < m_eq_count; i++)
        {
         ArrayResize(s_eq,  n + 1);
         ArrayResize(s_hwm, n + 1);
         s_eq[n]  = m_eq_points[i].equity;
         s_hwm[n] = m_eq_points[i].hwm;
         n++;
        }
      closed_in_slice = m_eq_closed_trades;
     }
   else
     {
      // TODAY closed trades: anchor at closed balance right before today's first closed trade
      double today_anchor = (m_eq_count > 0) ? m_eq_points[m_eq_count - 1].equity : AccountBalance();
      for(int i = 0; i < m_eq_count; i++)
        {
         if(m_eq_points[i].time < day_start)
            today_anchor = m_eq_points[i].equity;
        }
      ArrayResize(s_eq, 1); ArrayResize(s_hwm, 1);
      s_eq[0]  = today_anchor;
      s_hwm[0] = today_anchor;
      n = 1;

      double day_peak = today_anchor;
      for(int i = 1; i < m_eq_count; i++)
        {
         if(m_eq_points[i].time < day_start)
            continue;
         if(m_eq_points[i].equity > day_peak)
            day_peak = m_eq_points[i].equity;
         ArrayResize(s_eq,  n + 1);
         ArrayResize(s_hwm, n + 1);
         s_eq[n]  = m_eq_points[i].equity;
         s_hwm[n] = day_peak;
         n++;
         closed_in_slice++;
        }
     }

   //--- If 0 trades closed yet, draw flat closed-balance baseline (NO floating jitter)
   if(n == 0)
     {
      double cb = AccountBalance();
      ArrayResize(s_eq, 2); ArrayResize(s_hwm, 2);
      s_eq[0] = cb; s_hwm[0] = cb;
      s_eq[1] = cb; s_hwm[1] = cb;
      n = 2;
     }
   else if(n == 1)
     {
      ArrayResize(s_eq, 2); ArrayResize(s_hwm, 2);
      s_eq[1]  = s_eq[0];
      s_hwm[1] = s_hwm[0];
      n = 2;
     }

   //--- Compute min/max, ROI, Peak, and Max DD across closed-trade slice
   double start_eq   = s_eq[0];
   double cur_eq     = s_eq[n - 1];
   double v_min      = s_eq[0];
   double v_max      = s_eq[0];
   double peak_run   = s_eq[0];
   double max_dd     = 0.0;
   double slice_peak = s_eq[0];

   for(int i = 0; i < n; i++)
     {
      if(s_eq[i] < v_min) v_min = s_eq[i];
      if(s_eq[i] > v_max) v_max = s_eq[i];
      if(m_eq_show_hwm && s_hwm[i] > v_max) v_max = s_hwm[i];
      if(s_eq[i] > slice_peak) slice_peak = s_eq[i];

      if(s_eq[i] > peak_run) peak_run = s_eq[i];
      if(peak_run > 0.0)
        {
         double dd_here = ((peak_run - s_eq[i]) / peak_run) * 100.0;
         if(dd_here > max_dd) max_dd = dd_here;
        }
     }

   double span = v_max - v_min;
   if(span < MathMax(10.0, start_eq * 0.002))
     {
      double pad = MathMax(10.0, start_eq * 0.002);
      v_min -= pad;
      v_max += pad;
     }
   else
     {
      v_min -= span * 0.10;
      v_max += span * 0.10;
     }

   double net_gain = cur_eq - start_eq;
   double roi_pct  = (start_eq > 0.0) ? (net_gain / start_eq) * 100.0 : 0.0;
   bool   is_up    = (net_gain >= 0.0);

   //--- Rasterize Closed-Trade Equity Curve into ARGB pixel array (100% INSIDE panel!)
   int pad_l = 8;
   int pad_r = 58;
   int pad_t = 24;
   int pad_b = 20;
   int plot_x = pad_l;
   int plot_y = pad_t;
   int plot_w = EQ_BMP_W - pad_l - pad_r;
   int plot_h = EQ_BMP_H - pad_t - pad_b;

   uint argb_bg     = EqMakeARGB(255, 20, 24, 36);    // #141824
   uint argb_border = EqMakeARGB(255, 54, 60, 78);    // #363C4E
   uint argb_grid   = EqMakeARGB(255, 35, 41, 58);    // #23293A
   uint argb_base   = EqMakeARGB(255, 86, 94, 114);   // Starting balance dashed
   uint argb_hwm    = EqMakeARGB(255, 247, 166, 0);   // #F7A600 HWM Amber
   uint argb_eq     = is_up ? EqMakeARGB(255, 38, 166, 154) : EqMakeARGB(255, 242, 54, 69);
   uchar fill_r     = is_up ? (uchar)38  : (uchar)242;
   uchar fill_g     = is_up ? (uchar)166 : (uchar)54;
   uchar fill_b     = is_up ? (uchar)154 : (uchar)69;

   // 1) Clear background + 1px border + inline legend swatches
   EqClearCanvas(argb_bg);
   EqDrawRectOutline(0, 0, EQ_BMP_W, EQ_BMP_H, argb_border);
   EqFillRect(8,   9, 10, 2, argb_eq);
   EqFillRect(96,  9, 10, 2, m_eq_show_hwm ? argb_hwm : argb_border);

   // 2) Dotted horizontal & vertical gridlines
   int grid_steps = 4;
   for(int g = 0; g <= grid_steps; g++)
     {
      int gy = plot_y + (int)MathRound(((double)g / (double)grid_steps) * (double)plot_h);
      EqDrawHLineDashed(plot_x, plot_x + plot_w, gy, argb_grid, 2, 4);
     }
   for(int vg = 1; vg < 5; vg++)
     {
      int vx = plot_x + (int)MathRound(((double)vg / 5.0) * (double)plot_w);
      EqDrawVLineDashed(vx, plot_y, plot_y + plot_h, argb_grid, 2, 4);
     }

   // 3) Starting Balance Dashed Baseline
   int base_y = EqValToY(start_eq, v_min, v_max, plot_y, plot_h);
   EqDrawHLineDashed(plot_x, plot_x + plot_w, base_y, argb_base, 4, 4);

   // 4) Precompute pixel coordinates for Closed Equity & HWM
   int px_arr[];
   int py_eq[];
   int py_hwm[];
   ArrayResize(px_arr, n);
   ArrayResize(py_eq,  n);
   ArrayResize(py_hwm, n);

   for(int i = 0; i < n; i++)
     {
      px_arr[i] = plot_x + (int)MathRound(((double)i / (double)(n - 1)) * (double)plot_w);
      py_eq[i]  = EqValToY(s_eq[i],  v_min, v_max, plot_y, plot_h);
      py_hwm[i] = EqValToY(s_hwm[i], v_min, v_max, plot_y, plot_h);
     }

   // 5) Vertical Gradient Area Fill Under Closed Equity Curve
   int bottom_y = plot_y + plot_h;
   for(int i = 0; i < n - 1; i++)
     {
      int x0 = px_arr[i];
      int y0 = py_eq[i];
      int x1 = px_arr[i + 1];
      int y1 = py_eq[i + 1];
      int dx = MathMax(1, x1 - x0);
      for(int px = x0; px <= x1; px++)
        {
         double frac = (double)(px - x0) / (double)dx;
         int py_top  = (int)MathRound((double)y0 + frac * (double)(y1 - y0));
         int col_h   = MathMax(1, bottom_y - py_top);
         for(int yy = py_top; yy <= bottom_y; yy++)
           {
            double vfrac = (double)(yy - py_top) / (double)col_h;
            int alpha_i  = (int)MathRound(72.0 * (1.0 - vfrac) * (1.0 - vfrac));
            if(alpha_i > 2)
               EqBlendPixel(px, yy, fill_r, fill_g, fill_b, (uchar)alpha_i);
           }
        }
     }

   // 6) HWM Envelope (dashed gold line)
   if(m_eq_show_hwm)
     {
      for(int i = 0; i < n - 1; i++)
        {
         if((i % 2) == 0)
            EqDrawLine(px_arr[i], py_hwm[i], px_arr[i + 1], py_hwm[i + 1], argb_hwm, 1);
        }
     }

   // 7) Closed-Trade Equity Curve (2px bold teal / red)
   for(int i = 0; i < n - 1; i++)
      EqDrawLine(px_arr[i], py_eq[i], px_arr[i + 1], py_eq[i + 1], argb_eq, 2);

   // 8) Closed-Trade Endpoint Marker (7x7 with crisp white outline)
   int lx = px_arr[n - 1];
   int ly = py_eq[n - 1];
   EqFillRect(lx - 3, ly - 3, 7, 7, argb_eq);
   EqDrawRectOutline(lx - 3, ly - 3, 7, 7, EqMakeARGB(255, 255, 255, 255));

   // 9) Upload ARGB Pixel Buffer to MT4 Memory Resource & Bind to OBJ_BITMAP_LABEL
   int canvas_x = ex + 12;
   int canvas_y = ey + 34;
   string bmp_name = GUI_EQ_PREFIX + "Canvas";
   if(ResourceCreate(m_eq_res_name, m_eq_pixels, (uint)EQ_BMP_W, (uint)EQ_BMP_H, 0, 0, (uint)EQ_BMP_W, COLOR_FORMAT_ARGB_NORMALIZE))
     {
      if(ObjectFind(0, bmp_name) < 0)
        {
         ObjectCreate(0, bmp_name, OBJ_BITMAP_LABEL, 0, 0, 0);
         ObjectSetInteger(0, bmp_name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
         ObjectSetInteger(0, bmp_name, OBJPROP_BACK, false);
         ObjectSetInteger(0, bmp_name, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, bmp_name, OBJPROP_HIDDEN, true);
         ObjectSetInteger(0, bmp_name, OBJPROP_XOFFSET, 0);
         ObjectSetInteger(0, bmp_name, OBJPROP_YOFFSET, 0);
        }
      ObjectSetInteger(0, bmp_name, OBJPROP_XDISTANCE, canvas_x);
      ObjectSetInteger(0, bmp_name, OBJPROP_YDISTANCE, canvas_y);
      ObjectSetInteger(0, bmp_name, OBJPROP_XSIZE, EQ_BMP_W);
      ObjectSetInteger(0, bmp_name, OBJPROP_YSIZE, EQ_BMP_H);
      ObjectSetString(0, bmp_name, OBJPROP_BMPFILE, 0, m_eq_res_name);
      ObjectSetString(0, bmp_name, OBJPROP_BMPFILE, 1, m_eq_res_name);
     }

   //--- Native Neon Glow Tube around the Equity Canvas & plotted curve
   CreateNeonHalo(GUI_EQ_PREFIX + "Cv", canvas_x, canvas_y, EQ_BMP_W, EQ_BMP_H, CLR_NEON_GRN, CLR_NEON_GRN_MID, CLR_NEON_GRN_DIM);

   //--- Crisp OBJ_LABEL Overlays Inside Canvas Borders
   ObjectDelete(0, GUI_EQ_PREFIX + "LegBal");
   CreateOrUpdateText(GUI_EQ_PREFIX + "LegEq",  "CLOSED EQ", canvas_x + 22,  canvas_y + 4, is_up ? CLR_LIME : CLR_NEGATIVE, 7, true, "Consolas");
   CreateOrUpdateText(GUI_EQ_PREFIX + "LegHwm", "HWM",       canvas_x + 110, canvas_y + 4, m_eq_show_hwm ? CLR_WARNING : CLR_BORDER, 7, false, "Consolas");
   CreateOrUpdateTextAnchored(GUI_EQ_PREFIX + "LegROI", StringFormat("%+.2f%% | PF %.2f", roi_pct, pf), canvas_x + EQ_BMP_W - 8, canvas_y + 4, is_up ? CLR_POSITIVE : CLR_NEGATIVE, 7, true, "Consolas", ANCHOR_RIGHT_UPPER);

   // Right Y-Axis Scale Ticks + Closed Equity Value Badge (auto-hides overlapping ticks!)
   int tag_y = (int)MathMax((double)(plot_y + 7), MathMin((double)(plot_y + plot_h - 7), (double)ly));
   for(int g = 0; g <= grid_steps; g++)
     {
      int gy = plot_y + (int)MathRound(((double)g / (double)grid_steps) * (double)plot_h);
      double gv = v_max - ((double)g / (double)grid_steps) * (v_max - v_min);
      string tick_name = StringFormat("%sYTick%d", GUI_EQ_PREFIX, g);
      if(MathAbs(gy - tag_y) >= 13)
         CreateOrUpdateText(tick_name, FormatCompactMoney(gv), canvas_x + plot_x + plot_w + 5, canvas_y + gy - 5, InpPanelMutedColor, 7, false, "Consolas");
      else
         ObjectDelete(0, tick_name);
     }

   color tag_bg = is_up ? CLR_LIME : CLR_NEGATIVE;
   CreateOrUpdateRect(GUI_EQ_PREFIX + "LiveTagBg", canvas_x + plot_x + plot_w + 2, canvas_y + tag_y - 7, pad_r - 4, 14, tag_bg, tag_bg);
   CreateOrUpdateText(GUI_EQ_PREFIX + "LiveTagTxt", FormatCompactMoney(cur_eq), canvas_x + plot_x + plot_w + 5, canvas_y + tag_y - 6, C'10,14,18', 7, true, "Consolas");

   // Bottom Canvas Axis Captions
   CreateOrUpdateText(GUI_EQ_PREFIX + "BotStart", StringFormat("START %s", FormatCompactMoney(start_eq)), canvas_x + plot_x, canvas_y + EQ_BMP_H - 15, InpPanelMutedColor, 7, false, "Consolas");
   CreateOrUpdateTextAnchored(GUI_EQ_PREFIX + "BotMid", StringFormat("%d CLOSED TRADES (%s)", closed_in_slice, (m_eq_filter_mode == 0 ? "ALL" : "TODAY")), canvas_x + plot_x + plot_w / 2, canvas_y + EQ_BMP_H - 15, InpPanelMutedColor, 7, false, "Consolas", ANCHOR_UPPER);
   CreateOrUpdateTextAnchored(GUI_EQ_PREFIX + "BotPeak", StringFormat("PEAK %s", FormatCompactMoney(slice_peak)), canvas_x + plot_x + plot_w, canvas_y + EQ_BMP_H - 15, CLR_WARNING, 7, false, "Consolas", ANCHOR_RIGHT_UPPER);

   //--- Bottom 4-Column Performance Stats Strip (Closed Trades Only)
   int sy = ey + 210;
   int sw_total = ew - 24;
   int sw_col   = sw_total / 4;
   if(!skin_eq)
      CreateOrUpdateRect(GUI_EQ_PREFIX + "StatBg", ex + 12, sy, sw_total, 30, InpPanelCardColor, CLR_BORDER);

   for(int d = 1; d < 4; d++)
      CreateOrUpdateRect(StringFormat("%sStatDiv%d", GUI_EQ_PREFIX, d), ex + 12 + d * sw_col, sy + 5, 1, 20, CLR_BORDER, CLR_BORDER);

   color gain_clr = (net_gain >= 0.0) ? CLR_POSITIVE : CLR_NEGATIVE;
   color dd_clr   = (max_dd >= InpMaxTotalDDPercent * 0.75) ? CLR_NEGATIVE : CLR_WARNING;

   // Col 1: NET GAIN
   CreateOrUpdateText(GUI_EQ_PREFIX + "St1Lbl", "NET GAIN", ex + 20 + 0 * sw_col, sy + 3, InpPanelMutedColor, 6, true, "Segoe UI");
   CreateOrUpdateText(GUI_EQ_PREFIX + "St1Val", StringFormat("%s$%.2f", (net_gain >= 0.0 ? "+" : "-"), MathAbs(net_gain)), ex + 20 + 0 * sw_col, sy + 14, gain_clr, 8, true, "Consolas");

   // Col 2: ROI
   CreateOrUpdateText(GUI_EQ_PREFIX + "St2Lbl", "ROI", ex + 20 + 1 * sw_col, sy + 3, InpPanelMutedColor, 6, true, "Segoe UI");
   CreateOrUpdateText(GUI_EQ_PREFIX + "St2Val", StringFormat("%+.2f%%", roi_pct), ex + 20 + 1 * sw_col, sy + 14, gain_clr, 8, true, "Consolas");

   // Col 3: MAX DD
   CreateOrUpdateText(GUI_EQ_PREFIX + "St3Lbl", "MAX DD", ex + 20 + 2 * sw_col, sy + 3, InpPanelMutedColor, 6, true, "Segoe UI");
   CreateOrUpdateText(GUI_EQ_PREFIX + "St3Val", StringFormat("%.2f%%", max_dd), ex + 20 + 2 * sw_col, sy + 14, dd_clr, 8, true, "Consolas");

   // Col 4: WIN RATE
   CreateOrUpdateText(GUI_EQ_PREFIX + "St4Lbl", "WIN RATE", ex + 20 + 3 * sw_col, sy + 3, InpPanelMutedColor, 6, true, "Segoe UI");
   CreateOrUpdateText(GUI_EQ_PREFIX + "St4Val", (hist_wins + hist_losses > 0) ? StringFormat("%.1f%%", wr) : "--", ex + 20 + 3 * sw_col, sy + 14, CLR_CYAN, 8, true, "Consolas");
  }

//+------------------------------------------------------------------+
//| Pure MQL4 ARGB Pixel Rasterizer Helpers (In-Panel Bitmap Canvas) |
//+------------------------------------------------------------------+
uint EqMakeARGB(uchar a, uchar r, uchar g, uchar b)
  {
   return (((uint)a << 24) | ((uint)r << 16) | ((uint)g << 8) | (uint)b);
  }

void EqClearCanvas(uint argb)
  {
   int total = ArraySize(m_eq_pixels);
   for(int p = 0; p < total; p++)
      m_eq_pixels[p] = argb;
  }

void EqPutPixel(int px, int py, uint argb)
  {
   if(px < 0 || px >= EQ_BMP_W || py < 0 || py >= EQ_BMP_H)
      return;
   m_eq_pixels[py * EQ_BMP_W + px] = argb;
  }

void EqBlendPixel(int px, int py, uchar r, uchar g, uchar b, uchar alpha)
  {
   if(px < 0 || px >= EQ_BMP_W || py < 0 || py >= EQ_BMP_H)
      return;
   int idx = py * EQ_BMP_W + px;
   uint dst = m_eq_pixels[idx];
   uint dr  = (dst >> 16) & 0xFF;
   uint dg  = (dst >> 8)  & 0xFF;
   uint db  =  dst        & 0xFF;
   uint a   = (uint)alpha;
   uint inv = 255 - a;
   uchar nr = (uchar)(((uint)r * a + dr * inv) / 255);
   uchar ng = (uchar)(((uint)g * a + dg * inv) / 255);
   uchar nb = (uchar)(((uint)b * a + db * inv) / 255);
   m_eq_pixels[idx] = EqMakeARGB(255, nr, ng, nb);
  }

void EqFillRect(int rx, int ry, int rw, int rh, uint argb)
  {
   for(int yy = ry; yy < ry + rh; yy++)
     {
      if(yy < 0 || yy >= EQ_BMP_H) continue;
      int row_off = yy * EQ_BMP_W;
      for(int xx = rx; xx < rx + rw; xx++)
        {
         if(xx < 0 || xx >= EQ_BMP_W) continue;
         m_eq_pixels[row_off + xx] = argb;
        }
     }
  }

void EqDrawRectOutline(int rx, int ry, int rw, int rh, uint argb)
  {
   for(int xx = rx; xx < rx + rw; xx++)
     {
      EqPutPixel(xx, ry, argb);
      EqPutPixel(xx, ry + rh - 1, argb);
     }
   for(int yy = ry; yy < ry + rh; yy++)
     {
      EqPutPixel(rx, yy, argb);
      EqPutPixel(rx + rw - 1, yy, argb);
     }
  }

void EqDrawHLineDashed(int x1, int x2, int py, uint argb, int dash, int gap)
  {
   int step = MathMax(1, dash + gap);
   for(int xx = x1; xx <= x2; xx += step)
     {
      int end_x = (int)MathMin((double)(xx + dash - 1), (double)x2);
      for(int dx = xx; dx <= end_x; dx++)
         EqPutPixel(dx, py, argb);
     }
  }

void EqDrawVLineDashed(int px, int y1, int y2, uint argb, int dash, int gap)
  {
   int step = MathMax(1, dash + gap);
   for(int yy = y1; yy <= y2; yy += step)
     {
      int end_y = (int)MathMin((double)(yy + dash - 1), (double)y2);
      for(int dy = yy; dy <= end_y; dy++)
         EqPutPixel(px, dy, argb);
     }
  }

void EqDrawLine(int x0, int y0, int x1, int y1, uint argb, int thickness)
  {
   int dx  = MathAbs(x1 - x0);
   int dy  = -MathAbs(y1 - y0);
   int sx  = (x0 < x1) ? 1 : -1;
   int sy  = (y0 < y1) ? 1 : -1;
   int err = dx + dy;

   while(true)
     {
      EqPutPixel(x0, y0, argb);
      if(thickness >= 2)
        {
         EqPutPixel(x0, y0 + 1, argb);
         EqPutPixel(x0 + 1, y0, argb);
        }
      if(x0 == x1 && y0 == y1)
         break;
      int e2 = 2 * err;
      if(e2 >= dy) { err += dy; x0 += sx; }
      if(e2 <= dx) { err += dx; y0 += sy; }
     }
  }

int EqValToY(double val, double v_min, double v_max, int plot_y, int plot_h)
  {
   double denom = MathMax(1e-6, v_max - v_min);
   double frac  = (val - v_min) / denom;
   if(frac < 0.0) frac = 0.0;
   if(frac > 1.0) frac = 1.0;
   return (plot_y + plot_h - (int)MathRound(frac * (double)plot_h));
  }

string FormatCompactMoney(double val)
  {
   double av = MathAbs(val);
   string sign = (val < 0.0) ? "-" : "";
   if(av >= 1000000.0)
      return StringFormat("%s$%.2fM", sign, av / 1000000.0);
   if(av >= 1000.0)
      return StringFormat("%s$%.1fk", sign, av / 1000.0);
   return StringFormat("%s$%.0f", sign, av);
  }

//+------------------------------------------------------------------+
//| Helper: All-Time Closed Stats (Profit Factor & Win Rate)         |
//+------------------------------------------------------------------+
void GetAllTimeStats(double &out_gp, double &out_gl, int &out_wins, int &out_losses)
  {
   out_gp = 0.0;
   out_gl = 0.0;
   out_wins = 0;
   out_losses = 0;

   int total = OrdersHistoryTotal();
   for(int i = total - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
         continue;

      double net = OrderProfit() + OrderSwap() + OrderCommission();
      if(net >= 0.0)
        {
         out_gp += net;
         out_wins++;
        }
      else
        {
         out_gl += MathAbs(net);
         out_losses++;
        }
     }
  }

//+------------------------------------------------------------------+
//| Helper: Today's Realized P/L and Win/Loss for EA Magic Range     |
//+------------------------------------------------------------------+
void GetTodayStats(double &out_profit, int &out_wins, int &out_losses)
  {
   out_profit = 0.0;
   out_wins = 0;
   out_losses = 0;
   datetime day_start = iTime(Symbol(), PERIOD_D1, 0);

   int total = OrdersHistoryTotal();
   for(int i = total - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderCloseTime() < day_start)
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int magic = OrderMagicNumber();
      if(magic < InpMagicNumber + 1 || magic > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
         continue;

      double net = OrderProfit() + OrderSwap() + OrderCommission();
      out_profit += net;
      if(net >= 0.0) out_wins++;
      else out_losses++;
     }
  }

//+------------------------------------------------------------------+
//| Helper: Get Live Status & Floating P/L for Strategy i            |
//+------------------------------------------------------------------+
void GetStrategyLiveStatus(int idx, string &out_label, color &out_clr, double &out_pl)
  {
   out_pl = 0.0;
   if(!m_strategies[idx].active)
     {
      out_label = "OFF";
      out_clr   = CLR_MUTED;
      return;
     }

   int magic = InpMagicNumber + m_strategies[idx].id;
   int pend_cnt = 0;
   bool has_pos = false;

   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;
      if(OrderSymbol() != Symbol() || OrderMagicNumber() != magic)
         continue;

      int type = OrderType();
      if(type <= OP_SELL)
        {
         has_pos = true;
         out_pl += OrderProfit() + OrderSwap() + OrderCommission();
         double open_p = OrderOpenPrice();
         double profit_pct = (type == OP_BUY) ? ((Bid - open_p) / open_p) * 100.0 : ((open_p - Ask) / open_p) * 100.0;

         if(-profit_pct >= m_strategies[idx].salvage_trigger_pct)
           { out_label = "SALV"; out_clr = CLR_ORANGE; }
         else if(profit_pct >= m_strategies[idx].trailing_trigger_pct)
           { out_label = "TRAIL"; out_clr = CLR_LIME; }
         else if(profit_pct >= m_strategies[idx].breakeven_trigger_pct)
           { out_label = "BE"; out_clr = CLR_CYAN; }
         else if(type == OP_BUY)
           { out_label = "BUY"; out_clr = CLR_POSITIVE; }
         else
           { out_label = "SELL"; out_clr = CLR_NEGATIVE; }
        }
      else
        {
         pend_cnt++;
        }
     }

   if(!has_pos)
     {
      if(pend_cnt > 0)
        {
         out_label = StringFormat("PEND(%d)", pend_cnt);
         out_clr   = CLR_WARNING;
        }
      else
        {
         out_label = "WAIT";
         out_clr   = InpPanelMutedColor;
        }
     }
  }

//+------------------------------------------------------------------+
//| Build Daily Profit Aggregates from Closed EA Trades              |
//| Groups closes by calendar date: DATE / LOT / PROFIT / GAIN / W-R |
//+------------------------------------------------------------------+
void BuildDailyProfitStats(bool force)
  {
   int      hist_total = OrdersHistoryTotal();
   datetime day0       = iTime(Symbol(), PERIOD_D1, 0);

   //--- Rebuild only when history or the trading day actually changed
   if(!force && m_pa_built && hist_total == m_pa_last_hist && day0 == m_pa_last_day)
      return;
   m_pa_last_hist = hist_total;
   m_pa_last_day  = day0;
   m_pa_built     = true;

   m_pa_day_count      = 0;
   m_pa_total_lots     = 0.0;
   m_pa_total_profit   = 0.0;
   m_pa_total_gain_pct = 0.0;
   m_pa_total_wins     = 0;
   m_pa_total_losses   = 0;
   ArrayResize(m_pa_days, 0);

   if(hist_total <= 0)
      return;

   datetime ctimes[];
   double   nets[];
   double   lots_arr[];
   int      dayids[];
   int      n = 0;
   double   net_all = 0.0;

   //--- 1) Collect every closed EA trade (symbol + magic range, real fills only)
   for(int i = 0; i < hist_total; i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int mg = OrderMagicNumber();
      if(mg < InpMagicNumber + 1 || mg > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
         continue;

      datetime ct = OrderCloseTime();
      if(ct <= 0)
         ct = OrderOpenTime();
      if(ct <= 0)
         continue;

      MqlDateTime td;
      TimeToStruct(ct, td);

      ArrayResize(ctimes,   n + 1);
      ArrayResize(nets,     n + 1);
      ArrayResize(lots_arr, n + 1);
      ArrayResize(dayids,   n + 1);

      ctimes[n]   = ct;
      nets[n]     = OrderProfit() + OrderSwap() + OrderCommission();
      lots_arr[n] = OrderLots();
      dayids[n]   = td.year * 10000 + td.mon * 100 + td.day;
      net_all    += nets[n];
      n++;
     }

   if(n <= 0)
      return;

   //--- 2) Insertion sort chronologically (ascending close time)
   for(int s = 1; s < n; s++)
     {
      datetime kt = ctimes[s];
      double   kn = nets[s];
      double   kl = lots_arr[s];
      int      kd = dayids[s];
      int      p  = s - 1;
      while(p >= 0 && ctimes[p] > kt)
        {
         ctimes[p + 1]   = ctimes[p];
         nets[p + 1]     = nets[p];
         lots_arr[p + 1] = lots_arr[p];
         dayids[p + 1]   = dayids[p];
         p--;
        }
      ctimes[p + 1]   = kt;
      nets[p + 1]     = kn;
      lots_arr[p + 1] = kl;
      dayids[p + 1]   = kd;
     }

   //--- 3) Aggregate per calendar day while walking the balance forward
   double running = AccountBalance() - net_all;
   double opening = (running > 0.0) ? running : AccountBalance();

   for(int k = 0; k < n; k++)
     {
      int idx = -1;
      for(int d = 0; d < m_pa_day_count; d++)
        {
         if(m_pa_days[d].day_id == dayids[k])
           {
            idx = d;
            break;
           }
        }

      if(idx < 0)
        {
         ArrayResize(m_pa_days, m_pa_day_count + 1);
         idx = m_pa_day_count;
         m_pa_days[idx].day_id        = dayids[k];
         m_pa_days[idx].lots          = 0.0;
         m_pa_days[idx].profit        = 0.0;
         m_pa_days[idx].gain_pct      = 0.0;
         m_pa_days[idx].start_balance = running;
         m_pa_days[idx].trades        = 0;
         m_pa_days[idx].wins          = 0;
         m_pa_days[idx].losses        = 0;
         m_pa_days[idx].win_rate      = 0.0;
         m_pa_day_count++;
        }

      m_pa_days[idx].lots   += lots_arr[k];
      m_pa_days[idx].profit += nets[k];
      m_pa_days[idx].trades++;
      if(nets[k] > 0.0)
         m_pa_days[idx].wins++;
      else
         if(nets[k] < 0.0)
            m_pa_days[idx].losses++;

      running += nets[k];
     }

   //--- 4) Finalize per-day GAIN % and W/R %, accumulate account totals
   for(int r = 0; r < m_pa_day_count; r++)
     {
      int trades = m_pa_days[r].trades;
      m_pa_days[r].win_rate = (trades > 0) ? (100.0 * (double)m_pa_days[r].wins / (double)trades) : 0.0;
      m_pa_days[r].gain_pct = (m_pa_days[r].start_balance > 0.0)
                              ? (m_pa_days[r].profit / m_pa_days[r].start_balance) * 100.0
                              : 0.0;

      m_pa_total_lots   += m_pa_days[r].lots;
      m_pa_total_profit += m_pa_days[r].profit;
      m_pa_total_wins   += m_pa_days[r].wins;
      m_pa_total_losses += m_pa_days[r].losses;
     }

   m_pa_total_gain_pct = (opening > 0.0) ? (m_pa_total_profit / opening) * 100.0 : 0.0;

   //--- 5) Reverse to newest-first (most recent trading day on top)
   for(int a = 0; a < m_pa_day_count / 2; a++)
     {
      int b = m_pa_day_count - 1 - a;
      int    tmp_id  = m_pa_days[a].day_id;
      int    tmp_tr  = m_pa_days[a].trades;
      double tmp_lt  = m_pa_days[a].lots;
      double tmp_pf  = m_pa_days[a].profit;
      double tmp_gp  = m_pa_days[a].gain_pct;
      double tmp_sb  = m_pa_days[a].start_balance;
      int    tmp_w   = m_pa_days[a].wins;
      int    tmp_l   = m_pa_days[a].losses;
      double tmp_wr  = m_pa_days[a].win_rate;

      m_pa_days[a].day_id        = m_pa_days[b].day_id;
      m_pa_days[a].trades        = m_pa_days[b].trades;
      m_pa_days[a].lots          = m_pa_days[b].lots;
      m_pa_days[a].profit        = m_pa_days[b].profit;
      m_pa_days[a].gain_pct      = m_pa_days[b].gain_pct;
      m_pa_days[a].start_balance = m_pa_days[b].start_balance;
      m_pa_days[a].wins          = m_pa_days[b].wins;
      m_pa_days[a].losses        = m_pa_days[b].losses;
      m_pa_days[a].win_rate      = m_pa_days[b].win_rate;

      m_pa_days[b].day_id        = tmp_id;
      m_pa_days[b].trades        = tmp_tr;
      m_pa_days[b].lots          = tmp_lt;
      m_pa_days[b].profit        = tmp_pf;
      m_pa_days[b].gain_pct      = tmp_gp;
      m_pa_days[b].start_balance = tmp_sb;
      m_pa_days[b].wins          = tmp_w;
      m_pa_days[b].losses        = tmp_l;
      m_pa_days[b].win_rate      = tmp_wr;
     }
  }

//+------------------------------------------------------------------+
//| Format a YYYYMMDD bucket id as YYYY.MM.DD                        |
//+------------------------------------------------------------------+
string PaDateString(int day_id)
  {
   int yyyy = day_id / 10000;
   int mm   = (day_id / 100) % 100;
   int dd   = day_id % 100;
   return StringFormat("%04d.%02d.%02d", yyyy, mm, dd);
  }

//+------------------------------------------------------------------+
//| Signed money label (+$12.34 / -$12.34 / $0.00)                   |
//+------------------------------------------------------------------+
string PaSigned(double v)
  {
   if(v > 0.0000001)  return "+$" + DoubleToString(v, 2);
   if(v < -0.0000001) return "-$" + DoubleToString(MathAbs(v), 2);
   return "$0.00";
  }

//+------------------------------------------------------------------+
//| Reset one period accumulator                                     |
//+------------------------------------------------------------------+
void PeriodStatReset(PeriodStat &s)
  {
   s.trades = 0;  s.wins = 0;   s.losses = 0;
   s.longs  = 0;  s.shorts = 0;
   s.net    = 0.0; s.gp = 0.0;  s.gl = 0.0;
   s.cum    = 0.0; s.peak = 0.0; s.dd = 0.0;
   s.best   = 0.0; s.worst = 0.0; s.lots = 0.0;
  }

//+------------------------------------------------------------------+
//| Fold one closed trade into a period accumulator                  |
//+------------------------------------------------------------------+
void PeriodStatAdd(PeriodStat &s, double net, int type, double lots)
  {
   s.trades++;
   s.lots += lots;
   if(type == OP_BUY)       s.longs++;
   else if(type == OP_SELL) s.shorts++;

   if(net > 0.0)      { s.wins++;   s.gp += net; }
   else if(net < 0.0) { s.losses++; s.gl += MathAbs(net); }

   s.net += net;
   s.cum += net;
   if(s.cum > s.peak) s.peak = s.cum;
   double dd_now = s.peak - s.cum;
   if(dd_now > s.dd) s.dd = dd_now;

   if(net > s.best)  s.best  = net;
   if(net < s.worst) s.worst = net;
  }

//+------------------------------------------------------------------+
//| Profit factor of a period accumulator                            |
//+------------------------------------------------------------------+
double PeriodPF(PeriodStat &s)
  {
   if(s.gl > 0.0000001)
      return s.gp / s.gl;
   return (s.gp > 0.0) ? 99.99 : 0.0;
  }

//+------------------------------------------------------------------+
//| Build TODAY / WEEK / MONTH / TOTAL aggregates from closed trades |
//| Each bucket holds: trades, W/L, PF, LONG/SHORT, NET, MAX DD       |
//+------------------------------------------------------------------+
void BuildPeriodStats(bool force)
  {
   int      hist_total = OrdersHistoryTotal();
   datetime day0       = iTime(Symbol(), PERIOD_D1, 0);
   if(day0 <= 0)
      day0 = (datetime)((long)(TimeCurrent() / 86400) * 86400);

   if(!force && m_pp_built && hist_total == m_pp_hist && day0 == m_pp_day)
      return;
   m_pp_hist  = hist_total;
   m_pp_day   = day0;
   m_pp_built = true;

   for(int q = 0; q < PA_PERIODS; q++)
      PeriodStatReset(m_pa_period[q]);

   if(hist_total <= 0)
      return;

   MqlDateTime td;
   TimeToStruct(day0, td);
   int      dow  = td.day_of_week;                       // 0=Sun .. 6=Sat
   int      back = (dow == 0) ? 6 : (dow - 1);           // Monday-based week
   datetime wk0  = (datetime)((long)day0 - (long)(back * 86400));
   datetime mo0  = (datetime)((long)day0 - (long)((td.day - 1) * 86400));

   datetime ctimes[];
   double   nets[];
   double   lots_a[];
   int      typs[];
   int      n = 0;

   for(int i = 0; i < hist_total; i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;
      if(OrderSymbol() != Symbol())
         continue;
      int mg = OrderMagicNumber();
      if(mg < InpMagicNumber + 1 || mg > InpMagicNumber + 9)
         continue;
      if(OrderType() > OP_SELL)
         continue;

      datetime ct = OrderCloseTime();
      if(ct <= 0)
         ct = OrderOpenTime();
      if(ct <= 0)
         continue;

      ArrayResize(ctimes, n + 1);
      ArrayResize(nets,   n + 1);
      ArrayResize(lots_a, n + 1);
      ArrayResize(typs,   n + 1);
      ctimes[n] = ct;
      nets[n]   = OrderProfit() + OrderSwap() + OrderCommission();
      lots_a[n] = OrderLots();
      typs[n]   = OrderType();
      n++;
     }

   if(n <= 0)
      return;

   //--- chronological order (required for the intra-period drawdown walk)
   for(int s2 = 1; s2 < n; s2++)
     {
      datetime kt = ctimes[s2];
      double   kn = nets[s2];
      double   kl = lots_a[s2];
      int      ky = typs[s2];
      int      pp = s2 - 1;
      while(pp >= 0 && ctimes[pp] > kt)
        {
         ctimes[pp + 1] = ctimes[pp];
         nets[pp + 1]   = nets[pp];
         lots_a[pp + 1] = lots_a[pp];
         typs[pp + 1]   = typs[pp];
         pp--;
        }
      ctimes[pp + 1] = kt;
      nets[pp + 1]   = kn;
      lots_a[pp + 1] = kl;
      typs[pp + 1]   = ky;
     }

   for(int k = 0; k < n; k++)
     {
      PeriodStatAdd(m_pa_period[3], nets[k], typs[k], lots_a[k]);   // TOTAL
      if(ctimes[k] >= mo0) PeriodStatAdd(m_pa_period[2], nets[k], typs[k], lots_a[k]);   // MONTH
      if(ctimes[k] >= wk0) PeriodStatAdd(m_pa_period[1], nets[k], typs[k], lots_a[k]);   // WEEK
      if(ctimes[k] >= day0)
         PeriodStatAdd(m_pa_period[0], nets[k], typs[k], lots_a[k]);                     // TODAY
     }
  }

//+------------------------------------------------------------------+
//| Top-Right Profit Analyser Tracker (Solid Raised + Violet Neon)   |
//| DATE | LOT | PROFIT | GAIN | W/R — daily closed-trade breakdown  |
//+------------------------------------------------------------------+
void RenderProfitAnalyserPanel()
  {
   BuildDailyProfitStats(false);

   int chart_w = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int chart_h = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(chart_w <= 0) chart_w = 1280;
   if(chart_h <= 0) chart_h = 760;

   //--- BUILD 5.25: the analyser is the right column of the shared layout.
   //--- It starts at the top of the chart and stops on the SAME bottom line as
   //--- the main panel and the equity panel -> overlap is geometrically impossible.
   LayoutEnsure();
   int pw = m_lay_pa_w;
   int px = m_lay_pa_x;
   int py = InpPaPanelY;
   if(py < 0) py = 0;

   if(pw < 340 || m_lay_pa_h <= 0)
     {
      ObjectsDeleteAll(0, GUI_PA_PREFIX);
      return;
     }

   bool skin_pa = (InpUseImageSkin && pw == PA_PANEL_W);

   int ph    = m_lay_pa_h;
   if(py + ph > m_lay_bot)                        // never past the shared bottom line
      ph = m_lay_bot - py;
   //--- geometry signature: resize / tier change / skin switch wipes the panel
   //--- first, otherwise an old (and differently sized) copy stays on screen
   string pa_sig = StringFormat("%d_%d_%d_%d_%d_%d", px, py, pw, ph, skin_pa ? 1 : 0, m_pa_minimized ? 1 : 0);
   if(pa_sig != m_sig_pa)
     {
      ObjectsDeleteAll(0, GUI_PA_PREFIX);
      m_sig_pa = pa_sig;
     }
   int rows  = m_lay_pa_rows;
   double pitch = m_lay_pa_pitch;
   int foot_y   = py + ph - PA_FOOT_H;
   int avail    = ph;

   //--- Minimized title bar
   if(m_pa_minimized)
     {
      if(avail < 20)
        {
         ObjectsDeleteAll(0, GUI_PA_PREFIX);
         return;
        }
      ObjectsDeleteAll(0, GUI_PA_PREFIX + "SkinBody");
      ObjectDelete(0, GUI_PA_PREFIX + "SkinFoot");
      if(skin_pa)
        {
         SkinCleanOnce();
         SkinImage(GUI_PA_PREFIX + "SkinBg", px, py, pw, 34, SkinPath("pa_min.png"));
         ObjectDelete(0, GUI_PA_PREFIX + "Title");
        }
      else
        {
         CreateNeonHalo(GUI_PA_PREFIX, px, py, pw, 34, CLR_NEON_VIO, CLR_NEON_VIO_MID, CLR_NEON_VIO_DIM);
         CreateOrUpdateRect(GUI_PA_PREFIX + "Bg", px, py, pw, 34, InpPanelBgColor, CLR_NEON_VIO_MID);
         CreateOrUpdateRect(GUI_PA_PREFIX + "AccentTop", px, py, pw, 3, CLR_NEON_VIO, CLR_NEON_VIO);
         CreateOrUpdateText(GUI_PA_PREFIX + "Title", "PROFIT ANALYSER", px + 12, py + 10, CLR_WHITE, 9, true, "Segoe UI");
        }
      color tot_clr_min = (m_pa_total_profit >= 0.0) ? CLR_POSITIVE : CLR_NEGATIVE;
      CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "MiniTot", StringFormat("%s$%.2f | %dD", (m_pa_total_profit >= 0.0 ? "+" : "-"), MathAbs(m_pa_total_profit), m_pa_day_count), px + pw - 42, py + 10, tot_clr_min, 8, true, "Consolas", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateButtonEx(GUI_PA_PREFIX + "BtnPaMin", "+", px + pw - 30, py + 7, 22, 20, CLR_BTN_BG, InpPanelTextColor, CLR_NEON_VIO_MID, 10);
      return;
     }

   //--- BUILD 5.25: no fixed 5 rows any more - as many days as the column holds
   bool stats_ok = InpPaShowPeriodStats;
   if(stats_ok)
      BuildPeriodStats(false);

   //--- Panel frame + neon halo (vector) or baked skin bitmap
   if(skin_pa)
     {
      SkinCleanOnce();
      SkinImage(GUI_PA_PREFIX + "SkinBg", px, py, pw, PA_HEAD_H, SkinPath("pa_head"));
      int by = py + PA_HEAD_H;
      int t  = 0;
      while(by < foot_y - 6 && t < 40)
        {
         int th = (int)MathMin((double)PA_BODY_TILE, (double)(foot_y - by));
         SkinImage(StringFormat("%sSkinBody%d", GUI_PA_PREFIX, t), px, by, pw, th, SkinPath("pa_body"));
         by += th;
         t++;
        }
      for(int z = t; z < 40; z++)
         ObjectDelete(0, StringFormat("%sSkinBody%d", GUI_PA_PREFIX, z));
      SkinImage(GUI_PA_PREFIX + "SkinFoot", px, foot_y, pw, PA_FOOT_H, SkinPath("pa_foot"));
      ObjectDelete(0, GUI_PA_PREFIX + "Title");
      ObjectDelete(0, GUI_PA_PREFIX + "Sub");
     }
   else
     {
      CreateNeonHalo(GUI_PA_PREFIX, px, py, pw, ph, CLR_NEON_VIO, CLR_NEON_VIO_MID, CLR_NEON_VIO_DIM);
      CreateOrUpdateRect(GUI_PA_PREFIX + "Bg", px, py, pw, ph, InpPanelBgColor, CLR_NEON_VIO_MID);
      CreateOrUpdateRect(GUI_PA_PREFIX + "AccentTop", px, py, pw, 3, CLR_NEON_VIO, CLR_NEON_VIO);

      //--- Header
      CreateOrUpdateText(GUI_PA_PREFIX + "Title", "PROFIT ANALYSER", px + 12, py + 10, CLR_WHITE, 9, true, "Segoe UI");
     }
   CreateOrUpdateText(GUI_PA_PREFIX + "Sub", StringFormat("LAST %d TRADING DAYS  |  NEWEST FIRST", rows),
                      px + (skin_pa ? 33 : 12), py + (skin_pa ? 24 : 22), InpPanelMutedColor, 7, false, "Consolas");
   color hdr_tot_clr = (m_pa_total_profit >= 0.0) ? CLR_POSITIVE : CLR_NEGATIVE;
   CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "HdrTot", StringFormat("ALL TIME %s$%.2f (%+.2f%%)", (m_pa_total_profit >= 0.0 ? "+" : "-"), MathAbs(m_pa_total_profit), m_pa_total_gain_pct), px + pw - 42, py + 11, hdr_tot_clr, 8, true, "Consolas", ANCHOR_RIGHT_UPPER);
   CreateOrUpdateButtonEx(GUI_PA_PREFIX + "BtnPaMin", "-", px + pw - 30, py + 8, 22, 18, CLR_BTN_BG, InpPanelTextColor, CLR_NEON_VIO_MID, 9);

   //--- Column header strip
   int cw_l = px + 10;
   int cw_w = pw - 20;
   int colh_y = py + 38;
   //--- BUILD 5.25: columns are proportional, so the analyser also works when
   //--- a 1366x768 laptop forces it to narrow (tier B) instead of 566 px.
   int cw2 = pw - 20;
   int cx_lot  = px + 10 + (int)MathRound((double)cw2 * 0.23077);
   int cx_trd  = px + 10 + (int)MathRound((double)cw2 * 0.33700);
   int cx_pt   = px + 10 + (int)MathRound((double)cw2 * 0.46886);
   int cx_pnl  = px + 10 + (int)MathRound((double)cw2 * 0.65201);
   int cx_gain = px + 10 + (int)MathRound((double)cw2 * 0.82784);
   int cx_wr   = px + 10 + (int)MathRound((double)cw2 * 0.99267);
   if(!skin_pa)
     {
      CreateOrUpdateRect(GUI_PA_PREFIX + "ColHdr", cw_l, colh_y, cw_w, 18, CLR_CARD2, CLR_BORDER);
      CreateOrUpdateText(GUI_PA_PREFIX + "ColDate",   "DATE",    px + 18,  colh_y + 4, CLR_NEON_VIO, 7, true, "Segoe UI");
      CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "ColLot",  "LOT",    cx_lot,  colh_y + 4, CLR_NEON_VIO, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "ColTrd",  "TRADES", cx_trd,  colh_y + 4, CLR_NEON_VIO, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "ColPt",   "$/TRADE", cx_pt,  colh_y + 4, CLR_NEON_VIO, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "ColPnl",  "PROFIT",  cx_pnl, colh_y + 4, CLR_NEON_VIO, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "ColGain", "GAIN",    cx_gain,colh_y + 4, CLR_NEON_VIO, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "ColWr",   "W/R",     cx_wr,  colh_y + 4, CLR_NEON_VIO, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
     }

   //--- Daily rows: index 0 = current/newest day, index 1..4 = previous trading days
   int row_y = py + PA_HEAD_H;
   double d5_lots   = 0.0;
   double d5_profit = 0.0;
   int    d5_trades = 0;
   int    d5_wins   = 0;
   int    d5_losses = 0;

   MqlDateTime now_td;
   TimeToStruct(TimeCurrent(), now_td);
   int today_id = now_td.year * 10000 + now_td.mon * 100 + now_td.day;

   for(int r = 0; r < rows; r++)
     {
      int idx = r;
      string row_prefix = StringFormat("%sRow%d", GUI_PA_PREFIX, r);
      int ry = row_y + (int)MathRound((double)r * pitch);

      if(idx >= m_pa_day_count)
        {
         if(!skin_pa)
            CreateOrUpdateRect(row_prefix + "_Bg", cw_l, ry, cw_w, 22, InpPanelBgColor, C'32,38,54');
         else
            ObjectDelete(0, row_prefix + "_Bg");
         ObjectDelete(0, row_prefix + "_Mark");
         CreateOrUpdateText(row_prefix + "_Txt", "-", px + 18, ry + 5, C'52,60,78', 8, false, "Consolas");
         ObjectDelete(0, row_prefix + "_Date");
         ObjectDelete(0, row_prefix + "_Lot");
         ObjectDelete(0, row_prefix + "_Trd");
         ObjectDelete(0, row_prefix + "_Pt");
         ObjectDelete(0, row_prefix + "_Pnl");
         ObjectDelete(0, row_prefix + "_Gain");
         ObjectDelete(0, row_prefix + "_Wr");
         continue;
        }

      color row_bg   = ((r % 2) == 0) ? CLR_CARD2 : CLR_ROW_ALT;
      color pnl_clr  = (m_pa_days[idx].profit > 0.001) ? CLR_POSITIVE : (m_pa_days[idx].profit < -0.001 ? CLR_NEGATIVE : InpPanelMutedColor);
      color gain_clr = (m_pa_days[idx].gain_pct > 0.001) ? CLR_POSITIVE : (m_pa_days[idx].gain_pct < -0.001 ? CLR_NEGATIVE : InpPanelMutedColor);
      color wr_clr   = (m_pa_days[idx].win_rate >= 50.0) ? CLR_POSITIVE : CLR_WARNING;
      bool  is_today = (m_pa_days[idx].day_id == today_id);
      double per_trd = (m_pa_days[idx].trades > 0) ? (m_pa_days[idx].profit / (double)m_pa_days[idx].trades) : 0.0;
      color  pt_clr  = (per_trd > 0.001) ? CLR_POSITIVE : (per_trd < -0.001 ? CLR_NEGATIVE : InpPanelMutedColor);

      d5_lots   += m_pa_days[idx].lots;
      d5_profit += m_pa_days[idx].profit;
      d5_trades += m_pa_days[idx].trades;
      d5_wins   += m_pa_days[idx].wins;
      d5_losses += m_pa_days[idx].losses;

      if(skin_pa)
        {
         ObjectDelete(0, row_prefix + "_Bg");
         SkinImage(row_prefix + "_Bg", cw_l, ry, cw_w, 22, SkinPath(is_today ? "pa_row_today" : "pa_row"));
        }
      else
        {
         CreateOrUpdateRect(row_prefix + "_Bg", cw_l, ry, cw_w, 22, row_bg, is_today ? CLR_NEON_VIO_MID : C'36,44,62');
        }
      if(is_today)
         CreateOrUpdateRect(row_prefix + "_Mark", cw_l, ry, 2, 22, CLR_NEON_VIO, CLR_NEON_VIO);
      else
         ObjectDelete(0, row_prefix + "_Mark");

      string row_date = PaDateString(m_pa_days[idx].day_id);
      if(pw < 470) row_date = StringSubstr(row_date, 5);   // narrow column: MM.DD only
      CreateOrUpdateText(row_prefix + "_Date", row_date, px + 18, ry + 5, is_today ? CLR_WHITE : InpPanelTextColor, 8, is_today, "Consolas");
      CreateOrUpdateTextAnchored(row_prefix + "_Lot", StringFormat("%.2f", m_pa_days[idx].lots), cx_lot, ry + 5, InpPanelTextColor, 8, false, "Consolas", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateTextAnchored(row_prefix + "_Trd", IntegerToString(m_pa_days[idx].trades), cx_trd, ry + 5, InpPanelTextColor, 8, false, "Consolas", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateTextAnchored(row_prefix + "_Pt",  StringFormat("%s%.2f", (per_trd >= 0.0 ? "+$" : "-$"), MathAbs(per_trd)), cx_pt, ry + 5, pt_clr, 8, false, "Consolas", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateTextAnchored(row_prefix + "_Pnl", StringFormat("%s$%.2f", (m_pa_days[idx].profit >= 0.0 ? "+" : "-"), MathAbs(m_pa_days[idx].profit)), cx_pnl, ry + 5, pnl_clr, 8, true, "Consolas", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateTextAnchored(row_prefix + "_Gain", StringFormat("%+.2f%%", m_pa_days[idx].gain_pct), cx_gain, ry + 5, gain_clr, 8, false, "Consolas", ANCHOR_RIGHT_UPPER);
      CreateOrUpdateTextAnchored(row_prefix + "_Wr", StringFormat("%.0f%%", m_pa_days[idx].win_rate), cx_wr, ry + 5, wr_clr, 8, true, "Consolas", ANCHOR_RIGHT_UPPER);
     }

   //--- BUILD 5.25: wipe row objects left over from a taller panel
   for(int rx = rows; rx < 31; rx++)
     {
      string rp = StringFormat("%sRow%d", GUI_PA_PREFIX, rx);
      ObjectsDeleteAll(0, rp);
     }

   //--- SUMMARY STRIP: NET / TRADES / $ PER TRADE / W-R / LOT
   int sum_y  = foot_y + 6;
   int sum_w  = pw - 20;
   if(!skin_pa)   // the card itself is baked into pa_foot.bmp
      CreateOrUpdateRect(GUI_PA_PREFIX + "SumBg", cw_l, sum_y, sum_w, 40, CLR_CARD2, CLR_BORDER);

   int q_w = sum_w / 5;
   int shown_days  = (m_pa_day_count < rows) ? m_pa_day_count : rows;
   int last_idx    = (shown_days > 0) ? (shown_days - 1) : 0;
   double d5_base  = (shown_days > 0) ? m_pa_days[last_idx].start_balance : 0.0;
   double d5_gain  = (d5_base > 0.0) ? (d5_profit / d5_base) * 100.0 : 0.0;
   double d5_wr    = (d5_trades > 0) ? (100.0 * (double)d5_wins / (double)d5_trades) : 0.0;
   double d5_pt    = (d5_trades > 0) ? (d5_profit / (double)d5_trades) : 0.0;

   color d5_clr     = (d5_profit > 0.001) ? CLR_POSITIVE : (d5_profit < -0.001 ? CLR_NEGATIVE : InpPanelMutedColor);
   color d5_ptclr   = (d5_pt > 0.001) ? CLR_POSITIVE : (d5_pt < -0.001 ? CLR_NEGATIVE : InpPanelMutedColor);

   if(!skin_pa)
     {
      for(int q = 0; q < 5; q++)
        {
         int qx = cw_l + q * q_w;
         if(q > 0)
            CreateOrUpdateRect(StringFormat("%sSumDiv%d", GUI_PA_PREFIX, q), qx, sum_y + 6, 1, 28, CLR_BORDER, CLR_BORDER);
        }
     }
   //--- BUILD 5.25: labels follow the real number of days on screen (5.24 was hard-coded 5D)
   CreateOrUpdateText(GUI_PA_PREFIX + "SumL1", StringFormat("%dD NET",     shown_days), cw_l + 10, sum_y + 5, InpPanelMutedColor, 7, true, "Segoe UI");
   CreateOrUpdateText(GUI_PA_PREFIX + "SumL2", StringFormat("%dD TRADES",  shown_days), cw_l + q_w + 10, sum_y + 5, InpPanelMutedColor, 7, true, "Segoe UI");
   CreateOrUpdateText(GUI_PA_PREFIX + "SumL3", StringFormat("%dD $/TRADE", shown_days), cw_l + 2 * q_w + 10, sum_y + 5, InpPanelMutedColor, 7, true, "Segoe UI");
   CreateOrUpdateText(GUI_PA_PREFIX + "SumL4", StringFormat("%dD W/R",     shown_days), cw_l + 3 * q_w + 10, sum_y + 5, InpPanelMutedColor, 7, true, "Segoe UI");
   CreateOrUpdateText(GUI_PA_PREFIX + "SumL5", StringFormat("%dD LOT",     shown_days), cw_l + 4 * q_w + 10, sum_y + 5, InpPanelMutedColor, 7, true, "Segoe UI");

   CreateOrUpdateText(GUI_PA_PREFIX + "SumV1", PaSigned(d5_profit), cw_l + 10, sum_y + 19, d5_clr, 9, true, "Consolas");
   CreateOrUpdateText(GUI_PA_PREFIX + "SumV2", IntegerToString(d5_trades), cw_l + q_w + 10, sum_y + 19, CLR_WHITE, 9, true, "Consolas");
   CreateOrUpdateText(GUI_PA_PREFIX + "SumV3", PaSigned(d5_pt), cw_l + 2 * q_w + 10, sum_y + 19, d5_ptclr, 9, true, "Consolas");
   CreateOrUpdateText(GUI_PA_PREFIX + "SumV4", StringFormat("%.0f%% %dW", d5_wr, d5_wins), cw_l + 3 * q_w + 10, sum_y + 19, (d5_wr >= 50.0 ? CLR_POSITIVE : CLR_WARNING), 9, true, "Consolas");
   CreateOrUpdateText(GUI_PA_PREFIX + "SumV5", StringFormat("%.2f", d5_lots), cw_l + 4 * q_w + 10, sum_y + 19, CLR_WHITE, 9, true, "Consolas");

   //--- PERIOD ANALYTICS: TODAY / WEEK / MONTH / TOTAL
   int note_y = sum_y + 46;
   if(stats_ok)
     {
      int an_y = sum_y + 46;
      if(!skin_pa)
        {
         CreateOrUpdateRect(GUI_PA_PREFIX + "AnBg", cw_l, an_y, sum_w, PA_AN_BLOCK_H, CLR_CARD2, CLR_BORDER);
         CreateOrUpdateRect(GUI_PA_PREFIX + "AnTop", cw_l, an_y, sum_w, 2, CLR_NEON_VIO, CLR_NEON_VIO);
         CreateOrUpdateText(GUI_PA_PREFIX + "AnTitle", "PERIOD ANALYTICS  (CLOSED EA TRADES)", cw_l + 10, an_y + 6, CLR_NEON_VIO, 7, true, "Segoe UI");
        }

      int a_net = cw_l + (int)(sum_w * 0.36);
      int a_trd = cw_l + (int)(sum_w * 0.48);
      int a_wl  = cw_l + (int)(sum_w * 0.60);
      int a_pf  = cw_l + (int)(sum_w * 0.70);
      int a_ls  = cw_l + (int)(sum_w * 0.82);
      int a_dd  = cw_l + sum_w - 8;

      int ah_y = an_y + 20;
      if(!skin_pa)
        {
         CreateOrUpdateText(GUI_PA_PREFIX + "AnH0", "PERIOD", cw_l + 10, ah_y, InpPanelMutedColor, 7, true, "Segoe UI");
         CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "AnH1", "NET",     a_net, ah_y, InpPanelMutedColor, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
         CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "AnH2", "TRADES",  a_trd, ah_y, InpPanelMutedColor, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
         CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "AnH3", "W/L",     a_wl,  ah_y, InpPanelMutedColor, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
         CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "AnH4", "PF",      a_pf,  ah_y, InpPanelMutedColor, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
         CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "AnH5", (sum_w < 470 ? "L/S" : "LONG/SHORT"), a_ls, ah_y, InpPanelMutedColor, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
         CreateOrUpdateTextAnchored(GUI_PA_PREFIX + "AnH6", "MAX DD",  a_dd,  ah_y, InpPanelMutedColor, 7, true, "Segoe UI", ANCHOR_RIGHT_UPPER);
        }

      string an_lab[PA_PERIODS] = {"TODAY", "THIS WEEK", "THIS MONTH", "TOTAL"};
      for(int a = 0; a < PA_PERIODS; a++)
        {
         string ap   = StringFormat("%sAn%d_", GUI_PA_PREFIX, a);
         int    ay   = ah_y + 14 + a * 17;
         bool   is_t = (a == 3);

         if(!skin_pa)
            CreateOrUpdateRect(ap + "Bg", cw_l + 4, ay - 1, sum_w - 8, 16, ((a % 2) == 0) ? CLR_ROW_ALT : CLR_CARD2, ((a % 2) == 0) ? CLR_ROW_ALT : CLR_CARD2);
         else
            ObjectDelete(0, ap + "Bg");

         color net_c = (m_pa_period[a].net > 0.001) ? CLR_POSITIVE : (m_pa_period[a].net < -0.001 ? CLR_NEGATIVE : InpPanelMutedColor);
         double pf_v = PeriodPF(m_pa_period[a]);
         color  pf_c = (pf_v >= 1.5) ? CLR_POSITIVE : ((pf_v >= 1.0) ? CLR_WARNING : CLR_NEGATIVE);
         string pf_s = (m_pa_period[a].gl > 0.0000001 || m_pa_period[a].gp > 0.0) ? DoubleToString(pf_v, 2) : "-";

         CreateOrUpdateText(ap + "L", an_lab[a], cw_l + 10, ay + 1, is_t ? CLR_WHITE : InpPanelTextColor, 8, is_t, "Segoe UI");
         CreateOrUpdateTextAnchored(ap + "Net", PaSigned(m_pa_period[a].net), a_net, ay + 1, net_c, 8, true, "Consolas", ANCHOR_RIGHT_UPPER);
         CreateOrUpdateTextAnchored(ap + "Trd", IntegerToString(m_pa_period[a].trades), a_trd, ay + 1, InpPanelTextColor, 8, false, "Consolas", ANCHOR_RIGHT_UPPER);
         CreateOrUpdateTextAnchored(ap + "Wl",  StringFormat("%d/%d", m_pa_period[a].wins, m_pa_period[a].losses), a_wl, ay + 1, (m_pa_period[a].wins >= m_pa_period[a].losses ? CLR_POSITIVE : CLR_WARNING), 8, false, "Consolas", ANCHOR_RIGHT_UPPER);
         CreateOrUpdateTextAnchored(ap + "Pf",  pf_s, a_pf, ay + 1, pf_c, 8, true, "Consolas", ANCHOR_RIGHT_UPPER);
         CreateOrUpdateTextAnchored(ap + "Ls",  StringFormat("%d/%d", m_pa_period[a].longs, m_pa_period[a].shorts), a_ls, ay + 1, InpPanelTextColor, 8, false, "Consolas", ANCHOR_RIGHT_UPPER);
         CreateOrUpdateTextAnchored(ap + "Dd",  (m_pa_period[a].dd > 0.0000001 ? "-$" + DoubleToString(m_pa_period[a].dd, 2) : "$0.00"), a_dd, ay + 1, (m_pa_period[a].dd > 0.0000001 ? CLR_NEGATIVE : InpPanelMutedColor), 8, false, "Consolas", ANCHOR_RIGHT_UPPER);
        }

      note_y = an_y + PA_AN_BLOCK_H + 4;
     }

   //--- Footer note (no paging: the last 5 trading days are always on screen)
   ObjectDelete(0, GUI_PA_PREFIX + "PageTxt");
   ObjectDelete(0, GUI_PA_PREFIX + "BtnPaPrev");
   ObjectDelete(0, GUI_PA_PREFIX + "BtnPaNext");
   CreateOrUpdateText(GUI_PA_PREFIX + "FootNote", StringFormat("5D GAIN %+.2f%%  |  W/L %d/%d  |  SHOWING %d OF %d DAYS  |  CLOSED EA TRADES", d5_gain, d5_wins, d5_losses, shown_days, m_pa_day_count), cw_l + 4, note_y + 3, InpPanelMutedColor, 7, false, "Consolas");
  }

//+------------------------------------------------------------------+
//| Timeframe short label (M1 .. MN1)                                |
//+------------------------------------------------------------------+
string X9PeriodLabel()
  {
   switch(Period())
     {
      case PERIOD_M1:  return "M1";
      case PERIOD_M5:  return "M5";
      case PERIOD_M15: return "M15";
      case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";
      case PERIOD_H4:  return "H4";
      case PERIOD_D1:  return "D1";
      case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN";
     }
   return "TF";
  }

//+------------------------------------------------------------------+
//| Candle Countdown: solid raised box riding the current candle     |
//| Sits to the RIGHT of the live bar, refreshes every second, and   |
//| follows the candle automatically when a new bar opens.           |
//+------------------------------------------------------------------+
void RenderCandleCountdown()
  {
   if(!InpShowCandleCountdown || IsOptimization() || (IsTesting() && !IsVisualMode()))
     {
      ObjectsDeleteAll(0, CD_PREFIX);
      return;
     }

   datetime bt = iTime(Symbol(), Period(), 0);
   if(bt <= 0)
     {
      ObjectsDeleteAll(0, CD_PREFIX);
      return;
     }

   int period_s = PeriodSeconds();
   if(period_s <= 0)
      period_s = 60;
   int elapsed = (int)(TimeCurrent() - bt);
   if(elapsed < 0)          elapsed = 0;
   if(elapsed > period_s)   elapsed = period_s;
   int left = period_s - elapsed;

   string left_txt;
   if(period_s >= 3600)
      left_txt = StringFormat("%02d:%02d:%02d", left / 3600, (left % 3600) / 60, left % 60);
   else
      left_txt = StringFormat("%02d:%02d", left / 60, left % 60);

   //--- BUILD 5.25: the card is glued to the LIVE PRICE LINE (Bid), not the candle body
   double pr = Bid;
   if(pr <= 0.0)
     {
      double hi = iHigh(Symbol(), Period(), 0);
      double lo = iLow(Symbol(), Period(), 0);
      pr = (hi + lo) / 2.0;
     }

   int xs = 0, ys = 0;
   if(!ChartTimePriceToXY(0, 0, TimeCurrent(), pr, xs, ys))
     {
      ObjectsDeleteAll(0, CD_PREFIX);
      return;
     }

   int chart_w = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int chart_h = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(chart_w <= 0) chart_w = 1280;
   if(chart_h <= 0) chart_h = 760;
   LayoutEnsure();

   //--- price line is off screen: nothing to follow
   if(xs < 0 || xs > chart_w)
     {
      ObjectsDeleteAll(0, CD_PREFIX);
      return;
     }

   int bw = 118;
   int bh = 34;

   //--- keep the card inside the free chart strip: main panel on the left, PA on the right
   bool tier_c    = (m_lay_pa_w > 0 && m_lay_pa_x <= m_lay_eq_x + 4);
   int left_lim   = InpPanelX + 402 + 14;
   int right_lim  = chart_w - 10;
   if(tier_c)
     {
      //--- analyser owns the whole top strip: use the free window right of the EQ card
      left_lim = m_lay_eq_x + EQ_PANEL_W + 10;
      if(left_lim + bw + 8 > chart_w) left_lim = InpPanelX + 402 + 14;
     }
   else if(m_lay_pa_w >= 340)
      right_lim = m_lay_pa_x - 10;
   if(right_lim < left_lim + bw + 8) right_lim = chart_w - 10;

   //--- sit at the right edge of the free strip (the live price itself is often
   //--- hidden behind the analyser column once the chart is scrolled forward)
   int bx = xs + 12;
   if(bx + bw > right_lim) bx = right_lim - bw;
   if(bx < left_lim)       bx = left_lim;
   if(bx + bw > right_lim) bx = right_lim - bw;
   if(bx < 4)              bx = 4;

   //--- vertical: follow the price line, never cover the equity panel
   int target = ys - bh / 2;
   if(bx < m_lay_eq_x + EQ_PANEL_W + 8 && target + bh > m_lay_eq_y - 6)
      target = m_lay_eq_y - bh - 6;
   if(target < 34)                target = 34;
   if(target > m_lay_bot - bh - 8) target = m_lay_bot - bh - 8;
   if(tier_c && target < m_lay_pa_h + 8) target = m_lay_pa_h + 8;   // never hide under the analyser

   //--- smooth interpolation so the card glides with the price instead of snapping
   if(m_cd_y < -100.0) m_cd_y = (double)target;
   m_cd_y += ((double)target - m_cd_y) * 0.45;
   if(MathAbs((double)target - m_cd_y) < 0.6) m_cd_y = (double)target;
   int by = (int)MathRound(m_cd_y);

   bool  hot = (left <= 60);
   color acc = hot ? CLR_NEGATIVE : InpCountdownTextColor;
   color bg  = InpCountdownBgColor;

   CreateOrUpdateRect(CD_PREFIX + "Shadow", bx + 3, by + 3, bw, bh, C'8,10,16', C'8,10,16');
   CreateOrUpdateRect(CD_PREFIX + "Box",    bx, by, bw, bh, bg, acc);
   CreateOrUpdateRect(CD_PREFIX + "Top",    bx, by, bw, 2, acc, acc);
   CreateOrUpdateRect(CD_PREFIX + "Prog",   bx, by + bh - 3, 2, 3, acc, acc);
   //--- price line marker: a short tick on the left edge of the card
   CreateOrUpdateRect(CD_PREFIX + "Pin",    bx - 6, by + bh / 2 - 1, 6, 2, acc, acc);
   //--- leader: ties the card to the live price line even when the price is off-screen
   int lead_x0 = bx + bw + 2;
   int lead_x1 = (int)MathMin((double)(right_lim + 12), (double)(xs + 6));
   if(xs > bx + bw && lead_x1 > lead_x0 + 3)
      CreateOrUpdateRect(CD_PREFIX + "Lead", lead_x0, by + bh / 2, lead_x1 - lead_x0, 1, acc, acc);
   else
      ObjectDelete(0, CD_PREFIX + "Lead");

   int prog_w = (int)MathRound((double)bw * (double)elapsed / (double)period_s);
   if(prog_w < 2)   prog_w = 2;
   if(prog_w > bw)  prog_w = bw;
   ObjectSetInteger(0, CD_PREFIX + "Prog", OBJPROP_XSIZE, prog_w);

   CreateOrUpdateText(CD_PREFIX + "Per",  X9PeriodLabel() + " CLOSE", bx + 8, by + 4, InpPanelMutedColor, 7, true, "Consolas");
   CreateOrUpdateText(CD_PREFIX + "Time", left_txt,        bx + 8, by + 15, acc, 10, true, "Consolas");
  }

//+------------------------------------------------------------------+
//| HTML BACKTEST REPORT (native MQL4, offline, self-contained)      |
//| Auto-written when the Strategy Tester finishes.                  |
//| Inline CSS + inline SVG: equity graph, drawdown graph, donut     |
//| win-rate circle, bars by strategy / hour / weekday, monthly map. |
//+------------------------------------------------------------------+

//--- Small formatting helpers
string RepHex2(int v)
  {
   string digits = "0123456789abcdef";
   if(v < 0) v = 0;
   if(v > 255) v = 255;
   int hi = v / 16;
   int lo = v - hi * 16;
   return StringSubstr(digits, hi, 1) + StringSubstr(digits, lo, 1);
  }

string RepRgb(int r, int g, int b)
  {
   return "#" + RepHex2(r) + RepHex2(g) + RepHex2(b);
  }

string RepMoney(double v)
  {
   if(v < 0.0) return "-$" + DoubleToString(MathAbs(v), 2);
   return "$" + DoubleToString(v, 2);
  }

string RepSignedMoney(double v)
  {
   if(v > 0.0) return "+$" + DoubleToString(v, 2);
   if(v < 0.0) return "-$" + DoubleToString(MathAbs(v), 2);
   return "$0.00";
  }

string RepCls(double v)
  {
   if(v > 0.0000001)  return "pos";
   if(v < -0.0000001) return "neg";
   return "mut";
  }

string RepDowName(int dow)
  {
   if(dow == 0) return "SUN";
   if(dow == 1) return "MON";
   if(dow == 2) return "TUE";
   if(dow == 3) return "WED";
   if(dow == 4) return "THU";
   if(dow == 5) return "FRI";
   return "SAT";
  }

string RepDur(double minutes)
  {
   int m = (int)MathRound(minutes);
   if(m < 60) return IntegerToString(m) + "m";
   int hh = m / 60;
   int mm = m - hh * 60;
   if(hh < 48) return IntegerToString(hh) + "h " + IntegerToString(mm) + "m";
   int dd = hh / 24;
   return IntegerToString(dd) + "d " + IntegerToString(hh - dd * 24) + "h";
  }

string RepHeat(double v, double max_abs)
  {
   double t = (max_abs > 0.0) ? MathMin(1.0, MathAbs(v) / max_abs) : 0.0;
   if(t < 0.08) return "#161d2b";
   int r0 = 22, g0 = 29, b0 = 43;
   int r1, g1, b1;
   if(v >= 0.0) { r1 = 0;   g1 = 235; b1 = 160; }
   else         { r1 = 255; g1 = 46;  b1 = 91;  }
   int r = (int)MathRound((double)r0 + ((double)(r1 - r0)) * t);
   int g = (int)MathRound((double)g0 + ((double)(g1 - g0)) * t);
   int b = (int)MathRound((double)b0 + ((double)(b1 - b0)) * t);
   return RepRgb(r, g, b);
  }

//--- SVG: line / area curve (equity, underwater)
string RepSvgCurve(double &vals[], int w, int h, string stroke, bool area)
  {
   int n = ArraySize(vals);
   if(n < 2)
      return "<div class='mut' style='padding:24px 0'>not enough closed trades</div>";

   double vmin = vals[0], vmax = vals[0];
   for(int i = 1; i < n; i++)
     {
      if(vals[i] < vmin) vmin = vals[i];
      if(vals[i] > vmax) vmax = vals[i];
     }
   double span = vmax - vmin;
   if(span <= 0.0) span = 1.0;

   int pad = 8;
   string pts = "";
   for(int i = 0; i < n; i++)
     {
      int x = pad + (int)MathRound(((double)i / (double)(n - 1)) * (double)(w - 2 * pad));
      int y = pad + (int)MathRound((1.0 - (vals[i] - vmin) / span) * (double)(h - 2 * pad));
      pts += StringFormat("%d,%d ", x, y);
     }

   string s = "<svg viewBox='0 0 " + IntegerToString(w) + " " + IntegerToString(h) +
              "' width='100%' height='" + IntegerToString(h) +
              "' preserveAspectRatio='none' xmlns='http://www.w3.org/2000/svg'>";
   if(area)
      s += "<polygon fill='" + stroke + "' fill-opacity='0.13' stroke='none' points='" +
           IntegerToString(pad) + "," + IntegerToString(h - pad) + " " + pts +
           IntegerToString(w - pad) + "," + IntegerToString(h - pad) + "'/>";
   s += "<polyline fill='none' stroke='" + stroke + "' stroke-width='2' stroke-linejoin='round' stroke-linecap='round' points='" + pts + "'/>";
   s += "</svg>";
   return s;
  }

//--- SVG: horizontal bars
string RepSvgBars(string &labels[], double &vals[], int w, int bar_h)
  {
   int n = ArraySize(vals);
   if(n <= 0)
      return "<div class='mut' style='padding:18px 0'>no data</div>";

   double max_abs = 0.0;
   for(int i = 0; i < n; i++)
     {
      double a = MathAbs(vals[i]);
      if(a > max_abs) max_abs = a;
     }
   if(max_abs <= 0.0) max_abs = 1.0;

   int label_w = 66;
   int val_w   = 94;
   int track_x = label_w;
   int track_w = w - label_w - val_w;
   if(track_w < 80) track_w = 80;

   int h = n * bar_h + 6;
   string s = "<svg viewBox='0 0 " + IntegerToString(w) + " " + IntegerToString(h) +
              "' width='100%' height='" + IntegerToString(h) + "' xmlns='http://www.w3.org/2000/svg'>";

   for(int i = 0; i < n; i++)
     {
      int y  = 3 + i * bar_h;
      int bh = bar_h - 8;
      if(bh < 6) bh = 6;
      string col = (vals[i] >= 0.0) ? "#00eba0" : "#ff2e5b";
      int bw = (int)MathRound((MathAbs(vals[i]) / max_abs) * (double)(track_w - 4));
      if(bw < 1) bw = 1;

      s += "<text x='0' y='" + IntegerToString(y + bh) + "' fill='#919eb4' font-size='11' font-family='Segoe UI'>" + labels[i] + "</text>";
      s += "<rect x='" + IntegerToString(track_x) + "' y='" + IntegerToString(y) + "' width='" + IntegerToString(track_w) + "' height='" + IntegerToString(bh) + "' rx='3' fill='#101623'/>";
      s += "<rect x='" + IntegerToString(track_x) + "' y='" + IntegerToString(y) + "' width='" + IntegerToString(bw) + "' height='" + IntegerToString(bh) + "' rx='3' fill='" + col + "' fill-opacity='0.85'/>";
      s += "<text x='" + IntegerToString(w) + "' y='" + IntegerToString(y + bh) + "' text-anchor='end' fill='" + col + "' font-size='11' font-family='Consolas'>" + RepSignedMoney(vals[i]) + "</text>";
     }

   s += "</svg>";
   return s;
  }

//--- SVG: donut (win-rate circle)
string RepSvgDonut(double pct, string center_txt)
  {
   int    r    = 58;
   double circ = 2.0 * 3.14159265358979 * (double)r;
   double p    = MathMax(0.0, MathMin(100.0, pct));
   double on   = circ * (p / 100.0);
   double off  = circ - on;

   string s = "<svg viewBox='0 0 150 150' width='150' height='150' xmlns='http://www.w3.org/2000/svg'>";
   s += "<circle cx='75' cy='75' r='58' fill='none' stroke='#ff2e5b' stroke-width='15' stroke-opacity='0.30'/>";
   s += "<circle cx='75' cy='75' r='58' fill='none' stroke='#00eba0' stroke-width='15' stroke-dasharray='" +
        DoubleToString(on, 1) + " " + DoubleToString(off, 1) +
        "' transform='rotate(-90 75 75)' stroke-linecap='butt'/>";
   s += "<text x='75' y='72' text-anchor='middle' fill='#e8f0fc' font-size='21' font-weight='700' font-family='Segoe UI'>" + center_txt + "</text>";
   s += "<text x='75' y='90' text-anchor='middle' fill='#919eb4' font-size='10' letter-spacing='1.2' font-family='Segoe UI'>WIN RATE</text>";
   s += "</svg>";
   return s;
  }

//--- File writer (Common\Files first, then local MQL4\Files)
string ReportBaseName()
  {
   string base = InpHtmlReportName + "_" + Symbol();
   StringReplace(base, ".", "_");
   StringReplace(base, ":", "_");
   StringReplace(base, " ", "_");
   return base;
  }

bool RepWriteTo(string fname, string content, bool common_folder)
  {
   int flags = FILE_WRITE|FILE_TXT|FILE_ANSI;
   if(common_folder)
      flags = flags | FILE_COMMON;

   int h = FileOpen(fname, flags);
   if(h == INVALID_HANDLE)
     {
      Print("Gold X9 HTML report: cannot create ", fname,
            (common_folder ? " in Common\\Files" : " in MQL4\\Files"),
            " (error ", GetLastError(), ")");
      return(false);
     }

   int total = StringLen(content);
   int pos   = 0;
   while(pos < total)
     {
      int chunk = 4096;
      if(total - pos < chunk) chunk = total - pos;
      FileWriteString(h, StringSubstr(content, pos, chunk));
      pos += chunk;
     }
   FileClose(h);
   return(true);
  }

bool RepWriteFile(string base_name, string content, bool final_report)
  {
   string fname = base_name + ".html";

   //--- always write BOTH places so the file is easy to find
   bool ok_local  = RepWriteTo(fname, content, false);   // <terminal data>\MQL4\Files
   bool ok_common = RepWriteTo(fname, content, true);    // Common\Files

   bool ex_local  = FileIsExist(fname, 0);
   bool ex_common = FileIsExist(fname, FILE_COMMON);

   if(final_report)
     {
      Print("================================================================");
      Print("Gold X9 HTML BACKTEST REPORT WRITTEN: ", fname);
      Print("  1) MQL4\\Files : ", TerminalInfoString(TERMINAL_DATA_PATH), "\\MQL4\\Files\\", fname,
            ok_local ? (ex_local ? "   [OK, verified on disk]" : "   [written, not verifiable]") : "   [BLOCKED by tester sandbox]");
      if(IsTesting() && !ex_local)
         Print("     (the Strategy Tester redirects local writes into <terminal data>\\tester\\Files -");
      if(IsTesting() && !ex_local)
         Print("      use the Common\\Files copy below, or press SAVE HTML on the panel in live mode)");
      Print("  2) Common      : ", TerminalInfoString(TERMINAL_COMMONDATA_PATH), "\\Files\\", fname,
            ok_common ? (ex_common ? "   [OK, verified on disk]" : "   [written, not verifiable]") : "   [WRITE FAILED]");
      Print("MetaTrader menu: File > Open Data Folder > MQL4 > Files");
      Print("Open the .html file with any web browser (works offline).");
      Print("================================================================");
     }
   else
     {
      if(!ex_local && !ex_common)
         Print("Gold X9 HTML snapshot: no file visible yet (local=", ok_local, " common=", ok_common, ")");
     }
   return(ok_local || ok_common);
  }

//+------------------------------------------------------------------+
//| Record every closed EA trade while the test runs (bullet-proof   |
//| source for the report: never depends on end-of-test history).    |
//+------------------------------------------------------------------+
void HarvestClosedTrades(bool force)
  {
   int ht = OrdersHistoryTotal();
   if(!force && ht == m_rep_hist_seen)
      return;

   m_rep_hist_seen = ht;
   m_rep_hist_total = ht;
   m_rep_other_sym = 0;
   m_rep_bad_magic = 0;
   m_rep_pending   = 0;

   for(int i = 0; i < ht; i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY))
         continue;

      if(OrderSymbol() != Symbol())
        {
         m_rep_other_sym++;
         continue;
        }
      if(OrderType() > OP_SELL)
        {
         m_rep_pending++;          // cancelled / expired pending orders
         continue;
        }
      int mg = OrderMagicNumber();
      if(mg < InpMagicNumber + 1 || mg > InpMagicNumber + 9)
        {
         m_rep_bad_magic++;
         continue;
        }

      int ticket = OrderTicket();
      bool known = false;
      for(int k = 0; k < m_rep_n; k++)
        {
         if(m_rep_tickets[k] == ticket)
           {
            known = true;
            break;
           }
        }
      if(known)
         continue;

      datetime c = OrderCloseTime();
      if(c <= 0) c = OrderOpenTime();
      if(c <= 0)
         continue;

      int idx = m_rep_n;
      ArrayResize(m_rep_tickets, idx + 1);
      ArrayResize(m_rep_ct,      idx + 1);
      ArrayResize(m_rep_ot,      idx + 1);
      ArrayResize(m_rep_net,     idx + 1);
      ArrayResize(m_rep_lots,    idx + 1);
      ArrayResize(m_rep_dur,     idx + 1);
      ArrayResize(m_rep_type,    idx + 1);
      ArrayResize(m_rep_magic,   idx + 1);

      m_rep_tickets[idx] = ticket;
      m_rep_ct[idx]      = c;
      m_rep_ot[idx]      = OrderOpenTime();
      m_rep_net[idx]     = OrderProfit() + OrderSwap() + OrderCommission();
      m_rep_lots[idx]    = OrderLots();
      m_rep_type[idx]    = OrderType();
      m_rep_magic[idx]   = mg;
      m_rep_dur[idx]     = (double)(c - OrderOpenTime()) / 60.0;
      if(m_rep_dur[idx] < 0.0) m_rep_dur[idx] = 0.0;
      m_rep_n++;
     }
  }

//+------------------------------------------------------------------+
//| Shared magic-number diagnostic (all closed orders on symbol)     |
//+------------------------------------------------------------------+
string BuildMagicDiagnostics()
  {
   int    mags[]; int cnts[]; int mc = 0;
   int ht = OrdersHistoryTotal();

   for(int i = 0; i < ht; i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_HISTORY)) continue;
      if(OrderSymbol() != Symbol())                    continue;
      if(OrderType() > OP_SELL)                        continue;
      int mg = OrderMagicNumber();
      int f = -1;
      for(int k = 0; k < mc; k++)
        {
         if(mags[k] == mg) { f = k; break; }
        }
      if(f < 0)
        {
         ArrayResize(mags, mc + 1);
         ArrayResize(cnts, mc + 1);
         f = mc;
         mags[f] = mg;
         cnts[f] = 0;
         mc++;
        }
      cnts[f]++;
     }
   if(mc <= 0)
      return "<span class='mut'>none</span>";

   //--- sort by count desc (simple selection sort on tiny arrays)
   for(int a = 0; a < mc - 1; a++)
     {
      int best = a;
      for(int b = a + 1; b < mc; b++)
        {
         if(cnts[b] > cnts[best]) best = b;
        }
      if(best != a)
        {
         int tm = mags[a]; mags[a] = mags[best]; mags[best] = tm;
         int tc = cnts[a]; cnts[a] = cnts[best]; cnts[best] = tc;
        }
     }

   string out = "";
   int limit = (mc < 12) ? mc : 12;
   for(int i = 0; i < limit; i++)
     {
      bool in_range = (mags[i] >= InpMagicNumber + 1 && mags[i] <= InpMagicNumber + 9);
      string col = in_range ? "#00eba0" : "#ffb800";
      out += "<span style='display:inline-block;margin:2px 8px 2px 0;font-size:11px;font-family:Consolas,monospace;color:" + col + "'>" +
             IntegerToString(mags[i]) + ": " + IntegerToString(cnts[i]) + "</span>";
     }
   if(mc > limit)
      out += "<span class='mut' style='font-size:11px'>+" + IntegerToString(mc - limit) + " more</span>";
   return out;
  }

//+------------------------------------------------------------------+
//| Safety snapshot while the tester is still running (real-time      |
//| throttle: one refresh per minute). Keeps the HTML file current    |
//| even if the test is stopped manually before the end.              |
//+------------------------------------------------------------------+
void MaybeSnapshotReport()
  {
   if(!InpGenerateHtmlReport) return;
   if(!IsTesting())           return;
   if(IsOptimization())       return;
   if(m_rep_n < 1)            return;

   uint now_ms = GetTickCount();
   if(m_rep_snap_ms > 0 && (now_ms - m_rep_snap_ms) < 30000)
      return;
   m_rep_snap_ms = now_ms;

   GenerateBacktestHtmlReport(false);
  }

//--- Guard: write exactly once when the tester finishes
void MaybeWriteBacktestHtmlReport()
  {
   if(!InpGenerateHtmlReport) return;
   if(!IsTesting())           return;
   if(IsOptimization())       return;   // avoid one file per optimisation pass

   //--- Always (re)write: a mid-test re-init can only produce a partial file,
   //    the final call at test end overwrites it with the complete statistics.
   GenerateBacktestHtmlReport(true);
  }

//+------------------------------------------------------------------+
//| Build + write the full HTML report                               |
//+------------------------------------------------------------------+
void GenerateBacktestHtmlReport(bool final_report)
  {
   //--- 1) Take the in-test harvested record (every close seen during the run)
   //       plus a final history sweep, so the report can never miss trades.
   HarvestClosedTrades(true);

   int n = m_rep_n;
   if(n <= 0)
     {
      Print("Gold X9 HTML report: no closed EA trades recorded (history=", OrdersHistoryTotal(),
            " other-symbol=", m_rep_other_sym, " other-magic=", m_rep_bad_magic,
            " pending=", m_rep_pending, ") - report skipped.");
      return;
     }

   double   net[];  double lots[];  datetime ct[];  datetime ot[];
   int      typ[];  int magic[];    double dur[];
   ArrayResize(net, n);  ArrayResize(lots, n);  ArrayResize(ct, n);
   ArrayResize(ot, n);   ArrayResize(typ, n);   ArrayResize(magic, n);  ArrayResize(dur, n);

   for(int i = 0; i < n; i++)
     {
      net[i]   = m_rep_net[i];
      lots[i]  = m_rep_lots[i];
      ct[i]    = m_rep_ct[i];
      ot[i]    = m_rep_ot[i];
      typ[i]   = m_rep_type[i];
      magic[i] = m_rep_magic[i];
      dur[i]   = m_rep_dur[i];
     }

   //--- 2) Chronological index (history is normally already ordered)
   int order[];
   ArrayResize(order, n);
   for(int i = 0; i < n; i++) order[i] = i;
   bool is_sorted = true;
   for(int i = 1; i < n; i++)
     {
      if(ct[order[i]] < ct[order[i - 1]])
        {
         is_sorted = false;
         break;
        }
     }
   if(!is_sorted && n <= 8000)
     {
      for(int s = 1; s < n; s++)
        {
         int key_id = order[s];
         int p      = s - 1;
         while(p >= 0 && ct[order[p]] > ct[key_id])
           {
            order[p + 1] = order[p];
            p--;
           }
         order[p + 1] = key_id;
        }
     }

   //--- 3) Core statistics
   double total_net = 0.0, gp = 0.0, gl = 0.0, total_lots = 0.0;
   double dur_sum = 0.0, dur_max = 0.0, best_trade = 0.0, worst_trade = 0.0;
   int wins = 0, losses = 0, be = 0, longs = 0, shorts = 0, lwins = 0, swins = 0;
   int cur_w = 0, cur_l = 0, max_w = 0, max_l = 0;

   double net_by_strat[]; int cnt_by_strat[]; int win_by_strat[];
   double net_by_hour[];  int cnt_by_hour[];
   double net_by_dow[];   int cnt_by_dow[];

   ArrayResize(net_by_strat, 9); ArrayResize(cnt_by_strat, 9); ArrayResize(win_by_strat, 9);
   ArrayResize(net_by_hour, 24); ArrayResize(cnt_by_hour, 24);
   ArrayResize(net_by_dow, 7);   ArrayResize(cnt_by_dow, 7);
   for(int i = 0; i < 9; i++)  { net_by_strat[i] = 0.0; cnt_by_strat[i] = 0; win_by_strat[i] = 0; }
   for(int i = 0; i < 24; i++) { net_by_hour[i]  = 0.0; cnt_by_hour[i]  = 0; }
   for(int i = 0; i < 7; i++)  { net_by_dow[i]   = 0.0; cnt_by_dow[i]   = 0; }

   double eqs[];
   ArrayResize(eqs, n + 1);
   eqs[0] = 0.0;
   double running = 0.0;

   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      double pv = net[id];
      running += pv;
      eqs[k + 1] = running;

      total_net  += pv;
      total_lots += lots[id];
      dur_sum    += dur[id];
      if(dur[id] > dur_max) dur_max = dur[id];
      if(pv > best_trade)   best_trade  = pv;
      if(pv < worst_trade)  worst_trade = pv;

      if(pv > 0.0)      { wins++;   gp += pv;        cur_w++; cur_l = 0; if(cur_w > max_w) max_w = cur_w; }
      else if(pv < 0.0) { losses++; gl += MathAbs(pv); cur_l++; cur_w = 0; if(cur_l > max_l) max_l = cur_l; }
      else              { be++; }

      if(typ[id] == OP_BUY) { longs++; if(pv > 0.0) lwins++; }
      else                  { shorts++; if(pv > 0.0) swins++; }

      int si = magic[id] - InpMagicNumber - 1;
      if(si >= 0 && si < 9)
        {
         net_by_strat[si] += pv;
         cnt_by_strat[si]++;
         if(pv > 0.0) win_by_strat[si]++;
        }

      MqlDateTime td;
      TimeToStruct(ct[id], td);
      if(td.hour >= 0 && td.hour < 24)
        {
         net_by_hour[td.hour] += pv;
         cnt_by_hour[td.hour]++;
        }
      if(td.day_of_week >= 0 && td.day_of_week < 7)
        {
         net_by_dow[td.day_of_week] += pv;
         cnt_by_dow[td.day_of_week]++;
        }
     }

   //--- 4) Equity start / drawdown profile
   double start_bal = AccountBalance() - total_net;
   if(start_bal <= 0.0) start_bal = AccountBalance();
   double final_bal = start_bal + total_net;

   double dd_series[];
   ArrayResize(dd_series, n + 1);
   double peak_eq = start_bal, max_dd = 0.0, max_dd_pct = 0.0;
   for(int k = 0; k <= n; k++)
     {
      double eqv = start_bal + eqs[k];
      if(eqv > peak_eq) peak_eq = eqv;
      double dd = peak_eq - eqv;
      if(dd > max_dd) max_dd = dd;
      double ddp = (peak_eq > 0.0) ? (dd / peak_eq) * 100.0 : 0.0;
      if(ddp > max_dd_pct) max_dd_pct = ddp;
      dd_series[k] = -ddp;
     }

   //--- 5) Monthly aggregation
   int    mkey[]; double mnet[]; int mcnt[]; int mwin[];
   int    mcount = 0;
   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      MqlDateTime td;
      TimeToStruct(ct[id], td);
      int key = td.year * 100 + td.mon;
      int found = -1;
      for(int m = 0; m < mcount; m++)
        {
         if(mkey[m] == key) { found = m; break; }
        }
      if(found < 0)
        {
         ArrayResize(mkey, mcount + 1);
         ArrayResize(mnet, mcount + 1);
         ArrayResize(mcnt, mcount + 1);
         ArrayResize(mwin, mcount + 1);
         found = mcount;
         mkey[found] = key; mnet[found] = 0.0; mcnt[found] = 0; mwin[found] = 0;
         mcount++;
        }
      mnet[found] += net[id];
      mcnt[found]++;
      if(net[id] > 0.0) mwin[found]++;
     }
   double month_max = 0.0;
   for(int m = 0; m < mcount; m++)
     {
      if(MathAbs(mnet[m]) > month_max) month_max = MathAbs(mnet[m]);
     }

   //--- 6) Daily aggregates (reuse the Profit Analyser engine)
   BuildDailyProfitStats(true);
   double day_best = 0.0, day_worst = 0.0;
   for(int d = 0; d < m_pa_day_count; d++)
     {
      if(m_pa_days[d].profit > day_best)  day_best  = m_pa_days[d].profit;
      if(m_pa_days[d].profit < day_worst) day_worst = m_pa_days[d].profit;
     }

   //--- 7) Derived ratios
   int    closed     = wins + losses;
   double win_rate   = (closed > 0) ? (100.0 * (double)wins / (double)closed) : 0.0;
   double pf         = (gl > 0.0000001) ? (gp / gl) : ((gp > 0.0) ? 99.99 : 0.0);
   double expectancy = (n > 0) ? (total_net / (double)n) : 0.0;
   double avg_win    = (wins > 0) ? (gp / (double)wins) : 0.0;
   double avg_loss   = (losses > 0) ? (gl / (double)losses) : 0.0;
   double payoff     = (avg_loss > 0.0000001) ? (avg_win / avg_loss) : ((avg_win > 0.0) ? 9.99 : 0.0);
   double recovery   = (max_dd > 0.0000001) ? (total_net / max_dd) : 0.0;
   double net_pct    = (start_bal > 0.0) ? (total_net / start_bal) * 100.0 : 0.0;
   double avg_lots   = (n > 0) ? (total_lots / (double)n) : 0.0;
   double avg_dur    = (n > 0) ? (dur_sum / (double)n) : 0.0;
   double long_wr    = (longs  > 0) ? (100.0 * (double)lwins / (double)longs)  : 0.0;
   double short_wr   = (shorts > 0) ? (100.0 * (double)swins / (double)shorts) : 0.0;

   datetime t_from = ct[order[0]];
   datetime t_to   = ct[order[n - 1]];

   //--- 8) Build the HTML ------------------------------------------------
   string H = "";
   H += "<!DOCTYPE html><html lang='en'><head><meta charset='utf-8'>";
   H += "<meta name='viewport' content='width=device-width,initial-scale=1'>";
   H += "<title>Gold X9 - Backtest Report " + Symbol() + "</title>";
   H += "<style>";
   H += "body{margin:0;background:radial-gradient(1200px 600px at 20% -10%,#101a2c 0%,#0a0e17 55%,#080b12 100%);color:#e8f0fc;font-family:'Segoe UI',Arial,sans-serif}";
   H += ".wrap{max-width:1220px;margin:0 auto;padding:26px 20px 40px}";
   H += "h1{margin:0;font-size:23px;letter-spacing:2.4px;font-weight:700}";
   H += "h1 span{color:#00e5ff}";
   H += ".sub{color:#8fa0bb;font-size:12px;margin-top:6px}";
   H += ".badges{margin-top:12px;display:flex;flex-wrap:wrap;gap:8px}";
   H += ".badge{padding:3px 10px;border-radius:999px;font-size:11px;background:#101a2b;color:#38bdf8;border:1px solid #1c3f5c}";
   H += ".grid{display:grid;gap:14px;margin-top:14px}";
   H += ".g6{grid-template-columns:repeat(6,minmax(0,1fr))}";
   H += ".g3{grid-template-columns:repeat(3,minmax(0,1fr))}";
   H += ".g2{grid-template-columns:2fr 1fr}";
   H += ".g2b{grid-template-columns:1fr 1fr}";
   H += "@media(max-width:1000px){.g6{grid-template-columns:repeat(2,1fr)}.g3{grid-template-columns:1fr}.g2,.g2b{grid-template-columns:1fr}}";
   H += ".card{background:linear-gradient(180deg,#1a2232 0%,#131a27 100%);border:1px solid #2b3852;border-radius:14px;padding:15px 16px;box-shadow:0 0 0 1px rgba(0,229,255,.05),0 10px 26px rgba(0,0,0,.45)}";
   H += ".card h3{margin:0 0 12px;font-size:11px;letter-spacing:1.5px;color:#7fb2ff;text-transform:uppercase;font-weight:700}";
   H += ".kpi .lbl{font-size:10px;letter-spacing:1.2px;color:#8fa0bb;text-transform:uppercase}";
   H += ".kpi .v{font-size:20px;font-weight:700;margin-top:5px;font-family:Consolas,monospace}";
   H += ".kpi .s{font-size:10px;color:#6f7f99;margin-top:3px}";
   H += ".pos{color:#00eba0}.neg{color:#ff2e5b}.mut{color:#8fa0bb}";
   H += "table{width:100%;border-collapse:collapse;font-size:12px}";
   H += "th{color:#7fb2ff;text-align:left;font-weight:600;border-bottom:1px solid #2b3852;padding:7px 6px;font-size:10px;letter-spacing:1px;text-transform:uppercase}";
   H += "td{padding:6px;border-bottom:1px solid #1c2433;font-family:Consolas,monospace;font-size:11.5px}";
   H += "tbody tr:nth-child(even) td{background:#151c29}";
   H += ".r{text-align:right}.c{text-align:center}";
   H += ".track{background:#101623;border-radius:4px;height:8px;width:100%;overflow:hidden}";
   H += ".fill{height:100%;border-radius:4px}";
   H += ".mono{font-family:Consolas,monospace}";
   H += ".foot{color:#5b6880;font-size:11px;margin-top:22px;line-height:1.7}";
   H += ".split{display:flex;gap:16px;align-items:center;flex-wrap:wrap}";
   H += ".legend{font-size:12px;line-height:1.9}";
   H += ".dot{display:inline-block;width:9px;height:9px;border-radius:50%;margin-right:7px}";
   H += "</style></head><body><div class='wrap'>";

   //--- Header
   H += "<h1>GOLD X9 <span>BACKTEST REPORT</span></h1>";
   H += "<div class='sub'>" + (IsTesting() ? "Native MetaTrader 4 Strategy Tester analysis" : "Live / demo account analysis") + " - closed EA trades only</div>";
   H += "<div class='badges'>";
   H += "<span class='badge'>" + Symbol() + "</span>";
   H += "<span class='badge'>TF " + TFToString((ENUM_TIMEFRAMES)Period()) + "</span>";
   H += "<span class='badge'>" + TimeToString(t_from, TIME_DATE|TIME_MINUTES) + "  to  " + TimeToString(t_to, TIME_DATE|TIME_MINUTES) + "</span>";
   H += "<span class='badge' style='background:#0d2a1f;color:#00eba0;border-color:#166b4f'>GENERATED " + TimeToString(TimeLocal(), TIME_DATE|TIME_MINUTES) + "</span>";
   if(!final_report)
      H += "<span class='badge' style='background:#3a2a0a;color:#ffb800;border-color:#7a5a10'>SNAPSHOT - TEST STILL RUNNING</span>";
   else if(IsTesting())
      H += "<span class='badge' style='background:#0d2a1f;color:#00eba0;border-color:#166b4f'>FINAL</span>";
   else
      H += "<span class='badge' style='background:#101a2b;color:#38bdf8;border-color:#1c3f5c'>LIVE ACCOUNT REPORT</span>";
   H += "<span class='badge'>" + IntegerToString(n) + " closed trades</span>";
   H += "<span class='badge'>MAGIC " + IntegerToString(InpMagicNumber) + "+1..9</span>";
   if(InpLotSizingMethod == LOT_COMPOUND)
      H += "<span class='badge'>LOT COMPOUND " + DoubleToString(InpCompoundBaseLot, 2) + " +" +
           DoubleToString(InpCompoundStepLot, 2) + "/level</span>";
   else
      H += "<span class='badge'>LOT " + DoubleToString(InpFixedLotSize, 2) + " FIXED</span>";
   H += "<span class='badge'>" + AccountCurrency() + " - " + AccountCompany() + "</span>";
   H += "</div>";
   H += "<div class='card' style='margin-top:12px;padding:11px 14px'><span class='mut' style='font-size:11px;letter-spacing:1.2px'>DATA SOURCE&nbsp;&nbsp;</span>";
   H += "<span class='mono' style='font-size:11px'>history orders <b>" + IntegerToString(m_rep_hist_total) + "</b> &nbsp;|&nbsp; EA closed trades used <b class='pos'>" + IntegerToString(n) + "</b> &nbsp;|&nbsp; excluded: other symbol <b>" + IntegerToString(m_rep_other_sym) + "</b>, other magic <b>" + IntegerToString(m_rep_bad_magic) + "</b>, cancelled pendings <b>" + IntegerToString(m_rep_pending) + "</b></span>";
   H += "<div style='margin-top:6px'><span class='mut' style='font-size:11px;letter-spacing:1.2px'>MAGICS&nbsp;&nbsp;</span>" + BuildMagicDiagnostics() + "</div></div>";

   //--- Filters actually applied to this run (self-documenting report)
   string f_dis = "", f_hrs = "none", f_stop = "OFF";
   for(int i = 1; i <= 9; i++)
      if(CsvHasInt(InpDisableStrategies, i))
         f_dis = f_dis + ((StringLen(f_dis) > 0) ? "," : "") + "S" + IntegerToString(i);
   if(StringLen(f_dis) == 0) f_dis = "none";
   if(StringLen(InpBlockHours) > 0 && m_blocked_count > 0) f_hrs = InpBlockHours;
   if(InpMaxLossPerTradeUSD > 0.0) f_stop = "$" + DoubleToString(InpMaxLossPerTradeUSD, 2);
   H += "<div class='card' style='margin-top:12px;padding:11px 14px'><span class='mut' style='font-size:11px;letter-spacing:1.2px'>ACTIVE FILTERS&nbsp;&nbsp;</span>";
   H += "<span style='font-size:11.5px;font-family:Consolas,monospace'>disabled=" + f_dis +
        "  |  blocked hours=" + f_hrs +
        "  |  money stop=" + f_stop +
        "  |  pending expiry=" + DoubleToString(InpPendingExpiryHours, 1) + "h" +
        "  |  slippage=" + IntegerToString(InpSlippagePoints) + "pts";
   H += "  |  " + FreqToString(InpTradeFrequency) + " profile";
   if(InpLotSizingMethod == LOT_COMPOUND)
      H += "  |  lot=COMPOUND LADDER base " + DoubleToString(InpCompoundBaseLot, 2) +
           " (+" + DoubleToString(InpCompoundStepLot, 2) + "/level)</span>";
   else
      H += "  |  lot=" + DoubleToString(InpFixedLotSize, 2) + " fixed</span>";
   if(InpLotSizingMethod == LOT_COMPOUND)
      H += "<div class='sub' style='margin-top:4px'>Ladder: " + CompoundLadderText() +
           "   (current level L" + IntegerToString(m_comp_level) + ")</div>";
   H += "</div>";

   //--- KPI cards
   H += "<div class='grid g6'>";
   H += "<div class='card kpi'><div class='lbl'>Net Profit</div><div class='v " + RepCls(total_net) + "'>" + RepSignedMoney(total_net) + "</div><div class='s'>" + DoubleToString(net_pct, 2) + "% of start balance</div></div>";
   H += "<div class='card kpi'><div class='lbl'>Profit Factor</div><div class='v " + ((pf >= 1.0) ? "pos" : "neg") + "'>" + DoubleToString(pf, 2) + "</div><div class='s'>GP " + RepMoney(gp) + " / GL " + RepMoney(gl) + "</div></div>";
   H += "<div class='card kpi'><div class='lbl'>Win Rate</div><div class='v " + ((win_rate >= 50.0) ? "pos" : "mut") + "'>" + DoubleToString(win_rate, 1) + "%</div><div class='s'>" + IntegerToString(wins) + "W / " + IntegerToString(losses) + "L / " + IntegerToString(be) + "BE</div></div>";
   H += "<div class='card kpi'><div class='lbl'>Max Drawdown</div><div class='v neg'>" + RepMoney(max_dd) + "</div><div class='s'>" + DoubleToString(max_dd_pct, 2) + "% peak-to-trough</div></div>";
   H += "<div class='card kpi'><div class='lbl'>Expectancy</div><div class='v " + RepCls(expectancy) + "'>" + RepSignedMoney(expectancy) + "</div><div class='s'>per closed trade</div></div>";
   H += "<div class='card kpi'><div class='lbl'>Recovery Factor</div><div class='v " + ((recovery >= 1.0) ? "pos" : "mut") + "'>" + DoubleToString(recovery, 2) + "</div><div class='s'>net / max drawdown</div></div>";
   H += "</div>";

   //--- Equity + drawdown graphs
   H += "<div class='grid g2'>";
   H += "<div class='card'><h3>Equity Curve - cumulative closed-trade P/L</h3>" + RepSvgCurve(eqs, 760, 240, "#00e5ff", true) + "</div>";
   H += "<div class='card'><h3>Drawdown (underwater, %)</h3>" + RepSvgCurve(dd_series, 460, 240, "#ff2e5b", true) + "</div>";
   H += "</div>";

   //--- Donut + monthly
   H += "<div class='grid g3'>";
   H += "<div class='card'><h3>Win Rate Circle</h3><div class='split'>" + RepSvgDonut(win_rate, DoubleToString(win_rate, 1) + "%");
   H += "<div class='legend'>";
   H += "<div><span class='dot' style='background:#00eba0'></span>Wins: <b class='pos'>" + IntegerToString(wins) + "</b></div>";
   H += "<div><span class='dot' style='background:#ff2e5b'></span>Losses: <b class='neg'>" + IntegerToString(losses) + "</b></div>";
   H += "<div><span class='dot' style='background:#38bdf8'></span>Long WR: <b>" + DoubleToString(long_wr, 1) + "%</b> (" + IntegerToString(longs) + ")</div>";
   H += "<div><span class='dot' style='background:#a855f7'></span>Short WR: <b>" + DoubleToString(short_wr, 1) + "%</b> (" + IntegerToString(shorts) + ")</div>";
   H += "</div></div></div>";
   H += "<div class='card'><h3>Strategy Contribution (S1-S9)</h3>";
   string lab_s[]; double val_s[];
   int sc = 0;
      for(int i = 0; i < 9; i++)
        {
         if(cnt_by_strat[i] <= 0) continue;
         ArrayResize(lab_s, sc + 1); ArrayResize(val_s, sc + 1);
         double swr = (cnt_by_strat[i] > 0) ? (100.0 * (double)win_by_strat[i] / (double)cnt_by_strat[i]) : 0.0;
         lab_s[sc] = "S" + IntegerToString(i + 1) + " " + IntegerToString(cnt_by_strat[i]) + "t " + DoubleToString(swr, 0) + "%";
         val_s[sc] = net_by_strat[i];
         sc++;
        }
   H += RepSvgBars(lab_s, val_s, 380, 26);
   H += "</div>";
   H += "<div class='card'><h3>Weekday P/L</h3>";
   string lab_w[]; double val_w[];
   int wc = 0;
      for(int i = 0; i < 7; i++)
        {
         if(cnt_by_dow[i] <= 0) continue;
         ArrayResize(lab_w, wc + 1); ArrayResize(val_w, wc + 1);
         lab_w[wc] = RepDowName(i) + " (" + IntegerToString(cnt_by_dow[i]) + ")";
         val_w[wc] = net_by_dow[i];
         wc++;
        }
   H += RepSvgBars(lab_w, val_w, 380, 26);
   H += "</div></div>";

   //--- Hour bars
   H += "<div class='card' style='margin-top:14px'><h3>Hour of Day P/L (server time)</h3>";
   string lab_h[]; double val_h[];
   int hc = 0;
      for(int i = 0; i < 24; i++)
        {
         if(cnt_by_hour[i] <= 0) continue;
         ArrayResize(lab_h, hc + 1); ArrayResize(val_h, hc + 1);
         lab_h[hc] = StringFormat("%02d:00", i);
         val_h[hc] = net_by_hour[i];
         hc++;
        }
   H += RepSvgBars(lab_h, val_h, 1140, 22);
   H += "</div>";

   //--- Per-strategy detail: PF, drawdown, worst trade
   double s_net[], s_gp[], s_gl[], s_worst[], s_run[], s_peak[], s_dd[];
   int    s_cnt[], s_win[];
   ArrayResize(s_net, 9);   ArrayResize(s_gp, 9);    ArrayResize(s_gl, 9);
   ArrayResize(s_worst, 9); ArrayResize(s_run, 9);   ArrayResize(s_peak, 9);
   ArrayResize(s_dd, 9);    ArrayResize(s_cnt, 9);   ArrayResize(s_win, 9);
   ArrayInitialize(s_net, 0.0);   ArrayInitialize(s_gp, 0.0);    ArrayInitialize(s_gl, 0.0);
   ArrayInitialize(s_worst, 0.0); ArrayInitialize(s_run, 0.0);   ArrayInitialize(s_peak, 0.0);
   ArrayInitialize(s_dd, 0.0);    ArrayInitialize(s_cnt, 0);     ArrayInitialize(s_win, 0);
   for(int i = 0; i < 9; i++)
     {
      s_net[i] = 0.0; s_gp[i] = 0.0; s_gl[i] = 0.0; s_worst[i] = 0.0;
      s_run[i] = 0.0; s_peak[i] = 0.0; s_dd[i] = 0.0; s_cnt[i] = 0; s_win[i] = 0;
     }
   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      int si = magic[id] - InpMagicNumber - 1;
      if(si < 0 || si > 8) continue;
      double pv = net[id];
      s_cnt[si]++;
      s_net[si] += pv;
      if(pv > 0.0)      { s_win[si]++; s_gp[si] += pv; }
      else if(pv < 0.0) { s_gl[si] += MathAbs(pv); if(pv < s_worst[si]) s_worst[si] = pv; }
      s_run[si] += pv;
      if(s_run[si] > s_peak[si]) s_peak[si] = s_run[si];
      double sdrop = s_peak[si] - s_run[si];
      if(sdrop > s_dd[si]) s_dd[si] = sdrop;
     }

   double s_abs_max = 0.0;
   for(int i = 0; i < 9; i++)
      if(s_cnt[i] > 0 && MathAbs(s_net[i]) > s_abs_max) s_abs_max = MathAbs(s_net[i]);

   H += "<div class='card' style='margin-top:14px'><h3>Per-Strategy Detail - PF, Drawdown, Worst Trade</h3>";
   H += "<table><thead><tr><th>Strategy</th><th class='r'>Trades</th><th class='r'>Net</th><th class='r'>Win %</th><th class='r'>PF</th><th class='r'>Max DD</th><th class='r'>Worst trade</th><th style='width:20%'>Share of net</th></tr></thead><tbody>";
   for(int pass = 0; pass < 9; pass++)
     {
      int bi = -1;
      double bv = 0.0;
      for(int i = 0; i < 9; i++)
        {
         if(s_cnt[i] <= 0) continue;
         if(bi < 0 || s_net[i] > bv) { bi = i; bv = s_net[i]; }
        }
      if(bi < 0) break;
      double swr  = (s_cnt[bi] > 0) ? (100.0 * (double)s_win[bi] / (double)s_cnt[bi]) : 0.0;
      double spf  = (s_gl[bi] > 0.0) ? (s_gp[bi] / s_gl[bi]) : 0.0;
      int    sbw  = (s_abs_max > 0.0) ? (int)MathRound((MathAbs(s_net[bi]) / s_abs_max) * 100.0) : 2;
      if(sbw < 2) sbw = 2;
      string sbc  = (s_net[bi] >= 0.0) ? "#00eba0" : "#ff2e5b";
      H += "<tr><td><b>S" + IntegerToString(bi + 1) + "</b></td>";
      H += "<td class='r'>" + IntegerToString(s_cnt[bi]) + "</td>";
      H += "<td class='r " + RepCls(s_net[bi]) + "'>" + RepSignedMoney(s_net[bi]) + "</td>";
      H += "<td class='r'>" + DoubleToString(swr, 1) + "%</td>";
      H += "<td class='r'>" + ((s_gl[bi] > 0.0) ? DoubleToString(spf, 2) : "inf") + "</td>";
      H += "<td class='r'>" + RepMoney(s_dd[bi]) + "</td>";
      H += "<td class='r " + RepCls(s_worst[bi]) + "'>" + RepSignedMoney(s_worst[bi]) + "</td>";
      H += "<td><div class='track'><div class='fill' style='width:" + IntegerToString(sbw) + "%;background:" + sbc + "'></div></div></td></tr>";
      s_cnt[bi] = -1;
     }
   H += "</tbody></table>";
   H += "<div class='sub' style='margin-top:8px'>Max DD is the largest peak-to-trough swing of that strategy's own cumulative P/L (closed trades only).</div>";
   H += "</div>";

   //--- Loss distribution
   int    lb_cnt[]; double lb_sum[]; string lb_lab[];
   ArrayResize(lb_cnt, 6); ArrayResize(lb_sum, 6); ArrayResize(lb_lab, 6);
   ArrayInitialize(lb_cnt, 0);   ArrayInitialize(lb_sum, 0.0);
   for(int i = 0; i < 6; i++) { lb_cnt[i] = 0; lb_sum[i] = 0.0; lb_lab[i] = ""; }
   lb_lab[0] = "up to $5";
   lb_lab[1] = "$5 - $10";
   lb_lab[2] = "$10 - $25";
   lb_lab[3] = "$25 - $50";
   lb_lab[4] = "$50 - $100";
   lb_lab[5] = "> $100";
   int loss_total_n = 0;
   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      if(net[id] >= 0.0) continue;
      loss_total_n++;
      double a = MathAbs(net[id]);
      int b = 5;
      if(a <= 5.0) b = 0;
      else if(a <= 10.0) b = 1;
      else if(a <= 25.0) b = 2;
      else if(a <= 50.0) b = 3;
      else if(a <= 100.0) b = 4;
      lb_cnt[b]++; lb_sum[b] += net[id];
     }

   H += "<div class='grid g2b'>";
   H += "<div class='card'><h3>Loss Distribution (bucket / count / total)</h3>";
   string lab_lb[]; double val_lb[];
   int lbc = 0;
   for(int i = 0; i < 6; i++)
     {
      if(lb_cnt[i] <= 0) continue;
      ArrayResize(lab_lb, lbc + 1); ArrayResize(val_lb, lbc + 1);
      lab_lb[lbc] = lb_lab[i] + " x" + IntegerToString(lb_cnt[i]);
      val_lb[lbc] = lb_sum[i];
      lbc++;
     }
   if(lbc > 0)
      H += RepSvgBars(lab_lb, val_lb, 520, 24);
   else
      H += "<div class='sub'>No losing trades.</div>";
   H += "<table style='margin-top:10px'><thead><tr><th>Bucket</th><th class='r'>Trades</th><th class='r'>Total</th><th class='r'>Avg</th></tr></thead><tbody>";
   for(int i = 0; i < 6; i++)
     {
      if(lb_cnt[i] <= 0) continue;
      H += "<tr><td>" + lb_lab[i] + "</td><td class='r'>" + IntegerToString(lb_cnt[i]) + "</td>";
      H += "<td class='r neg'>" + RepSignedMoney(lb_sum[i]) + "</td>";
      H += "<td class='r neg'>" + RepSignedMoney(lb_sum[i] / (double)lb_cnt[i]) + "</td></tr>";
     }
   H += "</tbody></table></div>";

   //--- Exposure / concurrency
   int      max_conc = 0; datetime max_conc_t = 0;
   double   conc_sum = 0.0;
   if(n <= 4000)
     {
      for(int a = 0; a < n; a++)
        {
         int ia = order[a];
         if(ot[ia] <= 0 || ct[ia] <= 0) continue;
         int ccount = 0;
         for(int b2 = 0; b2 < n; b2++)
           {
            int ib = order[b2];
            if(ot[ib] <= 0 || ct[ib] <= 0) continue;
            if(ot[ib] < ct[ia] && ct[ib] > ot[ia]) ccount++;
           }
         if(ccount > max_conc) { max_conc = ccount; max_conc_t = ct[ia]; }
        }
     }
   datetime first_open = 0, last_close = 0;
   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      if(ot[id] > 0 && (first_open == 0 || ot[id] < first_open)) first_open = ot[id];
      if(ct[id] > last_close) last_close = ct[id];
      conc_sum += dur[id];
     }
   double span_min = (first_open > 0 && last_close > first_open) ? (double)(last_close - first_open) / 60.0 : 0.0;
   double avg_conc = (span_min > 0.0) ? conc_sum / span_min : 0.0;

   int day_keys[]; int day_cnt[]; int dcount = 0;
   for(int k = 0; k < n; k++)
     {
      int id  = order[k];
      int dk  = (int)(ct[id] / 86400);
      int fnd = -1;
      for(int d = 0; d < dcount; d++) { if(day_keys[d] == dk) { fnd = d; break; } }
      if(fnd < 0)
        {
         ArrayResize(day_keys, dcount + 1); ArrayResize(day_cnt, dcount + 1);
         day_keys[dcount] = dk; day_cnt[dcount] = 0; fnd = dcount; dcount++;
        }
      day_cnt[fnd]++;
     }
   int max_day_trades = 0;
   for(int d = 0; d < dcount; d++) if(day_cnt[d] > max_day_trades) max_day_trades = day_cnt[d];

   H += "<div class='card'><h3>Exposure &amp; Concentration</h3>";
   H += "<table><tbody>";
   H += "<tr><td class='mut'>Max simultaneous positions</td><td class='r'><b>" + IntegerToString(max_conc) + "</b>" + ((max_conc_t > 0) ? "  <span class='mut'>at " + TimeToString(max_conc_t, TIME_DATE|TIME_MINUTES) + "</span>" : "") + "</td></tr>";
   H += "<tr><td class='mut'>Average simultaneous positions</td><td class='r'>" + DoubleToString(avg_conc, 2) + "</td></tr>";
   H += "<tr><td class='mut'>Trades per calendar day (avg)</td><td class='r'>" + DoubleToString((dcount > 0) ? (double)n / (double)dcount : 0.0, 2) + "</td></tr>";
   H += "<tr><td class='mut'>Max trades closed in one day</td><td class='r'>" + IntegerToString(max_day_trades) + "</td></tr>";
   H += "<tr><td class='mut'>Losing trades</td><td class='r'>" + IntegerToString(loss_total_n) + "</td></tr>";
   H += "<tr><td class='mut'>Worst single trade</td><td class='r neg'>" + RepSignedMoney(worst_trade) + "</td></tr>";
   H += "<tr><td class='mut'>Worst trade as % of start balance</td><td class='r neg'>" + DoubleToString((start_bal > 0.0) ? MathAbs(worst_trade) / start_bal * 100.0 : 0.0, 1) + "%</td></tr>";
   H += "</tbody></table></div></div>";

   //--- Top 10 worst trades
   H += "<div class='card' style='margin-top:14px'><h3>Top 10 Worst Trades</h3>";
   H += "<table><thead><tr><th>#</th><th>Close time</th><th>Dir</th><th class='r'>Lots</th><th class='r'>Net</th><th class='r'>Held</th><th class='r'>Strategy</th></tr></thead><tbody>";
   bool pick_used[]; ArrayResize(pick_used, n);
   for(int i = 0; i < n; i++) pick_used[i] = false;
   for(int wsel = 0; wsel < 10 && wsel < n; wsel++)
     {
      int    bpos = -1;
      double bval = 0.0;
      for(int k = 0; k < n; k++)
        {
         if(pick_used[k]) continue;
         if(net[order[k]] > 0.0) continue;
         if(bpos < 0 || net[order[k]] < bval) { bpos = k; bval = net[order[k]]; }
        }
      if(bpos < 0) break;
      pick_used[bpos] = true;
      int id = order[bpos];
      string dir = (typ[id] == OP_BUY) ? "BUY" : "SELL";
      string dc  = (typ[id] == OP_BUY) ? "#38bdf8" : "#ff5f82";
      H += "<tr><td class='mut'>" + IntegerToString(bpos + 1) + "</td>";
      H += "<td>" + TimeToString(ct[id], TIME_DATE|TIME_MINUTES) + "</td>";
      H += "<td style='color:" + dc + ";font-weight:700'>" + dir + "</td>";
      H += "<td class='r'>" + DoubleToString(lots[id], 2) + "</td>";
      H += "<td class='r neg'>" + RepSignedMoney(net[id]) + "</td>";
      H += "<td class='r mut'>" + RepDur(dur[id]) + "</td>";
      H += "<td class='r mut'>S" + IntegerToString(magic[id] - InpMagicNumber) + "</td></tr>";
     }
   H += "</tbody></table></div>";

   //--- Monthly heat table + 5-day table
   H += "<div class='grid g2b'>";
   H += "<div class='card'><h3>Monthly Performance</h3>";
   H += "<table><thead><tr><th>Month</th><th class='r'>Net</th><th class='r'>Trades</th><th class='r'>Win %</th><th style='width:34%'>Share</th></tr></thead><tbody>";
   int m_rows = 0;
   for(int m = mcount - 1; m >= 0 && m_rows < 24; m--)
     {
      int yyyy = mkey[m] / 100;
      int mm   = mkey[m] - yyyy * 100;
      int bw   = (month_max > 0.0) ? (int)MathRound((MathAbs(mnet[m]) / month_max) * 100.0) : 0;
      if(bw < 2) bw = 2;
      string barcol = (mnet[m] >= 0.0) ? "#00eba0" : "#ff2e5b";
      double mwr = (mcnt[m] > 0) ? (100.0 * (double)mwin[m] / (double)mcnt[m]) : 0.0;
      H += "<tr><td>" + StringFormat("%04d.%02d", yyyy, mm) + "</td>";
      H += "<td class='r " + RepCls(mnet[m]) + "'>" + RepSignedMoney(mnet[m]) + "</td>";
      H += "<td class='r'>" + IntegerToString(mcnt[m]) + "</td>";
      H += "<td class='r'>" + DoubleToString(mwr, 0) + "%</td>";
      H += "<td><div class='track'><div class='fill' style='width:" + IntegerToString(bw) + "%;background:" + barcol + "'></div></div></td></tr>";
      m_rows++;
     }
   H += "</tbody></table></div>";

   H += "<div class='card'><h3>Last 5 Trading Days</h3>";
   H += "<table><thead><tr><th>Date</th><th class='r'>Lots</th><th class='r'>Trades</th><th class='r'>Profit</th><th class='r'>Gain</th><th class='r'>W/R</th></tr></thead><tbody>";
   int shown5 = (m_pa_day_count < 5) ? m_pa_day_count : 5;
   for(int d = 0; d < shown5; d++)
     {
      H += "<tr><td style='background:" + RepHeat(m_pa_days[d].profit, (MathAbs(day_best) > MathAbs(day_worst) ? MathAbs(day_best) : MathAbs(day_worst))) + "'>" + PaDateString(m_pa_days[d].day_id) + "</td>";
      H += "<td class='r'>" + DoubleToString(m_pa_days[d].lots, 2) + "</td>";
      H += "<td class='r'>" + IntegerToString(m_pa_days[d].wins + m_pa_days[d].losses) + "</td>";
      H += "<td class='r " + RepCls(m_pa_days[d].profit) + "'>" + RepSignedMoney(m_pa_days[d].profit) + "</td>";
      H += "<td class='r " + RepCls(m_pa_days[d].gain_pct) + "'>" + StringFormat("%+.2f%%", m_pa_days[d].gain_pct) + "</td>";
      H += "<td class='r'>" + DoubleToString(m_pa_days[d].win_rate, 0) + "%</td></tr>";
     }
   if(shown5 == 0)
      H += "<tr><td colspan='6' class='mut c'>no closed trades yet</td></tr>";
   H += "</tbody></table>";
   H += "<div class='sub' style='margin-top:10px'>Best day " + RepSignedMoney(day_best) + "  |  Worst day " + RepSignedMoney(day_worst) + "</div>";
   H += "</div></div>";

   //--- Detailed stats
   H += "<div class='card' style='margin-top:14px'><h3>Detailed Statistics</h3>";
   H += "<div class='grid g3' style='margin-top:0;gap:10px'>";
   H += "<table><tbody>";
   H += "<tr><td class='mut'>Start balance (est.)</td><td class='r'>" + RepMoney(start_bal) + "</td></tr>";
   H += "<tr><td class='mut'>Final balance</td><td class='r'>" + RepMoney(final_bal) + "</td></tr>";
   H += "<tr><td class='mut'>Total net profit</td><td class='r " + RepCls(total_net) + "'>" + RepSignedMoney(total_net) + "</td></tr>";
   H += "<tr><td class='mut'>Return on start balance</td><td class='r " + RepCls(net_pct) + "'>" + StringFormat("%+.2f%%", net_pct) + "</td></tr>";
   H += "<tr><td class='mut'>Gross profit</td><td class='r pos'>" + RepMoney(gp) + "</td></tr>";
   H += "<tr><td class='mut'>Gross loss</td><td class='r neg'>" + RepMoney(gl) + "</td></tr>";
   H += "<tr><td class='mut'>Profit factor</td><td class='r'>" + DoubleToString(pf, 2) + "</td></tr>";
   H += "<tr><td class='mut'>Expected payoff</td><td class='r " + RepCls(expectancy) + "'>" + RepSignedMoney(expectancy) + "</td></tr>";
   H += "<tr><td class='mut'>Recovery factor</td><td class='r'>" + DoubleToString(recovery, 2) + "</td></tr>";
   H += "</tbody></table>";
   H += "<table><tbody>";
   H += "<tr><td class='mut'>Total trades</td><td class='r'>" + IntegerToString(n) + "</td></tr>";
   H += "<tr><td class='mut'>Winning / losing / BE</td><td class='r'>" + IntegerToString(wins) + " / " + IntegerToString(losses) + " / " + IntegerToString(be) + "</td></tr>";
   H += "<tr><td class='mut'>Win rate</td><td class='r'>" + DoubleToString(win_rate, 1) + "%</td></tr>";
   H += "<tr><td class='mut'>Average win</td><td class='r pos'>" + RepMoney(avg_win) + "</td></tr>";
   H += "<tr><td class='mut'>Average loss</td><td class='r neg'>" + RepMoney(avg_loss) + "</td></tr>";
   H += "<tr><td class='mut'>Payoff ratio</td><td class='r'>" + DoubleToString(payoff, 2) + "</td></tr>";
   H += "<tr><td class='mut'>Largest win</td><td class='r pos'>" + RepMoney(best_trade) + "</td></tr>";
   H += "<tr><td class='mut'>Largest loss</td><td class='r neg'>" + RepMoney(worst_trade) + "</td></tr>";
   H += "<tr><td class='mut'>Max consecutive wins / losses</td><td class='r'>" + IntegerToString(max_w) + " / " + IntegerToString(max_l) + "</td></tr>";
   H += "</tbody></table>";
   H += "<table><tbody>";
   H += "<tr><td class='mut'>Max drawdown</td><td class='r neg'>" + RepMoney(max_dd) + " (" + DoubleToString(max_dd_pct, 2) + "%)</td></tr>";
   H += "<tr><td class='mut'>Total volume</td><td class='r'>" + DoubleToString(total_lots, 2) + " lots</td></tr>";
   H += "<tr><td class='mut'>Average lot per trade</td><td class='r'>" + DoubleToString(avg_lots, 2) + "</td></tr>";
   H += "<tr><td class='mut'>Long trades / win %</td><td class='r'>" + IntegerToString(longs) + " / " + DoubleToString(long_wr, 1) + "%</td></tr>";
   H += "<tr><td class='mut'>Short trades / win %</td><td class='r'>" + IntegerToString(shorts) + " / " + DoubleToString(short_wr, 1) + "%</td></tr>";
   H += "<tr><td class='mut'>Average holding time</td><td class='r'>" + RepDur(avg_dur) + "</td></tr>";
   H += "<tr><td class='mut'>Longest holding time</td><td class='r'>" + RepDur(dur_max) + "</td></tr>";
   H += "<tr><td class='mut'>Trading days</td><td class='r'>" + IntegerToString(m_pa_day_count) + "</td></tr>";
   H += "<tr><td class='mut'>Avg profit per trading day</td><td class='r " + RepCls((m_pa_day_count > 0) ? total_net / (double)m_pa_day_count : 0.0) + "'>" + RepSignedMoney((m_pa_day_count > 0) ? total_net / (double)m_pa_day_count : 0.0) + "</td></tr>";
   H += "</tbody></table>";
   H += "</div></div>";

   //--- What-if scenarios
   double wi_base = 0.0, wi_strat = 0.0, wi_hour = 0.0, wi_both = 0.0;
   int    wi_c_base = 0, wi_c_strat = 0, wi_c_hour = 0, wi_c_both = 0;
   double top_w[];
   ArrayResize(top_w, 5);
   ArrayInitialize(top_w, 0.0);
   for(int i = 0; i < 5; i++) top_w[i] = 0.0;
   for(int k = 0; k < n; k++)
     {
      int id = order[k];
      double pv = net[id];
      int si = magic[id] - InpMagicNumber - 1;
      int hr = TimeHour(ct[id]);
      bool drop_s = (si == 1 || si == 2 || si == 8);   // S2, S3, S9
      bool drop_h = CsvHasInt(InpBlockHours, hr);
      wi_base += pv;  wi_c_base++;
      if(!drop_s) { wi_strat += pv; wi_c_strat++; }
      if(!drop_h) { wi_hour  += pv; wi_c_hour++; }
      if(!drop_s && !drop_h) { wi_both += pv; wi_c_both++; }
      if(pv > top_w[4])
        {
         top_w[4] = pv;
         for(int q = 4; q > 0; q--)
           {
            if(top_w[q] > top_w[q - 1])
              {
               double tmp = top_w[q]; top_w[q] = top_w[q - 1]; top_w[q - 1] = tmp;
              }
           }
        }
     }
   double best1 = top_w[0];
   double best5 = top_w[0] + top_w[1] + top_w[2] + top_w[3] + top_w[4];

   H += "<div class='grid g2b'>";
   H += "<div class='card'><h3>What-If Scenarios (closed trades only)</h3>";
   H += "<table><thead><tr><th>Scenario</th><th class='r'>Trades</th><th class='r'>Net</th><th class='r'>vs base</th></tr></thead><tbody>";
   H += "<tr><td>Base run</td><td class='r'>" + IntegerToString(wi_c_base) + "</td><td class='r " + RepCls(wi_base) + "'>" + RepSignedMoney(wi_base) + "</td><td class='r mut'>-</td></tr>";
   H += "<tr><td>Without S2 + S3 + S9</td><td class='r'>" + IntegerToString(wi_c_strat) + "</td><td class='r " + RepCls(wi_strat) + "'>" + RepSignedMoney(wi_strat) + "</td><td class='r " + RepCls(wi_strat - wi_base) + "'>" + RepSignedMoney(wi_strat - wi_base) + "</td></tr>";
   H += "<tr><td>Without hours " + InpBlockHours + "</td><td class='r'>" + IntegerToString(wi_c_hour) + "</td><td class='r " + RepCls(wi_hour) + "'>" + RepSignedMoney(wi_hour) + "</td><td class='r " + RepCls(wi_hour - wi_base) + "'>" + RepSignedMoney(wi_hour - wi_base) + "</td></tr>";
   H += "<tr><td>Both filters</td><td class='r'>" + IntegerToString(wi_c_both) + "</td><td class='r " + RepCls(wi_both) + "'>" + RepSignedMoney(wi_both) + "</td><td class='r " + RepCls(wi_both - wi_base) + "'>" + RepSignedMoney(wi_both - wi_base) + "</td></tr>";
   H += "<tr><td>Without best trade</td><td class='r'>" + IntegerToString((wi_c_base > 1) ? wi_c_base - 1 : 0) + "</td><td class='r " + RepCls(wi_base - best1) + "'>" + RepSignedMoney(wi_base - best1) + "</td><td class='r " + RepCls(-best1) + "'>" + RepSignedMoney(-best1) + "</td></tr>";
   H += "<tr><td>Without best 5 trades</td><td class='r'>" + IntegerToString((wi_c_base > 5) ? wi_c_base - 5 : 0) + "</td><td class='r " + RepCls(wi_base - best5) + "'>" + RepSignedMoney(wi_base - best5) + "</td><td class='r " + RepCls(-best5) + "'>" + RepSignedMoney(-best5) + "</td></tr>";
   H += "</tbody></table>";
   H += "<div class='sub' style='margin-top:8px'>What-if applies the filter to the trades that already ran (no re-entry effects). Values come from input block 6.</div>";
   H += "</div>";

   //--- Slippage / spread stress
   double tv = MarketInfo(Symbol(), MODE_TICKVALUE);
   double ts = MarketInfo(Symbol(), MODE_TICKSIZE);
   double per_unit = (ts > 0.0) ? tv / ts : 0.0;
   H += "<div class='card'><h3>Slippage Stress Test</h3>";
   H += "<table><thead><tr><th>Extra slippage</th><th class='r'>Cost</th><th class='r'>Net after</th><th class='r'>% of net kept</th></tr></thead><tbody>";
   int lv[]; int lvn = ParseCsvInts(InpHtmlStressPoints, lv);
   for(int r2 = 0; r2 < lvn; r2++)
     {
      double scost = 0.0;
      for(int k = 0; k < n; k++)
         scost += lots[order[k]] * per_unit * (double)lv[r2] * Point;
      double safter = total_net - scost;
      double skept  = (MathAbs(total_net) > 0.0) ? (safter / total_net) * 100.0 : 0.0;
      H += "<tr><td>" + IntegerToString(lv[r2]) + " points / trade</td><td class='r neg'>-" + RepMoney(scost) + "</td>";
      H += "<td class='r " + RepCls(safter) + "'>" + RepSignedMoney(safter) + "</td>";
      H += "<td class='r'>" + DoubleToString(skept, 1) + "%</td></tr>";
     }
   H += "<tr><td>No extra slippage (as tested)</td><td class='r'>$0.00</td><td class='r " + RepCls(total_net) + "'>" + RepSignedMoney(total_net) + "</td><td class='r'>100.0%</td></tr>";
   H += "</tbody></table>";
   H += "<div class='sub' style='margin-top:8px'>Cost = lots x contract value x points on every closed trade. On XAUUSDr 0.01 lot, 25 points = $0.25 per trade.</div>";
   H += "</div></div>";

   //--- Trade list (newest first, capped)
   int cap = 300;
   int rows_shown = 0;
   H += "<div class='card' style='margin-top:14px'><h3>Closed Trades (newest first, max " + IntegerToString(cap) + ")</h3>";
   H += "<table><thead><tr><th>#</th><th>Close time</th><th>Dir</th><th class='r'>Lots</th><th class='r'>Net</th><th class='r'>Held</th><th class='r'>Strategy</th></tr></thead><tbody>";
   for(int k = n - 1; k >= 0 && rows_shown < cap; k--)
     {
      int id = order[k];
      string dir = (typ[id] == OP_BUY) ? "BUY" : "SELL";
      string dcol = (typ[id] == OP_BUY) ? "#38bdf8" : "#ff5f82";
      H += "<tr>";
      H += "<td class='mut'>" + IntegerToString(k + 1) + "</td>";
      H += "<td>" + TimeToString(ct[id], TIME_DATE|TIME_MINUTES) + "</td>";
      H += "<td style='color:" + dcol + ";font-weight:700'>" + dir + "</td>";
      H += "<td class='r'>" + DoubleToString(lots[id], 2) + "</td>";
      H += "<td class='r " + RepCls(net[id]) + "'>" + RepSignedMoney(net[id]) + "</td>";
      H += "<td class='r mut'>" + RepDur(dur[id]) + "</td>";
      H += "<td class='r mut'>S" + IntegerToString(magic[id] - InpMagicNumber) + "</td>";
      H += "</tr>";
      rows_shown++;
     }
   H += "</tbody></table>";
   if(n > cap)
      H += "<div class='sub' style='margin-top:8px'>Showing the most recent " + IntegerToString(cap) + " of " + IntegerToString(n) + " closed trades.</div>";
   H += "</div>";

   //--- Footer
   H += "<div class='foot'>Generated " + TimeToString(TimeLocal(), TIME_DATE|TIME_SECONDS) + " by Gold X9 EA build 5.19 (MQL4 native, offline report).<br>";
   H += "Start balance is an estimate (current balance minus total EA net profit) so deposits/withdrawals made during the run are not represented.<br>";
   H += "All figures are net of commission and swap, closed EA trades only (symbol " + Symbol() + ", magic " + IntegerToString(InpMagicNumber + 1) + ".." + IntegerToString(InpMagicNumber + 9) + ").</div>";
   H += "</div></body></html>";

   //--- 9) File name + write (MQL4\Files AND Common\Files)
   RepWriteFile(ReportBaseName(), H, final_report);

   //--- 9b) Full CSV export of every closed trade
   if(InpHtmlCsvExport && final_report)
     {
      string csv = "ticket;open_time;close_time;direction;lots;strategy;magic;duration_min;net\r\n";
      for(int k = 0; k < n; k++)
        {
         int id = order[k];
         csv = csv + IntegerToString(m_rep_tickets[id]) + ";" +
               TimeToString(ot[id], TIME_DATE|TIME_SECONDS) + ";" +
               TimeToString(ct[id], TIME_DATE|TIME_SECONDS) + ";" +
               ((typ[id] == OP_BUY) ? "BUY" : "SELL") + ";" +
               DoubleToString(lots[id], 2) + ";" +
               "S" + IntegerToString(magic[id] - InpMagicNumber) + ";" +
               IntegerToString(magic[id]) + ";" +
               IntegerToString((int)MathRound(dur[id])) + ";" +
               DoubleToString(net[id], 2) + "\r\n";
        }
      bool csv_local  = RepWriteTo(ReportBaseName() + "_trades.csv", csv, false);
      bool csv_common = RepWriteTo(ReportBaseName() + "_trades.csv", csv, true);
      if(!IsOptimization())
         Print("Gold X9 trade CSV: ", IntegerToString(n), " rows -> local=",
               (csv_local ? "OK" : "FAIL"), " common=", (csv_common ? "OK" : "FAIL"));
     }
   if(final_report)
      Print("Gold X9 report data: history=", m_rep_hist_total, " EA trades=", n,
            " other-symbol=", m_rep_other_sym, " other-magic=", m_rep_bad_magic,
            " pending=", m_rep_pending, " net=", DoubleToString(total_net, 2));
  }

//+------------------------------------------------------------------+
//| Helpers                                                          |
//+------------------------------------------------------------------+
string TFToString(ENUM_TIMEFRAMES tf)
  {
   switch(tf)
     {
      case PERIOD_M1:  return "M1";
      case PERIOD_M5:  return "M5";
      case PERIOD_M15: return "M15";
      case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";
      case PERIOD_H4:  return "H4";
      case PERIOD_D1:  return "D1";
      case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN";
      default:         return "TF";
     }
  }

string FreqToString(ENUM_TRADE_FREQ f)
  {
   switch(f)
     {
      case FREQ_EXTREMELY_LOW: return "XLOW";
      case FREQ_LOW:           return "LOW";
      case FREQ_MODERATE:      return "MOD";
      case FREQ_HIGH:          return "HIGH";
      case FREQ_VERY_HIGH:     return "VHIGH";
      case FREQ_MANUAL:        return "MANUAL";
      default:                 return "?";
     }
  }

//+------------------------------------------------------------------+
//| Native MQL4 GUI Primitives (Solid Raised + Neon)                 |
//+------------------------------------------------------------------+
void CreateOrUpdateRect(string name, int x, int y, int w, int h, color bg_color, color border_color)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
     }
   //--- Thin strips (accent bars / dividers) stay flat so they render 1px crisp
   bool solid_raised = (InpEnableNeonEffect && h >= 8 && w >= 8);
   ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, solid_raised ? BORDER_RAISED : BORDER_FLAT);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg_color);
   ObjectSetInteger(0, name, OBJPROP_COLOR, border_color);
  }

//+------------------------------------------------------------------+
//| Native Neon Halo — 3 concentric neon tube layers around a panel  |
//| Each layer = 4 thin OBJ_RECTANGLE_LABEL strips (hollow glow rim) |
//+------------------------------------------------------------------+
void CreateNeonHalo(string prefix, int x, int y, int w, int h, color neon_core, color neon_mid, color neon_dim)
  {
   if(!InpEnableNeonEffect)
     {
      ObjectDelete(0, prefix + "HaloO_T");  ObjectDelete(0, prefix + "HaloO_B");
      ObjectDelete(0, prefix + "HaloO_L");  ObjectDelete(0, prefix + "HaloO_R");
      ObjectDelete(0, prefix + "HaloM_T");  ObjectDelete(0, prefix + "HaloM_B");
      ObjectDelete(0, prefix + "HaloM_L");  ObjectDelete(0, prefix + "HaloM_R");
      ObjectDelete(0, prefix + "HaloC_T");  ObjectDelete(0, prefix + "HaloC_B");
      ObjectDelete(0, prefix + "HaloC_L");  ObjectDelete(0, prefix + "HaloC_R");
      return;
     }

   //--- Layer 1: outer diffused neon halo (5px out, 2px thick)
   int o = 5, t = 2;
   CreateOrUpdateRect(prefix + "HaloO_T", x - o,         y - o,         w + 2*o, t, neon_dim, neon_dim);
   CreateOrUpdateRect(prefix + "HaloO_B", x - o,         y + h + o - t, w + 2*o, t, neon_dim, neon_dim);
   CreateOrUpdateRect(prefix + "HaloO_L", x - o,         y - o,         t,       h + 2*o, neon_dim, neon_dim);
   CreateOrUpdateRect(prefix + "HaloO_R", x + w + o - t, y - o,         t,       h + 2*o, neon_dim, neon_dim);

   //--- Layer 2: mid glow rim (2px out, 2px thick)
   int m = 2;
   CreateOrUpdateRect(prefix + "HaloM_T", x - m,         y - m,         w + 2*m, t, neon_mid, neon_mid);
   CreateOrUpdateRect(prefix + "HaloM_B", x - m,         y + h + m - t, w + 2*m, t, neon_mid, neon_mid);
   CreateOrUpdateRect(prefix + "HaloM_L", x - m,         y - m,         t,       h + 2*m, neon_mid, neon_mid);
   CreateOrUpdateRect(prefix + "HaloM_R", x + w + m - t, y - m,         t,       h + 2*m, neon_mid, neon_mid);

   //--- Layer 3: bright inner neon filament (1px, tight to the frame)
   CreateOrUpdateRect(prefix + "HaloC_T", x - 1,         y - 1,         w + 2, 1, neon_core, neon_core);
   CreateOrUpdateRect(prefix + "HaloC_B", x - 1,         y + h,         w + 2, 1, neon_core, neon_core);
   CreateOrUpdateRect(prefix + "HaloC_L", x - 1,         y - 1,         1,     h + 2, neon_core, neon_core);
   CreateOrUpdateRect(prefix + "HaloC_R", x + w,         y - 1,         1,     h + 2, neon_core, neon_core);
  }

void CreateOrUpdateText(string name, string text, int x, int y, color text_color, int font_size, bool is_bold, string font_name)
  {
   CreateOrUpdateTextAnchored(name, text, x, y, text_color, font_size, is_bold, font_name, ANCHOR_LEFT_UPPER);
  }

void CreateOrUpdateTextAnchored(string name, string text, int x, int y, color text_color, int font_size, bool is_bold, string font_name, ENUM_ANCHOR_POINT anchor)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
     }
   string font = font_name;
   if(is_bold && StringFind(font_name, "Bold") < 0)
      font = font_name + " Bold";
   ObjectSetInteger(0, name, OBJPROP_ANCHOR, anchor);
   ObjectSetString(0, name, OBJPROP_FONT, font);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, font_size);
   ObjectSetInteger(0, name, OBJPROP_COLOR, text_color);
  }

void CreateOrUpdateButtonEx(string name, string text, int x, int y, int w, int h, color bg_color, color text_color, color border_color, int font_size)
  {
   //--- Image skin: swap the native button for a baked 3-state bitmap
   if(InpUseImageSkin)
     {
      string pre = SkinSlug(text, w);
      if(StringLen(pre) > 0)
        {
         SkinRegisterButton(name, pre, x, y, w, h);
         return;
        }
     }

   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetString(0, name, OBJPROP_FONT, "Segoe UI Bold");
     }
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetString(0, name, OBJPROP_TEXT, text);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, font_size);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg_color);
   ObjectSetInteger(0, name, OBJPROP_COLOR, text_color);
   ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, border_color);
  }
//+------------------------------------------------------------------+