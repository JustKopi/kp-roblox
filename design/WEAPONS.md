# Steal The XMas – Fegyverterv

2026-12-03 • Javaslat, nem implementáció • Magyar tervezői szöveg, angol játéknevek és UI.

## 1. Kiindulás és cél

Az aktív Rojo-fa a `default.project.json` szerint: `src/ReplicatedStorage/STXv2`, `src/ServerScriptService/STXv2`, `src/StarterPlayer/StarterPlayerScripts/STXv2Client`. A `src/v2/` másolat nem a cél. A tervhez elolvasott források: `GameConfig/Launchers.luau`, `MiniBosses.luau`, `Boss.luau`, szerver `Combat.luau`, valamint `design/ECONOMY_V3.md`; a profil/shop integrációt is ellenőriztem. Ez a feladat kizárólag két tervfájlt készít.

A mostani L1–L4: 10/18/32/55 sebzés, .8/.65/.5/.4 s cooldown, mindegyik 180 stud hatótáv és 180 stud/s lövedék. Egyetlen `profile.LauncherTier` adja a felszerelést. A szerver `Fire` akciója az irányt ellenőrzi, saját eredetet és sebzést választ, majd part nélküli lövedéket léptet; a kliens a `Shot` effektet rajzolja. A jelenlegi tényleges várakozás a konfigurált cooldown 95%-a; az új terv pontosan 100%-kal számol.

Fontos akadály: a `damageEntity` jelenlegi `BOSS.DamageCapPerHit=55` korlátja minden entitásra vonatkozik. Ezt a tervvel együtt kell lecserélni; különben az új nagy hógolyók erőtlenek maradnak. A mostani találatválasztás entitáslista-sorrend szerinti, falteszt nélkül; splash, ív, homing és átlövés még nincs bekötve.

Cél: az adott biome első fegyverével már legyőzhető mini-boss, második fegyverével kényelmesebb győzelem; B5-ben Krampus szólóban is verhető. A magasabb tier visszatérve látványosan erősebb. A forma mindenütt karácsonyi játék: hópumpa, bögre, ajándék, szán, hógömb. Nincs valós fegyver, tár, töltény, taktikai célzó vagy katonai hang.

## 2. Slotok, vásárlás, felszerelés

- 1 `Main` hóvető, 1 `Special` újratöltődő dobható eszköz, 1 `Ammo` recept. Minden megvett darab tartós tulajdon. A starter és az alap `Snow Fluff` ingyen jár; a Special eleinte üres.
- A hubban a meglévő launcher stand kap `Snow Workshop` feliratot és `Blasters`, `Snowballs`, `Specials` füleket. Kártyán név, angol leírás, szerep, sebzés/lövedék, lövedékszám, ciklus, DPS és követelmény látszik.
- Vásárlás: szerveresen igazolt standközelség legfeljebb 18 stud, aktuális Speed alapján elérhető `RequiredBiome`, aktuális Level és elég Cash együttesen kell. Nincs előző fegyver- vagy ammo-vásárlási kötelezettség. Cash csak egyszer vonható le; tulajdonlista és Cash egy tranzakció. Ismételt kérés már megvett darabnál nem fizet újra.
- A megvett fegyver és recept rebirth után használható marad, az Economy V3 launcher-szabályával egyezően. Biome és Level kizárólag új vásárlást korlátoz. A miniaréna belépése továbbra is az aktuális biome-jogot igényli; a megőrzött B5 fegyver nem nyit kaput és nem növeli a Speed-statot.
- Felszerelés csak a hubban, harcon kívül; mobilon egy nagy `Fire` és egy külön cooldown-gyűrűs `Throw` gomb. Charge fegyvernél nyomva tartás, teljes feltöltéskor automatikus lövés; korai elengedés megszakít, részsebzés nincs. Burst esetén egy nyomás a teljes sorozat.
- A main cooldown játékoshoz kötött és váltással nem törölhető. A két throwable közös Special cooldown-időpontot használ. Dobás 0.6 s közös támadászárat indít; folyamatban lévő töltés/sorozat közben nem indítható. Ugyanebben a zárban main lövés sem indulhat. Halál nem frissíti a cooldownokat, nincs ingyen dobás újraéledéssel.
- Nincs fizetős lőszer, elfogyó készlet, Robux-only fegyver, fizetős sebzésszorzó vagy PvP-sebzés. A gazdaság meglévő bevételi bónuszai vásárlást segíthetnek, közvetlen harci szorzót nem adnak.

## 3. Gazdasági illesztés

Referenciajövedelem B1–B5-ben rendre 3 / 36 / 480 / 5200 / 55000 Cash/s. A lenti megtakarítási idő `Price / Iref`, teljes elköltetlen referenciajövedelemmel; nem biome-feloldási idő, nem garantált farmidő. A lassú Speed-görbe változatlan. Az Economy V3 L2/L3/L4 20 000 / 1 000 000 / 30 000 000 árpontját W03/W05/W07 viszi tovább; ez a terv a launcher-kínálatot és szintkövetelményt felülírja, más gazdasági számot nem.

B3 első fegyvere Lv10, B4 első fegyvere Lv15: a régi Lv15/Lv28 követelmény helyett a biome-kapukhoz közelebb álló cél. Az Economy V3 XP-képletével Lv10=1575, Lv15=2975, Lv25=8100, Lv30=11600 XP. A 720 XP/óra aktív alap mellett B4 fegyvere kb. 4.13 órányi XP-nek felel meg, B5 első fegyvere 11.25 órának; további XP-források ezt segítik. A második B5 fegyver hosszabb távú opcionális cél.

| Id | Name | Biome / Level | Price (Cash) | Ref. megtakarítás (perc) |
| --- | --- | --- | --- | --- |
| W01 | Mitten Popper | B1 / 1 | 0 | 0.00 |
| W02 | Snow Scoop Slinger | B1 / 3 | 600 | 3.33 |
| W03 | Carol Cannon | B2 / 5 | 20000 | 9.26 |
| W04 | Candy Cane Chiller | B2 / 7 | 40000 | 18.52 |
| W05 | Frostpump Blaster | B3 / 10 | 1000000 | 34.72 |
| W06 | Cocoa Cloud Sprayer | B3 / 13 | 2000000 | 69.44 |
| W07 | Solstice Snowthrower | B4 / 15 | 30000000 | 96.15 |
| W08 | Elf Parcel Popper | B4 / 18 | 60000000 | 192.31 |
| W09 | Aurora Sleigh Bells | B5 / 25 | 350000000 | 106.06 |
| W10 | North Star Snowglobe | B5 / 30 | 700000000 | 212.12 |

