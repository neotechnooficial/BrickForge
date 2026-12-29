# Characters

Make a hero, a villain or a creature, and play it a moment later.

![The character page](../images/characters.webp)

1. The **list** of characters. **New…** makes one, **Copy…** starts from one that exists.
2. The **stage**. Drag with the right mouse button to look around. *Pose* and *Action* play animations.
3. The **tabs** with everything you can change.
4. **Save**.
5. **▶ Try** starts a test course that has something for every ability.

## Make a character
1. **New…** and type a name.
2. **Figure**: choose colors, hair or a hat, things for the hands, wings or a tail. *Surprise me* gives a random look.
3. **Prints**: choose a face and a print, or paint your own.
4. **Abilities**: choose what the character can do.
5. **Unlock**: decide how players get it.
6. **Save**, then **▶ Try**.

The line at the bottom tells you what is missing. Ctrl+Z undoes every change.

## Abilities
![Abilities](../images/characters_abilities.webp)

1. Open **Abilities**.
2. **Can do** is a list of words. Click a word to switch it on. Objects in levels ask for them: a *Terminal* asks for *Hacker*.
3. **Powers and weapons** are things the character does with a button. Press **Add ▾**, for example *Bomb*, *Fire ball* or *Grapple hook*.

A power brings its own word. A ✓ in front of a word means: comes from a power below. So a character with the *Grapple hook* needs no click on *Grapple*.

| You want | Choose |
|---|---|
| destroy silver things | Bomb |
| cut gold things | Laser blaster or Laser cutter |
| pull itself up | Grapple hook |
| repair machines | click *Fix* |
| hack terminals | click *Hacker* |
| jump twice | Double jump |

*Special* is the second button (K), *attack* replaces the normal blow.

## Paint a character
![The painter](../images/characters_paint.webp)

Open **Prints** and scroll to *Painter*.

1. Choose the **part**: head, body, arm, hand, leg, hair.
2. Choose the **side** of this part.
3. Choose a **tool**, a color and the width of the pen.
4. Paint in this picture …
5. … or directly on the figure. Turn the view to reach the back and the sides.

| Tool | What it does |
|---|---|
| Move | drags shapes in the picture. Drag the corner to change the size. On the figure: choose a part |
| Pen | draws freely |
| Line | draws a straight line |
| Eraser | removes paint. Ready-made prints stay |
| Bucket | fills an area up to the next color |
| Pick | takes a color from the figure |

**Mirror** paints both sides at once, for example both arms. The buttons with **+** add shapes, text, a ready print or an image.
The list below shows the layers, the top one first. *Remove all paint* cleans the whole figure. Ctrl+Z undoes every stroke.

Good to know:
- The head has one long picture that goes all around it. The face is in the middle, the back of the head on both ends.
- The front of both legs is one picture.
- Paint on hair or a hat fits this part only. Choose the hair first.
- Creatures and own models cannot be painted.

### Example: a scar and a tattoo
1. **Pen**, dark red, thin. Draw a short line over the eye.
2. **Pen**, blue. Turn the view and draw on the upper arm.
3. **Bucket**, white. Click a hand: now it wears a glove on that side.

### Your own picture as a face
1. Copy the picture into the project folder. Best is a square PNG with a transparent background: only eyes, mouth and so on.
2. On **Prints**, set the ready-made *Face* to `none`. Otherwise it shows through.
3. Choose *Part: Head* and **Face and around**. Click **+ Image…**, choose the picture and drag its corner until it has the right size.

A picture with a background also works. Set the *Skin* color on **Figure** to the color of that background, so the edges do not show.

## The icon
Players see the character as an icon next to the hearts, on the character screen and in the shop. Without a picture of your own it is the face.
The top of **Figure** shows it as players see it.

To use your own picture:
1. Copy a picture into the project folder: PNG, JPG, WebP or SVG. Best is a square of 256 × 256 pixels or more.
2. **Figure → Icon → …** and choose it. **×** goes back to the face.
3. Save.

The middle is cut out of wide or tall pictures. Keep the face away from the corners.
Outfits can have their own icon under **Outfits**. Without one they use the icon of the character.

| Where | Setting | What it does |
|---|---|---|
| **HUD & Menus → Themes** | *Icon Border* | switches the ring on or off for all characters |
| | *Icon Border Color* | its color |
| | *Icon Selected Color* | the ring of the selected character |
| **Characters → Figure** | *Icon Border* | *theme*: as above. *color*: an own color. *none*: no ring |
| **HUD & Menus → Character screen** | *Icon Shape* | round, rounded or square on the character screen |

A figure with its own model uses the bone `head`. Without one, the top of the model is taken as the face.

## How players get a character
![Unlock](../images/characters_unlock.webp)

1. Open **Unlock**.
2. Choose the **Kind**.
3. Enter the **Price**, the **Level** or the **Amount**, depending on the kind.

| Kind | Players get the character |
|---|---|
| Start | from the beginning |
| Story | by finishing the level under *Level* |
| Token | by finding a token in a level and then paying the price |
| Buy | by paying the price |
| Minikit | by finding all minikits of the level |
| Gold Bricks | by owning this *Amount* of gold bricks |
| Custom | when the Logic Graph or a module says so |

**Where do players buy?** In the shop, on the character screen, in both places or nowhere. One setting for the whole game:
[Collectibles & Economy → Shop catalog](economy.md#where-players-buy-characters).

In Free Play players press or hold *Choose character* (Tab) to see every playable character:

![The character screen in the game](../images/game_characters.webp)

| Icon | Meaning |
|---|---|
| face | unlocked |
| padlock | can be bought now. Select it to see the price |
| dark shape | not available yet. Select it to see how to get it |
| crossed out | another player is using it |

*Group* on the tab **Figure** sorts this screen. You can change its whole design: [the character screen](hud.md#the-character-screen).

## Rules
Speed, jump height, hearts, way of fighting, way of moving, small jokes while waiting, voice and foot steps.

| Setting | Choices |
|---|---|
| Melee style | sword, fists, spear, hammer, spin, kicks |
| Animation style | classic, heavy, robot, bouncy, sneaky, spooky |

- **Move Modes** are extra ways of moving. *Add ▾ → Wall Run*: hold jump next to a wall to run along it.
  Modules can add more ([how](../modding/examples/14-movement-modes.md)).
- **Partner Behavior** is what the character does while nobody plays it. Empty uses the choice on the **Project** page.

## Outfits
An outfit is another look, with its own abilities if you like. Create it under **Outfits**, then choose it in the menu at the top (*Normal look*).
Everything on *Figure*, *Prints* and *Abilities* now changes the outfit.

## Your own 3D model
Set *Body Type* to `core.custom` and choose a scene. Animations named `idle`, `run`, `jump` and `attack` are used if they exist.

## Common problems
| Problem | Reason |
|---|---|
| The character is not in Story Mode | Add it in the level under **Cast** |
| It is not on the character screen | *Is Playable* on the tab **Rules** is off, or you did not save |
| A power does nothing | It may need a target: a *Grapple Point*, a gold object. Use **▶ Try** |
| My face print has a face behind it | Set *Face* to `none` on **Prints** |
