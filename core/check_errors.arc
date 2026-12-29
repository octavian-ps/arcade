# Breaks scripts on purpose, in a real game, and looks whether the explanation fits. ./check.sh runs it.
import "./editor.arc"
var bad = 0
fn expect(ok, what) then
  if not ok then
    bad = bad + 1
    print("FAILED:", what)
  end
end
var show_all = getenv("SHOW_ERRORS") != ""
var HEAD = "class Broken\n  var speed = 5.0\n  var target = null\n  var list = [1, 2, 3]\n  fn start(self, me) then\n    self.speed = 6\n  end\n  fn helper(self, a) then\n    return a.x\n  end\n  fn nothing_back(self) then\n    self.speed = 7\n  end\n  fn update(self, me, dt) then\n"
fn try_code(code, line, wants) then           # line: counted from the first one in update
  write_text(PROJECT + "/scripts/broken.arc", HEAD + "    " + join(split_string(code, "\n"), "\n    ") + "\n  end\nend\n")
  tracing = true
  var problem = build_project(ROOT, PROJECT, "main")
  tracing = false
  expect(problem == "", problem)
  system("cd \"$ENGINE_PROJECT\"; TEST_FRAMES=5 TEST_SHOT=/dev/null timeout 20 \"$ENGINE_ROOT/arc/arc\" -n .run.arc > .log 2>&1")
  found_out(read_messages(read_text(PROJECT + "/.log")), code, line + 14, wants)
end
fn found_out(list, code, line, wants) then
  var words = ""
  var at = 0
  for l in list then
    if l[3] then
      words = words + l[0] + "\n"
      at = l[2]
      for n in l[4] then
        words = words + "   " + n[0] + ": " + n[1] + "\n"
      end
    end
  end
  if show_all then
    print("=== " + code)
    print(words)
  end
  expect(at == line, code + " => line " + to_string(at) + ", not " + to_string(line))
  for w in wants then
    if find_in(words, w) < 0 then
      expect(false, code + " => should say: " + w + "\n" + words)
    end
  end
end
fn try_written(code, line, wants) then        # found while saving
  code_file = PROJECT + "/scripts/broken.arc"
  write_text(code_file, code)
  open_code(code_file)
  check_code()
  found_out(extra, code, line, wants)
end
open_editor()
system("mkdir -p \"$ENGINE_PROJECT/scripts\"")
write_text(PROJECT + "/main.scene", "world\t40\t50\t1\t0.55\t0.7\t0.9\t0.6\t0.008\t20\t0.3\nthing\tHero\tbox\t0\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tbroken;1\nthing\tPlayer\tbox\t3\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\t-\n")

try_code("me.x = me.x + dt\nvar p = find(\"player\")\nme.y = p.y", 3, ["p is null, so it has no .y", "Line 16 set it: p = find(\"player\")", "Did you mean that?", "\"Player\"", "if p != null then", "Hero", "self.speed = 6"])
try_code("me.x = self.target.x", 1, ["self.target is null, so it has no .x", "begins as null"])
try_code("self.helper(self, null)", -5, ["a is null, so it has no .x", "It is called in line 15: self.helper(self, null)"])
try_code("var a = self.list[3]", 1, ["self.list has 3 entries", "self.list[2]"])
try_code("var i = 7\nif i == 1 then\n  i = 2\nelif self.list[i] == 1 then\n  i = 3\nend", 4, ["self.list has 3 entries", "self.list[7]"])
try_code("me.x = me.x + self.sped", 1, ["self has nothing called \"sped\"", "self.speed"])
try_code("me.x = me.position", 1, ["me.x, me.y and me.z"])
try_code("self.helper(me)", 1, ["needs 2 values", "fn helper(self, a)", "self.helper(self, a)"])
try_code("spawn(\"box\")", 1, ["needs 4 values", "spawn(prefab, x, y, z)"])
try_code("sond(\"jump\")", 1, ["Nothing here is called \"sond\"", "sound("])
try_code("me.x = speed", 1, ["need self in front", "self.speed"])
try_code("var n = \"Score: \" + 5\nme.x = me.x + n", 2, ["n is null", "to_string"])
try_code("var d = me + 1", 1, ["me is the object Hero", "me.x"])
try_code("var zero = 0\nme.x = 5 / zero", 2, ["zero is 0", "zero != 0"])
try_code("var b = self.nothing_back(self)\nvar c = \"a\" + 5\nme.x = self.target.x", 3, ["self.target is null"])
try_code("var far = distance(me, find(\"Playr\"))\nvar q = null\nfar = distance(me, q)", 1, ["Playr"])
try_code("var sound = 3\nsound(\"jump\")", 2, ["sound is the number 3, not a function"])
try_code("for i in 5 then\n  me.x = i\nend", 1, ["needs a list", "range(0, 5)"])
try_code("var s = split_string(5, \" \")", 1, ["words in quotes", "to_string"])
try_code("var hit = ray(me.x, 50, me.z, 0, 1, 0, 5, me)\nme.y = hit.y", 2, ["hit is null", "hits nothing"])
try_code("show_screen(\"menu\")\nme.x = null", 2, ["Hero.x is null"])

try_written("class Broken\n  fn update(self, me, dt) then\n    if key(\"w\")\n      me.x = 1\n    end\n  end\nend\n", 3, ["then is missing", "if key(\"w\") then"])
try_written("class Broken\n  fn update(self, me, dt) then\n    if key(\"w\") then\n      me.x = 1\n    me.y = 2\n  end\nend\n", 3, ["An end is missing", "if key("])
try_written("class Broken\n  fn update(self, me, dt) then\n    me.x = 1\n  end\n  end\nend\n", 6, ["one end too many"])
try_written("class Broken\n  fn update(self, me, dt) then\n    me.x += 1\n  end\nend\n", 3, ["does not know +=", "me.x = me.x +"])
try_written("class Broken\n  fn update(self, me, dt) then\n    print('hello')\n  end\nend\n", 3, ["double quotes"])
try_written("class Broken\n  fn update(self, me, dt) then\n    print(\"hello)\n  end\nend\n", 3, ["never closed"])
try_written("class Broken\n  fn update(self, me, dt) then\n    me.x = 5 % 2\n  end\nend\n", 3, ["does not know the sign %", "to_int(a / b)"])
try_written("class Broken\n  fn update(self, me, dt) then\n    me.x = (5 + 2\n  end\nend\n", 3, [")", "missing"])
check_code()
write_text(code_file, "class Broken\n  fn update(self, me, dt) then\n    if me.x = 3 then\n      me.x = 1\n    end\n  end\nend\n")
open_code(code_file)
check_code()
expect(len_of(extra) == 1 and bad_line < 0, "one = in a question is a warning, not an error")
if len_of(extra) > 0 then
  expect(extra[0][2] == 3 and find_in(extra[0][4][0][1], "==") >= 0, "and says to write ==")
end
write_text(PROJECT + "/scripts/broken.arc", "class Broken\n  var a = 1\nend\n")
if bad == 0 then
  print("all checks passed")
end
