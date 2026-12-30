extends RefCounted
## Index in the Keeper gallery for each Deep Survey site. The first two
## shafts teach bells and descents without offering a second boss.
const BY_SITE := [-1,-1,1,2,0,5,3,4]
const NAMES := ["Sivra","Vellum","Basso","Porter","Wickveil","Solvane"]
const NONE := -1

static func for_site(site:int) -> int:
	return BY_SITE[site] if site>=0 and site<BY_SITE.size() else NONE
