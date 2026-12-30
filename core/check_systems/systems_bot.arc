# Plays the small game in this folder like a person, with real keys and a real mouse: talk, loot, craft, wear, trade, fight,
# save, leave, load, finish. BOT_PART=2 is the second evening. BOT_SHOTS=folder keeps pictures of the pages.
class SystemsBot
  fn start(self, me) then
    bot_here = true
  end
end
var bot_here = false
var bot_step = 0
var bot_wait = 0.6
var bot_time = 0.0
var bot_from = perf_counter()
var bot_bad = 0
var bot_part = getenv("BOT_PART")
var bot_facts = null
var bot_tries = 0
var FAKE = alloc(64)
fn need(ok, what) then
  if not ok then
    bot_bad = bot_bad + 1
    print("FAILED: " + what)
  end
end
fn fake(kind) then
  call(libc, "memset", [P, P, I, I], [FAKE, 0, 64])
  put_int(FAKE, kind)
end
fn tap_key(name) then
  var n = key_number(name)
  if n > 128 then
    n = n + 1073741824 - 128
  end
  for kind in [768, 769] then
    fake(kind)
    put_int(offset(FAKE, 20), n)
    call(sdl, "SDL_PushEvent", [I, P], [FAKE])
  end
end
fn mouse_to(kind, x, y, k, n) then
  fake(kind)
  if kind != 1024 then
    call(libc, "memset", [P, P, I, I], [offset(FAKE, 16), n, 1])
    call(libc, "memset", [P, P, I, I], [offset(FAKE, 18), 1, 1])
  end
  put_int(offset(FAKE, 20), to_int(x * k))
  put_int(offset(FAKE, 24), to_int(y * k))
  call(sdl, "SDL_PushEvent", [I, P], [FAKE])
end
fn spot(id) then                 # the middle of something on the open page
  for s in p_spots then
    if s[0] == id then
      return [s[1] + s[3] / 2, s[2] + s[4] / 2]
    end
  end
  need(false, "there is no " + id + " on the page (step " + to_string(bot_step) + ")")
  return [0, 0]
end
var bot_hand = []                # [kind, x, y]: one after the other, one in every picture
fn click_on(id) then
  var p = spot(id)
  for k in [1024, 1025, 1026] then
    append_list(bot_hand, [k, p[0], p[1]])
  end
end
fn drag_to(a, b) then
  var p = spot(a)
  var q = spot(b)
  append_list(bot_hand, [1024, p[0], p[1]])
  append_list(bot_hand, [1025, p[0], p[1]])
  append_list(bot_hand, [1024, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2])
  append_list(bot_hand, [1024, q[0], q[1]])
  append_list(bot_hand, [1026, q[0], q[1]])
end
fn put_at(name, x, y, z, look_x, look_z) then
  var t = find(name)
  t.x = x
  t.y = y
  t.z = z
  t.speed_y = 0.0
  turn_to(t, look_x, look_z)
end
var bot_shot_now = ""
fn shot(name) then               # after the next picture
  if getenv("BOT_SHOTS") != "" then
    bot_shot_now = getenv("BOT_SHOTS") + "/systems_" + name + ".png"
  end
end
# takes the place of the one in minds.arc: it is called for every picture, also while a page lets the game rest
fn news_step(dt) then
  var left = []
  for n in news then
    n[2] = n[2] - dt
    if n[2] > 0 then
      append_list(left, n)
    end
  end
  news = left
  if not bot_here then
    return 0
  end
  if bot_shot_now != "" then
    draw_game()
    write_png(bot_shot_now, win_w, win_h)
    bot_shot_now = ""
  end
  bot_time = bot_time + dt
  if bot_time > 200 or perf_counter() - bot_from > 45 then
    need(false, "stuck at step " + to_string(bot_step))
    bot_end()
    return 0
  end
  if len_of(bot_hand) > 0 then
    var h = bot_hand[0]
    bot_hand = without_place(bot_hand, 0)
    mouse_to(h[0], h[1], h[2], ui_scale(ui_w, ui_h), 1)
    bot_wait = 0.1
    return 0
  end
  bot_wait = bot_wait - dt
  if bot_wait > 0 then
    return 0
  end
  bot_wait = 0.25
  var n = bot_step
  bot_step = bot_step + 1
  if bot_part == "2" then
    second_evening(n)
  elif bot_part == "3" then
    in_the_yard(n)
  else
    first_evening(n)
  end
