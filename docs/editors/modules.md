# Modules
Modules add features to the game or change its rules. The list shows built-in modules and the modules of your project.

**Be careful.** A module is a program with full access to your computer. Only install modules from people you trust.

- Tick a module to switch it on. **Status** says why a module cannot load, for example *needs core.combat*.
- Click a module to read its description, its Read me and its settings. **Reset to defaults** brings the settings of the author back.
- **Install from zip / folder**: shows the author, the version and everything the scan found. Nothing runs before you press *Install* and tick the module.
- **Export as zip** makes a file that you can share.
- **Add to library** keeps the module on this computer. **Library** installs it into any other project.
- **New module…** is the wizard. It writes a module that already works: settings, a test, a Read me and, if you like, a HUD widget and an editor extension.

## What the scan can and cannot do
It searches the scripts for sensitive calls: starting programs, using the network, deleting files, changing project settings, loading packages.
A dishonest author can hide such calls. A clean scan is **no proof** that a module is safe.

## Changed files
`modules/modules.lock` stores a fingerprint of every installed module. If the files change later, the page says so. If you changed them yourself, press
**I know these changes**. When you install a newer version, the old one is kept in `user://brickforge_backups`.

## Example: use the leveling system in another project
1. Select *Leveling System* and press **Add to library**.
2. Open the other project, go to **Modules → Library** and choose it.
3. Read the report, press *Install* and tick the module. Defeated enemies now give experience.
