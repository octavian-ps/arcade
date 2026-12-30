# Tests saving, tables and the panels Tables and Talk in the editor. Used by check.sh, the game side is played in check_systems/.
import "./editor.arc"
import "./talk.arc"
var bad = 0
fn expect(ok, words) then
  if not ok then
    bad = bad + 1
    print("FAILED: " + words)
  end
end
LAYOUT_FILE = PROJECT + "/.layout"
open_editor()
var shot = getenv("SHOTS")
fn nothing() then
  read_events()
  events = 1
end
fn frame() then
  editor_frame(0.016)
  show_frame()
end
fn picture(name) then
  if shot != "" then
    nothing()
    frame()
    nothing()
    editor_frame(0.016)
    screenshot(shot + "/" + name + ".ppm")
    show_frame()
  end
end
fn let_go() then
  nothing()
  for i in [1, 2, 3] then
    released[i] = button[i]
    button[i] = 0
  end
  frame()
end
fn press_at(x, y, which, times) then
  nothing()
  mouse_x = x
  mouse_y = y
  clicks = times
  clicked[which] = 1
  button[which] = 1
  frame()
end
fn click(x, y) then
  press_at(x, y, 1, 1)
  let_go()
end
fn key(k, ctrl) then
  nothing()
  held[352] = ctrl
  hits = [key_number(k)]
  fresh = [key_number(k)]
  frame()
  held[352] = 0
  let_go()
end
fn write_in(words) then          # like typing it, letter by letter
  for c in words then
    nothing()
    typed = c
    frame()
  end
end
fn choose_option(value) then     # clicks an entry of the open list
  if menu == null then
    expect(false, "a list is open for " + value)
    return 0
  end
  var y = menu_top() + 4
  for o in menu[1] then
    if o[0] == value then
      click(menu[2] + 20, y + 10)
      return 0
    end
    y = y + option_height(o)
  end
  expect(false, "the list offers " + value)
  key("esc", 0)
end
nothing()
frame()

# ---- the panel Tables ----
show_tab("Tables")
nothing()
frame()
picture("systems_tables_first")
create_table("items")
expect(exists(PROJECT + "/items.table"), "the file is there")
expect(tab.name == "items" and len_of(tab.rows) == 6, "the ready table came with rows")
nothing()
frame()
let_go()
var grid = docks[tab_dock("Tables")]
var gx = grid.x + TAB_NUMBERS
var gy = grid.y + TAB_H + 56 + TAB_ROW
fn cell_x(c) then
  var x = gx - tab_left + 20
  for i in range(0, c) then
    x = x + tab_wide[i]
  end
  return x
end
fn cell_y(r) then
  return gy + r * TAB_ROW + 10 - tab_top
