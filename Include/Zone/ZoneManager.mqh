//+------------------------------------------------------------------+
//|                                                  ZoneManager.mqh |
//|                                         Auto-Bot Trading System  |
//|                                              v1.2.1 - Zone Fix   |
//+------------------------------------------------------------------+
#ifndef ZONE_MANAGER_MQH
#define ZONE_MANAGER_MQH

#include "ZoneTypes.mqh"

//+------------------------------------------------------------------+
//| Zone Manager Class                                               |
//| Verwaltet Zonen und Trend-Übergänge                              |
//+------------------------------------------------------------------+
class CZoneManager
{
private:
   SZone             m_zones[];              // Array aller Zonen
   int               m_zoneCount;            // Anzahl aktiver Zonen
   ENUM_TREND_STATE  m_microTrend;           // Aktueller Mikro-Trend
   ENUM_TREND_STATE  m_macroTrend;           // Aktueller Makro-Trend
   ENUM_TREND_STATE  m_trendBeforeBreak;     // Trend vor dem aktuellen Breakout
   string            m_symbol;               // Trading Symbol
   ENUM_TIMEFRAMES   m_timeframe;            // Timeframe
   bool              m_debugMode;            // Debug-Ausgaben aktivieren

   // Hilfsmethoden
   bool              IsContinuation(ENUM_TREND_STATE currentTrend, bool isBreakUp);
   void              LogDebug(string message);

public:
                     CZoneManager();
                    ~CZoneManager();

   // Initialisierung
   bool              Init(string symbol, ENUM_TIMEFRAMES tf, bool debug = false);

   // Zone-Operationen
   int               AddZone(double high, double low, datetime time, bool isMacro = false);
   bool              RemoveZone(int id);
   SZone*            GetZone(int id);
   int               GetActiveZoneCount();

   // Trend-Zugriff
   ENUM_TREND_STATE  GetMicroTrend()  { return m_microTrend; }
   ENUM_TREND_STATE  GetMacroTrend()  { return m_macroTrend; }
   void              SetMicroTrend(ENUM_TREND_STATE trend) { m_microTrend = trend; }
   void              SetMacroTrend(ENUM_TREND_STATE trend) { m_macroTrend = trend; }

   //+------------------------------------------------------------------+
   //| KERNFUNKTION: TransitionZoneToBreakout                          |
   //| v1.2.1 FIX: macroTrend wird SOFORT auf PENDING gesetzt          |
   //+------------------------------------------------------------------+
   bool              TransitionZoneToBreakout(int zoneId, double currentPrice,
                                               bool isBreakUp, bool isMacroLevel);

   //+------------------------------------------------------------------+
   //| KERNFUNKTION: ValidateZoneBreakoutOnClose                       |
   //| v1.2.1 FIX: Nur noch Validierung + Fakeout-Rollback             |
   //+------------------------------------------------------------------+
   bool              ValidateZoneBreakoutOnClose(int zoneId, double closePrice);
};

//+------------------------------------------------------------------+
//| Konstruktor                                                      |
//+------------------------------------------------------------------+
CZoneManager::CZoneManager()
{
   m_zoneCount = 0;
   m_microTrend = TREND_PENDING;
   m_macroTrend = TREND_PENDING;
   m_trendBeforeBreak = TREND_PENDING;
   m_debugMode = false;
}

//+------------------------------------------------------------------+
//| Destruktor                                                       |
//+------------------------------------------------------------------+
CZoneManager::~CZoneManager()
{
   ArrayFree(m_zones);
}

//+------------------------------------------------------------------+
//| Initialisierung                                                  |
//+------------------------------------------------------------------+
bool CZoneManager::Init(string symbol, ENUM_TIMEFRAMES tf, bool debug)
{
   m_symbol = symbol;
   m_timeframe = tf;
   m_debugMode = debug;

   ArrayResize(m_zones, 0);
   m_zoneCount = 0;

   LogDebug("ZoneManager initialisiert für " + symbol);
   return true;
}