Egy biome teljes kínálatának megvétele opcionális; az erősebb játékos átugorhat egy mellékágat. Az első bossfegyver ára nem feltételez bossfarmot. A B4 második fegyver 192.31, a B5 végső fegyver 212.12 perc referenciajövedelem: hosszú, de nem új Speed-időzár. A játék telemetriájával később külön mérendő a tényleges penjövedelem és az egyéb pénznyelők versenye.

## 4. Sebzésszabályok és DPS

`Damage` egy lövedék közvetlen találata. `CooldownSeconds` burst/rapid/lob/homing esetén lövéssorozat-kezdéstől a következő kezdésig számít; a burst .1 s-os köztes lövései ebbe beleférnek. Charge esetén cooldown csak a kilövés után indul, így `CycleSeconds = ChargeSeconds + CooldownSeconds`. Teljes töltés kötelező. `DPS = Damage × ProjectilesPerShot / CycleSeconds`.

Minden burst-lövedék ugyanabba az irányba indul, nincs véletlen szórás; három találat egy bossba megengedett. A splash közvetlen célpontja egyszer kap teljes sebzést, nem kap külön robbanási sebzést is. Más entitásoknál `Damage × (1 − .5 × distance / radius)` a középpont és a sugár széle között, azon túl nulla; fal takarja a robbanást. PierceCount a további külön célpontok száma: 1 = legfeljebb két külön célpont, egy célpont ugyanattól a lövedéktől egyszer sérül. Második találat is teljes sebzés, de ettől az egybossos DPS nem nő.

A hatótáv a bejárt pályahossz; ívlövésnél sem vízszintes távolság. A lob gyorsasága indulási sebesség; a megadott gravitációt a saját szerveres integrátor alkalmazza. A kliens az ívet előre rajzolja, a célzási asszisztens a megengedett dobási tartományt mutatja. A maximális hatótáv nem ígéret arra, hogy minden magasságban elérhető.

Homing: csak az induláskor, 120 studon belül, a célzási irányhoz képest legfeljebb 12° félkúpban, fal nélkül kiválasztott legközelebbi jogosult NPC-re zár. Fordulás legfeljebb 90°/s, új célra nem vált, elvesztett vagy takart cél után egyenesen repül. A 140 stud pályahosszt nem lépi túl; nem követ játékost és nem kerül falat.

Lassítás: minden mini-boss és Krampus legfeljebb 10%-ot, legfeljebb 2 s-ig kap; teljes fagyasztásra immunis. Csak helyváltoztató sebesség változik, az attack telegraph/cooldown nem. Minionon legfeljebb 40% slow, 0.6 s freeze; freeze vége után 4 s célpontszintű immunitás, külön játékos sem kerülheti meg. Slow-k nem adódnak össze: a legerősebb aktív hatás érvényes, saját lejáratokkal; friss találat frissítheti saját időtartamát. A Snowball receptek kizárólag sebzésszorzók, sem új splash, sem valódi fagyasztás nincs a nevük mögött.

| Id | Role | Damage × lövedék | CD (s) | Charge (s) | Ciklus (s) | Alap DPS | Biome-ban elérhető recepttel DPS |
| --- | --- | --- | --- | --- | --- | --- | --- |
| W01 | rapid | 10 × 1 | 0.8 | 0 | 0.8 | 12.5 | 13.75 |
| W02 | lob | 24 × 1 | 1.2 | 0 | 1.2 | 20 | 22 |
| W03 | burst | 18 × 3 | 1.2 | 0 | 1.2 | 45 | 54 |
| W04 | freeze-slow | 42 × 1 | 0.7 | 0 | 0.7 | 60 | 72 |
| W05 | splash | 125 × 1 | 1.25 | 0 | 1.25 | 100 | 125 |
| W06 | rapid | 30 × 1 | 0.25 | 0 | 0.25 | 120 | 150 |
| W07 | charge | 560 × 1 | 1.6 | 1.2 | 2.8 | 200 | 250 |
| W08 | homing | 144 × 1 | 0.6 | 0 | 0.6 | 240 | 300 |
| W09 | burst | 140 × 3 | 1.2 | 0 | 1.2 | 350 | 455 |
| W10 | charge | 1080 × 1 | 1.6 | 0.8 | 2.4 | 450 | 585 |

A receptes oszlop rendre A01/A02/A03/A03/A04 legjobb biome-recepttel számol; azonos biome-ban a recept saját Level-feltétele is teljesítendő. Nem automatikus ingyen bónusz. A lebegőpontos HP/sebzés megmarad, csak a UI kerekít. A02 például W03 lövedékét 21.6 HP-ra emeli, a teljes sorozat 64.8 HP. Közvetlenül legnagyobb legális main találat W10+A04: 1404 HP. A régi 55-ös globális cap helyett szerverből számolt config-határok és 1600 HP/lövedék biztonsági felső korlát kell; ez a jelenlegi legális találatokat nem csonkítja.

## 5. Részletes fegyverkatalógus

Közös art-szerződés: Roblox simulator stílus, nagy színes tömegek, puha hó, meleg krém/arany részletek, rövid vaskos markolat. Minden fegyver 3–5 stud hosszú a lokális Z-tengelyen; a negatív Z előre mutat, +Y felfelé. A JSON `Parts` 5–8 megnevezett eleme a pontos primitive terv: méret, RGB, anyag, helyi offset és fokban XYZ forgatás. A Cylinder saját hosszanti tengelye X; [0,90,0] a cső, [0,0,90] az álló bögre/talp. `CFrame.new(Offset) * CFrame.Angles(rad(X),rad(Y),rad(Z))`; a Size a forgatás előtti méret. A JSON csak Block/Ball/Cylinder/Wedge alakokat használ.

A builderek minden elemet a helyi Body-pivothoz hegesztenek, `CanCollide=false`, `Massless=true`; csak a kézhez rögzítő gyökér szükséges. A legelőrébb eső cső/lapátvégre számolt Muzzle attachment nem külön művészeti part. Éles perem helyett a mesh változat lekerekítést kap; nincs apró olvashatatlan dísz. A kézhelyzetet és kamera-kitakarást Studio-ban kell igazítani. A lövedék mérete kozmetikai; közös szerveres sweep-sugár .6 stud, a splash külön gameplay-sugár. A megadott trail mindegyik mainnél .15 s hosszú, rövid és olcsó.

