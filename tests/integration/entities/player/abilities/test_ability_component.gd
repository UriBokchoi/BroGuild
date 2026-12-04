extends GutTest
## La habilidad del personaje: empieza lista; al lanzarla (también con su acción) se recarga lo que
## dice su stat (con la bro-mejora, 2:30) y avisa al HUD; muerto no se lanza; cambiar de personaje
## cambia de habilidad. La Luz sagrada cura del todo y deja unos segundos sin recibir daño, con su
## burbuja; la Nova lanza su onda desde los pies; el Escudazo carga sin recibir daño y quita una parte
## de la vida a lo que arrolla; el Porrazo salta, cae con su onda y pide aturdir a lo que alcanza; la
## Lluvia de dagas dispara ráfagas en círculo unos segundos; la Maldición hace que los enemigos
## cercanos reciban más daño y se vean morados, y al acabar los deja como estaban.

const PlayerScene := preload("res://entities/player/player.tscn")
const PALADIN := preload("res://data/characters/paladin.tres")
const MAGE := preload("res://data/characters/mage.tres")
const WARRIOR := preload("res://data/characters/warrior.tres")
const BARBARIAN := preload("res://data/characters/barbarian.tres")
const ROGUE := preload("res://data/characters/rogue.tres")
const WARLOCK := preload("res://data/characters/warlock.tres")
const SWARMER := preload("res://data/enemies/swarmer.tres")
const RULES := preload("res://data/combat/rules.tres")
const COOLDOWN_UPGRADE := -30.0

var _player: Player


func before_each() -> void:
	RunState.character = null
	_player = PlayerScene.instantiate() as Player
	_player.character = PALADIN
	add_child_autofree(_player)


func after_each() -> void:
	RunState.character = null


func test_starts_ready_and_shows_on_the_hud() -> void:
	assert_true(_player.abilities.is_ready())
	assert_eq(_player.abilities.ability.id, &"holy_light")
	watch_signals(EventBus)
	_player.abilities.recharge()
	assert_signal_emitted_with_parameters(EventBus, "ability_changed", [PALADIN.ability_icon, 1.0])


func test_using_it_starts_the_cooldown() -> void:
	watch_signals(EventBus)
	assert_true(_player.abilities.try_use())
	assert_signal_emitted_with_parameters(EventBus, "ability_used", [&"holy_light"])
	assert_false(_player.abilities.is_ready())
	assert_eq(_player.abilities.get_charge(), 0.0)
	assert_false(_player.abilities.try_use(), "recargándose, no")
	_player.abilities._process(_player.abilities.cooldown() / 2.0)
	assert_almost_eq(_player.abilities.get_charge(), 0.5, 0.01)
	assert_signal_not_emitted(EventBus, "ability_ready")
	_player.abilities._process(_player.abilities.cooldown())
	assert_true(_player.abilities.is_ready())
	assert_signal_emitted(EventBus, "ability_ready")


func test_the_cooldown_is_a_stat() -> void:
	assert_eq(_player.abilities.cooldown(), 180.0, "3:00")
	_player.stats.add_modifier(StatModifier.create(&"ability_cooldown", StatModifier.Kind.FLAT, COOLDOWN_UPGRADE), self)
	assert_eq(_player.abilities.cooldown(), 150.0, "con la bro-mejora, 2:30")
	_player.stats.remove_modifiers_from(self)


func test_the_ability_action_launches_it() -> void:
	var press := InputEventAction.new()
	press.action = InputActions.ABILITY
	press.pressed = true
	_player.abilities._unhandled_input(press)
	assert_false(_player.abilities.is_ready())


func test_dead_it_cannot_be_used() -> void:
	_player.health.take_damage(DamageInfo.create(100000.0))
	assert_false(_player.abilities.try_use())
	assert_true(_player.abilities.is_ready(), "y sigue lista")


func test_changing_character_changes_the_ability() -> void:
	_player.abilities.try_use()
	_player.set_character(MAGE)
	assert_eq(_player.abilities.ability.id, &"nova")
	assert_true(_player.abilities.is_ready(), "la nueva, lista")


func test_holy_light_heals_fully_and_shields() -> void:
	_player.health.take_damage(DamageInfo.create(50.0))
	assert_lt(_player.health.get_current(), _player.health.get_maximum())
	_player.abilities.try_use()
	assert_eq(_player.health.get_current(), _player.health.get_maximum(), "vida llena")
	var light := _player.abilities.ability as HolyLightAbility
	assert_true(light.is_active())
	assert_true(light.bubble.visible, "con su burbuja")
	assert_eq(_player.health.take_damage(DamageInfo.create(50.0)), 0.0, "no recibe daño")
	light._process(light.invulnerable_time + 0.1)
	assert_false(light.is_active())
	assert_false(light.bubble.visible)


func test_nova_releases_its_wave_from_the_feet() -> void:
	_player.set_character(MAGE)
	var nova := _player.abilities.ability as NovaAbility
	assert_gt(nova.wave.health_fraction, 0.0, "quita una parte de la vida")
	_player.abilities.try_use()
	assert_true(nova.wave.is_running())
	assert_almost_eq(nova.wave.global_position, _player.global_position, Vector3.ONE * 0.01)
	assert_gt(nova.wave.current_radius(), nova.wave.radius, "crece con el área del Mago")


