extends RefCounted
class_name OverdriveProceduralStreetProps
## Small procedurally assembled street props; no external model assets required.

const INTERACTABLE_SCRIPT := preload("res://scripts/interactable.gd")

static func spawn(parent: Node3D, rng: RandomNumberGenerator, chunk_size: float) -> void:
	for i in range(2):
		var bench := _build_bench()
		bench.position = Vector3(rng.randf_range(24.0,chunk_size-24.0),0.0,rng.randf_range(24.0,chunk_size-24.0))
		parent.add_child(bench)
	var lamp := _build_lamp()
	lamp.position = Vector3(rng.randf_range(20.0,chunk_size-20.0),0.0,rng.randf_range(20.0,chunk_size-20.0))
	parent.add_child(lamp)
	var hydrant := _build_hydrant()
	hydrant.position = Vector3(rng.randf_range(20.0,chunk_size-20.0),0.0,rng.randf_range(20.0,chunk_size-20.0))
	parent.add_child(hydrant)
	var trash := _build_trash_bin()
	trash.position = Vector3(rng.randf_range(20.0,chunk_size-20.0),0.0,rng.randf_range(20.0,chunk_size-20.0))
	parent.add_child(trash)
	var vending := _build_vending_machine()
	vending.position = Vector3(rng.randf_range(20.0,chunk_size-20.0),0.0,rng.randf_range(20.0,chunk_size-20.0))
	parent.add_child(vending)
	var traffic_signal := _build_traffic_signal()
	traffic_signal.position = Vector3(rng.randf_range(28.0, chunk_size - 28.0), 0.0, rng.randf_range(28.0, chunk_size - 28.0))
	parent.add_child(traffic_signal)
	var parking_meter := _build_parking_meter()
	parking_meter.position = Vector3(rng.randf_range(24.0, chunk_size - 24.0), 0.0, rng.randf_range(24.0, chunk_size - 24.0))
	parent.add_child(parking_meter)
	var mailbox := _build_mailbox()
	mailbox.position = Vector3(rng.randf_range(24.0, chunk_size - 24.0), 0.0, rng.randf_range(24.0, chunk_size - 24.0))
	parent.add_child(mailbox)
	var bus_stop := _build_bus_stop()
	bus_stop.position = Vector3(rng.randf_range(36.0, chunk_size - 36.0), 0.0, rng.randf_range(36.0, chunk_size - 36.0))
	parent.add_child(bus_stop)
	var bollards := _build_bollards()
	bollards.position = Vector3(rng.randf_range(28.0, chunk_size - 28.0), 0.0, rng.randf_range(28.0, chunk_size - 28.0))
	parent.add_child(bollards)