### W01 — Mitten Popper

**Description:** `Tiny mittens. Mighty snow day.`  
**Role:** `rapid`. Damage **10** / lövedék; CooldownSeconds **0.8**; ProjectileSpeed **120** stud/s; Range **100** stud; ProjectilesPerShot **1**.  
**Extra:** Nincs extra hatás.  
**Vásárlás:** Price **0 Cash**, RequiredBiome **B1**, RequiredLevel **1**.  
**Lövedék:** RGB [238, 247, 255], 0.65 stud átmérő; `Soft white powder`.  
**Sound:** `Soft cork pop and one tiny jingle.`

**Art brief:** Zömök zöld játékpumpa, krémszínű széles csőszájjal. A barna markolat kesztyűs kézhez való, a felső hógömb puha hóadagoló. A kis arany gömb csengő, nem irányzék; nincsenek taktikai elemek. A pontosan megnevezett alkatrészek: `Body`, `Barrel`, `Grip`, `Tank`, `Ornament`; méreteik és helyzetük a JSON-ban.

### W02 — Snow Scoop Slinger

**Description:** `Scoop, plop, snowball bonk!`  
**Role:** `lob`. Damage **24** / lövedék; CooldownSeconds **1.2**; ProjectileSpeed **75** stud/s; Range **90** stud; ProjectilesPerShot **1**.  
**Extra:** `GravityStudsPerSecondSquared=35`  
**Vásárlás:** Price **600 Cash**, RequiredBiome **B1**, RequiredLevel **3**.  
**Lövedék:** RGB [238, 247, 255], 1 stud átmérő; `Powder dots`.  
**Sound:** `Wooden spring boing and a fluffy plop.`

**Art brief:** Piros, lapátszerű hógolyókanál szánkótalppal. A széles krémszínű Wedge lapát a kilépő vég, tetején külön fehér gyakorlóhógolyó. A két oldalsó talp és a hátsó zöld kar játékszert formáz; a lövedék ívben hagyja el a lapátot. A pontosan megnevezett alkatrészek: `Body`, `Scoop`, `Grip`, `RunnerL`, `RunnerR`, `Snow`; méreteik és helyzetük a JSON-ban.

### W03 — Carol Cannon

**Description:** `Three snow notes, one frosty chorus.`  
**Role:** `burst`. Damage **18** / lövedék; CooldownSeconds **1.2**; ProjectileSpeed **150** stud/s; Range **120** stud; ProjectilesPerShot **3**.  
**Extra:** `BurstIntervalSeconds=0.1`  
**Vásárlás:** Price **20000 Cash**, RequiredBiome **B2**, RequiredLevel **5**.  
**Lövedék:** RGB [238, 247, 255], 0.7 stud átmérő; `Red and cream music sparkles`.  
**Sound:** `Three ascending toy-organ pips.`

**Art brief:** Piros, hordó alakú játékorgonatest. Elöl három rövid krémcső egymás mellett; mindegyikből a sorozat egy hangja és egy hógolyó indul. Felül zöld hózsák, hátul arany felhúzókulcs. A három cső zárása lekerekített, nincs valós fegyverre utaló szerkezet. A pontosan megnevezett alkatrészek: `Body`, `BarrelL`, `BarrelC`, `BarrelR`, `Tank`, `Grip`, `Key`; méreteik és helyzetük a JSON-ban.

### W04 — Candy Cane Chiller

**Description:** `Minty snow with a slippery finish.`  
**Role:** `freeze-slow`. Damage **42** / lövedék; CooldownSeconds **0.7**; ProjectileSpeed **140** stud/s; Range **120** stud; ProjectilesPerShot **1**.  
**Extra:** `SlowPercent=25`, `SlowSeconds=2`  
**Vásárlás:** Price **40000 Cash**, RequiredBiome **B2**, RequiredLevel **7**.  
**Lövedék:** RGB [200, 255, 245], 0.8 stud átmérő; `Mint ribbon`.  
**Sound:** `Candy squeak and a glassy snow chime.`

**Art brief:** Fehér-piros cukorkás pumpa mentazöld tartállyal. A hosszú, vastag fehér csövön két piros gyűrű jelzi a cukorpálca mintát; a hátsó piros gömb és a rövid fehér nyak kampót idéz. A markolat krémszínű, a test puha édességdoboz. A pontosan megnevezett alkatrészek: `Body`, `Barrel`, `StripeA`, `StripeB`, `Tank`, `Grip`, `HookNeck`, `HookTip`; méreteik és helyzetük a JSON-ban.

### W05 — Frostpump Blaster

**Description:** `One big snow puff. Everybody chills.`  
**Role:** `splash`. Damage **125** / lövedék; CooldownSeconds **1.25**; ProjectileSpeed **115** stud/s; Range **130** stud; ProjectilesPerShot **1**.  
**Extra:** `SplashRadius=8`, `SplashEdgeDamageMultiplier=0.5`  
**Vásárlás:** Price **1000000 Cash**, RequiredBiome **B3**, RequiredLevel **10**.  
**Lövedék:** RGB [100, 207, 239], 1.15 stud átmérő; `Blue powder fan`.  
**Sound:** `Rubber pump thump and a soft snow poof.`

**Art brief:** Jégkék gömbölyű pumpatest, elöl kiszélesedő krém harangszáj. Felül fehér hótartály, hátul két rózsaszín pumpagomb. Az alacsony barna fogó és a testes cső rajzfilmszerű hógépet ad; a kék oldalgömb dísz, nem töltény. A pontosan megnevezett alkatrészek: `Body`, `Barrel`, `Tank`, `Grip`, `PumpL`, `PumpR`, `Badge`; méreteik és helyzetük a JSON-ban.

### W06 — Cocoa Cloud Sprayer

