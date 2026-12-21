class_name WebPage
extends RefCounted
## the browser page around the web build, files written while it closes are lost but its own storage is not

signal hidden
signal shown

const KEY := "trials_save"

var _document: JavaScriptObject
var _listener: JavaScriptObject


func _init() -> void:
	_listener = JavaScriptBridge.create_callback(_on_visibility_changed)
	_document = JavaScriptBridge.get_interface("document")
	_document.addEventListener("visibilitychange", _listener)
	JavaScriptBridge.get_interface("window").addEventListener("pagehide", _listener)


## eval because it swallows what a browser without storage throws
func store(files: PackedStringArray) -> void:
	var copies := {}
	for path in files:
		copies[path] = Marshalls.raw_to_base64(FileAccess.get_file_as_bytes(path))
	JavaScriptBridge.eval("localStorage.setItem('%s', '%s')" % [KEY, JSON.stringify(copies)])


## path to bytes, only once
func take() -> Dictionary:
	var text: Variant = JavaScriptBridge.eval("localStorage.getItem('%s')" % KEY)
	forget()
	var copies: Variant = JSON.parse_string(text) if text is String else null
	var files := {}
	if copies is Dictionary:
		for path: String in copies:
			files[path] = Marshalls.base64_to_raw(copies[path])
	return files


func forget() -> void:
	JavaScriptBridge.eval("localStorage.removeItem('%s')" % KEY)


func _on_visibility_changed(events: Array) -> void:
	if events[0].type == "pagehide" or _document.visibilityState == "hidden":
		hidden.emit()
	else:
		shown.emit()
