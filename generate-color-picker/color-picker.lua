--[[ =====================================================================
     Layout 10 "Color Rows" - Komplett-Generator
     grandMA3 2.5.1.x  /  Show "BEN 3.3"
     Quelle: docs/layout-10-color-rows.md

     Baut aus einem leeren Layout 10 alles neu:
       1 tags     Sequenz-Tags 11-<ROWS> / 9200-<ROWS> / 9210-<ROWS> (Exklusivitaet)
       2 recipes  Preset 4.1..4.15 auf die Farbsequenzen der 6 Reihen
       3 cleanup  6820-6827, 6950, 7000-7013, 5074, 5061, MAtricks 99
       4 fixes    Fade/Delay INPUT: fehlende "Color Group*"-Zeile
       5 macros   alle Makros neu
       6 layout   Layout 10 loeschen und mit 148 Elementen neu bauen

     Rows: 6. Die Gruppe einer Reihe kommt aus Selector-Sequenz 2300+(r-1),
     die das Create-Selector-Plugin (Plugin 3) schreibt. Siehe unten.

     Phasen oben in RUN einzeln abschaltbar. Rueckgabe: Textbericht.

     =====================================================================
     WO DIE DOKU SICH WIDERSPRICHT (hier bewusst anders geloest)

     Der Kern: Abschnitt 12.5 schlaegt Sprungtabellen vor als
         Macro 7020.$X     -- Zeile $X in Makro 7020
     Abschnitt 1.4 sagt aber ausdruecklich: "Ein Sprung auf Zeile 2 fuehrt
     danach auch Zeile 3 aus." Eine 14-Zeilen-Tabelle wuerde also beim
     Sprung auf Zeile 5 die Zeilen 5..14 feuern - die letzte gewinnt, es
     kaeme immer Pink. Die beiden Abschnitte schliessen sich aus.

     Loesung hier: KEINE Zeilenspruenge, KEINE Arithmetik. Jedes Objekt,
     das einen Zustand setzt, schreibt seine eigene Dispatch-Makronummer
     in eine Variable; der Recall ruft nur noch `Macro $Var` bzw.
     `Go+ Sequence $Var` (Einzeiler, kein Durchlauf, kein Rechnen).

     Damit braucht der Recall auch keine 112 Farb-Sprungtabellen mehr -
     die Farbsequenznummer selbst wird gespeichert.

     =====================================================================
     WEITERE ABWEICHUNGEN VON DER DOKU

       A) "SelR<n>" heisst "SelRow_<n>". Abschnitt 10a: das Selector-
          Plugin schreibt per Elementname auf SelRow_<n> und GradR<n>.
       B) EIN GradR<n>-Button je Reihe (Geometrie 17 Elemente/Reihe)
          statt drei. Der Button macht direkt `Go+ Sequence <Gradient der Reihe>`.
       C) Settings ohne "$Act" als Zeilenindex (Durchlauf-Problem) und
          ohne 152 Tabellenmakros. Stattdessen $M1..$M8 mit Makronummern,
          und die 112 Farb-Sprungtabellen bleiben Einzeiler (siehe oben).
       D) RowG/RowRB werden nicht als 0..2 gespeichert, sondern direkt als
          Makronummer des zustaendigen Dispatch-Makros. Kein Rechnen.
       E) Die Farbsequenzen schreiben in Cue 3 eine zweite Anweisung
          (`RowC<r>` = Makronummer der Farbe), weil pro Cue nur eine
          Dispatch-Adresse mitkommen kann. Wird nach dem Schreiben
          zurueckgelesen; jeder Fehlschlag steht im Bericht.
       F) Fade/Delay-Stufen setzen ihre Active-Appearance selbst.
       G) Extremfall dieser Loesung: die Zustandsvariablen werden beim
          Recall-Sprung NICHT mitgeschrieben (der Dispatch-Makro kennt
          den Slot nicht). Ein Recall stellt also die richtige Optik her,
          laesst $RowC/$RowGSeq aber auf dem alten Wert. Wer danach einen
          Slot speichert, ohne vorher die Farben neu zu klicken, speichert
          den alten Zustand. Wenn das Pult es erlaubt, wird hier nachge-
          bessert; im Bericht steht, ob es noetig ist.
     ===================================================================== ]] --

local LAYOUT = 10
local LNAME  = "Color Rows"

-- Anzahl der Reihen im Picker. Der Selector laeuft ueber die Sequenzen
-- 2300..2305 (6 Stueck) aus dem Create-Selector-Plugin, die je einen Cue
-- pro getaggter Gruppe bekommen. Also 6 Reihen - nicht 8.
local ROWS   = 6

-- Selector-Sequenzen, aus denen die Reihe ihre Gruppe bezieht.
-- Reihenfolge = Reihe 1..ROWS. Diese Sequenzen werden NICHT von diesem
-- Skript geschrieben - das macht das Create-Selector-Plugin (Plugin 3).
local function SELECTOR(r) return 2300 + r - 1 end

local RUN             = {
  tags    = true,
  recipes = true,
  cleanup = true,
  fixes   = true,
  macros  = true,
  layout  = true,
}

-- ---------------------------------------------------------------- Tabellen
local COLORS          = { "White", "CTO", "Red", "Orange", "Yellow", "Fern Green", "Full Green",
  "Sea Green", "Cyan", "Lavender", "Blue", "Violet", "Magenta", "Pink" }
-- Appearance-Offset (2 = CTB wird uebersprungen)
local OFFSET          = { 0, 1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14 }
-- 18er-Bloecke der Farbsequenzen
local BASE            = { 0, 18, 36, 54, 72, 90, 108, 126 }
-- All-Picker-Makros in Farbreihenfolge (14, ohne CTB)
local ALLM            = { 5059, 5060, 5062, 5063, 5064, 5065, 5066, 5067, 5068, 5069, 5070, 5071, 5072, 5073 }

-- Appearance-Nummern der "All"-Reihe. WICHTIG: 5044 = CTB All wird
-- uebersprungen, weil es im Layout keinen CTB-Button gibt. Wer stumpf
-- 5042+i-1 rechnet, schiebt ab Red alles um eins nach hinten - CTB All
-- landet dann auf dem Red-Button und Pink faellt hinten raus.
local ALLAPPEARANCE   = {
  5042, -- White All
  5043, -- CTO All
  5045, -- Red All       (5044 = CTB All uebersprungen)
  5046, -- Orange All
  5047, -- Yellow All
  5048, -- Fern Green All
  5049, -- Full Green All
  5050, -- Sea Green All
  5051, -- Cyan All
  5052, -- Lavender All
  5053, -- Blue All
  5054, -- Violet All
  5055, -- Magenta All
  5056, -- Pink All
}

-- Appearance-Nummern der normalen Farbe (inaktiv) und ihrer Active-Variante.
-- Live geprueft: 5006+offset = "White".."Pink", 5024+offset = "... Active".
-- Die Gradient-Step-Picker benutzen dieselben Farben wie die Reihen, damit
-- man die Farbe sieht statt den Namen zu lesen.
local COLORAPPEARANCE = {}
local COLORACTIVE     = {}
for i, off in ipairs(OFFSET) do
  COLORAPPEARANCE[i] = 5006 + off
  COLORACTIVE[i]     = 5024 + off
end

local ACTION_GOPLUS, ACTION_GOTO = 3, 16

local function SEQ(r, i) return 5005 + BASE[r] + OFFSET[i] end
local function BLOCK_END(r) return 5005 + BASE[r] + 17 end

-- Gradient der Reihe: Sequenz 11..1<ROWS>. Traegt Appearance 4969 (Gradient)
-- und MAtricks 235+r-1 (Grad Phaser R<r>). Statisch UND als Phaser benutzt,
-- umgeschaltet ueber die Cue-Recipe (Preset 21.108/109).
local function GRADSEQ(r) return 10 + r end

-- Rainbow der Reihe: DER RGB-SLOT der Farbsequenzen, also
-- BASE+15 = 5020 / 5038 / 5056 / 5074 / 5092 / 5110. Live geprueft:
--   Seq 5020 "Color Group 1 RGB"  APPEARANCE = Appearance 5022 (Rainbow)
--   TAGS = "Color Group 1"  (also schon in der Exklusivitaet)
--   Cue 1 Part 1 APPEARANCE = Appearance 4998 (Rainbow On)
--   Recipe = [<gruppe>/16 'Rainbow']
-- Die frueheren 9200-9207 braucht es NICHT - die existieren im Show
-- ueberhaupt nicht (geprueft 2026-12-18).
local function RBSEQ(r) return 5005 + BASE[r] + 15 end

-- Phaser-Variante des Gradienten: dieselbe Sequenz GRADSEQ(r), nur mit den
-- Phaser-Presets in der Cue. Es gibt KEINE eigenen Phaser-Sequenzen im Show
-- (9210-9217 existieren nicht, geprueft).
local PHASER_PRESETS = { 108, 109 } -- Preset 21.108 / 21.109