//+------------------------------------------------------------------+
//| Debug-Ausgabe                                                    |
//+------------------------------------------------------------------+
void CZoneManager::LogDebug(string message)
{
   if(m_debugMode)
      Print("[ZoneManager] ", message);
}

//+------------------------------------------------------------------+
//| Prüft ob Breakout eine Trend-Fortsetzung ist (BOS)               |
//| Returns: true = BOS (Continuation), false = CHoCH (Violation)    |
//+------------------------------------------------------------------+
bool CZoneManager::IsContinuation(ENUM_TREND_STATE currentTrend, bool isBreakUp)
{
   // BOS: Trend und Breakout-Richtung stimmen überein
   // CHoCH: Trend und Breakout-Richtung sind entgegengesetzt

   if(currentTrend == TREND_PENDING)
      return false;  // Bei PENDING ist jeder Break eine Violation

   if(currentTrend == TREND_BULLISH && isBreakUp)
      return true;   // Bullish + Break Up = BOS

   if(currentTrend == TREND_BEARISH && !isBreakUp)
      return true;   // Bearish + Break Down = BOS

   return false;     // Sonst CHoCH/Violation
}

//+------------------------------------------------------------------+
//| Zone hinzufügen                                                  |
//+------------------------------------------------------------------+
int CZoneManager::AddZone(double high, double low, datetime time, bool isMacro)
{
   int newId = m_zoneCount + 1;

   ArrayResize(m_zones, m_zoneCount + 1);

   m_zones[m_zoneCount].Init();
   m_zones[m_zoneCount].id = newId;
   m_zones[m_zoneCount].timeStart = time;
   m_zones[m_zoneCount].priceHigh = high;
   m_zones[m_zoneCount].priceLow = low;
   m_zones[m_zoneCount].isMacroZone = isMacro;
   m_zones[m_zoneCount].state = ZONE_STATE_ACTIVE;

   m_zoneCount++;

   LogDebug(StringFormat("Zone #%d hinzugefügt: %.5f - %.5f (Macro: %s)",
            newId, low, high, isMacro ? "Ja" : "Nein"));

   return newId;
}

//+------------------------------------------------------------------+
//| Zone entfernen                                                   |
//+------------------------------------------------------------------+
bool CZoneManager::RemoveZone(int id)
{
   for(int i = 0; i < m_zoneCount; i++)
   {
      if(m_zones[i].id == id)
      {
         // Zone aus Array entfernen
         for(int j = i; j < m_zoneCount - 1; j++)
            m_zones[j] = m_zones[j + 1];

         ArrayResize(m_zones, m_zoneCount - 1);
         m_zoneCount--;

         LogDebug(StringFormat("Zone #%d entfernt", id));
         return true;
      }
   }
   return false;
}

//+------------------------------------------------------------------+
//| Zone per ID abrufen                                              |
//+------------------------------------------------------------------+
SZone* CZoneManager::GetZone(int id)
{
   for(int i = 0; i < m_zoneCount; i++)
   {
      if(m_zones[i].id == id)
         return GetPointer(m_zones[i]);
   }
   return NULL;
}

//+------------------------------------------------------------------+
//| Anzahl aktiver Zonen                                             |
//+------------------------------------------------------------------+
int CZoneManager::GetActiveZoneCount()
{
   int count = 0;
   for(int i = 0; i < m_zoneCount; i++)
   {
      if(m_zones[i].state == ZONE_STATE_ACTIVE ||
         m_zones[i].state == ZONE_STATE_BREAKOUT)
         count++;
   }
   return count;
}

