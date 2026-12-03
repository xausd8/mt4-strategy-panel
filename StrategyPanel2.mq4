//+------------------------------------------------------------------+
//|                                              StrategyPanel.mq4   |
//| 全变量 ddgl_ 前缀 + 全行注释 + 主面板 + 可拖动配置子面板          |
#property strict                                                       // 开启严格模式
//==================== 输入参数 ====================
input int    ddgl_基准字号 = 9;                                       // 基准字号
input bool   ddgl_自动DPI  = true;                                    // 是否自动 DPI 缩放
input double ddgl_默认手数 = 0.01;                                    // 默认手数
input int    ddgl_魔数基数 = 20250101;                                // 魔数基数
input int    ddgl_可见行数 = 10;                                      // 可见行数
//==================== 常量与枚举 ====================
#define PFX          "SP_"                                            // 主面板对象前缀
#define CFG_PFX      "SPC_"                                           // 配置面板对象前缀
#define MAX_STRATEGY 32                                               // 最大策略数
#define FILE_PATH    "StrategyPanel.csv"                              // 持久化文件路径
#define COL_COUNT    10                                               // 主面板列数
enum ENUM_FACTOR { F_MA_CROSS, F_RSI_LEVEL, F_BREAKOUT, F_MACD };     // 因子类型
enum ENUM_DIR    { D_LONG, D_SHORT, D_BOTH };                         // 方向
enum ENUM_EXIT   { E_SL, E_TP_SL, E_TRAIL, E_TIME, E_REVERSE };       // 平仓类型
//==================== 策略结构体 ====================
struct Strategy                                                       // 策略结构体
  {
   string            ddgl_名称;                                                // 名称
   string            ddgl_品种;                                                // 品种
   int               ddgl_周期;                                                // 周期
   int               ddgl_因子;                                                // 因子类型
   double            ddgl_参数1;                                               // 因子参数1
   double            ddgl_参数2;                                               // 因子参数2
   int               ddgl_方向;                                                // 方向
   double            ddgl_手数;                                                // 手数
   int               ddgl_魔数;                                                // 唯一魔数
   int               ddgl_平仓;                                                // 平仓类型
   double            ddgl_止损点;                                              // 止损点数
   double            ddgl_止盈点;                                              // 止盈点数
   double            ddgl_移动点;                                              // 移动止损点数
   int               ddgl_时间分钟;                                            // 时间平仓分钟数
   bool              ddgl_启用;                                                // 是否启用
   datetime          ddgl_最后开仓;                                            // 最近开仓时间
   int               ddgl_持仓数;                                              // 当前持仓数
   double            ddgl_浮盈;                                                // 当前浮盈
  };
//==================== 全局变量 ====================
Strategy ddgl_策略[MAX_STRATEGY];                                     // 策略数组
int      ddgl_策略数 = 0;                                             // 策略数量
double   ddgl_DPI倍率 = 1.0;                                          // 当前 DPI 倍率
int      ddgl_字号 = 9;                                               // 当前字号
int      ddgl_标题高, ddgl_表头高, ddgl_行高, ddgl_按钮高, ddgl_列间距; // 各类尺寸
int      ddgl_列宽[COL_COUNT];                                        // 每列宽度
int      ddgl_列总宽, ddgl_面板宽, ddgl_面板高;                       // 面板尺寸
int      ddgl_面板X = 30, ddgl_面板Y = 30;                            // 主面板坐标
int      ddgl_滚动位置 = 0;                                           // 当前滚动起始行
int      ddgl_最大滚动 = 0;                                           // 最大可滚动范围
bool ddgl_拖标题 = false;                                             // 主面板是否在拖标题
int  ddgl_拖动起点X, ddgl_拖动起点Y, ddgl_面板X0, ddgl_面板Y0;         // 主面板拖拽状态
bool ddgl_上次左键 = false;                                           // 上一帧左键状态
int  ddgl_鼠标X, ddgl_鼠标Y;                                          // 当前鼠标坐标
double ddgl_trailHi[MAX_STRATEGY];                                    // 移动止损记录高价
double ddgl_trailLo[MAX_STRATEGY];                                    // 移动止损记录低价
string ddgl_对象背景, ddgl_对象标题, ddgl_对象标题文字, ddgl_对象表头, ddgl_对象上箭, ddgl_对象下箭; // 静态对象名
string ddgl_表头名[COL_COUNT];                                        // 表头标签名
string ddgl_启用按钮名[MAX_STRATEGY];                                 // 启用按钮名
string ddgl_编辑按钮名[MAX_STRATEGY];                                 // 编辑按钮名
string ddgl_行标签[MAX_STRATEGY][8];                                  // 行标签名
string ddgl_全部对象名[];                                             // 全部对象清单
int    ddgl_全部对象数 = 0;                                           // 对象清单长度
bool   ddgl_行已创建 = false;                                         // 行标签已创建标志
// ---- 配置面板状态 ----
bool     ddgl_cfg打开  = false;                                       // 配置面板是否打开
int      ddgl_cfg索引  = -1;                                          // 当前编辑的策略索引
Strategy ddgl_cfg副本;                                                // 当前编辑的策略副本
int      ddgl_cfgX = 0, ddgl_cfgY = 0, ddgl_cfg宽 = 0, ddgl_cfg高 = 0; // 配置面板坐标与尺寸
// 配置面板拖拽状态
bool ddgl_cfg拖标题 = false;                                          // 配置面板是否在拖标题
int  ddgl_cfg拖动起点X, ddgl_cfg拖动起点Y, ddgl_cfg面板X0, ddgl_cfg面板Y0; // 配置面板拖拽状态
//==================== 名称映射 ====================
// 因子枚举 → 字符串
string 因子名(int ddgl_f)
  {
   if(ddgl_f == F_MA_CROSS)
      return "MA交叉";                           // MA 交叉
   if(ddgl_f == F_RSI_LEVEL)
      return "RSI水平";                          // RSI 水平
   if(ddgl_f == F_BREAKOUT)
      return "突破";                             // 突破
   if(ddgl_f == F_MACD)
      return "MACD零轴";                         // MACD 零轴
   return "未知";                                                     // 兜底
  }
// 方向枚举 → 字符串
string 方向名(int ddgl_d)
  {
   if(ddgl_d == D_LONG)
      return "只多";                                 // 只多
   if(ddgl_d == D_SHORT)
      return "只空";                                 // 只空
   return "多空";                                                     // 双向
  }
// 平仓枚举 → 字符串
string 平仓名(int ddgl_e)
  {
   if(ddgl_e == E_SL)
      return "固定止损";                           // 固定止损
   if(ddgl_e == E_TP_SL)
      return "止盈止损";                           // 止盈止损
   if(ddgl_e == E_TRAIL)
      return "移动止损";                           // 移动止损
   if(ddgl_e == E_TIME)
      return "时间平仓";                           // 时间平仓
   if(ddgl_e == E_REVERSE)
      return "反向平仓";                           // 反向平仓
   return "未知";                                                     // 兜底
  }
// 周期枚举 → 字符串
string 周期名(int ddgl_tf)
  {
   switch(ddgl_tf)                                                    // 遍历周期
     {
      case PERIOD_M1:
         return "M1";                                   // M1
      case PERIOD_M5:
         return "M5";                                   // M5
      case PERIOD_M15:
         return "M15";                                  // M15
      case PERIOD_M30:
         return "M30";                                  // M30
      case PERIOD_H1:
         return "H1";                                   // H1
      case PERIOD_H4:
         return "H4";                                   // H4
      case PERIOD_D1:
         return "D1";                                   // D1
      case PERIOD_W1:
         return "W1";                                   // W1
      case PERIOD_MN1:
         return "MN1";                                  // MN1
     }
   return "H1";                                                       // 兜底
  }
int ddgl_周期列表[] = {PERIOD_M1, PERIOD_M5, PERIOD_M15, PERIOD_M30,
                           PERIOD_H1, PERIOD_H4, PERIOD_D1, PERIOD_W1, PERIOD_MN1
                          }; // 周期循环表
// 取下一个周期
int 下个周期(int ddgl_cur)
  {
   for(int ddgl_i = 0; ddgl_i < 9; ddgl_i++)                          // 遍历周期表
      if(ddgl_周期列表[ddgl_i] == ddgl_cur)
         return ddgl_周期列表[(ddgl_i + 1) % 9]; // 返回下一个
   return PERIOD_H1;                                                  // 兜底 H1
  }
// 取下一个因子
int 下个因子(int ddgl_cur) { return (ddgl_cur + 1) % 4; }             // 因子循环
// 取下一个方向
int 下个方向(int ddgl_cur) { return (ddgl_cur + 1) % 3; }             // 方向循环
// 取下一个平仓类型
int 下个平仓(int ddgl_cur) { return (ddgl_cur + 1) % 5; }             // 平仓循环
// 加入对象名清单
void 加入对象名(string ddgl_name)
  {
   ArrayResize(ddgl_全部对象名, ddgl_全部对象数 + 1);                 // 扩容
   ddgl_全部对象名[ddgl_全部对象数] = ddgl_name;                      // 写入
   ddgl_全部对象数++;                                                 // 计数自增
  }
