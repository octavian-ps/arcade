# Data tables: files with the ending .table, made in the Tables panel. Items, quests, shops, languages and whatever a game needs.
# Whoever imports this has scene.arc already.

class Table
  var name = ""
  var about = ""
  var cols = []                  # [name, kind, usual value, choices with commas between them]
  var rows = []                  # one text for every column, the first is the name of the row
  var index = null               # the rows by their names, see table_row
end
var TABLE_KINDS = [["words", "Words"], ["number", "Number"], ["yes", "Yes or No"], ["picture", "Picture"], ["prefab", "Prefab"], ["sound", "Sound"], ["scene", "Scene"], ["object", "Object"], ["effect", "Particle Effect"], ["color", "Color"], ["choice", "Choice"], ["row", "Row of a Table"], ["items", "Items"]]
# Tables the engine knows by their names: [name, title, what it is for, columns, a few rows to begin with]
var READY_TABLES = [
  ["items", "Items", "Everything one can carry. Bag, chests, shops and recipes use it.",
    [["name", "words", "", ""], ["title", "words", "", ""], ["picture", "picture", "", ""], ["about", "words", "", ""], ["kind", "words", "", ""], ["stack", "number", "99", ""], ["weight", "number", "0", ""], ["price", "number", "0", ""], ["slot", "words", "", ""], ["gives", "words", "", ""], ["use", "words", "", ""], ["prefab", "prefab", "", ""]],
    [["coin", "Coin", "", "Everybody takes it.", "money", "9999", "0", "0", "", "", "", ""],
     ["potion", "Red Potion", "", "Heals 50 points.", "drink", "10", "0.5", "20", "", "", "heal 50", ""],
     ["sword", "Iron Sword", "", "Heavy, but sharp.", "weapon", "1", "4", "60", "hand", "strength +10", "", ""],
     ["helmet", "Old Helmet", "", "It has seen better days.", "armor", "1", "2", "35", "head", "armor +10", "", ""],
     ["wood", "Wood", "", "Good for building.", "material", "50", "1", "2", "", "", "", ""],
     ["iron", "Iron", "", "Hot from the mine.", "material", "50", "2", "8", "", "", "", ""]]],
  ["recipes", "Recipes", "What can be made out of what.",
    [["name", "words", "", ""], ["makes", "items", "", ""], ["needs", "items", "", ""], ["place", "words", "", ""]],
    [["Iron Sword", "sword", "wood 1, iron 3", ""], ["Red Potion", "potion", "coin 5", ""]]],
  ["shops", "Shops", "What is sold where.",
    [["name", "words", "", ""], ["title", "words", "", ""], ["sells", "items", "", ""], ["buys", "yes", "true", ""], ["pays", "number", "0.5", ""]],
    [["smith", "The Smith", "potion, helmet 1, iron 20", "true", "0.5"]]],
  ["drops", "Drops", "What enemies and boxes leave behind.",
    [["name", "words", "", ""], ["gives", "items", "", ""]],
    [["wolf", "coin 2-6, potion 1 20%"]]],
  ["quests", "Quests", "What there is to do. The goals are in the table goals.",
    [["name", "words", "", ""], ["title", "words", "", ""], ["about", "words", "", ""], ["after", "row", "", "quests"], ["reward", "items", "", ""], ["points", "number", "0", ""], ["next", "row", "", "quests"], ["tell", "object", "", ""]],
    [["wolves", "Wolves at the Mill", "The miller cannot sleep any more.", "", "coin 50", "40", "", ""]]],
  ["goals", "Goals of Quests", "The steps of every quest. Those with the same stage can be done in any order.",
    [["name", "words", "", ""], ["quest", "row", "", "quests"], ["stage", "number", "1", ""], ["kind", "choice", "collect", "collect,defeat,talk,reach,signal"], ["what", "words", "", ""], ["count", "number", "1", ""], ["words", "words", "", ""], ["where", "object", "", ""]],
    [["wolves 1", "wolves", "1", "defeat", "Wolf", "3", "Drive the wolves away", "Wolf"], ["wolves 2", "wolves", "2", "talk", "Miller", "1", "Tell the miller", "Miller"]]],
  ["effects", "Effects over Time", "Burning, slowed and the like.",
    [["name", "words", "", ""], ["title", "words", "", ""], ["picture", "picture", "", ""], ["seconds", "number", "4", ""], ["hurts", "number", "0", ""], ["kind", "words", "", ""], ["changes", "words", "", ""], ["color", "color", "1,1,1", ""], ["particles", "effect", "", ""]],
    [["burning", "Burning", "", "4", "6", "fire", "", "1,0.45,0.1", ""], ["poisoned", "Poisoned", "", "8", "3", "poison", "", "0.4,0.85,0.25", ""], ["slowed", "Slowed", "", "4", "0", "", "speed *0.5", "0.45,0.7,1", ""], ["stunned", "Stunned", "", "1.5", "0", "", "speed *0", "1,0.9,0.4", ""], ["fast", "Fast", "", "8", "0", "", "speed *1.5", "0.5,1,0.8", ""], ["healing", "Healing", "", "5", "-8", "", "", "0.4,1,0.5", ""], ["shielded", "Shielded", "", "6", "0", "", "armor +50", "0.6,0.75,1", ""]]],
  ["abilities", "Abilities", "Blows, shots and spells, with a pause in between.",
    [["name", "words", "", ""], ["title", "words", "", ""], ["picture", "picture", "", ""], ["way", "choice", "near", "near,shot,around,self"], ["damage", "number", "10", ""], ["kind", "words", "", ""], ["reach", "number", "2", ""], ["wait", "number", "1", ""], ["effect", "row", "", "effects"], ["prefab", "prefab", "", ""], ["particles", "effect", "", ""], ["sound", "sound", "", ""], ["move", "words", "", ""], ["warning", "number", "0", ""]],
    [["bite", "Bite", "", "near", "8", "", "1.8", "1.2", "", "", "", "hurt", "attack"], ["slash", "Slash", "", "near", "20", "", "2.4", "0.6", "", "", "", "hurt", "attack"], ["fireball", "Fireball", "", "shot", "25", "fire", "18", "3", "burning", "", "", "laser", "attack"], ["frost", "Frost Ring", "", "around", "5", "ice", "5", "8", "slowed", "", "", "power", ""], ["heal", "Heal", "", "self", "-30", "", "0", "12", "", "", "", "power", ""]]],
  ["words", "Languages", "Texts in several languages. A text of the game that stands in the first column is shown in the language that is chosen.",
    [["name", "words", "", ""], ["English", "words", "", ""], ["German", "words", "", ""]],
    [["Play", "Play", "Spielen"], ["Settings", "Settings", "Einstellungen"], ["Quit", "Quit", "Beenden"]]],
  ["enemies", "Enemies", "An example of your own table. The component Table Values puts a row into an object.",
    [["name", "words", "", ""], ["prefab", "prefab", "", ""], ["health.points", "number", "50", ""], ["mind.speed", "number", "3", ""], ["stats.level", "number", "1", ""]],
    [["Wolf", "", "40", "4.5", "1"], ["Bear", "", "120", "3", "4"]]],
  ["levels", "Levels", "An example of your own table: read it with the block Value from a Table.",
    [["name", "words", "", ""], ["title", "words", "", ""], ["scene", "scene", "", ""], ["picture", "picture", "", ""], ["seconds", "number", "60", ""]],
    [["1", "The Meadow", "main", "", "60"]]]
]