end
fn bot_end() then
  print("SYSTEMS part " + [bot_part, "1"][bot_part == ""] + " done, problems: " + to_string(bot_bad))
  quit = true
end
fn wolves_left() then
  return len_of(find_all("Wolf"))
end
fn world_facts() then            # what has to be the same after loading
  var out = [scene_name, bag, worn, quest_log, stores, talk_known]
  for t in things then
    if contains(["Player", "Chest", "Smith", "Wolf", "Miller"], t.name) then
      append_list(out, [t.name, round_to(t.x, 0.1), round_to(t.z, 0.1)])
    end
  end
  var p = find("Player")
  append_list(out, [part(p, "health").points, part(p, "health").full, part(p, "stats").level, part(p, "stats").experience, part(find("Chest"), "chest").inside])
  return save_value(out)
end
fn first_evening(n) then
  var p = find("Player")
  if n == 0 then
    need(has("coin") == 40 and has("potion") == 1, "the bag begins with coins")
    need(bag_slots == 12, "the bag has 12 places")
    var w = find("Wolf")
    need(part(w, "health").full == 36 and part(w, "mind").fast == 3.6, "the table gave the wolf its values, " + to_string(part(w, "health").full))
    put_at("Player", 4, 1, 6, 4, 4)
    shot("status")
  # ---- the talk ----
  elif n == 1 then
    tap_key("e")
  elif n == 2 then
    need(is_talking() and page_open("conversation"), "the miller talks")
    need(talk_who == "Miller", "his name stands there")
    need(talk_shown < len_of(talk_words), "the letters come one after the other")
    tap_key("space")
  elif n == 3 then
    need(len_of(talk_answers) == 3, "three answers, the one about the sword is left out: " + to_string(len_of(talk_answers)))
    shot("talk")
    click_on("answer 1")
  elif n == 4 then
    need(find_in(talk_words, "Fifty coins") == 0, "the second answer leads to the price: " + talk_words)
    tap_key("space")
  elif n == 5 then
    tap_key("space")
  elif n == 6 then
    tap_key("1")
  elif n == 7 then
    need(quest_state("wolves") == "active", "the quest has begun")
    tap_key("space")
  elif n == 8 then
    tap_key("space")
  elif n == 9 then
    need(not is_talking() and len_of(ui_open) == 0, "the talk is over")
    need(has("wood") == 1, "the miller gave some wood")
    need(quest_state("mill") == "", "the second quest has to wait")
    need(not start_quest("mill"), "and cannot be started yet")
    shot("goals")
  # ---- the chest ----
  elif n == 10 then
    put_at("Player", -3, 1, 9.6, -3, 8)
  elif n == 11 then
    tap_key("e")
  elif n == 12 then
    need(page_open("chest"), "the chest is open")
    need(len_of(part(find("Chest"), "chest").inside) == 3, "three things in it")
    shot("chest")
    drag_to("chest 0", "bag 8")
  elif n == 13 then
    need(has("iron") == 5, "the iron was dragged into the bag")
    click_on("chest 1")
    click_on("chest 1")
  elif n == 14 then
    need(has("helmet") == 1, "the helmet came with a double click")
    drag_to("bag 1", "chest 3")
  elif n == 15 then
    need(has("potion") == 0, "the potion lies in the chest now")
    for k in ["right", "right", "down", "down", "down", "down", "down", "down"] then
      tap_key(k)
    end
  elif n == 16 then
    need(p_keys_on, "the page listens to the arrow keys")
    click_on("all")
  elif n == 17 then
    need(has("potion") == 1 and has("wood") == 4, "Take All takes everything")
    need(len_of(part(find("Chest"), "chest").inside) == 0, "the chest is empty")
    tap_key("esc")
  # ---- crafting ----
  elif n == 18 then
    need(len_of(ui_open) == 0, "Esc closes the page")
    put_at("Player", -8, 1, 9.8, -8, 8)
  elif n == 19 then
    tap_key("e")
  elif n == 20 then
    need(page_open("crafting"), "the bench is open")
    click_on("recipe Warm Boots")
  elif n == 21 then
    click_on("make")
  elif n == 22 then
    need(has("boots") == 0, "no boots without pelts")
    click_on("recipe Iron Sword")
  elif n == 23 then
    shot("crafting")
    click_on("make")
  elif n == 24 then
    need(has("sword") == 1 and has("iron") == 2 and has("wood") == 3, "the sword is made")
    tap_key("esc")
  # ---- the bag ----
  elif n == 25 then
    tap_key("i")
  elif n == 26 then
    need(page_open("inventory"), "i opens the bag")
    var i = bag_place("helmet")
    drag_to("bag " + to_string(i), "worn head")
  elif n == 27 then
    need(worn_in("head") == "helmet" and has("helmet") == 0, "the helmet is on the head")
    var i = bag_place("sword")
    drag_to("bag " + to_string(i), "worn feet")
  elif n == 28 then
    need(worn_in("feet") == "", "a sword is no shoe")
    bot_wait = 0.6
  elif n == 29 then
    var i = bag_place("sword")
    click_on("bag " + to_string(i))
  elif n == 30 then
    click_on("use")
  elif n == 31 then
    need(worn_in("hand") == "sword", "Put on works")
    need(stat_of(p, "strength") == 15 and stat_of(p, "armor") == 10, "sword and helmet count: " + to_string(stat_of(p, "strength")))
    click_on("worn hand")
  elif n == 32 then
    shot("bag")
  elif n == 33 then
    tap_key("i")
  # ---- the shop ----
  elif n == 34 then
    need(len_of(ui_open) == 0, "i closes the bag")
    need(part(p, "health").full == 120, "the helmet brings health: " + to_string(part(p, "health").full))
    put_at("Player", -5, 1, 6, -5, 4)
  elif n == 35 then
    tap_key("e")
  elif n == 36 then
    need(page_open("shop"), "the smith trades")
    click_on("stock boots")
  elif n == 37 then
    click_on("buy")
  elif n == 38 then
    need(has("boots") == 1 and has("coin") == 10, "boots for 30 coins, " + to_string(has("coin")))
    click_on("stock helmet")
  elif n == 39 then
    click_on("buy")
  elif n == 40 then
    need(has("helmet") == 0 and p_words[0] != "", "no money, no helmet")
    shot("shop")
    click_on("mine iron")
    click_on("mine iron")
  elif n == 41 then
    need(has("iron") == 1 and has("coin") == 14, "sold one iron for 4: " + to_string(has("coin")))
    tap_key("esc")
  # ---- the fight ----
  elif n == 42 then
    use_item("boots")
  elif n == 43 then
    need(abs(pace_of(p) - 1.2) < 0.001, "the boots are fast: " + to_string(pace_of(p)))
    need(wolves_left() == 3, "three wolves")
    put_at("Player", -4, 1, -6, -4, -10)
  elif n == 44 then
    var angry = 0
    for w in find_all("Wolf") then
      angry = angry + contains(["chase", "fight", "check"], mind_state(w))
    end
    bot_tries = bot_tries + 1
    if angry < 2 and bot_tries < 30 then
      bot_step = n
    else
      need(angry >= 2, "one has seen the player and called the other")
      bot_tries = 0
    end
  elif n == 45 then              # until they are all gone
    bot_tries = bot_tries + 1
    var w = nearest("Wolf", p)
    if w != null and bot_tries < 400 then
      turn_to(p, w.x, w.z)
      if distance(p, w) < 2.6 then
        use_ability(p, "slash", null)
      elif distance(p, w) < 14 then
        use_ability(p, "fireball", w)
      end
      if distance(p, w) > 9 then
        put_at("Player", w.x, 1, w.z + 5, w.x, w.z)
      end
      if bot_tries == 6 then
        shot("fight")
      end
      send(p, "heal", 4)
      bot_step = n
      bot_wait = 0.15
    end
  elif n == 46 then
    need(wolves_left() == 0, "the wolves are defeated")
    need(part(p, "health").points > 0, "the player lives")
    need(part(p, "stats").level == 2, "75 points are level 2, and 15 more: " + to_string(part(p, "stats").level))
    need(part(p, "stats").experience == 15, "experience left: " + to_string(part(p, "stats").experience))
    need(quest_entry("wolves")[2] == 2, "the second stage of the quest")
    bot_tries = 0
  elif n == 47 then              # what they left
    var i = find("Wolf Pelt")
    if i == null then
      i = find("Coin")
    end
    bot_tries = bot_tries + 1
    if i != null and bot_tries < 40 then
      put_at("Player", i.x, 1, i.z, 0, 0)
      bot_step = n
    end
  elif n == 48 then
    need(has("pelt") == 3 and has("coin") >= 20, "three pelts and some coins: " + to_string(has("pelt")) + " " + to_string(has("coin")))
    put_at("Player", 4, 1, 6, 4, 4)
  elif n == 49 then
    need(quest_ready("wolves"), "only the talk is left")
    affect(p, "burning")
    tap_key("e")
  elif n == 50 then
    need(find_in(talk_words, "Welcome back") == 0, "the miller knows: " + talk_words)
    tap_key("space")
  elif n == 51 then
    tap_key("space")
  elif n == 52 then
    need(quest_state("wolves") == "done" and quest_state("mill") == "active", "the quest is done, the next one has begun")
    need(has("potion") == 3, "the reward is in the bag: " + to_string(has("potion")))
    tap_key("j")
  elif n == 53 then
    need(page_open("journal"), "j opens the quests")
    shot("journal")
  # ---- saving ----
  elif n == 54 then
    tap_key("j")
    find("Chest").x = -3.5
    remove(find("Bench"))
    share("mood", "good")
    after(1000, "Rules", "far away", 1)
  elif n == 55 then
    tap_key("f6")
  elif n == 56 then
    need(page_open("saves"), "f6 opens the saved games")
    bot_facts = world_facts()
    click_on("new save")
  elif n == 57 then
    need(is_saved("Game 1"), "it is saved")
    shot("saves")
  elif n == 58 then
    tap_key("esc")
    give("coin", 500)
    find("Chest").x = 5
    share("mood", "bad")
    remove(find("Miller"))
    spawn_box()
  elif n == 59 then
    need(load_game("Game 1"), "loading works")
  elif n == 60 then
    same_as_before()
    need(find("Extra") == null, "what came later is gone")
    need(has_effect(find("Player"), "burning"), "the player still burns")
    write_text(SAVES + "/facts.txt", bot_facts)
    # a file cut in half: the one before it is used
    save_game("Game 1")
  elif n == 61 then
    var path = save_folder() + "Game 1.save"
    var words = read_text(path)
    write_text(path, cut(words, 0, to_int(len_of(words) / 2)))
    saves_changed()
    need(is_saved("Game 1"), "the version before it can be read")
    need(load_game("Game 1") and save_said[0] != "", "and it is loaded, with a word about it")
  elif n == 62 then
    same_as_before()
    write_text(save_folder() + "broken.save", "arcade-save\t1\tnonsense")
    write_text(save_folder() + "tomorrow.save", "arcade-save\t99\t0\t2\nxx")
    saves_changed()
    need(not load_game("broken") and next_scene == "", "a broken file without a version before it changes nothing")
    need(not load_game("tomorrow") and find_in(save_said[0], "newer") > 0, "nor does one from a newer version")
    need(not load_game("nobody"), "nor one that is not there")
    need(len_of(saves_list()) == 3, "but the list shows them")
    tap_key("f6")
  elif n == 63 then
    shot("saves")
    click_on("kill broken")
  elif n == 64 then
    need(len_of(saves_list()) == 3, "Delete asks first")
    click_on("kill broken")
  elif n == 65 then
    need(len_of(saves_list()) == 2, "then it is deleted")
    delete_save("tomorrow")
    cure(p, "burning")
    save_game("Game 1")
  else
    bot_end()
  end