//==================== 基础绘制 ====================
// 绘制矩形标签
void 矩形(string ddgl_name, int ddgl_x1, int ddgl_y1, int ddgl_x2, int ddgl_y2, color ddgl_bg, color ddgl_bd)
  {
   if(ObjectFind(0, ddgl_name) < 0)                                   // 未创建
     {
      ObjectCreate(0, ddgl_name, OBJ_RECTANGLE_LABEL, 0, 0, 0);       // 创建
      ObjectSetInteger(0, ddgl_name, OBJPROP_CORNER,     CORNER_LEFT_UPPER); // 左上角
      ObjectSetInteger(0, ddgl_name, OBJPROP_SELECTABLE, false);      // 禁选
      ObjectSetInteger(0, ddgl_name, OBJPROP_HIDDEN,     true);       // 隐藏
     }
   ObjectSetInteger(0, ddgl_name, OBJPROP_XDISTANCE,    ddgl_x1);     // X
   ObjectSetInteger(0, ddgl_name, OBJPROP_YDISTANCE,    ddgl_y1);     // Y
   ObjectSetInteger(0, ddgl_name, OBJPROP_XSIZE,        ddgl_x2 - ddgl_x1); // 宽
   ObjectSetInteger(0, ddgl_name, OBJPROP_YSIZE,        ddgl_y2 - ddgl_y1); // 高
   ObjectSetInteger(0, ddgl_name, OBJPROP_BGCOLOR,      ddgl_bg);     // 背景
   ObjectSetInteger(0, ddgl_name, OBJPROP_BORDER_COLOR, ddgl_bd);     // 边框
  }
// 绘制按钮
void 按钮(string ddgl_name, int ddgl_x, int ddgl_y, int ddgl_w, int ddgl_h, string ddgl_txt, int ddgl_fs, color ddgl_bg, color ddgl_fg)
  {
   if(ObjectFind(0, ddgl_name) < 0)                                   // 未创建
     {
      ObjectCreate(0, ddgl_name, OBJ_BUTTON, 0, 0, 0);                // 创建
      ObjectSetInteger(0, ddgl_name, OBJPROP_CORNER,     CORNER_LEFT_UPPER); // 左上角
      ObjectSetInteger(0, ddgl_name, OBJPROP_SELECTABLE, false);      // 禁选
      ObjectSetInteger(0, ddgl_name, OBJPROP_HIDDEN,     true);       // 隐藏
     }
   ObjectSetInteger(0, ddgl_name, OBJPROP_XDISTANCE, ddgl_x);         // X
   ObjectSetInteger(0, ddgl_name, OBJPROP_YDISTANCE, ddgl_y);         // Y
   ObjectSetInteger(0, ddgl_name, OBJPROP_XSIZE, ddgl_w);             // 宽
   ObjectSetInteger(0, ddgl_name, OBJPROP_YSIZE, ddgl_h);             // 高
   ObjectSetString(0, ddgl_name, OBJPROP_TEXT, ddgl_txt);             // 文字
   ObjectSetInteger(0, ddgl_name, OBJPROP_BGCOLOR, ddgl_bg);          // 背景
   ObjectSetInteger(0, ddgl_name, OBJPROP_COLOR,   ddgl_fg);          // 文字色
   ObjectSetInteger(0, ddgl_name, OBJPROP_FONTSIZE, ddgl_fs);         // 字号
  }
// 绘制标签
void 标签(string ddgl_name, int ddgl_x, int ddgl_y, string ddgl_txt, int ddgl_fs, color ddgl_clr)
  {
   if(ObjectFind(0, ddgl_name) < 0)                                   // 未创建
     {
      ObjectCreate(0, ddgl_name, OBJ_LABEL, 0, 0, 0);                 // 创建
      ObjectSetInteger(0, ddgl_name, OBJPROP_CORNER,     CORNER_LEFT_UPPER); // 左上角
      ObjectSetString(0, ddgl_name, OBJPROP_FONT,       "Arial");     // 字体
      ObjectSetInteger(0, ddgl_name, OBJPROP_SELECTABLE, false);      // 禁选
      ObjectSetInteger(0, ddgl_name, OBJPROP_HIDDEN,     true);       // 隐藏
     }
   ObjectSetInteger(0, ddgl_name, OBJPROP_XDISTANCE, ddgl_x);         // X
   ObjectSetInteger(0, ddgl_name, OBJPROP_YDISTANCE, ddgl_y);         // Y
   ObjectSetString(0, ddgl_name, OBJPROP_TEXT, ddgl_txt);             // 文字
   ObjectSetInteger(0, ddgl_name, OBJPROP_FONTSIZE, ddgl_fs);         // 字号
   ObjectSetInteger(0, ddgl_name, OBJPROP_COLOR, ddgl_clr);           // 颜色
  }
// 绘制编辑框
void 编辑框(string ddgl_name, int ddgl_x, int ddgl_y, int ddgl_w, int ddgl_h, string ddgl_txt)
  {
   if(ObjectFind(0, ddgl_name) < 0)                                   // 未创建
     {
      ObjectCreate(0, ddgl_name, OBJ_EDIT, 0, 0, 0);                  // 创建
      ObjectSetInteger(0, ddgl_name, OBJPROP_CORNER,     CORNER_LEFT_UPPER); // 左上角
      ObjectSetInteger(0, ddgl_name, OBJPROP_HIDDEN,     true);       // 隐藏
      ObjectSetInteger(0, ddgl_name, OBJPROP_ALIGN,      ALIGN_LEFT); // 左对齐
     }
   ObjectSetInteger(0, ddgl_name, OBJPROP_SELECTABLE, true);          // 可选中
   ObjectSetInteger(0, ddgl_name, OBJPROP_XDISTANCE, ddgl_x);         // X
   ObjectSetInteger(0, ddgl_name, OBJPROP_YDISTANCE, ddgl_y);         // Y
   ObjectSetInteger(0, ddgl_name, OBJPROP_XSIZE, ddgl_w);             // 宽
   ObjectSetInteger(0, ddgl_name, OBJPROP_YSIZE, ddgl_h);             // 高
   ObjectSetString(0, ddgl_name, OBJPROP_TEXT, ddgl_txt);             // 文字
   ObjectSetInteger(0, ddgl_name, OBJPROP_BGCOLOR, C'60,65,80');      // 背景
   ObjectSetInteger(0, ddgl_name, OBJPROP_COLOR,   clrWhite);         // 文字色
   ObjectSetInteger(0, ddgl_name, OBJPROP_FONTSIZE, ddgl_字号);       // 字号
  }
// 读取编辑框文字
string 读编辑(string ddgl_name)
  {
   if(ObjectFind(0, ddgl_name) < 0)
      return "";                        // 不存在返回空
   return ObjectGetString(0, ddgl_name, OBJPROP_TEXT, 0);             // 返回文字
  }
//==================== 缩放 ====================
// 获取 DPI 倍率
double 取DPI倍率()
  {
   if(!ddgl_自动DPI)
      return 1.0;                                      // 未开启则 1.0
   double ddgl_倍率 = (double)TerminalInfoInteger(TERMINAL_SCREEN_DPI) / 96.0; // 按 96 换算
   if(ddgl_倍率 < 1.0)
      ddgl_倍率 = 1.0;                               // 下限
   if(ddgl_倍率 > 3.0)
      ddgl_倍率 = 3.0;                               // 上限
   return ddgl_倍率;                                                  // 返回
  }
// 统一缩放
int 缩放(double ddgl_倍数)
  {
   return (int)MathRound(ddgl_倍数 * ddgl_DPI倍率 * ddgl_基准字号);   // 倍数×DPI×基准字号
  }
// 应用尺寸
void 应用尺寸()
  {
   ddgl_字号 = 缩放(1);                                               // 字号
   if(ddgl_字号 < 6)
      ddgl_字号 = 6;                                  // 下限
   if(ddgl_字号 > 24)
      ddgl_字号 = 24;                                 // 上限
   ddgl_标题高 = 缩放(3.2);                                           // 标题高
   ddgl_表头高 = 缩放(3.0);                                           // 表头高
   ddgl_行高   = 缩放(2.8);                                           // 行高
   ddgl_按钮高 = 缩放(2.0);                                           // 按钮高
   ddgl_列间距 = 缩放(0.8);                                           // 列间距
   ddgl_列宽[0] = 缩放(4.0);                                          // 启用
   ddgl_列宽[1] = 缩放(4.0);                                          // 编辑
   ddgl_列宽[2] = 缩放(12.0);                                         // 名称
   ddgl_列宽[3] = 缩放(8.5);                                          // 品种
   ddgl_列宽[4] = 缩放(10.0);                                         // 因子
   ddgl_列宽[5] = 缩放(6.0);                                          // 方向
   ddgl_列宽[6] = 缩放(5.5);                                          // 手数
   ddgl_列宽[7] = 缩放(9.0);                                          // 平仓
   ddgl_列宽[8] = 缩放(5.0);                                          // 持仓
   ddgl_列宽[9] = 缩放(9.0);                                          // 浮盈
   ddgl_列总宽 = 0;                                                   // 清零
   for(int ddgl_i = 0; ddgl_i < COL_COUNT; ddgl_i++)                  // 遍历列
      ddgl_列总宽 += ddgl_列宽[ddgl_i] + ddgl_列间距;                 // 累加
   ddgl_面板宽 = ddgl_列总宽 + 缩放(2);                               // 面板宽
   ddgl_面板高 = ddgl_标题高 + ddgl_表头高 + ddgl_可见行数 * ddgl_行高 + 缩放(1); // 面板高
  }
