extends CenterContainer

func _ready() -> void:
	print("HD_SMOKE_READY")
	if "--verify" in OS.get_cmdline_user_args():
		$Probe.pressed.emit()
		get_tree().quit(0 if $Probe.text == "Input received" else 1)

func _on_probe_pressed() -> void:
	$Probe.text = "Input received"
	print("HD_INPUT_OK")
