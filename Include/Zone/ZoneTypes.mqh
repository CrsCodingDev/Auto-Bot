//+------------------------------------------------------------------+
//|                                                    ZoneTypes.mqh |
//|                                         Auto-Bot Trading System  |
//|                                              v1.2.1 - Zone Fix   |
//+------------------------------------------------------------------+
#ifndef ZONE_TYPES_MQH
#define ZONE_TYPES_MQH

//+------------------------------------------------------------------+
//| Zone State Enumeration                                           |
//+------------------------------------------------------------------+
enum ENUM_ZONE_STATE
{
   ZONE_STATE_ACTIVE = 0,        // Zone aktiv, wartet auf Reaktion
   ZONE_STATE_BREAKOUT = 1,      // Zone wird gerade gebrochen
   ZONE_STATE_VALIDATED = 2,     // Breakout per Close bestätigt
   ZONE_STATE_FAKEOUT = 3,       // Breakout war Fakeout
   ZONE_STATE_EXHAUSTED = 4      // Zone erschöpft/invalidiert
};

//+------------------------------------------------------------------+
//| Trend State Enumeration                                          |
//+------------------------------------------------------------------+
enum ENUM_TREND_STATE
{
   TREND_BULLISH = 1,            // Aufwärtstrend
   TREND_BEARISH = -1,           // Abwärtstrend
   TREND_PENDING = 0             // Trend wechselt gerade (CHoCH)
};

//+------------------------------------------------------------------+
//| Breakout Type Enumeration                                        |
//+------------------------------------------------------------------+
enum ENUM_BREAKOUT_TYPE
{
   BREAKOUT_NONE = 0,            // Kein Breakout
   BREAKOUT_BOS = 1,             // Break of Structure (Continuation)
   BREAKOUT_CHOCH = 2,           // Change of Character (Reversal)
   BREAKOUT_EXPANSION = 3        // Trend-Erweiterung
};

//+------------------------------------------------------------------+
//| Zone Structure                                                   |
//+------------------------------------------------------------------+
struct SZone
{
   int               id;                    // Eindeutige Zone-ID
   datetime          timeStart;             // Startzeit der Zone
   datetime          timeEnd;               // Endzeit (0 = noch aktiv)
   double            priceHigh;             // Obere Grenze
   double            priceLow;              // Untere Grenze
   ENUM_ZONE_STATE   state;                 // Aktueller Zustand
   ENUM_TREND_STATE  trendDirection;        // Trend-Richtung der Zone
   ENUM_TREND_STATE  trendBeforeBreak;      // Trend VOR dem Breakout (für Rollback)
   ENUM_BREAKOUT_TYPE breakoutType;         // Art des Breakouts
   bool              isMacroZone;           // Ist Makro-Ebene Zone
   datetime          breakoutTime;          // Zeitpunkt des Breakouts
   double            breakoutPrice;         // Preis beim Breakout

   // Konstruktor
   void Init()
   {
      id = 0;
      timeStart = 0;
      timeEnd = 0;
      priceHigh = 0;
      priceLow = 0;
      state = ZONE_STATE_ACTIVE;
      trendDirection = TREND_PENDING;
      trendBeforeBreak = TREND_PENDING;
      breakoutType = BREAKOUT_NONE;
      isMacroZone = false;
      breakoutTime = 0;
      breakoutPrice = 0;
   }
};

//+------------------------------------------------------------------+
//| Swing Point Structure                                            |
//+------------------------------------------------------------------+
struct SSwingPoint
{
   int               id;                    // Swing ID
   datetime          time;                  // Zeit des Swing-Punkts
   double            price;                 // Preis des Swing-Punkts
   bool              isHigh;                // true = Swing High, false = Swing Low
   bool              isMacroSwing;          // Makro-Swing (größere Zeitebene)
   bool              isValid;               // Noch gültig/nicht gebrochen

   void Init()
   {
      id = 0;
      time = 0;
      price = 0;
      isHigh = false;
      isMacroSwing = false;
      isValid = true;
   }
};

#endif // ZONE_TYPES_MQH