**Description:** `Marshmallow snow, extra fluffy.`  
**Role:** `rapid`. Damage **30** / lövedék; CooldownSeconds **0.25**; ProjectileSpeed **160** stud/s; Range **115** stud; ProjectilesPerShot **1**.  
**Extra:** Nincs extra hatás.  
**Vásárlás:** Price **2000000 Cash**, RequiredBiome **B3**, RequiredLevel **13**.  
**Lövedék:** RGB [255, 235, 201], 0.6 stud átmérő; `Cream steam curls`.  
**Sound:** `Quiet whipped-cream puffs; alternate two pitches.`

**Art brief:** Melegbarna kakaósbögre-test rövid krémszínű kifolyóval. A rózsaszín tetőn két fehér mályvacukorgömb ül. Oldalt két krém elem alkotja a nagy bögrefület, amely a fogantyú is. A nyílás hógolyót fúj, a kakaós gőz csak kozmetika. A pontosan megnevezett alkatrészek: `Body`, `Barrel`, `Lid`, `MallowL`, `MallowR`, `HandleTop`, `HandleSide`, `Grip`; méreteik és helyzetük a JSON-ban.

### W07 — Solstice Snowthrower

**Description:** `Wind up a little winter wonder.`  
**Role:** `charge`. Damage **560** / lövedék; CooldownSeconds **1.6**; ProjectileSpeed **190** stud/s; Range **160** stud; ProjectilesPerShot **1**.  
**Extra:** `PierceCount=1`, `ChargeSeconds=1.2`  
**Vásárlás:** Price **30000000 Cash**, RequiredBiome **B4**, RequiredLevel **15**.  
**Lövedék:** RGB [180, 155, 242], 1.25 stud átmérő; `Lavender comet with gold flecks`.  
**Sound:** `Rising music-box note, then a soft bass bell.`

**Art brief:** Lila ovális zenegép hosszú arany keretű jégcsővel. A hátsó fehér hóüst és a felső arany napgömb töltés közben pulzál. Az oldalsó krém felhúzókar és a lila talp mechanikus karácsonyi játékot idéz. Átlövéskor a hóüst fénye egyszer villan. A pontosan megnevezett alkatrészek: `Body`, `Barrel`, `Muzzle`, `Tank`, `Ornament`, `Grip`, `Key`; méreteik és helyzetük a JSON-ban.

### W08 — Elf Parcel Popper

**Description:** `Special delivery: snow, snow, snow!`  
**Role:** `homing`. Damage **144** / lövedék; CooldownSeconds **0.6**; ProjectileSpeed **130** stud/s; Range **140** stud; ProjectilesPerShot **1**.  
**Extra:** `HomingAcquireRange=120`, `HomingConeDegrees=12`, `HomingTurnDegreesPerSecond=90`  
**Vásárlás:** Price **60000000 Cash**, RequiredBiome **B4**, RequiredLevel **18**.  
**Lövedék:** RGB [170, 255, 190], 0.85 stud átmérő; `Green ribbon and parcel sparkles`.  
**Sound:** `Toy conveyor tick and a cheerful bell ding.`

**Art brief:** Zöld ajándékdoboz piros keresztpánttal; a széles krém kézbesítőcsőből gömbölyű csomaghó repül. A tetején két arany gömb alkot masnit, hátul fehér hóadagoló. A barna alsó fogó rövid, a doboz sarkai a végső meshben lekerekítettek. A pontosan megnevezett alkatrészek: `Body`, `RibbonH`, `RibbonV`, `Barrel`, `BowL`, `BowR`, `Tank`, `Grip`; méreteik és helyzetük a JSON-ban.

### W09 — Aurora Sleigh Bells

**Description:** `Ring in a three-snowball blizzard.`  
**Role:** `burst`. Damage **140** / lövedék; CooldownSeconds **1.2**; ProjectileSpeed **200** stud/s; Range **170** stud; ProjectilesPerShot **3**.  
**Extra:** `BurstIntervalSeconds=0.1`  
**Vásárlás:** Price **350000000 Cash**, RequiredBiome **B5**, RequiredLevel **25**.  
**Lövedék:** RGB [150, 255, 235], 1 stud átmérő; `Mint and lavender aurora streak`.  
**Sound:** `Three warm sleigh-bell notes; no metallic weapon crack.`

**Art brief:** Türkiz-lila miniszán mint hóvető, két arany talppal és elöl három krémszínű haranggal. A hógolyók a harangokból egymás után indulnak. A fehér hózsák és a piros fogó meleg kontraszt; az egész sziluett játékbolti szánkó, nem gépfegyver. A pontosan megnevezett alkatrészek: `Body`, `RunnerL`, `RunnerR`, `BellL`, `BellC`, `BellR`, `Tank`, `Grip`; méreteik és helyzetük a JSON-ban.

### W10 — North Star Snowglobe

**Description:** `Shake up winter. Send a snowstorm.`  
**Role:** `charge`. Damage **1080** / lövedék; CooldownSeconds **1.6**; ProjectileSpeed **170** stud/s; Range **180** stud; ProjectilesPerShot **1**.  
**Extra:** `SplashRadius=10`, `ChargeSeconds=0.8`, `SplashEdgeDamageMultiplier=0.5`  
**Vásárlás:** Price **700000000 Cash**, RequiredBiome **B5**, RequiredLevel **30**.  
**Lövedék:** RGB [220, 235, 255], 1.6 stud átmérő; `White comet with tiny gold stars`.  
**Sound:** `Snowglobe shimmer, toy chime crescendo, then a pillow-soft boom.`

**Art brief:** Kézben tartható hatalmas hógömb széles lila talpon. A fehér gömb előtt arany gyűrűs jégcső, belül türkiz gömb jelzi az északi fényt; a tetején arany Wedge csillagék. A két barna alsó fogó kétkezes hógömbjátékot ad. A primitive változat opak, a végleges mesh áttetsző héjat kaphat, de a körvonal mobilon is maradjon olvasható. A pontosan megnevezett alkatrészek: `Body`, `Base`, `Barrel`, `Muzzle`, `Core`, `Star`, `GripL`, `GripR`; méreteik és helyzetük a JSON-ban.

## 6. Hóreceptek és dobható eszközök

Az alap `Snow Fluff` nem vásárolt upgrade: 1× sebzés, fehér hógolyó, ingyen és korlátlanul. Négy fizethető recept közül pontosan egy aktív; **lecserélik**, nem szorozzák egymást. Bármely mainnel kompatibilisek, minden burst-lövedékre és splash-sebzésre ugyanaz az egy szorzó kerül. Meglévő weapon special paramétereket nem változtatnak. A recept megvett, választható megjelenését is megőrizzük; ritkább receptet nem kötelező használni.

