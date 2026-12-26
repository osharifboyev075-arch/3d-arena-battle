extends Node3D

# 3D Arena Battle — fictional, non-realistic energy-orb arena prototype.
const PORT := 2456
const SPEED := 6.0
const ORB_SPEED := 18.0

var player: CharacterBody3D
var camera: Camera3D
var hud: CanvasLayer
var status_label: Label
var address_input: LineEdit
var remotes: Dictionary = {}
var orbs: Array[Dictionary] = []
var targets: Array[Node3D] = []
var move_vector := Vector2.ZERO
var look_yaw := 0.0
var look_pitch := -0.18
var fire_cooldown := 0.0

func _ready() -> void:
    _build_world()
    _build_player()
    _build_targets()
    _build_hud()
    multiplayer.peer_connected.connect(_on_peer_connected)
    multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    _set_status("Offline practice ready • Host or join the same Wi-Fi")

func _build_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.55, 0.65, 0.82)
    environment.ambient_light_energy = 0.8
    env.environment = environment
    add_child(env)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, -25, 0)
    sun.light_energy = 1.3
    add_child(sun)

    var floor := MeshInstance3D.new()
    var floor_mesh := BoxMesh.new()
    floor_mesh.size = Vector3(34, 1, 34)
    floor.mesh = floor_mesh
    floor.position.y = -0.5
    floor.material_override = _mat(Color(0.12, 0.17, 0.24))
    add_child(floor)

    var floor_body := StaticBody3D.new()
    var floor_shape := CollisionShape3D.new()
    var box_shape := BoxShape3D.new()
    box_shape.size = floor_mesh.size
    floor_shape.shape = box_shape
    floor_body.add_child(floor_shape)
    floor_body.position = floor.position
    add_child(floor_body)

    for i in range(4):
        var wall := MeshInstance3D.new()
        var wall_mesh := BoxMesh.new()
        wall_mesh.size = Vector3(34, 3, 0.5) if i < 2 else Vector3(0.5, 3, 34)
        wall.mesh = wall_mesh
        wall.position = [Vector3(0, 1, -17), Vector3(0, 1, 17), Vector3(-17, 1, 0), Vector3(17, 1, 0)][i]
        wall.material_override = _mat(Color(0.08, 0.3, 0.42))
        add_child(wall)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "LocalPlayer"
    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.48
    capsule.height = 1.8
    body.mesh = capsule
    body.position.y = 0.9
    body.material_override = _mat(Color(0.15, 0.75, 1.0))
    player.add_child(body)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.48
    shape.height = 1.8
    collision.shape = shape
    collision.position.y = 0.9
    player.add_child(collision)

    camera = Camera3D.new()
    camera.position = Vector3(0, 3.2, 6.5)
    camera.rotation_degrees.x = -17
    camera.current = true
    player.add_child(camera)
    add_child(player)
    player.position = Vector3(0, 0, 7)

func _build_targets() -> void:
    for i in range(5):
        var target := MeshInstance3D.new()
        var mesh := SphereMesh.new()
        mesh.radius = 0.65
        mesh.height = 1.3
        target.mesh = mesh
        target.position = Vector3(-8 + i * 4, 0.8, -7)
        target.material_override = _mat(Color(1.0, 0.55, 0.18))
        add_child(target)
        targets.append(target)

func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := PanelContainer.new()
    panel.position = Vector2(16, 16)
    panel.custom_minimum_size = Vector2(330, 150)
    hud.add_child(panel)
    var column := VBoxContainer.new()
    panel.add_child(column)

    var title := Label.new()
    title.text = "3D ARENA BATTLE"
    title.add_theme_font_size_override("font_size", 22)
    column.add_child(title)

    status_label = Label.new()
    status_label.text = "Starting..."
    column.add_child(status_label)

    address_input = LineEdit.new()
    address_input.placeholder_text = "Do‘stingiz IP manzili"
    address_input.text = "192.168.1.2"
    column.add_child(address_input)

    var row := HBoxContainer.new()
    column.add_child(row)
    _add_button(row, "HOST", _host_game)
    _add_button(row, "JOIN", _join_game)
    _add_button(row, "LEAVE", _leave_game)

    var controls := HBoxContainer.new()
    controls.position = Vector2(18, 560)
    hud.add_child(controls)
    _add_move_button(controls, "◀", Vector2(-1, 0))
    _add_move_button(controls, "▲", Vector2(0, -1))
    _add_move_button(controls, "▼", Vector2(0, 1))
    _add_move_button(controls, "▶", Vector2(1, 0))
    var fire := Button.new()
    fire.text = "ENERGY"
    fire.custom_minimum_size = Vector2(110, 64)
    fire.pressed.connect(_fire_orb)
    controls.add_child(fire)

    var help := Label.new()
    help.text = "WASD / touch buttons to move • Tap ENERGY to launch a glowing orb"
    help.position = Vector2(18, 690)
    hud.add_child(help)

