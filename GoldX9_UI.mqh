//+------------------------------------------------------------------+
//|                                             GoldX9_UI.mqh         |
//|      Gold X9 v5.27 - REFERENCE-LOCKED UI RECONSTRUCTION LAYER    |
//|                                                                  |
//|  Full-screen dashboard overlay:                                   |
//|   LEFT  (27.5%) : brand header / account / risk / open trades /   |
//|                   nine-strategies status                          |
//|   CENTER(41.9%) : market telemetry bar / chart header / chart     |
//|                   surface (native chart shows through) / custom   |
//|                   price+time scales / chart toolbar / command dock|
//|   RIGHT (27.5%) : profit analyzer / equity curve                  |
//|   FOOTER        : ambient band that covers the native time scale  |
//|                                                                  |
//|  All financial values are live MT4 data. Trading logic is never   |
//|  touched from this file - only display + input routing.           |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Palette sampled from the approved reference image                 |
//+------------------------------------------------------------------+
#define X9C_PAGE      C'4,8,14'
#define X9C_PANEL     C'13,18,26'
#define X9C_PANEL2    C'16,21,29'
#define X9C_CARD      C'18,24,33'
#define X9C_BORDER    C'59,65,75'
#define X9C_BORDER2   C'36,42,52'
#define X9C_HILITE    C'44,51,63'
#define X9C_SHADOW    C'6,8,12'
#define X9C_GOLD      C'213,172,72'
#define X9C_GOLD_LT   C'244,212,123'
#define X9C_TEXT      C'230,237,245'
#define X9C_WHITE     C'255,255,255'
#define X9C_MUTED     C'138,148,166'
#define X9C_DIM       C'96,106,122'
#define X9C_GREEN     C'32,217,138'
#define X9C_RED       C'240,68,85'
#define X9C_AMBER     C'240,166,60'
#define X9C_CYAN      C'49,200,232'
#define X9C_PURPLE    C'164,91,255'
#define X9C_BLUE      C'90,178,255'
#define X9C_TEAL      C'45,212,191'
#define X9C_ROW       C'15,21,29'
#define X9C_ROW_ALT   C'19,26,35'
#define X9C_HEADBG    C'19,27,40'
#define X9C_TELEBG    C'7,11,17'
#define X9C_HAIR      C'26,33,44'
#define X9C_COLHDR    C'16,22,30'

#define X9_PI         3.14159265358979323846

// gauge / donut raster canvases
#define X9G_W         186
#define X9G_H         58
#define X9D_S         44

//+------------------------------------------------------------------+
//| Plain thousand-separated number (EQ axis labels)                  |
//+------------------------------------------------------------------+
string X9EqNum(double v)
  {
   long iv = (long)MathRound(v);
   bool neg = (iv < 0);
   if(neg) iv = -iv;
   string t = IntegerToString(iv);
   string out = "";
   int len = StringLen(t);
   for(int i = 0; i < len; i++)
     {
      if(i > 0 && (((len - i) % 3) == 0))
         out += ",";
      out += StringSubstr(t, i, 1);
     }
   return((neg ? "-" : "") + out);
  }

//+------------------------------------------------------------------+
//| Money with thousands separators ("1,248.75")                      |
//+------------------------------------------------------------------+
string X9Money(double v)
  {
   bool neg = (v < 0.0);
   long iv  = (long)MathRound(MathAbs(v) * 100.0);
   long whole = iv / 100;
   int  frac  = (int)(iv % 100);
   string t = IntegerToString(whole);
   string out = "";
   int len = StringLen(t);
   for(int i = 0; i < len; i++)
     {
      if(i > 0 && (((len - i) % 3) == 0))
         out += ",";
      out += StringSubstr(t, i, 1);
     }
   return((neg ? "-" : "") + out + "." + (frac < 10 ? "0" : "") + IntegerToString(frac));
  }

//+------------------------------------------------------------------+
//| Layout globals (recomputed by X9Layout on every chart resize)     |
//+------------------------------------------------------------------+
int               m_x9_cw              = 0;
int               m_x9_ch              = 0;
int               m_x9_lx              = 0;      // left column
int               m_x9_lw              = 0;
int               m_x9_rx              = 0;      // right column
int               m_x9_rw              = 0;
int               m_x9_cx0             = 0;      // center span
int               m_x9_cx1             = 0;
int               m_x9_bot             = 0;      // dock bottom line
int               m_x9_pbot            = 0;      // side-panel bottom line
int               m_x9_foot_y          = 0;
int               m_x9_foot_h          = 0;
int               m_x9_tele_y          = 0;
int               m_x9_tele_h          = 0;
int               m_x9_hdr_y           = 0;
int               m_x9_hdr_h           = 0;
int               m_x9_hole_y0         = 0;
int               m_x9_hole_y1         = 0;
int               m_x9_tb_y            = 0;
int               m_x9_tb_h            = 0;
int               m_x9_dk_y            = 0;
int               m_x9_dk_h            = 0;
int               m_x9_brand_y         = 0;
int               m_x9_brand_h         = 0;
int               m_x9_acct_y          = 0;
int               m_x9_acct_h          = 0;
int               m_x9_risk_y          = 0;
int               m_x9_risk_h          = 0;
int               m_x9_trade_y         = 0;
int               m_x9_trade_h         = 0;
int               m_x9_strat_y         = 0;
int               m_x9_strat_h         = 0;
int               m_x9_pa_y            = 0;
int               m_x9_pa_h            = 0;
int               m_x9_eq_y            = 0;
int               m_x9_eq_h            = 0;
string            m_x9_sig             = "";

// UI state
bool              m_x9_focus           = false;  // "fullscreen" clean-chart mode
bool              m_x9_settings        = false;  // chart settings popover
int               m_pa_sel             = 3;      // 0 TODAY / 1 WEEK / 2 MONTH / 3 ALL

// display-only replay cursor (never touches trading)
bool              m_x9_rep             = false;
bool              m_x9_rep_play        = false;
int               m_x9_rep_bar         = 0;
uint              m_x9_rep_ms          = 0;

// high-low lines toggle
bool              m_x9_hilo            = false;

// gauge / donut raster resources
uint              m_x9g_px[];
string            m_x9g_res            = "::GoldX9_Gauges";
uint              m_x9d_px[];
string            m_x9d_res            = "::GoldX9_Donut";

//+------------------------------------------------------------------+
//| Tiny helpers                                                      |
//+------------------------------------------------------------------+
int X9ClampI(int v, int lo, int hi)
  {
   if(v < lo) return(lo);
   if(v > hi) return(hi);
   return(v);
  }

int X9RgbR(color c) { int v = (int)c; return(v & 0xFF); }
int X9RgbG(color c) { int v = (int)c; return((v >> 8) & 0xFF); }
int X9RgbB(color c) { int v = (int)c; return((v >> 16) & 0xFF); }

uint X9ARGB(uchar a, uchar r, uchar g, uchar b)
  {
   return(((uint)a << 24) | ((uint)r << 16) | ((uint)g << 8) | (uint)b);
  }

uint X9ClrARGB(color c, uchar a = 255)
  {
   return(X9ARGB(a, (uchar)X9RgbR(c), (uchar)X9RgbG(c), (uchar)X9RgbB(c)));
  }

//+------------------------------------------------------------------+
//| Native object primitives                                          |
//+------------------------------------------------------------------+
void X9Rect(string name, int x, int y, int w, int h, color bg, color bd)
  {
   if(w <= 0 || h <= 0)
     {
      ObjectDelete(0, name);
      return;
     }
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
     }
   ObjectSetInteger(0, name, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, name, OBJPROP_COLOR, bd);
  }

void X9Txt(string name, string text, int x, int y, color clr, int fs, bool bold, string font)
  {
   CreateOrUpdateText(name, text, x, y, clr, fs, bold, font);
  }

void X9TxtC(string name, string text, int cx, int cy, color clr, int fs, bool bold, string font)
  {
   CreateOrUpdateTextAnchored(name, text, cx, cy, clr, fs, bold, font, ANCHOR_CENTER);
  }

void X9TxtR(string name, string text, int x, int y, color clr, int fs, bool bold, string font)
  {
   CreateOrUpdateTextAnchored(name, text, x, y, clr, fs, bold, font, ANCHOR_RIGHT_UPPER);
  }

//--- panel body: crisp border + raised interior + top highlight + bottom shade
void X9PanelBox(string pfx, int x, int y, int w, int h)
  {
   X9Rect(pfx + "Bg", x, y, w, h, X9C_PANEL, X9C_BORDER);
   X9Rect(pfx + "Hi", x + 1, y + 1, w - 2, 1, X9C_HILITE, X9C_HILITE);
   X9Rect(pfx + "Sh", x + 1, y + h - 2, w - 2, 1, X9C_SHADOW, X9C_SHADOW);
  }

//--- section header: icon (asset) + gold title + optional right badge + rule
void X9SectionHead(string pfx, int x, int y, int w, string icon, string title, string badge, color badge_clr)
  {
   if(SkinOn() && StringLen(icon) > 0)
     {
      ObjectDelete(0, pfx + "IcoV");
      SkinImage(pfx + "Ico", x + 9, y + 5, 18, 18, SkinPath(icon));
     }
   else
     {
      ObjectDelete(0, pfx + "Ico");
      X9Rect(pfx + "IcoV", x + 11, y + 7, 12, 12, X9C_GOLD, X9C_GOLD);
     }
   int tx = x + ((SkinOn() && StringLen(icon) > 0) ? 33 : 28);
   X9Txt(pfx + "Title", title, tx, y + 6, X9C_GOLD, 8, true, "Segoe UI");
   if(StringLen(badge) > 0)
      X9TxtR(pfx + "Badge", badge, x + w - 10, y + 7, badge_clr, 7, true, "Consolas");
   else
      ObjectDelete(0, pfx + "Badge");
   ObjectDelete(0, pfx + "Rule");
  }

//+------------------------------------------------------------------+
//| Hit-registry helpers (bitmap buttons answer plain chart clicks)   |
//+------------------------------------------------------------------+
void X9RegClear(string pre)
  {
   for(int i = m_sk_btn_n - 1; i >= 0; i--)
     {
      if(StringFind(m_sk_btn_name[i], pre) != 0)
         continue;
      for(int j = i; j < m_sk_btn_n - 1; j++)
        {
         m_sk_btn_name[j] = m_sk_btn_name[j + 1];
         m_sk_btn_slug[j] = m_sk_btn_slug[j + 1];
         m_sk_btn_x[j]    = m_sk_btn_x[j + 1];
         m_sk_btn_y[j]    = m_sk_btn_y[j + 1];
         m_sk_btn_w[j]    = m_sk_btn_w[j + 1];
         m_sk_btn_h[j]    = m_sk_btn_h[j + 1];
        }
      m_sk_btn_n--;
     }
  }

//--- unified button: bitmap skin (asset pack) or native fallback
void X9Btn(string name, string slug, string caption, int x, int y, int w, int h,
           color bg, color fg, color bd, int fs)
  {
   if(SkinOn() && StringLen(slug) > 0)
      SkinRegisterButton(name, slug, x, y, w, h);
   else
      CreateOrUpdateButtonEx(name, caption, x, y, w, h, bg, fg, bd, fs);
  }

//--- flat vector bullion stack (fallback when the asset pack is off)
void X9Bullion(string pfx, int x, int y)
  {
   X9Rect(pfx + "a",  x,       y + 14, 17, 12, C'214,160,40', C'150,104,20');
   X9Rect(pfx + "b",  x + 19,  y + 14, 17, 12, C'214,160,40', C'150,104,20');
   X9Rect(pfx + "c",  x + 9,   y + 1,  17, 12, C'234,182,56', C'150,104,20');
   X9Rect(pfx + "h1", x + 1,   y + 15, 15, 3,  C'252,226,140', C'252,226,140');
   X9Rect(pfx + "h2", x + 20,  y + 15, 15, 3,  C'252,226,140', C'252,226,140');
   X9Rect(pfx + "h3", x + 10,  y + 2,  15, 3,  C'255,236,160', C'255,236,160');
  }

void X9ResetBtnState(string name)
  {
   if(ObjectFind(0, name) >= 0 && (int)ObjectGetInteger(0, name, OBJPROP_TYPE) == OBJ_BUTTON)
      ObjectSetInteger(0, name, OBJPROP_STATE, false);
  }

//--- outline-only rect (transparent center) for active-state highlights
void X9Outline(string pfx, int x, int y, int w, int h, color clr)
  {
   X9Rect(pfx + "T", x, y, w, 1, clr, clr);
   X9Rect(pfx + "B", x, y + h - 1, w, 1, clr, clr);
   X9Rect(pfx + "L", x, y, 1, h, clr, clr);
   X9Rect(pfx + "R", x + w - 1, y, 1, h, clr, clr);
  }

//--- hide native chart chrome so the dashboard owns the whole window
void X9ApplyChartChrome()
  {
   ChartSetInteger(0, CHART_SHOW_OHLC, false);
   ChartSetInteger(0, CHART_SHOW_PRICE_SCALE, false);
   ChartSetInteger(0, CHART_SHOW_DATE_SCALE, false);
  }

//+------------------------------------------------------------------+
//| LAYOUT - normalized proportions of the reference canvas           |
//+------------------------------------------------------------------+
void X9Layout()
  {
   int cw = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS, 0);
   int ch = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(cw <= 0) cw = 1280;
   if(ch <= 0) ch = 760;

   m_x9_cw = cw;
   m_x9_ch = ch;

   double k = (double)ch / 768.0;
   if(k < 0.82) k = 0.82;
   if(k > 1.30) k = 1.30;

   int M = 10;
   int G = 10;
   int gap = (int)MathRound(10.0 * k);
   if(gap < 7) gap = 7;

   //--- columns: left 27.5% / center rest / right 27.5% (reference)
   int col_min = (cw - 330) / 2;
   if(col_min > 320) col_min = 320;
   if(col_min < 200) col_min = 200;
   int lw = (int)MathRound(cw * 0.275);
   lw = X9ClampI(lw, col_min, 440);
   int rw = (int)MathRound(cw * 0.275);
   rw = X9ClampI(rw, col_min, 470);
   m_x9_lx = M;
   m_x9_lw = lw;
   m_x9_rx = cw - M - rw;
   m_x9_rw = rw;
   m_x9_cx0 = M + lw + G;
   m_x9_cx1 = cw - M - rw - G;
   if(m_x9_cx1 - m_x9_cx0 < 300)
      m_x9_cx1 = m_x9_cx0 + 300;

   //--- footer band covers the native time scale
   m_x9_foot_h = (int)MathRound(35.0 * k);
   m_x9_foot_h = X9ClampI(m_x9_foot_h, 26, 48);
   m_x9_foot_y = ch - m_x9_foot_h;
   m_x9_bot    = m_x9_foot_y - 14;              // dock bottom
   m_x9_pbot   = m_x9_bot - 12;                 // side panels bottom

   //--- center stack (reference: tele 10..74, header 84..122, hole..579,
   //--- toolbar 589..631, dock 641..719 at 1365x768)
   m_x9_tele_h = X9ClampI((int)MathRound(64.0 * k), 48, 84);
   m_x9_tele_y = M;
   m_x9_hdr_h  = X9ClampI((int)MathRound(38.0 * k), 30, 50);
   m_x9_hdr_y  = m_x9_tele_y + m_x9_tele_h + G;
   m_x9_dk_h   = X9ClampI((int)MathRound(78.0 * k), 58, 100);
   m_x9_dk_y   = m_x9_bot - m_x9_dk_h;
   m_x9_tb_h   = X9ClampI((int)MathRound(42.0 * k), 32, 54);
   m_x9_tb_y   = m_x9_dk_y - G - m_x9_tb_h;
   m_x9_hole_y0 = m_x9_hdr_y + m_x9_hdr_h;
   m_x9_hole_y1 = m_x9_tb_y - G;
   if(m_x9_hole_y1 < m_x9_hole_y0 + 80)
      m_x9_hole_y1 = m_x9_hole_y0 + 80;

   //--- left stack
   m_x9_brand_h = X9ClampI((int)MathRound(70.0 * k), 54, 88);
   m_x9_acct_h  = X9ClampI((int)MathRound(111.0 * k), 84, 142);
   m_x9_risk_h  = X9ClampI((int)MathRound(110.0 * k), 90, 142);
   m_x9_strat_h = X9ClampI((int)MathRound(237.0 * k), 176, 300);

   m_x9_brand_y = M;
   m_x9_acct_y  = m_x9_brand_y + m_x9_brand_h + gap;
   m_x9_risk_y  = m_x9_acct_y + m_x9_acct_h + gap;
   int used = m_x9_risk_y + m_x9_risk_h + gap + m_x9_strat_h + gap;
   m_x9_trade_h = m_x9_pbot - used;         // trades sits between risk and strat
   // recompute exact positions:
   m_x9_trade_y = m_x9_risk_y + m_x9_risk_h + gap;
   m_x9_strat_y = m_x9_trade_y + m_x9_trade_h + gap;
   if(m_x9_trade_h < 66)
     {
      // squeeze the stack (very short charts): shrink account, risk, strategy
      int deficit = 66 - m_x9_trade_h;
      int take1 = MathMin(deficit, MathMax(0, m_x9_acct_h - 84));
      m_x9_acct_h -= take1; deficit -= take1;
      int take2 = MathMin(deficit, MathMax(0, m_x9_risk_h - 90));
      m_x9_risk_h -= take2; deficit -= take2;
      int take3 = MathMin(deficit, MathMax(0, m_x9_strat_h - 176));
      m_x9_strat_h -= take3;
      m_x9_acct_y  = m_x9_brand_y + m_x9_brand_h + gap;
      m_x9_risk_y  = m_x9_acct_y + m_x9_acct_h + gap;
      m_x9_trade_y = m_x9_risk_y + m_x9_risk_h + gap;
      m_x9_trade_h = 66;
      m_x9_strat_y = m_x9_trade_y + m_x9_trade_h + gap;
     }
   if(m_x9_strat_y + m_x9_strat_h > m_x9_pbot)
      m_x9_strat_h = m_x9_pbot - m_x9_strat_y;

   //--- right stack: profit analyzer ~54.5% / equity curve rest
   int r_avail = m_x9_pbot - M;
   if(r_avail < 470)
      m_x9_pa_h = r_avail / 2 - 5;
   else
      m_x9_pa_h = X9ClampI((int)MathRound((r_avail - G) * 0.545), 300, r_avail - 150);
   m_x9_pa_y = M;
   m_x9_eq_y = m_x9_pa_y + m_x9_pa_h + G;
   m_x9_eq_h = m_x9_pbot - m_x9_eq_y;
   if(m_x9_eq_h < 140)
      m_x9_eq_h = 140;
  }