-- MAtricks der Gradient-Reihen. Tragen XGroup/XWings/Speed fuer den Phaser.
-- Live geprueft: 235..242 = "Grad Phaser R1..R8", XGROUP=2, SPEEDFROMX=60.
local function GRADMAT(r) return 234 + r end

-- Presets, die den Verlauf ausmachen:
--   4.33 = Startfarbe (Step 1), 4.34 = Endfarbe (Step 2),
--   4.35 = der fertige Verlauf (wird von Seq 11..16 benutzt).
-- Der Verlauf besteht aus DREI Presets (von Ben am 2026-12-18 angelegt):
--   4.30 "Gradient Step 1"   -> Startfarbe
--   4.31 "Gradient Step 2"   -> Endfarbe
--   4.32 "Gradient"          -> PhaserRecipe, referenziert 4.30 und 4.31
--
-- WICHTIG: nur 4.30 und 4.31 werden beschrieben. 4.32 zieht die Werte
-- automatisch nach, weil seine PhaserRecipe als PRESET auf 4.30/4.31 zeigt
-- (live geprueft: 4.32.1.1.1.1 PRESET = Preset 4.30, 4.32.1.1.2.1 = 4.31).
-- Deshalb KEINE Kopie nach 4.32 - das war der Fehler, der den Verlauf
-- zerstoert hat.
local GRAD_STEP1, GRAD_STEP2, GRAD_RESULT = 30, 31, 32

-- Wellenformen. Die Form sitzt im PhaserRecipe von Preset 4.32 und wird
-- ueber SHAPE gesetzt (Syntax aus dem MA-Forum, live verifiziert):
--   Assign Shape <n> At Preset 4.32.1 Property "Shape"
-- Shape-Pool live geprueft: 1=Sine, 2=Linear, 3=Ramp Up, 7=Chase.
local FORM_SHAPES                         = { { "Sin", 1 }, { "Lin", 2 }, { "Chase", 7 }, { "Ramp", 3 } }
-- Der Form-Button im Layout oeffnet ein GOTO-MENUE auf Sequence 2370.
local CHASE_SEQ                           = 2370
local CHASE_SEQ                           = 2370

-- Toggle-Makros fuer XGroup und XWings (global, wirken auf alle Reihen).
-- 6955..6958, live geprueft frei (6950 StoreTbl wird geloescht).
local XGROUP_MAC                          = { 6955, 6956 } -- [1] = XGroup 0, [2] = XGroup 2
local XWINGS_MAC                          = { 6957, 6958 } -- [1] = XWings 0, [2] = XWings 2
local XGROUP_APPEARANCE                   = { 5365, 5366 } -- "Color Phaser XGroup 0/2"
local XGROUP_ACTIVE                       = { 5383, 5384 } -- "... Active"
local XWINGS_APPEARANCE                   = { 5377, 5378 } -- "Color Phaser XWings 0/2"
local XWINGS_ACTIVE                       = { 5395, 5396 } -- "... Active"

-- Dispatch-Makros (Einzeiler, vom Recall ueber $Variablen gerufen)
-- Farbmakros: 7020 + (r-1)*14 + (i-1), je 1 Zeile "Go+ Sequence <sn>"
local function COLORDISP(r, i) return 7020 + (r - 1) * 14 + (i - 1) end
local function GRADDISP(r, mode) return 7140 + (r - 1) * 3 + (mode - 1) end -- 1 off 2 static 3 phaser
local function RBDISP(r, on) return 7170 + (r - 1) * 2 + (on and 1 or 0) end

