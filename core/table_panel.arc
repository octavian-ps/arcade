# The Tables panel: a small spreadsheet for the files with the ending .table. What games do with them is in tables.arc.
import "./talk_panel.arc"

var tables_list = []             # the names of all tables of the project
var tab = null                   # the open Table
var tab_saved = ""
var tab_words = null             # its text, or null after a change
var tab_at = [0, 0]              # the chosen cell: [column, row]. Row -1 is the head of the column
var tab_to = [0, 0]              # and the other corner, when several are chosen
var tab_top = 0.0
var tab_left = 0.0
var tab_find = ""
var tab_pulls = false            # the mouse is choosing cells
var tab_wide = []                # the width of every column
var tab_bad = []                 # [column, row, what is wrong]
var TAB_ROW = 22.0
var TAB_NUMBERS = 34.0           # the width of the row numbers
# The notes behind values of components and in blocks, and the table whose rows they mean.
var ROW_KINDS = [["item", "items"], ["quest", "quests"], ["recipe", "recipes"], ["shop", "shops"], ["status", "effects"], ["ability", "abilities"], ["drop", "drops"]]
fn row_words(kind) then          # for words_for: what one can choose from, or null
  if kind == "talk" then
    return pairs_of(talks_list)
  elif kind == "table" then
    return pairs_of(tables_list)
  elif kind == "page" then
    return pairs_of(UI_PAGES)
  elif kind == "language" then
    return pairs_of(language_names())
  end
  for k in ROW_KINDS then
    if k[0] == kind then
      return pairs_of(table_rows(k[1]))
    end
  end
  return null
end
fn pairs_of(names) then
  var out = []
  for n in names then
    append_list(out, [n, n])
  end
  return out
end

# ---- the file ----
fn read_tables() then            # with refresh_files
  tables_list = asset_names("table", "")
  forget_tables()
  if tab != null then
    if not contains(tables_list, tab.name) then
      tab = null
    elif read_text(table_path(tab.name)) != tab_saved then
      open_table(tab.name)
    end
  end
end
fn open_table(name) then
  keep_table()
  tab_saved = read_text(table_path(name))
  tab = table_from(name, tab_saved)
  tab_at = [0, 0]
  tab_to = [0, 0]
  tab_top = 0.0
  tab_left = 0.0
  tab_find = ""
  tab_changed()
end
fn open_table_text() then
  if tab_words == null then
    tab_words = table_text(tab)
  end
  return tab_words
end
fn keep_table() then
  if tab != null then
    if open_table_text() != tab_saved then
      tab_saved = tab_words
      write_text(own_file(table_path(tab.name)), tab_words)
      forget_tables()
    end
  end
end
fn put_table(f) then             # undo: [name, text]
  if f[0] == "" then
    return 0
  end
  var other = true
  if tab != null then
    other = tab.name != f[0]
  end
  if other then
    open_table(f[0])
  end
  if open_table_text() != f[1] then
    tab = table_from(f[0], f[1])
    tab_changed()
    keep_table()
  end
end
fn create_table(name) then
  if contains(tables_list, name) then
    complain("There is already a table named " + name + ".")
    return 0
  end
  keep_table()
  var t = ready_table(name)
  if t == null then
    t = Table()
    t.name = name
    t.cols = [["name", "words", "", ""], ["title", "words", "", ""], ["picture", "picture", "", ""], ["amount", "number", "1", ""]]
    t.rows = [["first", "First", "", "1"]]
  end
  write_text(PROJECT + "/" + new_folder + name + ".table", table_text(t))
  refresh_files()
  open_table(name)
  show_tab("Tables")
end

fn forget_open(kind, name) then  # before the file goes away or gets another name
  if kind == "table" and tab != null then
    if tab.name == name then
      keep_table()
      tab = null
    end
  elif kind == "talk" and open_talk_name() == name then
    keep_talk()
    close_talk()
  end
end
# A file got another name: the cells and the talks that mean it follow.
fn renamed_in_tables(kind, old, new) then
  for f in project_files then
    var path = PROJECT + "/" + f
    if ends_with(f, ".table") then
      var t = table_from("", read_text(path))
      var was = table_text(t)
      for c in t.cols then
        if c[1] == "row" and kind == "table" and c[3] == old then
          c[3] = new
        end
      end
      for i in range(0, len_of(t.cols)) then
        if t.cols[i][1] == kind then
          for r in t.rows then
            if r[i] == old then
              r[i] = new
            end
          end
        end
      end
      if table_text(t) != was then
        write_text(path, table_text(t))
      end
    elif ends_with(f, ".talk") and contains(["picture", "sound"], kind) then
      var was = read_text(path)
      var now = visual_renamed(was, kind, old, new)
      if now != was then
        write_text(path, "talk\t1\n" + cut(now, 9, len_of(now)))
      end
    end
  end
end