// 初始化缩放
void 初始化缩放()
  {
   ddgl_DPI倍率 = 取DPI倍率();                                        // 取 DPI
   应用尺寸();                                                        // 应用
  }
//==================== 因子信号 ====================
// 计算因子信号
int 因子信号(Strategy &ddgl_st)
  {
   if(!SymbolSelect(ddgl_st.ddgl_品种, true))
      return 0;               // 品种不可用
   if(ddgl_st.ddgl_因子 == F_MA_CROSS)                                // MA 交叉
     {
      int ddgl_p = (int)ddgl_st.ddgl_参数1;                           // 周期
      double ddgl_ma1 = iMA(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, ddgl_p, 0, MODE_SMA, PRICE_CLOSE, 1); // MA1
      double ddgl_ma2 = iMA(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, ddgl_p, 0, MODE_SMA, PRICE_CLOSE, 2); // MA2
      double ddgl_c1  = iClose(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, 1); // C1
      double ddgl_c2  = iClose(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, 2); // C2
      if(ddgl_c2 < ddgl_ma2 && ddgl_c1 > ddgl_ma1)
         return 1;          // 上穿
      if(ddgl_c2 > ddgl_ma2 && ddgl_c1 < ddgl_ma1)
         return -1;         // 下穿
     }
   else
      if(ddgl_st.ddgl_因子 == F_RSI_LEVEL)                          // RSI 水平
        {
         int ddgl_p = (int)ddgl_st.ddgl_参数1;                           // 周期
         double ddgl_r = iRSI(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, ddgl_p, PRICE_CLOSE, 1); // RSI
         if(ddgl_r < ddgl_st.ddgl_参数2)
            return 1;           // 超卖
         if(ddgl_r > 100.0 - ddgl_st.ddgl_参数2)
            return -1;          // 超买
        }
      else
         if(ddgl_st.ddgl_因子 == F_BREAKOUT)                           // 突破
           {
            int ddgl_n = (int)ddgl_st.ddgl_参数1;                           // N
            int ddgl_ih = iHighest(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, MODE_HIGH, ddgl_n, 2); // 高索引
            int ddgl_il = iLowest(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, MODE_LOW,  ddgl_n, 2);  // 低索引
            double ddgl_hi = iHigh(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, ddgl_ih); // 最高价
            double ddgl_lo = iLow(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, ddgl_il);  // 最低价
            double ddgl_c  = iClose(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, 1); // 收盘价
            if(ddgl_c > ddgl_hi)
               return 1;                                  // 上破
            if(ddgl_c < ddgl_lo)
               return -1;                                 // 下破
           }
         else
            if(ddgl_st.ddgl_因子 == F_MACD)                               // MACD 零轴
              {
               double ddgl_m1 = iMACD(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, 12, 26, 9, PRICE_CLOSE, MODE_MAIN, 1); // M1
               double ddgl_m2 = iMACD(ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, 12, 26, 9, PRICE_CLOSE, MODE_MAIN, 2); // M2
               if(ddgl_m2 < 0 && ddgl_m1 > 0)
                  return 1;                        // 上穿零轴
               if(ddgl_m2 > 0 && ddgl_m1 < 0)
                  return -1;                       // 下穿零轴
              }
   return 0;                                                          // 无信号
  }
//==================== 订单追踪 ====================
// 按魔数找持仓单
int 找订单(int ddgl_magic)
  {
   for(int ddgl_i = OrdersTotal() - 1; ddgl_i >= 0; ddgl_i--)         // 倒序
     {
      if(!OrderSelect(ddgl_i, SELECT_BY_POS, MODE_TRADES))
         continue;  // 选取失败
      if(OrderMagicNumber() != ddgl_magic)
         continue;                  // 魔数不符
      if(OrderType() != OP_BUY && OrderType() != OP_SELL)
         continue;   // 非市价单
      return OrderTicket();                                           // 返回 ticket
     }
   return -1;                                                         // 未找到
  }
//==================== 开平仓 ====================
// 开仓
bool 开仓(int ddgl_idx, int ddgl_信号)
  {
   Strategy ddgl_st = ddgl_策略[ddgl_idx];                            // 取策略
   if(!SymbolSelect(ddgl_st.ddgl_品种, true))
      return false;           // 品种不可用
   int    ddgl_dir   = ddgl_信号 > 0 ? OP_BUY : OP_SELL;              // 方向
   double ddgl_price = ddgl_dir == OP_BUY ? Ask : Bid;                // 成交价
   double ddgl_sl = 0, ddgl_tp = 0;                                   // 止损止盈
   if(ddgl_st.ddgl_止损点 > 0)                                        // 有止损
      ddgl_sl = ddgl_dir == OP_BUY ? ddgl_price - ddgl_st.ddgl_止损点 * _Point : ddgl_price + ddgl_st.ddgl_止损点 * _Point; // 算止损
   if(ddgl_st.ddgl_止盈点 > 0 && ddgl_st.ddgl_平仓 == E_TP_SL)        // 有止盈
      ddgl_tp = ddgl_dir == OP_BUY ? ddgl_price + ddgl_st.ddgl_止盈点 * _Point : ddgl_price - ddgl_st.ddgl_止盈点 * _Point; // 算止盈
   string ddgl_cmt = ddgl_st.ddgl_名称 + "|" + 因子名(ddgl_st.ddgl_因子) + "|" + (ddgl_信号 > 0 ? "L" : "S"); // 原因备注
   int ddgl_ticket = OrderSend(ddgl_st.ddgl_品种, ddgl_dir, ddgl_st.ddgl_手数, ddgl_price, 3,
                               ddgl_sl, ddgl_tp, ddgl_cmt, ddgl_st.ddgl_魔数, 0,
                               ddgl_dir == OP_BUY ? clrBlue : clrRed); // 下单
   if(ddgl_ticket < 0)                                                // 失败
     {
      PrintFormat("[开仓失败] %s %s err=%d", ddgl_st.ddgl_名称, ddgl_st.ddgl_品种, GetLastError()); // 日志
      return false;                                                   // 失败
     }
   ddgl_策略[ddgl_idx].ddgl_最后开仓 = TimeCurrent();                 // 记录开仓时间
   ddgl_trailHi[ddgl_idx] = 0;                                        // 重置最高
   ddgl_trailLo[ddgl_idx] = 0;                                        // 重置最低
   PrintFormat("[开仓] %s %s %s 原因=%s tk=%d", ddgl_st.ddgl_名称, ddgl_st.ddgl_品种,
               ddgl_dir == OP_BUY ? "多" : "空", ddgl_cmt, ddgl_ticket); // 日志
   return true;                                                       // 成功
  }
// 检查平仓
bool 检查平仓(int ddgl_idx, int ddgl_ticket, string &ddgl_reason)
  {
   if(!OrderSelect(ddgl_ticket, SELECT_BY_TICKET))
      return false;      // 选取失败
   Strategy ddgl_st = ddgl_策略[ddgl_idx];                            // 策略
   double ddgl_open = OrderOpenPrice();                               // 开仓价
   double ddgl_cur  = OrderType() == OP_BUY ? Bid : Ask;              // 当前价
   int    ddgl_dir  = OrderType() == OP_BUY ? 1 : -1;                 // 方向系数
   double ddgl_p    = (ddgl_cur - ddgl_open) * ddgl_dir;              // 盈亏点数
   if((ddgl_st.ddgl_平仓 == E_SL || ddgl_st.ddgl_平仓 == E_TP_SL || ddgl_st.ddgl_平仓 == E_TRAIL) && ddgl_st.ddgl_止损点 > 0) // 含止损
      if(ddgl_p <= -ddgl_st.ddgl_止损点 * _Point)
        {
         ddgl_reason = "SL";   // 触发止损
         return true;
        }
   if(ddgl_st.ddgl_平仓 == E_TP_SL && ddgl_st.ddgl_止盈点 > 0)        // 止盈
      if(ddgl_p >= ddgl_st.ddgl_止盈点 * _Point)
        {
         ddgl_reason = "TP";   // 触发止盈
         return true;
        }
   if(ddgl_st.ddgl_平仓 == E_TRAIL && ddgl_st.ddgl_移动点 > 0)        // 移动止损
     {
      if(ddgl_dir > 0)                                                // 多头
        {
         if(ddgl_cur > ddgl_trailHi[ddgl_idx] || ddgl_trailHi[ddgl_idx] == 0)
            ddgl_trailHi[ddgl_idx] = ddgl_cur; // 更新最高
         if(ddgl_trailHi[ddgl_idx] - ddgl_cur > ddgl_st.ddgl_移动点 * _Point)
           {
            ddgl_reason = "TRAIL";   // 回撤触发
            return true;
           }
        }
      else                                                            // 空头
        {
         if(ddgl_cur < ddgl_trailLo[ddgl_idx] || ddgl_trailLo[ddgl_idx] == 0)
            ddgl_trailLo[ddgl_idx] = ddgl_cur; // 更新最低
         if(ddgl_cur - ddgl_trailLo[ddgl_idx] > ddgl_st.ddgl_移动点 * _Point)
           {
            ddgl_reason = "TRAIL";   // 反弹触发
            return true;
           }
        }
     }
   if(ddgl_st.ddgl_平仓 == E_TIME && ddgl_st.ddgl_时间分钟 > 0)        // 时间平仓
      if((TimeCurrent() - OrderOpenTime()) > ddgl_st.ddgl_时间分钟 * 60)
        {
         ddgl_reason = "TIME";   // 超时
         return true;
        }
   if(ddgl_st.ddgl_平仓 == E_REVERSE)                                 // 反向
     {
      int ddgl_s = 因子信号(ddgl_st);                                 // 重新计算信号
      if((ddgl_dir > 0 && ddgl_s < 0) || (ddgl_dir < 0 && ddgl_s > 0))
        {
         ddgl_reason = "REV";   // 触发
         return true;
        }
     }
   return false;                                                      // 无触发
  }
