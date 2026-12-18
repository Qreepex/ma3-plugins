--[[
  selector.lua — grandMA3 Plugin

  Baut aus getaggten Gruppen automatisch Selector-Sequences:
  pro Kategorie (Tag) und Sequence ein Cue je passender Gruppe.
  Jeder Cue bekommt ein Kommando, das die Gruppe auf die
  Ziel-Sequence legt und den CustomText des Layout-Elements setzt.

  Benutzung:
    1. CATEGORIES unten an den eigenen Show anpassen
    2. Gruppen im Group-Pool mit den passenden Tags versehen
    3. Plugin starten

  ACHTUNG: Die Cues aller hier gelisteten Sequences werden
  geloescht und neu aufgebaut!
]]

-- ✳️ OPTIONEN
local DEBUG        = true   -- Debug-Ausgaben in die System Monitor / Cmdline
local DRY_RUN      = false  -- true = Kommandos nur ausgeben, Show nicht veraendern
local SAVE_BEFORE  = false  -- true = SaveShow vor dem Lauf (in Session: fuer ALLE!)
local TAG_PROPERTY = "TAGS" -- Objekt-Property mit den Tags ("Tags" probieren, falls leer)

-- ✳️ KONFIGURATION (eine Tabelle pro Kategorie — keys koennen nicht verrutschen)
--
-- `layouts` = welche Layouts den Gruppennamen angezeigt bekommen.
--   Ein String  -> Elementname wird aus `prefix` + laufender Nummer gebildet
--   Eine Tabelle -> { layout=..., prefix=..., extra={...} } fuer Sonderfaelle
-- Der Text geht in JEDES gelistete Layout. Die Assign-Befehle werden nur
-- EINMAL geschrieben, weil die Gruppe an den Sequenzen haengt, nicht am Layout.
local CATEGORIES   = {
  {
    tag       = "ColorPicker",
    -- Layout 2 "Color" und Layout 10 "Color Rows" zeigen denselben Picker
    -- und benutzen DIESELBEN Selector-Sequenzen 2300-2305.
    --
    -- BEIDE Layouts haben die Elemente SelRow_1..6. Das ist geprueft:
    --   Layout 2  .139-.144  SelRow_6..SelRow_1
    --   Layout 10 .18/.35/.52/.69/.86/.103  SelRow_1..SelRow_6
    -- Es gibt im ganzen Show KEIN Element namens ColSelect_*.
    --
    -- ACHTUNG Namenskollision: "Color" muss ein eindeutiger Layoutname sein.
    -- Gab es zweimal (Layout 2 und 9), dann loest der Befehl auf das erste
    -- auf und meldet am anderen "Illegal Object". Layout 9 heisst jetzt
    -- "Color2", damit ist "Color" = Layout 2.
    layouts   = {
      { layout = "Color", prefix = "SelRow_" },
      {
        layout = "Color Rows",
        prefix = "SelRow_",
        -- extra  = {
        --   -- Nach der Farbwahl ist der Gradient dieser Reihe aus: die
        --   -- Farb-Buttons uebernehmen wieder die Kontrolle, das Feld zeigt "off".
        --   -- (Der GradR-Text wird ausserdem von den Grad-Makros selbst gesetzt,
        --   --  das hier ist nur die Absicherung fuer den Reihenwechsel.)
        --   function(i) return ('Off Sequence %d'):format(10 + i) end,
        --   function(i)
        --     return ('Set Layout "Color Rows"."GradR%d" Property CustomTextText "off"'):format(i)
        --   end,
        -- },
      },
    },
    sequences = { 2300, 2301, 2302, 2303, 2304, 2305 },
    targets   = {
      "Sequence 5005 Thru 5020, Sequence 11",
      "Sequence 5023 Thru 5038, Sequence 12",
      "Sequence 5041 Thru 5056, Sequence 13",
      "Sequence 5059 Thru 5074, Sequence 14",
      "Sequence 5077 Thru 5092, Sequence 15",
      "Sequence 5095 Thru 5110, Sequence 16",
    },
  },
  {
    tag       = "ColorPhaser",
    layout    = "Color",
    prefix    = "ColPhasSelect_",
    sequences = { 2370 },
    targets   = { "Sequence ColPhaser1FX" },
  },
  --
  -- Layout 10 "Color Rows" steht in der Kategorie oben mit drin (zweiter
  -- Eintrag in `layouts`). Es benutzt DIESELBEN Selector-Sequenzen 2300-2305
  -- wie Layout 2 "Color", weil beide dasselbe tun: die getaggte Gruppe auf
  -- die Farbsequenzen der Reihe legen. Unterschied ist nur die Beschriftung
  -- (ColSelect_<n> vs. SelRow_<n>) und die `extra`-Befehle, die Layout 10
  -- zusaetzlich Gradient/Rainbow/Phaser der Reihe ausmachen.
  --
  -- FOLGE: hier KEINE zweite ColorPicker-Kategorie mehr anlegen. Der
  -- Preflight wertet dieselbe Sequenznummer in zwei Kategorien als Fehler
  -- und bricht den ganzen Lauf ab.
  --
  -- Reihen 7 und 8 gibt es in Layout 10 nicht mehr (sechs Reihen). Die
  -- frueheren Sequenzen 2310-2317 werden nicht mehr beschrieben; die
  -- Farbsequenz-Bloecke 5113-5130 und 5131-5148 bleiben unbenutzt stehen.
  {
    tag       = "Movement",
    layout    = "Movement",
    prefix    = "MoveSelect_",
    sequences = { 2560, 2561, 2562, 2563, },
    targets   = {
      "Sequence G1Movement", "Sequence G2Movement", "Sequence G3Movement", "Sequence G4Movement",
    },
  },
  {
    tag       = "Dimmer",
    layout    = "Dimmer",
    prefix    = "DimSelect_",
    sequences = { 2800, 2801, 2802, 2803, 2804, 2805, 2806, 2807 },
    targets   = {
      "Sequence 5455 + 5463", "Sequence 5456 + 5464", "Sequence 5457 + 5465", "Sequence 5458 + 5466",
      "Sequence 5459 + 5467", "Sequence 5460 + 5468",
      "Sequence 5461 + 5469", "Sequence 5462 + 5470",
    },
  },
  {
    tag       = "LOS",
    layout    = "LOS",
    prefix    = "LOSSelect_",
    sequences = { 2620, 2621 },
    targets   = { "Sequence LOS1*", "Sequence LOS2*" },
  },
  {
    tag       = "Position",
    layout    = "Position",
    prefix    = "PositionSelect_",
    sequences = { 2989, 2990, 2991, 2992 },
    targets   = {
      "Sequence 5149 thru 5165", "Sequence 5167 thru 5183", "Sequence 5185 thru 5201",
      "Sequence 5203 thru 5219",
    },
  },
}

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