# ---- changing it ----
fn tab_changed() then            # after everything that changes the table
  tab_words = null
  tab.index = null
  tab_wide = []
  for i in range(0, len_of(tab.cols)) then
    var wide = clamp(text_width(f_bold, tab.cols[i][0]) + 30, 70, 260)
    var most = [230, 330][i == 0 or tab.cols[i][1] == "words"]
    for r in tab.rows then
      if wide < most and len_of(r[i]) * 9 > wide - 26 then
        wide = clamp(text_width(f_ui, r[i]) + 26, wide, most)
      end
    end
    append_list(tab_wide, floor(wide))
  end
  for p in [tab_at, tab_to] then
    p[0] = clamp(p[0], 0, len_of(tab.cols) - 1)
    p[1] = clamp(p[1], -1, clamp(len_of(tab.rows) - 1, 0, 999999))
  end
  tab_check()
end
fn tab_check() then              # what cannot be right
  tab_bad = []
  var seen = Table()
  seen.rows = []
  for y in range(0, len_of(tab.rows)) then
    var r = tab.rows[y]
    if r[0] == "" then
      append_list(tab_bad, [0, y, "Every row needs a name."])
    elif table_row(seen, r[0]) != null then
      append_list(tab_bad, [0, y, "The name " + r[0] + " is there twice. Only the first one counts."])
    else
      append_list(seen.index[table_shelf(r[0])], r)
    end
  end
  for x in range(0, len_of(tab.cols)) then
    var c = tab.cols[x]
    if c[1] == "number" then
      for y in range(0, len_of(tab.rows)) then
        if tab.rows[y][x] != "" and not is_number(tab.rows[y][x]) then
          append_list(tab_bad, [x, y, "This is not a number."])
        end
      end
    elif c[1] == "row" or c[1] == "items" or c[1] == "choice" then
      var from = ["items", c[3]][c[1] == "row"]
      for y in range(0, len_of(tab.rows)) then
        var s = tab.rows[y][x]
        if s != "" then
          if c[1] == "choice" then
            if not contains(split_string(c[3], ","), s) then
              append_list(tab_bad, [x, y, s + " is none of the choices: " + c[3]])
            end
          elif c[1] == "row" then
            if not tab_knows(from, s) then
              append_list(tab_bad, [x, y, "There is no row " + s + " in the table " + from + "."])
            end
          elif contains(tables_list, "items") then
            for one in items_from(s) then
              if not tab_knows("items", one[0]) then
                append_list(tab_bad, [x, y, "There is no " + one[0] + " in the table items."])
              end
            end
          end
        end
      end
    end
  end
end
fn tab_knows(table, row) then
  if table == tab.name then
    return table_row(tab, row) != null
  end
  return table_has(table, row)
end
fn tab_set(x, y, words) then
  words = plain(words)
  if tab.cols[x][1] != "words" then
    words = trim(words)
  end
  if tab.rows[y][x] != words then
    tab.rows[y][x] = words
    tab_changed()
  end
end
fn tab_box() then                # the chosen cells: [first column, first row, last column, last row]
  return tile_box(tab_at, tab_to)
end
fn tab_new_row(at, from) then    # from: the row it is a copy of, or null
  var row = []
  if from == null then
    row = table_fit(tab, [])
  else
    row = copy_list(from)
  end
  var word = "new"
  if from != null and row[0] != "" then
    word = row[0]
  end
  var name = word
  var n = 1
  while table_row(tab, name) != null then
    n = n + 1
    name = word + " " + to_string(n)
  end
  row[0] = name
  insert_at(tab.rows, at, row)
  tab_choose(0, at)
  tab_changed()
end
fn tab_choose(x, y) then
  tab_at = [x, y]
  tab_to = [x, y]
  tab_show = true
end
var tab_show = false             # scrolls until the chosen cell can be seen
fn tab_new_column() then
  var n = 1
  while table_column(tab, "column_" + to_string(n)) >= 0 then
    n = n + 1
  end
  append_list(tab.cols, ["column_" + to_string(n), "words", "", ""])
  for r in tab.rows then
    append_list(r, "")
  end
  tab_choose(len_of(tab.cols) - 1, -1)
  tab_changed()
  focus_on("table column name", tab.cols[tab_at[0]][0])
end
fn tab_swap_columns(a, b) then
  for r in with_first(tab.rows, [tab.cols]) then
    var was = r[a]
    r[a] = r[b]
    r[b] = was
  end
  tab_choose(b, -1)
  tab_changed()
end
fn tab_copy() then
  var b = tab_box()
  var out = []
  for y in range(clamp(b[1], 0, 999999), b[3] + 1) then
    var row = []
    for x in range(b[0], b[2] + 1) then
      append_list(row, tab.rows[y][x])
    end
    append_list(out, join(row, "\t"))
  end
  clipboard_set(join(out, "\n"))
  say("Copied " + to_string(len_of(out)) + [" rows.", " row."][len_of(out) == 1] + " It can also be put into another spreadsheet.")
