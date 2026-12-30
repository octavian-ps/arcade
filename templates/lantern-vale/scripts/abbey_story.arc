# The abbey: its menu, and the music of the fight.
class AbbeyStory
  fn start(self, me) then
    ready_prefab("Wickling")
  end
  fn signal(self, me, name, value) then
    if name == "boss" then
      send(find("Music"), "off", 1)
      send(find("Boss Music"), "on", 1)
    elif name == "boss gone" then
      send(find("Boss Music"), "off", 1)
      send(find("Music"), "on", 1)
    end
  end
  fn update(self, me, dt) then
    pause_menu_key()
  end
end
