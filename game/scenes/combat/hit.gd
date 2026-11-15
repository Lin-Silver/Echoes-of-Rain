class_name Hit
extends RefCounted
## Damage payload passed from a hitbox to a hurtbox owner.

var damage := 0.0
var element := ""
var knockback := Vector2.ZERO
var source: Node = null
var parryable := true
var tag := ""


static func make(dmg: float, src: Node, kb: Vector2 = Vector2.ZERO, elem: String = "") -> Hit:
	var h := Hit.new()
	h.damage = dmg
	h.source = src
	h.knockback = kb
	h.element = elem
	return h
