extends Node3D

var selected_car := 0
var cars := [
    {"name":"پژو پارس", "color":Color(0.78,0.80,0.82), "speed":27.0},
    {"name":"پژو ۲۰۶", "color":Color(0.12,0.28,0.72), "speed":30.0},
    {"name":"سمند", "color":Color(0.12,0.12,0.14), "speed":26.0}
]
var menu_layer: CanvasLayer
var drive_layer: CanvasLayer
var car_root: Node3D
var camera: Camera3D
var speed := 0.0
var steering := 0.0
var gas := false
var brake := false
var road_progress := 0.0
var driving := false
var road_points: Array[Vector3] = []

func _ready():
    build_menu()

func clear_world():
    for child in get_children():
        child.queue_free()

func build_menu():
    driving = false
    clear_world()
    menu_layer = CanvasLayer.new()
    add_child(menu_layer)
    var bg = ColorRect.new()
    bg.color = Color(0.035,0.055,0.075,1)
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(bg)
    var title = Label.new()
    title.text = "KURDISTAN DRIVE"
    title.add_theme_font_size_override("font_size", 42)
    title.add_theme_color_override("font_color", Color(0.92,0.82,0.58))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.position = Vector2(0,55)
    title.size = Vector2(1280,65)
    menu_layer.add_child(title)
    var subtitle = Label.new()
    subtitle.text = "سفر جاده‌ای در قلب کردستان"
    subtitle.add_theme_font_size_override("font_size", 25)
    subtitle.add_theme_color_override("font_color", Color(0.88,0.91,0.92))
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.position = Vector2(0,125)
    subtitle.size = Vector2(1280,45)
    menu_layer.add_child(subtitle)
    var info = Label.new()
    info.text = "خودروی خود را برای شروع سفر انتخاب کنید"
    info.add_theme_font_size_override("font_size", 21)
    info.add_theme_color_override("font_color", Color(0.75,0.8,0.82))
    info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info.position = Vector2(0,225)
    info.size = Vector2(1280,40)
    menu_layer.add_child(info)
    var names = ["پژو پارس","پژو ۲۰۶","سمند"]
    for i in range(3):
        var b = Button.new()
        b.text = names[i] + ("\n✓ انتخاب شده" if i == selected_car else "\nانتخاب خودرو")
        b.position = Vector2(220+i*285,330)
        b.size = Vector2(245,125)
        b.add_theme_font_size_override("font_size",22)
        b.modulate = cars[i].color
        b.pressed.connect(func(): selected_car=i; build_menu())
        menu_layer.add_child(b)
    var start = Button.new()
    start.text = "شروع سفر  ←"
    start.position = Vector2(465,535)
    start.size = Vector2(350,78)
    start.add_theme_font_size_override("font_size",28)
    start.add_theme_color_override("font_color",Color(0.04,0.07,0.07))
    start.add_theme_stylebox_override("normal", make_style(Color(0.88,0.72,0.42)))
    start.pressed.connect(start_drive)
    menu_layer.add_child(start)
    var footer = Label.new()
    footer.text = "نسخه آزمایشی ۰.۱  |  مسیر نمایشی: جاده کوهستانی اورامانات"
    footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    footer.position = Vector2(0,665)
    footer.size = Vector2(1280,30)
    footer.add_theme_color_override("font_color",Color(0.55,0.62,0.66))
    menu_layer.add_child(footer)

func make_style(c: Color) -> StyleBoxFlat:
    var s=StyleBoxFlat.new()
    s.bg_color=c
    s.corner_radius_top_left=14
    s.corner_radius_top_right=14
    s.corner_radius_bottom_left=14
    s.corner_radius_bottom_right=14
    return s

func start_drive():
    menu_layer.queue_free()
    driving=true
    build_environment()
    build_car()
    build_hud()

func mat(color: Color, rough:=0.85) -> StandardMaterial3D:
    var m=StandardMaterial3D.new()
    m.albedo_color=color
    m.roughness=rough
    return m

func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
    var mesh=BoxMesh.new()
    mesh.size=size
    var node=MeshInstance3D.new()
    node.mesh=mesh
    node.position=pos
    node.material_override=mat(color)
    parent.add_child(node)
    return node