static func _material(color: Color, roughness: float = 0.78, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=roughness
	m.metallic=metallic
	return m

static func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_node:=MeshInstance3D.new()
	mesh_node.name=name
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh_node.mesh=mesh
	mesh_node.position=pos
	mesh_node.material_override=mat
	parent.add_child(mesh_node)
	return mesh_node

static func _build_bench() -> Node3D:
	var root:=Node3D.new()
	root.name="StreetBench"
	var wood:=_material(Color("#805c3d"))
	var metal:=_material(Color("#3b444b"),0.55,0.6)
	_box(root,"Seat",Vector3(0,0.48,0),Vector3(1.75,0.12,0.48),wood)
	_box(root,"Backrest",Vector3(0,0.92,0.23),Vector3(1.75,0.56,0.12),wood)
	for x in [-0.66,0.66]:
		_box(root,"Leg",Vector3(x,0.25,0),Vector3(0.12,0.5,0.44),metal)
		_box(root,"BackSupport",Vector3(x,0.78,0.18),Vector3(0.10,0.9,0.10),metal)
	var seat_trigger:=Area3D.new()
	seat_trigger.name="BenchSeatInteraction"
	seat_trigger.set_script(INTERACTABLE_SCRIPT)
	seat_trigger.set("interaction_type","seat")
	seat_trigger.set("seat_height",0.52)
	var shape_node:=CollisionShape3D.new()
	var shape:=SphereShape3D.new()
	shape.radius=1.5
	shape_node.shape=shape
	seat_trigger.add_child(shape_node)
	root.add_child(seat_trigger)
	return root

static func _build_lamp() -> Node3D:
	var root:=Node3D.new()
	root.name="StreetLamp"
	var dark:=_material(Color("#343b42"),0.45,0.55)
	var glow:=_material(Color("#f2dfad"),0.25)
	glow.emission_enabled=true
	glow.emission=Color("#e6c77a")
	glow.emission_energy_multiplier=0.4
	var pole:=MeshInstance3D.new()
	var pole_mesh:=CylinderMesh.new()
	pole_mesh.top_radius=0.07
	pole_mesh.bottom_radius=0.12
	pole_mesh.height=5.5
	pole.mesh=pole_mesh
	pole.position.y=2.75
	pole.material_override=dark
	root.add_child(pole)
	_box(root,"LampArm",Vector3(0.55,5.25,0),Vector3(1.15,0.12,0.12),dark)
	_box(root,"LampHead",Vector3(1.05,5.15,0),Vector3(0.46,0.20,0.32),glow)
	return root

static func _build_hydrant() -> Node3D:
	var root:=Node3D.new()
	root.name="FireHydrant"
	var red:=_material(Color("#bf3d32"),0.4,0.15)
	var base:=MeshInstance3D.new()
	var cylinder:=CylinderMesh.new()
	cylinder.top_radius=0.19
	cylinder.bottom_radius=0.23
	cylinder.height=0.55
	base.mesh=cylinder
	base.position.y=0.30
	base.material_override=red
	root.add_child(base)
	_box(root,"Cap",Vector3(0,0.62,0),Vector3(0.32,0.12,0.32),red)
	for side in [-1.0,1.0]:
		var nozzle:=MeshInstance3D.new()
		var n:=CylinderMesh.new()
		n.top_radius=0.10
		n.bottom_radius=0.10
		n.height=0.22
		nozzle.mesh=n
		nozzle.rotation.z=deg_to_rad(90)
		nozzle.position=Vector3(side*0.22,0.34,0)
		nozzle.material_override=red
		root.add_child(nozzle)
	return root

static func _build_trash_bin() -> Node3D:
	var root:=Node3D.new()
	root.name="CityTrashCan"
	var steel:=_material(Color("#59646a"),0.65,0.45)
	_box(root,"BinBody",Vector3(0,0.48,0),Vector3(0.62,0.86,0.62),steel)
	_box(root,"Lid",Vector3(0,0.94,0),Vector3(0.72,0.12,0.72),steel)
	_box(root,"Opening",Vector3(0,0.74,-0.32),Vector3(0.35,0.18,0.04),_material(Color("#22282b")))
	return root

static func _build_vending_machine() -> Node3D:
	var root:=Node3D.new()
	root.name="InteractiveVendingMachine"
	var shell:=_material(Color("#344f60"),0.5,0.2)
	var screen_mat:=_material(Color("#55a5cf"),0.22,0.1)
	screen_mat.emission_enabled=true
	screen_mat.emission=Color("#276c99")
	screen_mat.emission_energy_multiplier=0.3
	_box(root,"Cabinet",Vector3(0,1.0,0),Vector3(0.85,2.0,0.58),shell)
	_box(root,"VisualScreen",Vector3(0.14,1.25,-0.31),Vector3(0.38,0.72,0.05),screen_mat)
	_box(root,"DispenseSlot",Vector3(0.10,0.38,-0.31),Vector3(0.55,0.18,0.05),_material(Color("#151b20")))
	var interact:=Area3D.new()
	interact.name="MachineUse"
	interact.set_script(INTERACTABLE_SCRIPT)
	interact.set("interaction_type","computer")
	interact.set("prompt","Use vending machine")
	var collision:=CollisionShape3D.new()
	var shape:=SphereShape3D.new()
	shape.radius=1.8
	collision.shape=shape
	interact.add_child(collision)
	var visual:=Node3D.new()
	visual.name="Visual"
	var screen:=MeshInstance3D.new()
	screen.name="Screen"
	var plane:=BoxMesh.new()
	plane.size=Vector3(0.38,0.72,0.04)
	screen.mesh=plane
	screen.position=Vector3(0.14,1.25,-0.31)
	screen.material_override=screen_mat
	visual.add_child(screen)
	interact.add_child(visual)
	root.add_child(interact)
	return root

static func _build_traffic_signal() -> Node3D:
	var root := Node3D.new()
	root.name = "ThreeAspectTrafficSignal"
	var pole_mat := _material(Color("#343a40"), 0.48, 0.55)
	var housing := _material(Color("#202629"), 0.38, 0.25)
	var pole := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.075
	cylinder.bottom_radius = 0.10
	cylinder.height = 4.8
	pole.mesh = cylinder
	pole.position.y = 2.4
	pole.material_override = pole_mat
	root.add_child(pole)
	_box(root, "SignalHousing", Vector3(0.0, 4.1, 0.0), Vector3(0.42, 1.18, 0.34), housing)
	for i in range(3):
		var lens_mat := _material([Color("#b52d25"), Color("#d6a52f"), Color("#2c9b57")][i], 0.25)
		lens_mat.emission_enabled = true
		lens_mat.emission = lens_mat.albedo_color
		lens_mat.emission_energy_multiplier = 0.65
		var lens := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.12
		sphere.height = 0.24
		lens.mesh = sphere
		lens.position = Vector3(0.0, 4.48 - float(i) * 0.37, -0.19)
		lens.material_override = lens_mat
		root.add_child(lens)
	return root

static func _build_parking_meter() -> Node3D:
	var root := Node3D.new()
	root.name = "ParkingMeter"
	var steel := _material(Color("#78838a"), 0.42, 0.72)
	var display := _material(Color("#8fc5d5"), 0.3, 0.1)
	_box(root, "MeterPost", Vector3(0, 0.72, 0), Vector3(0.07, 1.42, 0.07), steel)
	_box(root, "MeterHead", Vector3(0, 1.48, 0), Vector3(0.34, 0.42, 0.22), steel)
	_box(root, "DigitalDisplay", Vector3(0, 1.53, -0.116), Vector3(0.22, 0.12, 0.018), display)
	_box(root, "CoinSlot", Vector3(0, 1.38, -0.116), Vector3(0.10, 0.025, 0.018), _material(Color("#171c20")))
	return root

static func _build_mailbox() -> Node3D:
	var root := Node3D.new()
	root.name = "StreetMailbox"
	var blue := _material(Color("#245b91"), 0.48, 0.18)
	var dark := _material(Color("#182c40"), 0.5, 0.2)
	var body := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.38
	cylinder.bottom_radius = 0.40
	cylinder.height = 1.18
	body.mesh = cylinder
	body.position.y = 0.72
	body.material_override = blue
	root.add_child(body)
	var cap := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.38
	dome.height = 0.28
	cap.mesh = dome
	cap.position.y = 1.32
	cap.material_override = blue
	root.add_child(cap)
	_box(root, "MailSlot", Vector3(0, 1.02, -0.385), Vector3(0.24, 0.07, 0.025), dark)
	_box(root, "CollectionLabel", Vector3(0, 0.80, -0.405), Vector3(0.24, 0.16, 0.025), _material(Color("#e6e3d5")))
	return root

static func _build_bus_stop() -> Node3D:
	var root := Node3D.new()
	root.name = "BusShelter"
	var frame := _material(Color("#46545d"), 0.42, 0.62)
	var glass := _material(Color("#9bbbc3", 0.32), 0.18, 0.12)
	var roof := _material(Color("#303a42"), 0.55, 0.25)
	for x in [-1.45, 1.45]:
		_box(root, "ShelterPost", Vector3(x, 1.25, 0), Vector3(0.10, 2.5, 0.10), frame)
		_box(root, "GlassPanel", Vector3(x * 0.5, 1.3, 0.0), Vector3(0.035, 1.9, 1.55), glass)
	_box(root, "ShelterRoof", Vector3(0, 2.55, 0), Vector3(3.05, 0.14, 1.72), roof)
	_box(root, "BenchSeat", Vector3(0, 0.55, 0.45), Vector3(2.1, 0.10, 0.42), frame)
	_box(root, "RouteSign", Vector3(0, 2.10, -0.82), Vector3(0.65, 0.50, 0.06), _material(Color("#d8e2e5")))
	return root

static func _build_bollards() -> Node3D:
	var root := Node3D.new()
	root.name = "SidewalkBollards"
	var steel := _material(Color("#5c6870"), 0.4, 0.75)
	var yellow := _material(Color("#d4a72f"), 0.48, 0.25)
	for i in range(5):
		var x := (float(i) - 2.0) * 0.62
		var post := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.11
		cylinder.bottom_radius = 0.14
		cylinder.height = 0.82
		post.mesh = cylinder
		post.position = Vector3(x, 0.41, 0)
		post.material_override = steel
		root.add_child(post)
		_box(root, "ReflectiveBand", Vector3(x, 0.66, 0), Vector3(0.22, 0.08, 0.22), yellow)
	return root
