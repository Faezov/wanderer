extends CharacterBody3D

const WALK := &"Armature|Armature|Armature_001|mixamo_com|Layer0_IN_PLACE_remap"
const RUN_LIBRARY := preload("res://assets/characters/ranger_running_optimized.glb")
const WALK_SPEED := 1.6
const RUN_SPEED := 5.5
const REST_TIME := 2.0 / 30.0
const WALK_LIMIT := Vector2(49.5, 9.5)
const MOUSE_SENSITIVITY := 0.0025

var run_clip: StringName = WALK

@onready var ranger: Node3D = $Ranger
@onready var animation: AnimationPlayer = $Ranger/AnimationPlayer
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	spring_arm.add_excluded_object(get_rid())
	var clips := RUN_LIBRARY.get_animation_list()
	if clips.size() == 1:
		run_clip = StringName("run/" + clips[0])
		animation.add_animation_library(&"run", RUN_LIBRARY)
		animation.get_animation(run_clip).loop_mode = Animation.LOOP_LINEAR
	else:
		push_error("Expected exactly one run animation in %s, found %d." % [RUN_LIBRARY.resource_path, clips.size()])
	animation.get_animation(WALK).loop_mode = Animation.LOOP_LINEAR
	rest()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotate_y(-event.screen_relative.x * MOUSE_SENSITIVITY)
		var pitch: float = spring_arm.rotation.x - event.screen_relative.y * MOUSE_SENSITIVITY
		spring_arm.rotation.x = clampf(pitch, deg_to_rad(-65), deg_to_rad(15))


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := camera_pivot.basis * Vector3(input.x, 0, input.y)
	var running := Input.is_action_pressed("run")
	var speed := RUN_SPEED if running else WALK_SPEED
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y += get_gravity().y * delta

	var previous := position
	move_and_slide()
	position.x = clampf(position.x, -WALK_LIMIT.x, WALK_LIMIT.x)
	position.z = clampf(position.z, -WALK_LIMIT.y, WALK_LIMIT.y)

	if not input.is_zero_approx() and not position.is_equal_approx(previous):
		ranger.rotation.y = atan2(direction.x, direction.z)
		var clip := run_clip if running else WALK
		if animation.current_animation != clip:
			animation.play(clip, 0.15)
	elif animation.is_playing():
		rest()


func rest() -> void:
	animation.stop()
	animation.play(WALK)
	animation.seek(REST_TIME, true)
	animation.pause()
