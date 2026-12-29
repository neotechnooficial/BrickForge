# Prop Creator

Build a prop piece by piece, decide what it does in the game, and use it in every level.

## Build
1. Choose a part on the left. Search by name or number, or use the star for favorites.
2. Move over the table. The part snaps to studs. Click to place it.
3. Choose a color below the list. **Paint** colors bricks that are already there. Alt+click picks a color.

| Key | Action |
|---|---|
| R / T / Y | turn, tilt, roll by 90° (Shift: 15°) |
| Esc | select mode |
| Arrows, Page Up/Down | move the selection |
| Ctrl+C, Ctrl+V, Ctrl+D | copy, paste, duplicate |
| Ctrl+G | keep bricks together |
| F | look at the selection |
| Right mouse button | turn the view; hold it and use WASD to fly |

## Moving parts, lamps and sockets
Select bricks and use the **Bricks** tab: *Moves with → New moving group* makes a door, wheel or lever.
*Add lamp here* puts a light into the bricks. Edit its pattern in **Parts & Lights**: on, blink, flicker or cycle.
A cycle with shares 0–0.5, 0.5–0.6 and 0.6–1 makes a traffic light.

## Behavior
Choose what the prop is in the game: scenery, breakable object, build pile, lever, terminal and so on. The fields below belong to that object.
Every placed copy can change them.

## Steps
Press *End step here* while building. Build piles and instructions follow these steps.

## Import and export
- LDraw models: `.ldr`, `.mpd`, `.dat`. Add folders with more parts under Project → *Part Sources*.
- Meshes: `.obj`, `.glb`, `.gltf`. Enter the size in studs, so bricks can connect.
- `.bfprop`: a prop with its own parts. Use it to share props between projects. Files from other people are safe to open: they contain data only.