// 执行平仓
bool 执行平仓(int ddgl_ticket, string ddgl_reason)
  {
   if(!OrderSelect(ddgl_ticket, SELECT_BY_TICKET))
      return false;      // 选取失败
   double ddgl_price = OrderType() == OP_BUY ? Bid : Ask;             // 平仓价
   bool ddgl_ok = OrderClose(ddgl_ticket, OrderLots(), ddgl_price, 3, clrYellow); // 平仓
   if(ddgl_ok)
      PrintFormat("[平仓] tk=%d 原因=%s", ddgl_ticket, ddgl_reason); // 日志
   return ddgl_ok;                                                    // 返回
  }
//==================== 策略心跳 ====================
// 每 tick 遍历策略
void 策略心跳()
  {
   for(int ddgl_i = 0; ddgl_i < ddgl_策略数; ddgl_i++)                // 遍历策略
     {
      if(!ddgl_策略[ddgl_i].ddgl_启用)
        {
         ddgl_策略[ddgl_i].ddgl_持仓数 = 0;   // 未启用
         ddgl_策略[ddgl_i].ddgl_浮盈 = 0;
         continue;
        }
      int ddgl_ticket = 找订单(ddgl_策略[ddgl_i].ddgl_魔数);          // 找单
      if(ddgl_ticket > 0)                                             // 已持仓
        {
         ddgl_策略[ddgl_i].ddgl_持仓数 = 1;                           // 标记
         if(OrderSelect(ddgl_ticket, SELECT_BY_TICKET))               // 选中
            ddgl_策略[ddgl_i].ddgl_浮盈 = OrderProfit() + OrderSwap() + OrderCommission(); // 汇总浮盈
         string ddgl_reason = "";                                     // 原因
         if(检查平仓(ddgl_i, ddgl_ticket, ddgl_reason))               // 应平仓
           {
            执行平仓(ddgl_ticket, ddgl_reason);                       // 平仓
            ddgl_策略[ddgl_i].ddgl_持仓数 = 0;                        // 清零
            ddgl_策略[ddgl_i].ddgl_浮盈   = 0;                        // 清零
           }
         continue;                                                    // 下一策略
        }
      ddgl_策略[ddgl_i].ddgl_持仓数 = 0;                              // 状态清零
      ddgl_策略[ddgl_i].ddgl_浮盈   = 0;                              // 状态清零
      int ddgl_sig = 因子信号(ddgl_策略[ddgl_i]);                     // 信号
      if(ddgl_sig == 0)
         continue;                                     // 无信号
      if(ddgl_策略[ddgl_i].ddgl_方向 == D_LONG  && ddgl_sig < 0)
         continue; // 只多屏蔽空
      if(ddgl_策略[ddgl_i].ddgl_方向 == D_SHORT && ddgl_sig > 0)
         continue; // 只空屏蔽多
      if(ddgl_策略[ddgl_i].ddgl_最后开仓 > 0 &&
         iBarShift(ddgl_策略[ddgl_i].ddgl_品种, ddgl_策略[ddgl_i].ddgl_周期, ddgl_策略[ddgl_i].ddgl_最后开仓) == 0)
         continue; // 同 K 线
      开仓(ddgl_i, ddgl_sig);                                         // 开仓
     }
  }
//==================== 持久化 ====================
// 序列化策略
string 策略转行(Strategy &ddgl_st)
  {
   return StringFormat("%s|%s|%d|%d|%.2f|%.2f|%d|%.2f|%d|%d|%.1f|%.1f|%.1f|%d|%d|%d",
                       ddgl_st.ddgl_名称, ddgl_st.ddgl_品种, ddgl_st.ddgl_周期, ddgl_st.ddgl_因子,
                       ddgl_st.ddgl_参数1, ddgl_st.ddgl_参数2,
                       ddgl_st.ddgl_方向, ddgl_st.ddgl_手数, ddgl_st.ddgl_魔数, ddgl_st.ddgl_平仓,
                       ddgl_st.ddgl_止损点, ddgl_st.ddgl_止盈点, ddgl_st.ddgl_移动点, ddgl_st.ddgl_时间分钟,
                       (int)ddgl_st.ddgl_启用, (int)ddgl_st.ddgl_最后开仓);            // 拼接字段
  }
// 反序列化策略
bool 行转策略(string ddgl_line, Strategy &ddgl_st)
  {
   string ddgl_f[];                                                   // 分割结果
   if(StringSplit(ddgl_line, '|', ddgl_f) < 16)
      return false;         // 字段不足
   ddgl_st.ddgl_名称     = ddgl_f[0];                                 // 名称
   ddgl_st.ddgl_品种     = ddgl_f[1];                                 // 品种
   ddgl_st.ddgl_周期     = (int)StringToInteger(ddgl_f[2]);           // 周期
   ddgl_st.ddgl_因子     = (int)StringToInteger(ddgl_f[3]);           // 因子
   ddgl_st.ddgl_参数1    = StringToDouble(ddgl_f[4]);                 // 参数1
   ddgl_st.ddgl_参数2    = StringToDouble(ddgl_f[5]);                 // 参数2
   ddgl_st.ddgl_方向     = (int)StringToInteger(ddgl_f[6]);           // 方向
   ddgl_st.ddgl_手数     = StringToDouble(ddgl_f[7]);                 // 手数
   ddgl_st.ddgl_魔数     = (int)StringToInteger(ddgl_f[8]);           // 魔数
   ddgl_st.ddgl_平仓     = (int)StringToInteger(ddgl_f[9]);           // 平仓
   ddgl_st.ddgl_止损点   = StringToDouble(ddgl_f[10]);                // 止损
   ddgl_st.ddgl_止盈点   = StringToDouble(ddgl_f[11]);                // 止盈
   ddgl_st.ddgl_移动点   = StringToDouble(ddgl_f[12]);                // 移动
   ddgl_st.ddgl_时间分钟 = (int)StringToInteger(ddgl_f[13]);          // 时间
   ddgl_st.ddgl_启用     = (StringToInteger(ddgl_f[14]) != 0);        // 启用
   ddgl_st.ddgl_最后开仓 = (datetime)StringToInteger(ddgl_f[15]);     // 最后开仓
   ddgl_st.ddgl_持仓数   = 0;                                         // 清零
   ddgl_st.ddgl_浮盈     = 0;                                         // 清零
   return true;                                                       // 成功
  }
// 保存策略
bool 保存策略()
  {
   int ddgl_h = FileOpen(FILE_PATH, FILE_WRITE | FILE_TXT | FILE_ANSI); // 打开
   if(ddgl_h == INVALID_HANDLE)
     {
      PrintFormat("保存失败 err=%d", GetLastError());   // 失败
      return false;
     }
   for(int ddgl_i = 0; ddgl_i < ddgl_策略数; ddgl_i++)                // 遍历
      FileWrite(ddgl_h, 策略转行(ddgl_策略[ddgl_i]));                // 写入
   FileClose(ddgl_h);                                                 // 关闭
   return true;                                                       // 成功
  }
// 读取策略
bool 读取策略()
  {
   ddgl_策略数 = 0;                                                   // 清零
   if(!FileIsExist(FILE_PATH))
      return false;                          // 文件不存在
   int ddgl_h = FileOpen(FILE_PATH, FILE_READ | FILE_TXT | FILE_ANSI); // 打开
   if(ddgl_h == INVALID_HANDLE)
      return false;                         // 打开失败
   while(!FileIsEnding(ddgl_h) && ddgl_策略数 < MAX_STRATEGY)         // 逐行
     {
      string ddgl_line = FileReadString(ddgl_h);                      // 读一行
      if(StringLen(ddgl_line) < 10)
         continue;                         // 太短
      Strategy ddgl_st;                                               // 临时
      if(行转策略(ddgl_line, ddgl_st))
         ddgl_策略[ddgl_策略数++] = ddgl_st; // 加入
     }
   FileClose(ddgl_h);                                                 // 关闭
   return (ddgl_策略数 > 0);                                          // 至少一条
  }
