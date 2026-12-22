class_name Toyland
## 3B eşyaların çıkış ve kayboluş hareketleri.


## Sıfırdan büyüyerek belirir (hafif taşarak).
static func grow(node: Node3D, delay: float = 0.0, size: float = 1.0, seconds: float = 0.36) -> Tween:
	node.scale = Vector3.ONE * 0.001
	var tween := node.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_property(node, "scale", Vector3.ONE * size, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween


## Küçülüp silinir.
static func shrink(node: Node3D, seconds: float = 0.18) -> void:
	if not is_instance_valid(node):
		return
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 0.001, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)


## Dokununca esneyip toparlanır.
static func bump(node: Node3D, amount: float = 1.2, seconds: float = 0.3) -> void:
	var rest := node.scale
	node.scale = rest * amount
	node.create_tween().tween_property(node, "scale", rest, seconds).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
