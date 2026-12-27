extends "controller_trade.gd"
## Record the two unmodified controller launches, with the actual player
## camera and screen. See capture_home for the display and profile setup.
const SCENES := ["map","step","counter","terms","supply","rack","price","sign","shelf","visit","order","sold"]
const REOPEN := ["receipt","withdraw","leave","willa"]
var written := {}
var second := false
var inside := 0
var stopped := 0
var paid := 0

func _play(resume: bool) -> void:
	if not _test(DisplayServer.get_name()!="headless","use a display to record Quay Stores"):
		return
	second = resume
	await super._play(resume)
	for label in REOPEN if resume else SCENES:
		_test(written.has(label),"recorded "+label)

func _photo(label: String) -> void:
	if written.has(label):
		return
	RenderingServer.force_draw(false)
	var frame := root.get_texture().get_image()
	if _test(frame and not frame.is_empty() and frame.save_png("user://trade_"+label+".png")==OK,"captured "+label):
		written[label] = true

func _tick(count: int) -> void:
	for i in count:
		await process_frame
		if not is_instance_valid(scene) or not scene._solo_running or failures:
			continue
		if scene.atlas.visible and scene.atlas.routes.label==Way.PIN:
			_photo("map")
		elif scene.desk.panel.is_open():
			var page: String = scene.desk.panel.page_name
			if page in ["hours","produce","price","sign","order","receipt","transfer","willa"]:
				_photo({"hours":"terms","produce":"supply","transfer":"withdraw"}.get(page,page))
		elif scene.outside and scene.portal.opening and scene.portal.swing>.72 and scene.portal.id==Way.ID:
			_photo("step")
		elif scene.shop_id==Way.ID:
			var visitor = scene.retail.view
			var shop: Shop = scene.retail.book
			if second:
				if scene.portal.opening and scene.portal.swing>.5:
					_photo("leave")
			elif not shop.keeper and scene.actor.position.distance_to(Way.ORIGIN+Way.ENTRY)<.1:
				inside += 1
				if inside==44:
					_photo("counter")
			elif visitor.working and visitor.ready:
				_photo("rack")
			elif shop.sign and not visitor.willa.is_visible_in_tree():
				_photo("shelf")
			elif shop.order.get("stage")==Way.WAIT:
				stopped += 1
				if stopped==32:
					_photo("visit")
			elif visitor.meal.is_visible_in_tree():
				paid += 1
				if paid==10:
					_photo("sold")