//+------------------------------------------------------------------+
//| TransitionZoneToBreakout - v1.2.1 FIX                            |
//|                                                                  |
//| PROBLEM (vor v1.2.1):                                            |
//| - macroTrend wurde erst bei ValidateZoneBreakoutOnClose gesetzt  |
//| - Das war zu spät für OnTick-basierte Logik                      |
//| - Legacy-Code (Mikro-Ebene) setzte PENDING sofort                |
//|                                                                  |
//| LÖSUNG (v1.2.1):                                                 |
//| - macroTrend wird SOFORT auf PENDING gesetzt (wie Legacy Mikro)  |
//| - Nur bei Violation (IsContinuation() == false)                  |
//| - BOS/Expansion: Trend bleibt unverändert                        |
//|                                                                  |
//| State-Wechsel Mapping:                                           |
//| - BoS Mikro: Kein PENDING                                        |
//| - CHoCH Mikro: PENDING                                           |
//| - BoS Makro (IsContinuation): Kein PENDING                       |
//| - CHoCH Makro (Violation): PENDING                               |
//+------------------------------------------------------------------+
bool CZoneManager::TransitionZoneToBreakout(int zoneId, double currentPrice,
                                             bool isBreakUp, bool isMacroLevel)
{
   SZone* zone = GetZone(zoneId);
   if(zone == NULL)
   {
      LogDebug(StringFormat("TransitionToBreakout: Zone #%d nicht gefunden", zoneId));
      return false;
   }

   // Prüfen ob Zone bereits im Breakout ist
   if(zone.state != ZONE_STATE_ACTIVE)
   {
      LogDebug(StringFormat("TransitionToBreakout: Zone #%d nicht aktiv (State: %d)",
               zoneId, zone.state));
      return false;
   }

   // Aktuellen Trend für diese Ebene holen
   ENUM_TREND_STATE currentTrend = isMacroLevel ? m_macroTrend : m_microTrend;

   // Trend VOR dem Breakout speichern (für Fakeout-Rollback)
   zone.trendBeforeBreak = currentTrend;
   m_trendBeforeBreak = currentTrend;

   // Prüfen ob BOS (Continuation) oder CHoCH (Violation)
   bool isContinuation = IsContinuation(currentTrend, isBreakUp);

   // Breakout-Typ bestimmen
   if(isContinuation)
   {
      zone.breakoutType = BREAKOUT_BOS;
      LogDebug(StringFormat("Zone #%d: BOS erkannt (Trend-Fortsetzung) - %s",
               zoneId, isBreakUp ? "UP" : "DOWN"));
   }
   else
   {
      zone.breakoutType = BREAKOUT_CHOCH;
      LogDebug(StringFormat("Zone #%d: CHoCH erkannt (Trend-Wechsel) - %s",
               zoneId, isBreakUp ? "UP" : "DOWN"));
   }

   // Zone-State aktualisieren
   zone.state = ZONE_STATE_BREAKOUT;
   zone.breakoutTime = TimeCurrent();
   zone.breakoutPrice = currentPrice;

   //+------------------------------------------------------------------+
   //| v1.2.1 KERNFIX: macroTrend SOFORT auf PENDING setzen            |
   //| Nur bei CHoCH/Violation, NICHT bei BOS/Continuation             |
   //+------------------------------------------------------------------+
   if(!isContinuation)
   {
      // CHoCH erkannt - Trend wechselt zu PENDING
      if(isMacroLevel)
      {
         m_macroTrend = TREND_PENDING;
         LogDebug(StringFormat(">>> MACRO TREND -> PENDING (CHoCH Zone #%d) <<<", zoneId));
      }
      else
      {
         m_microTrend = TREND_PENDING;
         LogDebug(StringFormat(">>> MICRO TREND -> PENDING (CHoCH Zone #%d) <<<", zoneId));
      }
   }
   else
   {
      // BOS - Trend bleibt unverändert
      LogDebug(StringFormat("Trend bleibt unverändert (BOS Zone #%d)", zoneId));
   }

   return true;
}

