# Collectibles & Economy
Everything players find, earn and buy.

- **Overview** compares the studs placed in each level with its target and counts gold bricks by source. *Check* lists mistakes, such as a token that is not placed anywhere.
- **Collectibles** renames the built-in kinds or adds new ones. The HUD, menus and Level Editor follow.
- **Shop catalog** sets how each character, vehicle and extra is unlocked, and its price.
- **Extras** edits the bonuses of the Extras menu.
- **Studs and rules** holds stud values, the name of the stud meter, shop sections and completion weights.
- **Codes and hints** holds cheat codes and hints for sale.

## Example: rename minikits to gears
1. Open **Collectibles** and choose *Minikit*.
2. Change both names. Choose another shape or color if you like.
3. Press **Save**. A file appears in `game/collectibles/`. Delete it to get the built-in version back.

## Example: a character that must be found
1. **Shop catalog**: set the character to *Token* and choose a price.
2. **Levels**: place a *Collectible*, type `core.token`, reward = id of the character.
3. **Overview → Check** says nothing about it any more.
