class_name UiProfiles
extends RefCounted
## Los perfiles del editor de interfaz: cada uno guarda, de cada parte ([UiElementData]), su tamaño,
## su opacidad y si se ve. Lo que no guarda va de serie (el tamaño de sus datos, opaca y a la vista).
## Uno es el que se usa ([member current]); el de serie ([constant DEFAULT]) no se puede borrar.
## Se guardan con las opciones ([GameSettings]).

const DEFAULT := "default"
const SECTION := "ui_profiles"
const KEY_CURRENT := "_current"
## Lo que guarda de cada parte.
const SCALE := "scale"
const OPACITY := "opacity"
const SHOWN := "shown"
## Límites de lo que se puede poner.
const MIN_SCALE := 0.5
const MAX_SCALE := 1.5
const MIN_OPACITY := 0.2

## Perfil que se usa.
var current: String = DEFAULT
## De cada perfil, de cada parte (por id), lo que se ha cambiado.
var profiles: Dictionary[String, Dictionary] = {DEFAULT: {}}


## Tamaño de [param id] en el perfil que se usa ([param fallback] si no se ha cambiado).
func get_scale(id: StringName, fallback: float) -> float:
	var value: float = _value(id, SCALE, fallback)
	return clampf(value, MIN_SCALE, MAX_SCALE)


## Opacidad de [param id] (1 si no se ha cambiado).
func get_opacity(id: StringName) -> float:
	var value: float = _value(id, OPACITY, 1.0)
	return clampf(value, MIN_OPACITY, 1.0)


## ¿Se ve [param id]?
func is_shown(id: StringName) -> bool:
	return _value(id, SHOWN, true)


## Cambia [param key] ([constant SCALE], [constant OPACITY] o [constant SHOWN]) de [param id] en el
## perfil que se usa.
func set_value(id: StringName, key: String, value: Variant) -> void:
	var elements := profiles[current]
	if not elements.has(String(id)):
		elements[String(id)] = {}
	(elements[String(id)] as Dictionary)[key] = value


## Vuelve el perfil que se usa a lo de serie.
func reset_current() -> void:
	profiles[current] = {}


## Crea un perfil nuevo (una copia del que se usa), pasa a usarlo y devuelve su nombre.
func add_profile(name_format: String) -> String:
	var number := profiles.size() + 1
	var new_name := name_format % number
	while profiles.has(new_name):
		number += 1
		new_name = name_format % number
	profiles[new_name] = profiles[current].duplicate(true)
	current = new_name
	return new_name


## Borra el perfil que se usa (menos el de serie) y vuelve al de serie.
func remove_current() -> void:
	if current == DEFAULT:
		return
	profiles.erase(current)
	current = DEFAULT


## Pasa a usar [param profile] (si existe).
func select(profile: String) -> void:
	if profiles.has(profile):
		current = profile


## Los perfiles, el de serie el primero.
func names() -> PackedStringArray:
	var found := PackedStringArray([DEFAULT])
	for profile: String in profiles:
		if profile != DEFAULT:
			found.append(profile)
	return found


## Lee de [param config] lo guardado; lo que no vale se ignora.
func read_from(config: ConfigFile) -> void:
	if not config.has_section(SECTION):
		return
	for key: String in config.get_section_keys(SECTION):
		var saved: Variant = config.get_value(SECTION, key)
		if key == KEY_CURRENT:
			continue
		if saved is Dictionary:
			profiles[key] = _clean(saved as Dictionary)
	var saved_current: Variant = config.get_value(SECTION, KEY_CURRENT, DEFAULT)
	if saved_current is String:
		select(saved_current as String)


## Escribe los perfiles en [param config].
func write_to(config: ConfigFile) -> void:
	if config.has_section(SECTION):
		config.erase_section(SECTION)
	for profile: String in profiles:
		config.set_value(SECTION, profile, profiles[profile])
	config.set_value(SECTION, KEY_CURRENT, current)


## Copia independiente.
func copy() -> UiProfiles:
	var other := UiProfiles.new()
	other.current = current
	other.profiles = profiles.duplicate(true)
	return other


func _value(id: StringName, key: String, fallback: Variant) -> Variant:
	var element: Variant = profiles[current].get(String(id))
	if element is Dictionary and (element as Dictionary).has(key):
		var value: Variant = (element as Dictionary)[key]
		if typeof(value) == typeof(fallback) or (value is float and fallback is float):
			return value
	return fallback


## Solo lo que tiene forma de partes con valores.
static func _clean(saved: Dictionary) -> Dictionary:
	var clean := {}
	for id: Variant in saved:
		if id is String and saved[id] is Dictionary:
			clean[id] = (saved[id] as Dictionary).duplicate()
	return clean