end
click(cell_x(1), cell_y(2))
expect(tab_at[0] == 1 and tab_at[1] == 2, "a click chooses a cell")
write_in("Big Sword")
expect(focus == "table cell", "typing begins a text")
key("enter", 0)
expect(tab.rows[2][1] == "Big Sword", "it stands in the cell: " + tab.rows[2][1])
expect(tab_at[1] == 3, "Enter goes down")
nothing()
frame()
keep_table()
expect(table_value("items", "sword", "title") == "Big Sword", "everybody can read it")
do_action("undo")
expect(tab.rows[2][1] == "Iron Sword", "undo")
expect(table_value("items", "sword", "title") == "Iron Sword", "also in the file")
do_action("redo")
expect(tab.rows[2][1] == "Big Sword", "redo")
var price = table_column(tab, "price")
tab_choose(price, 2)
nothing()
frame()
write_in("cheap")
key("enter", 0)
expect(len_of(tab_bad) == 1, "a word is no number: " + to_string(len_of(tab_bad)))
picture("systems_tables")
do_action("undo")
expect(len_of(tab_bad) == 0, "undo takes the mistake away")
tab_choose(0, 0)
key("right", 0)
key("down", 0)
expect(tab_at[0] == 1 and tab_at[1] == 1, "the arrow keys")
clipboard_set("shield\tShield\r\nrope\tLong Rope\r\n")
tab_choose(0, 5)
key("v", 1)
expect(len_of(tab.rows) == 7 and tab.rows[5][0] == "shield" and tab.rows[6][1] == "Long Rope", "paste from another program, with a new row")
expect(tab.rows[6][table_column(tab, "stack")] == "99", "the new row has the usual values")
key("d", 1)
expect(len_of(tab.rows) == 8, "Ctrl+D doubles")
table_action("delete rows")
expect(len_of(tab.rows) == 7, "a row is gone")
table_action("column")
expect(len_of(tab.cols) == 13 and focus == "table column name", "a new column, its name is typed at once")
nothing()
focus_text = "magic"
frame()
key("enter", 0)
expect(tab.cols[12][0] == "magic", "the name of the column: " + tab.cols[12][0])
picture("systems_table_column")
tab_choose(12, -1)
table_action("delete column")
expect(len_of(tab.cols) == 12 and len_of(tab.rows[0]) == 12, "the column is gone")
tab_choose(price, 0)
table_action("sort")
expect(tab.rows[0][price] == "0" and tab.rows[len_of(tab.rows) - 1][price] == "60", "sorted by numbers")
nothing()
tab_find = "sword"
frame()
expect(tab_bad_of(0, 0) == "", "search does not hurt")
tab_find = ""
keep_table()
create_table("quests")
create_table("goals")
create_table("shops")
expect(table_has("quests", "wolves"), "more tables")
create_table("own_list")
expect(len_of(tab.rows) == 1, "a table of one's own")
# damaged files
write_text(PROJECT + "/broken.table", "arcade-table\t1\ncolumn\ncolumn\tname\twords\ncolumn\tn\tnonsense\t5\nrow\nrow\ta\nrow\tb\t1\t2\t3\n\x01\x02garbage\nrow")
write_text(PROJECT + "/empty.table", "")
refresh_files()
open_table("broken")
expect(len_of(tab.cols) == 2 and len_of(tab.rows) == 2 and tab.rows[0][1] == "5" and len_of(tab.rows[1]) == 2, "a damaged table is mended")
nothing()
frame()
open_table("empty")
nothing()
frame()
expect(len_of(tab.cols) == 1, "an empty file is a table without rows")
table_action("row")
expect(tab.rows[0][0] == "new", "and rows can be added")
expect(table_value("nothing", "a", "b") == null and table_or("items", "nobody", "price", 7) == 7, "asking for what is not there")
expect(len_of(items_from("coin 2-6, potion 1 20%, ,Iron Sword")) == 3, "lists of items")
var many = Table()
many.cols = [["name", "words", "", ""], ["n", "number", "0", ""]]
for i in range(0, 1000) then
  append_list(many.rows, ["row " + to_string(i), to_string(i)])
end
write_text(PROJECT + "/many.table", table_text(many))
refresh_files()
open_table("many")
nothing()
frame()
var from = perf_counter()
for i in range(0, 20) then
  nothing()
  frame()
end
var ms = (perf_counter() - from) * 50
expect(ms < 30, "a table with 1000 rows is quick: " + num(ms) + " ms a picture")
rename_asset(["table", "items", "items", ""], "goods")
expect(exists(PROJECT + "/goods.table") and not exists(PROJECT + "/items.table"), "renamed")
rename_asset(["table", "goods", "goods", ""], "items")

# ---- the panel Talk ----
create_talk("miller")
expect(open_talk_name() == "miller" and len_of(talk_state[0].nodes) == 3, "a new talk has three blocks")
nothing()
frame()
let_go()
expect(viz == null and not talk_on, "the Visual panel keeps its own page")
fn talk_spot(id, side, i) then
  var was = talk_enter()
  var n = vnode(viz, id)
  var p = viz_port(n, shape_of(viz, n), side, i)
  var out = [viz_box[0] + viz_shift[0] + p[0] * viz_k, viz_box[1] + viz_shift[1] + p[1] * viz_k]
  talk_leave(was)
  return out
end
fn pull(a, b) then
  press_at(a[0], a[1], 1, 1)
  for i in [1, 2, 3] then
    nothing()
    look_x = 9
    mouse_x = a[0] + (b[0] - a[0]) * i / 3
    mouse_y = a[1] + (b[1] - a[1]) * i / 3
    frame()
  end
  let_go()
