# Quests: what there is to do, from the tables quests and goals.
# Kinds of goals: collect an item, defeat somebody, talk to somebody, reach a Quest Place, or a signal.

var quest_log = []               # [quest, "active" "done" or "failed", stage, [[goal, how many already], ...]]
var quest_seen = -1              # the bag as it was when the goals were looked at
var quest_stale = true
fn quests_changed() then
  quest_stale = true
end
fn quest_entry(name) then
  for q in quest_log then
    if q[0] == name then
      return q
    end
  end
  return null
end
fn quest_state(name) then        # "", "active", "done" or "failed"
  var q = quest_entry(name)
  if q == null then
    return ""
  end
  return q[1]
end
fn quest_title(name) then
  var t = table_or("quests", name, "title", "")
  return tr([t, name][t == ""])
end
fn start_quest(name) then        # false when it goes on already, or another one has to be done before
  if quest_entry(name) != null then
    return false
  end
  var before = table_or("quests", name, "after", "")
  if before != "" and quest_state(before) != "done" then
    return false
  end
  if not table_has("quests", name) then
    print("There is no quest " + name + " in the table quests.")
    return false
  end
  append_list(quest_log, [name, "active", 0, []])
  tell_news(tr("New quest") + ":  " + quest_title(name), 0)
  sound("power")
  quest_next_stage(quest_entry(name))
  quest_stale = true
  return true
end
fn goals_of(name, stage) then    # the names of the goals of this stage, or of all with -1
  var out = []
  for g in table_where("goals", "quest", name) then
    if stage < 0 or table_or("goals", g, "stage", 1) == stage then
      append_list(out, g)
    end
  end
  return out
end
fn quest_next_stage(q) then      # true when there was one more
  var next = 1000000
  for g in goals_of(q[0], -1) then
    var s = table_or("goals", g, "stage", 1)
    if s > q[2] and s < next then
      next = s
    end
  end
  if next == 1000000 then
    return false
  end
  q[2] = next
  q[3] = []
  for g in goals_of(q[0], next) then
    append_list(q[3], [g, 0])
  end
  return true
end
fn goal_need(g) then
  return clamp(to_int(table_or("goals", g, "count", 1)), 1, 999999)
end
fn goal_words(g) then
  var t = table_or("goals", g, "words", "")
  if t == "" then
    return capital_word(table_or("goals", g, "kind", "")) + " " + table_or("goals", g, "what", g)
  end
  return tr(t)
end
fn capital_word(s) then
  if s == "" then
    return s
  end
  var b = char_at(s, 0)
  return char_to_string(b - 32 * (b >= 97 and b <= 122)) + cut(s, 1, len_of(s))
end
# Something happened that a goal may wait for: quest_event("defeat", "Wolf", 1)
fn quest_event(kind, what, count) then
  for q in quest_log then
    if q[1] == "active" then
      for g in q[3] then
        if table_or("goals", g[0], "kind", "") == kind and (table_or("goals", g[0], "what", "") == what or (kind == "signal" and g[0] == what)) then
          g[1] = clamp(g[1] + count, 0, goal_need(g[0]))
          quest_stale = true
        end
      end
    end
  end
end
fn quest_ready(name) then        # everything is done but one last talk
  var q = quest_entry(name)
  if q == null then
    return false
  end
  var open = []
  for g in q[3] then
    if g[1] < goal_need(g[0]) then
      append_list(open, g[0])
    end
  end
  if q[1] != "active" or len_of(open) != 1 then
    return false
  end
  var last = q[2]
  for g in goals_of(name, -1) then
    if table_or("goals", g, "stage", 1) > last then
      return false
    end
  end
  return table_or("goals", open[0], "kind", "") == "talk"
end
fn finish_quest(name) then       # with its reward, whatever is still open
  var q = quest_entry(name)
  if q == null then
    start_quest(name)
    q = quest_entry(name)
  end
  if q == null then
    return false
  end
  if q[1] == "done" then
    return false
  end
  q[1] = "done"
  tell_news(tr("Quest done") + ":  " + quest_title(name), 0)
  sound("win")
  for i in roll_items(table_or("quests", name, "reward", "")) then
    give(i[0], i[1])
    tell_news("+" + to_string(i[1]) + "  " + item_title(i[0]), item_picture(i[0]))
  end
  give_points(find("Player"), table_or("quests", name, "points", 0))
  send_to(table_or("quests", name, "tell", ""), "on", 1)
  quest_event("signal", name, 1)
  var next = table_or("quests", name, "next", "")
  if next != "" then
    start_quest(next)
  end
  return true
end
fn fail_quest(name) then
  var q = quest_entry(name)
  if q != null then
    if q[1] == "active" then
      q[1] = "failed"
      tell_news(tr("Quest failed") + ":  " + quest_title(name), 0)
      sound("lose")
    end
  end
end
fn quests_step() then            # only looks when something changed
  if quest_seen != bag_turn then
    quest_seen = bag_turn
    quest_stale = true
  end
  if not quest_stale then
    return 0
  end
  quest_stale = false
  for q in copy_list(quest_log) then
    if q[1] == "active" then
      var all = true
      for g in q[3] then
        if table_or("goals", g[0], "kind", "") == "collect" then
          g[1] = clamp(has(table_or("goals", g[0], "what", "")) + is_worn(table_or("goals", g[0], "what", "")), 0, goal_need(g[0]))
        end
        all = all and g[1] >= goal_need(g[0])
      end
      if all then
        quest_stale = true
        if not quest_next_stage(q) then
          finish_quest(q[0])
        end
      end
    end
  end
end
fn open_quests() then
  var out = []
  for q in quest_log then
    if q[1] == "active" then
      append_list(out, q)
    end
  end
  return out
end
var quest_followed = ""          # the one the marks on the screen belong to, "" is the newest
fn followed_quest() then
  var list = open_quests()
  for q in list then
    if q[0] == quest_followed then
      return q
    end
  end
  if len_of(list) == 0 then
    return null
  end
  return list[len_of(list) - 1]
end
