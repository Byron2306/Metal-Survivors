extends SceneTree
const Credits = preload("res://Finale/credits.tscn")
const P = preload("res://Career/progression.gd")
func _initialize():
    call_deferred("exercise")

func exercise():
    var screen = Credits.instantiate()
    var g = root.get_node("Global")
    var original = g.selected_character
    var route = g.credits_route
    root.add_child(screen)
    screen.set_process(false)
    assert(screen.FILMS.size()==12)
    var count = 0
    for i in 12:
        var normal = []
        for choir in [false,true]:
            screen.select_film(i,choir)
            assert(screen.backdrop and screen.backdrop.get_width()>=1500)
            assert(screen.track.stream and screen.track.stream.get_length()>=42)
            assert(screen.performer.to_lower()==P.BAND[i])
            assert(screen.pages.size()==7)
            assert(screen.CAST.SHEETS.has(P.BAND[i]+"_sprite.png"))
            if choir:
                assert(normal[2]!=screen.pages[2] and normal[3]!=screen.pages[3])
            else:
                normal = screen.pages.duplicate()
            for k in 7:
                screen.clock = k*4.0+2
                screen.elapsed = screen.CUTS[k]+2
                screen.still = choir
                screen.queue_redraw()
                await process_frame
            count+=1
    screen.jump(6)
    assert(screen.clock==24 and screen.pages[6][0]=="THANK YOU FOR PLAYING")
    screen.jump(0)
    assert(screen.clock==0 and g.selected_character==original and g.credits_route==route)
    screen.release_score()
    assert(not screen.track.playing and screen.track.stream == null)
    screen.queue_free()
    await process_frame
    await process_frame
    # AudioServer releases stopped Ogg playback asynchronously, even headless.
    await create_timer(0.35,true,false,true).timeout
    print("PASS R11F films ",count)
    quit()
