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
	var app := packed.instantiate()
	root.add_child(app)
	await process_frame

	var screens := ["splash", "title", "consent", "home", "profile", "customize", "apps", "call", "shop", "chat", "settings"]
	for screen in screens:
		app.show_screen(screen)
		await process_frame
		if app.current_screen != screen:
			_fail("Screen navigation failed: " + screen)
			return
		if app.root_layer.get_child_count() < 2:
			_fail("Screen did not create its root UI: " + screen)
			return
		print("UI_SCREEN_OK: ", screen)

	for tab in ["AVATAR", "FRAME", "BACKGROUND", "BIO"]:
		app.customize_tab = tab
		app.show_screen("customize")
		await process_frame
		if app.current_screen != "customize":
			_fail("Customization tab failed: " + tab)
			return

	app.show_screen("chat")
	await process_frame
	if not is_instance_valid(app.message_input):
		_fail("Chat input was not created")
		return
	app.message_input.text = "UI smoke test"
	app._send_message()
	await process_frame
	if app.chat_messages.size() != 1 or str(app.chat_messages[0].get("text", "")) != "UI smoke test":
		_fail("Chat send interaction failed")
		return

	app._open_drawer()
	await process_frame
	if app.drawer_layer.get_child_count() != 2:
		_fail("Settings drawer did not open")
		return
	app._close_drawer()
	await create_timer(0.35).timeout

	app.queue_free()
	await process_frame
	print("NIGHTWIRE_UI_SMOKE_TEST: PASS")
	quit(0)