end
fn tab_paste() then              # also from another spreadsheet: new rows are made when there are not enough
  var text = join(split_string(clipboard_get(), "\r"), "")
  while ends_with(text, "\n") then
    text = cut(text, 0, len_of(text) - 1)
  end
  if text == "" then
    return 0
  end
  var b = tab_box()
  var y = clamp(b[1], 0, 999999)
  var lines_ = split_string(text, "\n")
  if len_of(lines_) == 1 and find_in(text, "\t") < 0 then          # one text goes into all chosen cells
    for r in range(y, b[3] + 1) then
      for x in range(b[0], b[2] + 1) then
        tab.rows[r][x] = plain(text)
      end
    end
  else
    for l in lines_ then
      if y >= len_of(tab.rows) then
        append_list(tab.rows, table_fit(tab, []))
      end
      var x = b[0]
      for w in split_string(l, "\t") then
        if x < len_of(tab.cols) then
          tab.rows[y][x] = plain(w)
        end
        x = x + 1
      end
      y = y + 1
    end
    tab_to = [clamp(b[0] + len_of(split_string(lines_[0], "\t")) - 1, 0, len_of(tab.cols) - 1), y - 1]
    tab_at = [b[0], b[1]]
  end
  tab_changed()
end
fn table_action(what) then       # everything the menus can do
  if what == "manual" then
    open_help("game-systems.html")
    return 0
  end
  if tab == null then
    return 0
  end
  var b = tab_box()
  var x = tab_at[0]
  var y = clamp(tab_at[1], 0, 999999)
  if what == "row" then
    tab_new_row(len_of(tab.rows), null)
  elif what == "row above" then
    tab_new_row(y, null)
  elif what == "double" and len_of(tab.rows) > 0 then
    tab_new_row(y + 1, tab.rows[y])
  elif what == "delete rows" then
    var left = []
    for i in range(0, len_of(tab.rows)) then
      if i < b[1] or i > b[3] then
        append_list(left, tab.rows[i])
      end
    end
    tab.rows = left
    tab_choose(x, clamp(b[1], 0, clamp(len_of(left) - 1, 0, 999999)))
    tab_changed()
  elif (what == "up" and y > 0) or (what == "down" and y < len_of(tab.rows) - 1) then
    var to = y + [1, -1][what == "up"]
    var was = tab.rows[to]
    tab.rows[to] = tab.rows[y]
    tab.rows[y] = was
    tab_choose(x, to)
    tab_changed()
  elif what == "column" then
    tab_new_column()
  elif what == "delete column" and x > 0 then
    remove_at(tab.cols, x)
    for r in tab.rows then
      remove_at(r, x)
    end
    tab_choose(clamp(x, 0, len_of(tab.cols) - 1), -1)
    tab_changed()
  elif what == "left" and x > 1 then
    tab_swap_columns(x, x - 1)
  elif what == "right" and x > 0 and x < len_of(tab.cols) - 1 then
    tab_swap_columns(x, x + 1)
  elif what == "sort" then       # by the chosen column
    var list = []
    for r in tab.rows then
      append_list(list, r)
    end
    tab.rows = tab_sorted(list, x, tab.cols[x][1] == "number")
    tab_changed()
  elif what == "copy" then
    tab_copy()
  elif what == "paste" then
    tab_paste()
  elif what == "clear" and b[1] >= 0 then
    for r in range(b[1], b[3] + 1) then
      for c in range(clamp(b[0], [0, 1][b[2] > 0], 999), b[2] + 1) then      # the name stays when more is chosen
        if r < len_of(tab.rows) then
          tab.rows[r][c] = ""
        end
      end
    end
    tab_changed()
  end
end
fn tab_before(a, b, numbers) then
  if numbers then
    return file_number(a) <= file_number(b)
  end
  for i in range(0, clamp(len_of(a), 0, len_of(b))) then
    var p = char_at(lower(a), i)
    var q = char_at(lower(b), i)
    if p != q then
      return p < q
    end
  end
  return len_of(a) <= len_of(b)
end
fn tab_sorted(list, x, numbers) then         # keeps the order of equal ones
  var n = len_of(list)
  if n < 2 then
    return list
  end
  var half = to_int(n / 2)
  var a = []
  var b = []
  for i in range(0, n) then
    append_list([b, a][i < half], list[i])
  end
  a = tab_sorted(a, x, numbers)
  b = tab_sorted(b, x, numbers)
  var out = []
  var i = 0
  var k = 0
  while len_of(out) < n then
    var first = k >= len_of(b)
    if not first and i < len_of(a) then
      first = tab_before(a[i][x], b[k][x], numbers)
    end
    if first then
      append_list(out, a[i])
      i = i + 1
    else
      append_list(out, b[k])
      k = k + 1
    end
  end
  return out