end
var words_field = talk_spot(2, "in", 1)
click(words_field[0] + 130 * talk_state[4], words_field[1])
expect(focus == "talk field", "a click into a field types there: " + focus)
nothing()
focus_text = "Good day. My mill stands still."
focus_at = 0
focus_from = 0
frame()
key("enter", 0)
expect(vnode(talk_state[0], 2).vals[1] == "Good day. My mill stands still.", "the words are in the block")
nothing()
frame()
do_action("undo")
expect(vnode(talk_state[0], 2).vals[1] == "Hello, traveller!", "undo")
do_action("redo")
expect(vnode(talk_state[0], 2).vals[1] == "Good day. My mill stands still.", "redo")
# a line into the empty page opens the blocks
var a = talk_spot(3, "way", 0)
pull(a, [a[0] - 60, a[1] - 90])
expect(talk_state[11] != null, "a line that ends nowhere asks for a block")
nothing()
focus_text = "quest"
frame()
nothing()
frame()
picture("systems_talk_blocks")
key("enter", 0)
nothing()
frame()
var last = talk_state[0].nodes[len_of(talk_state[0].nodes) - 1]
expect(last.type == "talk:quest", "the block Quest: " + last.type)
expect(len_of(talk_state[0].flows) == 3, "it is connected")
expect(len_of(talk_state[8]) == 1, "a quest without a name is a mistake")
var was = talk_enter()
viz_set(vnode(viz, last.id), 1, "wolves")
viz_set(vnode(viz, 3), 1, "has coin 5, nonsense 3")
talk_leave(was)
nothing()
frame()
expect(len_of(talk_state[8]) == 1, "an Only If nobody knows: " + to_string(len_of(talk_state[8])))
was = talk_enter()
viz_set(vnode(viz, 3), 1, "has coin 5")
viz_sel = [2]
talk_leave(was)
nothing()
frame()
expect(len_of(talk_state[8]) == 0, "now it is right")
picture("systems_talk_panel")
keep_talk()
var f = talk_named("miller")
expect(len_of(f.steps) == 4, "the game can read it: " + to_string(len_of(f.steps)))
expect(talk_step_of(f, 3).ways[0] == last.id, "with its ways")
sel = things[len_of(things) - 1].id
talk_to_selection()
expect(part_of(thing_by_id(sel), "conversation") != null, "somebody got the talk")
expect(value_of(part_of(thing_by_id(sel), "conversation"), "talk", "") == "miller", "by its name")
rename_asset(["talk", "miller", "miller", ""], "old_miller")
expect(find_in(read_text(scene_path(scene_file)), "talk=old_miller") > 0, "the scene follows a new name")
write_text(PROJECT + "/broken.talk", "talk\t1\nnode\nnode\tx\ttalk:say\nnode\t1\ttalk:start\t0\t0\nnode\t2\ttalk:nothing\t9\t9\t1\nflow\t1\t0\t77\nflow\t1\t0\t2\nwire\t1\t2\t3\n\x01\x02")
refresh_files()
open_talk_file("broken")
show_tab("Talk")
nothing()
frame()
expect(len_of(talk_state[0].nodes) == 2 and len_of(talk_state[8]) == 1, "a damaged talk opens and says what is wrong")
expect(len_of(talk_from("", read_text(PROJECT + "/broken.talk")).steps) >= 1, "the game reads it as well")
write_text(PROJECT + "/broken.talk", "talk\t1\nnode\t1\ttalk:start\t0\t0\n")
refresh_files()
expect(len_of(talk_state[0].nodes) == 1, "another program has changed the open file")
system("rm \"$ENGINE_PROJECT/broken.talk\"")
refresh_files()
expect(open_talk_name() == "", "its file is gone, so it is closed")
nothing()
frame()
picture("systems_talk_welcome")

# ---- names in the lists of the Inspector and of the blocks ----
expect(len_of(words_for("quest")) > 2 and len_of(words_for("talk")) > 2 and len_of(words_for("item")) > 6 and len_of(words_for("table")) > 4, "lists to choose from")
expect(len_of(words_for("key")) > 30, "keys are still offered")
for k in ["stats", "abilities", "loot", "bag", "chest", "shop", "workbench", "saved", "save_point", "autosave", "table_values", "conversation", "quest_place", "game_pages", "mind"] then
  var e = entry_of(k)
  expect(e != null, "the component " + k)
  if e != null then
    var drawn = false
    for ic in icon_lists then
      drawn = drawn or ic[0] == e.icon
    end
    expect(drawn, "its icon " + e.icon + " (" + k + ")")
  end
end
expect(call(gl, "glGetError", [I], []) == 0, "no error in the drawing")
if bad == 0 then
  print("all checks passed")
end
exit(0)