func test_shield_bash_charges_unhurt_and_rams_what_it_meets() -> void:
	_add_floor()
	_player.set_character(WARRIOR)
	# Sin la espada: solo cuenta lo que quita la carga.
	_player.weapons.remove(WARRIOR.starting_weapon)
	var bash := _player.abilities.ability as ShieldBashAbility
	var target := _enemy_hurtbox(_player.global_position + Vector3(0.0, 0.0, 0.5))
	await wait_physics_frames(2)
	_player.abilities.try_use()
	assert_true(bash.is_charging())
	assert_true(_player.health.is_invulnerable(), "sin recibir daño")
	assert_almost_eq(target.get_current(), 100.0 * (1.0 - bash.health_fraction), 0.01, "una parte de su vida")
	await wait_seconds((bash.movement_state as ChargeState).duration + 0.2)
	assert_false(bash.is_charging(), "acabó")
	assert_almost_eq(target.get_current(), 100.0 * (1.0 - bash.health_fraction), 0.01, "una vez por carga")


func test_changing_character_takes_the_charge_out_of_the_machine() -> void:
	_player.set_character(WARRIOR)
	var charge := (_player.abilities.ability as ShieldBashAbility).movement_state
	assert_same(charge.get_parent(), _player.movement)
	_player.set_character(MAGE)
	assert_false(_player.movement.get_children().has(charge))


func test_slam_leaps_and_crashes_down() -> void:
	_add_floor()
	_player.set_character(BARBARIAN)
	await wait_physics_frames(2)
	var slam := _player.abilities.ability as SlamAbility
	watch_signals(slam)
	_player.abilities.try_use()
	assert_is(_player.movement.current, LeapSlamState)
	await wait_physics_frames(2)
	assert_gt(_player.velocity.y, 0.0, "sube")
	await wait_seconds(1.5)
	assert_signal_emitted(slam, "slammed", "cae de golpe")
	assert_false(_player.movement.current is LeapSlamState)


func test_slam_asks_to_stun_what_its_wave_hits() -> void:
	_player.set_character(BARBARIAN)
	var slam := _player.abilities.ability as SlamAbility
	var swarm := EnemySwarm.new()
	add_child_autofree(swarm)
	var enemy := swarm.spawn(SWARMER, Vector3(20.0, 0.0, 0.0))
	var hurtbox := enemy.find_children("*", "HurtboxComponent", true, false)[0] as HurtboxComponent
	watch_signals(EventBus)
	slam._on_wave_hit(hurtbox)
	assert_signal_emitted_with_parameters(EventBus, "enemy_stun_requested", [enemy, slam.stun_time])
	assert_true(swarm.is_stunned(enemy))


## Una hurtbox de enemigo (capa [code]enemy_hurtbox[/code]) con 100 de vida, con los pies en [param at].
func _enemy_hurtbox(at: Vector3) -> HealthComponent:
	var stats := StatsComponent.new()
	var data := HealthData.new()
	data.max_health = 100.0
	stats.sources.append(data)
	add_child_autofree(stats)
	var health := HealthComponent.new()
	health.stats = stats
	health.rules = RULES
	add_child_autofree(health)
	var hurtbox := HurtboxComponent.new()
	hurtbox.collision_layer = PhysicsLayers.mask(PhysicsLayers.ENEMY_HURTBOX)
	hurtbox.collision_mask = 0
	hurtbox.health = health
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.9, 0.0)
	hurtbox.add_child(shape)
	add_child_autofree(hurtbox)
	hurtbox.global_position = at
	return health


func _add_floor() -> void:
	var ground := StaticBody3D.new()
	ground.collision_layer = PhysicsLayers.mask(PhysicsLayers.WORLD)
	ground.position = Vector3(0.0, -0.5, 0.0)
	var box := BoxShape3D.new()
	box.size = Vector3(80.0, 1.0, 80.0)
	var shape := CollisionShape3D.new()
	shape.shape = box
	ground.add_child(shape)
	add_child_autofree(ground)


func test_dagger_rain_throws_bursts_for_a_while() -> void:
	_add_floor()
	_player.set_character(ROGUE)
	_player.weapons.remove(ROGUE.starting_weapon)
	var rain := _player.abilities.ability as DaggerRainAbility
	var target := _enemy_hurtbox(_player.global_position + Vector3(3.0, 0.0, 0.0))
	await wait_physics_frames(2)
	_player.abilities.try_use()
	assert_true(rain.is_raining())
	await wait_seconds(0.6)
	assert_gt(_flying(rain.get_weapon()), rain.daggers_per_volley, "varias ráfagas en el aire")
	assert_lt(target.get_current(), 100.0, "le llueven dagas")
	await wait_seconds(rain.duration)
	assert_false(rain.is_raining(), "acabó")


func test_curse_makes_enemies_take_more_damage_and_turn_purple() -> void:
	_player.set_character(WARLOCK)
	var curse := _player.abilities.ability as CurseAbility
	var swarm := EnemySwarm.new()
	add_child_autofree(swarm)
	var enemy := swarm.spawn(SWARMER, _player.global_position + Vector3(3.0, 0.0, 0.0))
	var mesh := enemy.visual.find_children("*", "GeometryInstance3D", true, false)[0] as GeometryInstance3D
	var before := mesh.material_overlay
	await wait_seconds(1.0)
	_player.abilities.try_use()
	assert_true(curse.is_cursed(enemy))
	assert_eq(enemy.health.stats.get_value(&"vulnerability"), curse.vulnerability)
	assert_same(mesh.material_overlay, curse.overlay, "morado")
	curse._physics_process(curse.duration + 0.1)
	assert_false(curse.is_cursed(enemy))
	assert_eq(enemy.health.stats.get_value(&"vulnerability"), 0.0, "sin daño de más")
	assert_same(mesh.material_overlay, before, "como estaba")


## Proyectiles de [param weapon] en vuelo (visibles).
func _flying(weapon: ProjectileWeapon) -> int:
	var count := 0
	for child: Node in weapon.get_children():
		var projectile := child as Projectile
		if projectile and projectile.visible:
			count += 1
	return count