# ---- questions in words: "has coin 5", "done wolves", "not active wolves", "value brave 3", "level 5" ----
var ASK_KINDS = [["has", "Has an Item"], ["value", "A Value is at least"], ["done", "Quest is done"], ["active", "Quest is going on"], ["new", "Quest was never started"], ["ready", "Only the last Goal is left"], ["wears", "Wears an Item"], ["level", "Has the Level"], ["said", "Was here before"], ["chance", "Chance in Percent"]]

# ---- the file ----
fn table_pack(s) then            # tabs and line ends divide the file
  if find_in(s, "%") >= 0 or find_in(s, "\t") >= 0 or find_in(s, "\n") >= 0 then
    s = join(split_string(join(split_string(join(split_string(s, "%"), "%1"), "\t"), "%5"), "\n"), "%6")
  end
  return s
end
fn table_line(word, list) then
  var out = [word]
  for w in list then
    append_list(out, table_pack(w))
  end
  return join(out, "\t")
end
fn table_text(t) then
  var out = ["arcade-table\t1"]
  if t.about != "" then
    append_list(out, table_line("about", [t.about]))
  end
  for c in t.cols then
    append_list(out, table_line("column", c))
  end
  for r in t.rows then
    append_list(out, table_line("row", r))
  end
  return join(out, "\n") + "\n"
