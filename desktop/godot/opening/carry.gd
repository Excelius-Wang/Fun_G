extends RefCounted
## The storm lantern hangs from the hand that carries it, in every picture of Cal's sheet, and swings as he runs.
const Actor = preload("res://actors/hd2d_actor.gd")
const Figure = preload("figure.gd")
const WIRE := 0.27                     # from the hand down to the middle of the lamp
## Where that hand is: pixels of his sheet ahead of his middle and above his soles.
## From the side it is the hand nearer to us. From the front and from behind there are two, the one on our left comes first.
const GRIP := {
	11: [7, 84], 12: [4, 86], 13: [-5, 81], 14: [-33, 86], 15: [-37, 86], 16: [-28, 84], 17: [-13, 81], 18: [12, 87], 19: [-4, 78],
	21: [30, 81], 22: [10, 84], 23: [-22, 88], 24: [-45, 97], 25: [-44, 93], 26: [-20, 76], 27: [52, 106], 28: [51, 101], 37: [-76, 87], 38: [-60, 83],
	20: [-37, 93, 30, 87], 29: [-33, 86, 51, 91], 30: [-35, 82, 44, 82], 31: [-33, 84, 51, 91], 32: [-38, 82, 42, 82],
	33: [-42, 80, 43, 86], 34: [-39, 80, 42, 80], 35: [-41, 81, 44, 83], 36: [-39, 80, 42, 80],
}
const STANDING := [-30, 86, 37, 91]    # every picture of him standing and looking at us
var _hand := Vector3.INF
var _swing := Vector2.ZERO
var _ahead := Vector3.INF


## Hangs it there. Gives back where its light comes from: that follows more slowly, or the whole ground would jerk with every step.
func hang(thing: Node3D, who: Actor, dt: float) -> Vector3:
	who.idle_timer = minf(who.idle_timer, 3.0)      # with a lamp in his hand he does not see to his scarf
	var g: Array = GRIP.get(who.shown, STANDING)
	var x: float = g[0] * (-1.0 if who.mirrored else 1.0)
	var y: float = g[1]
	if g.size() > 2 and (who.facing > 0) == (who.pose_dir >= 3):      # he does not change hands when he turns
		x = g[2]
		y = g[3]
	y -= who.nudge.get(str(who.shown), [0, 0])[1]
	var pitch := deg_to_rad(Actor.PITCH_DEG)
	var now := who.position + Vector3(x / Actor.PIX_PER_UNIT, y / Actor.PIX_PER_UNIT / cos(pitch) + 0.10 * tan(pitch), 0.10)
	if _hand.is_finite() and _hand.distance_to(now) < 1.5:
		_swing.y += clampf((_hand.x - now.x) * 1.6, -0.35, 0.35)
	_hand = now
	_swing.y -= (_swing.x * 9.8 / WIRE + _swing.y * 5.0) * dt
	_swing.x = clampf(_swing.x + _swing.y * dt, -0.45, 0.45)
	Figure.hang_at(thing, now, WIRE, _swing.x)
	var off := thing.position - who.position
	_ahead = _ahead.lerp(off, 1.0 - exp(-dt * 5.0)) if _ahead.is_finite() else off
	return who.position + _ahead
