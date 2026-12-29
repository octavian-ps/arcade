How to put the engine, this manual or your own game on GitHub, so that others can use it.

## The engine

The folder is ready to be published. Your own projects in `projects` are left out on purpose, and so is the built Arc program, because it only fits your own computer.

1. Create a new, public and empty repository on GitHub, for example `arcade`.
2. Open a terminal in the engine folder and type, with your own name:

```sh
git init -b main
git add .
git commit -m "Arcade 1.0"
git remote add origin https://github.com/YOUR-NAME/arcade.git
git push -u origin main
```

Before the first commit, `git status` shows which files will be uploaded. Everybody can see them afterwards, and also the name and email address that Git writes into each commit. If you do not want to show your email address, turn on **Keep my email addresses private** in the GitHub settings under Emails, and use the address you find there:

```sh
git config user.email "12345+YOUR-NAME@users.noreply.github.com"
```

## This manual as a website

1. Open your repository on GitHub, then **Settings** and **Pages**.
2. Under **Branch**, choose `main` and the folder `/docs`. Press **Save**.
3. After a minute or two it is at `https://YOUR-NAME.github.io/arcade/`.

The pages are written in `docs/source` as simple text. After a change, build them again. This also runs every example and tells you if one is wrong:

```sh
python3 docs/source/build.py --check
```

## Your game

To share a project so that others can look inside and change it:

1. Put the project folder into its own repository, in the same way as the engine.
2. Write into its README that people need Arcade, and that they open the game in the Hub with **Open Folder**.

If you only want people to play it, **File** and **Build Game (.arc)** makes one file that runs without the engine. Attach it to a **Release** on GitHub. [More about it](editor.html#give-your-game-to-others)

## The licence

Arcade contains Arc, which is under the GNU General Public License, version 3. So the engine is under the same licence: everybody may use, change and share it, as long as they share it under the same terms, with the source code.

This manual uses the fonts Comfortaa and Cantarell, both under the SIL Open Font License.