end
fn table_from(name, text) then   # lines it does not understand are left out
  var t = Table()
  t.name = name
  if find_in(text, "\r") >= 0 then
    text = join(split_string(text, "\r"), "")
  end
  for line in split_string(text, "\n") then
    var p = split_string(line, "\t")
    for i in range(1, clamp(len_of(p), 1, 100000)) then
      p[i] = unpack(p[i])
    end
    if p[0] == "about" and len_of(p) > 1 then
      t.about = p[1]
    elif p[0] == "column" and len_of(p) > 1 then
      if p[1] != "" and table_column(t, p[1]) < 0 then
        while len_of(p) < 5 then
          append_list(p, "")
        end
        var known = false
        for k in TABLE_KINDS then
          known = known or k[0] == p[2]
        end
        append_list(t.cols, [p[1], ["words", p[2]][known], p[3], p[4]])
      end
    elif p[0] == "row" and len_of(p) > 1 then
      var row = []
      for i in range(1, len_of(p)) then
        append_list(row, p[i])
      end
      append_list(t.rows, row)
    end
  end
  if len_of(t.cols) == 0 then
    append_list(t.cols, ["name", "words", "", ""])
  end
  for i in range(0, len_of(t.rows)) then
    t.rows[i] = table_fit(t, t.rows[i])
  end
  return t
end
fn table_fit(t, row) then        # exactly one entry for every column
  var out = []
  for i in range(0, len_of(t.cols)) then
    if i < len_of(row) then
      append_list(out, row[i])
    else
      append_list(out, t.cols[i][2])
    end
  end
  return out
end
fn ready_table(name) then
  for r in READY_TABLES then
    if r[0] == name then
      var t = Table()
      t.name = name
      t.about = r[2]
      for c in r[3] then
        append_list(t.cols, copy_list(c))
      end
      for row in r[4] then
        append_list(t.rows, table_fit(t, row))
      end
      return t
    end
  end
  return null
end
var table_files = []             # [name, Table or null]
fn table_path(name) then
  return asset_file("tables", name + ".table")
end
fn table_named(name) then        # null when there is none. Effects and abilities have a few to begin with
  for f in table_files then
    if f[0] == name then
      return f[1]
    end
  end
  var t = null
  if name != "" and exists(table_path(name)) then
    t = table_from(name, read_text(table_path(name)))
  elif name == "effects" or name == "abilities" then
    t = ready_table(name)
  end
  append_list(table_files, [name, t])
  return t
end
fn forget_tables() then
  table_files = []
end

# ---- reading ----
fn table_column(t, name) then    # its place, or -1
  for i in range(0, len_of(t.cols)) then
    if t.cols[i][0] == name then
      return i
    end
  end
  return -1
end
fn table_shelf(name) then        # which of 64 shelves of the index a name lies on
  var n = len_of(name)
  if n == 0 then
    return 0
  end
  var k = n * 5 + abs(char_at(name, 0)) * 3 + abs(char_at(name, n - 1)) * 7 + abs(char_at(name, to_int(n / 2))) * 11
  return k - to_int(k / 64) * 64
end
fn table_row(t, name) then       # the texts of a row, or null
  if t == null then
    return null
  end
  if t.index == null then
    t.index = []
    for i in range(0, 64) then
      append_list(t.index, [])
    end
    for r in t.rows then
      append_list(t.index[table_shelf(r[0])], r)
    end
  end
  for r in t.index[table_shelf(name)] then
    if r[0] == name then
      return r
    end
  end
  return null
end
fn table_worth(kind, s) then     # the text of a cell as a value
  if kind == "number" then
    var v = file_number(s)
    if v == to_int(v) and find_in(s, ".") < 0 then
      return to_int(v)
    end
    return v
  elif kind == "yes" then
    return s == "true"
  end
  return s
end
fn table_cell(t, row, column) then           # null when there is no such column
  var i = table_column(t, column)
  if i < 0 then
    return null
  end
  return table_worth(t.cols[i][1], row[i])
end
# ---- the commands for scripts ----
fn table_value(table, row, column) then      # table_value("items", "sword", "price"), or null
  var t = table_named(table)
  var r = table_row(t, row)
  if r == null then
    return null
  end
  return table_cell(t, r, column)
end
fn table_or(table, row, column, usual) then  # the same with a value for "there is none"
  var v = table_value(table, row, column)
  if v == null then
    return usual
  end
  return v
end
fn table_has(table, row) then
  return table_row(table_named(table), row) != null
end
fn table_rows(table) then        # the names of all rows
  var out = []
  var t = table_named(table)
  if t != null then
    for r in t.rows then
      append_list(out, r[0])
    end
  end
  return out
