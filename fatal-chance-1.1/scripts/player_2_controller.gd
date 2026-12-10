extends CharacterBody2D

#characters to load
var anathema = preload("res://scenes/anathema_anims.tscn")
var talisman = preload("res://scenes/talisman_anims.tscn")
var kismet = preload("res://scenes/kismet_anims.tscn")

var kismet_form = false

var animation_player
var special_damage
var special_attack

var anathema_stocks = preload("res://scenes/UI/AnathemaStocks.tscn")
var talisman_stocks = preload("res://scenes/UI/TalismanStocks.tscn")

var kismet_meter = preload("res://scenes/UI/KismetMeter.tscn")

var anathema_reel = preload("res://assets/prototype_reel.png")
var talisman_reel = preload("res://assets/talisman_reel.png")
var kismet_reel = preload("res://assets/MainFightUI/simple_slot.png")

var stocks
@onready var stock_marker = $CanvasLayer/StockMarker
var char_meter
@onready var char_meter_marker = $CanvasLayer/CharacterMeterMarker
var lives_lost = 0

@onready var text_marker = $CanvasLayer/TextMarker
var round_text = preload("res://scenes/UI/RoundText.tscn")

@onready var soul_meter = $CanvasLayer/NewSoulMeter
@onready var health_bar = $CanvasLayer/HealthBar
var slot_machine
var can_use_slot = false
var slots_have_rolled = false
var can_use_form = false

@export var health: int = 100
@export var p_2_current_health: int
@export var knockback_force: int
@export var knockback_dir: Vector2

@onready var p_1_combo_timer = $p_1ComboTimer
var hits_in_a_row = 0
var sticker_manager

var combo_timer := 0.0
var max_combo_delay := 1.0

var text_animation_player

const SPEED = 300.0
const JUMP_VELOCITY = -850.0
const DASH_SPEED = 500.0
var moving: bool = false
var attacking: bool = false
var jumping: bool = false
var crouching: bool = false
var dashing: bool = false
var damaged: bool = false
var dir: int

var can_dash: bool = false
var can_crouch: bool = true
var can_attack1: bool = true
var can_attack2: bool = true
var can_special1: bool = false
var can_special2: bool = false
var can_special3: bool = false

func _ready() -> void:
	insert_player_anims()
	insert_player_stocks()
	#initialize health bar
	health_bar.init_health(100)
	soul_meter.value = 0
	p_2_current_health = health
	
	animation_player = get_tree().get_nodes_in_group("animationplayer")[1]
	animation_player.animation_finished.connect(anim_done)
	print("animationplayer name: " + animation_player.name)
	animation_player.play("idle")
	
	slot_machine = get_tree().get_first_node_in_group("slotmachine")
	print("slotmachine name: " + slot_machine.name)
	
	sticker_manager = get_tree().get_first_node_in_group("stickermanager")
	print("sticker mager name: " + sticker_manager.name)
	
	text_animation_player = get_tree().get_first_node_in_group("textanimator")

func send_knockback(amount: int) -> void:
	#knockback_force = amount
	knockback_force = amount
	if dir == -1:
		knockback_dir = Vector2.LEFT
	if dir == 1:
		knockback_dir = Vector2.RIGHT
	
	var knockback_velocity = knockback_dir.normalized() * knockback_force
	velocity += knockback_velocity
	
func apply_impulse(push_velocity: Vector2) -> void:
	velocity += push_velocity

func send_knockup(amount: int) -> void:
	#if dir == -1:
		#knockup_dir = Vector2.LEFT
	#if dir == 1:
		#knockup_dir = Vector2.RIGHT
	var knockup_velocity = Vector2.UP.normalized() * amount
	velocity += knockup_velocity
	print("knockup velocity: ", + velocity)
	Log.print("knockup velocity:")
	Log.print(str(velocity))

func _physics_process(delta: float) -> void:
	combo_timer -= delta
	#look_at_other_player()
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	if not moving and not attacking and not jumping and is_on_floor():
		if GlobalData.p2_character == "Kismet" and kismet_form == true:
			animation_player.play("idle_whip")
		else:
			animation_player.play("idle")

	if not moving and not attacking and not jumping and can_crouch and Input.is_action_pressed("crouch_p2"):
		crouch()
		crouching = true

	dash()

	if GlobalData.p2_character == "Kismet":
		if char_meter.can_deplete == true and Input.is_action_just_pressed("C_p1") and not jumping and kismet_form == false and can_special1 == false:
			char_meter.meter_active()
			attack_timer(.75)