local function DPrint(fmt, ...)
  if DEBUG then Printf(fmt, ...) end
end

local function Exec(cmdstr)
  DPrint("  > %s", cmdstr)
  if not DRY_RUN then Cmd(cmdstr) end
end

--- Tags-String in ein Set wandeln; exakter, case-insensitiver Vergleich.
--- MA3-Format: "ColorPicker:0,Dimmer:0" — der :N-Suffix (Assign-Mode) wird abgeschnitten.
-- ACHTUNG: Der MA3-Lua-Compiler behandelt for-Schleifenvariablen als const.
-- Eine Zuweisung an die Schleifenvariable (z.B. "token = ...") ist ein
-- Syntaxfehler und laesst das ganze Plugin auf SYNTAXERROR stehen.
-- Deshalb wird hier in eine eigene lokale Variable kopiert.
local function splitTags(tagString)
  local set = {}
  for token in string.gmatch(tagString or "", "[^,]+") do
    local clean = token:gsub("^%s+", ""):gsub("%s+$", "") -- trimmen
    clean = clean:gsub(":.*$", ""):gsub("%s+$", "")       -- ":0"-Suffix abschneiden
    if clean ~= "" then set[string.lower(clean)] = true end
  end
  return set
end

--- Anfuehrungszeichen/Semikolons entfernen, sonst brechen die Cmd-Strings.
local function sanitizeName(name)
  return (name:gsub('["\';]', " "):gsub("^%s+", ""):gsub("%s+$", ""))
end