// 建默认策略
void 建默认策略()
  {
   ddgl_策略数 = 0;                                                   // 清零
   Strategy ddgl_a;                                                   // 示例 A
   ddgl_a.ddgl_名称 = "MA交叉_黄金";
   ddgl_a.ddgl_品种 = "XAUUSD";
   ddgl_a.ddgl_周期 = PERIOD_H1; // 基本
   ddgl_a.ddgl_因子 = F_MA_CROSS;
   ddgl_a.ddgl_参数1 = 20;
   ddgl_a.ddgl_参数2 = 0; // 因子
   ddgl_a.ddgl_方向 = D_BOTH;
   ddgl_a.ddgl_手数 = ddgl_默认手数;       // 方向手数
   ddgl_a.ddgl_魔数 = ddgl_魔数基数;
   ddgl_a.ddgl_平仓 = E_TP_SL;      // 魔数平仓
   ddgl_a.ddgl_止损点 = 300;
   ddgl_a.ddgl_止盈点 = 600;
   ddgl_a.ddgl_移动点 = 0;
   ddgl_a.ddgl_时间分钟 = 0; // 止损止盈
   ddgl_a.ddgl_启用 = true;
   ddgl_a.ddgl_最后开仓 = 0;
   ddgl_a.ddgl_持仓数 = 0;
   ddgl_a.ddgl_浮盈 = 0; // 状态
   ddgl_策略[ddgl_策略数++] = ddgl_a;                                 // 加入
   Strategy ddgl_b;                                                   // 示例 B
   ddgl_b.ddgl_名称 = "RSI_欧元";
   ddgl_b.ddgl_品种 = "EURUSD";
   ddgl_b.ddgl_周期 = PERIOD_H1; // 基本
   ddgl_b.ddgl_因子 = F_RSI_LEVEL;
   ddgl_b.ddgl_参数1 = 14;
   ddgl_b.ddgl_参数2 = 30; // 因子
   ddgl_b.ddgl_方向 = D_BOTH;
   ddgl_b.ddgl_手数 = ddgl_默认手数;       // 方向手数
   ddgl_b.ddgl_魔数 = ddgl_魔数基数 + 1;
   ddgl_b.ddgl_平仓 = E_REVERSE; // 魔数平仓
   ddgl_b.ddgl_止损点 = 200;
   ddgl_b.ddgl_止盈点 = 0;
   ddgl_b.ddgl_移动点 = 0;
   ddgl_b.ddgl_时间分钟 = 0; // 止损止盈
   ddgl_b.ddgl_启用 = true;
   ddgl_b.ddgl_最后开仓 = 0;
   ddgl_b.ddgl_持仓数 = 0;
   ddgl_b.ddgl_浮盈 = 0; // 状态
   ddgl_策略[ddgl_策略数++] = ddgl_b;                                 // 加入
   保存策略();                                                        // 落盘
  }
//==================== 主面板绘制 ====================
// 建对象名
void 建对象名()
  {
   ddgl_全部对象数 = 0;                                               // 清零
   ArrayResize(ddgl_全部对象名, 0);                                   // 清空
   ddgl_对象背景     = PFX + "bg";                                    // 背景
   ddgl_对象标题     = PFX + "title";                                 // 标题
   ddgl_对象标题文字 = PFX + "titleTxt";                              // 标题文字
   ddgl_对象表头     = PFX + "hd";                                    // 表头
   ddgl_对象上箭     = PFX + "up";                                    // 上箭
   ddgl_对象下箭     = PFX + "dn";                                    // 下箭
   加入对象名(ddgl_对象背景);                                         // 加入
   加入对象名(ddgl_对象标题);                                         // 加入
   加入对象名(ddgl_对象标题文字);                                     // 加入
   加入对象名(ddgl_对象表头);                                         // 加入
   加入对象名(ddgl_对象上箭);                                         // 加入
   加入对象名(ddgl_对象下箭);                                         // 加入
   for(int ddgl_c = 0; ddgl_c < COL_COUNT; ddgl_c++)                  // 表头
     {
      ddgl_表头名[ddgl_c] = PFX + "H" + IntegerToString(ddgl_c);      // 名
      加入对象名(ddgl_表头名[ddgl_c]);                                // 加入
     }
   for(int ddgl_r = 0; ddgl_r < ddgl_可见行数; ddgl_r++)              // 行
     {
      ddgl_启用按钮名[ddgl_r] = PFX + "SW" + IntegerToString(ddgl_r); // 启用按钮
      ddgl_编辑按钮名[ddgl_r] = PFX + "ED" + IntegerToString(ddgl_r); // 编辑按钮
      加入对象名(ddgl_启用按钮名[ddgl_r]);                            // 加入
      加入对象名(ddgl_编辑按钮名[ddgl_r]);                            // 加入
      for(int ddgl_c = 0; ddgl_c < 8; ddgl_c++)                       // 数据标签
        {
         ddgl_行标签[ddgl_r][ddgl_c] = PFX + "L" + IntegerToString(ddgl_r) + "_" + IntegerToString(ddgl_c); // 名
         加入对象名(ddgl_行标签[ddgl_r][ddgl_c]);                     // 加入
        }
     }
  }
// 绘制骨架
void 绘制骨架()
  {
   矩形(ddgl_对象背景, ddgl_面板X, ddgl_面板Y, ddgl_面板X + ddgl_面板宽, ddgl_面板Y + ddgl_面板高, C'25,28,35', clrGray); // 背景
   矩形(ddgl_对象标题, ddgl_面板X, ddgl_面板Y, ddgl_面板X + ddgl_面板宽, ddgl_面板Y + ddgl_标题高, C'40,44,55', clrGray); // 标题
   标签(ddgl_对象标题文字, ddgl_面板X + 缩放(0.8), ddgl_面板Y + 缩放(0.6),
          "策略面板 - 拖动标题栏移动", ddgl_字号, clrWhite);             // 标题文字
   int ddgl_bw = 缩放(2.0);                                           // 按钮宽
   按钮(ddgl_对象上箭, ddgl_面板X + ddgl_面板宽 - ddgl_bw * 2 - 缩放(0.6), ddgl_面板Y + 缩放(0.3),
          ddgl_bw, ddgl_标题高 - 缩放(0.6), "▲", ddgl_字号, C'60,60,75', clrWhite); // 上箭
   按钮(ddgl_对象下箭, ddgl_面板X + ddgl_面板宽 - ddgl_bw - 缩放(0.3),     ddgl_面板Y + 缩放(0.3),
          ddgl_bw, ddgl_标题高 - 缩放(0.6), "▼", ddgl_字号, C'60,60,75', clrWhite); // 下箭
   int ddgl_hy = ddgl_面板Y + ddgl_标题高;                            // 表头 Y
   矩形(ddgl_对象表头, ddgl_面板X, ddgl_hy, ddgl_面板X + ddgl_列总宽, ddgl_hy + ddgl_表头高, C'50,55,68', clrGray); // 表头背景
   string ddgl_表头文字[COL_COUNT] = {"启用", "编辑", "名称", "品种", "因子", "方向", "手数", "平仓", "持仓", "浮盈"}; // 表头文字
   int ddgl_x = ddgl_面板X + 缩放(0.6);                               // 起始 X
   for(int ddgl_c = 0; ddgl_c < COL_COUNT; ddgl_c++)                  // 遍历
     {
      标签(ddgl_表头名[ddgl_c], ddgl_x, ddgl_hy + 缩放(0.7), ddgl_表头文字[ddgl_c], ddgl_字号, clrGold); // 标签
      ddgl_x += ddgl_列宽[ddgl_c] + ddgl_列间距;                      // 推进
     }
  }