end

# ---- one cell ----
fn tab_offers(x) then            # what the arrow of a cell shows, or null
  var c = tab.cols[x]
  if c[1] == "choice" then
    return pairs_of(split_string(c[3], ","))
  elif c[1] == "row" or c[1] == "items" then
    var from = ["items", c[3]][c[1] == "row"]
    if from == tab.name then
      return pairs_of(table_rows_of(tab))
    end
    return pairs_of(table_rows(from))
  elif contains(["picture", "prefab", "sound", "scene", "object", "effect"], c[1]) then
    var out = []
    for o in words_for([c[1], "texture"][c[1] == "picture"]) then
      if o[0] != "(none)" and (o[0] != "-" or len_of(out) > 0) then
        append_list(out, o)
      end
    end
    return out
  end
  return null
end
fn table_rows_of(t) then
  var out = []
  for r in t.rows then
    append_list(out, r[0])
  end
  return out
end
fn tab_edit(x, y) then
  tab_choose(x, y)
  if y >= 0 and y < len_of(tab.rows) then
    var kind = tab.cols[x][1]
    if kind == "yes" then
      tab_set(x, y, ["true", "false"][tab.rows[y][x] == "true"])
    else
      focus_on("table cell", tab.rows[y][x])
    end
  end
end
fn tab_draw_cell(x, y, cx, cy, w, h) then
  var c = tab.cols[x]
  var s = tab.rows[y][x]
  var left = cx + 6
  if c[1] == "yes" then
    field_plate(cx + 6, cy + 4, 14, 14)
    if s == "true" then
      icon("check", cx + 6, cy + 4, 13, C_WHITE)
    end
    return 0
  elif c[1] == "color" then
    var a = graph_numbers(s, 3)
    fill(a, cx + 6, cy + 5, 26, 12)
    left = cx + 38
  elif c[1] == "picture" and s != "" then
    if file_named(s) != "" then
      image_2d(picture_named(own_file(asset_file("textures", s))), cx + 5, cy + 2, 18, 18, [1, 1, 1])
      left = cx + 27
    end
  end
  if c[1] == "number" then
    label(fit(s, w - 12), floor(cx + w - 8 - text_width(f_ui, fit(s, w - 12))), cy + 15, C_TEXT)
  else
    label(fit(s, cx + w - left - 5), left, cy + 15, [C_TEXT, C_WHITE][x == 0])
  end
end
fn tab_bad_of(x, y) then
  for b in tab_bad then
    if b[0] == x and b[1] == y then
      return b[2]
    end
  end
  return ""
end

# ---- the panel ----
fn table_panel(x, y, w, h) then
  fill(C_PANEL, x, y, w, 27)
  if tab == null then
    table_welcome(x, y, w, h)
    return 0
  end
  icon("grid", x + 8, y + 6, 15, shade("8FD18A"))
  var cw = clamp(w * 0.2, 90, 170)
  var list = pairs_of(tables_list)
  append_list(list, ["-", ""])
  append_list(list, ["(new)", "New Table..."])
  var other = ui_choice("table open", tab.name, tab.name, list, x + 28, y + 4, cw, 19)
  if other == "(new)" then
    do_action("new table")
    return 0
  elif other != tab.name then
    open_table(other)
    return 0
  end
  var bx = x + 34 + cw
  if ui_button("Add Row", bx, y + 4, 70, 19) then
    table_action("row")
  end
  if ui_button("Add Column", bx + 76, y + 4, 88, 19) then
    table_action("column")
  end
  if w > 620 then
    if len_of(tab_bad) > 0 then
      icon("error", bx + 176, y + 6, 14, C_RED)
      icon("mark", bx + 176, y + 6, 14, C_WHITE)
      var words = [to_string(len_of(tab_bad)) + " problems", "1 problem"][len_of(tab_bad) == 1]
      label(words, bx + 195, y + 18, C_TEXT)
      if over(bx + 174, y + 3, 96, 21) then
        hint("table bad", tab_bad[0][2])
        if clicked[1] then
          tab_find = ""
          tab_choose(tab_bad[0][0], tab_bad[0][1])
        end
      end
    end
    tab_find = ui_search("table find", tab_find, x + w - 190, y + 4, 156, 19)
  end
  if icon_button("dots", x + w - 26, y + 4, 20, 19, false, "") then
    open_menu("action", tab_menu(), mouse_x - 200, y + 26, 200)
  end
  if picked != null then
    if picked[0] == "table cell" then
      var s = picked[1]
      var row = tab.rows[clamp(tab_at[1], 0, len_of(tab.rows) - 1)]
      if tab.cols[tab_at[0]][1] == "items" and trim(row[tab_at[0]]) != "" then       # one more
        s = row[tab_at[0]] + ", " + s
      end
      focus = ""
      tab_set(tab_at[0], tab_at[1], s)
      picked = null
    end
  end
  tab_bar(x, y + 27, w)
  tab_grid(x, y + 56, w, h - 56)
  tab_keys()
