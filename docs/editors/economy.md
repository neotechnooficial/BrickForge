# Collectibles & Economy

Everything players find, earn and buy.

## Prices and the shop
![Shop catalog](../images/economy.webp)

1. The tab **Shop catalog**.
2. **Players buy characters**: in the shop, on the character screen, in both places or nowhere.
3. How each character, vehicle and extra is unlocked, and its price.
4. **Save**.

| Way | Players get it |
|---|---|
| Start | from the beginning |
| Story | after the level you choose |
| Token | find the token in a level, then pay |
| Buy | pay |
| Minikit | find all minikits of the level |
| Gold Bricks | own this many gold bricks |

### Where players buy characters
| Choice | In the game |
|---|---|
| in the shop | the shop has a section *Characters*. The character screen shows the price and says where to buy. This is how it always was |
| on the character screen | the section in the shop is gone. Players hold Tab in Free Play, go to a padlock and press *Accept* |
| in both places | both of the above |
| nowhere | nothing is sold. Characters come from the story, tokens stay without use |

![Buying on the character screen](../images/game_buy.webp)

Buying on the character screen asks once more, so nobody spends studs by mistake. Letting go of Tab never buys.
Switch the question off under **HUD & Menus → Character screen → Ask Before Buying**.

## Is there enough to find?
![Overview](../images/economy_overview.webp)

1. **Overview** compares the studs placed in each level with its target and counts gold bricks by source.
2. **Check** lists mistakes, such as a token that is not placed anywhere.

## The other tabs
| Tab | What it does |
|---|---|
| **Collectibles** | renames the built-in kinds or adds new ones. HUD, menus and levels follow |
| **Extras** | the bonuses of the Extras menu, such as double studs |
| **Studs and rules** | stud values and colors, the name of the stud meter, shop sections, completion in percent |
| **Codes and hints** | cheat codes, and hints for sale |

## Example: rename minikits to gears
1. Open **Collectibles** and choose *Minikit*.
2. Change both names to `Gear` and `Gears`. Choose another shape or color if you like.
3. **Save**. A file appears in `game/collectibles/`. Delete it to get the built-in version back.

## Example: a character that must be found
1. **Shop catalog**: set the character to *Token* and enter a price.
2. **Levels → Collectibles → Collectible**: place it in a hidden corner. *Type Id* is `core.token`, *Reward* is the id of the character.
3. **Overview → Check** no longer complains.
4. Play the level and find it. Then buy the character where you chose to sell them.

## Common problems
| Problem | Reason |
|---|---|
| A character is not for sale | It is set to *Token* and the token was not found yet |
| The shop is empty | Everything is unlocked, or nothing is set to *Buy* |
| Nobody can reach the shop | Place a *Shop Counter* in the world, or add a button with `goto:shop` to a menu |
