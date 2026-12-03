extends GutTest
## La habilidad del personaje: empieza lista; al lanzarla (también con su acción) se recarga lo que
## dice su stat (con la bro-mejora, 2:30) y avisa al HUD; muerto no se lanza; cambiar de personaje
## cambia de habilidad. La Luz sagrada cura del todo y deja unos segundos sin recibir daño, con su
## burbuja; la Nova lanza su onda desde los pies.

const PlayerScene := preload("res://entities/player/player.tscn")
const PALADIN := preload("res://data/characters/paladin.tres")
const MAGE := preload("res://data/characters/mage.tres")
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