#attack inputs
	if Input.is_action_just_pressed("A_p2") and not jumping and can_attack1 and not attacking:
		#maybe make an attacking timer for all attacks (recovery time)
		if GlobalData.p2_character == "Kismet" and kismet_form == true:
			attacking = true
			print("A1WHIP")
			animation_player.play("A1_whip")
			attack_timer(0.75)
		else:
			attacking = true
			animation_player.play("A1")
			attack_timer(0.75)

	if Input.is_action_just_pressed("B_p2") and not jumping and can_attack2 and not attacking:
		if GlobalData.p2_character == "Kismet" and kismet_form == true:
			attacking = true
			print("B1WHIP")
			animation_player.play("B1_whip")
			attack_timer(0.75)
		else:
			attacking = true
			animation_player.play("B1")
			attack_timer(.45)

	if can_special1 and Input.is_action_pressed("C_p2") and not attacking:
		animation_player.play("RESET")
		attacking = true
		animation_player.play("S1")

	if can_special2 and Input.is_action_pressed("C_p2") and not attacking:
		animation_player.play("RESET")
		attacking = true
		animation_player.play("S1")

	if can_special3 and Input.is_action_pressed("C_p2") and not attacking:
		animation_player.play("RESET")
		attacking = true
		animation_player.play("S1")

	roll_slots()
	
	if (get_node("player2_LOADEDANIMS/Sprite2D").flip_h == false):
		dir = -1
		#print(dir)
		pass
	if (get_node("player2_LOADEDANIMS/Sprite2D").flip_h == true):
		dir = 1
		#print(dir)
		pass

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var direction := Input.get_axis("left_p2", "right_p2")
	# Handle jump.
	if Input.is_action_just_pressed("jump_p2") and is_on_floor() and not attacking:
		jumping = true
		if direction and jumping:
			print("movement jump")
			var acceleration := SPEED * delta * 6
			var x_impulse = direction * 800
			velocity.x = move_toward(x_impulse, velocity.x, acceleration)
			move_and_slide()
			print(velocity.x)
		velocity.y = JUMP_VELOCITY
		#can_dash = true
		if GlobalData.p2_character == "Kismet" and kismet_form == true:
			animation_player.play("jump_whip")
		else:
			animation_player.play("jump")
	if direction and is_on_floor():
		if dashing:
			velocity.x = direction * DASH_SPEED
		else:
			velocity.x = direction * SPEED
			moving = true
			if damaged and moving:
				print("knockback")
				#play knockback anim
				velocity.x = dir * knockback_force
				print(velocity.x)
				print(knockback_force)
				damaged = false
			if not attacking and not jumping and moving and is_on_floor():
				if GlobalData.p2_character == "Kismet" and kismet_form == true:
					animation_player.play("walk_whip")
				else:
					animation_player.play("walk")
	elif is_on_floor():
		velocity.x = move_toward(velocity.x, 0, SPEED)
		moving = false
		if damaged:
			print("knockback")
			#play knockback anim
			#knockback_dir = direction * -1
			velocity.x = dir * knockback_force
			print(velocity.x)
			print(knockback_force)
			Log.print("P2 Knockback Force:")
			Log.print(str(knockback_force))
			damaged = false

	move_and_slide()

func crouch():
	animation_player.play("crouch")
	print("crouching")
	await get_tree().create_timer(5).timeout
	can_crouch = false
	# Starts the timer
	await get_tree().create_timer(1).timeout
	can_crouch = true
	print("can crouch")

func dash():
	if Input.is_action_just_pressed("left_p2") and jumping and can_dash:
		dashing = true
		can_dash = false
		await get_tree().create_timer(0.3).timeout
		dashing = false
	if Input.is_action_just_pressed("right_p2") and jumping and can_dash:
		dashing = true
		can_dash = false
		await get_tree().create_timer(0.3).timeout
		dashing = false

func attack_timer(cooldown : int):
	can_attack1 = false
	can_attack2 = false
	# Starts the timer
	await get_tree().create_timer(cooldown).timeout
	can_attack1 = true
	can_attack2 = true
	print("can attack1")

