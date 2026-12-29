# Compares what the blocks did with what they should have done.
class Judge
  fn update(self, me, dt) then
    if game_time < 1 then
      return 0
    end
    var l = part(find("Logic"), "logic")
    var bad = 0
    for t in [["a loop that is left early", shared("a", -1), 6], ["functions in formulas", shared("b", -1), 13], ["functions as blocks", shared("b2", -1), 42], ["Wait keeps the entry of its turn", list_words(l.seen, ","), "1,2,3"], ["two ways into one block", l.merged, 2], ["values of signals stay apart", shared("d", -1), 5], ["a signal inside a signal", shared("e", -1), 7], ["values in words", shared("g", -1), "P 7! 4"], ["Do It for a While ends", shared("h", -1), "done"], ["own blocks", shared("i", -1), 12], ["own blocks that do something", shared("noted", ""), "hello"], ["Stop Here", shared("never", "no"), "no"], ["counting down", list_words(l.down, ","), "3,2"], ["values of components", shared("k", -1), 42], ["Wait Until", shared("m", -1) > 2, 1], ["a loop waits for its turn", list_words(l.order, " "), "a a a done turn a done turn end"], ["After and the next ways wait too", list_words(l.order2, ""), "123459"], ["a function runs twice at once", list_words(l.order3, ""), "1212"], ["After waits for its branch", l.tens, 110], ["After a branch", shared("took", ""), "done"], ["objects by their names", shared("nm", -1), 5]] then
      if not (t[1] == t[2]) then
        print("FAILED: " + t[0] + ", it was " + words_of(t[1]) + " instead of " + words_of(t[2]))
        bad = bad + 1
      end
    end
    if not (l.frames > 5) then
      print("FAILED: every frame for a while", l.frames)
      bad = bad + 1
    end
    if bad == 0 then
      print("all blocks work")
    end
    quit_game()
  end
end
