//+------------------------------------------------------------------+
//|                                              StrategyPanel.mq4   |
//| 模块化分区版：后续可把每个"===== 模块 ====="剪切到同名 .mqh      |
#property strict
//==================== 输入参数 ====================
input int    g_基准字号 = 9;           // 基准字号（所有尺寸以它为基准）
input bool   g_自动DPI  = true;        // 自动 DPI 缩放
input double g_默认手数 = 0.01;        // 新建策略默认手数
input int    g_魔数基数 = 20250101;    // 策略魔数基数（每策略 +索引）
input int    g_可见行数 = 10;          // 面板可见策略行数
//==================== 常量与枚举 ====================
#define PFX          "SP_"
#define MAX_STRATEGY 32
#define FILE_PATH    "StrategyPanel.csv"
#define COL_COUNT    9
enum ENUM_FACTOR { F_MA_CROSS, F_RSI_LEVEL, F_BREAKOUT, F_MACD };
enum ENUM_DIR    { D_LONG, D_SHORT, D_BOTH };
enum ENUM_EXIT   { E_SL, E_TP_SL, E_TRAIL, E_TIME, E_REVERSE };
//==================== 策略结构体 ====================
struct Strategy
{
   string   名称;
   string   品种;
   int      周期;       // ENUM_TIMEFRAMES
   int      因子;       // ENUM_FACTOR
   double   参数1;
   double   参数2;
   int      方向;       // ENUM_DIR
   double   手数;
   int      魔数;
   int      平仓;       // ENUM_EXIT
   double   止损点;
   double   止盈点;
   double   移动点;
   int      时间分钟;
   bool     启用;
   datetime 最后开仓;
   int      持仓数;
   double   浮盈;
};
//==================== 全局变量 ====================
Strategy g_策略[MAX_STRATEGY];
int      g_策略数 = 0;
double   g_DPI倍率 = 1.0;
int      g_字号 = 9;
int      g_标题高, g_表头高, g_行高, g_按钮高, g_列间距;
int      g_列宽[COL_COUNT];
int      g_列总宽, g_面板宽, g_面板高;
int      g_面板X = 30, g_面板Y = 30;
int      g_滚动位置 = 0;
int      g_最大滚动 = 0;
bool g_拖标题 = false;
int  g_拖动起点X, g_拖动起点Y, g_面板X0, g_面板Y0;
bool g_上次左键 = false;
int  g_鼠标X, g_鼠标Y;
double g_trailHi[MAX_STRATEGY];
double g_trailLo[MAX_STRATEGY];
string g_对象背景, g_对象标题, g_对象标题文字, g_对象表头, g_对象上箭, g_对象下箭;
string g_表头名[COL_COUNT];
string g_行名[MAX_STRATEGY][COL_COUNT];
string g_启用按钮名[MAX_STRATEGY];
string g_全部对象名[];
int    g_全部对象数 = 0;
bool   g_行已创建 = false;
//==================== 工具：名称映射 ====================
string 因子名(int f)
{
   if(f==F_MA_CROSS)  return "MA交叉";
   if(f==F_RSI_LEVEL) return "RSI水平";
   if(f==F_BREAKOUT)  return "突破";
   if(f==F_MACD)      return "MACD零轴";
   return "未知";
}
string 方向名(int d)
{
   if(d==D_LONG)  return "只多";
   if(d==D_SHORT) return "只空";
   return "多空";
}
string 平仓名(int e)
{
   if(e==E_SL)      return "固定止损";
   if(e==E_TP_SL)   return "止盈止损";
   if(e==E_TRAIL)   return "移动止损";
   if(e==E_TIME)    return "时间平仓";
   if(e==E_REVERSE) return "反向平仓";
   return "未知";
}
void 加入对象名(string name)
{
   ArrayResize(g_全部对象名, g_全部对象数+1);
   g_全部对象名[g_全部对象数] = name;
   g_全部对象数++;
}
//==================== 基础绘制 ====================
void 矩形(string name, int x1, int y1, int x2, int y2, color bg, color bd)
{
   if(ObjectFind(0, name) < 0)
   {
      ObjectCreate(0, name, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
   }
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x1);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y1);
   ObjectSetInteger(0, name, OBJPROP_XSIZE,     x2-x1);
   ObjectSetInteger(0, name, OBJPROP_YSIZE,     y2-y1);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR,   bg);
   ObjectSetInteger(0, name, OBJPROP_BORDER_COLOR, bd);
}
void 按钮(string name, int x, int y, int w, int h, string txt, int fs, color bg, color fg)
{
   if(ObjectFind(0, name) < 0)
   {
      ObjectCreate(0, name, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
   }
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_XSIZE, w);
   ObjectSetInteger(0, name, OBJPROP_YSIZE, h);
   ObjectSetString (0, name, OBJPROP_TEXT, txt);
   ObjectSetInteger(0, name, OBJPROP_BGCOLOR, bg);
   ObjectSetInteger(0, name, OBJPROP_COLOR,   fg);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, fs);
}
//
void 标签(string name, int x, int y, string txt, int fs, color clr)
{
   if(ObjectFind(0, name) < 0)
   {
      ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, name, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
      ObjectSetString (0, name, OBJPROP_FONT,       "Arial");
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN,     true);
   }
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetString (0, name, OBJPROP_TEXT, txt);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, fs);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
}
//==================== 缩放（基准字号 × DPI）====================
double 取DPI倍率()
{
   if(!g_自动DPI) return 1.0;
   double r = (double)TerminalInfoInteger(TERMINAL_SCREEN_DPI) / 96.0;
   if(r < 1.0) r = 1.0;
   if(r > 3.0) r = 3.0;
   return r;
}
//
int 缩放(double 倍数)
{
   return (int)MathRound(倍数 * g_DPI倍率 * g_基准字号);
}
//
void 应用尺寸()
{
   g_字号 = 缩放(1);
   if(g_字号 < 6)  g_字号 = 6;
   if(g_字号 > 24) g_字号 = 24;
   g_标题高 = 缩放(3.2);
   g_表头高 = 缩放(3.0);
   g_行高   = 缩放(2.8);
   g_按钮高 = 缩放(2.0);
   g_列间距 = 缩放(0.8);
   g_列宽[0] = 缩放(4.5);   // 启用
   g_列宽[1] = 缩放(12.0);  // 名称
   g_列宽[2] = 缩放(8.5);   // 品种
   g_列宽[3] = 缩放(10.0);  // 因子
   g_列宽[4] = 缩放(6.0);   // 方向
   g_列宽[5] = 缩放(5.5);   // 手数
   g_列宽[6] = 缩放(9.0);   // 平仓
   g_列宽[7] = 缩放(5.0);   // 持仓
   g_列宽[8] = 缩放(9.0);   // 浮盈
   g_列总宽 = 0;
   for(int i = 0; i < COL_COUNT; i++)
      g_列总宽 += g_列宽[i] + g_列间距;
   g_面板宽 = g_列总宽 + 缩放(2);
   g_面板高 = g_标题高 + g_表头高 + g_可见行数 * g_行高 + 缩放(1);
}
void 初始化缩放()
{
   g_DPI倍率 = 取DPI倍率();
   应用尺寸();
}
//==================== 因子信号 ====================
int 因子信号(Strategy &st)
{
   if(!SymbolSelect(st.品种, true)) return 0;
   if(st.因子 == F_MA_CROSS)
   {
      int p = (int)st.参数1;
      double ma1 = iMA(st.品种, st.周期, p, 0, MODE_SMA, PRICE_CLOSE, 1);
      double ma2 = iMA(st.品种, st.周期, p, 0, MODE_SMA, PRICE_CLOSE, 2);
      double c1  = iClose(st.品种, st.周期, 1);
      double c2  = iClose(st.品种, st.周期, 2);
      if(c2 < ma2 && c1 > ma1) return 1;
      if(c2 > ma2 && c1 < ma1) return -1;
   }
   else if(st.因子 == F_RSI_LEVEL)
   {
      int p = (int)st.参数1;
      double r = iRSI(st.品种, st.周期, p, PRICE_CLOSE, 1);
      if(r < st.参数2)         return 1;
      if(r > 100.0 - st.参数2) return -1;
   }
   else if(st.因子 == F_BREAKOUT)
   {
      int n = (int)st.参数1;
      int ih = iHighest(st.品种, st.周期, MODE_HIGH, n, 2);
      int il = iLowest (st.品种, st.周期, MODE_LOW,  n, 2);
      double hi = iHigh(st.品种, st.周期, ih);
      double lo = iLow (st.品种, st.周期, il);
      double c  = iClose(st.品种, st.周期, 1);
      if(c > hi) return 1;
      if(c < lo) return -1;
   }
   else if(st.因子 == F_MACD)
   {
      double m1 = iMACD(st.品种, st.周期, 12, 26, 9, PRICE_CLOSE, MODE_MAIN, 1);
      double m2 = iMACD(st.品种, st.周期, 12, 26, 9, PRICE_CLOSE, MODE_MAIN, 2);
      if(m2 < 0 && m1 > 0) return 1;
      if(m2 > 0 && m1 < 0) return -1;
   }
   return 0;
}
//==================== 订单追踪 ====================
int 找订单(int magic)
{
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES)) continue;
      if(OrderMagicNumber() != magic) continue;
      if(OrderType() != OP_BUY && OrderType() != OP_SELL) continue;
      return OrderTicket();
   }
   return -1;
}
//==================== 开平仓 ====================
bool 开仓(int idx, int 信号)
{
   Strategy st = g_策略[idx];
   if(!SymbolSelect(st.品种, true)) return false;
   int    dir   = 信号 > 0 ? OP_BUY : OP_SELL;
   double price = dir == OP_BUY ? Ask : Bid;
   double sl = 0, tp = 0;
   if(st.止损点 > 0)
      sl = dir == OP_BUY ? price - st.止损点 * _Point : price + st.止损点 * _Point;
   if(st.止盈点 > 0 && st.平仓 == E_TP_SL)
      tp = dir == OP_BUY ? price + st.止盈点 * _Point : price - st.止盈点 * _Point;
   string cmt = st.名称 + "|" + 因子名(st.因子) + "|" + (信号 > 0 ? "L" : "S");
   int ticket = OrderSend(st.品种, dir, st.手数, price, 3, sl, tp, cmt, st.魔数, 0,
                          dir == OP_BUY ? clrBlue : clrRed);
   if(ticket < 0)
   {
      PrintFormat("[开仓失败] %s %s err=%d", st.名称, st.品种, GetLastError());
      return false;
   }
   g_策略[idx].最后开仓 = TimeCurrent();
   g_trailHi[idx] = 0;
   g_trailLo[idx] = 0;
   PrintFormat("[开仓] %s %s %s 原因=%s ticket=%d", st.名称, st.品种,
               dir == OP_BUY ? "多" : "空", cmt, ticket);
   return true;
}
bool 检查平仓(int idx, int ticket, string &reason)
{
   if(!OrderSelect(ticket, SELECT_BY_TICKET)) return false;
   Strategy st = g_策略[idx];
   double open = OrderOpenPrice();
   double cur  = OrderType() == OP_BUY ? Bid : Ask;
   int    dir  = OrderType() == OP_BUY ? 1 : -1;
   double p    = (cur - open) * dir;
   if((st.平仓 == E_SL || st.平仓 == E_TP_SL || st.平仓 == E_TRAIL) && st.止损点 > 0)
      if(p <= -st.止损点 * _Point) { reason = "SL"; return true; }
   if(st.平仓 == E_TP_SL && st.止盈点 > 0)
      if(p >= st.止盈点 * _Point) { reason = "TP"; return true; }
   if(st.平仓 == E_TRAIL && st.移动点 > 0)
   {
      if(dir > 0)
      {
         if(cur > g_trailHi[idx] || g_trailHi[idx] == 0) g_trailHi[idx] = cur;
         if(g_trailHi[idx] - cur > st.移动点 * _Point) { reason = "TRAIL"; return true; }
      }
      else
      {
         if(cur < g_trailLo[idx] || g_trailLo[idx] == 0) g_trailLo[idx] = cur;
         if(cur - g_trailLo[idx] > st.移动点 * _Point) { reason = "TRAIL"; return true; }
      }
   }
   if(st.平仓 == E_TIME && st.时间分钟 > 0)
      if((TimeCurrent() - OrderOpenTime()) > st.时间分钟 * 60) { reason = "TIME"; return true; }
   if(st.平仓 == E_REVERSE)
   {
      int s = 因子信号(st);
      if((dir > 0 && s < 0) || (dir < 0 && s > 0)) { reason = "REV"; return true; }
   }
   return false;
}
bool 执行平仓(int ticket, string reason)
{
   if(!OrderSelect(ticket, SELECT_BY_TICKET)) return false;
   double price = OrderType() == OP_BUY ? Bid : Ask;
   bool ok = OrderClose(ticket, OrderLots(), price, 3, clrYellow);
   if(ok) PrintFormat("[平仓] ticket=%d 原因=%s", ticket, reason);
   return ok;
}
//==================== 策略心跳 ====================
void 策略心跳()
{
   for(int i = 0; i < g_策略数; i++)
   {
      if(!g_策略[i].启用) { g_策略[i].持仓数 = 0; g_策略[i].浮盈 = 0; continue; }
      int ticket = 找订单(g_策略[i].魔数);
      if(ticket > 0)
      {
         g_策略[i].持仓数 = 1;
         if(OrderSelect(ticket, SELECT_BY_TICKET))
            g_策略[i].浮盈 = OrderProfit() + OrderSwap() + OrderCommission();
         string reason = "";
         if(检查平仓(i, ticket, reason))
         {
            执行平仓(ticket, reason);
            g_策略[i].持仓数 = 0;
            g_策略[i].浮盈   = 0;
         }
         continue;
      }
      g_策略[i].持仓数 = 0;
      g_策略[i].浮盈   = 0;
      int sig = 因子信号(g_策略[i]);
      if(sig == 0) continue;
      if(g_策略[i].方向 == D_LONG  && sig < 0) continue;
      if(g_策略[i].方向 == D_SHORT && sig > 0) continue;
      if(g_策略[i].最后开仓 > 0 &&
         iBarShift(g_策略[i].品种, g_策略[i].周期, g_策略[i].最后开仓) == 0) continue;
      开仓(i, sig);
   }
}
//==================== 持久化 ====================
string 策略转行(Strategy &st)
{
   return StringFormat("%s|%s|%d|%d|%.2f|%.2f|%d|%.2f|%d|%d|%.1f|%.1f|%.1f|%d|%d|%d",
      st.名称, st.品种, st.周期, st.因子, st.参数1, st.参数2,
      st.方向, st.手数, st.魔数, st.平仓,
      st.止损点, st.止盈点, st.移动点, st.时间分钟,
      (int)st.启用, (int)st.最后开仓);
}
bool 行转策略(string line, Strategy &st)
{
   string f[];
   if(StringSplit(line, '|', f) < 16) return false;
   st.名称     = f[0];
   st.品种     = f[1];
   st.周期     = (int)StringToInteger(f[2]);
   st.因子     = (int)StringToInteger(f[3]);
   st.参数1    = StringToDouble(f[4]);
   st.参数2    = StringToDouble(f[5]);
   st.方向     = (int)StringToInteger(f[6]);
   st.手数     = StringToDouble(f[7]);
   st.魔数     = (int)StringToInteger(f[8]);
   st.平仓     = (int)StringToInteger(f[9]);
   st.止损点   = StringToDouble(f[10]);
   st.止盈点   = StringToDouble(f[11]);
   st.移动点   = StringToDouble(f[12]);
   st.时间分钟 = (int)StringToInteger(f[13]);
   st.启用     = (StringToInteger(f[14]) != 0);
   st.最后开仓 = (datetime)StringToInteger(f[15]);
   st.持仓数   = 0;
   st.浮盈     = 0;
   return true;
}
bool 保存策略()
{
   int h = FileOpen(FILE_PATH, FILE_WRITE | FILE_TXT | FILE_ANSI);
   if(h == INVALID_HANDLE) { PrintFormat("保存失败 err=%d", GetLastError()); return false; }
   for(int i = 0; i < g_策略数; i++)
      FileWrite(h, 策略转行(g_策略[i]));
   FileClose(h);
   return true;
}
bool 读取策略()
{
   g_策略数 = 0;
   if(!FileIsExist(FILE_PATH)) return false;
   int h = FileOpen(FILE_PATH, FILE_READ | FILE_TXT | FILE_ANSI);
   if(h == INVALID_HANDLE) return false;
   while(!FileIsEnding(h) && g_策略数 < MAX_STRATEGY)
   {
      string line = FileReadString(h);
      if(StringLen(line) < 10) continue;
      Strategy st;
      if(行转策略(line, st)) g_策略[g_策略数++] = st;
   }
   FileClose(h);
   return (g_策略数 > 0);
}
void 建默认策略()
{
   g_策略数 = 0;
   Strategy a;
   a.名称 = "MA交叉_黄金"; a.品种 = "XAUUSD"; a.周期 = PERIOD_H1;
   a.因子 = F_MA_CROSS; a.参数1 = 20; a.参数2 = 0;
   a.方向 = D_BOTH; a.手数 = g_默认手数;
   a.魔数 = g_魔数基数; a.平仓 = E_TP_SL;
   a.止损点 = 300; a.止盈点 = 600; a.移动点 = 0; a.时间分钟 = 0;
   a.启用 = true; a.最后开仓 = 0; a.持仓数 = 0; a.浮盈 = 0;
   g_策略[g_策略数++] = a;
   Strategy b;
   b.名称 = "RSI_欧元"; b.品种 = "EURUSD"; b.周期 = PERIOD_H1;
   b.因子 = F_RSI_LEVEL; b.参数1 = 14; b.参数2 = 30;
   b.方向 = D_BOTH; b.手数 = g_默认手数;
   b.魔数 = g_魔数基数 + 1; b.平仓 = E_REVERSE;
   b.止损点 = 200; b.止盈点 = 0; b.移动点 = 0; b.时间分钟 = 0;
   b.启用 = true; b.最后开仓 = 0; b.持仓数 = 0; b.浮盈 = 0;
   g_策略[g_策略数++] = b;
   保存策略();
}
//==================== 面板绘制 ====================
void 建对象名()
{
   g_全部对象数 = 0;
   ArrayResize(g_全部对象名, 0);
   g_对象背景     = PFX + "bg";
   g_对象标题     = PFX + "title";
   g_对象标题文字 = PFX + "titleTxt";
   g_对象表头     = PFX + "hd";
   g_对象上箭     = PFX + "up";
   g_对象下箭     = PFX + "dn";
   加入对象名(g_对象背景);
   加入对象名(g_对象标题);
   加入对象名(g_对象标题文字);
   加入对象名(g_对象表头);
   加入对象名(g_对象上箭);
   加入对象名(g_对象下箭);
   for(int c = 0; c < COL_COUNT; c++)
   {
      g_表头名[c] = PFX + "H" + IntegerToString(c);
      加入对象名(g_表头名[c]);
   }
   for(int r = 0; r < g_可见行数; r++)
   {
      g_启用按钮名[r] = PFX + "SW" + IntegerToString(r);
      加入对象名(g_启用按钮名[r]);
      for(int c = 1; c < COL_COUNT; c++)
      {
         g_行名[r][c] = PFX + "R" + IntegerToString(r) + "C" + IntegerToString(c);
         加入对象名(g_行名[r][c]);
      }
   }
}
void 绘制骨架()
{
   矩形(g_对象背景, g_面板X, g_面板Y, g_面板X + g_面板宽, g_面板Y + g_面板高, C'25,28,35', clrGray);
   矩形(g_对象标题, g_面板X, g_面板Y, g_面板X + g_面板宽, g_面板Y + g_标题高, C'40,44,55', clrGray);
   标签(g_对象标题文字, g_面板X + 缩放(0.8), g_面板Y + 缩放(0.6),
        "策略面板 - 拖动标题栏移动", g_字号, clrWhite);
   // 上下箭头放在标题栏右侧
   int bw = 缩放(2.0);
   按钮(g_对象上箭, g_面板X + g_面板宽 - bw*2 - 缩放(0.6), g_面板Y + 缩放(0.3),
        bw, g_标题高 - 缩放(0.6), "▲", g_字号, C'60,60,75', clrWhite);
   按钮(g_对象下箭, g_面板X + g_面板宽 - bw - 缩放(0.3),     g_面板Y + 缩放(0.3),
        bw, g_标题高 - 缩放(0.6), "▼", g_字号, C'60,60,75', clrWhite);
   int hy = g_面板Y + g_标题高;
   矩形(g_对象表头, g_面板X, hy, g_面板X + g_列总宽, hy + g_表头高, C'50,55,68', clrGray);
   string 表头文字[COL_COUNT] = {"启用","策略名称","品种","因子","方向","手数","平仓","持仓","浮盈"};
   int x = g_面板X + 缩放(0.6);
   for(int c = 0; c < COL_COUNT; c++)
   {
      标签(g_表头名[c], x, hy + 缩放(0.7), 表头文字[c], g_字号, clrGold);
      x += g_列宽[c] + g_列间距;
   }
}
void 刷新行()
{
   if(!g_行已创建)
   {
      for(int r = 0; r < g_可见行数; r++)
         for(int c = 1; c < COL_COUNT; c++)
            标签(g_行名[r][c], 0, 0, "", g_字号, clrWhite);
      g_行已创建 = true;
   }
   int 显示数 = MathMin(g_可见行数, g_策略数 - g_滚动位置);
   if(显示数 < 0) 显示数 = 0;
   for(int r = 0; r < g_可见行数; r++)
   {
      int idx = g_滚动位置 + r;
      int y   = g_面板Y + g_标题高 + g_表头高 + r * g_行高;
      if(r < 显示数 && idx < g_策略数)
      {
         Strategy st = g_策略[idx];
         int x = g_面板X + 缩放(0.6);
         按钮(g_启用按钮名[r], x, y + 缩放(0.3), g_列宽[0], g_行高 - 缩放(0.6),
              st.启用 ? "ON" : "OFF", g_字号,
              st.启用 ? C'30,120,60' : C'90,40,40', clrWhite);
         x += g_列宽[0] + g_列间距;
         标签(g_行名[r][1], x, y + 缩放(0.5), st.名称, g_字号, clrWhite);
         x += g_列宽[1] + g_列间距;
         标签(g_行名[r][2], x, y + 缩放(0.5), st.品种, g_字号, clrSilver);
         x += g_列宽[2] + g_列间距;
         标签(g_行名[r][3], x, y + 缩放(0.5), 因子名(st.因子), g_字号, clrSilver);
         x += g_列宽[3] + g_列间距;
         标签(g_行名[r][4], x, y + 缩放(0.5), 方向名(st.方向), g_字号, clrSilver);
         x += g_列宽[4] + g_列间距;
         标签(g_行名[r][5], x, y + 缩放(0.5), DoubleToString(st.手数, 2), g_字号, clrSilver);
         x += g_列宽[5] + g_列间距;
         标签(g_行名[r][6], x, y + 缩放(0.5), 平仓名(st.平仓), g_字号, clrSilver);
         x += g_列宽[6] + g_列间距;
         标签(g_行名[r][7], x, y + 缩放(0.5), IntegerToString(st.持仓数), g_字号,
              st.持仓数 > 0 ? clrLime : clrGray);
         x += g_列宽[7] + g_列间距;
         标签(g_行名[r][8], x, y + 缩放(0.5), DoubleToString(st.浮盈, 2), g_字号,
              st.浮盈 >= 0 ? clrLime : clrTomato);
      }
      else
      {
         ObjectSetString(0, g_启用按钮名[r], OBJPROP_TEXT, "");
         for(int c = 1; c < COL_COUNT; c++)
            ObjectSetString(0, g_行名[r][c], OBJPROP_TEXT, "");
      }
   }
}
void 移动面板(int nx, int ny)
{
   int dx = nx - g_面板X;
   int dy = ny - g_面板Y;
   if(dx == 0 && dy == 0) return;
   for(int i = 0; i < g_全部对象数; i++)
   {
      string nm = g_全部对象名[i];
      if(ObjectFind(0, nm) < 0) continue;
      long cx = ObjectGetInteger(0, nm, OBJPROP_XDISTANCE);
      long cy = ObjectGetInteger(0, nm, OBJPROP_YDISTANCE);
      ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, cx + dx);
      ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, cy + dy);
   }
   g_面板X = nx;
   g_面板Y = ny;
   ChartRedraw();
}
void 重建面板()
{
   ObjectsDeleteAll(0, PFX, -1, -1);
   初始化缩放();
   g_行已创建 = false;
   建对象名();
   绘制骨架();
   刷新行();
   ChartRedraw();
}
//==================== 事件处理 ====================
void OnChartEvent(const int id, const long &lp, const double &dp, const string &sp)
{
   if(id == CHARTEVENT_MOUSE_MOVE)
   {
      g_鼠标X = (int)lp;
      g_鼠标Y = (int)dp;
      bool 左键 = ((int)StringToInteger(sp) & 1) != 0;
      if(!左键)
      {
         if(g_拖标题) ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
         g_拖标题 = false;
         g_上次左键 = false;
         return;
      }
      if(g_拖标题)
      {
         移动面板(g_面板X0 + (g_鼠标X - g_拖动起点X),
                  g_面板Y0 + (g_鼠标Y - g_拖动起点Y));
         g_上次左键 = true;
         return;
      }
      if(!g_上次左键 && 左键)
      {
         if(g_鼠标X >= g_面板X && g_鼠标X <= g_面板X + g_面板宽 &&
            g_鼠标Y >= g_面板Y && g_鼠标Y <= g_面板Y + g_标题高)
         {
            g_拖标题 = true;
            ChartSetInteger(0, CHART_MOUSE_SCROLL, false);
            g_拖动起点X = g_鼠标X;
            g_拖动起点Y = g_鼠标Y;
            g_面板X0 = g_面板X;
            g_面板Y0 = g_面板Y;
            g_上次左键 = true;
            return;
         }
      }
      g_上次左键 = 左键;
      return;
   }
   if(id == CHARTEVENT_OBJECT_CLICK)
   {
      // 启用按钮：SP_SW<r>
      string swPfx = PFX + "SW";
      if(StringFind(sp, swPfx) == 0)
      {
         int r = (int)StringToInteger(StringSubstr(sp, StringLen(swPfx)));
         int idx = g_滚动位置 + r;
         if(idx >= 0 && idx < g_策略数)
         {
            g_策略[idx].启用 = !g_策略[idx].启用;
            保存策略();
            刷新行();
         }
         ObjectSetInteger(0, sp, OBJPROP_STATE, false);
         return;
      }
      if(sp == g_对象上箭)
      {
         if(g_滚动位置 > 0) { g_滚动位置--; 刷新行(); }
         ObjectSetInteger(0, sp, OBJPROP_STATE, false);
         return;
      }
      if(sp == g_对象下箭)
      {
         if(g_滚动位置 < g_最大滚动) { g_滚动位置++; 刷新行(); }
         ObjectSetInteger(0, sp, OBJPROP_STATE, false);
         return;
      }
   }
}
//==================== 生命周期 ====================
int OnInit()
{
   初始化缩放();
   if(!读取策略()) 建默认策略();
   // 品种预选 + 魔数校验
   for(int i = 0; i < g_策略数; i++)
   {
      SymbolSelect(g_策略[i].品种, true);
      if(g_策略[i].魔数 == 0) g_策略[i].魔数 = g_魔数基数 + i;
   }
   g_最大滚动 = MathMax(0, g_策略数 - g_可见行数);
   建对象名();
   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);
   绘制骨架();
   刷新行();
   EventSetTimer(1);
   PrintFormat("[初始化] 载入 %d 条策略", g_策略数);
   return INIT_SUCCEEDED;
}
void OnDeinit(const int reason)
{
   保存策略();
   EventKillTimer();
   ChartSetInteger(0, CHART_MOUSE_SCROLL, true);
   ObjectsDeleteAll(0, PFX, -1, -1);
}
void OnTimer()
{
   策略心跳();
   刷新行();
}
void OnTrade()
{
   刷新行();
}