//+------------------------------------------------------------------+
//| Gauge raster (segmented arc, drawn into an ARGB resource)         |
//+------------------------------------------------------------------+
void X9GClear(uint argb)
  {
   int need = X9G_W * X9G_H;
   if(ArraySize(m_x9g_px) != need)
      ArrayResize(m_x9g_px, need);
   for(int i = 0; i < need; i++)
      m_x9g_px[i] = argb;
  }

void X9GPut(int px, int py, uint argb)
  {
   if(px < 0 || py < 0 || px >= X9G_W || py >= X9G_H)
      return;
   m_x9g_px[py * X9G_W + px] = argb;
  }

void X9GArc(int cx, int cy, double r, double a0, double a1, int thick, uint argb)
  {
   for(double a = a0; a <= a1; a += 0.6)
     {
      double rad = a * X9_PI / 180.0;
      double ca  = MathCos(rad);
      double sa  = MathSin(rad);
      int t0 = -(thick / 2);
      int t1 =  (thick / 2);
      for(int t = t0; t <= t1; t++)
        {
         int px = (int)MathRound(cx + (r + t) * ca);
         int py = (int)MathRound(cy + (r + t) * sa);
         X9GPut(px, py, argb);
        }
     }
  }

void X9GaugeAt(int cx, double ratio, color fill)
  {
   int    cy = 38;
   int    r  = 27;
   int    th = 6;
   int    N  = 22;
   uint   track = X9ARGB(255, 34, 40, 50);
   uint   fc    = X9ClrARGB(fill);
   if(ratio < 0.0) ratio = 0.0;
   if(ratio > 1.0) ratio = 1.0;
   for(int i = 0; i < N; i++)
     {
      double f0 = 160.0 + (220.0 * i) / N;
      double f1 = 160.0 + (220.0 * (i + 1)) / N - 2.2;
      uint   c  = (((i + 0.5) / (double)N) <= ratio) ? fc : track;
      X9GArc(cx, cy, r, f0, f1, th, c);
     }
  }

void X9UploadGauges(int x, int y)
  {
   string bmp = GUI_EQ_PREFIX + "GaugeCanvas";   // reuse a stable, isolated prefix slot
   bmp = "GoldX9_GUI_GaugeCanvas";
   if(ResourceCreate(m_x9g_res, m_x9g_px, (uint)X9G_W, (uint)X9G_H, 0, 0, (uint)X9G_W, COLOR_FORMAT_ARGB_NORMALIZE))
     {
      if(ObjectFind(0, bmp) < 0)
        {
         ObjectCreate(0, bmp, OBJ_BITMAP_LABEL, 0, 0, 0);
         ObjectSetInteger(0, bmp, OBJPROP_CORNER, CORNER_LEFT_UPPER);
         ObjectSetInteger(0, bmp, OBJPROP_BACK, false);
         ObjectSetInteger(0, bmp, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, bmp, OBJPROP_HIDDEN, true);
         ObjectSetInteger(0, bmp, OBJPROP_XOFFSET, 0);
         ObjectSetInteger(0, bmp, OBJPROP_YOFFSET, 0);
        }
      ObjectSetInteger(0, bmp, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, bmp, OBJPROP_YDISTANCE, y);
      ObjectSetInteger(0, bmp, OBJPROP_XSIZE, X9G_W);
      ObjectSetInteger(0, bmp, OBJPROP_YSIZE, X9G_H);
      ObjectSetString(0, bmp, OBJPROP_BMPFILE, 0, m_x9g_res);
      ObjectSetString(0, bmp, OBJPROP_BMPFILE, 1, m_x9g_res);
     }
  }

//+------------------------------------------------------------------+
//| Win-rate donut raster                                             |
//+------------------------------------------------------------------+
void X9RenderDonut(int x, int y, double wr)
  {
   int need = X9D_S * X9D_S;
   if(ArraySize(m_x9d_px) != need)
      ArrayResize(m_x9d_px, need);
   for(int i = 0; i < need; i++)
      m_x9d_px[i] = X9ARGB(255, 18, 24, 33);

   double rr;
   for(double a = -90.0; a < 270.0; a += 0.7)
     {
      double frac = (a + 90.0) / 360.0;
      uint   c    = (frac <= wr / 100.0) ? X9ClrARGB(X9C_GREEN) : X9ARGB(255, 34, 40, 50);
      double rad  = a * X9_PI / 180.0;
      double ca   = MathCos(rad);
      double sa   = MathSin(rad);
      for(rr = 13.0; rr <= 20.0; rr += 0.5)
        {
         int px = (int)MathRound(22 + rr * ca);
         int py = (int)MathRound(22 + rr * sa);
         if(px >= 0 && py >= 0 && px < X9D_S && py < X9D_S)
            m_x9d_px[py * X9D_S + px] = c;
        }
     }
   // play glyph in the hub
   for(int ty = -6; ty <= 6; ty++)
     {
      int half = 6 - MathAbs(ty) / 2;
      for(int tx2 = 0; tx2 <= half; tx2++)
        {
         int px = 20 + tx2;
         int py = 22 + ty;
         if(px >= 0 && py >= 0 && px < X9D_S && py < X9D_S)
            m_x9d_px[py * X9D_S + px] = X9ClrARGB(X9C_CYAN);
        }
     }

   string bmp = "GoldX9_GUI_DonutCanvas";
   if(ResourceCreate(m_x9d_res, m_x9d_px, (uint)X9D_S, (uint)X9D_S, 0, 0, (uint)X9D_S, COLOR_FORMAT_ARGB_NORMALIZE))
     {
      if(ObjectFind(0, bmp) < 0)
        {
         ObjectCreate(0, bmp, OBJ_BITMAP_LABEL, 0, 0, 0);
         ObjectSetInteger(0, bmp, OBJPROP_CORNER, CORNER_LEFT_UPPER);
         ObjectSetInteger(0, bmp, OBJPROP_BACK, false);
         ObjectSetInteger(0, bmp, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, bmp, OBJPROP_HIDDEN, true);
        }
      ObjectSetInteger(0, bmp, OBJPROP_XDISTANCE, x);
      ObjectSetInteger(0, bmp, OBJPROP_YDISTANCE, y);
      ObjectSetInteger(0, bmp, OBJPROP_XSIZE, X9D_S);
      ObjectSetInteger(0, bmp, OBJPROP_YSIZE, X9D_S);
      ObjectSetString(0, bmp, OBJPROP_BMPFILE, 0, m_x9d_res);
      ObjectSetString(0, bmp, OBJPROP_BMPFILE, 1, m_x9d_res);
     }
  }

//+------------------------------------------------------------------+
//| LEFT 1 - brand header                                             |
//+------------------------------------------------------------------+
void RenderGoldX9Header(int x, int y, int w, int h)
  {
   int cap_w = 14;
   if(SkinOn())
     {
      int tile_w = w - 286 - cap_w;
      if(tile_w < 8)
        {
         SkinImage(GUI_PREFIX + "BrandL", x, y, w - cap_w, h, SkinPath("brand_l.bmp"));
         ObjectDelete(0, GUI_PREFIX + "BrandM");
        }
      else
        {
         SkinImage(GUI_PREFIX + "BrandL", x, y, 286, h, SkinPath("brand_l.bmp"));
         SkinImage(GUI_PREFIX + "BrandM", x + 286, y, tile_w, h, SkinPath("brand_m.bmp"));
        }
      SkinImage(GUI_PREFIX + "BrandR", x + w - cap_w, y, cap_w, h, SkinPath("brand_r.bmp"));
      ObjectDelete(0, GUI_PREFIX + "BrandV");
      ObjectDelete(0, GUI_PREFIX + "BrandSub");
     }
   else
     {
      X9Rect(GUI_PREFIX + "BrandBg", x, y, w, h, C'84,88,91', C'40,42,44');
      X9Rect(GUI_PREFIX + "BrandHi", x + 1, y + 1, w - 2, 1, C'150,155,158', C'150,155,158');
      X9Bullion(GUI_PREFIX + "Br", x + 34, y + 15);
      X9Txt(GUI_PREFIX + "BrandV", "Gold X9", x + 94, y + 11, X9C_GOLD, 15, true, "Segoe UI");
      X9Txt(GUI_PREFIX + "BrandSub", "Multi-Strategy EA v5.27", x + 96, y + 45, C'216,221,228', 8, false, "Segoe UI");
     }

   //--- legacy status chip removed (reference plate is clean metal)
   ObjectDelete(0, GUI_PREFIX + "BrandChip");
   ObjectDelete(0, GUI_PREFIX + "BrandChipIn");
   ObjectDelete(0, GUI_PREFIX + "BrandDot");
   ObjectDelete(0, GUI_PREFIX + "BrandSt");
  }

//+------------------------------------------------------------------+
//| LEFT 2 - account overview                                         |
//+------------------------------------------------------------------+
void RenderAccountOverview(int x, int y, int w, int h)
  {
   X9PanelBox(GUI_PREFIX + "Acct", x, y, w, h);
   X9SectionHead(GUI_PREFIX + "AcctH", x, y, w, "ico_account.bmp", "ACCOUNT OVERVIEW", "", 0);

   double balance     = AccountBalance();
   double equity      = AccountEquity();
   double free_margin = AccountFreeMargin();
   double margin      = AccountMargin();
   double margin_lvl  = (margin > 0.0) ? (equity / margin) * 100.0 : 0.0;
   double ref_peak    = MathMax(m_peak_equity, MathMax(balance, equity));
   double daily_dd    = (m_initial_daily_equity > 0.0)
                        ? MathMax(0.0, ((m_initial_daily_equity - equity) / m_initial_daily_equity) * 100.0) : 0.0;
   double total_dd    = (ref_peak > 0.0) ? MathMax(0.0, ((ref_peak - equity) / ref_peak) * 100.0) : 0.0;

   int top  = y + 30;
   int rows = 3;
   int pitch = (h - 34 - 6) / rows;
   if(pitch < 18) pitch = 18;

   string l1[3], v1[3];
   color  c1[3];
   l1[0] = "Balance";    v1[0] = "$" + X9Money(balance);    c1[0] = X9C_TEXT;
   l1[1] = "Equity";     v1[1] = "$" + X9Money(equity);     c1[1] = X9C_TEXT;
   l1[2] = "Free Margin"; v1[2] = "$" + X9Money(free_margin); c1[2] = X9C_TEXT;

   string l2[3], v2[3];
   color  c2[3];
   l2[0] = "Margin Level"; v2[0] = StringFormat("%.1f%%", margin_lvl);
   c2[0] = (margin_lvl >= 100.0) ? X9C_GREEN : X9C_RED;
   l2[1] = "Daily DD";     v2[1] = StringFormat("-%.2f%%", daily_dd);
   c2[1] = (daily_dd > 0.005) ? X9C_RED : X9C_GREEN;
   l2[2] = "Total DD";     v2[2] = StringFormat("-%.2f%%", total_dd);
   c2[2] = (total_dd > 0.005) ? X9C_RED : X9C_GREEN;

   int mid_x = x + (int)(w * 0.50);
   int val1  = x + (int)(w * 0.47);
   int lab2  = x + (int)(w * 0.53);
   int val2  = x + w - 12;

   for(int i = 0; i < rows; i++)
     {
      int ry = top + i * pitch;
      X9Txt(StringFormat("%sL1%d", GUI_PREFIX, i), l1[i], x + 12, ry, C'206,212,222', 7, false, "Segoe UI");
      X9TxtR(StringFormat("%sV1%d", GUI_PREFIX, i), v1[i], val1, ry, c1[i], 8, true, "Consolas");
      X9Txt(StringFormat("%sL2%d", GUI_PREFIX, i), l2[i], lab2, ry, C'206,212,222', 7, false, "Segoe UI");
      X9TxtR(StringFormat("%sV2%d", GUI_PREFIX, i), v2[i], val2, ry, c2[i], 8, true, "Consolas");
      ObjectDelete(0, StringFormat("%sD%d", GUI_PREFIX, i));
     }
   //--- vertical hairline between the two columns
   X9Rect(GUI_PREFIX + "AcctVD", mid_x - 4, top - 2, 1, rows * pitch - 8, X9C_HAIR, X9C_HAIR);
  }

//+------------------------------------------------------------------+
//| LEFT 3 - risk telemetry (segmented gauges + status rows)          |
//+------------------------------------------------------------------+
void RenderRiskTelemetry(int x, int y, int w, int h)
  {
   X9PanelBox(GUI_PREFIX + "Risk", x, y, w, h);
   X9SectionHead(GUI_PREFIX + "RiskH", x, y, w, "ico_risk.bmp", "RISK TELEMETRY", "", 0);

   double equity = AccountEquity();
   double ref_pk = MathMax(m_peak_equity, MathMax(AccountBalance(), equity));
   double dd_d   = (m_initial_daily_equity > 0.0)
                   ? MathMax(0.0, ((m_initial_daily_equity - equity) / m_initial_daily_equity) * 100.0) : 0.0;
   double dd_t   = (ref_pk > 0.0) ? MathMax(0.0, ((ref_pk - equity) / ref_pk) * 100.0) : 0.0;
   double lim_d  = MathMax(0.1, InpMaxDailyDDPercent);
   double lim_t  = MathMax(0.1, InpMaxTotalDDPercent);
   double r_d    = dd_d / lim_d;
   double r_t    = dd_t / lim_t;

   //--- bands follow the EA's 0.7 warning convention (matches the reference)
   color fill_d = (r_d < 0.7) ? X9C_GREEN : ((r_d < 1.0) ? X9C_AMBER : X9C_RED);
   color fill_t = (r_t < 0.7) ? X9C_GREEN : ((r_t < 1.0) ? X9C_AMBER : X9C_RED);

   int gx = x + 10;
   int gy = y + 28;
   X9GClear(X9ClrARGB(X9C_PANEL));
   X9GaugeAt(46, r_d, fill_d);
   X9GaugeAt(140, r_t, fill_t);
   X9UploadGauges(gx, gy);
   //--- gauge value + caption labels
   X9TxtC(GUI_PREFIX + "GV1", StringFormat("%.2f%%", dd_d), gx + 46, gy + 40, X9C_WHITE, 11, true, "Segoe UI");
   X9TxtC(GUI_PREFIX + "GV2", StringFormat("%.2f%%", dd_t), gx + 140, gy + 40, X9C_WHITE, 11, true, "Segoe UI");
   X9TxtC(GUI_PREFIX + "GL1", "Daily DD", gx + 46, gy + X9G_H + 4, X9C_MUTED, 7, false, "Segoe UI");
   X9TxtC(GUI_PREFIX + "GL2", "Total DD", gx + 140, gy + X9G_H + 4, X9C_MUTED, 7, false, "Segoe UI");

   //--- right status block
   bool   halted = (m_daily_halted || m_total_halted);
   int    sx = x + 208;
   int    sw = w - 208 - 12;
   int    sy = y + 34;
   int    pitch = 22;
   if(sw < 90)
     {
      sx = x + 196;
      sw = w - 196 - 8;
     }

   string rl[3], rv[3];
   color  rc[3];
   color  rd[3];
   rl[0] = "Risk Status";
   rv[0] = halted ? "HALTED" : ((r_d >= 0.9 || r_t >= 0.9) ? "CAUTION" : "SAFE");
   rc[0] = halted ? X9C_RED : ((r_d >= 0.9 || r_t >= 0.9) ? X9C_AMBER : X9C_GREEN);
   rd[0] = rc[0];
   rl[1] = "Max Risk";
   rv[1] = StringFormat("%.1f%%", InpMaxDailyDDPercent);
   rc[1] = X9C_TEXT;
   rd[1] = X9C_CYAN;
   rl[2] = "SL Protection";
   rv[2] = halted ? "OFF" : "ON";
   rc[2] = halted ? X9C_RED : X9C_GREEN;
   rd[2] = rc[2];

   for(int i = 0; i < 3; i++)
     {
      int ry = sy + i * pitch;
      if(SkinOn())
        {
         string dsl = "dot_green.bmp";
         if(rd[i] == X9C_AMBER)      dsl = "dot_amber.bmp";
         else if(rd[i] == X9C_RED)   dsl = "dot_red.bmp";
         else if(rd[i] == X9C_CYAN)  dsl = "dot_cyan.bmp";
         else if(rd[i] == X9C_GOLD)  dsl = "dot_gold.bmp";
         SkinImage(StringFormat("%sRD%d", GUI_PREFIX, i), sx, ry + 3, 8, 8, SkinPath(dsl));
        }
      else
        {
         ObjectDelete(0, StringFormat("%sRD%d", GUI_PREFIX, i));
         X9Rect(StringFormat("%sRDv%d", GUI_PREFIX, i), sx, ry + 4, 7, 7, rd[i], rd[i]);
        }
      X9Txt(StringFormat("%sRL%d", GUI_PREFIX, i), rl[i], sx + 13, ry + 2, X9C_MUTED, 7, false, "Segoe UI");
      X9TxtR(StringFormat("%sRV%d", GUI_PREFIX, i), rv[i], sx + sw, ry + 1, rc[i], 8, true, "Consolas");
     }
  }

