extends RefCounted
## The wallet and pickup ledger are a single atomic commit, separate from run slots.
## Older slots may be restored without awarding the same star twice.
const PATH := "user://bell_tower_wallet.cfg"
const PRICES := {"Gold":0,"Blue":50,"Green":120,"Purple":250}
const TINTS := {"Gold":Color.WHITE,"Blue":Color(0.44,0.76,1.82),"Green":Color(0.48,1.17,0.63),"Purple":Color(0.64,0.40,2.55)}
const GLOWS := {"Gold":Color(1.0,0.77,0.45),"Blue":Color(0.37,0.69,1.0),"Green":Color(0.37,1.0,0.59),"Purple":Color(0.82,0.44,1.0)}
var balance := 0
var owned := ["Gold"]
var selected := "Gold"
var claims := {}
var writable := true

func load_state() -> void:
	if not FileAccess.file_exists(PATH): return
	var cfg := ConfigFile.new()
	if cfg.load(PATH)!=OK:
		writable=false
		return
	var saved_balance: Variant = cfg.get_value("wallet","balance",-1)
	var saved_owned: Variant = cfg.get_value("wallet","owned",[])
	var saved_selected: Variant = cfg.get_value("wallet","selected","Gold")
	var saved_claims: Variant = cfg.get_value("wallet","claims",{})
	if not saved_balance is int or saved_balance<0 or not saved_owned is Array or not saved_claims is Dictionary:
		writable=false
		return
	for id in saved_owned:
		if not PRICES.has(id):
			writable=false
			return
	for run_id in saved_claims:
		if not run_id is String or not saved_claims[run_id] is Dictionary:
			writable=false
			return
		for key in saved_claims[run_id]:
			var count: Variant = saved_claims[run_id][key]
			if not key is String or not count is int or count not in [1,2]:
				writable=false
				return
	balance=saved_balance
	owned=["Gold"]
	for id in saved_owned:
		if id not in owned: owned.append(id)
	selected=saved_selected if saved_selected is String and saved_selected in owned else "Gold"
	claims=saved_claims

func commit() -> bool:
	if not writable: return false
	var cfg := ConfigFile.new()
	cfg.set_value("wallet","version",1)
	cfg.set_value("wallet","balance",balance)
	cfg.set_value("wallet","owned",owned)
	cfg.set_value("wallet","selected",selected)
	cfg.set_value("wallet","claims",claims)
	var tmp := PATH+".tmp"
	if cfg.save(tmp)!=OK: return false
	# Rename in the same directory: exposes the old complete file or the new one,
	# never separate partial balance and dedup data.
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(PATH))==OK

## Remove only ledger rows that the caller has established cannot be resumed.
## Balance, owned skins and selected skin are never modified by housekeeping.
func prune_claims(keep:Dictionary) -> bool:
	if not writable: return false
	var retained:Dictionary = {}
	for run_id in claims:
		if keep.has(run_id): retained[run_id]=claims[run_id]
	if retained.size()==claims.size(): return true
	var previous:Dictionary=claims
	claims=retained
	if commit(): return true
	# Keep every prior claim if the atomic wallet replacement fails.
	claims=previous
	return false

func fresh_run_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()

func legacy_run_id(mode:int) -> String:
	return "legacy-mode-"+str(mode)

func pickup_key(item:Dictionary) -> String:
	var at:Vector2=item.p
	return String(item.kind)+"|"+String.num(at.x,5)+"|"+String.num(at.y,5)

func claimed(run_id:String,item:Dictionary) -> int:
	var records:Dictionary=claims.get(run_id,{})
	return int(records.get(pickup_key(item),0))

func claim(run_id:String,item:Dictionary,amount:int) -> int:
	if run_id.is_empty() or item.kind!="star" or amount not in [1,2] or not writable: return 0
	var key:=pickup_key(item)
	if not claims.has(run_id): claims[run_id]={}
	var records:Dictionary=claims[run_id]
	if records.has(key): return int(records[key])
	records[key]=amount
	balance+=amount
	if commit(): return amount
	balance-=amount
	records.erase(key)
	if records.is_empty(): claims.erase(run_id)
	return 0

func choose(id:String) -> String:
	if not PRICES.has(id): return "Unknown skin."
	if not writable: return "Wallet unavailable. Try restarting the game."
	if selected==id: return id+" is equipped."
	var price:int=0 if id in owned else PRICES[id]
	if balance<price: return "Need %d more stars."%(price-balance)
	var previous:=selected
	var newly_owned:=id not in owned
	if newly_owned: owned.append(id)
	balance-=price
	selected=id
	if commit(): return ("Unlocked and equipped " if newly_owned else "Equipped ")+id+"."
	selected=previous
	balance+=price
	if newly_owned: owned.erase(id)
	return "Could not save your choice. Try again."