// 刷新行
void 刷新行()
  {
   if(!ddgl_行已创建)                                                 // 首次
     {
      for(int ddgl_r = 0; ddgl_r < ddgl_可见行数; ddgl_r++)           // 遍历
         for(int ddgl_c = 0; ddgl_c < 8; ddgl_c++)                    // 遍历
            标签(ddgl_行标签[ddgl_r][ddgl_c], 0, 0, "", ddgl_字号, clrWhite); // 预创建
      ddgl_行已创建 = true;                                           // 标记
     }
   int ddgl_显示数 = MathMin(ddgl_可见行数, ddgl_策略数 - ddgl_滚动位置); // 显示数
   if(ddgl_显示数 < 0)
      ddgl_显示数 = 0;                               // 兜底
   for(int ddgl_r = 0; ddgl_r < ddgl_可见行数; ddgl_r++)              // 遍历行
     {
      int ddgl_idx = ddgl_滚动位置 + ddgl_r;                          // 策略索引
      int ddgl_y   = ddgl_面板Y + ddgl_标题高 + ddgl_表头高 + ddgl_r * ddgl_行高; // Y
      if(ddgl_r < ddgl_显示数 && ddgl_idx < ddgl_策略数)              // 有数据
        {
         Strategy ddgl_st = ddgl_策略[ddgl_idx];                      // 策略
         int ddgl_x = ddgl_面板X + 缩放(0.6);                         // X
         按钮(ddgl_启用按钮名[ddgl_r], ddgl_x, ddgl_y + 缩放(0.3), ddgl_列宽[0], ddgl_行高 - 缩放(0.6),
                ddgl_st.ddgl_启用 ? "ON" : "OFF", ddgl_字号,
                ddgl_st.ddgl_启用 ? C'30,120,60' : C'90,40,40', clrWhite); // 启用
         ddgl_x += ddgl_列宽[0] + ddgl_列间距;                        // 推进
         按钮(ddgl_编辑按钮名[ddgl_r], ddgl_x, ddgl_y + 缩放(0.3), ddgl_列宽[1], ddgl_行高 - 缩放(0.6),
                "编辑", ddgl_字号, C'50,60,90', clrWhite);              // 编辑
         ddgl_x += ddgl_列宽[1] + ddgl_列间距;                        // 推进
         标签(ddgl_行标签[ddgl_r][0], ddgl_x, ddgl_y + 缩放(0.5), ddgl_st.ddgl_名称, ddgl_字号, clrWhite); // 名称
         ddgl_x += ddgl_列宽[2] + ddgl_列间距;                        // 推进
         标签(ddgl_行标签[ddgl_r][1], ddgl_x, ddgl_y + 缩放(0.5), ddgl_st.ddgl_品种, ddgl_字号, clrSilver); // 品种
         ddgl_x += ddgl_列宽[3] + ddgl_列间距;                        // 推进
         标签(ddgl_行标签[ddgl_r][2], ddgl_x, ddgl_y + 缩放(0.5), 因子名(ddgl_st.ddgl_因子), ddgl_字号, clrSilver); // 因子
         ddgl_x += ddgl_列宽[4] + ddgl_列间距;                        // 推进
         标签(ddgl_行标签[ddgl_r][3], ddgl_x, ddgl_y + 缩放(0.5), 方向名(ddgl_st.ddgl_方向), ddgl_字号, clrSilver); // 方向
         ddgl_x += ddgl_列宽[5] + ddgl_列间距;                        // 推进
         标签(ddgl_行标签[ddgl_r][4], ddgl_x, ddgl_y + 缩放(0.5), DoubleToString(ddgl_st.ddgl_手数, 2), ddgl_字号, clrSilver); // 手数
         ddgl_x += ddgl_列宽[6] + ddgl_列间距;                        // 推进
         标签(ddgl_行标签[ddgl_r][5], ddgl_x, ddgl_y + 缩放(0.5), 平仓名(ddgl_st.ddgl_平仓), ddgl_字号, clrSilver); // 平仓
         ddgl_x += ddgl_列宽[7] + ddgl_列间距;                        // 推进
         标签(ddgl_行标签[ddgl_r][6], ddgl_x, ddgl_y + 缩放(0.5), IntegerToString(ddgl_st.ddgl_持仓数), ddgl_字号,
                ddgl_st.ddgl_持仓数 > 0 ? clrLime : clrGray);           // 持仓
         ddgl_x += ddgl_列宽[8] + ddgl_列间距;                        // 推进
         标签(ddgl_行标签[ddgl_r][7], ddgl_x, ddgl_y + 缩放(0.5), DoubleToString(ddgl_st.ddgl_浮盈, 2), ddgl_字号,
                ddgl_st.ddgl_浮盈 >= 0 ? clrLime : clrTomato);          // 浮盈
        }
      else                                                            // 无数据
        {
         ObjectSetString(0, ddgl_启用按钮名[ddgl_r], OBJPROP_TEXT, ""); // 清空
         ObjectSetString(0, ddgl_编辑按钮名[ddgl_r], OBJPROP_TEXT, ""); // 清空
         for(int ddgl_c = 0; ddgl_c < 8; ddgl_c++)                    // 遍历
            ObjectSetString(0, ddgl_行标签[ddgl_r][ddgl_c], OBJPROP_TEXT, ""); // 清空
        }
     }
  }
// 平移主面板
void 移动面板(int ddgl_nx, int ddgl_ny)
  {
   int ddgl_dx = ddgl_nx - ddgl_面板X;                                // X 位移
   int ddgl_dy = ddgl_ny - ddgl_面板Y;                                // Y 位移
   if(ddgl_dx == 0 && ddgl_dy == 0)
      return;                           // 无位移
   for(int ddgl_i = 0; ddgl_i < ddgl_全部对象数; ddgl_i++)            // 遍历
     {
      string ddgl_nm = ddgl_全部对象名[ddgl_i];                       // 名
      if(ObjectFind(0, ddgl_nm) < 0)
         continue;                        // 不存在
      long ddgl_cx = ObjectGetInteger(0, ddgl_nm, OBJPROP_XDISTANCE); // X
      long ddgl_cy = ObjectGetInteger(0, ddgl_nm, OBJPROP_YDISTANCE); // Y
      ObjectSetInteger(0, ddgl_nm, OBJPROP_XDISTANCE, ddgl_cx + ddgl_dx); // 位移
      ObjectSetInteger(0, ddgl_nm, OBJPROP_YDISTANCE, ddgl_cy + ddgl_dy); // 位移
     }
   ddgl_面板X = ddgl_nx;                                              // 更新
   ddgl_面板Y = ddgl_ny;                                              // 更新
   ChartRedraw();                                                     // 重绘
  }
// 重建主面板
void 重建面板()
  {
   ObjectsDeleteAll(0, PFX, -1, -1);                                  // 删除
   初始化缩放();                                                      // 缩放
   ddgl_行已创建 = false;                                             // 重置
   建对象名();                                                        // 建名
   绘制骨架();                                                        // 骨架
   刷新行();                                                          // 行
   ChartRedraw();                                                     // 重绘
  }
//==================== 配置子面板 ====================
// 关闭配置
void 关闭配置()
  {
   if(!ddgl_cfg打开)
      return;                                          // 未打开
   ObjectsDeleteAll(0, CFG_PFX, -1, -1);                              // 删除
   ddgl_cfg打开   = false;                                            // 清零
   ddgl_cfg索引   = -1;                                               // 清零
   ddgl_cfg拖标题 = false;                                            // 清零
   ChartRedraw();                                                     // 重绘
  }
// 平移配置面板
void 移动配置面板(int ddgl_nx, int ddgl_ny)
  {
   int ddgl_dx = ddgl_nx - ddgl_cfgX;                                 // X
   int ddgl_dy = ddgl_ny - ddgl_cfgY;                                 // Y
   if(ddgl_dx == 0 && ddgl_dy == 0)
      return;                           // 无位移
   int ddgl_total = ObjectsTotal(0, -1, -1);                          // 总数
   for(int ddgl_i = ddgl_total - 1; ddgl_i >= 0; ddgl_i--)            // 倒序
     {
      string ddgl_nm = ObjectName(0, ddgl_i, -1, -1);                 // 名
      if(StringFind(ddgl_nm, CFG_PFX) != 0)
         continue;                 // 非配置对象
      long ddgl_cx = ObjectGetInteger(0, ddgl_nm, OBJPROP_XDISTANCE); // X
      long ddgl_cy = ObjectGetInteger(0, ddgl_nm, OBJPROP_YDISTANCE); // Y
      ObjectSetInteger(0, ddgl_nm, OBJPROP_XDISTANCE, ddgl_cx + ddgl_dx); // 位移
      ObjectSetInteger(0, ddgl_nm, OBJPROP_YDISTANCE, ddgl_cy + ddgl_dy); // 位移
     }
   ddgl_cfgX = ddgl_nx;                                               // 更新
   ddgl_cfgY = ddgl_ny;                                               // 更新
   ChartRedraw();                                                     // 重绘
  }
