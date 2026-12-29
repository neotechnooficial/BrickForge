@tool
class_name BFLogicGraph
extends Resource
## Events and actions connected without code.

@export var nodes: Array[BFLogicNodeData] = []
## From node, from output, to node, to input.
@export var links: Array[Vector4i] = []


func find(id: int) -> BFLogicNodeData:
	for node: BFLogicNodeData in nodes:
		if node.id == id:
			return node
	return null


func get_next_id() -> int:
	var highest: int = 0
	for node: BFLogicNodeData in nodes:
		highest = maxi(highest, node.id)
	return highest + 1


func add(type: StringName, properties: Dictionary = {}, position: Vector2 = Vector2.ZERO) -> int:
	var node: BFLogicNodeData = BFLogicNodeData.new()
	node.id = get_next_id()
	node.type = type
	node.position = position
	node.properties.assign(properties)
	nodes.append(node)
	return node.id


## [param output] and [param input] count from 0.
func connect_nodes(from: int, to: int, output: int = 0, input: int = 0) -> void:
	var link: Vector4i = Vector4i(from, output, to, input)
	if link not in links:
		links.append(link)


func get_targets(from: int, output: int) -> Array[Vector4i]:
	return links.filter(func(link: Vector4i) -> bool: return link.x == from and link.y == output)
