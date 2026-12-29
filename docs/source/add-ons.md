Add-ons bring new components, prefabs, models and sounds into a project. Anyone can make one and share it on GitHub.

## Install one

1. Open the **Add-ons** tab at the bottom of the editor.
2. Type its address, for example `someone/arcade-rain`, or the full GitHub link.
3. Press **Install** and confirm.

Its components are in the Add Component window right away. **Find on GitHub** opens a list of add-ons that others have published. In the same tab you can update, switch off or remove each one.

> An add-on is a program. When you press Play, it can do everything you can do on your computer. Install only add-ons from people you trust, and look at the code if you are not sure.

The add-on **Weather** comes with the engine. It is a good example to read.

## Make one

1. In the Add-ons tab, press **Create Add-on...** and give it a name.
2. The engine creates a folder with a component in it that already works:

```text
addons/my_magic/
  addon.txt           name, version, author, description
  README.md           what people see on GitHub
  components/         one .arc file per component
  prefabs/
  models/             .obj files
  sounds/             .wav files
```

3. Change the component, or add more files to `components`.

## The component file

It looks like a script, with a few lines at the top for the Add Component window.

```script
# Blinker
# @group My Magic
# @icon light
# @needs box_collider
# Switches the object on and off.
class Blinker
  var seconds = 0.5        # Time between two changes. (0.1 to 5)
  var clock = 0.0

  fn update(self, me, dt) then
    self.clock = self.clock + dt
    if self.clock > self.seconds then
      self.clock = 0.0
      me.visible = not me.visible
    end
  end
end
```

| Line | Meaning |
| first line | the title |
| `@group` | the group in the Add Component window. Use the name of your add-on |
| `@icon` | a small picture. Use the names that you find in `core/components` |
| `@needs` | components that are added with it, separated by spaces. Leave it out if there are none |
| other lines | the description |

The class name is the file name in capitals: `my_blinker.arc` holds `class MyBlinker`. Pick names that nobody else uses, best with the name of your add-on in front.

## Publish it

You need a free account at GitHub.

1. Create a new, public and empty repository there. A good name is `arcade-` and the name of your add-on.
2. Open a terminal in the folder of your add-on, and type these lines with your own names:

```sh
git init -b main
git add .
git commit -m "First version"
git remote add origin https://github.com/YOUR-NAME/arcade-my-magic.git
git push -u origin main
```

3. On the page of the repository, click the gear next to **About** and add the topic `arcade-engine-addon`. Now others find it with **Find on GitHub**.

To publish a change, raise the version in `addon.txt`, then:

```sh
git commit -am "What is new"
git push
```

Everybody who has the add-on gets it with **Update**.

## Before you share

- Try it in a new project from the template Empty.
- Write into the README what each component does. A picture helps.
- Add a licence. GitHub offers one when you create the repository.
- Use only sounds and models that you made or that you are allowed to share.
