@abstract
extends SceneTree

@abstract func executar() -> void


## --resolution 1920x1080 --script res://world/dad_workshop/photos.gd -- <pasta> [medir]
var pasta:String
func _initialize() -> void:
	executar.call_deferred()


func foto(id:String) -> void:
	for _i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	print(id," ",im.get_size()," erro ",im.save_png(pasta.path_join(id+".png")))


func medir(nome:String,h:float) -> void:
	for i in 78: await process_frame
	var p:=0
	var c:=0
	var inicio:=Time.get_ticks_usec()
	var t0:=inicio
	var lento:=INF
	var seg:=0
	var n:=0
	while Time.get_ticks_usec()-inicio<4800000:
		await process_frame
		p=maxi(p,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		c=maxi(c,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		seg+=1
		n+=1
		var t:=Time.get_ticks_usec()
		if t-t0>=1000000:
			lento=minf(lento,seg*1e6/(t-t0))
			t0=t
			seg=0
	print(nome," h=",h,"  ",root.get_texture().get_size(),"  fps %.2f pior segundo %.2f máx %d primitivas %d chamadas"%[n*1e6/(Time.get_ticks_usec()-inicio),lento,p,c])
