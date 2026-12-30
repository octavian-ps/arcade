# What several scripts of Lantern Vale need.
fn pause_menu_key() then                     # Esc opens the menu, when nothing else is open
  if key_hit("esc") and not is_talking() and len_of(ui_open) == 0 then
    show_screen("pause")
  end
end
fn vale_line(words) then                     # a line at the edge of the picture that says what one can do
  show(tr(words), 50, 62, 3.6)
end