end
fn tab_menu() then
  return [["table row above", "New Row Above"], ["table double", "Duplicate Row", "Ctrl+D"], ["table up", "Move Row Up"], ["table down", "Move Row Down"], ["table delete rows", "Delete Rows"], ["-", ""], ["table copy", "Copy", "Ctrl+C"], ["table paste", "Paste", "Ctrl+V"], ["table clear", "Empty the Cells", "Del"], ["table sort", "Sort by This Column"], ["-", ""], ["new table", "New Table..."], ["table manual", "Manual: Tables"]]
end
fn tab_bar(x, y, w) then         # the chosen cell in full width, or the chosen column
  fill(C_PANEL, x, y, w, 29)
  fill(C_LINE, x, y + 28, w, 1)
  var c = tab.cols[tab_at[0]]
  if tab_at[1] < 0 then
    var px = x + 8
    label("Column", px, y + 18, C_DIM)
    var name = ui_text("table column name", c[0], px + 50, y + 4, 120, 20)
    if name != c[0] and tab_at[0] > 0 then
      name = trim(name)
      if name == "" or table_column(tab, name) >= 0 then
        complain("Every column needs a name of its own.")
      else
        c[0] = name
        tab_changed()
      end
    end
    var kind = ui_choice("table column kind", c[1], word_for(TABLE_KINDS, c[1]), TABLE_KINDS, px + 176, y + 4, 130, 20)
    if kind != c[1] then
      c[1] = kind
      c[3] = ["", "one,two"][kind == "choice"]
      tab_changed()
    end
    px = px + 316
    if c[1] == "choice" then
      label("Choices", px, y + 18, C_DIM)
      var s = ui_text("table column choices", c[3], px + 52, y + 4, 150, 20)
      if s != c[3] then
        var out = []
        for one in split_string(s, ",") then
          append_list(out, trim(one))
        end
        c[3] = join(out, ",")
        tab_changed()
      end
      px = px + 212
    elif c[1] == "row" then
      label("Table", px, y + 18, C_DIM)
      var s = ui_choice("table column from", c[3], c[3], pairs_of(tables_list), px + 40, y + 4, 120, 20)
      if s != c[3] then
        c[3] = s
        tab_changed()
      end
      px = px + 170
    end
    if px + 150 < x + w then
      label("Usual", px, y + 18, C_DIM)
      var s = ui_text("table column usual", c[2], px + 38, y + 4, 76, 20)
      if s != c[2] then
        c[2] = trim(s)
        tab_words = null
      end
      px = px + 124
    end
    if tab_at[0] > 0 and px + 74 < x + w then
      if icon_button("left", px, y + 4, 21, 20, false, "Move it to the left") then
        table_action("left")
      elif icon_button("right", px + 24, y + 4, 21, 20, false, "Move it to the right") then
        table_action("right")
      elif icon_button("close", px + 48, y + 4, 21, 20, false, "Delete this column") then
        table_action("delete column")
      end
    end
    return 0
  end
  if tab_at[1] >= len_of(tab.rows) then
    label(fit(tab.about, w - 20), x + 8, y + 18, C_DIM)
    return 0
  end
  var row = tab.rows[tab_at[1]]
  var words = fit(row[0], 110) + "  /  " + fit(c[0], 110)
  label(words, x + 8, y + 18, C_DIM)
  var px = x + 20 + text_width(f_ui, words)
  var bad = tab_bad_of(tab_at[0], tab_at[1])
  if bad != "" then
    var wide = text_width(f_ui, fit(bad, w * 0.4)) + 12
    label(fit(bad, w * 0.4), x + w - wide, y + 18, C_RED)
    w = w - wide
  end
  if c[1] == "yes" then
    if ui_check(row[tab_at[0]] == "true", px, y + 7) != (row[tab_at[0]] == "true") then
      tab_edit(tab_at[0], tab_at[1])
    end
  elif c[1] == "color" then
    var was = graph_numbers(row[tab_at[0]], 3)
    var now = ui_color("table color " + to_string(tab_at[0]) + " " + to_string(tab_at[1]), was, px, y + 5, 60, 19)
    if graph_far(was, now) then
      tab_set(tab_at[0], tab_at[1], join(split_string(color_words(now), " "), ""))
    end
  else
    var offers = tab_offers(tab_at[0])
    var room = x + w - px - 10 - 22 * (offers != null)
    var s = ui_text("table line", row[tab_at[0]], px, y + 4, room, 20)
    if s != row[tab_at[0]] then
      tab_set(tab_at[0], tab_at[1], s)
    end
    if offers != null then
      if icon_button("down", px + room + 1, y + 4, 20, 20, false, "") then
        if len_of(offers) > 0 then
          open_menu("table cell", offers, px + room - 180, y + 25, 200)
        else
          say("There is nothing to choose from yet.")
        end
      end
    end
  end
