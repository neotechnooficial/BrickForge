# Story

This page decides which level comes after which, makes films with your characters and translates the game.

## Order of the levels
![The story map](../images/story_map.webp)

Every box is a level.
1. Drag from the **yellow dot** of a level to the **blue dot** of the next one. The second level now opens after the first.
2. Drop a level in another column to move it to that episode.
3. Click a level to change its name, its *Intro* and its *Outro*. Double-click opens it on the page **Levels**.
4. **Save**.

A level without a line from the left is open from the start.

## Make a film
![Cutscenes](../images/cutscenes.webp)

1. **New…** and type a name.
2. **Stage Level**: choose a level or a world. You see your actors in the real place.
3. **Add track ▾** adds an actor, the camera, texts, sounds or effects.
4. The **timeline**. The red line is now. Drag it to see every moment. Double-click a track to add a clip.
5. **Free camera**: fly to the view you want.
6. **Copy view to clip** gives this view to the camera clip.
7. **▶ Play**.

**Example: a hero walks in and says hello**
1. New film, *Stage Level* is your first level.
2. **Add track ▾ → Actor**, choose the hero. Double-click the track at 0 s. In the clip, *From* is where the hero starts and *To* is where they walk.
3. Choose the *Camera* track and add a clip. Switch on **Free camera**, look at the hero, press **Copy view to clip**.
4. **Add track ▾ → Subtitle**. Add a clip at 2 s, choose the speaker and type `Hello!`. The hero mumbles while the text is shown.
5. **Save** and **▶ Play**.
6. Go to **Story map**, click the level and choose the film as *Intro*.

- **Event** clips open doors or send a signal to the Logic Graph.
- The logic node *Play Cutscene* starts a film in the middle of a level.
- *Can Skip* lets players skip it.

## Languages
1. Open the tab **Languages** and press **Add language…**. Type a code such as `de`, `fr` or `pt_BR`.
2. On the left is the text of the game. Write the translation on the right. Keep words in `{curly braces}` as they are.
3. **Save**. Players choose the language in the options.

*Only missing* shows what is not translated yet.

## Common problems
| Problem | Reason |
|---|---|
| The film is black | No *Stage Level*, or no camera clip at this time |
| The actor stands in the ground | Lift *From* and *To* a little: Y is the height |
| The intro does not come in Free Play | Switch on *Plays In Free Play* in the film |