-- ---------------------------------------------------------------- Werkzeug
local LOG, NMAC = {}, 0
local function log(f, ...) LOG[#LOG + 1] = string.format(f, ...) end
local function warn(f, ...) LOG[#LOG + 1] = "  !! " .. string.format(f, ...) end

local function Y()
  local ok, can = pcall(coroutine.isyieldable)
  if ok and can then pcall(coroutine.yield, 0) end
end

-- Get() kann am Pult alles zurueckgeben: Zahl, String, Tabelle, nil.
-- tonumber() auf alles ausser Zahl/String wirft "bad argument #1".
local function toNum(v)
  local t = type(v)
  if t == "number" then return v end
  if t == "string" then
    local n = tonumber(v)
    if n then return n end
    -- "3000" kann auch als "Cue 3" / "3.0" / "3000,000" kommen
    local d = v:match("%-?%d+%.?%d*")
    if d then return tonumber(d) end
    return nil
  end
  return nil
end

local function toStr(v)
  local t = type(v)
  if t == "string" then return v end
  if t == "number" or t == "boolean" then return tostring(v) end
  return nil
end

local function writeMacro(no, name, lines)
  Cmd(string.format('Delete Macro %d /nc', no)); Y()
  Cmd(string.format('Store Macro %d /nc', no)); Y()
  local ok, m = pcall(function() return DataPool().Macros[no] end)
  if not ok or not m then
    warn("Macro %d liess sich nicht anlegen", no); return nil
  end
  if name and name ~= "" then
    Cmd(string.format('Label Macro %d "%s" /nc', no, name)); Y()
  end
  local bad = 0
  for _, cmd in ipairs(lines) do
    local okA, l = pcall(function() return m:Acquire() end)
    if okA and l then
      local okS = pcall(function() l:Set('COMMAND', cmd) end)
      if not okS then
        bad = bad + 1; warn("Macro %d: Zeile %q nicht setzbar", no, cmd)
      end
    else
      bad = bad + 1; warn("Macro %d: Zeile %q nicht anlegbar", no, cmd)
    end
  end
  local okN, has = pcall(function() return m:Count() end)
  has = (okN and toNum(has)) or -1
  if has ~= #lines then warn("Macro %d: %d Zeilen statt %d", no, has, #lines) end
  NMAC = NMAC + 1
  return m
end

local function readMacro(no)
  local ok, m = pcall(function() return DataPool().Macros[no] end)
  if not ok or not m then return nil, nil end
  local t = {}
  local okN, n = pcall(function() return m:Count() end)
  if not okN or type(n) ~= "number" then return nil, nil end
  for i = 1, n do
    local okL, l = pcall(function() return m:Ptr(i) end)
    if okL and l then
      local okG, raw = pcall(function() return l:Get('COMMAND') end)
      t[#t + 1] = (okG and toStr(raw)) or ""
    end
  end
  local okName, raw = pcall(function() return m:Get('NAME') end)
  return t, (okName and toStr(raw)) or nil
end

-- Cue/Part suchen, ohne die Cue-Nummer zu parsen: das Pult liefert fuer
-- Get('NO') je nach Version Zahl, String, Tabelle oder nil. Wir suchen
-- stattdessen den Part, der eine bekannte Zeichenfolge enthaelt.
-- Rueckgabe: part, cueIndex, partIndex, anzahlParts
local function findPartWith(seq, needle)
  if not seq then return nil end
  local okCount, n = pcall(function() return seq:Count() end)
  if not okCount or type(n) ~= "number" then return nil end
  for i = 1, n do
    local okCue, cue = pcall(function() return seq:Ptr(i) end)
    if okCue and cue then
      local okPn, pn = pcall(function() return cue:Count() end)
      if okPn and type(pn) == "number" then
        for p = 1, pn do
          local okP, part = pcall(function() return cue:Ptr(p) end)
          if okP and part then
            local okG, raw = pcall(function() return part:Get('COMMAND') end)
            local cmd = okG and toStr(raw) or nil
            if cmd and cmd:find(needle, 1, true) then
              return part, i, p, pn
            end
          end
        end
      end
    end
  end
  return nil
end

-- Appearance am Layout-Element.
--
-- LIVE GEPRUEFT 2026-12-18 am Pult:
--
--  APPEARANCE="<Name>"   = Standard/erbt. Das Element hat keine eigene
--                         Appearance und zeigt die des Objekts. Bei einer
--                         Sequenz ist das die Sequenz-Appearance. Springt um.
--  APPEARANCE="#47E00088A" = feste Hex-Farbe, eingebrannt. Springt NIE um.
--
-- Der Pult setzt den Standard beim Anlegen selbst. Was ihn kaputt macht:
--   Assign Appearance "White" At Layout 10.19   -> schreibt Hex (eingebrannt)
--   Assign Appearance 5006 At Layout 10.19      -> laesst den Wert stehen
--   el:Set('APPEARANCE', 'White')               -> Selbst-Zeiger
--   el:Set('APPEARANCE', <Appearance-Handle>)   -> still, keine Wirkung
--
-- Im ganzen Show gibt es KEIN Layout-Element mit einer echten
-- Appearance-Referenz (nur Selbst-Zeiger und Hex) - Elemente koennen also
-- entweder erben oder eine feste Farbe tragen.
--
-- Deshalb:
--   Sequenz-Elemente: nichts tun. Der Standard bleibt, das Element erbt.
--   Macro-Elemente:   Makros fuehren keine Appearance, die brauchen die
--                     feste Farbe -> Assign Appearance.

-- Feste Farbe fuer Elemente, deren Objekt keine Appearance fuehren kann.
-- key ist die Appearance-Nummer (z.B. 5042) oder ein Name.
local function staticAppearance(el, key)
  local ok = pcall(function()
    Cmd(string.format('Assign Appearance %s At %s', tostring(key), el:ToAddr()))
  end)
  return ok
end

-- ================================================================ Hauptteil
local function main()
  -- ---------------------------------------------------------- 1) TAGS
  if RUN.tags then
    -- Rainbow = RGB-Slot (BASE+15). Der traegt das Reihen-Tag bereits
    -- (live geprueft), das Setzen ist also idempotent und schadet nicht.
    -- Fuer den Gradient (Seq 11..) ist es noetig.
    for r = 1, ROWS do
      local tag = string.format("Color Group %d", r)
      Cmd(string.format('Assign Tag "%s" At Sequence %d', tag, GRADSEQ(r)))
      Cmd(string.format('Assign Tag "%s" At Sequence %d', tag, RBSEQ(r)))
    end
    log("1) Tags gesetzt: Gradient 11-%d und Rainbow (RGB-Slot) %d-%d -> Color Group 1..%d",
      10 + ROWS, RBSEQ(1), RBSEQ(ROWS), ROWS)
  end

  -- ------------------------------------------------------- 2) RECIPES
  if RUN.recipes then
    for r = 1, ROWS do
      for i = 1, #COLORS do
        Cmd(string.format('Assign Preset 4.%d At Sequence %d Cue 1 Part 0.*',
          OFFSET[i] + 1, SEQ(r, i)))
      end
    end
    log("2) Recipes: %d Farbsequenzen auf Preset 4.1-4.15", ROWS * #COLORS)
  end

  -- ------------------------------------------------------- 3) CLEANUP
  if RUN.cleanup then
    local del = {}
    for no = 6820, 6827 do del[#del + 1] = no end
    del[#del + 1] = 6950
    for no = 7000, 7013 do del[#del + 1] = no end
    del[#del + 1] = 5074
    del[#del + 1] = 5061
    for _, no in ipairs(del) do
      Cmd(string.format('Delete Macro %d /nc', no)); Y()
    end
    Cmd('Delete MAtricks 99 /nc'); Y()
    log("3) Geloescht: Macro 6820-6827, 6950, 7000-7013, 5074, 5061, MAtricks 99")
  end

  -- --------------------------------------------------------- 4) FIXES
  if RUN.fixes then
    local function patch(no, anchor, newcmd)
      local lines, name = readMacro(no)
      if not lines then
        warn("Macro %d fehlt - Fix uebersprungen", no); return
      end
      for _, c in ipairs(lines) do
        if c == newcmd then
          log("   Macro %d hat die Zeile bereits", no); return
        end
      end
      local at
      for idx, c in ipairs(lines) do
        if c:find(anchor, 1, true) then
          at = idx; break
        end
      end
      if not at then
        warn("Macro %d: Anker %q nicht gefunden", no, anchor); return
      end
      table.insert(lines, at + 1, newcmd)
      writeMacro(no, name, lines)
      log("   Macro %d %q: Zeile hinter %d eingefuegt", no, tostring(name), at)
    end
    patch(6644, '"Color Group*" "FadetoX"',
      'Set MAtricks "Color Group*" "FadefromX" $FadeVal')
    patch(6654, '"Color Group*" "DelaytoX"',
      'Set MAtricks "Color Group*" "DelayfromX" $DelayVal')
    log("4) Fade/Delay INPUT wirkt jetzt auch auf die Farbsequenzen (6644/6654)")
  end

  -- -------------------------------------------------------- 5) MAKROS
  if RUN.macros then
    -- 5.1 All-Picker Farben
    -- Der Makro traegt seine Appearance selbst; das Layout-Element erbt sie
    -- (siehe 6.1). Deshalb wird hier Assign Appearance gesetzt -
    -- ALLAPPEARANCE[i] mit uebersprungenem CTB.
    for i = 1, #COLORS do
      local lines = {}
      for r = 1, ROWS do lines[#lines + 1] = string.format('Go+ Sequence %d', SEQ(r, i)) end
      writeMacro(ALLM[i], "All " .. COLORS[i], lines)
      Cmd(string.format('Assign Appearance %d At Macro %d', ALLAPPEARANCE[i], ALLM[i]))
      Y()
    end
    log("5.1 All-Picker Farben: 14 Makros (5059, 5060, 5062-5073), Appearance 5042ff ohne CTB")

    -- 5.2 All Color OFF
    do
      local lines = {}
      -- Die Farbbloecke enthalten auch den RGB-Slot (Rainbow), also ist der
      -- Rainbow damit schon aus. Zusaetzlich der Gradient.
      for r = 1, ROWS do
        lines[#lines + 1] = string.format('Off Sequence %d Thru %d', 5005 + BASE[r], BLOCK_END(r))
      end
      lines[#lines + 1] = string.format('Off Sequence 11 Thru %d', 10 + ROWS)
      writeMacro(5075, "All Color OFF", lines)
      Cmd(string.format('Assign Appearance %d At Macro %d', 5005, 5075)) -- All OFF
      log("5.2 All Color OFF (5075): %d Zeilen", #lines)
    end

    -- 5.3 Fade-Stufen 6640-6642 + INPUT 6644
    --
    -- Aufbau vom Original uebernommen (Macro 5077-5081 "Color XFade"),
    -- nur auf die MAtricks dieses Layouts umgesetzt:
    --   Original setzt "Color Group*" und "Color Gradient Group".
    --   "Color Gradient Group" (MAtricks 99) ist geloescht und wird nicht
    --   gebraucht - der Gradient laeuft ueber "Color Group*" mit.
    -- Die Active-Appearance traegt der Makro selbst: das Layout-Element
    -- zeigt auf das Makro und erbt dessen Appearance.
    do
      local FADE_APP    = { [0] = 5185, [1] = 5186, [2] = 5187, } -- Fade 0..2 Active
      local FADE_OFF    = { [0] = 5167, [1] = 5168, [2] = 5169, } -- Fade 0..2
      local FADE_IN     = 5189                                    -- Fade INPUT Active
      local FADE_IN_OFF = 5171

      for k = 0, 2 do
        writeMacro(6640 + k, string.format("XFade %d", k), {
          string.format('SetGlobalVariable "MAstart_ColorXFade" "%d"', k),
          'Set MAtricks "Color Group*" "FadefromX" $MAstart_ColorXFade',
          'Set MAtricks "Color Group*" "FadetoX" "None"',
          -- alle vier auf inaktiv, dann den gedrueckten auf aktiv
          string.format('Assign Appearance %d At Macro %d', FADE_OFF[0], 6640),
          string.format('Assign Appearance %d At Macro %d', FADE_OFF[1], 6641),
          string.format('Assign Appearance %d At Macro %d', FADE_OFF[2], 6642),
          string.format('Assign Appearance %d At Macro %d', FADE_APP[k], 6640 + k),
        })
        Cmd(string.format('Assign Appearance %d At Macro %d', FADE_OFF[k], 6640 + k))
      end

      -- INPUT: fragt einen Wert ab und schreibt ihn auf die Farb-MAtricks
      writeMacro(6644, "Fade INPUT", {
        'SetGlobalVariable "MAstart_ColorXFadeIn" (XFade Color)',
        'Set MAtricks "Color Group*" "FadefromX" $MAstart_ColorXFadeIn',
        'Set MAtricks "Color Group*" "FadetoX" "None"',
        string.format('Assign Appearance %d At Macro 6640', FADE_OFF[0]),
        string.format('Assign Appearance %d At Macro 6641', FADE_OFF[1]),
        string.format('Assign Appearance %d At Macro 6642', FADE_OFF[2]),
        string.format('Assign Appearance %d At Macro 6644', FADE_IN),
      })
      Cmd(string.format('Assign Appearance %d At Macro 6644', FADE_IN_OFF))
      log("5.3 Fade 6640-6644: nach Original 5077-5081, Active-Appearance inklusive")
    end

    -- 5.4 Delay-Stufen 6650-6652 + INPUT 6654 + Invert 6655
    -- Aufbau vom Original (Macro 5082-5088 "Color XDelay").
    do
      local DLY_APP     = { [0] = 5190, [1] = 5191, [2] = 5192, }
      local DLY_OFF     = { [0] = 5172, [1] = 5173, [2] = 5174, }
      local DLY_IN      = 5194 -- Delay INPUT Active
      local DLY_IN_OFF  = 5176
      local INV_OFF_APP = 5177 -- Delay Direction
      local INV_ON_APP  = 5195 -- Delay Direction Active
      local INV_OFF_A   = 5178 -- Delay Direction Invert (die andere Richtung)
      local INV_ON_A    = 5196 -- Delay Direction Invert Active

      local function delayCommon(k)
        return {
          string.format('SetGlobalVariable "MAstart_ColorXDelay" "%d"', k),
          'Set MAtricks "Color Group*" "DelayfromX" $MAstart_ColorXDelay',
          'Set MAtricks "Color Group*" "DelaytoX" "None"',
        }
      end

      for k = 0, 2 do
        local lines = delayCommon(k)
        for j = 0, 2 do
          lines[#lines + 1] = string.format('Assign Appearance %d At Macro %d', DLY_OFF[j], 6650 + j)
        end
        lines[#lines + 1] = string.format('Assign Appearance %d At Macro %d', DLY_APP[k], 6650 + k)
        writeMacro(6650 + k, string.format("XDelay %d", k), lines)
        Cmd(string.format('Assign Appearance %d At Macro %d', DLY_OFF[k], 6650 + k))
      end

      writeMacro(6654, "Delay INPUT", {
        'SetGlobalVariable "MAstart_ColorXDelayIn" (XDelay Color)',
        'Set MAtricks "Color Group*" "DelayfromX" $MAstart_ColorXDelayIn',
        'Set MAtricks "Color Group*" "DelaytoX" "None"',
        string.format('Assign Appearance %d At Macro 6650', DLY_OFF[0]),
        string.format('Assign Appearance %d At Macro 6651', DLY_OFF[1]),
        string.format('Assign Appearance %d At Macro 6652', DLY_OFF[2]),
        string.format('Assign Appearance %d At Macro 6654', DLY_IN),
      })
      Cmd(string.format('Assign Appearance %d At Macro 6654', DLY_IN_OFF))

      -- Invert: tauscht DelayfromX / DelaytoX. Aufbau wie Original 5087/5088.
      --
      -- Der Originalfehler, den Ben gemeldet hat: der Button zeigte seine
      -- Richtungs-Appearance erst nach dem ersten Klick, weil die Start-
      -- Appearance nie gesetzt wurde. Der wird hier beim BAU gesetzt
      -- (siehe unten), nicht erst beim ersten Lauf.
      writeMacro(6655, "Delay Invert OFF", {
        'SetGlobalVariable "MAstart_ColorXDelayFrom" "DelaytoX"',
        'SetGlobalVariable "MAstart_ColorXDelayTo" "DelayfromX"',
        'Set MAtricks "Color Group*"  "0"',
        'Set MAtricks "Color Group*"  ',
        -- sich selbst aktiv, den Gegenpart inaktiv
        string.format('Assign Appearance %d At Macro 6655', INV_OFF_APP),
        string.format('Assign Appearance %d At Macro 6656', INV_ON_A),
      })

      writeMacro(6656, "Delay Invert ON", {
        'SetGlobalVariable "MAstart_ColorXDelayFrom" "DelayfromX"',
        'SetGlobalVariable "MAstart_ColorXDelayTo" "DelaytoX"',
        'Set MAtricks "Color Group*"  "0"',
        'Set MAtricks "Color Group*"  ',
        string.format('Assign Appearance %d At Macro 6656', INV_ON_APP),
        string.format('Assign Appearance %d At Macro 6655', INV_OFF_A),
      })

      -- Startzustand SOFORT setzen (Punkt 3 von Ben). Ohne diese zwei Zeilen
      -- hat der Button beim ersten Anzeigen keine Richtungs-Appearance.
      Cmd('Assign Appearance 5177 At Macro 6655') -- Delay Direction
      Cmd('Assign Appearance 5178 At Macro 6656') -- Delay Direction Invert
      Y()
      log("5.4 Delay 6650-6656: Richtungs-Appearance ab Start gesetzt")
    end

    -- 5.5 Farbsequenzen: RowC<r> (Dispatch-Makronummer der Farbe) mitschreiben
    --     Noetig fuer den Store. Bestehende Anweisung bleibt erhalten.
    local cueOk, cueFail = 0, 0
    local seqPool = DataPool().Sequences
    for r = 1, ROWS do
      for i = 1, #COLORS do
        local sn = SEQ(r, i)
        local okSeq, seq = pcall(function() return seqPool[sn] end)
        if not okSeq or not seq then
          cueFail = cueFail + 1
          warn("Sequenz %d nicht lesbar", sn)
        else
          local marker = string.format('SetUserVariable "RowIdx%d"', r)
          local part, cidx, pidx = findPartWith(seq, marker)
          if not part then
            cueFail = cueFail + 1
            warn("Sequenz %d: kein Part mit RowIdx%d", sn, r)
          else
            local okG, raw = pcall(function() return part:Get('COMMAND') end)
            local old = okG and toStr(raw) or nil
            if not old then
              cueFail = cueFail + 1
              warn("Sequenz %d: COMMAND nicht lesbar (Cue %d Part %d)", sn, cidx, pidx)
            else
              local cmarker = string.format('SetUserVariable "RowSeq%d"', r)
              if old:find(cmarker, 1, true) then
                cueOk = cueOk + 1
              else
                -- Die SEQUENZNUMMER speichern, nicht eine Makronummer.
                -- Der Recall ruft spaeter direkt 'Go+ Sequence $var'.
                local new = string.format('%s ; SetUserVariable "RowSeq%d" "%d"',
                  old, r, sn)
                local okS = pcall(function() part:Set('COMMAND', new) end)
                local okB, backRaw = pcall(function() return part:Get('COMMAND') end)
                local back = (okB and toStr(backRaw)) or ""
                if okS and back:find(cmarker, 1, true) then
                  cueOk = cueOk + 1
                else
                  cueFail = cueFail + 1
                  warn("Sequenz %d: Part %d nicht schreibbar", sn, pidx)
                end
              end
            end
          end
        end
        if ((r - 1) * 14 + i) % 20 == 0 then Y() end
      end
    end
    log("5.5 Farbsequenzen: RowC gesetzt (%d ok, %d Fehler)", cueOk, cueFail)

    -- 5.5b RGB-Slot (Rainbow) bekommt dieselbe Zustandsvariable wie die
    --      Farben, damit Store/Recall den Rainbow mitnimmt (Punkt 2 von Ben).
    --      RowCt<r> = Dispatch-Makronummer fuer "Rainbow an" der Reihe.
    --      Der Cue-Befehl wird nur ERGAENZT, das Rainbow-Preset bleibt.
    do
      local rbOk, rbFail = 0, 0
      local seqPool = DataPool().Sequences
      for r = 1, ROWS do
        local sn = RBSEQ(r)
        local okSeq, seq = pcall(function() return seqPool[sn] end)
        if not okSeq or not seq then
          rbFail = rbFail + 1
          warn("RGB-Sequenz %d nicht lesbar", sn)
        else
          -- Den Part finden, der die Rainbow-Recipe traegt (Cue 3, Part 1).
          local marker = "'Rainbow'"
          local part, cidx, pidx
          local okC, cn = pcall(function() return seq:Count() end)
          if okC and type(cn) == "number" then
            for ci = 1, cn do
              local okCu, cue = pcall(function() return seq:Ptr(ci) end)
              if okCu and cue then
                local okPn, pn = pcall(function() return cue:Count() end)
                if okPn and type(pn) == "number" then
                  for pi = 1, pn do
                    local okP, p = pcall(function() return cue:Ptr(pi) end)
                    if okP and p and p:Count() > 0 then
                      local okCh, ch = pcall(function() return p:Ptr(1) end)
                      if okCh and ch then
                        local okN, nm = pcall(function() return ch:Get('NAME') end)
                        if okN and tostring(nm):find(marker, 1, true) then
                          part, cidx, pidx = p, ci, pi
                          break
                        end
                      end
                    end
                  end
                end
                if part then break end
              end
            end
          end

          if not part then
            rbFail = rbFail + 1
            warn("RGB-Sequenz %d: Cue mit Rainbow-Recipe nicht gefunden", sn)
          else
            local okG, raw = pcall(function() return part:Get('COMMAND') end)
            local old = (okG and toStr(raw)) or ""
            local cmarker = string.format('SetUserVariable "RowSeq%d"', r)
            if old:find(cmarker, 1, true) then
              rbOk = rbOk + 1
            else
              -- Sequenznummer des RGB-Slots (= Rainbow), keine Makronummer
              local add = string.format('SetUserVariable "RowSeq%d" "%d"', r, sn)
              local new = (old ~= "") and (old .. " ; " .. add) or add
              local okS = pcall(function() part:Set('COMMAND', new) end)
              local okB, backRaw = pcall(function() return part:Get('COMMAND') end)
              local back = (okB and toStr(backRaw)) or ""
              if okS and back:find(cmarker, 1, true) then
                rbOk = rbOk + 1
              else
                rbFail = rbFail + 1
                warn("RGB-Sequenz %d: Cue %d Part %d nicht schreibbar", sn, cidx, pidx)
              end
            end
          end
        end
        Y()
      end
      log("5.5b RGB-Slots: RowCt gesetzt (%d ok, %d Fehler)", rbOk, rbFail)
    end

    -- 5.6 STORE
    do
      local lines = { 'SetUserVariable "Armed" "2"' }
      for n = 1, 8 do
        lines[#lines + 1] = string.format('SetUserVariable "M%d" "%d"', n, 6928 + n - 1)
      end
      writeMacro(6690, "STORE", lines)
      Cmd('Assign Appearance 30 At Macro 6690'); Y()
      log("   STORE (6690): 8 Slots auf Store, Appearance 30")
    end

    -- 5.7 Slot-Buttons 6670-6677 (je 1 Zeile)
    -- Nur Slot 1-6 sind in Benutzung und bekommen eine Appearance.
    -- Slot 7 und 8 werden geloescht - Store/Recall arbeitet weiter mit 8,
    -- die Makros 6676/6677 gibt es aber nicht mehr.
    local SLOT_APP = { 5070, 5071, 5072, 5073, 5074, 5075 }
    for n = 1, 6 do
      writeMacro(6670 + n - 1, "Slot " .. n, { string.format('Macro $M%d', n) })
      Cmd(string.format('Assign Appearance %d At Macro %d', SLOT_APP[n], 6670 + n - 1)); Y()
    end
    for n = 7, 8 do
      Cmd(string.format('Delete Macro %d /nc', 6670 + n - 1)); Y()
    end
    log("5.7 Slot-Buttons 6670-6675: 6 x 1 Zeile, Appearance 5070-5075; 6676/6677 geloescht")

    -- 5.8 Slot Recall 6920-6927
    --
    -- Ben: "Die Slots sollen nichts machen ausser einfach die eine richtige
    -- Sequenz pro Reihe zu aktivieren, mehr nicht."
    --
    -- Also EINE Variable pro Reihe: I<n>_R<r> = Sequenznummer. Der Recall
    -- ist damit ein einziger Go+ je Reihe. Farben und Rainbow schalten sich
    -- ueber das Tag Color Group <r> von selbst aus, Gradient-Buttons ebenso.
    for n = 1, 8 do
      local lines = {}
      for r = 1, ROWS do
        lines[#lines + 1] = string.format("Go+ Sequence $I%d_R%d", n, r)
      end
      writeMacro(6920 + n - 1, "Slot " .. n .. " Recall", lines)
    end

    -- 5.9 Slot Store 6928-6935
    -- Speichert nur, welche Sequenz je Reihe laeuft (statische Farbe,
    -- Rainbow oder Gradient). Was IM Gradient steht, ist egal.
    for n = 1, 8 do
      local lines = {}
      for r = 1, ROWS do
        lines[#lines + 1] = string.format('SetUserVariable "I%d_R%d" $RowSeq%d', n, r, r)
      end
      lines[#lines + 1] = 'SetUserVariable "Armed" "1"'
      for m = 1, 8 do
        lines[#lines + 1] = string.format('SetUserVariable "M%d" "%d"', m, 6920 + m - 1)
      end
      writeMacro(6928 + n - 1, "Slot " .. n .. " Store", lines)
    end
    log("5.8/5.9 Settings: Recall 6920-6927 (24 Zeilen), Store 6928-6935 (26 Zeilen)")

    -- 5.10 Modus global: STATIC / PHASER / OFF
    --
    -- Diese Buttons machen NUR eines: den Speed in den 6 Gradient-
    -- MAtricks setzen (Bens Vorgabe).
    --   STATIC -> SpeedfromX/ToX = 0                    (Verlauf steht)
    --   PHASER -> SpeedfromX/ToX = None + Speedmaster   (Master 3.8 gibt Speed)
    --
    -- Appearance kommt an den MAKRO (Element erbt):
    --   STATIC  inaktiv 5240 / aktiv 5239
    --   PHASER  inaktiv 5246 / aktiv 5245
    -- Aktiv heisst: der Button wurde gedrueckt -> der jeweils andere ist
    -- inaktiv. Der Pult setzt das ueber die zwei Zustaende im Makro selbst.
    do
      local lines = {}
      for r = 1, ROWS do
        lines[#lines + 1] = string.format('Set MAtricks %d "Speedmasteroverride" ""', GRADMAT(r))
        lines[#lines + 1] = string.format('Set MAtricks %d "SpeedfromX" "0"', GRADMAT(r))
        lines[#lines + 1] = string.format('Set MAtricks %d "SpeedtoX" "0"', GRADMAT(r))
      end
      -- STATIC: gedrueckt -> aktiv 5239, der andere (PHASER) inaktiv 5246
      lines[#lines + 1] = 'Assign Appearance 5239 At Macro 6700'
      lines[#lines + 1] = 'Assign Appearance 5246 At Macro 6701'
      writeMacro(6700, "Mode Static", lines)

      lines = {}
      for r = 1, ROWS do
        -- REIHENFOLGE WICHTIG: erst den Master, dann SpeedfromX auf None.
        -- Andersherum ueberschreibt der Master die None-Einstellung wieder
        -- (live geprueft: F sprang auf 60 zurueck).
        lines[#lines + 1] = string.format('Set MAtricks %d "Speedmasteroverride" "Color Speed"', GRADMAT(r))
        lines[#lines + 1] = string.format('Set MAtricks %d "SpeedfromX" "None"', GRADMAT(r))
        lines[#lines + 1] = string.format('Set MAtricks %d "SpeedtoX" "None"', GRADMAT(r))
      end
      -- PHASER: gedrueckt -> aktiv 5245, der andere (STATIC) inaktiv 5240
      lines[#lines + 1] = 'Assign Appearance 5245 At Macro 6701'
      lines[#lines + 1] = 'Assign Appearance 5240 At Macro 6700'
      writeMacro(6701, "Mode Phaser", lines)
      -- Startzustand: beide inaktiv
      Cmd('Assign Appearance 5240 At Macro 6700'); Y()
      Cmd('Assign Appearance 5246 At Macro 6701'); Y()
      log("5.10 Modus 6700/6701: Speed + Appearance (STATIC 5240/5239, PHASER 5246/5245)")
    end

    -- 5.11 Form global
    -- EIN Button (FormChase) oeffnet ein GOTO-MENUE auf Sequence 2370.
    -- Vier Cues: Sin / Lin / Chase / Ramp.
    --
    -- Die Form wird NICHT in die Gradient-Sequenz geschrieben, sondern in
    -- das PhaserRecipe von Preset 4.32 (Bens Plan). Syntax aus dem MA-Forum,
    -- live verifiziert:  Assign Shape <n> At Preset 4.32.1 Property "Shape"
    -- Damit gilt die Form fuer ALLE Reihen gleichzeitig, und die
    -- Gradient-Sequenz behaelt ihre EINE Farbzelle - kein zweiter Part mehr.
    do
      Cmd(string.format('Delete Sequence %d Cue Thru /nc', CHASE_SEQ)); Y()
      for k, form in ipairs(FORM_SHAPES) do
        local fname, shapeNo = form[1], form[2]
        Cmd(string.format('Store Sequence %d Cue %d /nc', CHASE_SEQ, k)); Y()
        Cmd(string.format('Label Sequence %d Cue %d "%s" /nc', CHASE_SEQ, k, fname))
        -- Shape ins PhaserRecipe von 4.32 setzen. Mehr nicht.
        local cmd = string.format('Assign Shape %d At Preset 4.%d.1 Property "Shape"',
          shapeNo, GRAD_RESULT)
        Cmd(string.format('Set Sequence %d Cue %d Property "command" "%s"',
          CHASE_SEQ, k, cmd))
        Y()
      end
      Cmd(string.format('Label Sequence %d "FormChase" /nc', CHASE_SEQ))

      writeMacro(6802, "Form Chase", { string.format('Goto Sequence %d Cue 1', CHASE_SEQ) })
      log("5.11 Form: Goto-Menue Seq %d, Shape geht nach Preset 4.%d.1", CHASE_SEQ, GRAD_RESULT)
    end

    -- 5.11a2 Gradient-Sequenzen auf das Verlauf-Preset 4.32 zeigen lassen.
    -- Die Recipe-Kette ist: Seq 11..16 -> 4.32 (PhaserRecipe)
    --                                            -> Step1 = 4.30
    --                                            -> Step2 = 4.31
    -- Der Cmd-Weg ist Pflicht: Set('PRESET', ...) greift am Pult nicht.
    do
      for r = 1, ROWS do
        Cmd(string.format('Assign Preset 4.%d At Sequence %d Cue 1 Part 0.*',
          GRAD_RESULT, GRADSEQ(r)))
        Y()
      end
      log("5.11a2 Gradient 11-%d zeigen auf Preset 4.%d", 10 + ROWS, GRAD_RESULT)
    end

    -- 5.11b Gradient-Farben: Step 1 und Step 2 (GLOBAL fuer alle Reihen)
    --
    -- 14 Makros je Schritt. Jedes kopiert das passende Farb-Preset in
    -- Preset 4.33 (Step 1) bzw. 4.34 (Step 2) und baut den Verlauf 4.35
    -- danach neu, damit die Aenderung SOFORT wirkt - auch auf eine gerade
    -- laufende Gradient-Sequenz.
    --
    -- Bereiche: Step1 = 6960 + i, Step2 = 6980 + i (live frei ab 6955).
    -- Appearance: die normalen Farb-Appearances + Active, damit man die
    -- Farbe sieht statt den Namen zu lesen.
    do
      local function stepMacro(no, stepNo, i, label)
        local base = (stepNo == GRAD_STEP1) and 6960 or 6980
        local lines = {
          -- NUR in das Step-Preset kopieren. 4.32 folgt automatisch.
          string.format('Copy Preset 4.%d At Preset 4.%d /Overwrite', OFFSET[i] + 1, stepNo),
        }
        -- Anzeige: alle 14 dieser Reihe auf Normal, der gedrueckte auf Active
        for j = 1, #COLORS do
          lines[#lines + 1] = string.format('Assign Appearance %d At Macro %d',
            COLORAPPEARANCE[j], base + j)
        end
        lines[#lines + 1] = string.format('Assign Appearance %d At Macro %d',
          COLORACTIVE[i], base + i)
        writeMacro(no,
          string.format("GradStep%d %02d %s", (stepNo == GRAD_STEP1) and 1 or 2, i, label),
          lines)
      end

      for i = 1, #COLORS do
        stepMacro(6960 + i, GRAD_STEP1, i, COLORS[i])
        stepMacro(6980 + i, GRAD_STEP2, i, COLORS[i])
      end
      -- Startzustand: alle Step-Buttons auf ihre Normal-Farbe, Auswahl
      -- unbekannt. Ohne das haetten sie beim ersten Anzeigen keine Farbe.
      for i = 1, #COLORS do
        Cmd(string.format('Assign Appearance %d At Macro %d', COLORAPPEARANCE[i], 6960 + i))
        Cmd(string.format('Assign Appearance %d At Macro %d', COLORAPPEARANCE[i], 6980 + i))
      end
      Y()
      log("5.11b Gradient-Farben: Step1 6961-6974, Step2 6981-6994 (global, mit Active-Appearance)")
    end

    -- 5.11c Toggles XGroup 0/2 und XWings 0/2 (global, alle Reihen)
    --
    -- Setzt das MAtricks jeder Reihe. "None" = gerade/ungerade aus.
    -- Die Makros setzen ihre Appearance selbst (inaktiv/aktiv), das
    -- Layout-Element erbt sie.
    do
      local function toggleMacro(no, prop, value, label, appInactive, appActive, otherNo, otherApp)
        local lines = {}
        for r = 1, ROWS do
          lines[#lines + 1] = string.format('Set MAtricks %d "%s" "%s"',
            GRADMAT(r), prop, value)
        end
        lines[#lines + 1] = string.format('Assign Appearance %d At Macro %d', appInactive, no)
        lines[#lines + 1] = string.format('Assign Appearance %d At Macro %d', appActive, no)
        if otherNo then
          lines[#lines + 1] = string.format('Assign Appearance %d At Macro %d', otherApp, otherNo)
        end
        writeMacro(no, label, lines)
        Cmd(string.format('Assign Appearance %d At Macro %d', appInactive, no))
      end

      toggleMacro(XGROUP_MAC[1], 'XGroup', 'None', 'XGroup 0',
        XGROUP_APPEARANCE[1], XGROUP_ACTIVE[1], XGROUP_MAC[2], XGROUP_APPEARANCE[2])
      toggleMacro(XGROUP_MAC[2], 'XGroup', '2', 'XGroup 2',
        XGROUP_APPEARANCE[2], XGROUP_ACTIVE[2], XGROUP_MAC[1], XGROUP_APPEARANCE[1])
      toggleMacro(XWINGS_MAC[1], 'XWings', 'None', 'XWings 0',
        XWINGS_APPEARANCE[1], XWINGS_ACTIVE[1], XWINGS_MAC[2], XWINGS_APPEARANCE[2])
      toggleMacro(XWINGS_MAC[2], 'XWings', '2', 'XWings 2',
        XWINGS_APPEARANCE[2], XWINGS_ACTIVE[2], XWINGS_MAC[1], XWINGS_APPEARANCE[1])
      log("5.11c Toggles: XGroup 6955/6956, XWings 6957/6958")
    end

    -- 5.12 Grad je Reihe 6840-6877
    --
    -- Es gibt nur EINE Gradient-Sequenz je Reihe (GRADSEQ).
    --
    -- Der Aufbau des Cues ist IMMER gleich (zwei Zellen):
    --   Zelle 1 (Part 0.1): [<Gruppe>/32 'Gradient']  mit MAtricks
    --   Zelle 2 (Part 0.2): [<Gruppe>/21.1xx 'Color Phaser ...']  ohne MAtricks
    --
    -- Der Unterschied zwischen statisch und Phaser ist NUR die SPEED im
    -- MAtricks: 0 = Verlauf steht, 60 = Verlauf laeuft. Die MAtricks bleiben
    -- in Zelle 1 und werden von der Form-Zelle NICHT ueberschrieben.
    --
    -- FALSCH war: `Assign Preset 21.108 ... Part 0.*` im Phaser-Modus. Das
    -- ueberschreibt die Farbzelle und der Verlauf ist weg (Bens Fehler:
    -- "einfach stuck in einem gruenen Ton").
    -- 5.12 Gradient-Buttons: die Sequenz SELBST liegt im Layout.
    --
    -- Ben: "In die Reihen fuer Phaser/Gradient kann wirklich einfach die
    -- Sequenz selber direkt, da muss kein Makro hin. Es ist nicht wichtig,
    -- dass der Text aktualisiert wird. Gib den Gradient Sequenzen die
    -- Appearance 5005 und dem Cue darin 5023."
    --
    --   Sequence 11..16  APPEARANCE = 5005  (No Color)
    --   Cue 1 Part 1     APPEARANCE = 5023  (No Color Active)
    --
    -- Damit zeigt der Button automatisch aktiv/inaktiv, ohne Makro und
    -- ohne CustomText. PREFERCUEAPPEARANCE muss dafuer true sein.
    do
      local okP, SP = pcall(function() return DataPool().Sequences end)
      if not okP or not SP then
        warn("Sequences-Pool nicht lesbar"); SP = nil
      end
      for r = 1, ROWS do
        local gs = GRADSEQ(r)
        Cmd(string.format('Assign Appearance 5005 At Sequence %d', gs)); Y()
        -- Cue-Appearance: Adresse ist "Part 0" OHNE Punkt-Suffix.
        -- Mit ".0.1" oder "Part 1" kommt sie nicht an (live geprueft).
        Cmd(string.format('Assign Appearance 5023 At Sequence %d Cue 1 Part 0', gs)); Y()
        -- Cue-Appearance soll gewinnen (dann springt der Button auf Active)
        pcall(function() SP[gs]:Set('PREFERCUEAPPEARANCE', true) end)
        -- Der Cue muss RowSeq<r> mitschreiben, damit der Store weiss, dass
        -- diese Reihe auf Gradient steht (Bens Vorgabe: nur DASS, nicht was).
        -- Der Cue-Command wird per Set geschrieben: der Cmd-Weg kommt mit
        -- den verschachtelten Anfuehrungszeichen nicht durch (live geprueft).
        local pc = SP[gs] and SP[gs]:Ptr(3)
        local pp = pc and pc:Ptr(1)
        if pp then
          pcall(function()
            pp:Set('COMMAND', string.format('SetUserVariable "RowSeq%d" "%d"', r, gs))
          end)
        end
        Y()
      end
      log("5.12 Gradient 11-%d: Appearance 5005/5023 + RowSeq im Cue", 10 + ROWS)
    end

    -- Dispatch-Makros fuer den Store/Recall des Grad-Zustands.
    -- Die eigentlichen Buttons brauchen sie NICHT mehr (direkte Sequenz).
    for r = 1, ROWS do
      writeMacro(GRADDISP(r, 1), string.format("D_G%d_1", r), {
        string.format('Off Sequence %d', GRADSEQ(r)),
      })
      writeMacro(GRADDISP(r, 2), string.format("D_G%d_2", r), {
        string.format('Go+ Sequence %d', GRADSEQ(r)),
      })
      writeMacro(GRADDISP(r, 3), string.format("D_G%d_3", r), {
        string.format('Go+ Sequence %d', GRADSEQ(r)),
      })
    end
    -- 5.13 All-Buttons
    -- Grad all feuert alle Gradient-Sequenzen, RB all alle Rainbow-Slots.
    -- Die alten 6840/6860/6870 gibt es nicht mehr (GradR ist jetzt ein
    -- direkter Go+ auf die Sequenz).
    do
      local lines = {}
      for r = 1, ROWS do lines[#lines + 1] = string.format('Go+ Sequence %d', GRADSEQ(r)) end
      writeMacro(6880, "Grad all", lines)
    end
    do
      local lines = {}
      for r = 1, ROWS do lines[#lines + 1] = string.format('Go+ Sequence %d', RBSEQ(r)) end
      writeMacro(6883, "RB all", lines)
    end
    -- 6881/6882 werden nicht mehr gebraucht: STATIC/PHASER (6700/6701)
    -- setzen global den Speed, das ist der einzige Unterschied.
    for _, no in ipairs({ 6881, 6882 }) do
      Cmd(string.format('Delete Macro %d /nc', no)); Y()
    end
    -- Appearances fuer die All-Buttons (Elemente erben)
    Cmd('Assign Appearance 5041 At Macro 6880') -- Gradient All
    Cmd('Assign Appearance 5022 At Macro 6883') -- Rainbow On
    Y()
    log("5.13 All-Buttons 6880-6883 (Appearance 5041 / 4998)")

    -- 5.15 Rainbow je Reihe
    -- Appearance 4998 (Rainbow On) sitzt am Makro, das Element erbt.
    for r = 1, ROWS do
      writeMacro(6910 + r - 1, "RB R" .. r, {
        string.format('Go+ Sequence %d', RBSEQ(r)),
        string.format('SetUserVariable "RowRB%d" "2"', r),
        -- Rainbow-Sequenznummer merken (nicht 0 = an)
        string.format('SetUserVariable "RowSeq%d" "%d"', r, RBSEQ(r)),
        string.format('SetUserVariable "RowGSeq%d" "%d"', r, GRADDISP(r, 1)),
        string.format('Set Layout "%s"."GradR%d" Property CustomTextText "RB"', LNAME, r),
      })
      Cmd(string.format('Assign Appearance 4998 At Macro %d', 6910 + r - 1))
      Y()
    end
    log("5.15 Rainbow je Reihe 6910-%d (Appearance 4998)", 6909 + ROWS)

    -- 5.16 Dispatch-Makros fuer Grad und Rainbow. Die 84 FARB-Dispatch-
    -- Makros entfallen: der Recall ruft Go+ Sequence $I<n>_R<r>.
    for r = 1, ROWS do
      -- FARB-Dispatch entfaellt: Recall nutzt Go+ Sequence $I<n>_R<r>
      -- duerfen die Farben der Reihe NICHT ausschalten. Genau das war der
      -- Fehler: D_G1_1 rief "Macro 6840" (GradOff1), und GradOff1 beginnt
      -- mit "Off Sequence 5005 Thru 5022" - es loeschte also die Farbe,
      -- die der Recall eine Zeile vorher gesetzt hatte. Ergebnis: alles aus.
      --
      -- Die Recall-Variante setzt nur den GRAD. Dass die Farben ausgehen,
      -- erledigt das Tag-System von selbst (gleiche Color Group).
      for mode = 1, 3 do
        local body
        if mode == 1 then
          body = {
            string.format('Off Sequence %d', GRADSEQ(r)),
          }
        else
          -- STATIC und PHASER sind identisch bis auf die Speed im MAtricks.
          -- Die Recipe bleibt 4.32 (Farbverlauf), damit die Step-Farben
          -- weiter greifen. KEIN Assign Preset 21.x hier - das wuerde die
          -- Farbzelle ersetzen.
          local speed = (mode == 3) and 60 or 0
          body = {
            string.format('Off Sequence %d', GRADSEQ(r)),
            string.format('Assign Preset 4.%d At Sequence %d Cue 1 Part 0.1', GRAD_RESULT, GRADSEQ(r)),
            string.format('Set MAtricks %d "SpeedfromX" "%d"', GRADMAT(r), speed),
            string.format('Set MAtricks %d "SpeedtoX" "%d"', GRADMAT(r), speed),
            string.format('Go+ Sequence %d', GRADSEQ(r)),
            string.format('Set Layout "%s"."GradR%d" Property CustomTextText "%s"',
              LNAME, r, (mode == 3) and "PHAS" or "GRAD"),
          }
        end
        body[#body + 1] = string.format('SetUserVariable "RowG%d" "%d"', r, mode)
        body[#body + 1] = string.format('SetUserVariable "RowGSeq%d" "%d"', r, GRADDISP(r, mode))
        writeMacro(GRADDISP(r, mode), string.format("D_G%d_%d", r, mode), body)
      end
      -- Rainbow: an = RGB-Sequenz an (die Farben der Reihe gehen durch das
      -- Tag von selbst aus), aus = RGB-Sequenz aus.
      writeMacro(RBDISP(r, false), string.format("D_B%d_off", r),
        { string.format('Off Sequence %d', RBSEQ(r)),
          string.format('SetUserVariable "RowSeq%d" "0"', r)
        })
      writeMacro(RBDISP(r, true), string.format("D_B%d_on", r),
        { string.format('Go+ Sequence %d', RBSEQ(r)),
          string.format('SetUserVariable "RowSeq%d" "%d"', r, RBSEQ(r))
        })
    end
    log("5.16 Dispatch-Makros: Grad 7140-%d (%d), Rainbow 7170-%d (%d). Farb-Dispatch entfaellt.",
      7139 + ROWS * 3, ROWS * 3, 7169 + ROWS * 2, ROWS * 2)

    -- 5.17 Startwerte
    for r = 1, ROWS do
      Cmd(string.format('SetUserVariable "RowG%d" "1"', r))
      Cmd(string.format('SetUserVariable "RowRB%d" "1"', r))
      Cmd(string.format('SetUserVariable "RowGSeq%d" "%d"', r, GRADDISP(r, 1)))
      -- Rainbow: die SEQUENZNUMMER des RGB-Slots ist "aus" = 0
      Cmd(string.format('SetUserVariable "RowSeq%d" "0"', r))
      -- Farbe: die SEQUENZNUMMER (weiss = erste Farbe der Reihe)
      Cmd(string.format('SetUserVariable "RowSeq%d" "%d"', r, SEQ(r, 1)))
    end
    Cmd('SetUserVariable "Armed" "1"')
    for n = 1, 8 do
      Cmd(string.format('SetUserVariable "M%d" "%d"', n, 6920 + n - 1))
      for r = 1, ROWS do
        Cmd(string.format('SetUserVariable "I%d_R%d" "%d"', n, r, SEQ(r, 1)))
        Cmd(string.format('SetUserVariable "G%d_R%d" "%d"', n, r, GRADDISP(r, 1)))
        Cmd(string.format('SetUserVariable "B%d_R%d" "0"', n, r))
      end
    end
    log("5.17 Startwerte gesetzt (Farbe = Sequenznummer, Rainbow 0 = aus)")
    log("5) Makros geschrieben: %d", NMAC)
  end

  -- -------------------------------------------------------- 6) LAYOUT
  if RUN.layout then
    Cmd(string.format('Delete Layout %d /nc', LAYOUT)); Y()
    DataPool().Layouts:Acquire(); Y()
    Cmd(string.format('Label Layout %d "%s" /nc', LAYOUT, LNAME)); Y()

    local lay = DataPool().Layouts[LAYOUT]
    if not lay then
      warn("Layout %d existiert nicht - Abbruch", LAYOUT)
    else
      local E = {}
      local function push(t) E[#E + 1] = t end

      -- 6.1 All-Picker (y 260)
      do
        local y, x = 260, -870
        push { obj = "Macro 5075", name = "AllOFF", text = "", hideName = true, w = 50, x = x, y = y, action = ACTION_GOPLUS }
        x = x + 60
        for i = 1, #COLORS do
          -- Appearance kommt vom Makro (siehe 5.1), nicht vom Element.
          -- Das Element bleibt auf Standard und erbt.
          push { obj = "Macro " .. ALLM[i], name = "All_" .. i, text = "", w = 50, x = x, y = y,
            hideName = true, action = ACTION_GOPLUS }
          x = x + 50
        end
        push { obj = "Macro 6883", name = "RBAll", text = "", w = 50, x = x, y = y,
          action = ACTION_GOPLUS, hideName = true }
        x = x + 50
        push { obj = "Macro 6880", name = "GradAll", text = "", w = 50, x = x, y = y,
          action = ACTION_GOPLUS, hideName = true }
      end

      -- 6.2 Acht Reihen (y 200 .. -150)
      for r = 1, ROWS do
        local y, x = 200 - (r - 1) * 50, -900
        push { obj = "Sequence " .. SELECTOR(r), name = "SelRow_" .. r, text = "",
          w = 80, x = x, y = y, action = ACTION_GOTO }
        x = x + 90
        for i = 1, #COLORS do
          -- Farb-Buttons: KEINE Appearance setzen. Das Element erbt die der
          -- Sequenz und springt dadurch auf "White Active" um. Das ist die
          -- eigentliche Active-Reparatur (Abschnitt 6 der Doku).
          push { obj = "Sequence " .. SEQ(r, i), name = string.format("C%d_%02d", r, i), text = "",
            w = 50, x = x, y = y, hideName = true, action = ACTION_GOPLUS }
          x = x + 50
        end
        push { obj = "Sequence " .. RBSEQ(r), name = "RB" .. r, text = "",
          w = 50, x = x, y = y, hideName = true, action = ACTION_GOPLUS }
        x = x + 50
        -- Gradient-Button: die SEQUENZ selbst, kein Makro (Bens Vorgabe).
        -- Appearance kommt aus der Sequenz (5005) bzw. dem Cue (5023).
        push { obj = "Sequence " .. GRADSEQ(r), name = "GradR" .. r, text = "",
          w = 50, x = x, y = y, hideName = true, action = ACTION_GOPLUS }
      end

      -- 6.27 Gradient-Farben Step 1 und Step 2 (global, y -60 / -120)
      -- Zwei Reihen mit je 14 Farben. Sie schreiben Preset 4.33 (Step 1)
      -- bzw. 4.34 (Step 2); der Verlauf 4.35 wird daraus gebaut und gilt
      -- fuer ALLE Reihen.
      do
        local steps = { { -110, 6960, "GradStep1", "Step 1" },
          { -160, 6980, "GradStep2", "Step 2" } }
        for _, st in ipairs(steps) do
          local y, x = st[1], -900
          x = x + 90
          for i = 1, #COLORS do
            push { obj = "Macro " .. (st[2] + i), name = st[3] .. "_" .. i, text = "",
              w = 50, x = x, y = y, hideName = true, action = ACTION_GOPLUS }
            x = x + 50
          end
        end
      end

      -- 6.28 Gradient-Optionen (y -240)
      -- EIN Form-Button (Form) oeffnet das Goto-Menue mit Sin/Lin/Chase/Ramp.
      -- Dazu die Toggles XGroup 0/2 und XWings 0/2 (global, alle Reihen).
      do
        local y, x = -110, -100
        local opts = {
          -- { "Sequence " .. CHASE_SEQ,  "FormChase", "Form",   50 },
          { "Macro " .. XGROUP_MAC[1], "XGrp0", "", 50 },
          { "Macro " .. XGROUP_MAC[2], "XGrp2", "", 50 },
          { "Macro " .. XWINGS_MAC[1], "XWng0", "", 50 },
          { "Macro " .. XWINGS_MAC[2], "XWng2", "", 50 },
        }
        push { name = "LblXGroup", text = "XGroup", w = 50, x = x, y = y }
        x = x + 50
        for _i, m in ipairs(opts) do
          local mac = {
            obj = m[1],
            name = m[2],
            text = m[3],
            w = m[4],
            x = x,
            y = y,
            action = ACTION_GOPLUS,
            hideName = true
          }
          if m[2]:match('^Form') then mac.action = ACTION_GOTO end
          push(mac)
          x = x + m[4]
          if _i == 2 then
            y = y - 50
            x = -100
            push { name = "LblXWings", text = "XWings", w = 50, x = x, y = y }
            x = x + 50
          end
        end
      end

      -- 6.3 Modus-Zeile (y -240)
      do
        local y, x = -110, -900
        local row = {
          { "Macro 6700", "ModeStatic", "", 50 },
          { "Macro 6701", "ModePhaser", "", 50 },
        }
        for _, m in ipairs(row) do
          push { obj = m[1], name = m[2], text = m[3], w = m[4], x = x, y = y, action = ACTION_GOPLUS, hideName = true }
          y = y - m[4]
        end
      end

      -- 6.4 Fade rechts (y 200)
      do
        local y, x = 260, 60
        push { name = "LblFade", text = "Fade", w = 50, x = x, y = y }
        y = y - 60
        for k = 0, 2 do
          -- KEINE Appearance am Element. Das Element erbt vom Makro, und der
          -- Makro setzt selbst die inaktive bzw. aktive Fade-Appearance
          -- (siehe 5.3). Genau so ist der Original-Picker in Layout 2 gebaut:
          --   Layout 2.92 APPEARANCE = <Color XFade 0>   (Standard, erbt)
          --   Macro 5077 APPEARANCE = Appearance 5185    (Fade 0 Active)
          push { obj = "Macro " .. (6640 + k), name = "XFade" .. k, text = "", w = 50, x = x, y = y,
            hideName = true, action = ACTION_GOPLUS }
          y = y - 50
        end
        push { obj = "Macro 6644", name = "FadeInput", text = "", w = 50, x = x, y = y,
          hideName = true, action = ACTION_GOPLUS }
      end

      -- 6.5 Delay rechts (y 140 / 80)
      do
        local y, x = 260, 110
        push { name = "LblDelay", text = "Delay", w = 50, x = x, y = y }
        y = y - 60
        for k = 0, 2 do
          push { obj = "Macro " .. (6650 + k), name = "XDelay" .. k, text = "", w = 50, x = x, y = y,
            hideName = true, action = ACTION_GOPLUS }
          y = y - 50
        end
        push { obj = "Macro 6654", name = "DelayInput", text = "", w = 50, x = x, y = y,
          hideName = true, action = ACTION_GOPLUS }
        -- push { obj = "Macro 6655", name = "DelayInv", text = "", w = 50, x = 200, y = 80,
        --   hideName = true, action = ACTION_GOPLUS }
      end

      -- 6.6 Settings (y -300)
      do
        local y, x = 260, 0
        push { obj = "Macro 6690", name = "StoreBtn", text = "", w = 50, x = x, y = y,
          action = ACTION_GOPLUS, hideName = true }
        y = y - 60
        -- Nur Slot 1-6: 6676/6677 (Slot 7/8) werden nicht mehr angelegt.
        for n = 1, 6 do
          push { obj = "Macro " .. (6670 + n - 1), name = "SlotBtn" .. n, text = "",
            w = 50, x = x, y = y, action = ACTION_GOPLUS, hideName = true }
          y = y - 50
        end
      end

      -- Elemente anlegen und setzen. Die Elementnummer ist der Index im
      -- Layout (1-basiert); Get('NO') wird bewusst nicht gelesen, weil das
      -- Pult dort je nach Version einen anderen Typ liefert.
      local expected = #E
      for idx, e in ipairs(E) do
        -- Objektart bestimmt, wie die Appearance behandelt wird:
        -- Sequenz erbt (Active), Macro braucht eine feste Farbe.
        if e.obj then
          e.assignKind = e.obj:match('^Sequence') and "sequence" or "macro"
        end
        if e.obj then
          Cmd(string.format('Assign %s At Layout %d', e.obj, LAYOUT))
        else
          local okA = pcall(function() lay:Acquire() end)
          if not okA then warn("Element %d: Acquire fehlgeschlagen", idx) end
        end
        Y()
        local okE, el = pcall(function() return lay[idx] end)
        if not okE or not el then
          warn("Element %d fehlt", idx)
        else
          local no = idx
          if e.name then
            Cmd(string.format('Set Layout %d.%d Property "Name" "%s"', LAYOUT, no, e.name))
          end
          if e.text then
            Cmd(string.format('Set Layout %d.%d Property "CustomTextText" "%s"',
              LAYOUT, no, e.text))
          end
          if e.hideName then pcall(function() el:Set('VISIBILITYOBJECTNAME', false) end) end

          -- Icons: an JEDEM Element aus (Punkt 1 von Ben). Der Pult setzt
          -- VISIBILITYICON beim Anlegen auf true; ohne Abschalten zeigen die
          -- Farb- und Makro-Buttons ein Symbol, das hier nicht gewollt ist.
          pcall(function() el:Set('VISIBILITYICON', false) end)

          Cmd(string.format('Set Layout %d.%d Property "PosX" %d', LAYOUT, no, e.x))
          Cmd(string.format('Set Layout %d.%d Property "PosY" %d', LAYOUT, no, e.y))
          Cmd(string.format('Set Layout %d.%d Property "Width" %d', LAYOUT, no, e.w))
          Cmd(string.format('Set Layout %d.%d Property "Height" %d', LAYOUT, no, 50))
          if e.action then pcall(function() el:Set('ACTION', e.action) end) end

          -- APPEARANCE:
          --   Sequenz-Element -> nichts tun, erbt vom Objekt (Active).
          --   Macro-Element   -> feste Farbe, weil ein Makro keine Appearance hat.
          -- Details im Kommentar bei staticAppearance().
          if e.appearance and e.assignKind ~= "sequence" then
            if not staticAppearance(el, e.appearance) then
              warn("Element %d: Appearance %q nicht setzbar", no, e.appearance)
            end
          end
        end
        if idx % 10 == 0 then Y() end
      end
      Y()

      local okC, cnt = pcall(function() return lay:Count() end)
      cnt = okC and toNum(cnt) or -1
      log("6) Layout %d %q: %d Elemente (erwartet %d)", LAYOUT, LNAME, cnt, expected)
      if cnt ~= expected then warn("Elementzahl weicht ab") end
      local okName, nm = pcall(function() return lay:Get('NAME') end)
      nm = okName and toStr(nm) or nil
      if nm ~= LNAME then
        warn("Layoutname ist %q, erwartet %q", tostring(nm), LNAME)
      end
    end
  end

  local txt = table.concat(LOG, "\n")
  if Printf then Printf(txt) end
  return txt
end

return main