// 绘制配置面板
void 绘制配置面板()
  {
   ObjectsDeleteAll(0, CFG_PFX, -1, -1);                              // 清理
   ddgl_cfg宽 = 缩放(42);                                             // 宽
   ddgl_cfg高 = 缩放(3.2) + 13 * 缩放(2.6) + 缩放(3.5);               // 高
   if(ddgl_cfgX == 0 && ddgl_cfgY == 0)                               // 首次定位
     {
      ddgl_cfgX = ddgl_面板X + ddgl_面板宽 + 缩放(2);                 // X
      ddgl_cfgY = ddgl_面板Y;                                         // Y
     }
   int ddgl_chartW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);  // 图宽
   int ddgl_chartH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS); // 图高
   if(ddgl_cfgX + ddgl_cfg宽 > ddgl_chartW - 10)
      ddgl_cfgX = MathMax(10, ddgl_chartW - ddgl_cfg宽 - 10); // 右收紧
   if(ddgl_cfgY + ddgl_cfg高 > ddgl_chartH - 10)
      ddgl_cfgY = MathMax(10, ddgl_chartH - ddgl_cfg高 - 10); // 下收紧
   if(ddgl_cfgX < 5)
      ddgl_cfgX = 5;                                   // 左保护
   if(ddgl_cfgY < 5)
      ddgl_cfgY = 5;                                   // 上保护
   矩形(CFG_PFX + "bg",    ddgl_cfgX, ddgl_cfgY, ddgl_cfgX + ddgl_cfg宽, ddgl_cfgY + ddgl_cfg高, C'25,28,35', clrGray); // 背景
   矩形(CFG_PFX + "title", ddgl_cfgX, ddgl_cfgY, ddgl_cfgX + ddgl_cfg宽, ddgl_cfgY + 缩放(3.2), C'40,44,55', clrGray); // 标题栏
   标签(CFG_PFX + "titleTxt", ddgl_cfgX + 缩放(0.8), ddgl_cfgY + 缩放(0.6),
          "策略配置 - 拖动标题栏可移动", ddgl_字号, clrWhite);           // 标题文字
   int ddgl_rowH = 缩放(2.6);                                         // 行高
   int ddgl_lblX = ddgl_cfgX + 缩放(1);                               // 标签 X
   int ddgl_ctlX = ddgl_cfgX + 缩放(15);                              // 控件 X
   int ddgl_ctlW = ddgl_cfg宽 - 缩放(16);                             // 控件宽
   int ddgl_ctlH = MathMax(ddgl_rowH - 缩放(0.5), (int)(ddgl_字号 * 1.8)); // 控件高
   int ddgl_y = ddgl_cfgY + 缩放(3.2) + 缩放(0.3);                    // 起始 Y
   string ddgl_字段名[13] = {"名称", "品种", "周期", "因子", "参数1", "参数2", "方向",
                                "手数", "平仓", "止损点", "止盈点", "移动点", "时间分钟"
                               }; // 字段名
   for(int ddgl_i = 0; ddgl_i < 13; ddgl_i++)                         // 遍历字段
     {
      标签(CFG_PFX + "L" + IntegerToString(ddgl_i), ddgl_lblX, ddgl_y + 缩放(0.5),
             ddgl_字段名[ddgl_i], ddgl_字号, clrSilver);                // 字段标签
      string ddgl_ctl = CFG_PFX + "E" + IntegerToString(ddgl_i);      // 控件名
      if(ddgl_i == 2)
         按钮(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, 周期名(ddgl_cfg副本.ddgl_周期), ddgl_字号, C'50,55,68', clrWhite); // 周期
      else
         if(ddgl_i == 3)
            按钮(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, 因子名(ddgl_cfg副本.ddgl_因子), ddgl_字号, C'50,55,68', clrWhite); // 因子
         else
            if(ddgl_i == 6)
               按钮(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, 方向名(ddgl_cfg副本.ddgl_方向), ddgl_字号, C'50,55,68', clrWhite); // 方向
            else
               if(ddgl_i == 8)
                  按钮(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, 平仓名(ddgl_cfg副本.ddgl_平仓), ddgl_字号, C'50,55,68', clrWhite); // 平仓
               else
                  if(ddgl_i == 0)
                     编辑框(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, ddgl_cfg副本.ddgl_名称);    // 名称
                  else
                     if(ddgl_i == 1)
                        编辑框(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, ddgl_cfg副本.ddgl_品种);    // 品种
                     else
                        if(ddgl_i == 4)
                           编辑框(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, DoubleToString(ddgl_cfg副本.ddgl_参数1, 2)); // 参数1
                        else
                           if(ddgl_i == 5)
                              编辑框(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, DoubleToString(ddgl_cfg副本.ddgl_参数2, 2)); // 参数2
                           else
                              if(ddgl_i == 7)
                                 编辑框(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, DoubleToString(ddgl_cfg副本.ddgl_手数, 2));  // 手数
                              else
                                 if(ddgl_i == 9)
                                    编辑框(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, DoubleToString(ddgl_cfg副本.ddgl_止损点, 1)); // 止损
                                 else
                                    if(ddgl_i == 10)
                                       编辑框(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, DoubleToString(ddgl_cfg副本.ddgl_止盈点, 1)); // 止盈
                                    else
                                       if(ddgl_i == 11)
                                          编辑框(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, DoubleToString(ddgl_cfg副本.ddgl_移动点, 1)); // 移动
                                       else
                                          if(ddgl_i == 12)
                                             编辑框(ddgl_ctl, ddgl_ctlX, ddgl_y, ddgl_ctlW, ddgl_ctlH, IntegerToString(ddgl_cfg副本.ddgl_时间分钟)); // 时间
      ddgl_y += ddgl_rowH;                                            // 下一行
     }
   int ddgl_btnW = (ddgl_ctlW - 缩放(1)) / 2;                         // 按钮宽
   int ddgl_btnY = ddgl_y + 缩放(0.5);                                // 按钮 Y
   按钮(CFG_PFX + "save",   ddgl_ctlX,                  ddgl_btnY, ddgl_btnW, 缩放(2.2), "保存", ddgl_字号, C'30,120,60', clrWhite); // 保存
   按钮(CFG_PFX + "cancel", ddgl_ctlX + ddgl_btnW + 缩放(1), ddgl_btnY, ddgl_btnW, 缩放(2.2), "取消", ddgl_字号, C'90,40,40',  clrWhite); // 取消
   ChartRedraw();                                                     // 重绘
  }
// 打开配置
void 打开配置(int ddgl_idx)
  {
   if(ddgl_idx < 0 || ddgl_idx >= ddgl_策略数)
      return;                // 越界
   关闭配置();                                                        // 关旧
   ddgl_cfg索引 = ddgl_idx;                                           // 索引
   ddgl_cfg副本 = ddgl_策略[ddgl_idx];                                // 副本
   ddgl_cfgX = 0;                                                     // 重置 X
   ddgl_cfgY = 0;                                                     // 重置 Y
   ddgl_cfg打开 = true;                                               // 打开
   绘制配置面板();                                                    // 绘制
  }
// 保存配置
void 保存配置()
  {
   if(!ddgl_cfg打开 || ddgl_cfg索引 < 0)
      return;                      // 未打开
   ddgl_cfg副本.ddgl_名称     = 读编辑(CFG_PFX + "E0");               // 名称
   ddgl_cfg副本.ddgl_品种     = 读编辑(CFG_PFX + "E1");               // 品种
   ddgl_cfg副本.ddgl_参数1    = StringToDouble(读编辑(CFG_PFX + "E4")); // 参数1
   ddgl_cfg副本.ddgl_参数2    = StringToDouble(读编辑(CFG_PFX + "E5")); // 参数2
   ddgl_cfg副本.ddgl_手数     = StringToDouble(读编辑(CFG_PFX + "E7")); // 手数
   ddgl_cfg副本.ddgl_止损点   = StringToDouble(读编辑(CFG_PFX + "E9")); // 止损
   ddgl_cfg副本.ddgl_止盈点   = StringToDouble(读编辑(CFG_PFX + "E10")); // 止盈
   ddgl_cfg副本.ddgl_移动点   = StringToDouble(读编辑(CFG_PFX + "E11")); // 移动
   ddgl_cfg副本.ddgl_时间分钟 = (int)StringToInteger(读编辑(CFG_PFX + "E12")); // 时间
   ddgl_策略[ddgl_cfg索引] = ddgl_cfg副本;                            // 写回
   SymbolSelect(ddgl_策略[ddgl_cfg索引].ddgl_品种, true);             // 选品种
   保存策略();                                                        // 落盘
   PrintFormat("[配置保存] %s", ddgl_策略[ddgl_cfg索引].ddgl_名称);  // 日志
   关闭配置();                                                        // 关
   刷新行();                                                          // 刷新
  }
// 命中配置标题栏
bool 命中配置标题栏(int ddgl_x, int ddgl_y)
  {
   if(!ddgl_cfg打开)
      return false;                                    // 未打开
   return (ddgl_x >= ddgl_cfgX && ddgl_x <= ddgl_cfgX + ddgl_cfg宽 &&
           ddgl_y >= ddgl_cfgY && ddgl_y <= ddgl_cfgY + 缩放(3.2));   // 矩形判断
  }
// 命中主标题栏
bool 命中主标题栏(int ddgl_x, int ddgl_y)
  {
   return (ddgl_x >= ddgl_面板X && ddgl_x <= ddgl_面板X + ddgl_面板宽 &&
           ddgl_y >= ddgl_面板Y && ddgl_y <= ddgl_面板Y + ddgl_标题高); // 矩形判断
  }
