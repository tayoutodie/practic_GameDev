extends SceneTree
# Capture the actual rendered scene, not a mockup.
func _initialize() -> void:
    call_deferred("_capture")
func _capture() -> void:
    var g = load("res://Main.tscn").instantiate()
    root.add_child(g)
    await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var result := image.save_png("res://docs/gameplay.png")
    print("Capture result: ",result," image size: ",image.get_size())
    assert(result == OK and image.get_width() > 0)
    quit()