//+------------------------------------------------------------------+
//| LEFT 4 - open trades (real positions)                             |
//+------------------------------------------------------------------+
void RenderOpenTrades(int x, int y, int w, int h)
  {
   X9PanelBox(GUI_PREFIX + "Trd", x, y, w, h);

   X9SectionHead(GUI_PREFIX + "TrdH", x, y, w, "ico_trades.bmp", "OPEN TRADES", "", 0);

   //--- column geometry (fractions of panel width, reference-aligned)
   int x0 = x + 10;
   int iw = w - 20;
   int hy = y + 28;
   X9Rect(GUI_PREFIX + "TrdCh", x0, hy, iw, 15, X9C_COLHDR, X9C_COLHDR);
   X9Rect(GUI_PREFIX + "TrdChB", x0, hy + 15, iw, 1, X9C_BORDER2, X9C_BORDER2);
   color hc = X9C_DIM;
   X9Txt(StringFormat("%sTh0", GUI_PREFIX), "Ticket",    x0 + 6,  hy + 3, hc, 7, true, "Segoe UI");
   X9Txt(StringFormat("%sTh1", GUI_PREFIX), "Type",      x0 + (int)(iw * 0.21), hy + 3, hc, 7, true, "Segoe UI");
   X9Txt(StringFormat("%sTh2", GUI_PREFIX), "Lots",      x0 + (int)(iw * 0.33), hy + 3, hc, 7, true, "Segoe UI");
   X9TxtR(StringFormat("%sTh3", GUI_PREFIX), "Open Price", x0 + (int)(iw * 0.52), hy + 3, hc, 7, true, "Segoe UI");
   X9TxtR(StringFormat("%sTh4", GUI_PREFIX), "SL",        x0 + (int)(iw * 0.68), hy + 3, hc, 7, true, "Segoe UI");
   X9TxtR(StringFormat("%sTh5", GUI_PREFIX), "TP",        x0 + (int)(iw * 0.82), hy + 3, hc, 7, true, "Segoe UI");
   X9TxtR(StringFormat("%sTh6", GUI_PREFIX), "Profit",    x0 + iw - 6, hy + 3, hc, 7, true, "Segoe UI");

   int row_top = hy + 16;
   int pitch   = 18;
   int max_rows = (y + h - row_top - 6) / pitch;
   if(max_rows < 1) max_rows = 1;

   //--- collect EA positions
   int    tickets[];
   int    types[];
   double lots[];
   double openp[];
   double slp[];
   double tpp[];
   double prof[];
   int    n = 0;
   for(int i = 0; i < OrdersTotal(); i++)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != Symbol()) continue;
      int mg2 = OrderMagicNumber();
      if(mg2 < InpMagicNumber + 1 || mg2 > InpMagicNumber + 9) continue;
      if(OrderType() > OP_SELL) continue;
      ArrayResize(tickets, n + 1); ArrayResize(types, n + 1);
      ArrayResize(lots, n + 1);    ArrayResize(openp, n + 1);
      ArrayResize(slp, n + 1);     ArrayResize(tpp, n + 1);
      ArrayResize(prof, n + 1);
      tickets[n] = OrderTicket();
      types[n]   = OrderType();
      lots[n]    = OrderLots();
      openp[n]   = OrderOpenPrice();
      slp[n]     = OrderStopLoss();
      tpp[n]     = OrderTakeProfit();
      prof[n]    = OrderProfit() + OrderSwap() + OrderCommission();
      n++;
     }

   if(n == 0)
     {
      X9TxtC(GUI_PREFIX + "TrdEmpty", "NO OPEN POSITIONS", x + w / 2, row_top + 14, X9C_DIM, 7, false, "Segoe UI");
      for(int z = 0; z < 12; z++)
         ObjectsDeleteAll(0, StringFormat("%sR%d", GUI_PREFIX, z));
      return;
     }
   ObjectDelete(0, GUI_PREFIX + "TrdEmpty");

   int shown = MathMin(n, max_rows);
   for(int r = 0; r < shown; r++)
     {
      string rp = StringFormat("%sR%d", GUI_PREFIX, r);
      int ry = row_top + r * pitch;
      X9Rect(rp + "_Bg", x0, ry, iw, pitch - 1, X9C_ROW, X9C_ROW);
      X9Rect(rp + "_Ln", x0, ry + pitch - 1, iw, 1, X9C_HAIR, X9C_HAIR);

      bool is_buy = (types[r] == OP_BUY);
      color tc = is_buy ? X9C_GREEN : X9C_RED;
      X9Txt(rp + "_Tk", StringFormat("#%d", tickets[r]), x0 + 6, ry + 4, X9C_TEXT, 7, false, "Consolas");
      X9Txt(rp + "_Ty", is_buy ? "BUY" : "SELL", x0 + (int)(iw * 0.21), ry + 4, tc, 7, true, "Segoe UI");
      X9Txt(rp + "_Lo", DoubleToString(lots[r], 2), x0 + (int)(iw * 0.33), ry + 4, X9C_TEXT, 7, false, "Consolas");
      X9TxtR(rp + "_Op", DoubleToString(openp[r], Digits), x0 + (int)(iw * 0.52), ry + 4, X9C_TEXT, 6, false, "Consolas");
      X9TxtR(rp + "_Sl", (slp[r] > 0.0 ? DoubleToString(slp[r], Digits) : "-"), x0 + (int)(iw * 0.68), ry + 4, X9C_TEXT, 6, false, "Consolas");
      X9TxtR(rp + "_Tp", (tpp[r] > 0.0 ? DoubleToString(tpp[r], Digits) : "-"), x0 + (int)(iw * 0.82), ry + 4, X9C_TEXT, 6, false, "Consolas");
      color pc = (prof[r] > 0.005) ? X9C_GREEN : ((prof[r] < -0.005) ? X9C_RED : X9C_MUTED);
      X9TxtR(pf_name(rp), (prof[r] >= 0.0 ? "+" : "-") + "$" + X9Money(MathAbs(prof[r])), x0 + iw - 6, ry + 4, pc, 6, true, "Consolas");
     }
   for(int r2 = shown; r2 < 12; r2++)
      ObjectsDeleteAll(0, StringFormat("%sR%d", GUI_PREFIX, r2));

   if(n > shown)
     {
      int ly = row_top + shown * pitch;
      if(ly + 12 < y + h)
         X9TxtR(GUI_PREFIX + "TrdMore", StringFormat("+%d MORE", n - shown), x + w - 12, ly + 2, X9C_AMBER, 7, true, "Consolas");
     }
   else
      ObjectDelete(0, GUI_PREFIX + "TrdMore");
  }

string pf_name(string rp) { return(rp + "_Pf"); }

//+------------------------------------------------------------------+
//| LEFT 5 - nine strategies status (dense reference table)           |
//+------------------------------------------------------------------+
void RenderStrategiesTable(int x, int y, int w, int h)
  {
   X9PanelBox(GUI_PREFIX + "Str", x, y, w, h);

   X9SectionHead(GUI_PREFIX + "StrH", x, y, w, "ico_strat.bmp", "9 STRATEGIES STATUS", "", 0);

   int x0 = x + 8;
   int iw = w - 16;
   int hy = y + 28;
   X9Rect(GUI_PREFIX + "StrCh", x0, hy, iw, 15, X9C_COLHDR, X9C_COLHDR);
   X9Rect(GUI_PREFIX + "StrChB", x0, hy + 15, iw, 1, X9C_BORDER2, X9C_BORDER2);

   //--- column anchors (fractions measured from the reference)
   int c_num  = x0 + (int)(iw * 0.035);
   int c_tf   = x0 + (int)(iw * 0.105);
   int c_pend = x0 + (int)(iw * 0.235);   // center
   int c_buy  = x0 + (int)(iw * 0.335);   // center
   int c_sell = x0 + (int)(iw * 0.435);   // center
   int c_ent  = x0 + (int)(iw * 0.600);   // right (fs6 values: 8-9 char prices)
   int c_sl   = x0 + (int)(iw * 0.760);   // right
   int c_tp   = x0 + (int)(iw * 0.890);   // right
   int c_st   = x0 + iw - 4;              // right

   color hc = X9C_DIM;
   X9Txt(StringFormat("%sC0", GUI_PREFIX), "#",  c_num,  hy + 3, hc, 7, true, "Segoe UI");
   X9Txt(StringFormat("%sC1", GUI_PREFIX), "TF",      c_tf,   hy + 3, hc, 7, true, "Segoe UI");
   X9TxtC(StringFormat("%sC2", GUI_PREFIX), "Pending", c_pend, hy + 3 + 4, hc, 7, true, "Segoe UI");
   X9TxtC(StringFormat("%sC3", GUI_PREFIX), "Buy",     c_buy,  hy + 3 + 4, hc, 7, true, "Segoe UI");
   X9TxtC(StringFormat("%sC4", GUI_PREFIX), "Sell",    c_sell, hy + 3 + 4, hc, 7, true, "Segoe UI");
   X9TxtR(StringFormat("%sC5", GUI_PREFIX), "Entry",   c_ent,  hy + 3, hc, 7, true, "Segoe UI");
   X9TxtR(StringFormat("%sC6", GUI_PREFIX), "SL",      c_sl,   hy + 3, hc, 7, true, "Segoe UI");
   int tp_hdr_r = (int)MathMin((double)c_tp, (double)(c_st - 36));
   X9TxtR(StringFormat("%sC7", GUI_PREFIX), "TP",      tp_hdr_r, hy + 3, hc, 7, true, "Segoe UI");
   X9TxtR(StringFormat("%sC8", GUI_PREFIX), "Status",  c_st,   hy + 3, hc, 7, true, "Segoe UI");

   int row_top = hy + 16;
   int pitch   = (y + h - row_top - 5) / 9;
   if(pitch < 13) pitch = 13;

   for(int i = 0; i < 9; i++)
     {
      string rp = StringFormat("%sSr%d", GUI_PREFIX, i);
      int ry = row_top + i * pitch;
      if(ry + pitch > y + h) break;
      color row_bg = ((i % 2) == 0) ? X9C_ROW : X9C_ROW_ALT;
      X9Rect(rp + "_Bg", x0, ry, iw, pitch - 1, row_bg, row_bg);
      X9Rect(rp + "_Ln", x0, ry + pitch - 1, iw, 1, X9C_HAIR, X9C_HAIR);

      int magic = InpMagicNumber + m_strategies[i].id;
      int pend_cnt = 0;
      bool has_buy = false, has_sell = false;
      bool has_pos = false;
      double ent = 0.0, sl = 0.0, tp = 0.0;
      for(int o = 0; o < OrdersTotal(); o++)
        {
         if(!OrderSelect(o, SELECT_BY_POS, MODE_TRADES)) continue;
         if(OrderSymbol() != Symbol() || OrderMagicNumber() != magic) continue;
         int ot = OrderType();
         if(ot == OP_BUY)       { has_buy = true;  if(!has_pos) { has_pos = true; ent = OrderOpenPrice(); sl = OrderStopLoss(); tp = OrderTakeProfit(); } }
         else if(ot == OP_SELL)  { has_sell = true; if(!has_pos) { has_pos = true; ent = OrderOpenPrice(); sl = OrderStopLoss(); tp = OrderTakeProfit(); } }
         else                    { pend_cnt++;       if(!has_pos && ent == 0.0) { ent = OrderOpenPrice(); sl = OrderStopLoss(); tp = OrderTakeProfit(); } }
        }

      int cy = ry + (pitch - 11) / 2;
      int ty = ry + (pitch - 9) / 2;
      X9Txt(StringFormat("%sN", rp), IntegerToString(i + 1), c_num, ty, X9C_MUTED, 7, false, "Consolas");
      X9Txt(StringFormat("%sT", rp), TFToString(m_strategies[i].tf), c_tf, ty, X9C_TEXT, 7, false, "Consolas");

      if(SkinOn())
        {
         if(pend_cnt > 0) SkinImage(StringFormat("%sPk", rp), c_pend - 5, cy, 11, 11, SkinPath("chk_a.bmp"));
         else              SkinImage(StringFormat("%sPk", rp), c_pend - 5, cy, 11, 11, SkinPath("chk_dash.bmp"));
         if(has_buy)      SkinImage(StringFormat("%sBk", rp), c_buy - 5, cy, 11, 11, SkinPath("chk_g.bmp"));
         else              SkinImage(StringFormat("%sBk", rp), c_buy - 5, cy, 11, 11, SkinPath("chk_dash.bmp"));
         if(has_sell)     SkinImage(StringFormat("%sSk", rp), c_sell - 5, cy, 11, 11, SkinPath("chk_g.bmp"));
         else              SkinImage(StringFormat("%sSk", rp), c_sell - 5, cy, 11, 11, SkinPath("chk_dash.bmp"));
        }
      else
        {
         X9TxtC(StringFormat("%sPk", rp), (pend_cnt > 0 ? "+" : "-"), c_pend, ry + pitch / 2,
                (pend_cnt > 0 ? X9C_AMBER : X9C_DIM), 7, true, "Consolas");
         X9TxtC(StringFormat("%sBk", rp), (has_buy ? "+" : "-"), c_buy, ry + pitch / 2,
                (has_buy ? X9C_GREEN : X9C_DIM), 7, true, "Consolas");
         X9TxtC(StringFormat("%sSk", rp), (has_sell ? "+" : "-"), c_sell, ry + pitch / 2,
                (has_sell ? X9C_GREEN : X9C_DIM), 7, true, "Consolas");
        }

      //--- entry / SL / TP from the live order of this strategy
      bool has_any = (ent > 0.0);
      X9TxtR(StringFormat("%sE", rp), has_any ? DoubleToString(ent, Digits) : "-", c_ent, ty, has_any ? X9C_TEXT : X9C_DIM, 6, false, "Consolas");
      if(has_any && sl > 0.0)
        {
         ObjectDelete(0, StringFormat("%sSx", rp));
         X9TxtR(StringFormat("%sS", rp), DoubleToString(sl, Digits), c_sl, ty, X9C_TEXT, 6, false, "Consolas");
        }
      else if(has_any)
        {
         ObjectDelete(0, StringFormat("%sS", rp));
         if(SkinOn())
            SkinImage(StringFormat("%sSx", rp), c_sl - 6, cy, 11, 11, SkinPath("chk_r.bmp"));
         else
            X9TxtR(StringFormat("%sS", rp), "!", c_sl, ty, X9C_RED, 7, true, "Consolas");
        }
      else
        {
         ObjectDelete(0, StringFormat("%sS", rp));
         ObjectDelete(0, StringFormat("%sSx", rp));
        }
      X9TxtR(StringFormat("%sP", rp), (has_any && tp > 0.0) ? DoubleToString(tp, Digits) : "-", c_tp, ty,
             (has_any && tp > 0.0) ? X9C_TEXT : X9C_DIM, 6, false, "Consolas");

      //--- status word mapped from the live strategy state
      string st_label; color st_clr; double st_pl = 0.0;
      GetStrategyLiveStatus(i, st_label, st_clr, st_pl);
      string st_txt; color st_col;
      if(!m_strategies[i].active)       { st_txt = "OFF";  st_col = X9C_DIM; }
      else if(StringFind(st_label, "PEND") == 0) { st_txt = "PEND"; st_col = X9C_AMBER; }
      else if(st_label == "SALV")       { st_txt = "SALV"; st_col = X9C_RED; }
      else                              { st_txt = "OK";   st_col = X9C_GREEN; }
      X9TxtR(StringFormat("%sSt", rp), st_txt, c_st, ty, st_col, 7, true, "Segoe UI");
     }
  }