func roll_slots():
	var is_combo = false
	
	if Input.is_action_just_pressed("crouch_p2"):
		if combo_timer > 0:
			is_combo = true
			combo_timer = 0.0
		else:
			combo_timer = max_combo_delay
	if Input.is_action_just_pressed("A_p2"):
		if combo_timer > 0:
			is_combo = true
			combo_timer = 0.0
		else:
			combo_timer = max_combo_delay

	if Input.is_action_pressed("select_p2") and can_use_slot == true:
		slots_have_rolled = true
		print(is_combo)
		var s1 = get_tree().get_nodes_in_group("slot1")
		var s2 = get_tree().get_nodes_in_group("slot2")
		var s3 = get_tree().get_nodes_in_group("slot3") 
		if GlobalData.p2_character == "Anathema":
			s1[0].material.set_shader_parameter('tex', anathema_reel)
			s2[0].material.set_shader_parameter('tex', anathema_reel)
			s3[0].material.set_shader_parameter('tex', anathema_reel)
			slot_machine.spin()
			print("Roll Slots")
			special_damage = slot_machine.check_rolls()
			special_attack = slot_machine.check_attack()
			print(special_damage)
			special_attack_assign()
			#$player2_LOADEDANIMS/Sprite2D/FrameData.damage = special_damage
		if GlobalData.p2_character == "Talisman":
			s1[0].material.set_shader_parameter('tex', talisman_reel)
			s2[0].material.set_shader_parameter('tex', talisman_reel)
			s3[0].material.set_shader_parameter('tex', talisman_reel)
			slot_machine.spin()
			print("Roll Slots")
			special_damage = slot_machine.check_rolls()
			special_attack = slot_machine.check_attack()
			print(special_damage)
			special_attack_assign()
			#$player2_LOADEDANIMS/Sprite2D/FrameData.damage = special_damage
		#can_special_attack = true
		if GlobalData.p2_character == "Kismet":
			s1[0].material.set_shader_parameter('tex', kismet_reel)
			s2[0].material.set_shader_parameter('tex', kismet_reel)
			s3[0].material.set_shader_parameter('tex', kismet_reel)
			slot_machine.spin()
			print("Roll Slots")
			#changes the special damage to be whatever combo is rolled from the slots
			special_damage = slot_machine.check_rolls()
			#assigning a number value to each attack to later check if special_attack is that value to then activate the bool to attack
			special_attack = slot_machine.check_attack()
			print(special_damage)
			special_attack_assign()
			#$player1_LOADEDANIMS/Sprite2D/FrameData.damage = special_damage

func special_attack_assign():
	if special_attack == 0:
		can_special1 = true
		print("canS1")
		Log.print("can special 1")
		print(can_special1)
		$player2_LOADEDANIMS/Sprite2D/FrameDataSpecial1.damage = special_damage
	if special_attack == 1:
		#can_special2 = true
		#print("canS2")
		#Log.print("can special 2")
		#print(can_special2)
		#$player2_LOADEDANIMS/Sprite2D/FrameDataSpecial2.damage = special_damage
		can_special1 = true
		print("canS1")
		Log.print("can special 1")
		print(can_special1)
		$player2_LOADEDANIMS/Sprite2D/FrameDataSpecial1.damage = special_damage
	if special_attack == 2:
		#can_special3 = true
		#print("canS3")
		#Log.print("can special 3")
		#print(can_special3)
		#$player2_LOADEDANIMS/Sprite2D/FrameDataSpecial3.damage = special_damage
		can_special1 = true
		print("canS1")
		Log.print("can special 1")
		print(can_special1)
		$player2_LOADEDANIMS/Sprite2D/FrameDataSpecial1.damage = special_damage

func insert_player_anims():
	if GlobalData.p2_character == "Anathema":
		#if button pressed then insert specific character anims
		var anathema_instance = anathema.instantiate()
		$player2_LOADEDANIMS.add_child(anathema_instance)
		#grab the animation hitboxes
		anathema_instance.get_node("FrameData").collision_layer = 2
		anathema_instance.get_node("FrameData2").collision_layer = 2
		anathema_instance.get_node("FrameDataSpecial1").collision_layer = 2
		anathema_instance.get_node("FrameDataSpecial2").collision_layer = 2
		anathema_instance.get_node("FrameDataSpecial3").collision_layer = 2
		get_node("Hurtbox").collision_mask = 4
	if GlobalData.p2_character == "Talisman":
		#if button pressed then insert specific character anims
		var talisman_instance = talisman.instantiate()
		$player2_LOADEDANIMS.add_child(talisman_instance)
		#grab the animation hitboxes
		talisman_instance.get_node("FrameData").collision_layer = 2
		talisman_instance.get_node("FrameData2").collision_layer = 2
		talisman_instance.get_node("FrameDataSpecial1").collision_layer = 2
		talisman_instance.get_node("FrameDataSpecial2").collision_layer = 2
		talisman_instance.get_node("FrameDataSpecial3").collision_layer = 2
		get_node("Hurtbox").collision_mask = 4
	if GlobalData.p2_character == "Kismet":
		#if button pressed then insert specific character anims
		var kismet_instance = kismet.instantiate()
		$player2_LOADEDANIMS.add_child(kismet_instance)
		#grab the animation hitboxes
		kismet_instance.get_node("FrameData").collision_layer = 2
		kismet_instance.get_node("FrameData2").collision_layer = 2
		kismet_instance.get_node("FrameDataSpecial1").collision_layer = 2
		#kismet_instance.get_node("FrameDataSpecial2").collision_layer = 2
		#kismet_instance.get_node("FrameDataSpecial3").collision_layer = 2
		kismet_instance.get_node("FrameDataW").collision_layer = 2
		kismet_instance.get_node("FrameDataW2").collision_layer = 2
		kismet_instance.get_node("FrameDataW3").collision_layer = 2
		get_node("Hurtbox").collision_mask = 4

