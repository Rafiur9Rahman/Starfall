extends RefCounted
## One open bakery order at a time. Each adventurer signs a single sheet.
## Advancing the sheet number also records completion for absent signers.
const Money := preload("res://room_3d/money.gd")
const Goods := preload("res://room_3d/goods.gd")
const Contracts := preload("res://room_3d/town_contracts.gd")
const Tin := preload("res://room_3d/blue_tin.gd")
const Records := preload("res://room_3d/guild_record.gd")
var book := Records.new()
const FEE := Money.SILVER
const REWARD := Money.GOLD
const REQUIRED := 5
const LIMIT := 4
const PAID := -1
const AVAILABLE := 0
const FIRST := 1
const MAX_SHEET := 2147483647
const DESK := "registrar"
const BOARD := "requests"
const MAP := "atlas"
const EXIT := "square"
const APPLE := "apple"
const PAGES := [DESK,BOARD,MAP]
const ROUTES := ["bakery","orchard","road"]
const TITLE := "Fresh Apples for Mara"

# Membership, local contracts and signatures travel with a character.
var tin := Tin.new()
var contracts := Contracts.new()
var member := false
var signed_sheet := AVAILABLE
var sheet := FIRST
var delivered := 0
var signers := 0

func snapshot() -> Dictionary:
	return {member=member,signed_sheet=signed_sheet,sheet=sheet,delivered=delivered,
		signers=signers,contracts=contracts.snapshot(),tin=tin.snapshot(),book=book.snapshot()}

static func valid(d: Dictionary) -> bool:
	if d.size()!=8 or not d.has_all(["member","signed_sheet","sheet","delivered","signers"]):
		return false
	if not d.member is bool or not Goods.valid_count(d.sheet,MAX_SHEET) or d.sheet<FIRST:
		return false
	if not Goods.valid_count(d.delivered,REQUIRED-1) or not Goods.valid_count(d.signers,LIMIT):
		return false
	if d.signed_sheet!=PAID and not Goods.valid_count(d.signed_sheet,int(d.sheet)):
		return false
	if d.signed_sheet!=AVAILABLE and not d.member:
		return false
	if d.signed_sheet==PAID and d.sheet==FIRST:
		return false
	if not Records.valid(d.get("book"),d.member):
		return false
	if not Contracts.valid(d.get("contracts"),d.member) or not Tin.valid(d.get("tin"),d.member):
		return false
	return d.signers>0 or (d.signed_sheet!=d.sheet and d.delivered==0)

func restore(d: Dictionary) -> void:
	member = d.member
	contracts.restore(d.contracts)
	tin.restore(d.tin)
	book.restore(d.book)
	signed_sheet = int(d.signed_sheet)
	share(d)

func share(source) -> void:
	tin.share(source.tin)
	book.share(source.book)
	sheet = int(source.sheet)
	delivered = int(source.delivered)
	signers = int(source.signers)

func active() -> bool:
	return signed_sheet==sheet

func owed() -> bool:
	return signed_sheet>AVAILABLE and signed_sheet<sheet

func pay(story) -> bool:
	if not owed() or story.coins>Goods.MAX_COIN-REWARD:
		return false
	story.coins += REWARD
	signed_sheet = PAID
	return true

func status() -> String:
	if active():
		return "%d/%d apples delivered   ·   %d signed up"%[delivered,REQUIRED,signers]
	if owed():
		return "Payment waiting at reception. Make room for %s."%Money.amount(REWARD)
	if signed_sheet==PAID:
		return "Completed   ·   %s paid   ·   Tarts at the bakery"%Money.amount(REWARD)
	return "Visit the request board to sign up."

func page(story, who: String) -> Dictionary:
	var options := []
	var line := ""
	match who:
		DESK:
			if member:
				line = Records.Standing.greet(self)
				if active() or owed():
					line = status()
				if owed():
					options.append(["collect","Collect %s"%Money.amount(REWARD),story.coins<=Goods.MAX_COIN-REWARD])
			else:
				line = "I’m Nell. Looking for work? One card covers all eight towns. It’s %s for life. You can read every notice for free."%Money.amount(FEE)
				options.append(["register","Register   −%s"%Money.amount(FEE),story.coins>=FEE])
				if story.coins<FEE:
					line = "Short on money? Sell two apples to Mara or Toma. A guild card costs %s and lets you sign up for work."%Money.amount(FEE)
			options.append(["","Maybe later" if not member else "Thanks"])
		BOARD:
			line = "%s  ·  Bring %d apples to Mara at Honey Loaf. Each signer earns %s. "%[TITLE,REQUIRED,Money.amount(REWARD)]
			if not member:
				line += "Ask Nell at reception for a guild card."
			elif signed_sheet==AVAILABLE:
				line += "%d/%d delivered. %d signed up. Friends can join at this board."%[delivered,REQUIRED,signers]
				options.append(["sign","Join order" if signers else "Take order",signers<LIMIT and sheet<MAX_SHEET])
			else:
				line += status()
			options.append_array(contracts.options(story))
		MAP:
			line = "Pin a destination on your compass. The town apple basket is just east of the lodge. The Northern Road leads over North Bridge to Suncrest."
			options = [["bakery","Honey Loaf"],["orchard","Apple basket"],["road","Northern Road"]]
	return {line=line,options=options}

func quantity(story) -> int:
	return mini(story.bag.get(APPLE,0),REQUIRED-delivered)

func baker_page(story, original: Dictionary) -> Dictionary:
	if not active():
		return original
	var count := quantity(story)
	var update := "Guild order   ·   %d/%d apples delivered. "%[delivered,REQUIRED]
	if count==0:
		update += "Look for the basket east of the lodge. "
	original.line = update+"\n"+original.line
	original.options.push_front(["apples","Give %d apple%s"%[count,"" if count==1 else "s"] if count else "Need apples",count>0])
	return original

func issue(story,day:int) -> String:
	var note := act(story,DESK,"register")
	if note:
		book.admitted = day
	return note

func act(story, who: String, action: String) -> String:
	match action:
		"register":
			if who==DESK and not member and story.coins>=FEE:
				story.coins -= FEE
				member = true
				return "Guild card issued   ·   −%s   ·   Browse the board"%Money.amount(FEE)
		"collect":
			if who==DESK and pay(story):
				return "Mara’s order   ·   +%s"%Money.amount(REWARD)
		"sign":
			if who==BOARD and member and signed_sheet==AVAILABLE and signers<LIMIT and sheet<MAX_SHEET:
				signed_sheet = sheet
				signers += 1
				return "Signed up   ·   Gather apples east of the lodge"
		"apples":
			if who!="mara" or not active():
				return ""
			var count := quantity(story)
			if count<=0:
				return ""
			story.bag[APPLE] -= count
			if story.bag[APPLE]==0:
				story.bag.erase(APPLE)
			delivered += count
			if delivered<REQUIRED:
				return status()
			sheet += 1
			signers = 0
			delivered = 0
			return "Fresh tarts at the Honey Loaf!"
	return ""