end
fn spawn_box() then
  var t = new_thing("Extra", "box")
  wake_all(t)
end
fn bag_place(name) then
  var list = full_places()
  for i in range(0, len_of(list)) then
    if list[i][0] == name then
      return i
    end
  end
  need(false, "there is no " + name + " in the bag")
  return 0
end
fn same_as_before() then
  var now = world_facts()
  need(now == bot_facts, "everything is as it was saved\n  " + bot_facts + "\n  " + now)
  need(shared("mood", "") == "good", "the shared value too")
  need(find("Bench") == null, "what was removed stays away")
  need(len_of(alarms) == 1, "what waits goes on waiting")
  need(find("Miller") != null and wolves_left() == 0, "nobody is there who should not be")
end
fn second_evening(n) then
  var p = find("Player")
  if n == 0 then
    need(has("sword") == 0 and quest_state("wolves") == "", "a new start knows nothing")
    bot_facts = read_text(SAVES + "/facts.txt")
    need(is_saved("Game 1"), "the saved game is there on the next day")
    tap_key("f9")
  elif n == 1 then
    same_as_before()
    need(part(find("Rules"), "game_pages") != null, "the pages work")
    # to another scene and back
    find("Chest").x = -6
    load_scene("cellar")
  elif n == 2 then
    need(scene_name == "cellar", "the cellar")
    need(part(p, "stats").level == 2 and part(p, "stats").experience > 10, "level and experience came along")
    need(worn_in("hand") == "sword" and stat_of(p, "strength") > 9, "and what the player wears")
    save_game("cellar")
  elif n == 3 then
    load_scene("main")
  elif n == 4 then
    need(find("Chest").x == -6 and find("Bench") == null and wolves_left() == 0, "the village is as it was left")
    load_game("cellar")
  elif n == 5 then
    need(scene_name == "cellar", "saved in the cellar")
    load_scene("main")
  elif n == 6 then
    need(find("Chest").x == -6 and wolves_left() == 0, "a saved game remembers the other scenes as well")
    set_language("German")
    need(tr("Coin") == "Münze" and quest_title("wolves") == "Wölfe an der Mühle" and item_title("sword") == "Eisenschwert", "German: " + tr("Coin"))
    need(tr("The Old Mill") == "The Old Mill", "what is not translated stays")
    tap_key("i")
  elif n == 7 then
    shot("german")
  elif n == 8 then
    set_language("English")
    tap_key("i")
    put_at("Player", 14, 1, -10, 14, -14)
  elif n == 9 then
    bot_wait = 0.5
  elif n == 10 then
    need(quest_state("mill") == "done", "the mill is reached, everything is done")
    load_scene("main")
  elif n == 11 then
    need(wolves_left() == 3 and find("Bench") != null, "the same scene again starts it over")
    need(quest_state("mill") == "done", "but the quests stay")
    send_to("Tester", "try", 1)
  elif n == 12 then
    need(shared("blocks done", 0) == 1, "every block of the systems runs")
    need(shared("v table_value", 0) == 60 and shared("v is_true", null) == true and shared("v language", "") == "English", "and gives an answer")
    need(len_of(shared("v table_rows", [])) == 8, "the rows of a table: " + to_string(len_of(shared("v table_rows", []))))
  else
    bot_end()
  end
