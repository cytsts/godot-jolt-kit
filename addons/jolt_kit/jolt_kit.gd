@tool
class_name JoltKit
extends RefCounted

const ENGINE_SETTING := "physics/3d/physics_engine"
const ENGINE_NAME := "Jolt Physics"
const SERVER_CLASS := "JoltPhysicsServer3D"


static func is_active() -> bool:
	return ClassDB.class_exists(SERVER_CLASS)


static func is_supported() -> bool:
	var version := Engine.get_version_info()
	var major := int(version.get("major", 0))
	var minor := int(version.get("minor", 0))
	return major > 4 or (major == 4 and minor >= 4)


static func is_configured() -> bool:
	return configured_engine() == ENGINE_NAME


static func configured_engine() -> String:
	return str(ProjectSettings.get_setting(ENGINE_SETTING, "DEFAULT"))


static func engine_status() -> String:
	if not is_supported():
		var version := Engine.get_version_info()
		return "Godot %s.%s — use a GDExtension godot-jolt" % [version.get("major", "?"), version.get("minor", "?")]
	if is_active():
		return "Jolt ativo"
	if is_configured():
		return "Jolt configurado — reinicie o editor"
	return "Jolt inativo — usando %s" % configured_engine()


static func require_active() -> bool:
	if is_active():
		return true
	push_error("Jolt Physics não está ativo. Ative o plugin Jolt Kit e reinicie o editor.")
	return false