//+------------------------------------------------------------------+
//| ValidateZoneBreakoutOnClose - v1.2.1 VEREINFACHT                 |
//|                                                                  |
//| ÄNDERUNGEN (v1.2.1):                                             |
//| - PENDING-Setzung ENTFERNT (jetzt in TransitionZoneToBreakout)   |
//| - NEU: Fakeout-Rollback zu trendBeforeBreak                      |
//| - Nur noch Debug-Ausgabe für Bestätigung                         |
//|                                                                  |
//| Diese Funktion wird bei Kerzen-Close aufgerufen um zu prüfen:    |
//| - Ist der Breakout bestätigt? -> VALIDATED State                 |
//| - Ist es ein Fakeout? -> FAKEOUT State + Trend-Rollback          |
//+------------------------------------------------------------------+
bool CZoneManager::ValidateZoneBreakoutOnClose(int zoneId, double closePrice)
{
   SZone* zone = GetZone(zoneId);
   if(zone == NULL)
   {
      LogDebug(StringFormat("ValidateBreakout: Zone #%d nicht gefunden", zoneId));
      return false;
   }

   // Nur Zonen im BREAKOUT-State validieren
   if(zone.state != ZONE_STATE_BREAKOUT)
   {
      LogDebug(StringFormat("ValidateBreakout: Zone #%d nicht im Breakout-State", zoneId));
      return false;
   }

   bool isMacro = zone.isMacroZone;
   bool breakoutConfirmed = false;

   // Prüfen ob Close außerhalb der Zone ist
   if(zone.breakoutPrice > zone.priceHigh)
   {
      // Breakout nach oben - Close muss über Zone sein
      breakoutConfirmed = (closePrice > zone.priceHigh);
   }
   else if(zone.breakoutPrice < zone.priceLow)
   {
      // Breakout nach unten - Close muss unter Zone sein
      breakoutConfirmed = (closePrice < zone.priceLow);
   }

   if(breakoutConfirmed)
   {
      //+------------------------------------------------------------------+
      //| BREAKOUT BESTÄTIGT                                               |
      //| Trend wurde bereits in TransitionZoneToBreakout gesetzt         |
      //| Hier nur State-Update und Logging                               |
      //+------------------------------------------------------------------+
      zone.state = ZONE_STATE_VALIDATED;
      zone.timeEnd = TimeCurrent();

      // Finalen Trend setzen basierend auf Breakout-Richtung
      ENUM_TREND_STATE newTrend = (closePrice > zone.priceHigh) ? TREND_BULLISH : TREND_BEARISH;

      if(isMacro)
      {
         m_macroTrend = newTrend;
         LogDebug(StringFormat("Zone #%d VALIDATED: Macro-Trend -> %s",
                  zoneId, newTrend == TREND_BULLISH ? "BULLISH" : "BEARISH"));
      }
      else
      {
         m_microTrend = newTrend;
         LogDebug(StringFormat("Zone #%d VALIDATED: Micro-Trend -> %s",
                  zoneId, newTrend == TREND_BULLISH ? "BULLISH" : "BEARISH"));
      }

      return true;
   }
   else
   {
      //+------------------------------------------------------------------+
      //| FAKEOUT ERKANNT - v1.2.1 NEU: Rollback zu trendBeforeBreak      |
      //+------------------------------------------------------------------+
      zone.state = ZONE_STATE_FAKEOUT;

      // Trend-Rollback: Zurück zum Trend VOR dem Breakout
      ENUM_TREND_STATE rollbackTrend = zone.trendBeforeBreak;

      if(isMacro)
      {
         m_macroTrend = rollbackTrend;
         LogDebug(StringFormat("Zone #%d FAKEOUT: Macro-Trend ROLLBACK -> %s",
                  zoneId,
                  rollbackTrend == TREND_BULLISH ? "BULLISH" :
                  rollbackTrend == TREND_BEARISH ? "BEARISH" : "PENDING"));
      }
      else
      {
         m_microTrend = rollbackTrend;
         LogDebug(StringFormat("Zone #%d FAKEOUT: Micro-Trend ROLLBACK -> %s",
                  zoneId,
                  rollbackTrend == TREND_BULLISH ? "BULLISH" :
                  rollbackTrend == TREND_BEARISH ? "BEARISH" : "PENDING"));
      }

      return false;
   }
}

#endif // ZONE_MANAGER_MQH