//+------------------------------------------------------------------+
//| CENTER 1 - market telemetry bar                                   |
//+------------------------------------------------------------------+
void RenderMarketTelemetry(int x, int y, int w, int h)
  {
   X9Rect(GUI_PREFIX + "TeleBg", x, y, w, h, X9C_TELEBG, X9C_BORDER);
   X9Rect(GUI_PREFIX + "TeleHi", x + 1, y + 1, w - 2, 1, X9C_HILITE, X9C_HILITE);
   X9Rect(GUI_PREFIX + "TeleSh", x + 1, y + h - 2, w - 2, 1, X9C_SHADOW, X9C_SHADOW);

   //--- cell boundaries measured from the reference (0/.21/.43/.58/.78/1)
   double fr[6];
   fr[0] = 0.0; fr[1] = 0.21; fr[2] = 0.43; fr[3] = 0.58; fr[4] = 0.78; fr[5] = 1.0;

   for(int s = 1; s < 5; s++)
     {
      int sx = x + (int)(w * fr[s]);
      X9Rect(StringFormat("%sSep%d", GUI_PREFIX, s), sx, y + 10, 1, h - 20, X9C_BORDER2, X9C_BORDER2);
     }

   string lbl[5];
   lbl[0] = "MARKET CLOCK"; lbl[1] = "MARKET DATE"; lbl[2] = "TIME FRAME";
   lbl[3] = "TRADING SESSION"; lbl[4] = "COUNTDOWN";
   for(int i = 0; i < 5; i++)
     {
      int cxx = x + (int)(w * fr[i]) + 12;
      X9Txt(StringFormat("%sTl%d", GUI_PREFIX, i), lbl[i], cxx, y + 11, X9C_MUTED, 7, true, "Segoe UI");
     }

   //--- dynamic values
   datetime now = TimeCurrent();
   X9Txt(GUI_PREFIX + "TeleClockV", TimeToString(now, TIME_SECONDS),
         x + (int)(w * fr[0]) + 12, y + 27, X9C_WHITE, 13, true, "Consolas");
   X9Txt(GUI_PREFIX + "TeleDateV", TimeToString(now, TIME_DATE),
         x + (int)(w * fr[1]) + 12, y + 27, X9C_WHITE, 13, true, "Consolas");
   X9Txt(GUI_PREFIX + "TeleTfV", X9PeriodLabel(),
         x + (int)(w * fr[2]) + 12, y + 27, X9C_GOLD, 13, true, "Consolas");
   X9Txt(GUI_PREFIX + "TeleSesV", X9SessionShort(),
         x + (int)(w * fr[3]) + 12, y + 27, X9C_GREEN, 12, true, "Segoe UI");

   int period_s = PeriodSeconds();
   if(period_s <= 0) period_s = 60;
   int elapsed = (int)(now - iTime(Symbol(), Period(), 0));
   if(elapsed < 0) elapsed = 0;
   if(elapsed > period_s) elapsed = period_s;
   int left = period_s - elapsed;
   color cc = (left <= 60) ? X9C_AMBER : X9C_WHITE;
   if(!InpShowCandleCountdown)
      X9Txt(GUI_PREFIX + "TeleCntV", "--:--:--", x + (int)(w * fr[4]) + 12, y + 27, X9C_DIM, 13, true, "Consolas");
   else
      X9Txt(GUI_PREFIX + "TeleCntV", StringFormat("%02d:%02d:%02d", left / 3600, (left % 3600) / 60, left % 60),
            x + (int)(w * fr[4]) + 12, y + 27, cc, 13, true, "Consolas");
  }

//--- short trading-session name for the telemetry bar
string X9SessionShort()
  {
   MqlDateTime t;
   TimeToStruct(TimeCurrent(), t);
   if(t.hour >= 0  && t.hour < 7)  return("Asia");
   if(t.hour >= 7  && t.hour < 12) return("London");
   if(t.hour >= 12 && t.hour < 16) return("Overlap");
   if(t.hour >= 16 && t.hour < 21) return("New York");
   return("Closed");
  }

//+------------------------------------------------------------------+
//| CENTER 2 - chart header (emblem / title / replay / controls)      |
//+------------------------------------------------------------------+
void RenderChartHeader(int x, int y, int w, int h)
  {
   X9Rect(GUI_PREFIX + "ChBg", x, y, w, h, X9C_HEADBG, X9C_BORDER2);
   X9Rect(GUI_PREFIX + "ChHi", x + 1, y + 1, w - 2, 1, C'40,52,70', C'40,52,70');
   X9Rect(GUI_PREFIX + "ChSh", x + 1, y + h - 2, w - 2, 1, X9C_SHADOW, X9C_SHADOW);

   if(SkinOn())
     {
      ObjectDelete(0, GUI_PREFIX + "ChE1");
      ObjectDelete(0, GUI_PREFIX + "ChE2");
      ObjectDelete(0, GUI_PREFIX + "ChE3");
      SkinImage(GUI_PREFIX + "ChEmblem", x + 8, y + (h - 18) / 2, 18, 18, SkinPath("ico_bars.bmp"));
     }
   else
     {
      ObjectDelete(0, GUI_PREFIX + "ChEmblem");
      int ey0 = y + (h - 26) / 2;
      X9Rect(GUI_PREFIX + "ChE1", x + 8,  ey0 + 13, 8, 7, C'214,160,40', C'150,104,20');
      X9Rect(GUI_PREFIX + "ChE2", x + 17, ey0 + 13, 8, 7, C'214,160,40', C'150,104,20');
      X9Rect(GUI_PREFIX + "ChE3", x + 12, ey0 + 4,  8, 7, C'234,182,56', C'150,104,20');
     }

   string sym = Symbol();
   string ttl = sym + " – " + X9PeriodLabel();
   X9Txt(GUI_PREFIX + "ChTitle", ttl, x + 34, y + h / 2 - 7, X9C_WHITE, 10, true, "Segoe UI");
   int t1w = (int)(StringLen(ttl) * 7.6) + 12;
   X9Txt(GUI_PREFIX + "ChSep", "|", x + 34 + t1w, y + h / 2 - 7, X9C_DIM, 10, false, "Segoe UI");
   X9Txt(GUI_PREFIX + "ChSub", "Gold X9 Simulator", x + 44 + t1w, y + h / 2 - 6, X9C_MUTED, 9, false, "Segoe UI");

   //--- right cluster: replay status + 4 icon buttons
   int bw = 26, bh = 24, bgap = 4;
   int btn_x0 = x + w - 8 - (3 * bw + 2 * bgap);

   //--- replay chip (display-only simulator status)
   string rep_txt;
   color  rep_clr;
   if(!m_x9_rep)      { rep_txt = "Replay";      rep_clr = C'226,234,240'; }
   else if(m_x9_rep_play) { rep_txt = "SIM >" + X9RepTimeStr(); rep_clr = X9C_AMBER; }
   else               { rep_txt = "SIM " + X9RepTimeStr(); rep_clr = X9C_AMBER; }
   int chip_w = 78 + (m_x9_rep ? 54 : 0);
   int chip_x = btn_x0 - 10 - chip_w;
   color dot_clr = m_x9_rep ? X9C_AMBER : X9C_GREEN;
   if(SkinOn())
      SkinImage(GUI_PREFIX + "RepIco", chip_x + 2, y + (h - 8) / 2, 8, 8,
                SkinPath(m_x9_rep ? "dot_gold_h.bmp" : "dot_green_h.bmp"));
   else
     {
      ObjectDelete(0, GUI_PREFIX + "RepIco");
      X9Rect(GUI_PREFIX + "RepIcoV", chip_x + 2, y + (h - 8) / 2, 8, 8, dot_clr, dot_clr);
     }
   X9Txt(GUI_PREFIX + "RepTxt", rep_txt, chip_x + 16, y + h / 2 - 6, rep_clr, 8, true, "Segoe UI");

   X9Btn(GUI_PREFIX + "HDZoomOut", "hbtn_zout_",  "-",  btn_x0, y + (h - bh) / 2, bw, bh, X9C_HEADBG, X9C_TEXT, X9C_BORDER2, 8);
   X9Btn(GUI_PREFIX + "HDFull",    "hbtn_full_",  "[]", btn_x0 + (bw + bgap), y + (h - bh) / 2, bw, bh, X9C_HEADBG, X9C_TEXT, X9C_BORDER2, 8);
   X9Btn(GUI_PREFIX + "HDSet",     "hbtn_set_",   "*",  btn_x0 + 2 * (bw + bgap), y + (h - bh) / 2, bw, bh, X9C_HEADBG, X9C_TEXT, X9C_BORDER2, 8);

   //--- settings popover
   if(m_x9_settings)
      RenderSettingsCard(x + w - 8 - 232, y + h + 4, 232, 30);
   else
     {
      ObjectsDeleteAll(0, GUI_PREFIX + "Set");
      ObjectsDeleteAll(0, GUI_PREFIX + "ST");
     }
  }

string X9RepTimeStr()
  {
   datetime t = iTime(Symbol(), Period(), m_x9_rep_bar);
   if(t <= 0) return("--");
   MqlDateTime dt;
   TimeToStruct(t, dt);
   string mons[12] = {"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"};
   return(StringFormat("%02d %s %02d:%02d", dt.day, mons[dt.mon - 1], dt.hour, dt.min));
  }

//+------------------------------------------------------------------+
//| Settings popover (grid / trade levels / swings / high-low)        |
//+------------------------------------------------------------------+
void RenderSettingsCard(int x, int y, int w, int h)
  {
   X9Rect(GUI_PREFIX + "SetBg", x, y, w, h, X9C_PANEL, X9C_BORDER);
   X9Rect(GUI_PREFIX + "SetHi", x + 1, y + 1, w - 2, 1, X9C_HILITE, X9C_HILITE);

   bool grid_on   = (ChartGetInteger(0, CHART_SHOW_GRID) != 0);
   bool lev_on    = (ChartGetInteger(0, CHART_SHOW_TRADE_LEVELS) != 0);
   bool swg_on    = m_show_swing_lines;
   bool hilo_on   = m_x9_hilo;

   int cw = 46, ch2 = 20, g = 5;
   int sx = x + 6;
   int sy = y + (h - ch2) / 2;
   string caps[4];
   caps[0] = "GRID"; caps[1] = "LEVELS"; caps[2] = "SWINGS"; caps[3] = "HI-LO";
   bool on[4];
   on[0] = grid_on; on[1] = lev_on; on[2] = swg_on; on[3] = hilo_on;
   string names[4];
   names[0] = "STGrid"; names[1] = "STLevels"; names[2] = "STSwings"; names[3] = "STHiLo";
   for(int i = 0; i < 4; i++)
     {
      int bx = sx + i * (cw + g);
      X9Btn(GUI_PREFIX + names[i], on[i] ? "chip_on_" : "chip_", caps[i], bx, sy, cw, ch2,
            on[i] ? X9C_GOLD : X9C_PANEL2, on[i] ? C'20,16,6' : X9C_MUTED,
            on[i] ? X9C_GOLD_LT : X9C_BORDER2, 7);
      if(!SkinOn())
        {
         // native button already carries the caption
        }
      else
         X9TxtC(GUI_PREFIX + names[i] + "T", caps[i], bx + cw / 2, sy + ch2 / 2,
                on[i] ? C'24,18,6' : X9C_MUTED, 7, true, "Segoe UI");
     }
   int cx2 = sx + 4 * (cw + g);
   X9Btn(GUI_PREFIX + "STClose", "chip_", "X", cx2, sy, 22, ch2, X9C_PANEL2, X9C_RED, X9C_BORDER2, 7);
   if(SkinOn())
      X9TxtC(GUI_PREFIX + "STCloseT", "X", cx2 + 11, sy + ch2 / 2, X9C_RED, 7, true, "Segoe UI");
  }

//+------------------------------------------------------------------+
//| CENTER 3 - chart control toolbar                                  |
//+------------------------------------------------------------------+
void RenderChartControls(int x, int y, int w, int h)
  {
   X9Rect(GUI_PREFIX + "TbBg", x, y, w, h, X9C_TELEBG, X9C_BORDER2);
   X9Rect(GUI_PREFIX + "TbHi", x + 1, y + 1, w - 2, 1, X9C_HILITE, X9C_HILITE);

   int pad = 8;
   int avail = w - 2 * pad;
   int tf_gap = 3;
   int grp = 3;                       // extra gap between M / H / D groups
   int dv  = 16;                      // divider block (line + margins)
   int tg_w = 42, tg_gap = 4;
   int tr_w = 32, tr_gap = 4;
   // fixed parts: TF inner gaps + group gaps + 2 dividers + toggles + transport
   int fixed = 6 * tf_gap + 2 * grp + 2 * dv + (4 * tg_w + 3 * tg_gap) + (3 * tr_w + 2 * tr_gap);
   int tf_w = (avail - fixed) / 7;
   tf_w = X9ClampI(tf_w, 26, 40);

   int tf_total = 7 * tf_w + 6 * tf_gap + 2 * grp;
   int tg_total = 4 * tg_w + 3 * tg_gap;
   int tr_total = 3 * tr_w + 2 * tr_gap;
   int row_w = tf_total + dv + tg_total + dv + tr_total;
   int cx = x + (w - row_w) / 2;
   int ty = y + (h - 26) / 2;

   //--- timeframe pills
   ENUM_TIMEFRAMES tfs[7];
   tfs[0] = PERIOD_M1;  tfs[1] = PERIOD_M5;  tfs[2] = PERIOD_M15; tfs[3] = PERIOD_M30;
   tfs[4] = PERIOD_H1;  tfs[5] = PERIOD_H4;  tfs[6] = PERIOD_D1;
   string tfn[7];
   tfn[0] = "M1"; tfn[1] = "M5"; tfn[2] = "M15"; tfn[3] = "M30";
   tfn[4] = "H1"; tfn[5] = "H4"; tfn[6] = "D1";
   int tf_x = cx;
   for(int i = 0; i < 7; i++)
     {
      bool act = (Period() == tfs[i]);
      int bx = tf_x;
      X9Btn(StringFormat("%sTF%s", GUI_PREFIX, tfn[i]), act ? "tf_on_" : "tf_off_", tfn[i],
            bx, ty, tf_w, 26,
            act ? X9C_GOLD : X9C_PANEL2, act ? C'24,18,6' : X9C_TEXT,
            act ? X9C_GOLD_LT : X9C_BORDER2, 7);
      if(SkinOn())
         X9TxtC(StringFormat("%sTFT%s", GUI_PREFIX, tfn[i]), tfn[i], bx + tf_w / 2, ty + 13,
                act ? C'26,20,8' : X9C_TEXT, 7, true, "Segoe UI");
      else
         ObjectDelete(0, StringFormat("%sTFT%s", GUI_PREFIX, tfn[i]));
      tf_x += tf_w + tf_gap;
      if(i == 3 || i == 5)
         tf_x += grp;
     }

   //--- divider after the TF group
   X9Rect(GUI_PREFIX + "TbD1", tf_x + dv / 2 - 8, ty - 3, 1, 32, X9C_BORDER2, X9C_BORDER2);
   int gx = tf_x + dv;
   int gy = y + (h - 38) / 2;

   //--- view toggles (asset icon + caption label)
   string tgn[4];
   tgn[0] = "TBGrid"; tgn[1] = "TBOrders"; tgn[2] = "TBSwings"; tgn[3] = "TBHiLo";
   string tgc[4];
   tgc[0] = "Grid"; tgc[1] = "Orders"; tgc[2] = "Swings"; tgc[3] = "High-Low";
   string tgs[4];
   tgs[0] = "tbtn_grid_"; tgs[1] = "tbtn_orders_"; tgs[2] = "tbtn_swings_"; tgs[3] = "tbtn_hilo_";
   bool tgv[4];
   tgv[0] = (ChartGetInteger(0, CHART_SHOW_GRID) != 0);
   tgv[1] = (ChartGetInteger(0, CHART_SHOW_TRADE_LEVELS) != 0);
   tgv[2] = m_show_swing_lines;
   tgv[3] = m_x9_hilo;

   for(int t = 0; t < 4; t++)
     {
      int bx = gx + t * (tg_w + tg_gap);
      X9Btn(GUI_PREFIX + tgn[t], tgs[t], tgc[t], bx, gy, tg_w, 38, X9C_PANEL2, X9C_TEXT, X9C_BORDER2, 7);
      if(SkinOn())
         X9TxtC(GUI_PREFIX + tgn[t] + "T", tgc[t], bx + tg_w / 2, gy + 31, X9C_TEXT, 7, false, "Segoe UI");
      else
         ObjectDelete(0, GUI_PREFIX + tgn[t] + "T");
      //--- active state = gold outline only (never cover the bitmap/caption)
      if(tgv[t])
         X9Outline(GUI_PREFIX + tgn[t] + "Act", bx, gy, tg_w, 38, X9C_GOLD);
      else
        {
         ObjectDelete(0, GUI_PREFIX + tgn[t] + "ActT");
         ObjectDelete(0, GUI_PREFIX + tgn[t] + "ActB");
         ObjectDelete(0, GUI_PREFIX + tgn[t] + "ActL");
         ObjectDelete(0, GUI_PREFIX + tgn[t] + "ActR");
        }
     }

   //--- divider after the toggle group
   int dv2x = gx + tg_total;
   X9Rect(GUI_PREFIX + "TbD2", dv2x + dv / 2 - 8, ty - 3, 1, 32, X9C_BORDER2, X9C_BORDER2);
   int tx = dv2x + dv;
   int tby = y + (h - 26) / 2;
   string trn[3];
   trn[0] = "TBRew"; trn[1] = "TBPlay"; trn[2] = "TBFwd";
   string trs[3];
   trs[0] = "tbtn_rew_"; trs[1] = "tbtn_play_"; trs[2] = "tbtn_fwd_";
   for(int r = 0; r < 3; r++)
     {
      int bx = tx + r * (tr_w + tr_gap);
      X9Btn(GUI_PREFIX + trn[r], trs[r], (r == 0 ? "<<" : (r == 1 ? ">" : ">>")),
            bx, tby, tr_w, 26, X9C_PANEL2, X9C_TEXT, X9C_BORDER2, 7);
     }
  }