func insert_player_stocks():
	#if charactar selction button pressed 
	if GlobalData.p2_character == "Anathema":
		stocks = anathema_stocks.instantiate()
	if GlobalData.p2_character == "Talisman":
		stocks = talisman_stocks.instantiate()
	if GlobalData.p2_character == "Kismet":
		stocks = anathema_stocks.instantiate()
		char_meter = kismet_meter.instantiate()
		char_meter_marker.add_child(char_meter)
		
	stock_marker.add_child(stocks)

func send_damage(amount: int) -> void:
	if crouching:
		animation_player.stop
		Log.print("BLOCKED")
		can_crouch = false
		crouching = false
	else:
		damaged = true
		var dmg_tween = get_tree().create_tween()
		p_2_current_health -= amount
		dmg_tween.tween_property(health_bar, "value", p_2_current_health, 0.5)
		#health_bar.set_health(p_2_current_health)
		Log.print("P1 DMG: ")
		Log.print(str(amount))
		#var soul_tween = get_tree().create_tween()
		soul_meter.value += amount * 2.5
		if GlobalData.p2_character == "Kismet":
			char_meter.meter.value += 10
		#soul_tween.tween_property(soul_meter, "value", amount * 2.5, 0.5)
		hits_in_a_row += 1
		if hits_in_a_row == 2:
			print("hit 2 times")
			#hits_in_a_row = 0
		elif hits_in_a_row == 3:
			print("hit 3 times")
			#hits_in_a_row = 0
		elif hits_in_a_row <= 1:
			print("no combo")
		#hits_in_a_row = 0
		else:
			print("combo not valid yet")
		
		p_1_combo_timer.start()
		
		print("Damage: ", amount)
		print("p_2current_health: ", + p_2_current_health)
		#on hit change color for now
		$player2_LOADEDANIMS/Sprite2D.self_modulate = Color.RED
		await get_tree().create_timer(.5).timeout
		$player2_LOADEDANIMS/Sprite2D.self_modulate = Color.WHITE
	
	await get_tree().create_timer(0.01).timeout
	life_check()


func life_check():
	if (p_2_current_health <= 0):
		lives_lost += 1
		stocks.get_child(0).queue_free()
		#reset round
		p_2_current_health = 100
		health_bar.set_health(100)
		
		if(lives_lost == 2):
			lose()

func lose():
	#var t = round_text.instantiate()
	#t.text = "Player 1 Wins"
	#text_marker.add_child(t)
	await get_tree().create_timer(1.5).timeout
	get_tree().paused = true
	text_animation_player.play("player_1_wins")
	await get_tree().create_timer(4).timeout
	get_tree().paused = false
	#freeze player inputs
	get_tree().change_scene_to_file("res://scenes/Ruixian/Character_Selection_Scene.tscn")

func anim_done(name: String):
	print("called anim_done")
	if name == "A1":
		attacking = false
	if name == "B1":
		attacking = false
	if name == "StanceSwitch1":
		attacking = false
	if name == "StanceSwitch2":
		attacking = false
	if name == "A1_whip":
		attacking = false
	if name == "B1_whip":
		attacking = false
	if name == "S1":
		attacking = false
		can_special1 = false
		$player2_LOADEDANIMS/Sprite2D/FrameDataSpecial1.damage = 0
	if name == "S2":
		attacking = false
		can_special2 = false
		$player2_LOADEDANIMS/Sprite2D/FrameDataSpecial2.damage = 0
	if name == "S3":
		attacking = false
		can_special3 = false
		$player2_LOADEDANIMS/Sprite2D/FrameDataSpecial3.damage = 0
	if name == "jump_whip":
		jumping = false
	elif name == "jump":
		jumping = false

func _on_p_1_combo_timer_timeout() -> void:
	#send combo information to the sticker manager 
	if hits_in_a_row == 2:
		sticker_manager.add_sticker_p_1("two")
		print("sticker change to 2")
			#hits_in_a_row = 0
	elif hits_in_a_row == 3:
		sticker_manager.add_sticker_p_1("three")
		print("sticker chnage to 3")
			#hits_in_a_row = 0
	elif hits_in_a_row == 4:
		sticker_manager.add_sticker_p_1("four")
	elif hits_in_a_row == 5:
		sticker_manager.add_sticker_p_1("five")
	
	hits_in_a_row = 0