A receptek JSON-jában a Damage/CD/speed/range és diameter 0 azt jelenti: a main értékét örökli, nincs önálló lövedék vagy tűzciklus. RGB/trail/hang a main vizuális színezését és találati díszét cseréli, main átmérő és .15 s trail-élettartam marad. Egyik recept sem növeli a projectile countot, slow-t vagy fagyasztást. A `Peppermint Burst` név kozmetikai, nem extra sebzésprocc.

Mindkét dobható eszköz tartós, korlátlanul újrahasználható feloldás; használatkor nem veszít Cash-t. Csak egyik lehet Special sloton. A receptek ezeket nem erősítik. Ívben repülnek, az első fal/NPC/talajérintéskor egyszer robbannak, maradék hatótáv végén hatás nélkül eltűnnek; nincs fuse vagy talajon maradó tick. Célpont közvetlen találata teljes Damage, splash ugyanazzal a lineáris 100→50% szabállyal. Nincs játékossebzés.

| Id / Name | Típus | Damage / szorzó | CD (s) | Speed / Range | Price | Biome / Level |
| --- | --- | --- | --- | --- | --- | --- |
| A01 / Packed Snowball | Tartós recept | 1.1× | 0 | 0 / 0 | 180 | B1 / 2 |
| A02 / Ice Core | Tartós recept | 1.2× | 0 | 0 / 0 | 7000 | B2 / 5 |
| A03 / Peppermint Burst | Tartós recept | 1.25× | 0 | 0 / 0 | 240000 | B3 / 10 |
| A04 / Starlight Snow | Tartós recept | 1.3× | 0 | 0 / 0 | 33000000 | B5 / 25 |
| S01 / Cocoa Bomb | Tartós dobható | 120 | 12 | 65 / 80 | 360000 | B3 / 10 |
| S02 / Frosty Present | Tartós dobható | 600 | 15 | 70 / 90 | 22000000 | B5 / 25 |

- **A01 — Packed Snowball:** `A snug squeeze for a stronger snowball.` Szín RGB [238, 247, 255], trail `Dense powder`, hang `Soft crunchy pop.`. Referencia-megtakarítás: 1.00 perc.

- **A02 — Ice Core:** `A little icy heart, a bigger snowy bonk.` Szín RGB [100, 207, 239], trail `Blue glints`, hang `Tiny ice chink.`. Referencia-megtakarítás: 3.24 perc.

- **A03 — Peppermint Burst:** `Mint swirls make every snowball merrier.` Szín RGB [255, 155, 190], trail `Peppermint sparks`, hang `Candy tick.`. Referencia-megtakarítás: 8.33 perc.

- **A04 — Starlight Snow:** `A pinch of North Star sparkle.` Szín RGB [255, 245, 190], trail `Gold star dust`, hang `Quiet star twinkle.`. Referencia-megtakarítás: 10.00 perc.

- **S01 — Cocoa Bomb:** `A marshmallow snow cloud for a crowded party.` Szín RGB [255, 235, 201], trail `Cream steam`, hang `Mug clink and fluffy poof.`. Referencia-megtakarítás: 12.50 perc.

- **S02 — Frosty Present:** `Unwrap a snowy surprise. No receipt needed.` Szín RGB [100, 207, 239], trail `Blue ribbon`, hang `Wrapping-paper rustle and toy-bell poof.`. Referencia-megtakarítás: 6.67 perc.

S01: SplashRadius=10, szélen .5× sebzés, gravitáció 35 stud/s², 1.4 stud krémszínű mályvacukor-hógömb; barna bögreikon, nem forró sérülés. S02: SplashRadius=12, szélen .5× sebzés, gravitáció 35 stud/s², 1.5 stud kék gömb `Blue ribbon` kék szalaggal; a shopikon kék ajándékdoboz. SlowPercent=40, SlowSeconds=3, FreezeSeconds=.6; a bosskorlát ezt 10%/2 s slow-ra és 0 s freeze-re csökkenti. Mindkettő .15 s trail és .6 s main lock.

A S01 névleges külön DPS-e 120/12=10, S02-é 600/15=40, de ezeket nem szabad egyszerűen a main DPS-hez adni: a .6 s támadászár lövéseket késleltethet. Akkor éri meg dobni, amikor a main cooldown tart vagy több minion összeáll. A Special nem kötelező bosskulcs.

## 7. Boss HP és olcsó counter-play

Az összes mini-boss meglévő 180 s timeoutja és 0 HP/extra játékos skálázása marad. Az egyedüli és négyfős HP tehát azonos. Krampus megtartja a 300 s időablakot, 1–8 játékost, induláskor rögzített létszámot és a late-join HP-skálázás hiányát; HP=`30000+15000×(n−1)`. Csak élő, jogosult arénarésztvevőt számoljunk, nézőt/halottat ne. A négyfős boss 75000, a nyolcfős 135000 HP; ezért a 4 player TTK nem a solo negyede. Kilépéskor sem csökken HP.

| Boss | Biome | Régi HP (1 / 4 player) | Új HP (1 / 4 player) | HP/extra régi → új | Timeout (s) |
| --- | --- | --- | --- | --- | --- |
| Hollow Drum Nutcracker | B2 | 900 / 900 | 2400 / 2400 | 0 → 0 | 180 |
| Lantern Snow Golem | B3 | 1800 / 1800 | 6000 / 6000 | 0 → 0 | 180 |
| Frostmitt Yeti | B4 | 3600 / 3600 | 14000 / 14000 | 0 → 0 | 180 |
| Gingerclock Brute | B5 | 6000 / 6000 | 26000 / 26000 | 0 → 0 | 180 |
| Krampus | B1-től közös raid | 3000 / 7500 | 30000 / 75000 | 1500 → 15000 | 300 |

Az adott biome első/második fegyverével a mini-boss alap idealizált szólóideje: B2 53.3/40 s, B3 60/50 s, B4 70/58.3 s, B5 74.3/57.8 s. Ez már elég hosszú a telegraph olvasására, de nem tiszta HP-szivacs. Krampus W09/W10 esetén 85.7/66.7 s szóló, négyfős azonos csapatnál 53.6/41.7 s. A04-gyel ezek /1.3; 70% tényleges harci aktivitással /(.7×1.3), így W10 Krampus kb. 73.3 s szóló, 45.8 s négyfős. B1 szóló Krampus tudatosan nem reális, de kezdő csapathoz csatlakozhat; a raid panel ezt előre jelzi.

