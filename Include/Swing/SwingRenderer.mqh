//+------------------------------------------------------------------+
//|                                                 SwingRenderer.mqh |
//|                                         Auto-Bot Trading System  |
//|                                              v1.2.1 - Zone Fix   |
//+------------------------------------------------------------------+
#ifndef SWING_RENDERER_MQH
#define SWING_RENDERER_MQH

#include "../Zone/ZoneTypes.mqh"

//+------------------------------------------------------------------+
//| Swing Renderer Konfiguration                                     |
//+------------------------------------------------------------------+
#define MICRO_SWING_FONT_SIZE    8      // Mikro-Swing Schriftgröße
#define MACRO_SWING_FONT_SIZE    10     // Makro-Swing Schriftgröße (größer)
#define MICRO_SWING_MARKER       "H/L" // Mikro-Swing Marker (Standard)
#define MACRO_SWING_MARKER       "◆"   // Makro-Swing Karo-Marker

//+------------------------------------------------------------------+
//| Swing Renderer Class                                             |
//| v1.2.1 NEU: isMacroSwing Parameter für UpdateSwings/RenderSwing  |
//+------------------------------------------------------------------+
class CSwingRenderer
{
private:
   string            m_prefix;                       // Objekt-Präfix
   SSwingPoint       m_microSwings[];                // Mikro-Swing Array
   SSwingPoint       m_macroSwings[];                // Makro-Swing Array
   int               m_microSwingCount;              // Anzahl Mikro-Swings
   int               m_macroSwingCount;              // Anzahl Makro-Swings
   int               m_lastRenderedMicroSwingCount;  // Letzter gerendeter Mikro-Count
   int               m_lastRenderedMacroSwingCount;  // v1.2.1 NEU: Separater Makro-Zähler
   color             m_highColor;                    // Farbe für Highs
   color             m_lowColor;                     // Farbe für Lows
   color             m_macroHighColor;               // Farbe für Makro-Highs
   color             m_macroLowColor;                // Farbe für Makro-Lows
   bool              m_debugMode;                    // Debug-Ausgaben

   // Private Hilfsmethoden
   string            GetObjectName(int swingId, bool isMacro);
   void              LogDebug(string message);

public:
                     CSwingRenderer();
                    ~CSwingRenderer();

   // Initialisierung
   bool              Init(string prefix, color highCol = clrLime, color lowCol = clrRed,
                          color macroHighCol = clrAqua, color macroLowCol = clrMagenta,
                          bool debug = false);

   // Swing-Verwaltung
   int               AddSwing(datetime time, double price, bool isHigh, bool isMacroSwing = false);
   void              ClearSwings(bool macroOnly = false);
   int               GetSwingCount(bool macroOnly = false);

   //+------------------------------------------------------------------+
   //| v1.2.1 NEU: UpdateSwings mit isMacroSwing Parameter             |
   //| Aktualisiert nur Mikro- ODER Makro-Swings                       |
   //+------------------------------------------------------------------+
   void              UpdateSwings(const SSwingPoint &swings[], int count, bool isMacroSwing = false);

   //+------------------------------------------------------------------+
   //| v1.2.1 NEU: RenderSingleSwing mit isMacroSwing Parameter        |
   //| Rendert einzelnen Swing mit Makro-spezifischen Eigenschaften    |
   //| - Makro: Karo-Marker (◆) und größere Schrift (10pt)             |
   //| - Mikro: Standard H/L Marker (8pt)                              |
   //+------------------------------------------------------------------+
   void              RenderSingleSwing(const SSwingPoint &swing, bool isMacroSwing = false);

   // Render-Funktionen
   void              RenderAllSwings();
   void              RenderMicroSwings();
   void              RenderMacroSwings();

   // Cleanup
   void              DeleteAllObjects();
};

//+------------------------------------------------------------------+
//| Konstruktor                                                      |
//+------------------------------------------------------------------+
CSwingRenderer::CSwingRenderer()
{
   m_prefix = "SwingRender_";
   m_microSwingCount = 0;
   m_macroSwingCount = 0;
   m_lastRenderedMicroSwingCount = 0;
   m_lastRenderedMacroSwingCount = 0;
   m_highColor = clrLime;
   m_lowColor = clrRed;
   m_macroHighColor = clrAqua;
   m_macroLowColor = clrMagenta;
   m_debugMode = false;
}

//+------------------------------------------------------------------+
//| Destruktor                                                       |
//+------------------------------------------------------------------+
CSwingRenderer::~CSwingRenderer()
{
   DeleteAllObjects();
   ArrayFree(m_microSwings);
   ArrayFree(m_macroSwings);
}