//+------------------------------------------------------------------+
//| CENTER 4 - bottom command dock (9 premium controls)               |
//+------------------------------------------------------------------+
void RenderCommandDock(int x, int y, int w, int h)
  {
   //--- tray
   if(SkinOn())
     {
      int cap = 18;
      SkinImage(GUI_PREFIX + "TrayL", x, y, cap, h, SkinPath("tray_l.bmp"));
      int tile_w = w - 2 * cap;
      if(tile_w > 0)
         SkinImage(GUI_PREFIX + "TrayM", x + cap, y, tile_w, h, SkinPath("tray_m.bmp"));
      SkinImage(GUI_PREFIX + "TrayR", x + w - cap, y, cap, h, SkinPath("tray_r.bmp"));
      ObjectDelete(0, GUI_PREFIX + "TrayV");
     }
   else
     {
      X9Rect(GUI_PREFIX + "TrayV", x, y, w, h, C'15,19,25', X9C_BORDER2);
      X9Rect(GUI_PREFIX + "TrayHi", x + 1, y + 1, w - 2, 1, X9C_HILITE, X9C_HILITE);
     }

   string slugs[9];
   slugs[0] = "dbtn_closeall_";  slugs[1] = "dbtn_closebuys_"; slugs[2] = "dbtn_closesells_";
   slugs[3] = "dbtn_delpend_";   slugs[4] = "dbtn_be_";        slugs[5] = "dbtn_trail_";
   slugs[6] = "dbtn_pause_";     slugs[7] = "dbtn_resume_";    slugs[8] = "dbtn_reset_";
   string caps[9];
   caps[0] = "CLOSE ALL"; caps[1] = "CLS BUY"; caps[2] = "CLS SELL";
   caps[3] = "DEL PEND";  caps[4] = "BE ALL";  caps[5] = "TRAIL";
   caps[6] = "PAUSE";     caps[7] = "RESUME";  caps[8] = "RESET HALT";
   string names[9];
   names[0] = "DKCloseAll"; names[1] = "DKCloseBuys"; names[2] = "DKCloseSells";
   names[3] = "DKDelPend";  names[4] = "DKBE";        names[5] = "DKTrail";
   names[6] = "DKPause";    names[7] = "DKResume";    names[8] = "DKReset";
   color bgs[9];
   color fgs[9];
   color bds[9];
   bgs[0] = C'74,14,18';  fgs[0] = C'255,150,160'; bds[0] = C'255,96,108';
   bgs[1] = C'8,46,26';   fgs[1] = C'64,226,142';  bds[1] = C'64,226,142';
   bgs[2] = C'74,14,18';  fgs[2] = C'255,108,116'; bds[2] = C'255,108,116';
   bgs[3] = C'60,43,11';  fgs[3] = C'255,186,80';  bds[3] = C'255,186,80';
   bgs[4] = C'14,41,76';  fgs[4] = C'94,180,255';  bds[4] = C'94,180,255';
   bgs[5] = C'43,22,86';  fgs[5] = C'168,96,255';  bds[5] = C'168,96,255';
   bgs[6] = C'10,45,63';  fgs[6] = C'52,204,236';  bds[6] = C'52,204,236';
   bgs[7] = C'8,46,26';   fgs[7] = C'34,221,140';  bds[7] = C'34,221,140';
   bgs[8] = C'9,52,51';   fgs[8] = C'48,216,199';  bds[8] = C'48,216,199';

   string cap1[9];
   string cap2[9];
   cap1[0] = "Close";   cap2[0] = "All";
   cap1[1] = "Close";   cap2[1] = "Buys";
   cap1[2] = "Close";   cap2[2] = "Sells";
   cap1[3] = "Delete";  cap2[3] = "Pending";
   cap1[4] = "Breakeven"; cap2[4] = "";
   cap1[5] = "Trailing";  cap2[5] = "I-line";
   cap1[6] = "Pause";     cap2[6] = "";
   cap1[7] = "Resume";    cap2[7] = "";
   cap1[8] = "Reset";     cap2[8] = "Halt";

   int n = 9;
   int bgap = 10;
   int inner = w - 16;
   int bw = (inner - (n - 1) * bgap) / n;
   if(bw > 58) bw = 58;
   if(bw < 34) bw = 34;
   int total = n * bw + (n - 1) * bgap;
   int bx0 = x + (w - total) / 2;
   int bh = h - 10;
   int by = y + 5;

   for(int i = 0; i < n; i++)
     {
      int bxx = bx0 + i * (bw + bgap);
      X9Btn(GUI_PREFIX + names[i], slugs[i], caps[i], bxx, by, bw, bh,
            bgs[i], fgs[i], bds[i], 7);
      if(SkinOn())
        {
         if(StringLen(cap2[i]) > 0)
           {
            X9TxtC(GUI_PREFIX + names[i] + "T1", cap1[i], bxx + bw / 2, by + bh - 24, X9C_WHITE, 7, true, "Segoe UI");
            X9TxtC(GUI_PREFIX + names[i] + "T2", cap2[i], bxx + bw / 2, by + bh - 13, X9C_WHITE, 7, true, "Segoe UI");
           }
         else
           {
            X9TxtC(GUI_PREFIX + names[i] + "T1", cap1[i], bxx + bw / 2, by + bh - 18, X9C_WHITE, 7, true, "Segoe UI");
            ObjectDelete(0, GUI_PREFIX + names[i] + "T2");
           }
        }
      else
        {
         ObjectDelete(0, GUI_PREFIX + names[i] + "T1");
         ObjectDelete(0, GUI_PREFIX + names[i] + "T2");
        }
     }

   //--- active pause indicator
   if(m_user_paused)
      X9Outline(GUI_PREFIX + "DkPauseAct", bx0 + 6 * (bw + bgap), by, bw, bh, X9C_AMBER);
   else
     {
      ObjectDelete(0, GUI_PREFIX + "DkPauseActT");
      ObjectDelete(0, GUI_PREFIX + "DkPauseActB");
      ObjectDelete(0, GUI_PREFIX + "DkPauseActL");
      ObjectDelete(0, GUI_PREFIX + "DkPauseActR");
     }
   if(m_daily_halted || m_total_halted)
      X9Outline(GUI_PREFIX + "DkResetAct", bx0 + 8 * (bw + bgap), by, bw, bh, X9C_RED);
   else
     {
      ObjectDelete(0, GUI_PREFIX + "DkResetActT");
      ObjectDelete(0, GUI_PREFIX + "DkResetActB");
      ObjectDelete(0, GUI_PREFIX + "DkResetActL");
      ObjectDelete(0, GUI_PREFIX + "DkResetActR");
     }
  }

//+------------------------------------------------------------------+
//| FOOTER - ambient band (covers the native time scale)              |
//+------------------------------------------------------------------+
void RenderFooter(int x, int y, int w, int h)
  {
   if(SkinOn())
      SkinImage(GUI_PREFIX + "Foot", x, y, w, h, SkinPath("footer_glow.bmp"));
   else
      X9Rect(GUI_PREFIX + "FootV", x, y, w, h, C'17,25,37', C'17,25,37');
  }

//+------------------------------------------------------------------+
//| CENTER 5 - custom price scale / time scale / order tags           |
//| (the native MT4 scales sit under the right column + footer)       |
//+------------------------------------------------------------------+
void RenderChartScales()
  {
   int hx0 = m_x9_cx0;
   int hx1 = m_x9_cx1;
   int hy0 = m_x9_hole_y0;
   int hy1 = m_x9_hole_y1;
   int ps_w = 58;
   int ts_h = 24;
   int ps_x = hx1 - ps_w;
   int ts_y = hy1 - ts_h;

   if(ps_x - hx0 < 60 || ts_h <= 0)
      return;

   //--- mid time for price<->pixel mapping
   long   t_mid_l = 0;
   double p_mid   = 0.0;
   int    mid_x   = (hx0 + ps_x) / 2;
   int    mid_y   = (hy0 + hy1) / 2;
   if(!ChartXYToTimePrice(0, 0, mid_x, mid_y, t_mid_l, p_mid))
      return;
   datetime t_mid = (datetime)t_mid_l;

   //================== PRICE SCALE ==================
   X9Rect(GUI_PREFIX + "PsBg", ps_x, hy0, ps_w, ts_y - hy0, X9C_TELEBG, X9C_BORDER2);
   X9Rect(GUI_PREFIX + "PsEdge", ps_x, hy0, 1, ts_y - hy0, X9C_BORDER2, X9C_BORDER2);

   double minp = ChartGetDouble(0, CHART_PRICE_MIN, 0);
   double maxp = ChartGetDouble(0, CHART_PRICE_MAX, 0);
   double range = maxp - minp;
   if(range > 0.0 && range < 1e9)
     {
      double raw = range / 5.0;
      double mag = MathPow(10.0, MathFloor(MathLog10(raw)));
      if(mag <= 0.0) mag = 1.0;
      double norm = raw / mag;
      double step = mag * ((norm < 1.5) ? 1.0 : ((norm < 3.5) ? 2.0 : ((norm < 7.5) ? 5.0 : 10.0)));
      double p0   = MathCeil(minp / step) * step;
      int    px, py;
      int    guard = 0;
      double pp    = p0;
      while(pp <= maxp && guard < 40)
        {
         if(ChartTimePriceToXY(0, 0, t_mid, pp, px, py))
           {
            if(py >= hy0 + 6 && py <= ts_y - 8)
              {
               X9Rect(StringFormat("%sPtk%d", GUI_PREFIX, guard), ps_x, py, 4, 1, X9C_DIM, X9C_DIM);
               X9TxtR(StringFormat("%sPlb%d", GUI_PREFIX, guard), DoubleToString(pp, Digits),
                      hx1 - 6, py - 5, X9C_MUTED, 7, false, "Consolas");
              }
           }
         pp += step;
         guard++;
        }
      for(int g2 = guard; g2 < 40; g2++)
        {
         ObjectDelete(0, StringFormat("%sPtk%d", GUI_PREFIX, g2));
         ObjectDelete(0, StringFormat("%sPlb%d", GUI_PREFIX, g2));
        }
     }

   //--- current bid tag
   int bx, by2;
   if(Bid > 0.0 && ChartTimePriceToXY(0, 0, t_mid, Bid, bx, by2))
     {
      if(by2 > hy0 + 4 && by2 < ts_y - 10)
        {
         X9Rect(GUI_PREFIX + "BidTag", ps_x + 1, by2 - 7, ps_w - 3, 14, C'26,74,92', X9C_CYAN);
         X9TxtC(GUI_PREFIX + "BidTxt", DoubleToString(Bid, Digits), ps_x + ps_w / 2, by2, X9C_WHITE, 7, true, "Consolas");
        }
      else
        {
         ObjectDelete(0, GUI_PREFIX + "BidTag");
         ObjectDelete(0, GUI_PREFIX + "BidTxt");
        }
     }
   else
     {
      ObjectDelete(0, GUI_PREFIX + "BidTag");
      ObjectDelete(0, GUI_PREFIX + "BidTxt");
     }

   //--- Entry / SL / TP tags for live EA positions (reference look)
   ObjectsDeleteAll(0, GUI_PREFIX + "Tag");
   int tag_slot = 0;
   int used_y[24];
   for(int u = 0; u < 24; u++) used_y[u] = -999;
   for(int oi = 0; oi < OrdersTotal(); oi++)
     {
      if(!OrderSelect(oi, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderSymbol() != Symbol()) continue;
      int mg = OrderMagicNumber();
      if(mg < InpMagicNumber + 1 || mg > InpMagicNumber + 9) continue;
      int ot = OrderType();
      if(ot > OP_SELL) continue;

      double ep = OrderOpenPrice();
      double sp = OrderStopLoss();
      double tp = OrderTakeProfit();
      for(int k = 0; k < 3; k++)
        {
         double price = (k == 0) ? ep : ((k == 1) ? sp : tp);
         if(price <= 0.0) continue;
         int tx2, ty2;
         if(!ChartTimePriceToXY(0, 0, t_mid, price, tx2, ty2)) continue;
         if(ty2 < hy0 + 8 || ty2 > ts_y - 8) continue;
         //--- avoid tag collisions
         for(int s2 = 0; s2 < tag_slot && s2 < 24; s2++)
           {
            if(MathAbs(ty2 - used_y[s2]) < 15)
              {
               ty2 += 15;
               break;
              }
           }
         if(ty2 > ts_y - 8) ty2 = ts_y - 8;
         if(tag_slot < 24) { used_y[tag_slot] = ty2; tag_slot++; }

         string tn = StringFormat("%sTag%d_%d", GUI_PREFIX, oi, k);
         color  bg2, fg2;
         string txt;
         if(k == 0)      { bg2 = X9C_CYAN;  fg2 = C'6,16,20';  txt = "Entry " + DoubleToString(price, Digits); }
         else if(k == 1) { bg2 = X9C_RED;   fg2 = X9C_WHITE;   txt = "SL " + DoubleToString(price, Digits); }
         else            { bg2 = X9C_AMBER; fg2 = C'24,16,4';   txt = "TP " + DoubleToString(price, Digits); }
         X9Rect(tn, ps_x - 56, ty2 - 7, 56, 14, bg2, bg2);
         X9TxtC(tn + "T", txt, ps_x - 28, ty2, fg2, 7, true, "Consolas");
        }
     }

   //================== TIME SCALE ==================
   X9Rect(GUI_PREFIX + "TsBg", hx0, ts_y, ps_x - hx0, ts_h, X9C_TELEBG, X9C_BORDER2);
   X9Rect(GUI_PREFIX + "TsEdge", hx0, ts_y, ps_x - hx0, 1, X9C_BORDER2, X9C_BORDER2);

   //--- px per bar at the right edge -> pick label spacing ~110px
   int xa, ya, xb, yb;
   datetime t0 = iTime(Symbol(), Period(), 0);
   datetime t1 = iTime(Symbol(), Period(), 1);
   double   pm = (minp + maxp) / 2.0;
   double   px_per_bar = 0.0;
   if(t0 > 0 && t1 > 0 && ChartTimePriceToXY(0, 0, t0, pm, xa, ya) && ChartTimePriceToXY(0, 0, t1, pm, xb, yb))
      px_per_bar = (double)(xa - xb);
   if(px_per_bar < 0.5) px_per_bar = 8.0;
   int bars_per = (int)MathCeil(110.0 / px_per_bar);
   if(bars_per < 1) bars_per = 1;

   long   t_ref_l = 0;
   double p_ref   = 0.0;
   if(!ChartXYToTimePrice(0, 0, hx1 - 70, mid_y, t_ref_l, p_ref))
      t_ref_l = (long)t0;
   int b_start = iBarShift(Symbol(), Period(), (datetime)t_ref_l);
   if(b_start < 0) b_start = 0;

   string tmons[12] = {"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"};
   int shown_lbl = 0;
   for(int kk = 0; kk < 8; kk++)
     {
      int bar = b_start - kk * bars_per;
      if(bar < 0) break;
      datetime tt = iTime(Symbol(), Period(), bar);
      if(tt <= 0) break;
      int lx, ly2;
      if(!ChartTimePriceToXY(0, 0, tt, pm, lx, ly2)) continue;
      if(lx < hx0 + 34 || lx > ps_x - 34) continue;
      MqlDateTime dt;
      TimeToStruct(tt, dt);
      string txt2;
      if(Period() >= PERIOD_D1)
         txt2 = StringFormat("%02d %s", dt.day, tmons[dt.mon - 1]);
      else
         txt2 = StringFormat("%02d %s %02d:%02d", dt.day, tmons[dt.mon - 1], dt.hour, dt.min);
      X9TxtC(StringFormat("%sTsl%d", GUI_PREFIX, kk), txt2, lx, ts_y + ts_h / 2, X9C_MUTED, 7, false, "Consolas");
      shown_lbl++;
     }
     {
      for(int zz = shown_lbl; zz < 8; zz++)
         ObjectDelete(0, StringFormat("%sTsl%d", GUI_PREFIX, zz));
     }
  }

//+------------------------------------------------------------------+
//| Display-only replay cursor (SIM - never affects trading)          |
//+------------------------------------------------------------------+
void X9RenderReplayCursor()
  {
   if(!m_x9_rep)
     {
      ObjectDelete(0, GUI_PREFIX + "RepLine");
      ObjectDelete(0, GUI_PREFIX + "RepTag");
      ObjectDelete(0, GUI_PREFIX + "RepTagT");
      return;
     }
   int bars = iBars(Symbol(), Period());
   if(m_x9_rep_bar >= bars) m_x9_rep_bar = bars - 1;
   if(m_x9_rep_bar < 0) m_x9_rep_bar = 0;
   datetime rt = iTime(Symbol(), Period(), m_x9_rep_bar);
   if(rt <= 0) return;

   if(ObjectFind(0, GUI_PREFIX + "RepLine") >= 0)
      ObjectDelete(0, GUI_PREFIX + "RepLine");
   ObjectCreate(0, GUI_PREFIX + "RepLine", OBJ_VLINE, 0, rt, 0);
   ObjectSetInteger(0, GUI_PREFIX + "RepLine", OBJPROP_COLOR, X9C_GOLD);
   ObjectSetInteger(0, GUI_PREFIX + "RepLine", OBJPROP_STYLE, STYLE_DOT);
   ObjectSetInteger(0, GUI_PREFIX + "RepLine", OBJPROP_WIDTH, 1);
   ObjectSetInteger(0, GUI_PREFIX + "RepLine", OBJPROP_BACK, false);
   ObjectSetInteger(0, GUI_PREFIX + "RepLine", OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, GUI_PREFIX + "RepLine", OBJPROP_HIDDEN, true);

   int tx3, ty3;
   int tag_x = m_x9_cx0 + 8;
   if(ChartTimePriceToXY(0, 0, rt, ChartGetDouble(0, CHART_PRICE_MAX, 0), tx3, ty3))
     {
      tag_x = tx3 + 6;
      if(tag_x < m_x9_cx0 + 4) tag_x = m_x9_cx0 + 4;
      if(tag_x > m_x9_cx1 - 130) tag_x = m_x9_cx1 - 130;
     }
   X9Rect(GUI_PREFIX + "RepTag", tag_x, m_x9_hole_y0 + 6, 118, 15, C'46,36,10', X9C_GOLD);
   X9TxtC(GUI_PREFIX + "RepTagT", "SIM  " + X9RepTimeStr(), tag_x + 59, m_x9_hole_y0 + 14, X9C_GOLD_LT, 7, true, "Consolas");
  }

//+------------------------------------------------------------------+
//| High-Low reference lines (toggle)                                 |
//+------------------------------------------------------------------+
void X9RenderHiLo()
  {
   if(!m_x9_hilo)
     {
      ObjectDelete(0, GUI_PREFIX + "HL_H");
      ObjectDelete(0, GUI_PREFIX + "HL_L");
      return;
     }
   double hi = -1.0, lo = -1.0;
   int look = 100;
   if(iBars(Symbol(), Period()) < look) look = iBars(Symbol(), Period());
   for(int i = 0; i < look; i++)
     {
      double hh = iHigh(Symbol(), Period(), i);
      double ll = iLow(Symbol(), Period(), i);
      if(hi < 0.0 || hh > hi) hi = hh;
      if(lo < 0.0 || ll < lo) lo = ll;
     }
   if(hi > 0.0)
      X9SwingLine(GUI_PREFIX + "HL_H", hi, X9C_GOLD, "Range High");
   if(lo > 0.0)
      X9SwingLine(GUI_PREFIX + "HL_L", lo, X9C_CYAN, "Range Low");
  }

void X9SwingLine(string name, double price, color clr, string tip)
  {
   if(ObjectFind(0, name) < 0)
     {
      ObjectCreate(0, name, OBJ_HLINE, 0, 0, price);
      ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_DOT);
      ObjectSetInteger(0, name, OBJPROP_WIDTH, 1);
      ObjectSetInteger(0, name, OBJPROP_BACK, true);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
     }
   ObjectSetDouble(0, name, OBJPROP_PRICE, price);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetString(0, name, OBJPROP_TOOLTIP, tip);
  }

