--!nonstrict
-- GameConfig.Guides – beszélgethető NPC-k szövegei (rövid, aktiválható tutorial).
-- Pos: a világban álló segítő helye (a boltok árusai a World.ShopVendors-ból jönnek, ott Pos nincs).
-- Look: "Elf" | "Santa" | "Beanie"; Face: a pont, amerre néz.
-- A szövegek angolul vannak; a Lang modul fordítja őket (a kulcsok pontosan ezek a mondatok).
return {
	TreadmillShop = {
		Name = "Coach Tinsel",
		Look = "Elf",
		Lines = {
			"Welcome to the Treadmill shop!",
			"Better treadmills give more training work per second. Speed lets you enter new biomes.",
			"Training slows down as you get faster, so keep running - while carrying ornaments too!",
		},
	},
	BaseShop = {
		Name = "Builder Holly",
		Look = "Beanie",
		Lines = {
			"Hi! I upgrade your barn.",
			"More pen slots hold more pets, more hatchers hatch ornaments at the same time.",
			"A cozier lodge makes every pet earn more Cash.",
		},
	},
	LauncherShop = {
		Name = "Frosty Pete",
		Look = "Santa",
		Lines = {
			"Welcome to the Snow Workshop! Snow blasters are for boss fights.",
			"Blasters work in the Krampus Arena and at mini-boss platforms. Each one plays differently: bursts, splash, homing, charge...",
			"Snowball recipes make every shot stronger, and specials are throwables (Q). Press Tab for your hotbar and B for your inventory!",
		},
	},
	StyleShop = {
		Name = "Glitter Gwen",
		Look = "Elf",
		Lines = {
			"Want to look festive? Pick a trail here!",
			"Many trails unlock by playing: level up, steal, hatch and beat bosses.",
		},
	},
	PetSellStand = {
		Name = "Merchant Clove",
		Look = "Santa",
		Lines = {
			"I buy pets you don't need anymore.",
			"Pick a pet, check my offer and confirm. You can't sell your last pet.",
			"Keeping good pets usually earns more than selling them!",
		},
	},
	GiftDeliveryBoard = {
		Name = "Postmaster Nutmeg",
		Look = "Elf",
		Lines = {
			"The Christmas Market needs gifts delivered!",
			"Take an order, carry the gifts to 3 Gift Stops in order, then come back for your pay.",
			"You can take a new order every 10 minutes.",
		},
	},
	Treadmills = {
		Name = "Trainer Jingle",
		Look = "Beanie",
		Pos = { -108, 0, -424 },
		Face = { -108, 0, -380 },
		Lines = {
			"These are the shared treadmills. Step on one with empty hands to train.",
			"Training raises your Speed. Speed opens the gates to new biomes.",
			"Gold treadmills need a training pass.",
		},
	},
	JingleLoop = {
		Name = "Runner Robin",
		Look = "Santa",
		Pos = { -236, 0, -404 },
		Face = { 0, 0, -450 },
		Lines = {
			"Through this gate is the Jingle Loop!",
			"Running laps trains even faster than a treadmill, and every lap gives Cash.",
			"Run together with others for a small crowd bonus.",
		},
	},
	KrampusArena = {
		Name = "Ranger Fir",
		Look = "Beanie",
		Pos = { 204, 0, -320 },
		Face = { 0, 0, -300 },
		Lines = {
			"Krampus comes to the arena every 30 minutes!",
			"Join the battle through the red portal and hit him with your snowball launcher.",
			"Everyone who helps gets Cash and a reward ornament.",
		},
	},
	GreatTree = {
		Name = "Old Spruce",
		Look = "Santa",
		Pos = { 236, 0, -432 },
		Face = { 0, 0, -460 },
		Lines = {
			"The Great Tree grows in the middle of the track, the Colossal Tree at its very end. Only the fastest can steal them!",
			"Carry it home through the Escape Arena without getting caught.",
			"If a guardian catches you, you are sent back to your barn.",
		},
	},
	Market = {
		Name = "Elf Ember",
		Look = "Elf",
		Pos = { -40, 0, 186 },
		Face = { 0, 0, 0 },
		Lines = {
			"Behind me is the Christmas Market and Tinsel Meadow.",
			"Find ornaments in the nests, grab one and run home to your barn. Guardians will chase you!",
			"Placed ornaments hatch into pets that earn Cash. Have a hot cocoa at the market for a speed boost!",
		},
	},
}