//+------------------------------------------------------------------+
//| Initialisierung                                                  |
//+------------------------------------------------------------------+
bool CSwingRenderer::Init(string prefix, color highCol, color lowCol,
                          color macroHighCol, color macroLowCol, bool debug)
{
   m_prefix = prefix;
   m_highColor = highCol;
   m_lowColor = lowCol;
   m_macroHighColor = macroHighCol;
   m_macroLowColor = macroLowCol;
   m_debugMode = debug;

   ArrayResize(m_microSwings, 0);
   ArrayResize(m_macroSwings, 0);
   m_microSwingCount = 0;
   m_macroSwingCount = 0;
   m_lastRenderedMicroSwingCount = 0;
   m_lastRenderedMacroSwingCount = 0;

   LogDebug("SwingRenderer initialisiert mit Präfix: " + prefix);
   return true;
}

//+------------------------------------------------------------------+
//| Debug-Ausgabe                                                    |
//+------------------------------------------------------------------+
void CSwingRenderer::LogDebug(string message)
{
   if(m_debugMode)
      Print("[SwingRenderer] ", message);
}

//+------------------------------------------------------------------+
//| Objekt-Name generieren                                           |
//+------------------------------------------------------------------+
string CSwingRenderer::GetObjectName(int swingId, bool isMacro)
{
   return m_prefix + (isMacro ? "MACRO_" : "MICRO_") + IntegerToString(swingId);
}

//+------------------------------------------------------------------+
//| Swing hinzufügen                                                 |
//+------------------------------------------------------------------+
int CSwingRenderer::AddSwing(datetime time, double price, bool isHigh, bool isMacroSwing)
{
   SSwingPoint newSwing;
   newSwing.Init();
   newSwing.time = time;
   newSwing.price = price;
   newSwing.isHigh = isHigh;
   newSwing.isMacroSwing = isMacroSwing;
   newSwing.isValid = true;

   if(isMacroSwing)
   {
      newSwing.id = m_macroSwingCount + 1;
      ArrayResize(m_macroSwings, m_macroSwingCount + 1);
      m_macroSwings[m_macroSwingCount] = newSwing;
      m_macroSwingCount++;
      LogDebug(StringFormat("Makro-Swing #%d hinzugefügt: %s @ %.5f",
               newSwing.id, isHigh ? "HIGH" : "LOW", price));
   }
   else
   {
      newSwing.id = m_microSwingCount + 1;
      ArrayResize(m_microSwings, m_microSwingCount + 1);
      m_microSwings[m_microSwingCount] = newSwing;
      m_microSwingCount++;
      LogDebug(StringFormat("Mikro-Swing #%d hinzugefügt: %s @ %.5f",
               newSwing.id, isHigh ? "HIGH" : "LOW", price));
   }

   return newSwing.id;
}

//+------------------------------------------------------------------+
//| Swings löschen                                                   |
//+------------------------------------------------------------------+
void CSwingRenderer::ClearSwings(bool macroOnly)
{
   if(macroOnly)
   {
      ArrayResize(m_macroSwings, 0);
      m_macroSwingCount = 0;
      m_lastRenderedMacroSwingCount = 0;
   }
   else
   {
      ArrayResize(m_microSwings, 0);
      ArrayResize(m_macroSwings, 0);
      m_microSwingCount = 0;
      m_macroSwingCount = 0;
      m_lastRenderedMicroSwingCount = 0;
      m_lastRenderedMacroSwingCount = 0;
   }
}

//+------------------------------------------------------------------+
//| Swing-Anzahl abrufen                                             |
//+------------------------------------------------------------------+
int CSwingRenderer::GetSwingCount(bool macroOnly)
{
   if(macroOnly)
      return m_macroSwingCount;
   return m_microSwingCount + m_macroSwingCount;
}

//+------------------------------------------------------------------+
//| v1.2.1 NEU: UpdateSwings - Aktualisiert Swing-Array              |
//| Parameter isMacroSwing: Unterscheidet Mikro/Makro-Updates        |
//+------------------------------------------------------------------+
void CSwingRenderer::UpdateSwings(const SSwingPoint &swings[], int count, bool isMacroSwing)
{
   if(isMacroSwing)
   {
      // Makro-Swings aktualisieren
      ArrayResize(m_macroSwings, count);
      for(int i = 0; i < count; i++)
      {
         m_macroSwings[i] = swings[i];
         m_macroSwings[i].isMacroSwing = true;  // Sicherstellen dass Flag gesetzt ist
      }
      m_macroSwingCount = count;
      LogDebug(StringFormat("Makro-Swings aktualisiert: %d Swings", count));
   }
   else
   {
      // Mikro-Swings aktualisieren
      ArrayResize(m_microSwings, count);
      for(int i = 0; i < count; i++)
      {
         m_microSwings[i] = swings[i];
         m_microSwings[i].isMacroSwing = false;
      }
      m_microSwingCount = count;
      LogDebug(StringFormat("Mikro-Swings aktualisiert: %d Swings", count));
   }
}