//==================== 事件处理 ====================
// 事件入口
void OnChartEvent(const int ddgl_id, const long &ddgl_lp, const double &ddgl_dp, const string &ddgl_sp)
  {
// ---------------- 鼠标移动 ----------------
   if(ddgl_id == CHARTEVENT_MOUSE_MOVE)                               // 鼠标移动
     {
      ddgl_鼠标X = (int)ddgl_lp;                                      // X
      ddgl_鼠标Y = (int)ddgl_dp;                                      // Y
      bool ddgl_左键 = ((int)StringToInteger(ddgl_sp) & 1) != 0;      // 左键
      if(!ddgl_左键)                                                  // 松开
        {
         if(ddgl_拖标题 || ddgl_cfg拖标题)                            // 曾拖拽
            ChartSetInteger(0, CHART_MOUSE_SCROLL, true);             // 恢复图表
         ddgl_拖标题    = false;                                      // 清
         ddgl_cfg拖标题 = false;                                      // 清
         ddgl_上次左键  = false;                                      // 清
         return;                                                      // 返回
        }
      if(ddgl_cfg拖标题)                                              // 拖配置
        {
         移动配置面板(ddgl_cfg面板X0 + (ddgl_鼠标X - ddgl_cfg拖动起点X),
                            ddgl_cfg面板Y0 + (ddgl_鼠标Y - ddgl_cfg拖动起点Y)); // 平移
         ddgl_上次左键 = true;                                        // 记录
         return;                                                      // 返回
        }
      if(ddgl_拖标题)                                                 // 拖主
        {
         移动面板(ddgl_面板X0 + (ddgl_鼠标X - ddgl_拖动起点X),
                      ddgl_面板Y0 + (ddgl_鼠标Y - ddgl_拖动起点Y));       // 平移
         ddgl_上次左键 = true;                                        // 记录
         return;                                                      // 返回
        }
      if(!ddgl_上次左键 && ddgl_左键)                                 // 刚按下
        {
         if(命中配置标题栏(ddgl_鼠标X, ddgl_鼠标Y))                   // 配置标题栏
           {
            ddgl_cfg拖标题  = true;                                   // 进入拖拽
            ChartSetInteger(0, CHART_MOUSE_SCROLL, false);            // 禁图表
            ddgl_cfg拖动起点X = ddgl_鼠标X;                           // 起点 X
            ddgl_cfg拖动起点Y = ddgl_鼠标Y;                           // 起点 Y
            ddgl_cfg面板X0    = ddgl_cfgX;                            // X0
            ddgl_cfg面板Y0    = ddgl_cfgY;                            // Y0
            ddgl_上次左键     = true;                                 // 记录
            return;                                                   // 返回
           }
         if(命中主标题栏(ddgl_鼠标X, ddgl_鼠标Y))                     // 主标题栏
           {
            ddgl_拖标题 = true;                                       // 进入拖拽
            ChartSetInteger(0, CHART_MOUSE_SCROLL, false);            // 禁图表
            ddgl_拖动起点X = ddgl_鼠标X;                              // 起点 X
            ddgl_拖动起点Y = ddgl_鼠标Y;                              // 起点 Y
            ddgl_面板X0    = ddgl_面板X;                              // X0
            ddgl_面板Y0    = ddgl_面板Y;                              // Y0
            ddgl_上次左键  = true;                                    // 记录
            return;                                                   // 返回
           }
        }
      ddgl_上次左键 = ddgl_左键;                                      // 更新
      return;                                                         // 返回
     }
// ---------------- 对象点击 ----------------
   if(ddgl_id == CHARTEVENT_OBJECT_CLICK)                             // 点击
     {
      string ddgl_swPfx = PFX + "SW";                                 // 启用前缀
      if(StringFind(ddgl_sp, ddgl_swPfx) == 0)                        // 命中启用
        {
         int ddgl_r = (int)StringToInteger(StringSubstr(ddgl_sp, StringLen(ddgl_swPfx))); // 行
         int ddgl_idx = ddgl_滚动位置 + ddgl_r;                       // 策略索引
         if(ddgl_idx >= 0 && ddgl_idx < ddgl_策略数)                  // 有效
           {
            ddgl_策略[ddgl_idx].ddgl_启用 = !ddgl_策略[ddgl_idx].ddgl_启用; // 切换
            保存策略();                                               // 落盘
            刷新行();                                                 // 刷新
           }
         ObjectSetInteger(0, ddgl_sp, OBJPROP_STATE, false);          // 回弹
         return;                                                      // 返回
        }
      string ddgl_edPfx = PFX + "ED";                                 // 编辑前缀
      if(StringFind(ddgl_sp, ddgl_edPfx) == 0)                        // 命中编辑
        {
         int ddgl_r = (int)StringToInteger(StringSubstr(ddgl_sp, StringLen(ddgl_edPfx))); // 行
         int ddgl_idx = ddgl_滚动位置 + ddgl_r;                       // 索引
         if(ddgl_idx >= 0 && ddgl_idx < ddgl_策略数)
            打开配置(ddgl_idx); // 打开
         ObjectSetInteger(0, ddgl_sp, OBJPROP_STATE, false);          // 回弹
         return;                                                      // 返回
        }
      if(ddgl_sp == ddgl_对象上箭)                                    // 上箭
        {
         if(ddgl_滚动位置 > 0)
           {
            ddgl_滚动位置--;   // 上滚
            刷新行();
           }
         ObjectSetInteger(0, ddgl_sp, OBJPROP_STATE, false);          // 回弹
         return;                                                      // 返回
        }
      if(ddgl_sp == ddgl_对象下箭)                                    // 下箭
        {
         if(ddgl_滚动位置 < ddgl_最大滚动)
           {
            ddgl_滚动位置++;   // 下滚
            刷新行();
           }
         ObjectSetInteger(0, ddgl_sp, OBJPROP_STATE, false);          // 回弹
         return;                                                      // 返回
        }
      if(ddgl_cfg打开)                                                // 配置面板
        {
         if(ddgl_sp == CFG_PFX + "E2")                                // 周期
           {
            ddgl_cfg副本.ddgl_周期 = 下个周期(ddgl_cfg副本.ddgl_周期); // 切换
            ObjectSetString(0, ddgl_sp, OBJPROP_TEXT, 周期名(ddgl_cfg副本.ddgl_周期)); // 更新文字
           }
         else
            if(ddgl_sp == CFG_PFX + "E3")                           // 因子
              {
               ddgl_cfg副本.ddgl_因子 = 下个因子(ddgl_cfg副本.ddgl_因子); // 切换
               ObjectSetString(0, ddgl_sp, OBJPROP_TEXT, 因子名(ddgl_cfg副本.ddgl_因子)); // 更新文字
              }
            else
               if(ddgl_sp == CFG_PFX + "E6")                           // 方向
                 {
                  ddgl_cfg副本.ddgl_方向 = 下个方向(ddgl_cfg副本.ddgl_方向); // 切换
                  ObjectSetString(0, ddgl_sp, OBJPROP_TEXT, 方向名(ddgl_cfg副本.ddgl_方向)); // 更新文字
                 }
               else
                  if(ddgl_sp == CFG_PFX + "E8")                           // 平仓
                    {
                     ddgl_cfg副本.ddgl_平仓 = 下个平仓(ddgl_cfg副本.ddgl_平仓); // 切换
                     ObjectSetString(0, ddgl_sp, OBJPROP_TEXT, 平仓名(ddgl_cfg副本.ddgl_平仓)); // 更新文字
                    }
                  else
                     if(ddgl_sp == CFG_PFX + "save")                         // 保存
                       {
                        保存配置();                                               // 保存
                       }
                     else
                        if(ddgl_sp == CFG_PFX + "cancel")                       // 取消
                          {
                           关闭配置();                                               // 关闭
                          }
         if(StringFind(ddgl_sp, CFG_PFX) == 0)                        // 配置面板对象
           {
            ObjectSetInteger(0, ddgl_sp, OBJPROP_STATE, false);       // 回弹
            ChartRedraw();                                            // 重绘
           }
         return;                                                      // 返回
        }
     }
  }
//==================== 生命周期 ====================
// 初始化
int OnInit()
  {
   初始化缩放();                                                      // 缩放
   if(!读取策略())
      建默认策略();                                      // 读文件/建默认
   for(int ddgl_i = 0; ddgl_i < ddgl_策略数; ddgl_i++)                // 遍历
     {
      SymbolSelect(ddgl_策略[ddgl_i].ddgl_品种, true);                // 选品种
      if(ddgl_策略[ddgl_i].ddgl_魔数 == 0)
         ddgl_策略[ddgl_i].ddgl_魔数 = ddgl_魔数基数 + ddgl_i; // 补魔数
     }
   ddgl_最大滚动 = MathMax(0, ddgl_策略数 - ddgl_可见行数);           // 滚动范围
   建对象名();                                                       // 建名
   ChartSetInteger(0, CHART_EVENT_MOUSE_MOVE, true);                  // 开鼠标事件
   绘制骨架();                                                       // 骨架
   刷新行();                                                         // 行
   EventSetTimer(1);                                                  // 定时器
   PrintFormat("[初始化] 载入 %d 条策略", ddgl_策略数);              // 日志
   return INIT_SUCCEEDED;                                             // 成功
  }
// 反初始化
void OnDeinit(const int ddgl_reason)
  {
   保存策略();                                                       // 落盘
   关闭配置();                                                       // 关配置
   EventKillTimer();                                                  // 停定时
   ChartSetInteger(0, CHART_MOUSE_SCROLL, true);                      // 恢复图表
   ObjectsDeleteAll(0, PFX, -1, -1);                                  // 删对象
  }
// 定时器
void OnTimer()
  {
   策略心跳();                                                       // 心跳
   刷新行();                                                         // 刷新
  }
// 交易事件
void OnTrade()
  {
   刷新行();                                                         // 刷新
  }