--!nonstrict
-- Önellenőrzés a mentés-migrációhoz (Profiles reconcile). Senki nem require-olja automatikusan.
-- Futtatás: Studio Play közben a Server parancssorban:
--   require(game.ServerScriptService.STXv2.ProfilesTest)()
-- (Edit módban ne: a Core ilyenkor Remote-okat hozna létre a place-ben.)
return function()
	local Profiles = require(script.Parent.Profiles)
	local Config = require(script.Parent.Core).Config
	local petId, eggId = Config.Pets[1].Id, Config.Eggs[1].Id
	local start = Config.Starting.Cash

	-- 2026-12-07 wipe: régi mentés 1 rebirth-szel (2. ajándék-szint) és egy Robux-vásárlással
	local old = {
		Cash = 12345,
		XP = 500,
		Speed = 800,
		Rebirths = 1,
		Slots = 5,
		PaidSlots = 1,
		ProductBuys = { SpeedRush = 2 },
		Settings = { Music = 0.2, Sfx = 1, Lang = "hu" },
		Pets = { p1 = { GUID = "p1", PetId = petId, Slot = 1 } },
		Eggs = { e1 = { GUID = "e1", EggId = eggId, Slot = 1, HatchRemaining = 30 } },
	}
	local d = Profiles._Reconcile(old)
	local gift = Profiles.WipeGifts[2]

	assert(d.WipeVersion == 1 and d.WipeNotice == 2, "wipe jelzők")
	assert(d.Speed == 0 and d.Rebirths == 0 and next(d.Pets) == nil and next(d.Eggs) == nil, "a haladás nullázódik")
	assert(d.Cash == start + gift.Cash, "ajándék pénz")
	assert(#d.Mailbox == #gift.Eggs and d.Titles.Pioneer == true, "ajándék díszek + cím")
	assert(d.PaidSlots == 1 and d.ProductBuys.SpeedRush == 2 and d.Settings.Lang == "hu", "a Robux-vásárlások és a beállítások megmaradnak")
	assert(d.XP == nil and d.ClaimedLevel == nil, "nincs több szint")

	-- új játékos: nincs értesítés, nincs ajándék
	local fresh = Profiles._Reconcile(nil)
	assert(fresh.WipeNotice == nil and fresh.Cash == start, "új profil")

	-- másodszor lefuttatva sem változik (betöltéskor kétszer fut)
	local again = Profiles._Reconcile(d)
	assert(again.Cash == d.Cash and #again.Mailbox == #gift.Eggs, "a reconcile nem idempotens")

	print("[ProfilesTest] OK")
	return true
end
