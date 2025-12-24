//+------------------------------------------------------------------+
//|                                                       Layer1.mq5 |
//|                                         Auto-Bot Trading System  |
//|                                              v1.2.1 - Zone Fix   |
//+------------------------------------------------------------------+
#property copyright "Auto-Bot Trading System"
#property link      ""
#property version   "1.21"
#property strict
#property indicator_chart_window

//+------------------------------------------------------------------+
//| Includes                                                         |
//+------------------------------------------------------------------+
#include "../Include/Zone/ZoneTypes.mqh"
#include "../Include/Zone/ZoneManager.mqh"
#include "../Include/Swing/SwingRenderer.mqh"

//+------------------------------------------------------------------+
//| Input Parameters                                                 |
//+------------------------------------------------------------------+
input bool     InpDebugMode = true;           // Debug-Modus aktivieren
input int      InpSwingLookback = 20;          // Swing-Lookback Perioden
input color    InpMicroHighColor = clrLime;    // Mikro-Swing High Farbe
input color    InpMicroLowColor = clrRed;      // Mikro-Swing Low Farbe
input color    InpMacroHighColor = clrAqua;    // Makro-Swing High Farbe
input color    InpMacroLowColor = clrMagenta;  // Makro-Swing Low Farbe

//+------------------------------------------------------------------+
//| Global Variables                                                 |
//+------------------------------------------------------------------+
CZoneManager   g_zoneManager;                  // Zone-Manager Instanz
CSwingRenderer g_swingRenderer;                // Swing-Renderer Instanz
int            g_lastBarCount = 0;             // Letzter Bar-Count
datetime       g_lastBarTime = 0;              // Letzte Bar-Zeit

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
   Print("=================================================");
   Print("Layer1 EA v1.2.1 - Zone Fix Build");
   Print("=================================================");
   Print("FIX: macroTrend wird SOFORT bei Zone-Break auf PENDING gesetzt");
   Print("FIX: Fakeout-Rollback zu trendBeforeBreak");
   Print("NEU: Makro-Swings mit Karo-Marker und größerer Schrift");
   Print("=================================================");

   // Zone-Manager initialisieren
   if(!g_zoneManager.Init(_Symbol, PERIOD_CURRENT, InpDebugMode))
   {
      Print("FEHLER: ZoneManager Init fehlgeschlagen!");
      return INIT_FAILED;
   }

   // Swing-Renderer initialisieren
   if(!g_swingRenderer.Init("L1_", InpMicroHighColor, InpMicroLowColor,
                             InpMacroHighColor, InpMacroLowColor, InpDebugMode))
   {
      Print("FEHLER: SwingRenderer Init fehlgeschlagen!");
      return INIT_FAILED;
   }

   // Initiale Swings erkennen
   DetectInitialSwings();

   Print("Layer1 EA erfolgreich initialisiert");
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   // Alle Chart-Objekte aufräumen
   g_swingRenderer.DeleteAllObjects();
   Print("Layer1 EA beendet");
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
   // Neue Bar prüfen
   int currentBars = Bars(_Symbol, PERIOD_CURRENT);
   datetime currentBarTime = iTime(_Symbol, PERIOD_CURRENT, 0);

   if(currentBarTime != g_lastBarTime)
   {
      // Neue Bar - Validierung auf Close durchführen
      OnNewBar();
      g_lastBarTime = currentBarTime;
   }

   // Laufende Breakout-Erkennung auf Tick-Basis
   CheckZoneBreakouts();
}

//+------------------------------------------------------------------+
//| Neue Bar Handler                                                 |
//+------------------------------------------------------------------+
void OnNewBar()
{
   if(InpDebugMode)
      Print(">>> Neue Bar erkannt <<<");

   // Pending Breakouts validieren (auf Close-Basis)
   ValidatePendingBreakouts();

   // Neue Swings erkennen
   DetectNewSwings();

   //+------------------------------------------------------------------+
   //| v1.2.1: DUAL-RENDERING - Mikro + Makro separat                  |
   //+------------------------------------------------------------------+
   g_swingRenderer.RenderMicroSwings();
   g_swingRenderer.RenderMacroSwings();
}

