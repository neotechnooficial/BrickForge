# Health

**You make:** health in percent, with more health for strong characters.  
**Files:** `module.json`, `module.gd`, `percent_health.gd`.

**Try it when it is done:**
1. Switch the module on and start a level. The hearts are a bar with `100%`.
2. Let an enemy hit you and watch the number.

## How it works
The game counts health in hearts or in points (**Project → Game → Health Style**). A module can count in its own way: replace the service
`health_model`. This one uses points, shows percent, and gives characters with the tag `strong` half as much again.

```json
// file: module.json
{
  "id": "me.health",
  "name": "Percent Health",
  "version": "1.0.0",
  "api_version": "^1.1",
  "entry": "module.gd",
  "depends": ["core.combat@^1.0", "core.characters@^1.0"]
}
```
```gdscript
# file: percent_health.gd
@tool
extends BFNumberHealthModel


func get_max_health(character: BFCharacter) -> int:
	var points: int = super(character)
	return roundi(points * 1.5) if character.has_tag(&"strong") else points


func get_text(health: int, maximum: int) -> String:
	return "%d%%" % roundi(100.0 * health / maxi(maximum, 1))
```
```gdscript
# file: module.gd
@tool
extends BFModule


func _register(api: BFApi) -> void:
	api.services.replace(&"health_model", preload("percent_health.gd").new(10))
```

| Function | Decides |
|---|---|
| `uses_hearts` | hearts or a bar on the HUD |
| `from_half_hearts` | what half a heart of ordinary content is worth |
| `get_max_health`, `get_boss_health`, `get_vehicle_health` | full health |
| `get_damage`, `get_vehicle_damage` | what a hit takes |
| `get_text` | `{player.health_text}` and the text on the bar |

Health is always a whole number. In your own code use `character.get_max_health()`, `heal()`, `lose_health()` and
`BFHit.make(source, 2).with_points(60)`. They work with every model.