Counter-play első kiadásban kizárólag olcsó, meglévő eseményekből:

- Nutcracker: meglévő Stomp után a `DrumHat` villanjon krémszínre 1 s-ig, `Snow time!` jelzés. Ez célzási jelzés, nincs új hitbox vagy sebzésszorzó.
- Golem: meglévő Line célzása a telegraph indulási pozícióját követi; `LanternCore` pulzus és `Step aside, then throw!` jelzés mutatja az oldallépést. Nem kerül új mozgásállapot az AI-ba.
- Yeti: a két `Mitten` meglévő díszén felváltva csillanás a támadási szünet alatt; `Charge between stomps!`. A charge kockázata maga az 1.2 s töltés, nincs animációhoz kötött bónusz.
- Brute: `ClockFace` rövid világítása a meglévő AttackGap alatt, `Watch the clock!`; kizárólag szín/tween és hang.
- Krampus: a meglévő 50% HP-s második fázis és .8 cooldownszorzó marad; `Krampus is getting grumpy!`. A meglévő Coalcap csoportot a splash és az átlövés takarítja, a 60 HP-s miniont az alacsonyabb szintű résztvevő is segíthet legyőzni. Nincs új pajzs, immunfázis vagy kötelező fegyvertípus.

Ezek a vizuális „weak spot” jelzések nem módosítják a lenti DPS-t; külön sérülő részeket vagy többszörözőket az első kiadás nem kér. Ha később valódi weak spot készül, a TTK-t újra kell számolni.

A loot gazdasági szabályait az ECONOMY_V3.md adja: Krampus E26 csak B5-nek, alatta saját biome első eggje; mini részvételhez biome-jog; cash-clamp és tartós jutalom-cooldown kell. A HP-emelés nem emelheti automatikusan a cash/damage kifizetést a V3 cap fölé. Contribution csak tényleges levont HP-t számolhat: `actual=min(HPBefore,validatedDamage)`. Overkill és ugyanazon robbanás duplatalálata nem termelhet jutalmat; a minion nem ad boss-damage contributiont. A meglévő minimum/fraction feltételek maradnak, közvetlen boss-találat nélkül nincs reward. Vegyes erősségű csapat hozzájárulási arányát külön kell mérni.

## 8. TTK minden tierrel, minden bossra

Az értékek **folyamatos DPS-ből számolt idealizált harci másodpercek**, egy tizedesre kerekítve: `HP(n)/(n×BaseDPS)`. Egy cella **solo / 4 player**. Mind a négy játékos ugyanazt a fegyvert használja, alap Snow Fluff recepttel; minden lövedék talál, minden ciklus teljesül, nincs dobás, weak spot vagy más bónusz. A töltés a DPS-ben benne van. Az első lövés időpontja, egész lövésszám, burst-időzítés, utazás, dodging, célvesztés és újraéledés nincs külön szimulálva: ez összehasonlító mérce, nem pontos ölési idő. Vegyes csapatnál a nevező az egyéni DPS-ek összege, Krampus HP a rögzített induló teljes létszámhoz tartozik.

A `†` az adott boss timeoutjánál hosszabb, tehát a modell szerint sikertelen kísérlet. A határon levő eredmény nem biztos győzelem. A mini-bossokhoz a megfelelő biome-jog ettől függetlenül kell; az alacsony tier sorai diagnosztikai összehasonlítások, nem új belépési jogosultságok.

| Tier / fegyver | Hollow Drum Nutcracker | Lantern Snow Golem | Frostmitt Yeti | Gingerclock Brute | Krampus |
| --- | --- | --- | --- | --- | --- |
| W01 Mitten Popper | 192.0† / 48.0 | 480.0† / 120.0 | 1120.0† / 280.0† | 2080.0† / 520.0† | 2400.0† / 1500.0† |
| W02 Snow Scoop Slinger | 120.0 / 30.0 | 300.0† / 75.0 | 700.0† / 175.0 | 1300.0† / 325.0† | 1500.0† / 937.5† |
| W03 Carol Cannon | 53.3 / 13.3 | 133.3 / 33.3 | 311.1† / 77.8 | 577.8† / 144.4 | 666.7† / 416.7† |
| W04 Candy Cane Chiller | 40.0 / 10.0 | 100.0 / 25.0 | 233.3† / 58.3 | 433.3† / 108.3 | 500.0† / 312.5† |
| W05 Frostpump Blaster | 24.0 / 6.0 | 60.0 / 15.0 | 140.0 / 35.0 | 260.0† / 65.0 | 300.0 / 187.5 |
| W06 Cocoa Cloud Sprayer | 20.0 / 5.0 | 50.0 / 12.5 | 116.7 / 29.2 | 216.7† / 54.2 | 250.0 / 156.2 |
| W07 Solstice Snowthrower | 12.0 / 3.0 | 30.0 / 7.5 | 70.0 / 17.5 | 130.0 / 32.5 | 150.0 / 93.8 |
| W08 Elf Parcel Popper | 10.0 / 2.5 | 25.0 / 6.2 | 58.3 / 14.6 | 108.3 / 27.1 | 125.0 / 78.1 |
| W09 Aurora Sleigh Bells | 6.9 / 1.7 | 17.1 / 4.3 | 40.0 / 10.0 | 74.3 / 18.6 | 85.7 / 53.6 |
| W10 North Star Snowglobe | 5.3 / 1.3 | 13.3 / 3.3 | 31.1 / 7.8 | 57.8 / 14.4 | 66.7 / 41.7 |

Más aktív recept esetén mindkét időt el kell osztani a recept szorzójával; többjátékosnál csak akkor, ha mindegyik játékos azt használja. Tervezési valóságellenőrzés: 70% találat×aktivitás esetén alap TTK/.7. A W03 Nutcracker 76.2 s, W05 Golem 85.7 s, W07 Yeti 100 s, W09 Brute 106.1 s, W09 Krampus 122.4 s alaprecepttel is timeouton belül van. A 70% feltételezés célérték, nem mért játékosadat.

## 9. Mini-boss HP-sáv láthatósága