end
fn tab_x(c) then                 # how far from the row numbers a column begins. The names always stay in sight
  if c == 0 then
    return 0
  end
  var out = 0 - tab_left
  for i in range(0, c) then
    out = out + tab_wide[i]
  end
  return out
end
fn tab_grid(x, y, w, h) then
  fill(shade("2B2B2B"), x, y, w, h)
  var shown = []                 # the numbers of the rows that fit the search
  var need = lower(trim(tab_find))
  for i in range(0, len_of(tab.rows)) then
    if need == "" then
      append_list(shown, i)
    elif find_in(lower(join(tab.rows[i], " ")), need) >= 0 then
      append_list(shown, i)
    end
  end
  var full = TAB_NUMBERS
  for v in tab_wide then
    full = full + v
  end
  var room = h - TAB_ROW - BAR_W * (full > w)
  var high = (len_of(shown) + 1) * TAB_ROW
  var wide = w - BAR_W * (high > room)
  if over(x, y, w, h) and wheel != 0 then
    if held[353] then
      tab_left = tab_left - wheel * 60
    else
      tab_top = tab_top - wheel * 44
    end
  end
  if tab_show then
    tab_show = false
    var at = clamp(index_in(shown, tab_to[1]), 0, 999999) * TAB_ROW
    tab_top = clamp(tab_top, at + TAB_ROW - room, clamp(at, at + TAB_ROW - room, 999999))
    if tab_to[0] > 0 then
      var left = tab_x(tab_to[0]) + tab_left
      var least = left + tab_wide[tab_to[0]] - (wide - TAB_NUMBERS)
      tab_left = clamp(tab_left, least, clamp(left - tab_wide[0], least, 999999))
    end
  end
  tab_left = clamp(tab_left, 0, clamp(full - wide, 0, 999999))
  tab_top = clamp(tab_top, 0, clamp(high - room, 0, 999999))
  tab_top = scrollbar("table rows", x + w - BAR_W, y + TAB_ROW, room, high, tab_top)
  if full > w then                         # sideways, a bar of its own: the other one stands upright
    var by = y + h - BAR_W
    var long = clamp(w * w / full, 30, w)
    var bx = x + (w - long) * tab_left / (full - wide)
    fill(shade("303030"), x, by, w, BAR_W)
    plate(shade([["5C5C5C", "747474"][over(x, by, w, BAR_W)], "8A8A8A"][drag_id == "table side"]), bx, by + 1, long, BAR_W - 2)
    if over(x, by, w, BAR_W) and clicked[1] then
      drag_id = "table side"
      clicked[1] = 0
    end
    if drag_id == "table side" then
      tab_left = clamp(tab_left + look_x * (full - wide) / (w - long + 0.001), 0, full - wide)
      if not button[1] then
        drag_id = ""
      end
    end
  end
  var b = tab_box()
  # which cell is under the mouse
  var mx = -9
  var my = -9
  var px = 0
  for i in range(0, len_of(tab.cols)) then
    px = x + TAB_NUMBERS + tab_x(i)
    if mouse_x >= px and mouse_x < px + tab_wide[i] and mouse_x >= x + TAB_NUMBERS and mx != 0 then
      mx = i
    end
  end
  var line = to_int(floor((mouse_y - y - TAB_ROW + tab_top) / TAB_ROW))
  if mouse_y < y + TAB_ROW then
    my = -1
  elif line >= 0 and line < len_of(shown) then
    my = shown[line]
  end
  if not over(x, y, wide, room + TAB_ROW) then
    my = -9
  end
  if my != -9 and clicked[1] and focus == "" and mouse_x < x + TAB_NUMBERS and my >= 0 then      # the number: the whole row
    tab_at = [0, my]
    tab_to = [len_of(tab.cols) - 1, my]
    clicked[1] = 0
  end
  if my != -9 and mx != -9 and (clicked[1] or clicked[3]) then
    var on_field = focus == "table cell" and mx == tab_at[0] and my == tab_at[1]
    if not on_field then
      if clicked[3] then
        if mx < b[0] or mx > b[2] or my < b[1] or my > b[3] then
          tab_choose(mx, my)
        end
        if focus == "table cell" then
          tab_type()
        end
        if my < 0 then
          open_menu("action", [["table left", "Move to the Left"], ["table right", "Move to the Right"], ["table sort", "Sort by This Column"], ["-", ""], ["table delete column", "Delete Column"]], mouse_x, mouse_y, 170)
        else
          open_menu("action", tab_menu(), mouse_x, mouse_y, 200)
        end
      else
        if focus == "table cell" then
          tab_type()
        end
        focus = ""
        if held[353] and my >= 0 then
          tab_to = [mx, my]
        elif clicks == 2 or (my >= 0 and tab.cols[mx][1] == "yes") then
          tab_edit(mx, my)
        else
          tab_at = [mx, my]
          tab_to = [mx, my]
          tab_pulls = my >= 0
        end
        clicked[1] = 0
      end
    end
  elif tab_pulls and button[1] and mx != -9 and my >= 0 then
    tab_to = [mx, my]
  end
  tab_pulls = tab_pulls and button[1]
  b = tab_box()
  # the rows
  window_clip(x, y + TAB_ROW, wide, room)
  var first = to_int(tab_top / TAB_ROW)
  var most = clamp(first + to_int(room / TAB_ROW) + 2, 0, len_of(shown))
  for k in range(first, most) then
    var i = shown[k]
    var cy = floor(y + TAB_ROW + k * TAB_ROW - tab_top)
    if k - to_int(k / 2) * 2 == 1 then
      fill(shade("303030"), x, cy, wide, TAB_ROW)
    end
    for k2 in range(1, len_of(tab.cols) + 1) then
      var c = [k2, 0][k2 == len_of(tab.cols)]              # the names last, over the others
      px = x + TAB_NUMBERS + tab_x(c)
      if px + tab_wide[c] > x and px < x + wide then
        if c == 0 then
          fill(shade("2F2F2F"), px, cy, tab_wide[c], TAB_ROW)
        end
        if c >= b[0] and c <= b[2] and i >= b[1] and i <= b[3] then
          fill(shade("2C5D87"), px, cy, tab_wide[c], TAB_ROW)
        end
        tab_draw_cell(c, i, px, cy, tab_wide[c], TAB_ROW)
        fill(shade("232323"), px + tab_wide[c] - 1, cy, 1, TAB_ROW)
      end
    end
    fill(shade("353535"), x, cy, TAB_NUMBERS, TAB_ROW)
    label(to_string(i + 1), floor(x + TAB_NUMBERS - 8 - text_width(f_ui, to_string(i + 1))), cy + 15, C_DIM)
  end
  for e in tab_bad then          # a red corner
    var k = index_in(shown, e[1])
    if k >= first and k < most then
      px = x + TAB_NUMBERS + tab_x(e[0])
      var cy = floor(y + TAB_ROW + k * TAB_ROW - tab_top)
      if px >= x + TAB_NUMBERS + tab_wide[0] or e[0] == 0 then
        fill(C_RED, px, cy + 1, 3, TAB_ROW - 2)
      end
      if mx == e[0] and my == e[1] then
        hint("table bad " + to_string(e[0]) + " " + to_string(e[1]), e[2])
      end
    end
  end
  var ny = y + TAB_ROW + len_of(shown) * TAB_ROW - tab_top
  if tab_find == "" then
    label("+  New row", x + TAB_NUMBERS + 6, ny + 15, C_DIM)
    if over(x, ny, wide, TAB_ROW) and clicked[1] then
      table_action("row")
    end
  elif len_of(shown) == 0 then
    label("Nothing found.", x + TAB_NUMBERS + 6, ny + 15, C_DIM)
  end
  if focus == "table cell" then            # typing right in the cell, wider when the text is long
    var k = index_in(shown, tab_at[1])
    px = x + TAB_NUMBERS + tab_x(tab_at[0])
    if k < 0 or tab_at[1] >= len_of(tab.rows) then
      focus = ""
    else
      tab_type_at = [px, y + TAB_ROW + k * TAB_ROW - tab_top, clamp(text_width(f_ui, focus_text) + 24, tab_wide[tab_at[0]], clamp(x + wide - px, 40, 9999))]
      tab_type()
    end
  end
  window_unclip()
  # the heads of the columns
  window_clip(x, y, wide, TAB_ROW)
  fill(shade("3E3E3E"), x, y, w, TAB_ROW)
  for k2 in range(1, len_of(tab.cols) + 1) then
    var c = [k2, 0][k2 == len_of(tab.cols)]
    px = x + TAB_NUMBERS + tab_x(c)
    if c == 0 then
      fill(shade("3E3E3E"), px, y, tab_wide[c], TAB_ROW)
    end
    if tab_at[1] < 0 and tab_at[0] == c then
      fill(shade("2C5D87"), px, y, tab_wide[c], TAB_ROW)
    end
    bold(fit(tab.cols[c][0], tab_wide[c] - 12), px + 6, y + 15, C_WHITE)
    fill(shade("232323"), px + tab_wide[c] - 1, y, 1, TAB_ROW)
    if mx == c and my == -1 then
      hint("table head " + tab.cols[c][0], word_for(TABLE_KINDS, tab.cols[c][1]) + ". Click to change this column.")
    end
  end
  fill(shade("3E3E3E"), x, y, TAB_NUMBERS, TAB_ROW)
  window_unclip()
  fill(C_LINE, x, y + TAB_ROW - 1, w, 1)
