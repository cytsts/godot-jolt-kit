@tool
class_name JoltKitProjectFile
extends RefCounted

const ENGINE_SETTING := "physics/3d/physics_engine"
const ENGINE_VALUE := "Jolt Physics"


static func set_engine(project_file_path: String) -> Error:
	return set_value(project_file_path, ENGINE_SETTING, ENGINE_VALUE)


static func set_engine_in_current_project() -> Error:
	var error := set_engine(ProjectSettings.globalize_path("res://project.godot"))
	if error == OK:
		ProjectSettings.set_setting(ENGINE_SETTING, ENGINE_VALUE)
	return error


static func set_value(project_file_path: String, setting: String, value: Variant) -> Error:
	var file := FileAccess.open(project_file_path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var text := file.get_as_text()
	file.close()

	var slash := setting.find("/")
	if slash == -1:
		return ERR_INVALID_PARAMETER
	var section := setting.substr(0, slash)
	var key := setting.substr(slash + 1)
	var serialized := var_to_str(value)
	var newline := "\r\n" if text.contains("\r\n") else "\n"
	var ended_with_newline := text.ends_with("\n")

	var lines: Array[String] = []
	for raw_line in text.split("\n"):
		lines.append(raw_line.trim_suffix("\r"))

	var section_index := -1
	var next_section_index := lines.size()
	for index in lines.size():
		var stripped := lines[index].strip_edges()
		if stripped.begins_with("[") and stripped.ends_with("]"):
			if section_index == -1:
				if stripped.substr(1, stripped.length() - 2) == section:
					section_index = index
			else:
				next_section_index = index
				break

	if section_index == -1:
		while not lines.is_empty() and lines[lines.size() - 1].strip_edges().is_empty():
			lines.pop_back()
		if not lines.is_empty():
			lines.append("")
		lines.append("[" + section + "]")
		lines.append("")
		lines.append(key + "=" + serialized)
		lines.append("")
	else:
		var key_index := -1
		for index in range(section_index + 1, next_section_index):
			if lines[index].strip_edges().begins_with(key + "="):
				key_index = index
				break
		if key_index != -1:
			lines[key_index] = key + "=" + serialized
		else:
			var insert_at := next_section_index
			while insert_at > section_index + 1 and lines[insert_at - 1].strip_edges().is_empty():
				insert_at -= 1
			lines.insert(insert_at, key + "=" + serialized)

	var output := ""
	for index in lines.size():
		output += lines[index]
		if index < lines.size() - 1:
			output += newline
	if ended_with_newline and not output.ends_with(newline):
		output += newline

	var output_file := FileAccess.open(project_file_path, FileAccess.WRITE)
	if output_file == null:
		return FileAccess.get_open_error()
	output_file.store_string(output)
	output_file.close()
	return OK
