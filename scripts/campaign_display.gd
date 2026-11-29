extends Node

signal fullscreen_exited
var exited_at := -10000
var browser_document: JavaScriptObject
var fullscreen_callback: JavaScriptObject

func _ready() -> void:
	if not OS.has_feature("web"):
		return
	# Browsers grant fullscreen from trusted page input. Ask directly inside
	# that event, before the event is processed by the canvas.
	JavaScriptBridge.eval("""
		(() => {
			const canvas = document.getElementById("canvas");
			if (!canvas || !canvas.requestFullscreen) return;
			const enter = () => {
				if (!document.fullscreenElement) canvas.requestFullscreen().catch(() => {});
			};
			canvas.addEventListener("pointerdown", enter, true);
			canvas.addEventListener("keydown", event => {
				if (!event.repeat && !event.ctrlKey && !event.metaKey && !event.altKey
						&& !["Escape", "Tab", "F11"].includes(event.key)) enter();
			}, true);
		})()
	""")
	browser_document = JavaScriptBridge.get_interface("document")
	fullscreen_callback = JavaScriptBridge.create_callback(on_fullscreen_change)
	if browser_document != null:
		browser_document.addEventListener("fullscreenchange", fullscreen_callback)

func on_fullscreen_change(_arguments: Array) -> void:
	if browser_document.fullscreenElement == null:
		exited_at = Time.get_ticks_msec()
		fullscreen_exited.emit()

func just_exited_fullscreen() -> bool:
	return Time.get_ticks_msec() - exited_at < 250

func _exit_tree() -> void:
	if browser_document != null:
		browser_document.removeEventListener("fullscreenchange", fullscreen_callback)
