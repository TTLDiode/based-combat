class_name EnemyJuice
extends RefCounted

# Procedural animation for single-frame (or near-static) enemy sprites.
#
# The point: one drawn pose per enemy is enough. Telegraph, attack, hit
# reaction, morale stagger and death are all transform tweens plus shader
# state, so adding an enemy costs one frame of art instead of a sheet.
# When real animation lands later, swap the sprite and these still apply.
#
# Owned by EnemyController; operates on its AnimatedSprite2D.

const SHADER_PATH := "res://Shaders/enemy_sprite.gdshader"

# Motion tuning — all durations in seconds.
const BOB_DISTANCE:    float = 3.0
const BOB_DURATION:    float = 1.6
const TELEGRAPH_LEAN:  float = 10.0
const LUNGE_DISTANCE:  float = 46.0
const RECOIL_DISTANCE: float = 14.0
const STAGGER_SHAKE:   float = 5.0
const DEATH_DURATION:  float = 0.75

var _sprite: Node2D
var _mat: ShaderMaterial

# Rest transform, captured at init so every tween has something to return to.
var _rest_pos: Vector2
var _rest_scale: Vector2
var _rest_rot: float

# Tracked separately so a hit flash never cancels a lunge, and vice versa.
var _motion_tween: Tween
var _shader_tween: Tween
var _bob_tween: Tween

var _dying: bool = false


func _init(sprite: Node2D) -> void:
	_sprite     = sprite
	_rest_pos   = sprite.position
	_rest_scale = sprite.scale
	_rest_rot   = sprite.rotation
	_ensure_material()


# The scene may already carry a material; only install ours if absent, so a
# hand-authored one in the Inspector wins.
func _ensure_material() -> void:
	if _sprite.material is ShaderMaterial:
		_mat = _sprite.material
		return
	var shader := load(SHADER_PATH) as Shader
	if shader == null:
		push_warning("EnemyJuice: shader missing at %s — visual effects disabled." % SHADER_PATH)
		return
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_sprite.material = _mat


func _set_param(name: String, value) -> void:
	if _mat != null:
		_mat.set_shader_parameter(name, value)


# ── Identity ─────────────────────────────────────────
# Cheap differentiation while every enemy shares one sprite sheet.
func set_identity(tint: Color, sprite_scale: float = 1.0) -> void:
	_set_param("tint", tint)
	_rest_scale = _sprite.scale * sprite_scale
	_sprite.scale = _rest_scale


# ── Idle ─────────────────────────────────────────────
# Gentle vertical drift. Runs forever until stopped; keeps a static pose from
# reading as a frozen image between turns.
func start_idle() -> void:
	if _dying:
		return
	_kill(_bob_tween)
	_bob_tween = _sprite.create_tween().set_loops()
	_bob_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bob_tween.tween_property(_sprite, "position:y", _rest_pos.y - BOB_DISTANCE, BOB_DURATION)
	_bob_tween.tween_property(_sprite, "position:y", _rest_pos.y, BOB_DURATION)


func stop_idle() -> void:
	_kill(_bob_tween)


# ── Telegraph ────────────────────────────────────────
# Slow lean away from the player before acting — the wind-up that makes the
# lunge land. `dir` is -1 facing left, 1 facing right.
func telegraph(dir: float = -1.0) -> void:
	if _dying:
		return
	stop_idle()
	_kill(_motion_tween)
	_motion_tween = _sprite.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_property(_sprite, "position:x", _rest_pos.x - TELEGRAPH_LEAN * dir, 0.35)


