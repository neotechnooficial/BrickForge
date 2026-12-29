# Character Editor

Make a hero, a villain or a creature, and play it a moment later.

## Make a character
1. **BrickForge → Characters → New…** and type a name.
2. **Figure**: choose colors, hair or a hat, things for the hands, wings or a tail. *Surprise me* gives a random look.
3. **Prints**: choose a face and a print, or paint your own (see below).
4. **Abilities**: click the things the character *can do*. Add powers with **Add ▾**, for example *Bomb* or *Fire ball*.
5. Press **▶ Try**. The test course has something for every ability.

The line at the bottom tells you what is missing. Ctrl+Z undoes every change.

## The icon
Players see the character as a round icon next to the hearts, on the character screen and in the shop. Without a picture of your own it is
the face, always in the middle. The top of **Figure** shows it as players see it.

To use your own picture:
1. Copy a picture into the project folder: PNG, JPG, WebP or SVG. Best is a square of 256 × 256 pixels or more.
2. **Figure → Icon → …** and choose it. **×** goes back to the face.
3. Save.

The middle is cut out of wide or tall pictures. Keep the face away from the corners, because the icon is a circle.
Outfits can have their own icon under **Outfits**. Without one they use the icon of the character.

### The border
| Where | Setting | What it does |
|---|---|---|
| **HUD & Menus → Themes** | *Icon Border* | switches the ring on or off for all characters |
| | *Icon Border Color* | its color |
| | *Icon Selected Color* | the ring of the selected character |
| **Characters → Figure** | *Icon Border* | *theme*: as above. *color*: an own color. *none*: no ring |

A figure with its own model uses the bone `head`. Without one, the top of the model is taken as the face.

## The painter
Choose Chest, Back, Legs or Face. Add shapes, text, one of the ready prints or an image. Drag a shape to move it and drag its
corner to change its size. **Pen** draws lines. **Mirror** puts new shapes on both sides. The list shows the layers, the top one first.

### Your own picture as a face
1. Copy the picture into the project folder. Best is a square PNG with a transparent background: only eyes, mouth and so on.
2. On **Prints**, set the ready-made *Face* to `none`. Otherwise it shows through.
3. Click **Face → + Image…**, choose the picture and drag its corner until it has the right size.

A picture with a background also works. Set the *Skin* color on **Figure** to the color of that background, so the edges do not show.

## The stage
Drag with the right mouse button to look around. *Pose* and *Action* play animations. The ▶ buttons below show each power.

## Rules
Speed, jump height, hearts, way of fighting, way of moving, small jokes while waiting, voice and foot steps.

| Setting | Choices |
|---|---|
| Melee style | sword, fists, spear, hammer, spin, kicks |
| Animation style | classic, heavy, robot, bouncy, sneaky, spooky |

**Move Modes** are extra ways of moving. *Add ▾ → Wall Run*: hold jump next to a wall to run along it. Modules can add more
([how](../modding/examples/14-movement-modes.md)).

**Partner Behavior** is what the character does while nobody plays it. Empty uses the choice on the **Project** page.

## Outfits
An outfit is another look, with its own abilities if you like. Create it under **Outfits**, then choose it in the menu at the top.
Everything on *Figure*, *Prints* and *Abilities* now changes the outfit.

## Unlock
How players get the character: from the start, by finishing a level, by finding a token, by buying, with minikits or with gold bricks.
*Group* on the first page sorts the character screen of Free Play. Every playable character is there:

| Icon | Meaning |
|---|---|
| face | unlocked |
| padlock | can be bought now. Select it to see the price |
| dark shape | not available yet. Select it to see how to get it |
| crossed out | another player is using it |

## Your own model
Set *Body Type* to `core.custom` and choose a scene. Animations named `idle`, `run`, `jump` and `attack` are used if they exist.