//+------------------------------------------------------------------+
//| Initiale Swings erkennen                                         |
//+------------------------------------------------------------------+
void DetectInitialSwings()
{
   int bars = Bars(_Symbol, PERIOD_CURRENT);
   int lookback = MathMin(InpSwingLookback * 10, bars - 1);

   // Einfache Swing-Erkennung basierend auf lokalen Extrema
   for(int i = lookback; i > InpSwingLookback; i--)
   {
      if(IsSwingHigh(i, InpSwingLookback))
      {
         double price = iHigh(_Symbol, PERIOD_CURRENT, i);
         datetime time = iTime(_Symbol, PERIOD_CURRENT, i);

         // Makro-Swings alle 5 Swings (vereinfachte Logik)
         bool isMacro = (g_swingRenderer.GetSwingCount(false) % 5 == 0);
         g_swingRenderer.AddSwing(time, price, true, isMacro);
      }

      if(IsSwingLow(i, InpSwingLookback))
      {
         double price = iLow(_Symbol, PERIOD_CURRENT, i);
         datetime time = iTime(_Symbol, PERIOD_CURRENT, i);

         bool isMacro = (g_swingRenderer.GetSwingCount(false) % 5 == 0);
         g_swingRenderer.AddSwing(time, price, false, isMacro);
      }
   }

   //+------------------------------------------------------------------+
   //| v1.2.1: DUAL-RENDERING bei Initialisierung                      |
   //+------------------------------------------------------------------+
   g_swingRenderer.RenderMicroSwings();
   g_swingRenderer.RenderMacroSwings();

   Print(StringFormat("Initiale Swings erkannt: %d Mikro, %d Makro",
         g_swingRenderer.GetSwingCount(false) - g_swingRenderer.GetSwingCount(true),
         g_swingRenderer.GetSwingCount(true)));
}

//+------------------------------------------------------------------+
//| Neue Swings erkennen                                             |
//+------------------------------------------------------------------+
void DetectNewSwings()
{
   // Prüfen ob neuer Swing an Position [lookback]
   int checkBar = InpSwingLookback;

   if(IsSwingHigh(checkBar, InpSwingLookback))
   {
      double price = iHigh(_Symbol, PERIOD_CURRENT, checkBar);
      datetime time = iTime(_Symbol, PERIOD_CURRENT, checkBar);

      // Makro-Swing Logik (vereinfacht: jeder 5. Swing)
      bool isMacro = (g_swingRenderer.GetSwingCount(false) % 5 == 0);
      int swingId = g_swingRenderer.AddSwing(time, price, true, isMacro);

      if(InpDebugMode)
         Print(StringFormat("Neuer Swing High erkannt: %.5f @ %s (%s)",
               price, TimeToString(time), isMacro ? "MAKRO" : "Mikro"));

      // Zone für Swing High erstellen
      double zoneLow = price - (price * 0.001);  // 0.1% Zone-Tiefe
      g_zoneManager.AddZone(price, zoneLow, time, isMacro);
   }

   if(IsSwingLow(checkBar, InpSwingLookback))
   {
      double price = iLow(_Symbol, PERIOD_CURRENT, checkBar);
      datetime time = iTime(_Symbol, PERIOD_CURRENT, checkBar);

      bool isMacro = (g_swingRenderer.GetSwingCount(false) % 5 == 0);
      int swingId = g_swingRenderer.AddSwing(time, price, false, isMacro);

      if(InpDebugMode)
         Print(StringFormat("Neuer Swing Low erkannt: %.5f @ %s (%s)",
               price, TimeToString(time), isMacro ? "MAKRO" : "Mikro"));

      // Zone für Swing Low erstellen
      double zoneHigh = price + (price * 0.001);
      g_zoneManager.AddZone(zoneHigh, price, time, isMacro);
   }
}

