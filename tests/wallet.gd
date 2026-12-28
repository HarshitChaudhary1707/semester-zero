extends SceneTree
var g
var errors:=0
func _initialize(): call_deferred("run")
func check(ok:bool,what:String):
	if not ok:
		errors+=1
		printerr("FAIL ",what)
	else: print("PASS ",what)
func run():
	g=load("res://campus.tscn").instantiate()
	g.save_path=OS.get_temp_dir().path_join("wallet-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await process_frame
	g.enter_city()
	check(g.ui.root.has_node("Cash") and g.wallet()==80,"fresh wallet")
	if not g.ui.root.has_node("Cash"):
		quit(1)
		return
	check(g.money.format_cash(1234567)=="₹12,34,567","rupee grouping")
	g.take_job(0)
	g.advance_job()
	check(g.money.amount==0,"no cash for a checkpoint")
	g.advance_job()
	check(g.wallet()==170 and g.money.amount==90,"mission pays once")
	g.resume_run()
	g.money.tick(.5)
	check(g.money.shown>80 and g.money.shown<170,"balance rolls up")
	g.ui.root.get_node("Cash").pressed.emit()
	check(g.mode=="wallet" and g.money.entries(g).size()==1,"wallet opens from HUD")
	g.money.back(g)
	g.money.tick(5)
	check(g.money.shown==170 and g.money.amount==0,"banner expires")
	g.city_mode=false
	g.finished=true
	g.delivery.accept(true)
	g.delivery.collect(true)
	g.riding=true
	g.player.position=g.Delivery.RADIO
	g.delivery_stop()
	check(g.wallet()==325 and g.money.amount==155,"delivery includes tip")
	g.resume_run()
	g.money.tick(5)
	g.payment_receipt()
	g.resume_run()
	check(g.money.amount==0,"receipt never replays rewards")
	g.enter_city()
	g.take_job(6)
	g.city.step=3
	g.showdown.card_id="last"
	g.showdown.settle("refund")
	check(g.money.amount==550 and g.wallet()==875,"Rex settlement")
	g.load_run()
	g.resume_run()
	check(g.money.amount==0 and g.money.shown==875 and g.money.entries(g).size()==3,"saved earnings restore without animation")
	g.radio.show_map=false
	g.ui.hud()
	check(g.ui.root.get_node("Cash").position.y<150,"cash moves up with radar off")
	DirAccess.remove_absolute(g.save_path)
	g.queue_free()
	await process_frame
	await process_frame
	OS.delay_msec(200)
	quit(errors)