# ── Attack ───────────────────────────────────────────
# Fast lunge, hard stop, slow return. The asymmetry is what sells impact:
# accelerate in, decelerate out.
func lunge(dir: float = -1.0) -> void:
	if _dying:
		return
	stop_idle()
	_kill(_motion_tween)
	var target_x := _rest_pos.x + LUNGE_DISTANCE * dir
	_motion_tween = _sprite.create_tween()
	_motion_tween.tween_property(_sprite, "position:x", target_x, 0.10) \
		.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)
	_motion_tween.tween_interval(0.06)
	_motion_tween.tween_property(_sprite, "position:x", _rest_pos.x, 0.35) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_motion_tween.finished.connect(start_idle, CONNECT_ONE_SHOT)


# ── Hit reaction ─────────────────────────────────────
# Flash and recoil. Squash on the way in reads as absorbing the blow.
func hit(dir: float = 1.0) -> void:
	if _dying:
		return
	flash(1.0, 0.06, 0.22)

	stop_idle()
	_kill(_motion_tween)
	_motion_tween = _sprite.create_tween().set_parallel(true)
	_motion_tween.tween_property(_sprite, "position:x", _rest_pos.x + RECOIL_DISTANCE * dir, 0.07) \
		.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_property(_sprite, "scale", _rest_scale * Vector2(1.12, 0.88), 0.07) \
		.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)

	_motion_tween.chain()
	_motion_tween.set_parallel(true)
	_motion_tween.tween_property(_sprite, "position:x", _rest_pos.x, 0.28) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_property(_sprite, "scale", _rest_scale, 0.28) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_motion_tween.chain().tween_callback(start_idle)


func flash(strength: float = 1.0, attack: float = 0.06, decay: float = 0.22) -> void:
	if _mat == null:
		return
	_kill(_shader_tween)
	_shader_tween = _sprite.create_tween()
	_shader_tween.tween_method(_set_flash, 0.0, strength, attack)
	_shader_tween.tween_method(_set_flash, strength, 0.0, decay)


func _set_flash(v: float) -> void:
	_set_param("flash_amount", v)


# ── Morale ───────────────────────────────────────────
# High-frequency, low-amplitude shudder for threshold crossings. Reads as
# "rattled" without needing a distinct drawn pose.
func stagger(intensity: float = 1.0) -> void:
	if _dying:
		return
	stop_idle()
	_kill(_motion_tween)
	_motion_tween = _sprite.create_tween()
	var amp := STAGGER_SHAKE * intensity
	for i in 6:
		var offset := amp if i % 2 == 0 else -amp
		_motion_tween.tween_property(_sprite, "position:x", _rest_pos.x + offset, 0.04)
		amp = max(amp * 0.72, 0.5)
	_motion_tween.tween_property(_sprite, "position:x", _rest_pos.x, 0.06)
	_motion_tween.finished.connect(start_idle, CONNECT_ONE_SHOT)


# Progressive desaturation as morale drains — the enemy visibly loses colour
# on its way to breaking. `pct` is remaining morale, 1.0 → 0.0.
func set_morale_pct(pct: float) -> void:
	_set_param("desaturate", clampf(1.0 - pct, 0.0, 0.85))


# ── Death ────────────────────────────────────────────
# Topple, fall, and dissolve. Caller should await this before freeing the node.
func play_death() -> void:
	if _dying:
		return
	_dying = true
	stop_idle()
	_kill(_motion_tween)
	_kill(_shader_tween)

	# One white frame of impact before the collapse starts.
	_set_param("flash_amount", 1.0)

	var tw := _sprite.create_tween()
	tw.tween_method(_set_flash, 1.0, 0.0, 0.12)

	tw.set_parallel(true)
	tw.tween_property(_sprite, "rotation", _rest_rot + deg_to_rad(72.0), DEATH_DURATION) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(_sprite, "position:y", _rest_pos.y + 26.0, DEATH_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(_set_dissolve, 0.0, 1.0, DEATH_DURATION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	await tw.finished


func _set_dissolve(v: float) -> void:
	_set_param("dissolve_amount", v)


# ── Internal ─────────────────────────────────────────
func _kill(tw: Tween) -> void:
	if tw != null and tw.is_valid():
		tw.kill()
