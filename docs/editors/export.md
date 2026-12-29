# Test & Export
- **Validate Project** checks levels, quests, missing files, menus and translations.
- **Export Game** makes a folder in `build/` that you can zip and share. The game then starts once without a window and tests itself.
- If templates are missing, use *Editor → Manage Export Templates → Download and Install* in Godot.
- macOS games must be signed on a Mac to open without a warning.

The self-test by hand: `Game.exe --headless -- --bf-check`. Exit code 0 means everything loaded and a level started.
