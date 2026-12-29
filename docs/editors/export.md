# Test & Export

Check the whole project, then make a game that your friends can start without Godot.

![Test and export](../images/export.webp)

1. **Validate Project** looks for mistakes in levels, quests, files, menus and translations.
2. The **platform**: Windows, Linux or macOS.
3. **Export Game** makes the game.
4. **Open folder** shows it.

## Give your game to a friend
1. Press **Validate Project**. Every line says where the mistake is. Correct it and check again until there are no errors.
2. Choose *Windows* and press **Export Game**. The game then starts once without a window and tests itself.
3. Press **Open folder**. Zip everything in it and send the zip.
4. Your friend unpacks the zip and starts the `.exe`. Windows may warn about an unknown author: *More info → Run anyway*.

**The first time** Godot needs its export templates. If they are missing: *Editor → Manage Export Templates → Download and Install*.

## Good to know
- Test the exported game yourself before you send it.
- macOS games must be signed on a Mac to open without a warning.
- *With error messages* makes a bigger version with a window for messages. Use it when something works in the editor but not in the exported game.
- The credits screen must stay in your game. It names the authors of the bricks, as their license asks for.
- The self-test by hand: `Game.exe --headless -- --bf-check`. Exit code 0 means everything loaded and a level started.