//+------------------------------------------------------------------+
//| Zone-Breakouts prüfen (OnTick)                                   |
//| v1.2.1: macroTrend wird hier SOFORT auf PENDING gesetzt          |
//+------------------------------------------------------------------+
void CheckZoneBreakouts()
{
   double currentPrice = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   // Alle aktiven Zonen durchgehen
   for(int i = 1; i <= g_zoneManager.GetActiveZoneCount() + 10; i++)
   {
      SZone* zone = g_zoneManager.GetZone(i);
      if(zone == NULL || zone.state != ZONE_STATE_ACTIVE)
         continue;

      // Breakout-Erkennung
      bool breakUp = (currentPrice > zone.priceHigh);
      bool breakDown = (currentPrice < zone.priceLow);

      if(breakUp || breakDown)
      {
         //+------------------------------------------------------------------+
         //| v1.2.1 FIX: TransitionZoneToBreakout setzt macroTrend SOFORT    |
         //| auf PENDING (bei CHoCH/Violation)                               |
         //+------------------------------------------------------------------+
         if(g_zoneManager.TransitionZoneToBreakout(zone.id, currentPrice,
                                                    breakUp, zone.isMacroZone))
         {
            if(InpDebugMode)
            {
               string trendState = "";
               if(zone.isMacroZone)
                  trendState = TrendStateToString(g_zoneManager.GetMacroTrend());
               else
                  trendState = TrendStateToString(g_zoneManager.GetMicroTrend());

               Print(StringFormat("Zone #%d Breakout! Preis: %.5f | Richtung: %s | Trend: %s",
                     zone.id, currentPrice, breakUp ? "UP" : "DOWN", trendState));
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Pending Breakouts validieren (OnClose)                           |
//| v1.2.1: Validierung + Fakeout-Rollback                           |
//+------------------------------------------------------------------+
void ValidatePendingBreakouts()
{
   double closePrice = iClose(_Symbol, PERIOD_CURRENT, 1);  // Vorherige Bar Close

   for(int i = 1; i <= g_zoneManager.GetActiveZoneCount() + 10; i++)
   {
      SZone* zone = g_zoneManager.GetZone(i);
      if(zone == NULL || zone.state != ZONE_STATE_BREAKOUT)
         continue;

      //+------------------------------------------------------------------+
      //| v1.2.1: ValidateZoneBreakoutOnClose                              |
      //| - Bei Fakeout: Rollback zu trendBeforeBreak                      |
      //| - Bei Bestätigung: Finaler Trend wird gesetzt                    |
      //+------------------------------------------------------------------+
      bool validated = g_zoneManager.ValidateZoneBreakoutOnClose(zone.id, closePrice);

      if(InpDebugMode)
      {
         if(validated)
            Print(StringFormat("Zone #%d: Breakout BESTÄTIGT auf Close %.5f", zone.id, closePrice));
         else
            Print(StringFormat("Zone #%d: FAKEOUT - Trend zurückgesetzt!", zone.id));
      }
   }
}

//+------------------------------------------------------------------+
//| Swing High Erkennung                                             |
//+------------------------------------------------------------------+
bool IsSwingHigh(int bar, int lookback)
{
   double high = iHigh(_Symbol, PERIOD_CURRENT, bar);

   // Prüfen ob höchster Punkt in Range
   for(int i = bar - lookback; i <= bar + lookback; i++)
   {
      if(i < 0 || i == bar) continue;
      if(iHigh(_Symbol, PERIOD_CURRENT, i) >= high)
         return false;
   }
   return true;
}

//+------------------------------------------------------------------+
//| Swing Low Erkennung                                              |
//+------------------------------------------------------------------+
bool IsSwingLow(int bar, int lookback)
{
   double low = iLow(_Symbol, PERIOD_CURRENT, bar);

   // Prüfen ob tiefster Punkt in Range
   for(int i = bar - lookback; i <= bar + lookback; i++)
   {
      if(i < 0 || i == bar) continue;
      if(iLow(_Symbol, PERIOD_CURRENT, i) <= low)
         return false;
   }
   return true;
}

//+------------------------------------------------------------------+
//| Trend-State zu String                                            |
//+------------------------------------------------------------------+
string TrendStateToString(ENUM_TREND_STATE state)
{
   switch(state)
   {
      case TREND_BULLISH: return "BULLISH";
      case TREND_BEARISH: return "BEARISH";
      case TREND_PENDING: return "PENDING";
      default: return "UNKNOWN";
   }
}
//+------------------------------------------------------------------+