A meglévő mini Billboard már MaxDistance=80 és AlwaysOnTop=false; ezt meg kell tartani, a távolsági harci HUD-ra is ki kell terjeszteni. **Távolról soha ne jelenjen meg HP-sáv**, még aktív másik csapat harcánál sem.

Kliensenként engedélyezett, ha a boss él, a játékos él, rendelkezik a biome-joggal, és (a vízszintes root→boss távolság legfeljebb 70 stud, VAGY az utolsó 8 s-ban ténylegesen sebzett és legfeljebb 80 studra van). Egyszer bekapcsolt sáv 80 studig maradhat; a 70/80 hiszterézis megszünteti a villogást. A 80 stud abszolút felső korlát az aktív harcosra is vonatkozik. Billboard.MaxDistance=80 a kameratávolságot is korlátozza. AlwaysOnTop=false; külön HUD-sávhoz kamera→boss LOS-teszt kell, hogy hegy/fal mögött se legyen távoli HP-felirat.

Halál, reset, boss-despawn, zónaváltás és kijelölt cél cseréje azonnal elrejti a sávot és törli a recent-hit állapotot. Ha több mini látszik, legfeljebb a legutóbb eltalált közeli, különben a legközelebbi boss kap képernyő-HUD-ot; a világban csak a szabálynak megfelelő billboardok. Távoli bosslétezést külön ikon jelezhet HP nélkül. Krampus külön raid HUD-ja is csak arénában, élő résztvevőnek, legfeljebb 150 studra jelenhet meg; globális spawn announcement HP nélkül maradhat.

## 10. Angol UI-szerződés

| Kulcs | String |
| --- | --- |
| ShopTitle | Snow Workshop |
| BlastersTab | Blasters |
| AmmoTab | Snowballs |
| SpecialTab | Specials |
| Buy | Buy for {cash} Cash |
| Owned | Owned |
| Equip | Equip |
| Equipped | Equipped |
| Requirements | Requires Biome {biome} · Level {level} |
| Damage | {damage} damage per snowball |
| DPS | {dps} single-target DPS |
| Cycle | {seconds}s full cycle |
| Burst | {count} snowballs per burst |
| AmmoInfo | Permanent recipe. Unlimited snowballs. |
| ThrowableInfo | Permanent unlock. Recharges after use. |
| AmmoReplace | Replaces your active snowball recipe. Bonuses do not stack. |
| CashError | Not enough Cash. |
| BiomeError | Reach Biome {biome} to buy this. |
| LevelError | Reach Level {level} to buy this. |
| HubEquip | Visit the hub to change your loadout. |
| ShopRange | Move closer to the Snow Workshop. |
| Cooldown | Ready in {seconds}s |
| Charge | Hold to charge |
| Fire | Fire |
| Throw | Throw |
| SpecialEmpty | No special equipped |
| RaidWarning | Team challenge. Higher-tier blasters recommended. |
| Migration | Your snow blasters are safe. Visit the Snow Workshop to see your collection. |

A DPS felirat az aktuális main+recept egycélpontos értékét mutatja; a burstet és töltést beleszámolja, a dobást nem. A speciális szabályok tooltipben angolul: `Bosses resist slows and cannot be frozen.`, `Splash hits each target once.`, `Charge time is included in DPS.`

## 11. Programozói megvalósítási lista

Az alábbiak javasolt változtatások, ebben a feladatban nem történtek meg. A JSON nem automatikusan betöltött Roblox-konfig; programozói import/konverzió szükséges.

### Config és modellek

- [ ] `GameConfig/Weapons.luau`, `Snowballs.luau` új, ID-alapú táblák a JSON alapján; `GameConfig/init.luau` require/lookup és közös `WeaponStats`, `AttackCycle`, `BossHP` szerződés. Ne maradjon két eltérő balanszforrás. A `Launchers.luau` legfeljebb átmeneti legacy adapter; a régi és új shop ne tudjon egyszerre terhelni.
- [ ] `MiniBosses.luau`, `Boss.luau` HP és a `Config.KrampusHP` képlete a 7. fejezet szerint; régi globális 55 cap kiváltása. Fight timeout, támadási alapértékek, jutalomszorzók nem változnak ettől a specifikációtól.
- [ ] Primitive builder a JSON `Parts` szerződésére; szabályos Cylinder-elforgatás, Body-pivot, Muzzle attachment, hand weld. Modellek importjakor ugyanazok az Id-k és skála. A `Recipe`→`Parts` átnevezéshez adapter kell, nem elég a mezőnév cseréje a configban. Artban a Trail/RGB/fény csak kozmetika.

### Szerver és hálózat

- [ ] `Combat.luau`: a `Fire` továbbra is a meglévő Core action remote-on érkezik; `Dir` finite XYZ, érvényes hossz, élő humanoid, zóna és tulajdon ellenőrzés. A kliens csak szándékot küld, sebzést, cooldown-t, origint és céltalálatot nem. A szerver az equipped ID-ból számol. A korábbi *.95 cooldown-kedvezmény törlendő; a szerver fogadási idő a mérce.
- [ ] Javasolt új akciók: `ChargeStart`, `ChargeCancel`, `ThrowSpecial`, `BuyWeapon`, `BuySnowball`, `EquipWeapon`, `EquipSnowball`, `EquipSpecial`; mezőtípus és rate-limit a Core routerben. Charge teljes idejét a szerver méri, nem a kliens timestampje. Burst ütemezés csak egy elfogadott támadásból indul, halál/zónakilépés megszakítja. Visszautasított vagy pool-limit miatt el nem indított támadás ne fogyasszon cooldown-t; elfogadás és slotfoglalás atomikusan történjen.
- [ ] Legközelebbi swept hit a szegmensen; falraycast és NPC-találat sorrendje a távolság alapján. Splash LOS és target-dedupe, pierce célpontonkénti halmaz, homing kúp/LOS/fordulókorlát, lob szerveres gravitáció; egységes .6 stud direkt sweep. Térképfal/másik biome elválasztása ne legyen átlőhető.
- [ ] A `Shot` payload kapjon `WeaponId`, `AmmoId`, `AttackId`, `ProjectileIndex`, induló sebesség, Gravity, Charge/Splash vizuális adatot és célkövetési frissítést. Az existing `Tier` csak átmeneti visszafelé kompatibilis mező; a kliens ne döntse el a sebzést. Egy `AttackId` egy elfogadott támadás, impact duplikáció nem sebezhet újra.
- [ ] 16 aktív player-lövedék/fő, 128/szerver; a teljes burstnek előre helyet kell foglalni. A leghosszabb lobnál max. 6 s életidő is kell megakadás ellen; szerveres target/path számítás, VFX pool mobilon. A jelenlegi 8-as cap és lassú új lövedékek együtt tűzsebességet csonkíthatnának. A játékosonkénti rolling 10 s sebzésbiztonsági budget a felszerelt config szerinti elfogadott támadásokból képződjön, a töltést és burstöt ismerve; ne egy általános DPS-cap vágja le a legális pillanatnyi burstöt. A 1600-as per-projectile korlát csak végső védőháló, nem kliensjogosultság.
- [ ] Szerveres slow/freeze lejáratok, boss immunitás és minionon közös freeze-immunitás; a MoveSpeed visszaállítása reset/death/despawn során. Nem szabad az NPC alaptempóját végleg felülírni.
- [ ] Contribution a tényleges HP-veszteségből, overkill nélkül; közvetlen+splash ne duplázzon. Economy V3 reward-clamp, biome szerinti egg és tartós cooldown külön integrációs feltétel; nagyobb HP nem lehet pénzfarm.