//+------------------------------------------------------------------+
//| RIGHT 1 - profit analyzer (KPI cards + recent performance)        |
//+------------------------------------------------------------------+
void RenderProfitAnalyzer()
  {
   if(IsOptimization())
      return;
   if(m_x9_focus || !InpShowProfitPanel)
     {
      ObjectsDeleteAll(0, GUI_PA_PREFIX);
      X9RegClear(GUI_PA_PREFIX);
      m_sig_pa = "";
      return;
     }

   X9Layout();
   BuildPeriodStats(false);

   int px = m_x9_rx;
   int py = m_x9_pa_y;
   int pw = m_x9_rw;
   int ph = m_x9_pa_h;
   if(pw < 260 || ph < 200)
     {
      ObjectsDeleteAll(0, GUI_PA_PREFIX);
      X9RegClear(GUI_PA_PREFIX);
      return;
     }

   string sig = StringFormat("%d_%d_%d_%d_%d", px, py, pw, ph, m_pa_sel);
   if(sig != m_sig_pa)
     {
      ObjectsDeleteAll(0, GUI_PA_PREFIX);
      X9RegClear(GUI_PA_PREFIX);
      m_sig_pa = sig;
     }

   X9PanelBox(GUI_PA_PREFIX, px, py, pw, ph);

   //--- header: trophy + title + period chips
   if(SkinOn())
      SkinImage(GUI_PA_PREFIX + "Ico", px + 10, py + 7, 18, 18, SkinPath("ico_pa.bmp"));
   else
     {
      ObjectDelete(0, GUI_PA_PREFIX + "Ico");
      X9Rect(GUI_PA_PREFIX + "IcoV", px + 12, py + 9, 14, 14, X9C_GOLD, X9C_GOLD);
     }
   X9Txt(GUI_PA_PREFIX + "Title", "PROFIT ANALYZER", px + 34, py + 9, X9C_GOLD, 9, true, "Segoe UI");

   string per[4];
   per[0] = "ALL"; per[1] = "TDAY"; per[2] = "W1"; per[3] = "MN";
   int chip_w = 44, chip_h = 18, chip_g = 4;
   int chips_w = 4 * chip_w + 3 * chip_g;
   int chip_x0 = px + pw - 10 - chips_w;
   //--- selector semantics: 0=TODAY 1=WEEK 2=MONTH 3=ALL (index into m_pa_period)
   int sel_idx[4];
   sel_idx[0] = 3; sel_idx[1] = 0; sel_idx[2] = 1; sel_idx[3] = 2;
   for(int c = 0; c < 4; c++)
     {
      bool act = (m_pa_sel == sel_idx[c]);
      int bx = chip_x0 + c * (chip_w + chip_g);
      X9Btn(StringFormat("%sPer%d", GUI_PA_PREFIX, c),
            act ? "chip_on_" : "chip_", per[c], bx, py + 8, chip_w, chip_h,
            act ? X9C_GOLD : X9C_PANEL2, act ? C'24,18,6' : X9C_MUTED,
            act ? X9C_GOLD_LT : X9C_BORDER2, 7);
      if(SkinOn())
         X9TxtC(StringFormat("%sPer%dT", GUI_PA_PREFIX, c), per[c], bx + chip_w / 2, py + 17,
                act ? C'26,20,8' : X9C_MUTED, 7, true, "Segoe UI");
      else
         ObjectDelete(0, StringFormat("%sPer%dT", GUI_PA_PREFIX, c));
     }

   int sel = m_pa_sel;
   if(sel < 0 || sel > 3) sel = 3;
   PeriodStat ps = m_pa_period[sel];

   //--- KPI cards
   int ky = py + 36;
   int kh = X9ClampI((int)(ph * 0.27), 78, 104);
   int kg = 6;
   int kw = (pw - 24 - 3 * kg) / 4;
   string k_lbl[4];
   k_lbl[0] = "Total Trades"; k_lbl[1] = "Win Rate";
   k_lbl[2] = "Profit Factor"; k_lbl[3] = "Net Profit";
   string k_val[4];
   k_val[0] = IntegerToString(ps.trades);
   double wr = (ps.trades > 0) ? (100.0 * (double)ps.wins / (double)ps.trades) : 0.0;
   k_val[1] = StringFormat("%.1f%%", wr);
   double pf = PeriodPF(ps);
   k_val[2] = (ps.trades > 0) ? StringFormat("%.2f", pf) : "-";
   k_val[3] = (ps.net >= 0.0 ? "+" : "-") + "$" + X9Money(MathAbs(ps.net));
   color k_clr[4];
   k_clr[0] = X9C_TEXT;
   k_clr[1] = (wr >= 50.0) ? X9C_GREEN : X9C_AMBER;
   k_clr[2] = (ps.trades == 0) ? X9C_MUTED : ((pf >= 1.2) ? X9C_GREEN : ((pf >= 1.0) ? X9C_AMBER : X9C_RED));
   k_clr[3] = (ps.net >= 0.0) ? X9C_GREEN : X9C_RED;

   for(int i2 = 0; i2 < 4; i2++)
     {
      int kx = px + 12 + i2 * (kw + kg);
      X9Rect(StringFormat("%sK%dBg", GUI_PA_PREFIX, i2), kx, ky, kw, kh, X9C_CARD, X9C_BORDER2);
      X9Rect(StringFormat("%sK%dHi", GUI_PA_PREFIX, i2), kx + 1, ky + 1, kw - 2, 1, X9C_HILITE, X9C_HILITE);
      X9Txt(StringFormat("%sK%dL", GUI_PA_PREFIX, i2), k_lbl[i2], kx + 8, ky + 7, X9C_MUTED, 7, false, "Segoe UI");
      int vfs = (i2 == 3 && kw < 92) ? 11 : 13;
      X9Txt(StringFormat("%sK%dV", GUI_PA_PREFIX, i2), k_val[i2], kx + 8, ky + 22, k_clr[i2], vfs, true, "Consolas");

      if(i2 == 1)
        {
         //--- circular win-rate gauge (raster donut)
         ObjectDelete(0, StringFormat("%sK%dI", GUI_PA_PREFIX, i2));
         ObjectDelete(0, StringFormat("%sK%dIv", GUI_PA_PREFIX, i2));
         int dx = kx + kw / 2 - X9D_S / 2;
         int dy = ky + kh - X9D_S - 4;
         if(dy < ky + 42) dy = ky + 42;
         X9RenderDonut(dx, dy, wr);
        }
      else if(SkinOn())
        {
         ObjectDelete(0, StringFormat("%sK%dIv", GUI_PA_PREFIX, i2));
         SkinImage(StringFormat("%sK%dI", GUI_PA_PREFIX, i2), kx + 8, ky + kh - 28, 30, 24,
                   SkinPath(StringFormat("kpi_%d.bmp", i2 + 1)));
        }
      else
        {
         ObjectDelete(0, StringFormat("%sK%dI", GUI_PA_PREFIX, i2));
         X9Rect(StringFormat("%sK%dIv", GUI_PA_PREFIX, i2), kx + 8, ky + kh - 24, 24, 16,
                X9C_PANEL2, X9C_BORDER2);
        }
     }

   //--- recent performance section
   int sy = ky + kh + 12;
   X9Txt(GUI_PA_PREFIX + "RtTitle", "RECENT PERFORMANCE", px + 12, sy, X9C_GOLD, 8, true, "Segoe UI");
   ObjectDelete(0, GUI_PA_PREFIX + "RtRule");

   int hy = sy + 20;
   int x0 = px + 12;
   int iw = pw - 24;
   X9Rect(GUI_PA_PREFIX + "RtCh", x0, hy, iw, 16, X9C_COLHDR, X9C_COLHDR);
   int c_trd = x0 + (int)(iw * 0.34);
   int c_win = x0 + (int)(iw * 0.50);
   int c_los = x0 + (int)(iw * 0.655);
   int c_pro = x0 + (int)(iw * 0.86);
   int c_wr  = x0 + iw - 6;
   color hc = X9C_DIM;
   X9Txt(GUI_PA_PREFIX + "Rh0", "Period",  x0 + 6,  hy + 4, hc, 7, true, "Segoe UI");
   X9TxtR(GUI_PA_PREFIX + "Rh1", "Trades", c_trd, hy + 4, hc, 7, true, "Segoe UI");
   X9TxtR(GUI_PA_PREFIX + "Rh2", "Wins",   c_win, hy + 4, hc, 7, true, "Segoe UI");
   X9TxtR(GUI_PA_PREFIX + "Rh3", "Losses", c_los, hy + 4, hc, 7, true, "Segoe UI");
   X9TxtR(GUI_PA_PREFIX + "Rh4", "Profit", c_pro, hy + 4, hc, 7, true, "Segoe UI");
   X9TxtR(GUI_PA_PREFIX + "Rh5", "Win %",  c_wr,  hy + 4, hc, 7, true, "Segoe UI");

   int r_top = hy + 17;
   int foot_y = py + ph - 18;
   int rows_area = foot_y - r_top - 4;
   int pitch = rows_area / 4;
   if(pitch < 20) pitch = 20;
   if(pitch > 34) pitch = 34;

   string rlab[4];
   rlab[0] = "Today"; rlab[1] = "This Week"; rlab[2] = "This Month"; rlab[3] = "Total";
   for(int r = 0; r < 4; r++)
     {
      int ry = r_top + r * pitch;
      if(ry + pitch > foot_y) break;
      bool is_tot = (r == 3);
      color bg3 = is_tot ? X9C_ROW_ALT : (((r % 2) == 0) ? X9C_ROW : X9C_ROW_ALT);
      X9Rect(StringFormat("%sRbg%d", GUI_PA_PREFIX, r), x0, ry, iw, pitch - 1, bg3, bg3);
      X9Rect(StringFormat("%sRln%d", GUI_PA_PREFIX, r), x0, ry + pitch - 1, iw, 1, X9C_HAIR, X9C_HAIR);
      if(is_tot)
         X9Rect(GUI_PA_PREFIX + "RwTotTop", x0, ry, iw, 1, X9C_GOLD, X9C_GOLD);

      PeriodStat rs = m_pa_period[r];
      int ty = ry + (pitch - 9) / 2;
      double rw2 = (rs.trades > 0) ? (100.0 * (double)rs.wins / (double)rs.trades) : 0.0;
      color pnl_c = (rs.net > 0.005) ? X9C_GREEN : ((rs.net < -0.005) ? X9C_RED : X9C_MUTED);
      color wr_c  = (rw2 >= 50.0) ? X9C_GREEN : X9C_AMBER;

      X9Txt(StringFormat("%sRp%d", GUI_PA_PREFIX, r), rlab[r], x0 + 6, ty,
            is_tot ? X9C_WHITE : X9C_TEXT, 7, is_tot, "Segoe UI");
      X9TxtR(StringFormat("%sRt%d", GUI_PA_PREFIX, r), IntegerToString(rs.trades), c_trd, ty, X9C_TEXT, 7, false, "Consolas");
      X9TxtR(StringFormat("%sRw%d", GUI_PA_PREFIX, r), IntegerToString(rs.wins), c_win, ty, X9C_GREEN, 7, false, "Consolas");
      X9TxtR(StringFormat("%sRl2%d", GUI_PA_PREFIX, r), IntegerToString(rs.losses), c_los, ty, X9C_RED, 7, false, "Consolas");
      X9TxtR(StringFormat("%sRp2%d", GUI_PA_PREFIX, r),
             (rs.net >= 0.0 ? "+" : "-") + "$" + X9Money(MathAbs(rs.net)), c_pro, ty, pnl_c, 7, true, "Consolas");
      X9TxtR(StringFormat("%sRw2%d", GUI_PA_PREFIX, r), StringFormat("%.1f%%", rw2), c_wr, ty, wr_c, 7, true, "Consolas");
     }

   ObjectDelete(0, GUI_PA_PREFIX + "Foot");
  }

void RenderProfitAnalyserPanel()
  {
   RenderProfitAnalyzer();
  }