func build_environment():
    var world=WorldEnvironment.new()
    var env=Environment.new()
    env.background_mode=Environment.BG_SKY
    var sky=Sky.new()
    var sky_mat=ProceduralSkyMaterial.new()
    sky_mat.sky_top_color=Color(0.12,0.30,0.48)
    sky_mat.sky_horizon_color=Color(0.72,0.78,0.78)
    sky_mat.ground_bottom_color=Color(0.12,0.16,0.13)
    sky_mat.ground_horizon_color=Color(0.48,0.51,0.43)
    sky.sky_material=sky_mat
    env.sky=sky
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color(0.72,0.78,0.82)
    env.ambient_light_energy=0.65
    world.environment=env
    add_child(world)
    var sun=DirectionalLight3D.new()
    sun.rotation_degrees=Vector3(-42,-28,0)
    sun.light_energy=1.25
    add_child(sun)
    var ground=box(self,Vector3(260,1,700),Vector3(0,-1.2,-280),Color(0.27,0.34,0.22))
    create_road()
    create_mountains()
    create_village()
    create_people()

func center_at(z: float) -> float:
    return sin(z*0.012)*15.0 + sin(z*0.027)*4.0

func create_road():
    var roadmat=mat(Color(0.105,0.115,0.12),0.98)
    var shoulder=mat(Color(0.42,0.40,0.34))
    var n=180
    for i in range(n):
        var z=-i*4.0
        var x=center_at(z)
        var seg=box(self,Vector3(8.5,0.18,4.2),Vector3(x,-0.55,z),Color(0.12,0.13,0.14))
        # dashed center line
        if i%5<3:
            box(self,Vector3(0.16,0.035,1.8),Vector3(x,-0.445,z),Color(0.93,0.89,0.72))
        box(self,Vector3(0.12,0.04,4.1),Vector3(x-4.05,-0.44,z),Color(0.88,0.86,0.77))
        box(self,Vector3(0.12,0.04,4.1),Vector3(x+4.05,-0.44,z),Color(0.88,0.86,0.77))
    # roadside barrier posts on cliff side
    for i in range(0,n,3):
        var z=-i*4.0
        var x=center_at(z)+5.2
        box(self,Vector3(0.18,0.85,0.18),Vector3(x,-0.05,z),Color(0.72,0.72,0.67))
        box(self,Vector3(0.18,0.12,0.18),Vector3(x,0.42,z),Color(0.85,0.18,0.12))

func create_mountains():
    for side in [-1,1]:
        for i in range(34):
            var z=-i*21.0-10
            var x=center_at(z)+side*(19.0+float(i%4)*3.0)
            var h=24.0+float((i*7)%23)
            var mesh=PrismMesh.new()
            mesh.size=Vector3(27,h,32)
            var node=MeshInstance3D.new()
            node.mesh=mesh
            node.position=Vector3(x,h*0.42,z)
            node.rotation_degrees=Vector3(0,float(i*19%35),0)
            node.material_override=mat(Color(0.34+float(i%3)*0.035,0.36+float(i%4)*0.02,0.32))
            add_child(node)
            # rock faces
            if i%3==0:
                box(self,Vector3(7,11,8),Vector3(x-side*7,4,z-5),Color(0.39,0.38,0.34))

func create_village():
    # A stepped stone village on the mountainside, inspired by Hawraman and Palangan.
    for row in range(5):
        for col in range(9):
            var z=-155-row*8.0
            var x=center_at(z)-22+col*4.3+(row%2)*1.8
            var h=3.0+float((col+row)%3)*0.5
            var house=box(self,Vector3(4.0,h,5.0),Vector3(x,h*0.5-0.1,z),Color(0.48,0.43,0.34))
            box(self,Vector3(4.2,0.28,5.2),Vector3(x,h+0.02,z),Color(0.36,0.34,0.29))
            box(self,Vector3(0.8,1.35,0.08),Vector3(x,h*0.45,z-2.56),Color(0.17,0.20,0.19))
            box(self,Vector3(0.55,0.7,0.08),Vector3(x-1.1,h*0.62,z-2.56),Color(0.18,0.28,0.34))

func create_people():
    for i in range(12):
        var z=-65.0-float(i)*13.0
        var x=center_at(z)-9.0-float(i%3)*1.2
        var person=Node3D.new()
        person.position=Vector3(x,0,z)
        add_child(person)
        var robe=box(person,Vector3(0.65,1.35,0.38),Vector3(0,0.75,0),[Color(0.24,0.34,0.28),Color(0.45,0.24,0.18),Color(0.22,0.25,0.42)][i%3])
        var head=SphereMesh.new()
        head.radius=0.22
        head.height=0.44
        var h=MeshInstance3D.new()
        h.mesh=head
        h.position=Vector3(0,1.62,0)
        h.material_override=mat(Color(0.63,0.45,0.32))
        person.add_child(h)
        # traditional sash / vest detail
        box(person,Vector3(0.68,0.16,0.41),Vector3(0,0.83,0),Color(0.72,0.58,0.30))

