# Modules

Modules add features to the game or change its rules. The list shows the built-in modules and those of your project.

**Be careful.** A module is a program with full access to your computer. Only install modules from people you trust.

![The module page](../images/modules.webp)

1. The **list**. Tick a module to switch it on. **Status** says why one cannot load, for example *needs core.combat*.
2. **New module…** writes a module that already works.
3. **Install from zip…** adds a module that you downloaded.
4. The selected module: what it does, its **settings** and its Read me.

## Try a module
The example game has a small leveling system: heroes get stronger by fighting.
1. Click *Leveling System* and read what it does.
2. Set *Default Xp* to 100.
3. Run the game and defeat an enemy. The bar at the bottom left fills up faster.
4. **Reset to defaults** brings the settings of the author back.

## Install a module
1. **Install from zip…** or **Install from folder…**. Nothing runs yet.
2. Read the report: author, version and everything the scan found.
3. Press *Install*, then tick the module in the list.

The scan searches the scripts for sensitive calls: starting programs, using the network, deleting files, changing project settings, loading packages.
A dishonest author can hide such calls. A clean scan is **no proof** that a module is safe.

## Use a module in another project
1. Select it and press **Add to library**. It stays on this computer.
2. Open the other project, go to **Modules → Library** and choose it.
3. Read the report, press *Install* and tick it.

**Export as zip…** makes a file that you can give to other people.

## Make your own
Press **New module…**, enter your name and a title. You get settings, a test, a Read me and, if you like, a HUD widget and an editor part.
This is the start of the code tutorials: [your first module](../modding/GETTING_STARTED.md).

## Changed files
`modules/modules.lock` stores a fingerprint of every installed module. If the files change later, the page says so. If you changed them yourself, press
**I know these changes**. When you install a newer version, the old one is kept in `user://brickforge_backups`.