end
var tab_type_at = [0, 0, 100]
fn tab_type() then               # one frame of typing in the chosen cell
  var words = focus_text
  var tabbed = was_hit(hits, "tab")
  var entered = was_hit(hits, "enter")
  var done = draw_typing(tab_type_at[0], tab_type_at[1], tab_type_at[2], TAB_ROW)
  if done == 1 then
    tab_set(tab_at[0], tab_at[1], focus_text)
    if tabbed and tab_at[0] < len_of(tab.cols) - 1 then
      tab_choose(tab_at[0] + 1, tab_at[1])
    elif entered and tab_at[1] < len_of(tab.rows) - 1 then
      tab_choose(tab_at[0], tab_at[1] + 1)
    end
    hits = []
    fresh = []
  end
end
fn tab_keys() then
  if active_tab != "Tables" or focus != "" or menu != null or naming != "" or finder or tap then
    return 0
  end
  if held[352] then
    for k in [["c", "copy"], ["v", "paste"], ["d", "double"]] then
      if was_hit(fresh, k[0]) then
        table_action(k[1])
      end
    end
    if was_hit(fresh, "x") then
      table_action("copy")
      table_action("clear")
    elif was_hit(fresh, "a") and len_of(tab.rows) > 0 then
      tab_at = [0, 0]
      tab_to = [len_of(tab.cols) - 1, len_of(tab.rows) - 1]
    end
    return 0
  end
  for k in [["left", -1, 0], ["right", 1, 0], ["up", 0, -1], ["down", 0, 1], ["tab", 1, 0]] then
    if was_hit(hits, k[0]) then
      var x = clamp(tab_to[0] + k[1], 0, len_of(tab.cols) - 1)
      var y = clamp(tab_to[1] + k[2], -1, clamp(len_of(tab.rows) - 1, 0, 999999))
      if held[353] and k[0] != "tab" then
        tab_to = [x, clamp(y, 0, 999999)]
        tab_show = true
      else
        tab_choose(x, y)
      end
    end
  end
  if was_hit(fresh, "delete") or was_hit(fresh, "backspace") then
    table_action("clear")
  elif was_hit(fresh, "enter") and tab_at[1] >= 0 then
    tab_edit(tab_at[0], tab_at[1])
  elif typed != "" and tab_at[1] >= 0 and tab_at[1] < len_of(tab.rows) and tab.cols[tab_at[0]][1] != "yes" then
    focus_on("table cell", plain(typed))          # typing begins a new text
    focus_from = focus_at
    typed = ""
  end
