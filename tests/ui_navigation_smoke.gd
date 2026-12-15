extends SceneTree
## Headless navigation smoke test. Every failure exits immediately instead of hanging CI.

func _initialize() -> void:
	call_deferred("_run")
	create_timer(90.0).timeout.connect(func():
		push_error("UI smoke test watchdog expired")
		quit(2)
	)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Main scene must load")
		return
	var app: Node = packed.instantiate()
	root.add_child(app)
	await process_frame

	var screens := ["splash", "title", "consent", "home", "profile", "customize", "apps", "call", "shop", "chat", "settings"]
	for screen in screens:
		app.call("show_screen", screen)
		await process_frame
		if str(app.get("current_screen")) != screen:
			_fail("Screen navigation failed: " + screen)
			return
		var root_layer := app.get("root_layer") as Control
		if root_layer.get_child_count() < 2:
			_fail("Screen did not create its root UI: " + screen)
			return
		print("UI_SCREEN_OK: ", screen)

	for tab in ["AVATAR", "FRAME", "BACKGROUND", "BIO"]:
		app.set("customize_tab", tab)
		app.call("show_screen", "customize")
		await process_frame
		if str(app.get("current_screen")) != "customize":
			_fail("Customization tab failed: " + tab)
			return

	app.call("show_screen", "chat")
	await process_frame
	var message_input := app.get("message_input") as LineEdit
	if not is_instance_valid(message_input):
		_fail("Chat input was not created")
		return
	message_input.text = "UI smoke test"
	app.call("_send_message")
	await process_frame
	var messages: Array = app.get("chat_messages")
	if messages.size() != 1 or str(messages[0].get("text", "")) != "UI smoke test":
		_fail("Chat send interaction failed")
		return

	app.call("_open_drawer")
	await process_frame
	var drawer_layer := app.get("drawer_layer") as CanvasLayer
	if drawer_layer.get_child_count() != 2:
		_fail("Settings drawer did not open")
		return
	app.call("_close_drawer")
	await create_timer(0.35).timeout

	app.queue_free()
	await process_frame
	print("NIGHTWIRE_UI_SMOKE_TEST: PASS")
	quit(0)
