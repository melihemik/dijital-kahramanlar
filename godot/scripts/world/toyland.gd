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


## Küçülüp silinir; keep ise silinmez, yalnızca gizlenir.
static func shrink(node: Node3D, seconds: float = 0.22, keep: bool = false) -> void:
	if not is_instance_valid(node):
		return
	var from := node.scale
	var tween := node.create_tween()
	tween.tween_method(func(t: float) -> void: node.scale = from * fold(t), 0.0, 1.0, seconds)
	tween.tween_callback(node.hide if keep else node.queue_free)


## Kapanma eğrisi (1 → 0): önce azıcık şişer, sonra yumuşakça biter; son karede iri kalıp birden kaybolmaz.
static func fold(t: float) -> float:
	return maxf(0.001, (1.0 - t) * (1.0 - t) * (1.0 + 3.2 * t))


## Dokununca esneyip toparlanır. Üst üste çağrılınca eski hareket kesilir, nesne hep kendi boyuna döner.
static func bump(node: Node3D, amount: float = 1.2, seconds: float = 0.3) -> void:
	var rest := node.scale
	if node.has_meta(&"bump"):
		var last: Array = node.get_meta(&"bump")
		if (last[0] as Tween).is_running():
			rest = last[1]
			(last[0] as Tween).kill()
	var tween := node.create_tween()
	node.set_meta(&"bump", [tween, rest])
	tween.tween_property(node, "scale", rest * amount, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", rest, seconds).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