### Shop, equip, mentés és migráció

- [ ] `Shop.luau`: a soron következő Launcher vásárlása helyett ID-katalógus, tulajdon és szerveres standközelség. `RequiredBiome` aktuális Speed-alapú access legyen, ne legnagyobb valaha látott biome. A migrációs ajándék kivétel, nem normál vásárlás. Nincs automatikus eladás, árkülönbözet vagy respec-díj.
- [ ] `Profiles.luau` default/reconcile/serialize és `Persistence.ProfileFields`: `WeaponDataVersion=1`, `OwnedWeaponIds` set, `EquippedWeaponId`, `OwnedSnowballIds` set, `EquippedSnowballId` (alap `SnowFluff`), `OwnedSpecialIds` set, `EquippedSpecialId` (üres). A jelenlegi profiltábla schema/economy verziójával közös migráció, nem külön store és nem visszafelé verzióírás.
- [ ] Egyszeri LauncherTier-mapping: L1→W01, L2→W03, L3→W05, L4→W07. A régi tierig az összes régi főág megfelelő új darabját grantoljuk (pl. L3: W01+W03+W05), az aktuális megfelelőt equipeljük. A mellékágak W02/W04/W06/W08 és B5 darabok nem járnak automatikusan. Hiányzó/hibás/nem egész LauncherTier→1, 1–4 fölötti egész clamp; meglévő érvényes új tulajdont nem törlünk. A régi lista lineáris vásárlásából adódó jogokat megőrizzük, új szint/biome feltételt nem kérünk visszamenőleg.
- [ ] A marker és az új tulajdonlista ugyanabban a lease-elt profilmentésben rögzüljön. Ismételt migráció nem ad pénzt vagy duplikált tárgyat. Sikertelen load/mentés nem írhat alapértéket a mentésre. A `LauncherTier` egy átmeneti kiadáson át legacy mezőként olvasható, de új rendszer mellett nem irányít equipet/vásárlást; régi szerververzió ne írhassa vissza az új tulajdont. A monetization/receipt rekordok nem érintettek.
- [ ] Rebirth megtartja az összes tulajdont és equipped mezőt; XP/Speed reset nem szereli le. A main/special cooldownokat sessionben halál/equip nem törli; tartós UTC `MainReadyAt` és `SpecialReadyAt` mező őrizze a rejoinon át is hátralévő várakozást, ezeket a serializer is vegye fel. Az aktuális szerver sessionben monoton időt használjunk, perzisztenciához szerveres UTC-re konvertálva. Charge/burst állapot nem menthető át, és a már elfogadott ciklus várakozását megszakítás nem törli.
- [ ] `Main.server.luau` snapshot: katalógusverzió, owned/equipped ID-k, számított sebzés/DPS, követelmények és special ready-at. `ClientUI.luau` shopfülek, `Main.client.luau` új akciók/equip, kliens `Shot` renderer ID-térkép. A HUD a szerver által elfogadott equipped állapotot rajzolja, mobilon 48 px célpontok és görgethető kártyák.
- [ ] Lokális HP-sáv visibility controller a 9. fejezet szabályával, Billboard maxdistance/occlusion és raid HUD külön ellenőrzéssel; távoli snapshot BossHP önmagában nem kapcsolhat HUD-ot.

### Elfogadási ellenőrzés a későbbi implementációhoz

- [ ] Friss profil és L1–L4 migráció, újrafuttatott migráció, sérült ID, savehiba, egyidejű duplavétel, rejoin cooldown, rebirth; Cash/tulajdon együtt marad.
- [ ] Spam Fire/Charge/Throw, NaN/Inf vektor, halott vagy zónán kívüli játékos, fegyverváltás, közbeeső fal, burst megszakítás, target-dedupe, pool telítettség. Az elfogadott lövésszám és HP-veszteség azonos a szerverloggal.
- [ ] Minden fegyver egy álló célon, charge/burst időzítéssel, maximum recepttel; közeli/távoli és mozgó cél; splash széle, pierce két cél, homing takarás, minionon freeze-immunitás. A névleges DPS-t több teljes cikluson mérjük; nem az első lövés pillanatából.
- [ ] Solo és 4-player minden boss, 8-player Krampus teljes snapshot-HP; vegyes tier, későn csatlakozó és kilépő játékos contribution/loot. 70% uptime modell és valódi dodge-idők külön rögzítve.
- [ ] Mobil/PC 69/70/79/80/81 stud környékén, fal mögött, halál/reset/zónaváltás, távoli másik csapat harca: sáv nem marad kint. Közelre visszatérve helyes aktuális HP.

## 12. Átadási állapot

A két fájl számai ugyanabból az adathalmazból készültek; a JSON tartalmazza a 100 boss/fegyver/létszám TTK-adatot és a primitive alkatrészeket is. A tervezési számítások és a JSON szerkezete ellenőrizve. Roblox Studio, valódi harci időmérés, meshimport, mobil teljesítménymérés és migrációteszt nem történt. A jelenlegi forrásban lévő meglévő helyi módosítások nem részei ennek a feladatnak. A megvalósításhoz a fenti programozói lista végrehajtandó.