end

# ---- everybody who thinks: BOT_PART=3 ----
var bot_seen = []                # [name, state]: what was seen of them so far
fn watch() then
  for name in ["Guard", "Listener", "Archer", "Coward", "Villager", "Friend", "Bandit"] then
    var t = find(name)
    if t != null then
      var m = mind_state(t)
      if not saw(name, m) then
        append_list(bot_seen, [name, m])
      end
    end
  end
end
fn saw(name, state) then
  for s in bot_seen then
    if s[0] == name and s[1] == state then
      return true
    end
  end
  return false
end
fn wait_until(ok, secs, n, what) then        # looks again and again, then says what did not happen
  bot_tries = bot_tries + 1
  bot_wait = 0.1
  if ok then
    bot_tries = 0
  elif bot_tries > secs * 10 then
    need(false, what)
    bot_tries = 0
  else
    bot_step = n
  end
end
fn in_the_yard(n) then
  var p = find("Player")
  watch()
  if n == 0 then
    for t in ["enemies", "bandits", "cowards"] then
      make_friends("archers", t, true)
    end
    load_scene("yard")
  elif n == 1 then
    need(team_of(p) == "players" and team_of(find("Friend")) == "players" and team_of(find("Guard")) == "enemies", "teams")
    need(hostile(find("Bandit"), p) and not hostile(find("Friend"), p) and not hostile(p, find("Villager")), "who fights whom")
    make_noise(26, 1, 26, 20)
  elif n == 2 then
    wait_until(is_saved("auto 1"), 3, n, "the game was saved when the scene began")
  elif n == 3 then
    wait_until(saw("Listener", "check"), 3, n, "a noise makes curious")
  elif n == 4 then
    wait_until(distance_to(find("Listener"), 26, 26) < 2, 8, n, "and it goes there to look")
  elif n == 5 then
    wait_until(find("Bandit") == null, 25, n, "a friend fights for the player")
  elif n == 6 then
    need(find("Friend") != null, "and wins")
    need(part(p, "stats").experience == 40, "a victory of the team counts: " + to_string(part(p, "stats").experience))
    hurt(find("Coward"), 60, "", p)
  elif n == 7 then
    wait_until(saw("Coward", "flee"), 4, n, "who is hurt too much runs away")
  elif n == 8 then
    var c = find("Coward")
    need(not is_there(c) or distance(c, p) > 5, "far away")
    # the resistance against fire, and fire that goes on
    var h = part(p, "health")
    h.points = 1000.0
    hurt(p, 100, "fire", null)
    need(h.points == 950, "half of the fire: " + to_string(h.points))
    affect(p, "slowed")
    need(pace_of(p) == 0.5, "slowed: " + to_string(pace_of(p)))
    affect(p, "slowed")
    cure(p, "")
    need(pace_of(p) == 1, "and cured")
    affect(p, "stunned")
    need(not use_ability(p, "slash", null), "who is stunned can do nothing")
    cure(p, "")
    find("Friend").active = 0
    find("Archer").active = 1
    bot_wait = 1.5
  elif n == 9 then
    need(mind_state(find("Archer")) == "stand", "nobody sees through a wall: " + mind_state(find("Archer")))
    put_at("Player", 10, 1, 6, 0, 0)
    bot_facts = part(p, "health").points
  elif n == 10 then
    wait_until(saw("Archer", "fight"), 5, n, "the archer sees the player")
  elif n == 11 then
    wait_until(part(p, "health").points < bot_facts - 5, 5, n, "its shots arrive")
  elif n == 12 then
    need(has_effect(p, "burning"), "and burn")
    wait_until(saw("Archer", "cover"), 14, n, "between two shots it hides")
  elif n == 13 then
    shot("yard")
    put_at("Player", 200, 1, 200, 0, 0)          # gone
    make_friends("Player", "cowards", true)
  elif n == 14 then
    wait_until(saw("Archer", "search"), 12, n, "it looks for the player")
  elif n == 15 then
    wait_until(mind_state(find("Archer")) == "stand", 40, n, "and goes home in the end")
  elif n == 16 then
    need(find("Archer") != null, "the archer lives")
    need(distance_to(find("Archer"), 0, -4) < 1.6, "to where it stood")
    need(saw("Guard", "patrol") and not saw("Guard", "chase"), "the guard walks up and down")
    need(abs(find("Guard").z + 30) < 1.2 and find("Guard").x < -23, "along its way")
    need(saw("Villager", "wander") and not saw("Villager", "chase"), "the villager minds their own business")
    make_friends("Player", "archers", true)
    put_at("Player", 0, 1, -10, 0, 0)
    bot_seen = []
    bot_wait = 1.5
  elif n == 17 then
    need(not saw("Archer", "chase") and not saw("Archer", "fight"), "friends now")
    send_to("Archer", "hurt", 1)
    mind_attack(find("Archer"), p)
  elif n == 18 then
    wait_until(saw("Archer", "fight"), 5, n, "an order counts more than friendship")
    # the saved games of the scene: a save point, a death, and a page without the mouse
  elif n == 19 then
    delete_save("checkpoint")
    load_scene("main")
  elif n == 20 then
    put_at("Player", -14, 1, 2.5, 0, -1)
    give("coin", 7)
    give("wood", 3)
    bot_wait = 0.3
  elif n == 21 then
    tap_key("e")
  elif n == 22 then
    need(is_saved("checkpoint"), "the save point saves")
    bot_facts = has("coin")
    give("coin", 100)
    var h = part(p, "health")
    h.at_zero = "load last save"
    hurt(p, 5000, "", null)
  elif n == 23 then
    wait_until(has("coin") == bot_facts, 5, n, "a death brings back the last saved game")
  elif n == 24 then
    need(part(p, "health").points > 0, "and life")
    need(((p.x + 14) ^ 2 + (p.z - 2.5) ^ 2) ^ 0.5 < 0.5, "at the save point")
    tap_key("i")
  elif n == 25 then
    need(page_open("inventory"), "the bag opens")
    bot_facts = full_places()[0][0]
    tap_key("right")
  elif n == 26 then
    need(p_hot != "", "a key chooses something")
    p_hot = "bag 0"
    tap_key("x")
  elif n == 27 then
    need(p_carry != null, "X takes it up")
    tap_key("right")
  elif n == 28 then
    need(p_hot == "bag 1", "the arrows go on: " + p_hot)
    tap_key("enter")
  elif n == 29 then
    need(p_carry == null, "Enter puts it down")
    need(full_places()[1][0] == bot_facts, "both have changed their places: " + to_string(full_places()))
    need(has("wood") == 3, "nothing was lost")
    bag_slots = 0
    for i in range(0, 60) then
      give("thing " + to_string(i), 1)
    end
    p_hot = "bag 35"
    tap_key("down")
  elif n == 30 then
    need(p_hot == "bag 42", "a long list moves along: " + p_hot)
    tap_key("up")
  elif n == 31 then
    shot("long_bag")
    bot_facts = [full_places()[9][0], full_places()[42][0]]
    drag_to("bag 9", "bag 42")
  elif n == 32 then
    need(full_places()[42][0] == bot_facts[0] and full_places()[9][0] == bot_facts[1], "what one sees is what is moved")
    tap_key("esc")
  elif n == 33 then
    need(not page_open("inventory"), "Esc closes")
    share("brave", 3)
    start_quest("wolves")
    affect(p, "burning")
    new_game("main")
  elif n == 34 then
    need(scene_name == "main" and has("wood") == 0 and has("coin") == 40, "a new game begins with what the Bag gives: " + to_string(bag))
    need(shared("brave", 0) == 0, "without shared values")
    need(quest_state("wolves") == "new" or quest_state("wolves") == "", "and quests: " + quest_state("wolves"))
    need(not has_effect(p, "burning"), "and fire")
    need(is_saved("checkpoint"), "but saved games stay")
  else
    bot_end()
  end
end
fn distance_to(t, x, z) then
  return ((t.x - x) ^ 2 + (t.z - z) ^ 2) ^ 0.5
end