//+------------------------------------------------------------------+
//| v1.2.1 NEU: RenderSingleSwing mit Makro-Unterscheidung           |
//| Makro-Swings: Karo-Marker (◆), größere Schrift (10pt)            |
//| Mikro-Swings: Standard H/L, kleinere Schrift (8pt)               |
//+------------------------------------------------------------------+
void CSwingRenderer::RenderSingleSwing(const SSwingPoint &swing, bool isMacroSwing)
{
   string objName = GetObjectName(swing.id, isMacroSwing);

   // Altes Objekt löschen falls vorhanden
   ObjectDelete(0, objName);

   // Farbe und Font basierend auf Swing-Typ
   color swingColor;
   int fontSize;
   string markerText;

   if(isMacroSwing)
   {
      // Makro-Swing: Karo-Marker, größere Schrift
      swingColor = swing.isHigh ? m_macroHighColor : m_macroLowColor;
      fontSize = MACRO_SWING_FONT_SIZE;
      markerText = MACRO_SWING_MARKER;
   }
   else
   {
      // Mikro-Swing: Standard-Marker, kleinere Schrift
      swingColor = swing.isHigh ? m_highColor : m_lowColor;
      fontSize = MICRO_SWING_FONT_SIZE;
      markerText = swing.isHigh ? "H" : "L";
   }

   // Text-Objekt erstellen
   if(ObjectCreate(0, objName, OBJ_TEXT, 0, swing.time, swing.price))
   {
      ObjectSetString(0, objName, OBJPROP_TEXT, markerText);
      ObjectSetInteger(0, objName, OBJPROP_COLOR, swingColor);
      ObjectSetInteger(0, objName, OBJPROP_FONTSIZE, fontSize);
      ObjectSetString(0, objName, OBJPROP_FONT, "Arial Bold");

      // Anchor-Punkt basierend auf High/Low
      if(swing.isHigh)
         ObjectSetInteger(0, objName, OBJPROP_ANCHOR, ANCHOR_LOWER);
      else
         ObjectSetInteger(0, objName, OBJPROP_ANCHOR, ANCHOR_UPPER);

      ObjectSetInteger(0, objName, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, objName, OBJPROP_HIDDEN, true);
   }
}

//+------------------------------------------------------------------+
//| Alle Swings rendern                                              |
//+------------------------------------------------------------------+
void CSwingRenderer::RenderAllSwings()
{
   RenderMicroSwings();
   RenderMacroSwings();
}

//+------------------------------------------------------------------+
//| Nur Mikro-Swings rendern                                         |
//+------------------------------------------------------------------+
void CSwingRenderer::RenderMicroSwings()
{
   // Nur neue Swings rendern (inkrementell)
   for(int i = m_lastRenderedMicroSwingCount; i < m_microSwingCount; i++)
   {
      RenderSingleSwing(m_microSwings[i], false);
   }
   m_lastRenderedMicroSwingCount = m_microSwingCount;

   LogDebug(StringFormat("Mikro-Swings gerendert: %d total", m_microSwingCount));
}

//+------------------------------------------------------------------+
//| v1.2.1 NEU: Nur Makro-Swings rendern (separater Zähler)          |
//+------------------------------------------------------------------+
void CSwingRenderer::RenderMacroSwings()
{
   // Nur neue Makro-Swings rendern (inkrementell)
   // v1.2.1: Verwendet separaten m_lastRenderedMacroSwingCount
   for(int i = m_lastRenderedMacroSwingCount; i < m_macroSwingCount; i++)
   {
      RenderSingleSwing(m_macroSwings[i], true);
   }
   m_lastRenderedMacroSwingCount = m_macroSwingCount;

   LogDebug(StringFormat("Makro-Swings gerendert: %d total", m_macroSwingCount));
}

//+------------------------------------------------------------------+
//| Alle Objekte löschen                                             |
//+------------------------------------------------------------------+
void CSwingRenderer::DeleteAllObjects()
{
   // Mikro-Objekte löschen
   for(int i = 0; i < m_microSwingCount; i++)
   {
      string objName = GetObjectName(m_microSwings[i].id, false);
      ObjectDelete(0, objName);
   }

   // Makro-Objekte löschen
   for(int i = 0; i < m_macroSwingCount; i++)
   {
      string objName = GetObjectName(m_macroSwings[i].id, true);
      ObjectDelete(0, objName);
   }

   m_lastRenderedMicroSwingCount = 0;
   m_lastRenderedMacroSwingCount = 0;

   LogDebug("Alle Swing-Objekte gelöscht");
}

#endif // SWING_RENDERER_MQH