end
fn table_welcome(x, y, w, h) then
  var mid = x + w / 2
  bold("Tables", mid - text_width(f_bold, "Tables") / 2, y + 40, C_WHITE)
  var words = "Lists of things a game is made of. Items, quests, shops and languages come from here."
  label(fit(words, w - 20), mid - text_width(f_ui, fit(words, w - 20)) / 2, y + 60, C_DIM)
  if main_button("New Table...", mid - 80, y + 74, 160, 26) then
    do_action("new table")
  end
  var wide = 236
  var across = clamp(to_int((w - 20) / (wide + 10)), 1, 4)
  var left = mid - across * (wide + 10) / 2 + 5
  var gy = y + 122
  var ready = []
  for r in READY_TABLES then
    if not contains(tables_list, r[0]) then
      append_list(ready, r)
    end
  end
  window_clip(x, y + 104, w, h - 104)
  for part in [["In this project", tables_list], ["Ready ones the engine knows", ready]] then
    if len_of(part[1]) > 0 then
      label(part[0], left, gy, C_DIM)
      gy = gy + 8
      for i in range(0, len_of(part[1])) then
        var f = part[1][i]
        var mine = typeof(f) == "string"
        var name = f
        var about = ""
        if mine then
          about = table_named(f).about
        else
          name = f[0]
          about = f[2]
        end
        var bx = left + (i - floor(i / across) * across) * (wide + 10)
        var by = gy + floor(i / across) * 58
        var hot = over(bx, by, wide, 50)
        plate([shade("2D2D2D"), C_ROW][hot], bx, by, wide, 50)
        icon("grid", bx + 10, by + 9, 14, [C_DIM, shade("8FD18A")][mine])
        bold(fit([f[1], nice_name(name)][mine], wide - 40), bx + 32, by + 20, C_WHITE)
        ink(C_DIM, 1)
        text(f_small, fit(about, wide - 28), floor(bx + 12), floor(by + 39))
        if hot then
          hint(name, about)
          if clicked[1] then
            if mine then
              open_table(name)
            else
              create_table(name)
            end
            window_unclip()
            return 0
          end
        end
      end
      gy = gy + (floor((len_of(part[1]) - 1) / across) + 1) * 58 + 20
    end
  end
  window_unclip()
end
