# Assets

Look at all bricks, and bring your own pictures, sounds and 3D models into the project.

## Bricks
![The brick browser](../images/assets.webp)

1. The **parts**, with search, categories and colors.
2. The selected part, large. Below it are the author and the license.
3. **Pictures, Sounds & Models**: your own files.

More parts: add a folder or zip under **Project → Game → Part Sources**.

## Your own files
Open **Pictures, Sounds & Models**.
1. **Import file…** copies a file into `game/assets/`. Nothing is overwritten.
2. Click the file to see it, hear it, and read which files use it.
3. Fill in **Made by** and **License** and press **Save credit**. The credits screen of the game shows it.

| Kind | Files | Where you use it |
|---|---|---|
| Picture | PNG, JPG, WebP, SVG | icons, faces, HUD, title screen |
| Sound and music | OGG, WAV, MP3 | levels, films, powers |
| 3D model | GLB | **Levels → Scenery → Place a model…** |
| Font | TTF, OTF | themes |

The limit is 100 MB for one file. **Move to trash** warns when something still uses the file.

> Only use files you made or may use. Pictures and music from the internet usually belong to somebody.

## Example: your own music
1. Import `march.ogg`. Its path is `res://game/assets/sounds/march.ogg`.
2. **Levels → Level**: enter this path as the music.
3. **Save** and **▶ Play**.
