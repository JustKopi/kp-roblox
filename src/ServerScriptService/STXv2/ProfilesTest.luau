--!nonstrict
-- Önellenőrzés a mentés-migrációhoz (Profiles reconcile). Senki nem require-olja automatikusan.
-- Futtatás: Studio Play közben a Server parancssorban:
--   require(game.ServerScriptService.STXv2.ProfilesTest)()
-- (Edit módban ne: a Core ilyenkor Remote-okat hozna létre a place-ben.)
return function()
	local Profiles = require(script.Parent.Profiles)
	local Config = require(script.Parent.Core).Config
	local petId, eggId = Config.Pets[1].Id, Config.Eggs[1].Id

	-- régi V2 mentés: nincs EconomyVersion / ProgressionVersion / BarnVersion / Licenses / WeaponDataVersion,
	-- és a tojás ugyanazon a helyen áll, mint a pet (hibás adat)
	local old = {
		Cash = 12345,
		XP = 500,
		Speed = 800,
		Rebirths = 1,
		Slots = 5,
		Hatchers = 1,
		TreadmillTier = 2,
		LauncherTier = 2,
		Pets = { p1 = { GUID = "p1", PetId = petId, Slot = 1 } },
		Eggs = { e1 = { GUID = "e1", EggId = eggId, Slot = 1, HatchRemaining = 30 } },
	}
	local d = Profiles._Reconcile(old)

	assert(d.Cash == 12345 and d.Speed == 800 and d.XP == 500 and d.Rebirths == 1, "a pénz / Speed / XP / rebirth nem változhat")
	assert(d.LegacyRun == true and d.EconomyVersion == 3 and d.ProgressionVersion == 4, "migrációs jelzők")
	assert(d.Pets.p1 and d.Pets.p1.LegacyActive == true, "a régi pet aktív marad")
	assert(d.PurchasedSlots == 2, "régi 5 hely -> 2 megvett hely")
	assert(d.Licenses.B1 == true and d.LicenseCredit == (Config.Treadmills[2].Price or 0), "futópad-ár licenc-jóváírás")
	assert(d.Weapons.W01 == true and d.Weapon ~= nil, "régi launcher -> fegyverek")

	-- semmi nem vész el, és nincs két tárgy ugyanazon a helyen
	local seen, n = {}, 0
	for _, list in ipairs({ d.Pets, d.Eggs }) do
		for _, rec in pairs(list) do
			assert(not seen[rec.Slot], "dupla slot: " .. tostring(rec.Slot))
			seen[rec.Slot] = true
			n += 1
		end
	end
	for _ in pairs(d.Overflow) do
		n += 1
	end
	assert(n == 2, "elveszett vagy duplázódott tárgy: " .. n)

	-- másodszor lefuttatva sem változik (betöltéskor kétszer fut)
	local again = Profiles._Reconcile(d)
	assert(again.Cash == 12345 and again.PurchasedSlots == 2 and again.Pets.p1, "a reconcile nem idempotens")

	print("[ProfilesTest] OK")
	return true
end
