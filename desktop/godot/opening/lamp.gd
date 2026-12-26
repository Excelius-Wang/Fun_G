extends Node3D
## A storm lantern: iron foot, glass, a hood and a wire to carry it by. Cal's, and the one Nora hangs in the gap.
const Kit = preload("res://world/scenic/mesh.gd")
const T = preload("res://world/scenic/tones.gd")


func _init(mat: Material) -> void:
	var k := Kit.new(2)
	k.lathe(Vector3.ZERO, [Vector2(0, -0.17), Vector2(0.10, -0.17), Vector2(0.10, -0.10), Vector2(0.06, -0.09)], "5d4a48", Kit.STEEL, 0.4, Basis.IDENTITY, 10)
	k.lathe(Vector3.ZERO, [Vector2(0.06, -0.09), Vector2(0.095, 0.0), Vector2(0.06, 0.09)], "ffd27a", Kit.GLOW, 0.0, Basis.IDENTITY, 10)
	k.lathe(Vector3.ZERO, [Vector2(0.09, 0.09), Vector2(0.07, 0.14), Vector2(0.03, 0.17), Vector2(0, 0.17)], "5d4a48", Kit.STEEL, 0.4, Basis.IDENTITY, 10)
	for s: float in [-1.0, 1.0]:
		k.rod(Vector3(s * 0.10, -0.10, 0), Vector3(s * 0.08, 0.12, 0), 0.012, "3a3034", Kit.STEEL, 0.0, 5)
	k.rod(Vector3(-0.07, 0.14, 0), Vector3(0, 0.27, 0), 0.010, "3a3034", Kit.STEEL, 0.0, 5)
	k.rod(Vector3(0.07, 0.14, 0), Vector3(0, 0.27, 0), 0.010, "3a3034", Kit.STEEL, 0.0, 5)
	k.bake(self, "Lantern", mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # its light stands beside it, not in it


## The old boat davit in the gap that Nora hangs hers on: the same one, whether one stands before it or comes home to it over the salt.
static func davit(k: Kit, o: Vector3, hook: Vector3) -> void:
	k.box(o + Vector3(0, 0.22, 0), Vector3(0.52, 0.46, 0.52), T.STONE[2], Kit.STONE, 0.7)
	k.rod(o + Vector3(0, 0.2, 0), o + Vector3(0, 2.72, 0), 0.085, "6a6468", Kit.STEEL, 0.5, 10)
	k.rod(o + Vector3(0.06, 2.62, 0), Vector3(hook.x - 0.22, 2.68, hook.z), 0.06, "6a6468", Kit.STEEL, 0.5, 8)
	k.rod(o + Vector3(0, 1.95, 0), o + Vector3(-0.62, 2.62, 0), 0.04, "6a6468", Kit.STEEL, 0.5, 6)
	k.lathe(o + Vector3(0, 2.70, 0), [Vector2(0.11, 0), Vector2(0.10, 0.08), Vector2(0, 0.12)], "5d4a48", Kit.STEEL, 0.6, Basis.IDENTITY, 10)
	k.rod(Vector3(hook.x, 2.66, hook.z), Vector3(hook.x, hook.y + 0.24, hook.z), 0.018, "3a3034", Kit.STEEL, 0.4, 5)
