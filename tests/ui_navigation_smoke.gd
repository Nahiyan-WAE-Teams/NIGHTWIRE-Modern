extends SceneTree
## Headless navigation smoke test. Exercises every screen without exporting an APK.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	assert(packed != null, "Main scene must load")
	var app := packed.instantiate()
	root.add_child(app)
	await process_frame

	var screens := ["splash", "title", "consent", "home", "profile", "customize", "apps", "call", "shop", "chat", "settings"]
	for screen in screens:
		app.show_screen(screen)
		await process_frame
		assert(app.current_screen == screen, "Screen navigation failed: " + screen)
		assert(app.root_layer.get_child_count() >= 2, "Screen did not create its root UI: " + screen)
		print("UI_SCREEN_OK: ", screen)

	app.customize_tab = "AVATAR"
	app.show_screen("customize")
	await process_frame
	assert(app.root_layer.get_child_count() >= 2, "Avatar customization screen failed")
	app.customize_tab = "FRAME"
	app.show_screen("customize")
	await process_frame
	app.customize_tab = "BACKGROUND"
	app.show_screen("customize")
	await process_frame
	app.customize_tab = "BIO"
	app.show_screen("customize")
	await process_frame

	app.show_screen("chat")
	await process_frame
	app.message_input.text = "UI smoke test"
	app._send_message()
	await process_frame
	assert(app.chat_messages.size() == 1, "Chat send interaction failed")
	assert(app.chat_messages[0].text == "UI smoke test", "Chat message content was not retained")

	app._open_drawer()
	await process_frame
	assert(app.drawer_layer.get_child_count() == 2, "Settings drawer did not open")
	app._close_drawer()
	await create_timer(0.35).timeout

	app.queue_free()
	await process_frame
	print("NIGHTWIRE_UI_SMOKE_TEST: PASS")
	quit(0)