end
fn table_where(table, column, value) then    # the names of the rows that have this value there
  var out = []
  var t = table_named(table)
  if t != null then
    var i = table_column(t, column)
    if i >= 0 then
      if typeof(value) != "string" then
        value = num(value)
      end
      for r in t.rows then
        if r[i] == value then
          append_list(out, r[0])
        end
      end
    end
  end
  return out
end

# The component Table Values: a row becomes the values of the components. "health.points" is Points of Health.
fn fill_from_table(t) then
  var b = part(t, "table_values")
  var tab = table_named(b.table)
  var r = table_row(tab, [b.row, t.name][b.row == ""])
  if r == null then
    print("There is no row " + [b.row, t.name][b.row == ""] + " in the table " + b.table + " (on " + t.name + ")")
    return 0
  end
  for i in range(1, len_of(tab.cols)) then
    var w = split_string(tab.cols[i][0], ".")
    if len_of(w) == 2 and r[i] != "" then
      var p = part_of(t, w[0])
      if p != null then
        if p.brain != null then
          set_var(w[0], p.brain, w[1], r[i])
        end
      end
    elif w[0] == "color" and tab.cols[i][1] == "color" then
      var c = split_string(r[i], ",")
      if len_of(c) == 3 then
        t.r = file_number(c[0])
        t.g = file_number(c[1])
        t.b = file_number(c[2])
      end
    end
  end
end

# ---- "coin 2-6, Iron Sword 1 10%" ----
# Gives [[name, from, to, chance in percent, was there a number?], ...]. No number is 1.
fn items_from(words) then
  var out = []
  for one in split_string(words, ",") then
    var w = []
    for p in split_string(trim(one), " ") then
      if p != "" then
        append_list(w, p)
      end
    end
    var chance = 100.0
    var a = 1
    var b = 1
    var counted = false
    if len_of(w) > 1 then
      var p = w[len_of(w) - 1]
      if ends_with(p, "%") and is_number(cut(p, 0, len_of(p) - 1)) then
        chance = to_float(p)
        pop_list(w)
      end
    end
    if len_of(w) > 1 then
      var p = split_string(w[len_of(w) - 1], "-")
      if is_number(p[0]) and is_number(p[len_of(p) - 1]) and len_of(p) < 3 then
        a = to_int(clamp(to_float(p[0]), 0, 999999))
        b = to_int(clamp(to_float(p[len_of(p) - 1]), a, 999999))
        counted = true
        pop_list(w)
      end
    end
    if len_of(w) > 0 then
      append_list(out, [join(w, " "), a, b, chance, counted])
    end
  end
  return out
end
# "armor +5, speed *1.2" -> [["armor", 5.0, 1.0], ["speed", 0.0, 1.2]]: what is added, and the times
var changes_known = []           # the same few texts are asked for all the time
fn changes_from(words) then
  if words == "" then
    return []
  end
  for k in changes_known then
    if k[0] == words then
      return k[1]
    end
  end
  var out = []
  for one in split_string(words, ",") then
    var w = split_string(trim(one), " ")
    var how = w[len_of(w) - 1]
    if len_of(w) > 1 and len_of(how) > 1 then
      var v = to_float(cut(how, 1, len_of(how)))
      pop_list(w)
      var name = lower(join(w, " "))
      if how[0] == "*" then
        append_list(out, [name, 0.0, v])
      elif how[0] == "-" then
        append_list(out, [name, 0.0 - v, 1.0])
      elif how[0] == "+" then
        append_list(out, [name, v, 1.0])
      else
        append_list(out, [name, to_float(how), 1.0])
      end
    end
  end
  if len_of(changes_known) < 200 then
    append_list(changes_known, [words, out])
  end
  return out
end

# ---- languages: the table words ----
var language = ""                # the column that is shown, "" is the first one
var language_at = -1
var language_on = false          # there is such a table
var tr_plain = false             # the Tables panel shows what is really written
fn read_languages() then
  var t = table_named("words")
  language_on = t != null
  language_at = 1
  if language_on then
    language_on = len_of(t.cols) > 1
    if table_column(t, language) > 0 then
      language_at = table_column(t, language)
    elif language_on then
      language = t.cols[1][0]
    end
  end
end
fn tr(words) then                # a text in the language that is chosen
  if not language_on or tr_plain then
    return words
  end
  var r = table_row(table_named("words"), words)
  if r == null then
    return words
  end
  if r[language_at] == "" then   # not translated yet
    return [r[1], words][r[1] == ""]
  end
  return r[language_at]
end
fn language_names() then
  var out = []
  var t = table_named("words")
  if t != null then
    for i in range(1, len_of(t.cols)) then
      append_list(out, t.cols[i][0])
    end
  end
  return out
end