--- Alle Gruppen einsammeln (lueckensicher via DataPool statt Index-Schleife).
local function scanGroups()
  local groups = {}
  local root = DataPool() and DataPool().Groups
  if not root then
    Printf("❌ DataPool().Groups nicht erreichbar — Abbruch.")
    return groups
  end

  for i = 1, root:MaxCount() do
    local obj = root:Ptr(i)
    if obj then
      local entry = {
        index = i,
        name  = obj:Get("Name") or ("Group " .. i),
        tags  = obj:Get(TAG_PROPERTY) or "",
      }
      groups[#groups + 1] = entry
      DPrint("📘 Group %03d '%s' | %s: '%s'", entry.index, entry.name, TAG_PROPERTY, entry.tags)
    end
  end
  return groups
end

--- Zwei Schreibweisen erlaubt:
---   layout="X", prefix="Y"                        (Original, ein Layout)
---   layouts={ {layout="X", prefix="Y"}, ... }       (mehrere Layouts)
--- Intern immer als Liste behandeln.
local function layoutListGlobal(cat)
  if cat.layouts then return cat.layouts end
  if cat.layout and cat.prefix then
    return { { layout = cat.layout, prefix = cat.prefix } }
  end
  return {}
end

--- Konfiguration + Matches pruefen, BEVOR irgendetwas an der Show geaendert wird.
local function preflight(categories)
  local problems = 0
  local totalMatches = 0
  local seenSequences = {}
  local requiredFields = { "tag", "sequences", "targets", "groups" }

  -- Layoutnamen muessen eindeutig sein. Zwei Layouts mit demselben Namen
  -- machen jeden Befehl "Set Layout <Name>.<Element>" zur Glueckssache: das
  -- Pult nimmt das erste und meldet am anderen "Illegal Object".
  -- Live aufgetreten 2026-12-18: Layout 2 und 9 hiessen beide "Color".
  do
    local pools = DataPool() and DataPool().Layouts
    if pools then
      local byName = {}
      local okC, cnt = pcall(function() return pools:MaxCount() end)
      if okC and type(cnt) == "number" then
        for n = 1, cnt do
          local okL, l = pcall(function() return pools[n] end)
          if okL and l then
            local okN, nm = pcall(function() return l:Get('NAME') end)
            if okN and type(nm) == "string" and nm ~= "" then
              byName[nm] = byName[nm] or {}
              byName[nm][#byName[nm] + 1] = n
            end
          end
        end
      end
      for _, cat in ipairs(categories) do
        for _, lay in ipairs(layoutListGlobal(cat)) do
          local hits = byName[lay.layout]
          if hits and #hits > 1 then
            local list = {}
            for _, n in ipairs(hits) do list[#list + 1] = tostring(n) end
            Printf("❌ Layoutname '%s' ist nicht eindeutig (Nummern %s).",
              tostring(lay.layout), table.concat(list, ", "))
            Printf("   'Set Layout %s.<Element>' trifft dann nur das erste davon.",
              tostring(lay.layout))
            Printf("   Eines umbenennen, dann Plugin neu starten.")
            problems = problems + 1
          elseif not hits then
            Printf("⚠️ Layout '%s' existiert nicht (Kategorie %s).",
              tostring(lay.layout), tostring(cat.tag))
          end
        end
      end
    end
  end

  for _, cat in ipairs(categories) do
    for _, field in ipairs(requiredFields) do
      if cat[field] == nil then
        Printf("❌ Kategorie '%s': Feld '%s' fehlt in der Konfiguration.", tostring(cat.tag), field)
        problems = problems + 1
      end
    end
    local lays = layoutListGlobal(cat)
    if #lays == 0 then
      Printf("❌ Kategorie '%s': kein Layout konfiguriert (weder layout+prefix noch layouts[]).",
        tostring(cat.tag))
      problems = problems + 1
    end
    for n, lay in ipairs(lays) do
      if not lay.layout then
        Printf("❌ Kategorie '%s': Layout-Eintrag %d ohne layout.", tostring(cat.tag), n)
        problems = problems + 1
      end
      if not lay.prefix then
        Printf("❌ Kategorie '%s': Layout %s ohne prefix.", tostring(cat.tag), tostring(lay.layout))
        problems = problems + 1
      end
    end
  end

  for _, cat in ipairs(categories) do
    if #cat.sequences == 0 then
      Printf("❌ Kategorie '%s': keine Sequences konfiguriert.", cat.tag)
      problems = problems + 1
    end

    if #cat.targets > 0 and #cat.targets ~= #cat.sequences then
      Printf("⚠️ Kategorie '%s': %d Sequences, aber %d Targets — Sequences ohne Target bekommen kein Assign-Kommando.",
        cat.tag, #cat.sequences, #cat.targets)
    end

    for _, seqID in ipairs(cat.sequences) do
      if seenSequences[seqID] then
        Printf("❌ Sequence %d ist in zwei Kategorien konfiguriert (%s und %s).",
          seqID, seenSequences[seqID], cat.tag)
        problems = problems + 1
      end
      seenSequences[seqID] = cat.tag
    end
    totalMatches = totalMatches + #cat.groups
    if #cat.groups == 0 then
      Printf("⚠️ Keine Gruppen mit Tag '%s' gefunden — Cues dieser Kategorie bleiben leer.", cat.tag)
    else
      Printf("✔ Tag '%s': %d Gruppe(n) gefunden.", cat.tag, #cat.groups)
    end
  end

  if totalMatches == 0 then
    Printf("❌ Keine einzige Gruppe hat einen der konfigurierten Tags.")
    Printf("   Tags oben im Debug-Output pruefen — stimmen Tag-Namen bzw. TAG_PROPERTY?")
    problems = problems + 1
  end

  return problems == 0
end

--------------------------------------------------------------------------------

local function main()
  if SAVE_BEFORE then Cmd("SaveShow") end
  Printf("🔍 Sammle Gruppen%s ...", DRY_RUN and " (DRY RUN)" or "")

  -- 1) Gruppen scannen und den Kategorien zuordnen
  local allGroups = scanGroups()
  for _, cat in ipairs(CATEGORIES) do
    cat.groups = {}
    local wanted = string.lower(cat.tag)
    for _, group in ipairs(allGroups) do
      if splitTags(group.tags)[wanted] then
        cat.groups[#cat.groups + 1] = group
      end
    end
  end

  -- 2) Preflight — erst pruefen, dann aendern
  if not preflight(CATEGORIES) then
    Printf("⛔ Abgebrochen, Show wurde NICHT veraendert.")
    return
  end

  -- 3) Sequences neu aufbauen
  for _, cat in ipairs(CATEGORIES) do
    Printf("\n🔧 Kategorie '%s' (%d Sequences, %d Gruppen, %d Layout(s))",
      cat.tag, #cat.sequences, #cat.groups, #layoutListGlobal(cat))

    for i, seqID in ipairs(cat.sequences) do
      local seqObj = ObjectList("Sequence " .. seqID)[1]
      if seqObj and seqObj:Count() > 0 then
        Exec("Delete Sequence " .. seqID .. " Cue Thru /nc")
      elseif not seqObj then
        DPrint("  Sequence %d existiert noch nicht — wird neu angelegt.", seqID)
      end

      for j, groupInfo in ipairs(cat.groups) do
        local name = sanitizeName(groupInfo.name)
        Exec(("Store Sequence %d Cue %d"):format(seqID, j))
        Exec(('Label Sequence %d Cue %d "%s"'):format(seqID, j, name))

        local target = cat.targets[i]
        if target then
          -- Ein Target kann mehrere Adressen tragen ("Sequence A, B, C").
          -- Fuer jede wird ein eigenes Assign erzeugt.
          local assigns = {}
          for part in string.gmatch(target, "[^,]+") do
            local clean = part:gsub("^%s+", ""):gsub("%s+$", "")
            if clean ~= "" then
              assigns[#assigns + 1] = ("Assign Group %d At %s Cue 1 Part 0.*")
                  :format(groupInfo.index, clean)
            end
          end
          -- Pro Layout: nur der CustomText plus dessen `extra`-Befehle.
          -- Die Assigns oben gelten fuer alle Layouts gemeinsam.
          --
          -- WICHTIG: Layoutname UND Elementname in Anfuehrungszeichen.
          -- Live aufgetreten 2026-12-18: "Color Rows" hat ein Leerzeichen.
          -- Ohne Quotes wird der Befehl nicht als Layout-Adresse erkannt,
          -- laeuft fehlerfrei durch und aendert NICHTS (kein Fehler!).
          -- Mit Quotes geht es in beiden Layouts ("Color" und "Color Rows").
          for _, lay in ipairs(layoutListGlobal(cat)) do
            assigns[#assigns + 1] =
                ('Set Layout "%s"."%s%d" Property CustomTextText "%s"')
                :format(lay.layout, lay.prefix, i, name)
            if lay.extra then
              for _, fn in ipairs(lay.extra) do
                assigns[#assigns + 1] = fn(i)
              end
            end
          end
          Exec(("Set Sequence %d Cue %d Property 'command' '%s'")
            :format(seqID, j, table.concat(assigns, "; ")))
        else
          DPrint("  ⚠️ Kein Target fuer %s Sequence %d", cat.tag, seqID)
        end
      end

      Exec(('Label Sequence %d "%s%d"'):format(seqID, layoutListGlobal(cat)[1].prefix, i))
    end
  end

  Printf("\n✅ Fertig: %d Gruppen gesucht, %d Kategorien verarbeitet.%s",
    #allGroups, #CATEGORIES, DRY_RUN and " (DRY RUN — nichts geaendert)" or "")
end

return main
