extends Node
## Generic object pools. acquire(kind) -> Node (built by registered factory),
## release(kind, node) returns it. Released nodes are de-parented and hidden.

var _factories: Dictionary = {}
var _free: Dictionary = {}
var _live_counts: Dictionary = {}


func register(kind: String, factory: Callable, prewarm: int = 0) -> void:
	_factories[kind] = factory
	if not _free.has(kind):
		_free[kind] = []
	for i in prewarm:
		_free[kind].append(factory.call())


func acquire(kind: String) -> Node:
	var stack: Array = _free.get(kind, [])
	var node: Node = null
	while stack.size() > 0:
		var cand: Node = stack.pop_back()
		# skip freed nodes and ones whose deferred release hasn't run yet
		if is_instance_valid(cand) and cand.get_parent() == null:
			node = cand
			break
	if node == null:
		node = _factories[kind].call()
	_live_counts[kind] = int(_live_counts.get(kind, 0)) + 1
	return node


func release(kind: String, node: Node) -> void:
	# deferred: callers often release during physics callbacks
	if not is_instance_valid(node):
		return
	_live_counts[kind] = int(_live_counts.get(kind, 0)) - 1
	_do_release.call_deferred(kind, node)


func _do_release(kind: String, node: Node) -> void:
	if not is_instance_valid(node):
		return
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	if node is CanvasItem:
		node.visible = false
	if not _free.has(kind):
		_free[kind] = []
	_free[kind].append(node)


func live(kind: String) -> int:
	return int(_live_counts.get(kind, 0))


func clear_all_live() -> void:
	_live_counts.clear()