func build_car():
    car_root=Node3D.new()
    car_root.position=Vector3(center_at(0),0.1,2)
    add_child(car_root)
    var c=cars[selected_car].color
    box(car_root,Vector3(2.0,0.55,4.2),Vector3(0,0.85,0),c)
    box(car_root,Vector3(1.65,0.72,2.0),Vector3(0,1.45,-0.25),c)
    box(car_root,Vector3(1.48,0.48,0.08),Vector3(0,1.48,-1.27),Color(0.10,0.18,0.22))
    box(car_root,Vector3(1.48,0.42,0.08),Vector3(0,1.45,0.78),Color(0.10,0.17,0.20))
    for x in [-1.02,1.02]:
        for z in [-1.35,1.35]:
            var wheel=MeshInstance3D.new()
            var cyl=CylinderMesh.new()
            cyl.top_radius=0.38
            cyl.bottom_radius=0.38
            cyl.height=0.22
            wheel.mesh=cyl
            wheel.rotation_degrees.z=90
            wheel.position=Vector3(x,0.48,z)
            wheel.material_override=mat(Color(0.035,0.04,0.045))
            car_root.add_child(wheel)
    # Iranian-style plate panel (number is a visual placeholder)
    box(car_root,Vector3(0.72,0.20,0.035),Vector3(0,0.72,-2.13),Color(0.92,0.92,0.86))
    var plate=Label3D.new()
    plate.text="ایران  |  ۱۲"
    plate.font_size=28
    plate.position=Vector3(0,0.74,-2.17)
    plate.pixel_size=0.004
    plate.modulate=Color(0.05,0.08,0.12)
    car_root.add_child(plate)
    camera=Camera3D.new()
    camera.position=Vector3(0,5.2,10.5)
    camera.rotation_degrees=Vector3(-18,0,0)
    car_root.add_child(camera)
    camera.current=true

func build_hud():
    drive_layer=CanvasLayer.new()
    add_child(drive_layer)
    var speed_label=Label.new()
    speed_label.name="Speed"
    speed_label.text="۰ km/h"
    speed_label.position=Vector2(35,25)
    speed_label.add_theme_font_size_override("font_size",30)
    speed_label.add_theme_color_override("font_color",Color.WHITE)
    drive_layer.add_child(speed_label)
    var road_label=Label.new()
    road_label.text="مسیر آزمایشی اورامانات  •  نسخه ۰.۱"
    road_label.position=Vector2(390,25)
    road_label.size=Vector2(500,45)
    road_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    road_label.add_theme_font_size_override("font_size",22)
    road_label.add_theme_color_override("font_color",Color.WHITE)
    drive_layer.add_child(road_label)
    add_control_button("◀",Vector2(35,560),Vector2(105,105),"left")
    add_control_button("▶",Vector2(155,560),Vector2(105,105),"right")
    add_control_button("ترمز",Vector2(930,565),Vector2(125,95),"brake")
    add_control_button("گاز",Vector2(1070,525),Vector2(155,135),"gas")
    var back=Button.new()
    back.text="منو"
    back.position=Vector2(1120,25)
    back.size=Vector2(115,55)
    back.pressed.connect(build_menu)
    drive_layer.add_child(back)

func add_control_button(caption: String, pos: Vector2, sz: Vector2, action: String):
    var b=Button.new()
    b.text=caption
    b.position=pos
    b.size=sz
    b.add_theme_font_size_override("font_size",24)
    drive_layer.add_child(b)
    b.button_down.connect(func(): set_control(action,true))
    b.button_up.connect(func(): set_control(action,false))

func set_control(action: String, value: bool):
    match action:
        "gas": gas=value
        "brake": brake=value
        "left": steering=-1.0 if value else 0.0
        "right": steering=1.0 if value else 0.0

func _process(delta):
    if not driving or not is_instance_valid(car_root):
        return
    var max_speed=float(cars[selected_car].speed)
    if gas:
        speed=min(max_speed,speed+12.0*delta)
    elif brake:
        speed=max(0.0,speed-24.0*delta)
    else:
        speed=max(0.0,speed-3.5*delta)
    road_progress-=speed*delta
    car_root.position.z=2.0+road_progress
    var target_x=center_at(road_progress)+steering*3.2
    car_root.position.x=lerp(car_root.position.x,target_x,delta*2.5)
    car_root.rotation.z=lerp(car_root.rotation.z,-steering*0.10,delta*3.0)
    if drive_layer and drive_layer.has_node("Speed"):
        drive_layer.get_node("Speed").text=str(int(speed*3.6))+" km/h"