func _add_move_button(parent: Node, text_value: String, vector: Vector2) -> void:
    var button := Button.new()
    button.text = text_value
    button.custom_minimum_size = Vector2(72, 64)
    button.button_down.connect(func(): move_vector = vector)
    button.button_up.connect(func(): move_vector = Vector2.ZERO)
    parent.add_child(button)

func _add_button(parent: Node, text_value: String, action: Callable) -> void:
    var button := Button.new()
    button.text = text_value
    button.custom_minimum_size = Vector2(82, 52)
    button.pressed.connect(action)
    parent.add_child(button)

func _mat(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.75
    return material

func _host_game() -> void:
    var peer := ENetMultiplayerPeer.new()
    var error := peer.create_server(PORT, 8)
    if error != OK:
        _set_status("Host failed: " + error_string(error))
        return
    multiplayer.multiplayer_peer = peer
    _set_status("Wi-Fi room hosted • Share your phone's local IP")

func _join_game() -> void:
    var address := address_input.text.strip_edges()
    if address.is_empty():
        _set_status("Enter the host phone's local Wi-Fi IP")
        return
    var peer := ENetMultiplayerPeer.new()
    var error := peer.create_client(address, PORT)
    if error != OK:
        _set_status("Join failed: " + error_string(error))
        return
    multiplayer.multiplayer_peer = peer
    _set_status("Connecting to " + address + "...")

func _leave_game() -> void:
    multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
    for peer_id in remotes.keys():
        remotes[peer_id].queue_free()
    remotes.clear()
    _set_status("Offline practice mode")

func _on_peer_connected(peer_id: int) -> void:
    _set_status("Player connected: " + str(peer_id))

func _on_peer_disconnected(peer_id: int) -> void:
    if remotes.has(peer_id):
        remotes[peer_id].queue_free()
        remotes.erase(peer_id)
    _set_status("Player left: " + str(peer_id))

func _set_status(message: String) -> void:
    if is_instance_valid(status_label):
        status_label.text = message

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):
        return
    var direction := Vector3.ZERO
    direction.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
    direction.z = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    direction.x += move_vector.x
    direction.z += move_vector.y
    if direction.length() > 1.0:
        direction = direction.normalized()
    var forward := -player.global_transform.basis.z
    var right := player.global_transform.basis.x
    var velocity_direction := right * direction.x + forward * -direction.z
    player.velocity.x = velocity_direction.x * SPEED
    player.velocity.z = velocity_direction.z * SPEED
    player.velocity.y = 0.0
    player.move_and_slide()
    fire_cooldown = maxf(0.0, fire_cooldown - delta)
    _update_orbs(delta)
    if multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
        _broadcast_state()

func _broadcast_state() -> void:
    rpc("receive_player_state", multiplayer.get_unique_id(), player.global_position, player.rotation.y)

@rpc("any_peer", "call_remote", "unreliable")
func receive_player_state(peer_id: int, position: Vector3, yaw: float) -> void:
    if peer_id == multiplayer.get_unique_id():
        return
    if not remotes.has(peer_id):
        var avatar := MeshInstance3D.new()
        var capsule := CapsuleMesh.new()
        capsule.radius = 0.48
        capsule.height = 1.8
        avatar.mesh = capsule
        avatar.position.y = 0.9
        avatar.material_override = _mat(Color(1.0, 0.35, 0.65))
        add_child(avatar)
        remotes[peer_id] = avatar
    remotes[peer_id].global_position = position
    remotes[peer_id].rotation.y = yaw

func _fire_orb() -> void:
    if fire_cooldown > 0.0:
        return
    fire_cooldown = 0.35
    var orb := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.22
    sphere.height = 0.44
    orb.mesh = sphere
    var glow := StandardMaterial3D.new()
    glow.albedo_color = Color(0.15, 0.85, 1.0)
    glow.emission_enabled = true
    glow.emission = Color(0.1, 0.7, 1.0)
    glow.emission_energy_multiplier = 2.0
    orb.material_override = glow
    orb.global_position = camera.global_position + (-camera.global_transform.basis.z * 1.2)
    add_child(orb)
    orbs.append({"node": orb, "velocity": -camera.global_transform.basis.z * ORB_SPEED, "life": 2.0})

func _update_orbs(delta: float) -> void:
    for i in range(orbs.size() - 1, -1, -1):
        var item: Dictionary = orbs[i]
        var orb: MeshInstance3D = item["node"]
        item["life"] -= delta
        orb.global_position += item["velocity"] * delta
        var remove_orb: bool = item["life"] <= 0.0
        for target in targets:
            if is_instance_valid(target) and orb.global_position.distance_to(target.global_position) < 0.9:
                target.visible = false
                remove_orb = true
        if remove_orb:
            orb.queue_free()
            orbs.remove_at(i)
        else:
            orbs[i] = item
