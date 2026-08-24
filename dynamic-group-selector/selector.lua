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
local CATEGORIES   = {
  {
    tag       = "ColorPicker",
    layout    = "Color",
    prefix    = "ColSelect_",
    sequences = { 2300, 2301, 2302, 2303, 2304, 2305 },
    targets   = {
      "Sequence 5005 Thru 5020",
      "Sequence 5023 Thru 5038",
      "Sequence 5041 Thru 5056",
      "Sequence 5059 Thru 5074",
      "Sequence 5077 Thru 5092",
      "Sequence 5095 Thru 5110",
    },
  },
  {
    tag       = "ColorPhaser",
    layout    = "Color",
    prefix    = "ColPhasSelect_",
    sequences = { 2370 },
    targets   = { "Sequence ColPhaser1FX" },
  },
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
local function splitTags(tagString)
  local set = {}
  for token in string.gmatch(tagString or "", "[^,]+") do
    token = token:gsub("^%s+", ""):gsub("%s+$", "") -- trimmen
    token = token:gsub(":.*$", ""):gsub("%s+$", "") -- ":0"-Suffix abschneiden
    if token ~= "" then set[string.lower(token)] = true end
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

--- Konfiguration + Matches pruefen, BEVOR irgendetwas an der Show geaendert wird.
local function preflight(categories)
  local problems = 0
  local totalMatches = 0
  local seenSequences = {}
  local requiredFields = { "tag", "layout", "prefix", "sequences", "targets", "groups" }

  for _, cat in ipairs(categories) do
    for _, field in ipairs(requiredFields) do
      if cat[field] == nil then
        Printf("❌ Kategorie '%s': Feld '%s' fehlt in der Konfiguration.", tostring(cat.tag), field)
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
    Printf("\n🔧 Kategorie '%s' (%d Sequences, %d Gruppen)", cat.tag, #cat.sequences, #cat.groups)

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
          local cmd1 = ("Assign Group %d At %s Cue 1 Part 0.*"):format(groupInfo.index, target)
          local cmd2 = ('Set Layout %s.%s%d Property CustomTextText "%s"')
              :format(cat.layout, cat.prefix, i, name)
          Exec(("Set Sequence %d Cue %d Property 'command' '%s; %s'"):format(seqID, j, cmd1, cmd2))
        else
          DPrint("  ⚠️ Kein Target fuer %s Sequence %d", cat.tag, seqID)
        end
      end

      Exec(('Label Sequence %d "%s%d"'):format(seqID, cat.prefix, i))
    end
  end

  Printf("\n✅ Fertig: %d Gruppen gesucht, %d Kategorien verarbeitet.%s",
    #allGroups, #CATEGORIES, DRY_RUN and " (DRY RUN — nichts geaendert)" or "")
end

return main
