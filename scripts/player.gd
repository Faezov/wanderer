extends CharacterBody3D

const IDLE := &"idle"
const IDLE_LIBRARY := preload("res://assets/characters/ranger_idle_optimized.glb")
const WALK := &"Armature|Armature|Armature_001|mixamo_com|Layer0_IN_PLACE_remap"
const RUN_LIBRARY := preload("res://assets/characters/ranger_running_optimized.glb")
const WALK_SPEED := 1.6
const RUN_SPEED := 5.5
const WALK_LIMIT := Vector2(49.5, 9.5)
const MOUSE_SENSITIVITY := 0.0025
const WALK_STEP_DB := -6.0
const RUN_STEP_DB := -3.0

var run_clip: StringName = WALK
var moving_on_ground := false

@onready var ranger: Node3D = $Ranger
@onready var animation: AnimationPlayer = $Ranger/AnimationPlayer
@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var footsteps: AudioStreamPlayer3D = $Footsteps


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	spring_arm.add_excluded_object(get_rid())
	# Contact tracks target this player, so keep them off the shared imported clips.
	var walk_library := animation.get_animation_library(&"").duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as AnimationLibrary
	animation.remove_animation_library(&"")
	var idle := IDLE_LIBRARY.get_animation(IDLE_LIBRARY.get_animation_list()[0])
	idle.loop_mode = Animation.LOOP_LINEAR
	walk_library.add_animation(IDLE, idle)
	animation.add_animation_library(&"", walk_library)
	_set_up_footfalls(WALK, 7, 23)
	var clips := RUN_LIBRARY.get_animation_list()
	if clips.size() == 1:
		run_clip = StringName("run/" + clips[0])
		animation.add_animation_library(&"run", RUN_LIBRARY.duplicate_deep(Resource.DEEP_DUPLICATE_ALL))
		_set_up_footfalls(run_clip, 5, 16)
	else:
		push_error("Expected exactly one run animation in %s, found %d." % [RUN_LIBRARY.resource_path, clips.size()])
	animation.play(IDLE)


func _set_up_footfalls(clip: StringName, left_frame: int, right_frame: int) -> void:
	var gait := animation.get_animation(clip)
	gait.loop_mode = Animation.LOOP_LINEAR
	var track := gait.add_track(Animation.TYPE_METHOD)
	gait.track_set_path(track, ^"..") # The animation root is Ranger, a child of Player.
	for frame: int in [left_frame, right_frame]:
		gait.track_insert_key(track, frame * gait.step, {"method": &"_play_footstep", "args": [clip]})


func _play_footstep(clip: StringName) -> void:
	if not moving_on_ground or animation.current_animation != clip:
		return
	footsteps.volume_db = WALK_STEP_DB if clip == WALK else RUN_STEP_DB
	footsteps.play()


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
	# Ignore tiny collision corrections when pushing against a wall or the map edge.
	var forward_travel := (position - previous).dot(direction)
	moving_on_ground = is_on_floor() and forward_travel > 0.01 * delta

	var clip := IDLE
	if not input.is_zero_approx() and not position.is_equal_approx(previous):
		ranger.rotation.y = atan2(direction.x, direction.z)
		clip = run_clip if running else WALK
	if animation.current_animation != clip:
		animation.play(clip, 0.15)