//+------------------------------------------------------------------+
//| RIGHT 2 - equity curve (real closed-trade history, ARGB raster)   |
//+------------------------------------------------------------------+
void RenderEquityCurvePanel()
  {
   if(IsOptimization())
      return;
   if(m_x9_focus || !InpShowEquityPanel)
     {
      ObjectsDeleteAll(0, GUI_EQ_PREFIX);
      X9RegClear(GUI_EQ_PREFIX);
      m_sig_eq = "";
      return;
     }

   X9Layout();
   m_eq_dirty = false;

   int ex = m_x9_rx + 12;
   int ey = m_x9_eq_y;
   int ew = m_x9_rw - 24;
   int eh = m_x9_eq_h;
   if(ew < 200 || eh < 140)
     {
      ObjectsDeleteAll(0, GUI_EQ_PREFIX);
      X9RegClear(GUI_EQ_PREFIX);
      return;
     }

   string sig = StringFormat("%d_%d_%d_%d_%d", ex, ey, ew, eh, m_eq_filter_mode);
   if(sig != m_sig_eq)
     {
      ObjectsDeleteAll(0, GUI_EQ_PREFIX);
      X9RegClear(GUI_EQ_PREFIX);
      m_sig_eq = sig;
     }

   X9PanelBox(GUI_EQ_PREFIX, ex - 12, ey, m_x9_rw, eh);

   //--- header: icon + title + legend
   if(SkinOn())
      SkinImage(GUI_EQ_PREFIX + "Ico", ex, ey + 7, 18, 18, SkinPath("ico_eq.bmp"));
   else
     {
      ObjectDelete(0, GUI_EQ_PREFIX + "Ico");
      X9Rect(GUI_EQ_PREFIX + "IcoV", ex + 2, ey + 9, 14, 14, X9C_CYAN, X9C_CYAN);
     }
   X9Txt(GUI_EQ_PREFIX + "Title", "EQUITY CURVE", ex + 24, ey + 9, X9C_GOLD, 9, true, "Segoe UI");
   //--- legend right
   int lg_x = ex + ew - 150;
   if(SkinOn())
     {
      SkinImage(GUI_EQ_PREFIX + "LgD1", lg_x, ey + 13, 8, 8, SkinPath("dot_cyan.bmp"));
      SkinImage(GUI_EQ_PREFIX + "LgD2", lg_x + 74, ey + 13, 8, 8, SkinPath("dot_gold.bmp"));
     }
   else
     {
      ObjectDelete(0, GUI_EQ_PREFIX + "LgD1");
      ObjectDelete(0, GUI_EQ_PREFIX + "LgD2");
      X9Rect(GUI_EQ_PREFIX + "LgD1V", lg_x, ey + 13, 8, 8, X9C_CYAN, X9C_CYAN);
      X9Rect(GUI_EQ_PREFIX + "LgD2V", lg_x + 74, ey + 13, 8, 8, X9C_GOLD, X9C_GOLD);
     }
   X9Txt(GUI_EQ_PREFIX + "Lg1", "Equity", lg_x + 12, ey + 11, X9C_TEXT, 7, false, "Segoe UI");
   X9Txt(GUI_EQ_PREFIX + "Lg2", "HWM", lg_x + 86, ey + 11, m_eq_show_hwm ? X9C_GOLD : X9C_DIM, 7, false, "Segoe UI");

   //--- geometry: raster canvas is FIXED (Eq* pixel helpers index EQ_BMP_W/H);
   //--- the bitmap label is stretched to the panel slot (display size)
   int pad_r = 54;
   int pad_b = 20;
   int plot_pad_t = 10;
   int canvas_y = ey + 30;
   int dw = ew;                              // display width
   int dh = eh - 30 - 42;                    // display height (header + button row)
   if(dh < 70) dh = 70;
   int canvas_x = ex;
   int rw_r = EQ_BMP_W;
   int rh_r = EQ_BMP_H;
   double sx = (double)dw / (double)rw_r;
   double sy = (double)dh / (double)rh_r;

   //--- filter slice (ALL or TODAY)
   datetime day_start = iTime(Symbol(), PERIOD_D1, 0);
   double   s_eq[];
   double   s_hwm[];
   double   s_tm[];
   int      n = 0;
   int      closed_in_slice = 0;

   if(m_eq_filter_mode == 0)
     {
      for(int i = 0; i < m_eq_count; i++)
        {
         ArrayResize(s_eq, n + 1); ArrayResize(s_hwm, n + 1); ArrayResize(s_tm, n + 1);
         s_eq[n] = m_eq_points[i].equity;
         s_hwm[n] = m_eq_points[i].hwm;
         s_tm[n] = (double)m_eq_points[i].time;
         n++;
        }
      closed_in_slice = m_eq_closed_trades;
     }
   else
     {
      double today_anchor = (m_eq_count > 0) ? m_eq_points[m_eq_count - 1].equity : AccountBalance();
      for(int i2 = 0; i2 < m_eq_count; i2++)
         if(m_eq_points[i2].time < day_start)
            today_anchor = m_eq_points[i2].equity;
      ArrayResize(s_eq, 1); ArrayResize(s_hwm, 1); ArrayResize(s_tm, 1);
      s_eq[0] = today_anchor; s_hwm[0] = today_anchor; s_tm[0] = (double)day_start;
      n = 1;
      double day_peak = today_anchor;
      for(int i3 = 1; i3 < m_eq_count; i3++)
        {
         if(m_eq_points[i3].time < day_start) continue;
         if(m_eq_points[i3].equity > day_peak) day_peak = m_eq_points[i3].equity;
         ArrayResize(s_eq, n + 1); ArrayResize(s_hwm, n + 1); ArrayResize(s_tm, n + 1);
         s_eq[n] = m_eq_points[i3].equity;
         s_hwm[n] = day_peak;
         s_tm[n] = (double)m_eq_points[i3].time;
         n++;
         closed_in_slice++;
        }
     }

   if(n == 0)
     {
      double cb = AccountBalance();
      ArrayResize(s_eq, 2); ArrayResize(s_hwm, 2); ArrayResize(s_tm, 2);
      s_eq[0] = cb; s_hwm[0] = cb; s_tm[0] = (double)TimeCurrent();
      s_eq[1] = cb; s_hwm[1] = cb; s_tm[1] = (double)TimeCurrent();
      n = 2;
     }
   else if(n == 1)
     {
      ArrayResize(s_eq, 2); ArrayResize(s_hwm, 2); ArrayResize(s_tm, 2);
      s_eq[1] = s_eq[0]; s_hwm[1] = s_hwm[0]; s_tm[1] = s_tm[0] + 60;
      n = 2;
     }

   double v_min = s_eq[0], v_max = s_eq[0];
   for(int i4 = 0; i4 < n; i4++)
     {
      if(s_eq[i4] < v_min) v_min = s_eq[i4];
      if(s_eq[i4] > v_max) v_max = s_eq[i4];
      if(m_eq_show_hwm && s_hwm[i4] > v_max) v_max = s_hwm[i4];
     }
   double span = v_max - v_min;
   double start_eq = s_eq[0];
   double cur_eq = s_eq[n - 1];
   if(span < MathMax(10.0, start_eq * 0.002))
     {
      double pad = MathMax(10.0, start_eq * 0.002);
      v_min -= pad; v_max += pad;
     }
   else
     {
      v_min -= span * 0.10; v_max += span * 0.10;
     }
   //--- snap the padded range to a nice grid so labels land on round numbers
   double step1 = 0.0;
   double rstep = (v_max - v_min) / 4.0;
   if(rstep > 0.0)
     {
      double mag = MathPow(10.0, MathFloor(MathLog10(rstep)));
      if(mag <= 0.0) mag = 1.0;
      double nrm = rstep / mag;
      step1 = mag * ((nrm < 1.5) ? 1.0 : ((nrm < 3.5) ? 2.0 : ((nrm < 7.5) ? 5.0 : 10.0)));
      v_max = MathCeil(v_max / step1) * step1;
      v_min = MathFloor(v_min / step1) * step1;
      if(v_max - v_min < step1)
         v_max = v_min + step1;
     }
   double net_gain = cur_eq - start_eq;
   bool   is_up = (net_gain >= 0.0);

   //--- resize pixel buffer + rasterize (fixed raster size)
   int need = rw_r * rh_r;
   if(ArraySize(m_eq_pixels) != need)
      ArrayResize(m_eq_pixels, need);

   uint argb_bg    = X9ARGB(255, 11, 16, 24);
   uint argb_border = X9ARGB(255, 35, 43, 54);
   uint argb_grid  = X9ARGB(255, 26, 34, 48);
   uint argb_hwm   = X9ARGB(255, 213, 172, 72);
   uint argb_eq    = is_up ? X9ARGB(255, 49, 200, 232) : X9ARGB(255, 240, 68, 85);
   uchar fill_r = is_up ? (uchar)40 : (uchar)150;
   uchar fill_g = is_up ? (uchar)110 : (uchar)40;
   uchar fill_b = is_up ? (uchar)190 : (uchar)60;

   int plot_x = 8;
   int plot_y = plot_pad_t;
   int plot_w = rw_r - pad_r - plot_x;
   int plot_h = rh_r - pad_b - plot_y;
   if(plot_w < 20 || plot_h < 20) { plot_w = 20; plot_h = 20; }

   EqClearCanvas(argb_bg);
   EqDrawRectOutline(0, 0, rw_r, rh_r, argb_border);

   int grid_steps = 4;
   if(step1 > 0.0)
      grid_steps = (int)MathRound((v_max - v_min) / step1);
   if(grid_steps < 2) grid_steps = 2;
   if(grid_steps > 12) grid_steps = 12;
   for(int g = 0; g <= grid_steps; g++)
     {
      int gy2 = plot_y + (int)MathRound(((double)g / (double)grid_steps) * (double)plot_h);
      EqDrawHLineDashed(plot_x, plot_x + plot_w, gy2, argb_grid, 2, 4);
     }
   for(int vg = 1; vg < 5; vg++)
     {
      int vx = plot_x + (int)MathRound(((double)vg / 5.0) * (double)plot_w);
      EqDrawVLineDashed(vx, plot_y, plot_y + plot_h, argb_grid, 2, 4);
     }

   //--- starting-balance baseline
   int base_y = EqValToY(start_eq, v_min, v_max, plot_y, plot_h);
   EqDrawHLineDashed(plot_x, plot_x + plot_w, base_y, X9ARGB(255, 86, 94, 114), 4, 4);

   int px_arr[];
   int py_eq[];
   int py_hwm[];
   ArrayResize(px_arr, n); ArrayResize(py_eq, n); ArrayResize(py_hwm, n);
   for(int i5 = 0; i5 < n; i5++)
     {
      px_arr[i5] = plot_x + (int)MathRound(((double)i5 / (double)(n - 1)) * (double)plot_w);
      py_eq[i5]  = EqValToY(s_eq[i5], v_min, v_max, plot_y, plot_h);
      py_hwm[i5] = EqValToY(s_hwm[i5], v_min, v_max, plot_y, plot_h);
     }

   //--- translucent area fill under the curve
   int bottom_y = plot_y + plot_h;
   for(int i6 = 0; i6 < n - 1; i6++)
     {
      int x0a = px_arr[i6], y0a = py_eq[i6];
      int x1a = px_arr[i6 + 1], y1a = py_eq[i6 + 1];
      int dxa = MathMax(1, x1a - x0a);
      for(int px2 = x0a; px2 <= x1a; px2++)
        {
         double frac = (double)(px2 - x0a) / (double)dxa;
         int py_top = (int)MathRound((double)y0a + frac * (double)(y1a - y0a));
         int col_h = MathMax(1, bottom_y - py_top);
         for(int yy = py_top; yy <= bottom_y; yy++)
           {
            double vfrac = (double)(yy - py_top) / (double)col_h;
            int alpha_i = (int)MathRound(78.0 * (1.0 - vfrac) * (1.0 - vfrac));
            if(alpha_i > 2)
               EqBlendPixel(px2, yy, fill_r, fill_g, fill_b, (uchar)alpha_i);
           }
        }
     }

   //--- HWM dashed gold envelope
   if(m_eq_show_hwm)
     {
      for(int i7 = 0; i7 < n - 1; i7++)
         if((i7 % 2) == 0)
            EqDrawLine(px_arr[i7], py_hwm[i7], px_arr[i7 + 1], py_hwm[i7 + 1], argb_hwm, 1);
     }
   //--- equity line
   for(int i8 = 0; i8 < n - 1; i8++)
      EqDrawLine(px_arr[i8], py_eq[i8], px_arr[i8 + 1], py_eq[i8 + 1], argb_eq, 2);
   //--- endpoint marker
   int lx = px_arr[n - 1], ly = py_eq[n - 1];
   EqFillRect(lx - 3, ly - 3, 7, 7, argb_eq);
   EqDrawRectOutline(lx - 3, ly - 3, 7, 7, X9ARGB(255, 255, 255, 255));

   //--- upload canvas
   string bmp_name = GUI_EQ_PREFIX + "Canvas";
   if(ResourceCreate(m_eq_res_name, m_eq_pixels, (uint)rw_r, (uint)rh_r, 0, 0, (uint)rw_r, COLOR_FORMAT_ARGB_NORMALIZE))
     {
      if(ObjectFind(0, bmp_name) < 0)
        {
         ObjectCreate(0, bmp_name, OBJ_BITMAP_LABEL, 0, 0, 0);
         ObjectSetInteger(0, bmp_name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
         ObjectSetInteger(0, bmp_name, OBJPROP_BACK, false);
         ObjectSetInteger(0, bmp_name, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, bmp_name, OBJPROP_HIDDEN, true);
        }
      ObjectSetInteger(0, bmp_name, OBJPROP_XDISTANCE, canvas_x);
      ObjectSetInteger(0, bmp_name, OBJPROP_YDISTANCE, canvas_y);
      ObjectSetInteger(0, bmp_name, OBJPROP_XSIZE, dw);
      ObjectSetInteger(0, bmp_name, OBJPROP_YSIZE, dh);
      ObjectSetString(0, bmp_name, OBJPROP_BMPFILE, 0, m_eq_res_name);
      ObjectSetString(0, bmp_name, OBJPROP_BMPFILE, 1, m_eq_res_name);
     }

   //--- Y axis labels (plain thousands, reference style)
   for(int g2 = 0; g2 <= grid_steps; g2++)
     {
      int gy3 = plot_y + (int)MathRound(((double)g2 / (double)grid_steps) * (double)plot_h);
      double gv = v_max - ((double)g2 / (double)grid_steps) * (v_max - v_min);
      X9TxtR(StringFormat("%sYT%d", GUI_EQ_PREFIX, g2), X9EqNum(gv),
             canvas_x + (int)MathRound((double)(plot_x + plot_w + 48) * sx),
             canvas_y + (int)MathRound((double)gy3 * sy) - 5, X9C_MUTED, 7, false, "Consolas");
     }
   ObjectDelete(0, GUI_EQ_PREFIX + "LiveTag");
   ObjectDelete(0, GUI_EQ_PREFIX + "LiveTagT");

   //--- X axis date labels (real point timestamps)
   string emons[12] = {"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"};
   for(int d = 0; d < 4; d++)
     {
      int idx = (int)MathRound((double)d * (double)(n - 1) / 3.0);
      datetime dt2 = (datetime)s_tm[idx];
      MqlDateTime md;
      TimeToStruct(dt2, md);
      string dtxt = StringFormat("%s %02d", emons[md.mon - 1], md.day);
      int lxx = canvas_x + (int)MathRound(((double)plot_x + (double)d / 3.0 * (double)plot_w) * sx);
      int lyy = canvas_y + dh;
      if(d == 0)
         X9Txt(StringFormat("%sX%d", GUI_EQ_PREFIX, d), dtxt, lxx, lyy - 15, X9C_MUTED, 7, false, "Consolas");
      else
         if(d == 3)
            X9TxtR(StringFormat("%sX%d", GUI_EQ_PREFIX, d), dtxt, canvas_x + (int)MathRound((double)(plot_x + plot_w) * sx), lyy - 15, X9C_MUTED, 7, false, "Consolas");
         else
            X9TxtC(StringFormat("%sX%d", GUI_EQ_PREFIX, d), dtxt, lxx, lyy - 9, X9C_MUTED, 7, false, "Consolas");
     }

   //--- bottom control row: ALL / TODAY / HWM + focus button
   int by2 = ey + eh - 30;
   bool f0 = (m_eq_filter_mode == 0);
   bool f1 = (m_eq_filter_mode == 1);
   X9Btn(GUI_EQ_PREFIX + "BtnAll", f0 ? "chip_on_" : "chip_", "ALL", ex, by2, 52, 20,
         f0 ? X9C_GOLD : X9C_PANEL2, f0 ? C'24,18,6' : X9C_MUTED, f0 ? X9C_GOLD_LT : X9C_BORDER2, 7);
   X9Btn(GUI_EQ_PREFIX + "BtnToday", f1 ? "chip_on_" : "chip_", "TODAY", ex + 58, by2, 58, 20,
         f1 ? X9C_GOLD : X9C_PANEL2, f1 ? C'24,18,6' : X9C_MUTED, f1 ? X9C_GOLD_LT : X9C_BORDER2, 7);
   X9Btn(GUI_EQ_PREFIX + "BtnHwm", m_eq_show_hwm ? "chip_on_" : "chip_", "HWM", ex + 122, by2, 52, 20,
         m_eq_show_hwm ? X9C_GOLD : X9C_PANEL2, m_eq_show_hwm ? C'24,18,6' : X9C_MUTED,
         m_eq_show_hwm ? X9C_GOLD_LT : X9C_BORDER2, 7);
   X9Btn(GUI_EQ_PREFIX + "BtnEqFull", "hbtn_full_", "", ex + ew - 26, by2 - 1, 26, 22,
         X9C_PANEL2, X9C_TEXT, X9C_BORDER2, 8);
   if(SkinOn())
     {
      X9TxtC(GUI_EQ_PREFIX + "BtnAllT", "ALL", ex + 26, by2 + 10, f0 ? C'26,20,8' : X9C_MUTED, 7, true, "Segoe UI");
      X9TxtC(GUI_EQ_PREFIX + "BtnTodayT", "TODAY", ex + 87, by2 + 10, f1 ? C'26,20,8' : X9C_MUTED, 7, true, "Segoe UI");
      X9TxtC(GUI_EQ_PREFIX + "BtnHwmT", "HWM", ex + 148, by2 + 10, m_eq_show_hwm ? C'26,20,8' : X9C_MUTED, 7, true, "Segoe UI");
     }
   else
     {
      ObjectDelete(0, GUI_EQ_PREFIX + "BtnAllT");
      ObjectDelete(0, GUI_EQ_PREFIX + "BtnTodayT");
      ObjectDelete(0, GUI_EQ_PREFIX + "BtnHwmT");
     }

   //--- footer stats line (net / ROI / max DD)
   double max_dd = 0.0, peak_run = s_eq[0];
   for(int i9 = 0; i9 < n; i9++)
     {
      if(s_eq[i9] > peak_run) peak_run = s_eq[i9];
      if(peak_run > 0.0)
        {
         double dd_here = ((peak_run - s_eq[i9]) / peak_run) * 100.0;
         if(dd_here > max_dd) max_dd = dd_here;
        }
     }
   ObjectDelete(0, GUI_EQ_PREFIX + "Stats");
  }

//+------------------------------------------------------------------+
//| Lightweight clock / countdown / replay update (250 ms timer)      |
//+------------------------------------------------------------------+
void RenderCandleCountdown()
  {
   if(IsOptimization() || (IsTesting() && !IsVisualMode()))
      return;
   //--- drop the legacy floating countdown card from pre-5.27 builds
   if(ObjectFind(0, CD_PREFIX + "Box") >= 0)
      ObjectsDeleteAll(0, CD_PREFIX);
   X9UpdateClock();
  }

void X9UpdateClock()
  {
   datetime now = TimeCurrent();

   if(ObjectFind(0, GUI_PREFIX + "TeleClockV") >= 0)
      ObjectSetString(0, GUI_PREFIX + "TeleClockV", OBJPROP_TEXT, TimeToString(now, TIME_SECONDS));
   if(ObjectFind(0, GUI_PREFIX + "TeleDateV") >= 0)
      ObjectSetString(0, GUI_PREFIX + "TeleDateV", OBJPROP_TEXT, TimeToString(now, TIME_DATE));
   if(ObjectFind(0, GUI_PREFIX + "TeleSesV") >= 0)
      ObjectSetString(0, GUI_PREFIX + "TeleSesV", OBJPROP_TEXT, X9SessionShort());

   if(ObjectFind(0, GUI_PREFIX + "TeleCntV") >= 0)
     {
      if(!InpShowCandleCountdown)
         ObjectSetString(0, GUI_PREFIX + "TeleCntV", OBJPROP_TEXT, "--:--:--");
      else
        {
         int period_s = PeriodSeconds();
         if(period_s <= 0) period_s = 60;
         int elapsed = (int)(now - iTime(Symbol(), Period(), 0));
         if(elapsed < 0) elapsed = 0;
         if(elapsed > period_s) elapsed = period_s;
         int left = period_s - elapsed;
         ObjectSetString(0, GUI_PREFIX + "TeleCntV", OBJPROP_TEXT,
                         StringFormat("%02d:%02d:%02d", left / 3600, (left % 3600) / 60, left % 60));
         color cc = (left <= 60) ? X9C_AMBER : X9C_WHITE;
         ObjectSetInteger(0, GUI_PREFIX + "TeleCntV", OBJPROP_COLOR, cc);
        }
     }

   //--- display-only replay auto-advance (moves the SIM cursor toward "now")
   if(m_x9_rep && m_x9_rep_play)
     {
      if(GetTickCount() - m_x9_rep_ms > 900)
        {
         m_x9_rep_ms = GetTickCount();
         m_x9_rep_bar--;
         if(m_x9_rep_bar <= 0)
           {
            m_x9_rep_bar = 0;
            m_x9_rep = false;
            m_x9_rep_play = false;
           }
         X9RenderReplayCursor();
         RenderChartHeader(m_x9_cx0, m_x9_hdr_y, m_x9_cx1 - m_x9_cx0, m_x9_hdr_h);
        }
     }
   if(m_x9_rep)
      X9RenderReplayCursor();
  }

//+------------------------------------------------------------------+
//| Timer entry (called from OnTimer)                                 |
//+------------------------------------------------------------------+
void X9UI_Timer()
  {
   if(IsOptimization() || (IsTesting() && !IsVisualMode()))
      return;
   X9UpdateClock();
  }

//+------------------------------------------------------------------+
//| MASTER RENDERER                                                   |
//+------------------------------------------------------------------+
void RenderDashboard()
  {
   if(IsOptimization())
      return;

   X9Layout();

   //--- geometry signature: any resize / focus / settings change wipes the frame
   string sig = StringFormat("%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d_%d",
                             m_x9_cw, m_x9_ch,
                             m_x9_lx, m_x9_lw, m_x9_rx, m_x9_rw,
                             m_x9_cx0, m_x9_cx1,
                             m_x9_tele_y, m_x9_tele_h, m_x9_hdr_y, m_x9_hdr_h,
                             m_x9_tb_y, m_x9_tb_h, m_x9_dk_y, m_x9_dk_h,
                             m_x9_focus ? 1 : 0, m_x9_settings ? 1 : 0);
   if(sig != m_x9_sig)
     {
      ObjectsDeleteAll(0, GUI_PREFIX);
      X9RegClear(GUI_PREFIX);
      m_x9_sig = sig;
      m_sk_hover = -1;
      m_sk_press = "";
     }
   SkinCleanOnce();
   X9RegClear(GUI_PREFIX);

   int cx0 = m_x9_cx0;
   int cw  = m_x9_cx1 - m_x9_cx0;

   //--- chart header + scales are always present
   RenderChartHeader(cx0, m_x9_hdr_y, cw, m_x9_hdr_h);
   if(!m_x9_focus)
      RenderChartScales();
   else
     {
      ObjectDelete(0, GUI_PREFIX + "PsBg");
      ObjectDelete(0, GUI_PREFIX + "PsEdge");
      ObjectDelete(0, GUI_PREFIX + "TsBg");
      ObjectDelete(0, GUI_PREFIX + "TsEdge");
      ObjectDelete(0, GUI_PREFIX + "BidTag");
      ObjectDelete(0, GUI_PREFIX + "BidTxt");
     }
   X9RenderReplayCursor();
   X9RenderHiLo();

   if(m_x9_focus)
      return;

   //--- LEFT column
   if(InpShowPanel)
     {
      RenderGoldX9Header(m_x9_lx, m_x9_brand_y, m_x9_lw, m_x9_brand_h);
      RenderAccountOverview(m_x9_lx, m_x9_acct_y, m_x9_lw, m_x9_acct_h);
      RenderRiskTelemetry(m_x9_lx, m_x9_risk_y, m_x9_lw, m_x9_risk_h);
      RenderOpenTrades(m_x9_lx, m_x9_trade_y, m_x9_lw, m_x9_trade_h);
      RenderStrategiesTable(m_x9_lx, m_x9_strat_y, m_x9_lw, m_x9_strat_h);
     }
   else
     {
      ObjectsDeleteAll(0, GUI_PREFIX + "Brand");
      ObjectsDeleteAll(0, GUI_PREFIX + "Acct");
      ObjectsDeleteAll(0, GUI_PREFIX + "Risk");
      ObjectsDeleteAll(0, GUI_PREFIX + "Trd");
      ObjectsDeleteAll(0, GUI_PREFIX + "Str");
      ObjectsDeleteAll(0, GUI_PREFIX + "GaugeCanvas");
      ObjectsDeleteAll(0, GUI_PREFIX + "GV");
      ObjectsDeleteAll(0, GUI_PREFIX + "GL");
     }

   //--- CENTER chrome
   RenderMarketTelemetry(cx0, m_x9_tele_y, cw, m_x9_tele_h);
   RenderChartControls(cx0, m_x9_tb_y, cw, m_x9_tb_h);
   RenderCommandDock(cx0, m_x9_dk_y, cw, m_x9_dk_h);
   RenderFooter(0, m_x9_foot_y, m_x9_cw, m_x9_foot_h);
  }

//+------------------------------------------------------------------+
//| Event routing (returns true when the click was consumed)          |
//+------------------------------------------------------------------+
bool X9UI_OnEvent(const int id, const long lparam, const double dparam, const string sparam)
  {
   if(id != CHARTEVENT_OBJECT_CLICK)
      return(false);

   string n = sparam;
   bool handled = false;

   //==================== COMMAND DOCK ====================
   if(n == GUI_PREFIX + "DKCloseAll")
     {
      X9ResetBtnState(n);
      CloseAllPositionsAndOrders();
      SyncClosedTradeEquityCurve(true);
      handled = true;
      Print("Gold X9: Emergency CLOSE ALL triggered from Command Dock.");
     }
   else if(n == GUI_PREFIX + "DKCloseBuys")
     {
      X9ResetBtnState(n);
      ClosePositionsByType(OP_BUY);
      SyncClosedTradeEquityCurve(true);
      handled = true;
     }
   else if(n == GUI_PREFIX + "DKCloseSells")
     {
      X9ResetBtnState(n);
      ClosePositionsByType(OP_SELL);
      SyncClosedTradeEquityCurve(true);
      handled = true;
     }
   else if(n == GUI_PREFIX + "DKDelPend")
     {
      X9ResetBtnState(n);
      DeleteAllPendingOrders();
      handled = true;
     }
   else if(n == GUI_PREFIX + "DKBE")
     {
      X9ResetBtnState(n);
      ApplyBreakevenAll();
      handled = true;
     }
   else if(n == GUI_PREFIX + "DKTrail")
     {
      X9ResetBtnState(n);
      ApplyTrailingAll();
      handled = true;
     }
   else if(n == GUI_PREFIX + "DKPause")
     {
      X9ResetBtnState(n);
      m_user_paused = true;
      handled = true;
      Print("Gold X9: Trading PAUSED by user.");
     }
   else if(n == GUI_PREFIX + "DKResume")
     {
      X9ResetBtnState(n);
      m_user_paused = false;
      handled = true;
      Print("Gold X9: Trading RESUMED by user.");
     }
   else if(n == GUI_PREFIX + "DKReset")
     {
      X9ResetBtnState(n);
      ResetHaltAndResumeTrading();
      handled = true;
     }

   //==================== TOOLBAR: timeframes ====================
   if(!handled)
     {
      int tf_pick = -1;
      if(n == GUI_PREFIX + "TFM1")       tf_pick = PERIOD_M1;
      else if(n == GUI_PREFIX + "TFM5")  tf_pick = PERIOD_M5;
      else if(n == GUI_PREFIX + "TFM15") tf_pick = PERIOD_M15;
      else if(n == GUI_PREFIX + "TFM30") tf_pick = PERIOD_M30;
      else if(n == GUI_PREFIX + "TFH1")  tf_pick = PERIOD_H1;
      else if(n == GUI_PREFIX + "TFH4")  tf_pick = PERIOD_H4;
      else if(n == GUI_PREFIX + "TFD1")  tf_pick = PERIOD_D1;
      if(tf_pick >= 0)
        {
         X9ResetBtnState(n);
         ChartSetSymbolPeriod(0, Symbol(), (ENUM_TIMEFRAMES)tf_pick);
         handled = true;
        }
     }

   //==================== TOOLBAR: view toggles ====================
   if(!handled)
     {
      if(n == GUI_PREFIX + "TBGrid" || n == GUI_PREFIX + "STGrid")
        {
         X9ResetBtnState(n);
         bool on = (ChartGetInteger(0, CHART_SHOW_GRID) != 0);
         ChartSetInteger(0, CHART_SHOW_GRID, on ? 0 : 1);
         handled = true;
        }
      else if(n == GUI_PREFIX + "TBOrders" || n == GUI_PREFIX + "STLevels")
        {
         X9ResetBtnState(n);
         bool on2 = (ChartGetInteger(0, CHART_SHOW_TRADE_LEVELS) != 0);
         ChartSetInteger(0, CHART_SHOW_TRADE_LEVELS, on2 ? 0 : 1);
         handled = true;
        }
      else if(n == GUI_PREFIX + "TBSwings" || n == GUI_PREFIX + "STSwings")
        {
         X9ResetBtnState(n);
         m_show_swing_lines = !m_show_swing_lines;
         if(!m_show_swing_lines)
            ObjectsDeleteAll(0, SWING_PREFIX);
         else
            RenderSwingLines();
         handled = true;
        }
      else if(n == GUI_PREFIX + "TBHiLo" || n == GUI_PREFIX + "STHiLo")
        {
         X9ResetBtnState(n);
         m_x9_hilo = !m_x9_hilo;
         handled = true;
        }
      else if(n == GUI_PREFIX + "STClose")
        {
         X9ResetBtnState(n);
         m_x9_settings = false;
         handled = true;
        }
     }

   //==================== TOOLBAR: replay transport ====================
   if(!handled)
     {
      int bars = iBars(Symbol(), Period());
      if(n == GUI_PREFIX + "TBRew")
        {
         X9ResetBtnState(n);
         if(!m_x9_rep) { m_x9_rep = true; m_x9_rep_bar = 20; m_x9_rep_play = false; }
         else          { m_x9_rep_bar += 10; }
         if(m_x9_rep_bar > bars - 2) m_x9_rep_bar = MathMax(1, bars - 2);
         handled = true;
        }
      else if(n == GUI_PREFIX + "TBPlay")
        {
         X9ResetBtnState(n);
         if(!m_x9_rep)
           {
            m_x9_rep = true;
            m_x9_rep_bar = MathMin(60, MathMax(5, bars / 4));
            m_x9_rep_play = true;
            m_x9_rep_ms = GetTickCount();
           }
         else
            m_x9_rep_play = !m_x9_rep_play;
         handled = true;
        }
      else if(n == GUI_PREFIX + "TBFwd")
        {
         X9ResetBtnState(n);
         if(m_x9_rep)
           {
            m_x9_rep_bar -= 10;
            if(m_x9_rep_bar <= 0) { m_x9_rep_bar = 0; m_x9_rep = false; m_x9_rep_play = false; }
           }
         else
           {
            m_x9_rep = true;
            m_x9_rep_bar = 10;
            m_x9_rep_play = false;
           }
         handled = true;
        }
     }

   //==================== CHART HEADER ====================
   if(!handled)
     {
      if(n == GUI_PREFIX + "HDZoomIn")
        {
         X9ResetBtnState(n);
         int sc = (int)ChartGetInteger(0, CHART_SCALE, 0);
         ChartSetInteger(0, CHART_SCALE, X9ClampI(sc + 1, 0, 5));
         handled = true;
        }
      else if(n == GUI_PREFIX + "HDZoomOut")
        {
         X9ResetBtnState(n);
         int sc2 = (int)ChartGetInteger(0, CHART_SCALE, 0);
         ChartSetInteger(0, CHART_SCALE, X9ClampI(sc2 - 1, 0, 5));
         handled = true;
        }
      else if(n == GUI_PREFIX + "HDFull" || n == GUI_EQ_PREFIX + "BtnEqFull")
        {
         X9ResetBtnState(n);
         m_x9_focus = !m_x9_focus;
         if(m_x9_focus)
           {
            ObjectsDeleteAll(0, GUI_PA_PREFIX);
            ObjectsDeleteAll(0, GUI_EQ_PREFIX);
            X9RegClear(GUI_PA_PREFIX);
            X9RegClear(GUI_EQ_PREFIX);
            m_sig_pa = "";
            m_sig_eq = "";
           }
         handled = true;
        }
      else if(n == GUI_PREFIX + "HDSet")
        {
         X9ResetBtnState(n);
         m_x9_settings = !m_x9_settings;
         handled = true;
        }
     }

   //==================== PROFIT ANALYZER ====================
   if(!handled)
     {
      for(int p = 0; p < 4; p++)
        {
         if(n == StringFormat("%sPer%d", GUI_PA_PREFIX, p))
           {
            X9ResetBtnState(n);
            int sel_map[4] = {3, 0, 1, 2};
            m_pa_sel = sel_map[p];
            handled = true;
            break;
           }
        }
     }

   //==================== EQUITY CURVE ====================
   if(!handled)
     {
      if(n == GUI_EQ_PREFIX + "BtnAll")
        {
         X9ResetBtnState(n);
         m_eq_filter_mode = 0;
         handled = true;
        }
      else if(n == GUI_EQ_PREFIX + "BtnToday")
        {
         X9ResetBtnState(n);
         m_eq_filter_mode = 1;
         handled = true;
        }
      else if(n == GUI_EQ_PREFIX + "BtnHwm")
        {
         X9ResetBtnState(n);
         m_eq_show_hwm = !m_eq_show_hwm;
         handled = true;
        }
     }

   if(!handled)
      return(false);

   //--- unified repaint after any consumed click
   RenderDashboard();
   if(InpShowProfitPanel) RenderProfitAnalyserPanel();
   if(InpShowEquityPanel) RenderEquityCurvePanel();
   ChartRedraw(0);
   return(true);
  }
//+------------------------------------------------------------------+
