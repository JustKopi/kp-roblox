# Steal The XMas – Progression V4

2026-12-04. Tervezési átadás a tulajdonosi brief 2., 5., 6., 7., 8. és 9.1. pontjához. A számok új célkonfigurációt jelentenek, nem megvalósított működést. A gépi szerződés: [progression_v4.json](progression_v4.json). A szöveg magyar; a játékosnak megjelenő nevek és idézett feliratok angolok. Egyetlen `src/` fájl módosítása sem része ennek a munkának.

## 1. Ellenőrzött kiindulás

A forráspillanatkép olvasása a párhuzamos implementáció előtt történt; későbbi Claude-módosítás felülírhatja az alábbi jelenállapotot. Elsődleges a Rojo `default.project.json` által szinkronizált STXv2 fa. A GDD_v2 régi számokat is tartalmaz; ütközésnél az itt hivatkozott valódi konfigurációból indultam ki.

| Tényleges adat | Forrás |
| --- | --- |
| 5 biom, mindegyikben 4 publikus fészek, összesen 20; Z=200–5200, szélesség 480 | `GameConfig/init.luau:156–290`, teljes út: `src/ReplicatedStorage/STXv2/GameConfig/` |
| B1/B2/B3/B4/B5 Speed: 0 / 400 / 2000 / 6000 / 14000 | ugyanott `Biomes` |
| Speed cap 20000; walk=22+min(130,1.3√S), maximum 152; hordás ×0.85, Large ×0.98, Giant ×0.95 | `GameConfig/init.luau:61–87`, `Sizes`, `WalkSpeed:1167`; szerver `Speed.luau:55–107` |
| G1–G5: 18 / 27 / 42 / 60 / 78 stud/s; aggro 38; konfigurált catch 4, ténylegesen 4+2.5=6.5; indulási késés 1.5 s | `Guardians.luau` konfiguráció; szerver `Guardians.luau:116–120,155–162` |
| Konfig leash=6000 és warning=1.2; a szerver üldözése 120 s és Z<200 alapján fordul vissza, nem olvassa a leash-t | szerver `Guardians.luau:108–125` |
| 3 kezdő slot, maximum 12; 1–3 hatcher; 4×3 slotrács; pajta 100×88 | `GameConfig/init.luau` Base; `Map.luau:856`; szerver `Barn.luau:8–15`, `World.luau:139–235` |
| 5 rebirth, mindegyikhez 14000 Speed; szint 25/30/35/40/45; Cash 50M/150M/450M/1.35B/4B; körönként 12/16/20/24/30 online óra és 20/30/40/50/60 hatch | `GameConfig/init.luau:783–800` |
| Rebirth income +15%, training +10%, mindkettő r5-ig; Cash50, Speed0, XP0 reset; pet/upgrade megmarad, extra slot nincs | ugyanott és `PetIncome`, `AddSpeedWork` |
| 26 dísz; 50 petmodul (P01–P30 és P41–P60), nem a régi GDD 30 darabja; 50 szint, Lv25=8100 XP, Lv50=31850 XP | `Eggs.luau`, `Pets/init.luau`, `Pets/P*.luau`, `Levels.luau` |
| Krampus HP=30000+15000(n−1), 300 s; mini HP 2400/6000/14000/26000; mini konfig timeout 180 s | `Boss.luau:11–18`, `MiniBosses.luau`, `init.luau:1307` |
| Mini szerverciklus a 180 s timeoutot jelenleg nem érvényesíti; jutalom csak győzelemkor, session-cooldownnal | szerver `Combat.luau:797–875`; a profilban már van MiniCooldowns mező, ez önmagában nem végrehajtás |
| Heist egy hordozó, minden világőr vadászik, többi játékos kikerül az arénából; fa Z5120, carry300 s, aréna45 s, walk30 | szerver `Heist.luau:24–50,428–493`; `Guardians.Hunt` |
| Heist Cash=60000(1+.5r)+800×level, XP450, és az utolsó konfigurált biom legritkább dísze | `Heist.luau:396–418`; bővítés előtt ezt kötelező fixálni |

Minden szerverhivatkozás teljes prefixe `src/ServerScriptService/STXv2/`. Az aktuális `Eggs.IncomePerSecond:664–671` minden tárolt petet összegez; nincs rebirth utáni eredetbiom-újraaktiválás. A `Profiles.reconcile:114–123` hibás slotra mutató petet/tojást törölhet: a V4 migráció ezt nem használhatja változatlanul.

| Biom minimumán | Walk | Regular carry | Giant carry | Mostani őr |
| --- | ---: | ---: | ---: | ---: |
| B1 | 22.000 | 18.700 | 17.765 | 18 |
| B2 | 48.000 | 40.800 | 38.760 | 27 |
| B3 | 80.138 | 68.117 | 64.711 | 42 |
| B4 | 122.698 | 104.293 | 99.078 | 60 |
| B5 | 152.000 | 129.200 | 122.740 | 78 |

Most W01 10/0.8=12.5 DPS: 300 s alatt 3750 ideális sebzés, a solo Krampus 12.5%-a. W07 már 560/(1.2+1.6)=200 DPS; W09 3×140/1.2=350 DPS. A töltés beleszámít. A forrás W06 0.25 s cooldownja és a remote limitek tényleges áteresztése külön implementációs ellenőrzés; a V4 belépési matekja nem függ W06-tól. `Weapons.luau` és szerver `Combat.luau:577–605` alapján számolunk, nem a launcher régi tierszáma alapján.

A V3 pénzalap megmarad: ingyenes vadtojás, nincs delivery Cash, Speed/szint nem pénzszorzó. Petincome=alap×mutáció×méret×ház×rebirth×event×friend; eladás külön globális bónuszok nélkül. B1–B5 referencia 3/36/480/5200/55000 Cash/s, sell cap 20/150/1200/9000/75000 (`init.luau:724–780,1283–1363`; `design/ECONOMY_V3.md` 3–5.). `Models.luau` primitive receptek, míg a SnowyLog stb. az AIModel útvonalon elérhető modellnevek; az új art opcionális, Parts-helyettesítővel is teljesíthető. `Scenery.luau:20–21,366–370` és `HubDecor.luau:191` most 4860 körül leáll: ezt a kivitelezőnek adatvezéreltté kell tennie.

## 2. Közös pálya- és gazdasági szerződés

15 összefüggő biom, a régi Z-tartományok megőrzésével; B6–B15 egyenként 1000 stud. A fa B5 oldalsó ligetében marad: a középső 96 studos tengely Z5200-on át megszakítás nélkül továbbvezet. A liget díszeit X=±48-on kívülre kell rendezni, a kijárat ne ütközzön a fával. Új és régi biom között azonos talajmagasság Y0, 40 studos vizuális átmenet a két szakaszon belül, nem plusz üres terület. A világ és az északi barrier vége Z15320, TrackZMax15200; X-határok maradhatnak ±900.

A teljes térkép oda-vissza futtatása helyett minden elért kapunál van visszaút a hubhoz üres kézzel, valamint már feloldott kapuhoz odaút. Tojás, csomag vagy fa egyik teleporttal sem vihető. A helyi escape ward nem deposit: utána a zsákmánnyal a saját pajtáig kell futni. B15 legmélyebb fészke–hub kb. 15050/122.74=123 s Giant hordással; teleport nélkül is vállalható.

Minden biome kapu és fészek környéki tábla: `Minimum Speed: {required} | Your Speed: {current}`; ahol kell: `Rebirth {required} required`. Multi: `2 Guards` / `3 Guards`. Ezek tájékozódási táblák, mindig láthatók; a Join/Start és globális értesítés csak jogosultnak jelenik meg. A szerver ugyanazt a Speed ÉS rebirth feltételt használja oldalsó arénánál és bármely X/Y mellett. A részletes általános UI-javítás a másik agent feladata.

Az új biomoknál hat saját pet és négy dísztier van. Minden pool helyi; a ritkaság nem határozza meg önmagában a gazdasági erőt. Standard súly Parcel/Lantern/Crown/Wish=780/200/19/1; multi=600/340/58/2, mindkettő 1000. Parcel 180 s: első két pet 70/30; Lantern 300 s: harmadik/negyedik 70/30; Crown480 s: ötödik garantált; Wish720 s: hatodik garantált. Hatch online, 2–6 párhuzamos keltetővel. A fészek nem kér pénzt, a felismerhető nehezebb védelem jobb poolesélyt ad.

Az income számok Plain Regular, ház1, r0, event/friend nélkül értendők. V4 új profilnál rebirth income=1+.10r, training=1+.25r; r20-on 3× és 6×. Ház 1/1.1/1.25, mutáció 1/1.5/2.5/4, méret .8/1/1.4/2, event legfeljebb2, friend legfeljebb1.1. Sell=floor(min(I×min(raritySeconds,.25×Hmin),originCap)); rarity seconds 8/10/12/15/18/22/25. Az eladás nem kap ház-, rebirth-, event- vagy friendbónuszt. Dormant pet nem ad eladási pénzt sem; eldobás helyett archiválható.

Referenciajövedelem jutalomplafon, nem garantált induló bevétel. Új biomnál pontosan hat alap-pet jövedelmével egyenlő. Egy általános mellékjutalom legfeljebb min(aktív roster alapjövedelme,aktuális biom referenciája)×30 Cash; a ritka petekből és magasabb, még zárolt eredetből nem lehet időjutalmat előrehozni. A heist és boss alább rögzített saját jutalmat használ. Offline 30%, maximum8 óra, csak aktívként mentett petekkel, a kilépéskori jogosultsággal; offline nem edz, nem hatch-el és nem old fel biomot.

## 3. Valódi minimumsebesség és fészekőrök

A mostani 1.5 s előny és lassú őrök minimumon is túl biztonságosak. V4-ben a fészek négy másodperces, 14 stud széles kijárati veszélyfolyosót és egy látható escape wardot kap; a folyosó hossza a tojásmérethez igazodik. A tojás megjelenésekor, a játékos közeledése előtt áll be a méret szerinti őrpozíció, őrsebesség és kijárat. Ez fix biomküszöbből számolt adat, soha nem a közelben lévő játékos aktuális Speedjéből. A méret megváltozásakor csak üres fészekben lehet új elrendezést felépíteni, látható őrt tilos felvételkor teleportálni.

`v=(22+min(130,1.3√RequiredSpeed))×.85×sizeCarry`, `g=v+2`, `R=6.5`, `d=R+8+.3v`, `L=4v`. A felvételi talplemezhez képest az első őr `(0,+d)`, a menekülési cél `(0,−L)`; minden koordináta a helyi terep vízszintes síkjában van. A pickup .65 s, ez alatt az őr áll. Az animáció már ekkor jelzi az indulást, de az őr csak a sikeres felvételtől mozog: utólagos késleltetés 0. A benchmark felvételi pozíciója a lemez közepétől legfeljebb .5 stud.

Jó útvonalon a wardhoz érve az elkapási határon felüli rés `m0=d−R+(v−g)×4=.3v`. Egy .6 s megállás miatt a wardot 4.6 s alatt érné el a játékos: `mStop=m0−g×.6=−.3v−1.2`, tehát előbb elkapják. Az azonos 4 s időpillanatban mért rés `mAt4=m0−v×.6=−.3v` (ezt tárolja a JSON HesitationMargin). Ha a megállás a folyosó utolsó .6 másodpercében kezdődik, az elkapás a megállás közben vagy a ward előtti rövid futás alatt történik. Ward után nincs ilyen garancia. A teljes négy másodperces veszélyszakaszra vonatkozik a teszt, nem egy tetszőleges megállásra a már biztonságos hazaúton.

A biztonságos m0 még a .1 s AI-tick legrosszabb g×.1 hibájánál is nagyobb; .5 stud pickupeltérés levonása után is pozitív. Minimumnál gyorsabban futva nő a mozgástér. A .6 s követelmény nem teljesülhet változatlanul minden sebességen; célzottan a táblán feltüntetett minimum tesztje. Precision, raid-tojás további ×.85, lassító találat vagy heist állapot nem része a vadtojás-benchmarknak. A folyosóban nincs boostpad vagy sebességet módosító jég; a látványelemek útvonalhosszát és a leggyorsabb bejárható útját kell mérni.

| Biom | Minimum Speed | Regular v / g | Giant v / g | Regular d / L | m0 Regular / Giant | mAt4 .6 s stop, Regular / Giant |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| B1 | 0 | 18.700 / 20.700 | 17.765 / 19.765 | 20.110 / 74.800 | 5.610 / 5.330 | -5.610 / -5.330 |
| B2 | 400 | 40.800 / 42.800 | 38.760 / 40.760 | 26.740 / 163.200 | 12.240 / 11.628 | -12.240 / -11.628 |
| B3 | 2000 | 68.117 / 70.117 | 64.711 / 66.711 | 34.935 / 272.468 | 20.435 / 19.413 | -20.435 / -19.413 |
| B4 | 6000 | 104.293 / 106.293 | 99.078 / 101.078 | 45.788 / 417.172 | 31.288 / 29.723 | -31.288 / -29.723 |
| B5 | 14000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |
| B6 | 18000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |
| B7 | 22000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |
| B8 | 26000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |
| B9 | 30000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |
| B10 | 34000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |
| B11 | 38000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |
| B12 | 42000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |
| B13 | 46000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |
| B14 | 50000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |
| B15 | 54000 | 129.200 / 131.200 | 122.740 / 124.740 | 53.260 / 516.800 | 38.760 / 36.822 | -38.760 / -36.822 |

Tiny=Regular; Large minden v értéke Regular×.98, a g=v+2 és d/L képlet változatlan. A JSON mind a négy méret összes adatát tartalmazza. B5-től a walk már152, ezért a fizikát nem gyorsítjuk tovább: az új Speed kapuk fejlődési jogok. A biomonkénti egyedi döntések és az egyre több multi fészek adják az új kihívást.

Minden fészek vezetője saját `G{biome}` típus; új típusnevek az adott biomnál. Single: csak vezető. Double: vezető + egy flanker a vezetőhöz képest (−14,+12); triple: még egy (+14,+12). Flanker sebesség g−2, indulás .2 s-mal később; nem vághat a kijárat elé és nem célozhat előre. Mindegyik aggro38, home-leash900, üldözési idő12 s, Z200-nál visszafordulás; ward elérésekor csak az adott tojás saját őrei fordulnak vissza. Aggro tojás nélkül nincs; felvétel mindegyik saját őrt aktiválja. A leash és a 12 s ténylegesen implementálandó, nem pusztán konfiguráció. Egy EggGUID egyszeri catch-zárolása előzi meg a kettős elkapást és hazaküldést.

A 4 s jóút a leggyorsabb megengedett út; az opcionális szélesebb kerülő minimumon már kockázatos, magasabb Speednél vállalható. A fészek körüli dekoráció nem rövidítheti az őr útját a játékosénál jobban. Fedett út és jégcsúszda a ward UTÁNI szakaszon ad további választást. A ward-egyenest terepráccsal és arrow decal nélküli Parts nyilakkal kell megmutatni. Teljes pályás akadályütközést Studio nélkül nem lehet bizonyítani.

## 4. Meglévő biomok új fészkei

Az offset origója mindenhol `(X=0,Z=biome.ZMin)`; Y=helyi talaj. A régi négy fészek pontos helye megmarad, új őrkalibrációval. A két új fészek a középső szervizsávon kívül van; B1 falutól és B5 faligettől elkülönítve.

| Biom | N5 offset (x,z) | N6 offset (x,z) | Védelem | Összes fészek |
| --- | --- | --- | --- | ---: |
| B1 | (-100, 312) | (100, 312) | N5: G1 single; N6: ugyanaz + flanker | 6 |
| B2 | (-100, 416) | (100, 416) | N5: G2 single; N6: ugyanaz + flanker | 6 |
| B3 | (-100, 520) | (100, 520) | N5: G3 single; N6: ugyanaz + flanker | 6 |
| B4 | (-100, 624) | (100, 624) | N5: G4 single; N6: ugyanaz + flanker | 6 |
| B5 | (-100, 728) | (100, 728) | N5: G5 single; N6: ugyanaz + flanker | 6 |

B1–B5 eredeti pooljai és hatchideje változatlan. Az N6 multi poolja az első tojásból100 súlyt áttesz az utolsó előtti tojásba; összesen1000, utolsó ritka súlya nem változik. N5 standard. Például B1 520/280/140/55/5 → 420/280/140/155/5. A négy eredeti fészek single marad.

## 5. Az új biomok részletes specifikációja

Minden alábbi biom szélessége480, hossza1000, nyolc fészekkel és45 s respawnnal. Minden fészeknél a 3. fejezetben definiált, méret szerinti v/g/d/L és guard-layout kötelező. Az aggro/leash38/900 minden felsorolt őrre érvényes. Fények lokális kliensátmenettel változnak, nem szerverenként globális átállítással. A MaterialVariant ötletek új, még elkészítendő variánsok; hiányukban a felsorolt Roblox Material és RGB használható.

### B6 – Moonlit Timberyard

Téma: Holdfényes fakitermelő telep. Paletta RGB: (45, 70, 91) / (179, 211, 222) / (220, 159, 83). Jellegzetes landmark: Crescent Sawmill: félhold alakú fűrészkerék a patak fölött.

Terep és anyag: Snow, WoodPlanks, Slate. MaterialVariant: STX_BlueSnow, STX_SawnPine. A landmark Parts/WedgePart/Cylinder változatban is felépíthető; a talaj járható magasságkülönbsége legfeljebb4 stud, meredek szakaszhoz rámpa.

Fény: ClockTime 21, Brightness2, Ambient RGB (90, 118, 148), fog RGB (125, 157, 181), FogStart/FogEnd 220/780 stud. Props: SnowyLog, TreeStump, SnowyRedwood, StreetLamp, SnowPile. Opcionális új AI mesh: Moon Sawwheel, Timber Beaver. A landmark oldalra kerül X=±210 környékére, a fészkek és escape sávok szabadon hagyásával.

Pálya: Z5200–6200; minimum 18000 Speed ÉS R5. Saját döntés: A jelölt farakásköz rövidebb; a széles rakodóút könnyebben olvasható, de hosszabb. A mozgó fűrészkerék csak háttérdísz.

Őrtípus: **Timber Warden** (`G6`), flanker ugyanennek szalagos változata. Regular v/g=129.200/131.200; Giant v/g=122.740/124.740 stud/s. A vezető pozíciója a tojásméret szerinti +d, a flankerek az előírt oldalsó/hátsó offseten.

| Fészek | Offset (x,z) | Őrök | Pool |
| --- | --- | ---: | --- |
| B6-N1 | (-110, 160) | 1 | Standard |
| B6-N2 | (110, 220) | 1 | Standard |
| B6-N3 | (-180, 360) | 2 | Multi |
| B6-N4 | (180, 430) | 2 | Multi |
| B6-N5 | (-110, 570) | 1 | Standard |
| B6-N6 | (110, 650) | 2 | Multi |
| B6-N7 | (-180, 790) | 3 | Multi |
| B6-N8 | (180, 850) | 3 | Multi |

Díszek: Moonlit Parcel (Legendary, 180 s); Moonlit Lantern (Mythic, 300 s); Moonlit Crown (Mythic, 480 s); Moonlit Wish (Secret, 720 s). A pontos helyi poolok a 2. fejezet sorrendjét követik.

| Pet | Ritkaság | Alap Cash/s | Plain Regular eladás |
| --- | --- | ---: | ---: |
| Moonchip Mouse | Legendary | 12 000 | 108 000 |
| Sawdust Beaver | Legendary | 16 800 | 108 000 |
| Lantern Lynx | Mythic | 24 000 | 108 000 |
| Timber Owl | Mythic | 36 000 | 108 000 |
| Crescent Stag | Mythic | 48 000 | 108 000 |
| Moonwood Drake | Secret | 72 000 | 108 000 |

Referenciaroster: 72 000 Cash/s; eredetbiom sell cap 108 000. Cél: Három különböző fészekből szállíts díszt: elkészül a kikötőhíd jelvénye. Kapcsolat: A farakások mögött megjelenik a B7 kikötő világítótornya. A háromdíszes cél három eltérő saját fészek deliveryje, nem ritkaságlottó, és csak kozmetikát ad.

### B7 – Frostbell Harbor

Téma: Befagyott ünnepi kikötő. Paletta RGB: (30, 78, 106) / (143, 222, 237) / (244, 208, 122). Jellegzetes landmark: Bell Lighthouse: óriás harangból épült világítótorony.

Terep és anyag: Ice, WoodPlanks, Metal. MaterialVariant: STX_FrostedDeck, STX_CrackedHarborIce. A landmark Parts/WedgePart/Cylinder változatban is felépíthető; a talaj járható magasságkülönbsége legfeljebb4 stud, meredek szakaszhoz rámpa.

Fény: ClockTime 18, Brightness2, Ambient RGB (89, 134, 165), fog RGB (148, 196, 218), FogStart/FogEnd 250/850 stud. Props: Iceberg, Gift, StreetLamp, SnowyBoulder, Snowman. Opcionális új AI mesh: Bell Lighthouse, Toy Cargo Ship. A landmark oldalra kerül X=±210 környékére, a fészkek és escape sávok szabadon hagyásával.

Pálya: Z6200–7200; minimum 22000 Speed ÉS R6. Saját döntés: A jégre festett egyenes a gyors út; a mólón két forduló vár. A csúszás csak a veszélyfolyosón kívül opcionális, fékezhető sáv.

Őrtípus: **Dockbell Keeper** (`G7`), flanker ugyanennek szalagos változata. Regular v/g=129.200/131.200; Giant v/g=122.740/124.740 stud/s. A vezető pozíciója a tojásméret szerinti +d, a flankerek az előírt oldalsó/hátsó offseten.

| Fészek | Offset (x,z) | Őrök | Pool |
| --- | --- | ---: | --- |
| B7-N1 | (-110, 160) | 1 | Standard |
| B7-N2 | (110, 220) | 1 | Standard |
| B7-N3 | (-180, 360) | 2 | Multi |
| B7-N4 | (180, 430) | 2 | Multi |
| B7-N5 | (-110, 570) | 1 | Standard |
| B7-N6 | (110, 650) | 2 | Multi |
| B7-N7 | (-180, 790) | 3 | Multi |
| B7-N8 | (180, 850) | 3 | Multi |

Díszek: Frostbell Parcel (Legendary, 180 s); Frostbell Lantern (Mythic, 300 s); Frostbell Crown (Mythic, 480 s); Frostbell Wish (Secret, 720 s). A pontos helyi poolok a 2. fejezet sorrendjét követik.

| Pet | Ritkaság | Alap Cash/s | Plain Regular eladás |
| --- | --- | ---: | ---: |
| Dockside Seal | Legendary | 18 000 | 162 000 |
| Bell Buoy Pup | Legendary | 25 200 | 162 000 |
| Frost Sail Puffin | Mythic | 36 000 | 162 000 |
| Harbor Otter | Mythic | 54 000 | 162 000 |
| Lighthouse Walrus | Mythic | 72 000 | 162 000 |
| Tidebell Drake | Secret | 108 000 | 162 000 |

Referenciaroster: 108 000 Cash/s; eredetbiom sell cap 162 000. Cél: Szállíts három kikötői díszt, majd gyújtsd meg a világítótorony kozmetikai fényét. Kapcsolat: A fény a B8 vonatállomásra mutat. A háromdíszes cél három eltérő saját fészek deliveryje, nem ritkaságlottó, és csak kozmetikát ad.

### B8 – Velvet Toyworks

Téma: Bársonyba csomagolt játékgyár. Paletta RGB: (116, 35, 66) / (232, 183, 166) / (88, 169, 144). Jellegzetes landmark: Windup Carousel: felhúzható állatfigurák körhintája.

Terep és anyag: Fabric, WoodPlanks, Metal. MaterialVariant: STX_VelvetRibbon, STX_PaintedToywood. A landmark Parts/WedgePart/Cylinder változatban is felépíthető; a talaj járható magasságkülönbsége legfeljebb4 stud, meredek szakaszhoz rámpa.

Fény: ClockTime 16, Brightness2, Ambient RGB (155, 112, 121), fog RGB (210, 170, 179), FogStart/FogEnd 300/900 stud. Props: Gift, CandyCane, XmasTree, StreetLamp, SnowPile. Opcionális új AI mesh: Windup Carousel, Plush Toy Train. A landmark oldalra kerül X=±210 környékére, a fészkek és escape sávok szabadon hagyásával.

Pálya: Z7200–8200; minimum 26000 Speed ÉS R7. Saját döntés: A futószalagok résein előre jelzett átjárók nyílnak; a folyamatos oldaljárat kerülőt jelent. A folyosó maga álló padló.

Őrtípus: **Windup Marshal** (`G8`), flanker ugyanennek szalagos változata. Regular v/g=129.200/131.200; Giant v/g=122.740/124.740 stud/s. A vezető pozíciója a tojásméret szerinti +d, a flankerek az előírt oldalsó/hátsó offseten.

| Fészek | Offset (x,z) | Őrök | Pool |
| --- | --- | ---: | --- |
| B8-N1 | (-110, 160) | 1 | Standard |
| B8-N2 | (110, 220) | 1 | Standard |
| B8-N3 | (-180, 360) | 2 | Multi |
| B8-N4 | (180, 430) | 2 | Multi |
| B8-N5 | (-110, 570) | 1 | Standard |
| B8-N6 | (110, 650) | 2 | Multi |
| B8-N7 | (-180, 790) | 3 | Multi |
| B8-N8 | (180, 850) | 3 | Multi |

Díszek: Velvet Parcel (Legendary, 180 s); Velvet Lantern (Mythic, 300 s); Velvet Crown (Mythic, 480 s); Velvet Wish (Secret, 720 s). A pontos helyi poolok a 2. fejezet sorrendjét követik.

| Pet | Ritkaság | Alap Cash/s | Plain Regular eladás |
| --- | --- | ---: | ---: |
| Button Bear | Legendary | 27 000 | 243 000 |
| Velvet Bunny | Legendary | 37 800 | 243 000 |
| Windup Kitten | Mythic | 54 000 | 243 000 |
| Ribbon Rocker | Mythic | 81 000 | 243 000 |
| Carousel Pony | Mythic | 108 000 | 243 000 |
| Toymaker Dragon | Secret | 162 000 | 243 000 |

Referenciaroster: 162 000 Cash/s; eredetbiom sell cap 243 000. Cél: Tölts fel három játékcsomagot három saját szállítással. Kapcsolat: A csomagvonat díszlete elvezet B9 koncertterméhez. A háromdíszes cél három eltérő saját fészek deliveryje, nem ritkaságlottó, és csak kozmetikát ad.

### B9 – Carolglass Conservatory

Téma: Üvegház és karácsonyi hangverseny. Paletta RGB: (42, 116, 99) / (170, 230, 205) / (244, 229, 171). Jellegzetes landmark: Glasspipe Organ: kristálycsöves orgona, nyitott boltozattal.

Terep és anyag: Glass, Grass, Snow. MaterialVariant: STX_FrostedGlass, STX_WinterMoss. A landmark Parts/WedgePart/Cylinder változatban is felépíthető; a talaj járható magasságkülönbsége legfeljebb4 stud, meredek szakaszhoz rámpa.

Fény: ClockTime 10, Brightness2, Ambient RGB (141, 181, 167), fog RGB (187, 222, 207), FogStart/FogEnd 320/950 stud. Props: XmasTree, TreeStump, SnowPile, Gift, StreetLamp. Opcionális új AI mesh: Glasspipe Organ, Holly Topiary. A landmark oldalra kerül X=±210 környékére, a fészkek és escape sávok szabadon hagyásával.

Pálya: Z8200–9200; minimum 30000 Speed ÉS R8. Saját döntés: A sövénykapuk közül a harangjellel jelzett út vezet ki; a többi zsákutca még felvétel előtt bejárható.

Őrtípus: **Carolglass Gardener** (`G9`), flanker ugyanennek szalagos változata. Regular v/g=129.200/131.200; Giant v/g=122.740/124.740 stud/s. A vezető pozíciója a tojásméret szerinti +d, a flankerek az előírt oldalsó/hátsó offseten.

| Fészek | Offset (x,z) | Őrök | Pool |
| --- | --- | ---: | --- |
| B9-N1 | (-110, 160) | 1 | Standard |
| B9-N2 | (110, 220) | 1 | Standard |
| B9-N3 | (-180, 360) | 2 | Multi |
| B9-N4 | (180, 430) | 2 | Multi |
| B9-N5 | (-110, 570) | 1 | Standard |
| B9-N6 | (110, 650) | 2 | Multi |
| B9-N7 | (-180, 790) | 3 | Multi |
| B9-N8 | (180, 850) | 3 | Multi |

Díszek: Carolglass Parcel (Legendary, 180 s); Carolglass Lantern (Mythic, 300 s); Carolglass Crown (Mythic, 480 s); Carolglass Wish (Secret, 720 s). A pontos helyi poolok a 2. fejezet sorrendjét követik.

| Pet | Ritkaság | Alap Cash/s | Plain Regular eladás |
| --- | --- | ---: | ---: |
| Mossbell Frog | Legendary | 40 500 | 364 500 |
| Holly Hedgehog | Legendary | 56 700 | 364 500 |
| Glasswing Finch | Mythic | 81 000 | 364 500 |
| Carol Fern Fox | Mythic | 121 500 | 364 500 |
| Organ Swan | Mythic | 162 000 | 364 500 |
| Verdant Wishdrake | Secret | 243 000 | 364 500 |

Referenciaroster: 243 000 Cash/s; eredetbiom sell cap 364 500. Cél: Három dísz után feloldódik az orgona saját, kozmetikai akkordja. Kapcsolat: A hanghíd B10 kristálybányájához vezet. A háromdíszes cél három eltérő saját fészek deliveryje, nem ritkaságlottó, és csak kozmetikát ad.

### B10 – Prismcoal Caverns

Téma: Világító kristálybánya. Paletta RGB: (39, 38, 63) / (125, 104, 210) / (111, 226, 245). Jellegzetes landmark: Prism Drill: háromszínű kristályt fúró óriás gép.

Terep és anyag: Rock, Slate, Neon. MaterialVariant: STX_PrismSlate, STX_CoalDust. A landmark Parts/WedgePart/Cylinder változatban is felépíthető; a talaj járható magasságkülönbsége legfeljebb4 stud, meredek szakaszhoz rámpa.

Fény: ClockTime 0, Brightness2, Ambient RGB (73, 71, 108), fog RGB (91, 87, 136), FogStart/FogEnd 180/650 stud. Props: Iceberg, SnowyBoulder, SnowPile, StreetLamp, Gift. Opcionális új AI mesh: Prism Drill, Crystal Mole. A landmark oldalra kerül X=±210 környékére, a fészkek és escape sávok szabadon hagyásával.

Pálya: Z9200–10200; minimum 34000 Speed ÉS R9. Saját döntés: Válassz alacsony bányaalagutat vagy nyílt vágatot. A kitermelőcsillék a játékos útvonala felett futnak.

Őrtípus: **Prism Miner** (`G10`), flanker ugyanennek szalagos változata. Regular v/g=129.200/131.200; Giant v/g=122.740/124.740 stud/s. A vezető pozíciója a tojásméret szerinti +d, a flankerek az előírt oldalsó/hátsó offseten.

| Fészek | Offset (x,z) | Őrök | Pool |
| --- | --- | ---: | --- |
| B10-N1 | (-110, 160) | 1 | Standard |
| B10-N2 | (110, 220) | 1 | Standard |
| B10-N3 | (-180, 360) | 2 | Multi |
| B10-N4 | (180, 430) | 2 | Multi |
| B10-N5 | (-110, 570) | 1 | Standard |
| B10-N6 | (110, 650) | 2 | Multi |
| B10-N7 | (-180, 790) | 3 | Multi |
| B10-N8 | (180, 850) | 3 | Multi |

Díszek: Prismcoal Parcel (Legendary, 180 s); Prismcoal Lantern (Mythic, 300 s); Prismcoal Crown (Mythic, 480 s); Prismcoal Wish (Secret, 720 s). A pontos helyi poolok a 2. fejezet sorrendjét követik.

| Pet | Ritkaság | Alap Cash/s | Plain Regular eladás |
| --- | --- | ---: | ---: |
| Coalglow Mole | Legendary | 60 750 | 546 750 |
| Prism Bat | Legendary | 85 050 | 546 750 |
| Crystal Beetle | Mythic | 121 500 | 546 750 |
| Geode Badger | Mythic | 182 250 | 546 750 |
| Lantern Ram | Mythic | 243 000 | 546 750 |
| Deepstar Drake | Secret | 364 500 | 546 750 |

Referenciaroster: 364 500 Cash/s; eredetbiom sell cap 546 750. Cél: Három bányadíszből összeáll a saját lámpás színmintája. Kapcsolat: A bánya kijáratán B11 lebegő fényei látszanak. A háromdíszes cél három eltérő saját fészek deliveryje, nem ritkaságlottó, és csak kozmetikát ad.

### B11 – Cloudsleigh Causeway

Téma: Felhők közötti szánút. Paletta RGB: (128, 174, 218) / (235, 239, 255) / (238, 185, 225). Jellegzetes landmark: Cloudsleigh Dock: felhőn pihenő óriás szán.

Terep és anyag: Snow, Marble, Glass. MaterialVariant: STX_CloudSnow, STX_PearlMarble. A landmark Parts/WedgePart/Cylinder változatban is felépíthető; a talaj járható magasságkülönbsége legfeljebb4 stud, meredek szakaszhoz rámpa.

Fény: ClockTime 8, Brightness2, Ambient RGB (177, 193, 221), fog RGB (208, 220, 245), FogStart/FogEnd 300/1000 stud. Props: SnowPile, Gift, XmasTree, Iceberg, StreetLamp. Opcionális új AI mesh: Cloud Sleigh, Ribbon Balloon. A landmark oldalra kerül X=±210 környékére, a fészkek és escape sávok szabadon hagyásával.

Pálya: Z10200–11200; minimum 38000 Speed ÉS R10. Saját döntés: Két híd közül választhatsz: széles oldalhíd vagy jól jelölt középső ív. A felhő vizuális: összefüggő talaj és korlát marad alatta.

Őrtípus: **Cloud Courier** (`G11`), flanker ugyanennek szalagos változata. Regular v/g=129.200/131.200; Giant v/g=122.740/124.740 stud/s. A vezető pozíciója a tojásméret szerinti +d, a flankerek az előírt oldalsó/hátsó offseten.

| Fészek | Offset (x,z) | Őrök | Pool |
| --- | --- | ---: | --- |
| B11-N1 | (-110, 160) | 1 | Standard |
| B11-N2 | (110, 220) | 1 | Standard |
| B11-N3 | (-180, 360) | 2 | Multi |
| B11-N4 | (180, 430) | 2 | Multi |
| B11-N5 | (-110, 570) | 1 | Standard |
| B11-N6 | (110, 650) | 2 | Multi |
| B11-N7 | (-180, 790) | 3 | Multi |
| B11-N8 | (180, 850) | 3 | Multi |

Díszek: Cloudsleigh Parcel (Legendary, 180 s); Cloudsleigh Lantern (Mythic, 300 s); Cloudsleigh Crown (Mythic, 480 s); Cloudsleigh Wish (Secret, 720 s). A pontos helyi poolok a 2. fejezet sorrendjét követik.

| Pet | Ritkaság | Alap Cash/s | Plain Regular eladás |
| --- | --- | ---: | ---: |
| Cloud Lamb | Legendary | 91 125 | 820 125 |
| Sleigh Sparrow | Legendary | 127 575 | 820 125 |
| Ribbon Ray | Mythic | 182 250 | 820 125 |
| Pearl Pegasus | Mythic | 273 375 | 820 125 |
| Balloon Whale | Mythic | 364 500 | 820 125 |
| Skywish Drake | Secret | 546 750 | 820 125 |

Referenciaroster: 546 750 Cash/s; eredetbiom sell cap 820 125. Cél: Három különböző fészek után saját zászló kerül a szánkikötőre. Kapcsolat: A híd B12 levélválogató tornyába fut. A háromdíszes cél három eltérő saját fészek deliveryje, nem ritkaságlottó, és csak kozmetikát ad.

### B12 – Northmail Citadel

Téma: Sarki postavár. Paletta RGB: (151, 43, 53) / (239, 221, 185) / (69, 103, 140). Jellegzetes landmark: Wish Sorting Tower: levelekkel teli, forgó postatorony.

Terep és anyag: Brick, WoodPlanks, Metal. MaterialVariant: STX_PostBrick, STX_StampedCopper. A landmark Parts/WedgePart/Cylinder változatban is felépíthető; a talaj járható magasságkülönbsége legfeljebb4 stud, meredek szakaszhoz rámpa.

Fény: ClockTime 15, Brightness2, Ambient RGB (168, 139, 128), fog RGB (204, 183, 167), FogStart/FogEnd 260/850 stud. Props: Gift, Snowman, StreetLamp, XmasTree, SnowPile. Opcionális új AI mesh: Wish Sorting Tower, Envelope Golem. A landmark oldalra kerül X=±210 környékére, a fészkek és escape sávok szabadon hagyásával.

Pálya: Z11200–12200; minimum 42000 Speed ÉS R11. Saját döntés: A levélzsákokkal kirakott ív előre kijelöli a kerülőt; a központi kapu a jelölt gyors út. Dekorlevél nem takarhat veszélyjelzést.

Őrtípus: **Postmaster Sentinel** (`G12`), flanker ugyanennek szalagos változata. Regular v/g=129.200/131.200; Giant v/g=122.740/124.740 stud/s. A vezető pozíciója a tojásméret szerinti +d, a flankerek az előírt oldalsó/hátsó offseten.

| Fészek | Offset (x,z) | Őrök | Pool |
| --- | --- | ---: | --- |
| B12-N1 | (-110, 160) | 1 | Standard |
| B12-N2 | (110, 220) | 1 | Standard |
| B12-N3 | (-180, 360) | 2 | Multi |
| B12-N4 | (180, 430) | 2 | Multi |
| B12-N5 | (-110, 570) | 1 | Standard |
| B12-N6 | (110, 650) | 2 | Multi |
| B12-N7 | (-180, 790) | 3 | Multi |
| B12-N8 | (180, 850) | 3 | Multi |

Díszek: Northmail Parcel (Legendary, 180 s); Northmail Lantern (Mythic, 300 s); Northmail Crown (Mythic, 480 s); Northmail Wish (Secret, 720 s). A pontos helyi poolok a 2. fejezet sorrendjét követik.

| Pet | Ritkaság | Alap Cash/s | Plain Regular eladás |
| --- | --- | ---: | ---: |
| Stamp Mouse | Legendary | 136 688 | 1 230 192 |
| Parcel Pigeon | Legendary | 191 363 | 1 230 192 |
| Envelope Ermine | Mythic | 273 376 | 1 230 192 |
| Postmark Fox | Mythic | 410 064 | 1 230 192 |
| Courier Griffin | Mythic | 546 752 | 1 230 192 |
| Wishletter Drake | Secret | 820 128 | 1 230 192 |

Referenciaroster: 820 128 Cash/s; eredetbiom sell cap 1 230 192. Cél: Szállíts három pecsétes díszt; a saját postakönyvben megjelenik a sarki pecsét. Kapcsolat: A küldeményút B13 ünnepi csillagvizsgálójába vezet. A háromdíszes cél három eltérő saját fészek deliveryje, nem ritkaságlottó, és csak kozmetikát ad.

### B13 – Solstice Observatory

Téma: Téli csillagvizsgáló. Paletta RGB: (28, 35, 83) / (158, 149, 230) / (255, 215, 136). Jellegzetes landmark: Solstice Orrery: gyűrűs bolygómodell a kupola felett.

Terep és anyag: Slate, Metal, Glass. MaterialVariant: STX_StarSlate, STX_BrushedGold. A landmark Parts/WedgePart/Cylinder változatban is felépíthető; a talaj járható magasságkülönbsége legfeljebb4 stud, meredek szakaszhoz rámpa.

Fény: ClockTime 23, Brightness2, Ambient RGB (89, 91, 147), fog RGB (105, 107, 161), FogStart/FogEnd 280/950 stud. Props: Iceberg, StreetLamp, SnowyBoulder, Gift, SnowPile. Opcionális új AI mesh: Solstice Orrery, Star Telescope. A landmark oldalra kerül X=±210 környékére, a fészkek és escape sávok szabadon hagyásával.

Pálya: Z12200–13200; minimum 46000 Speed ÉS R12. Saját döntés: A csillagpadló folytonos mintája vezeti a rövid utat; a külső galéria áttekinthetőbb. Az orrery nem ütközik a játékossal.

Őrtípus: **Orbit Watcher** (`G13`), flanker ugyanennek szalagos változata. Regular v/g=129.200/131.200; Giant v/g=122.740/124.740 stud/s. A vezető pozíciója a tojásméret szerinti +d, a flankerek az előírt oldalsó/hátsó offseten.

| Fészek | Offset (x,z) | Őrök | Pool |
| --- | --- | ---: | --- |
| B13-N1 | (-110, 160) | 1 | Standard |
| B13-N2 | (110, 220) | 1 | Standard |
| B13-N3 | (-180, 360) | 2 | Multi |
| B13-N4 | (180, 430) | 2 | Multi |
| B13-N5 | (-110, 570) | 1 | Standard |
| B13-N6 | (110, 650) | 2 | Multi |
| B13-N7 | (-180, 790) | 3 | Multi |
| B13-N8 | (180, 850) | 3 | Multi |

Díszek: Solstice Parcel (Legendary, 180 s); Solstice Lantern (Mythic, 300 s); Solstice Crown (Mythic, 480 s); Solstice Wish (Secret, 720 s). A pontos helyi poolok a 2. fejezet sorrendjét követik.

| Pet | Ritkaság | Alap Cash/s | Plain Regular eladás |
| --- | --- | ---: | ---: |
| Comet Ferret | Legendary | 205 031 | 1 845 279 |
| Orbit Owl | Legendary | 287 043 | 1 845 279 |
| Moonring Hare | Mythic | 410 062 | 1 845 279 |
| Stardial Lynx | Mythic | 615 093 | 1 845 279 |
| Solstice Phoenix | Mythic | 820 124 | 1 845 279 |
| Orrery Wishdrake | Secret | 1 230 186 | 1 845 279 |

Referenciaroster: 1 230 186 Cash/s; eredetbiom sell cap 1 845 279. Cél: Három dísz után saját csillagképet kapcsolhatsz fel a kupolán. Kapcsolat: A kijelölt csillag B14 rózsakertjének tetején ragyog. A háromdíszes cél három eltérő saját fészek deliveryje, nem ritkaságlottó, és csak kozmetikát ad.

### B14 – Winterrose Sanctuary

Téma: Dérlepte rózsakert. Paletta RGB: (95, 44, 99) / (231, 153, 183) / (198, 231, 217). Jellegzetes landmark: Roseglass Pavilion: dérvirágos üvegpavilon.

Terep és anyag: Grass, Snow, Glass. MaterialVariant: STX_RoseFrost, STX_PetalGlass. A landmark Parts/WedgePart/Cylinder változatban is felépíthető; a talaj járható magasságkülönbsége legfeljebb4 stud, meredek szakaszhoz rámpa.

Fény: ClockTime 7, Brightness2, Ambient RGB (171, 130, 167), fog RGB (212, 178, 204), FogStart/FogEnd 240/800 stud. Props: XmasTree, SnowyRedwood, TreeStump, StreetLamp, SnowPile. Opcionális új AI mesh: Roseglass Pavilion, Frozen Rose Arch. A landmark oldalra kerül X=±210 környékére, a fészkek és escape sávok szabadon hagyásával.

Pálya: Z13200–14200; minimum 50000 Speed ÉS R13. Saját döntés: A rózsaboltozat alatti egyenes és a liget ösvénye között döntesz. A pavilon előtt minden irányból látható a háromőrös fészek.

Őrtípus: **Rosethorn Keeper** (`G14`), flanker ugyanennek szalagos változata. Regular v/g=129.200/131.200; Giant v/g=122.740/124.740 stud/s. A vezető pozíciója a tojásméret szerinti +d, a flankerek az előírt oldalsó/hátsó offseten.

| Fészek | Offset (x,z) | Őrök | Pool |
| --- | --- | ---: | --- |
| B14-N1 | (-110, 160) | 1 | Standard |
| B14-N2 | (110, 220) | 1 | Standard |
| B14-N3 | (-180, 360) | 2 | Multi |
| B14-N4 | (180, 430) | 2 | Multi |
| B14-N5 | (-110, 570) | 1 | Standard |
| B14-N6 | (110, 650) | 2 | Multi |
| B14-N7 | (-180, 790) | 3 | Multi |
| B14-N8 | (180, 850) | 3 | Multi |

Díszek: Winterrose Parcel (Legendary, 180 s); Winterrose Lantern (Mythic, 300 s); Winterrose Crown (Mythic, 480 s); Winterrose Wish (Secret, 720 s). A pontos helyi poolok a 2. fejezet sorrendjét követik.

| Pet | Ritkaság | Alap Cash/s | Plain Regular eladás |
| --- | --- | ---: | ---: |
| Rosebud Dormouse | Legendary | 307 547 | 2 767 923 |
| Frostpetal Deer | Legendary | 430 566 | 2 767 923 |
| Thornbell Rabbit | Mythic | 615 094 | 2 767 923 |
| Roseglass Swan | Mythic | 922 641 | 2 767 923 |
| Bloomheart Kirin | Mythic | 1 230 188 | 2 767 923 |
| Winterrose Drake | Secret | 1 845 282 | 2 767 923 |

Referenciaroster: 1 845 282 Cash/s; eredetbiom sell cap 2 767 923. Cél: Három dísz után megnyílik a saját kert kozmetikai rózsaágyása. Kapcsolat: A pavilon mögött B15 utolsó jelzőfénye vár. A háromdíszes cél három eltérő saját fészek deliveryje, nem ritkaságlottó, és csak kozmetikát ad.

### B15 – Everlight Frontier

Téma: Az ünnepi fény új határvidéke. Paletta RGB: (22, 57, 78) / (110, 228, 213) / (255, 225, 148). Jellegzetes landmark: Everlight Beacon: három egymásba fonódó fénytorony.

Terep és anyag: Marble, Ice, Metal. MaterialVariant: STX_EverlightMarble, STX_AuroraIce. A landmark Parts/WedgePart/Cylinder változatban is felépíthető; a talaj járható magasságkülönbsége legfeljebb4 stud, meredek szakaszhoz rámpa.

Fény: ClockTime 5, Brightness2, Ambient RGB (117, 172, 181), fog RGB (158, 209, 214), FogStart/FogEnd 350/1100 stud. Props: XmasTree, Iceberg, SnowyBoulder, Gift, StreetLamp, SnowPile. Opcionális új AI mesh: Everlight Beacon, Festival Kirin. A landmark oldalra kerül X=±210 környékére, a fészkek és escape sávok szabadon hagyásával.

Pálya: Z14200–15200; minimum 54000 Speed ÉS R14. Saját döntés: Három jelölt sugárút közül a felvett dísz szimbóluma adja a közvetlen kijáratot; a többi út biztonságosan visszafordítható.

Őrtípus: **Everlight Herald** (`G15`), flanker ugyanennek szalagos változata. Regular v/g=129.200/131.200; Giant v/g=122.740/124.740 stud/s. A vezető pozíciója a tojásméret szerinti +d, a flankerek az előírt oldalsó/hátsó offseten.

| Fészek | Offset (x,z) | Őrök | Pool |
| --- | --- | ---: | --- |
| B15-N1 | (-110, 160) | 1 | Standard |
| B15-N2 | (110, 220) | 1 | Standard |
| B15-N3 | (-180, 360) | 2 | Multi |
| B15-N4 | (180, 430) | 2 | Multi |
| B15-N5 | (-110, 570) | 1 | Standard |
| B15-N6 | (110, 650) | 2 | Multi |
| B15-N7 | (-180, 790) | 3 | Multi |
| B15-N8 | (180, 850) | 3 | Multi |

Díszek: Everlight Parcel (Legendary, 180 s); Everlight Lantern (Mythic, 300 s); Everlight Crown (Mythic, 480 s); Everlight Wish (Secret, 720 s). A pontos helyi poolok a 2. fejezet sorrendjét követik.

| Pet | Ritkaság | Alap Cash/s | Plain Regular eladás |
| --- | --- | ---: | ---: |
| Beacon Moth | Legendary | 461 320 | 4 151 880 |
| Dawncap Otter | Legendary | 645 848 | 4 151 880 |
| Everlight Fawn | Mythic | 922 640 | 4 151 880 |
| Festival Kirin | Mythic | 1 383 960 | 4 151 880 |
| Horizon Phoenix | Mythic | 1 845 280 | 4 151 880 |
| Everlight Wishdrake | Secret | 2 767 920 | 4 151 880 |

Referenciaroster: 2 767 920 Cash/s; eredetbiom sell cap 4 151 880. Cél: Három dísz meggyújtja a jelzőtüzet; R15–R20 során új körönkénti ügyességi pecsétek és kozmetikai rangok adják a célt. Kapcsolat: R20 jutalma az Everlight Keeper cím; nincs végtelen pénzszorzó vagy kötelező további biom. A háromdíszes cél három eltérő saját fészek deliveryje, nem ritkaságlottó, és csak kozmetikát ad.

## 6. Edzés és a húsz rebirth

Az első rebirth nem várhatja meg a V3 kb.14 órás B5 elérését. R1 követelménye2000 Speed, Lv8,20000 Cash,8 új hatch,3 különböző aktuális körös fészek delivery. Kötelező onlineidő0. Cél45–65 perc; középérték55, ingyenes játékosnál. A training új alapja biomonkénti permanent license: a jelenlegi T1–T6 modell és tulajdon megmarad, a szorzóikat nem szabad még egyszer rátenni. V4-ben az adott elért biom license-ét kell használni; a license ára60×referenciajövedelem, B1 ingyenes. Minden licence Lv1-es, aktuális biomjogot kér. Megőrzött régi treadmill-költés beszámítható a licencek árába legfeljebb az igazolt korábbi költésig, Cash-visszatérítés nélkül.

Work=licenseRate×activity×max(pass,boost,1)×party; majd F(S)=S+S²/4000 munkájához hozzáadjuk Work×dt×(1+.25r)-t. Activity: Pad1, Loop1.1, egyéb valid futás .7, idle .08; egy tickben csak egy. Paid maximum3, party1.25; technikai workcap=licenseRate×4.125, tehát a jogszerű Loop×3×1.25 nem veszít értéket. A régi biome-cap táblát és .08 additív alapot le kell cserélni; a régi futópad SpeedPerSecond nem maradhat párhuzamos erősítő. MaxSpeed60000, fizikai cap változatlan152. Rebirth után a megvett license a Speed ÉS rebirth alapján újra engedélyeződik, előre nem használható.

| Biom | Munka/s | License Cash | Referencia Cash/s |
| --- | ---: | ---: | ---: |
| B1 | 0.8 | 0 | 3 |
| B2 | 2 | 2 160 | 36 |
| B3 | 10 | 28 800 | 480 |
| B4 | 40 | 312 000 | 5 200 |
| B5 | 90 | 3 300 000 | 55 000 |
| B6 | 120 | 4 320 000 | 72 000 |
| B7 | 160 | 6 480 000 | 108 000 |
| B8 | 200 | 9 720 000 | 162 000 |
| B9 | 240 | 14 580 000 | 243 000 |
| B10 | 280 | 21 870 000 | 364 500 |
| B11 | 320 | 32 805 000 | 546 750 |
| B12 | 360 | 49 207 680 | 820 128 |
| B13 | 400 | 73 811 160 | 1 230 186 |
| B14 | 440 | 110 716 920 | 1 845 282 |
| B15 | 480 | 166 075 200 | 2 767 920 |

R1 ellenőrző modell: átlag activity .85, nincs pass/party, B2 licence megvétele kapunyitás után5 perccel. 0→400:440/(.8×.85)=647.06 s; utána300 s még B1 rate-en204 munka; marad2356/(2×.85)=1385.88 s. Összesen38.88 perc edzés-progresszió, plusz tutorial/vásárlási/rosszút miatti6–16 perc ≈45–55 perc. .65 activity esetén ugyanez49.9+6–16≈56–66 perc. A pénzfeltétel20000: hat B2 alap12/s pet72/s mellett278 s; a20000 költség így nem független óra-kapu. A hat pet beszerzése és legalább8 hatch az időcél része. Ezt nem mért játékosidőként kezeljük.

Rebirth előtt auto-collect történik, majd a megerősítés a teljes Cash+Uncollected lenullázását Cash50-re és a tételes veszteséget mutatja. Reset: Speed0 és kör hatch/delivery/online számlálói0. V4-ben a szint, XP és ClaimedLevel megmarad: a növekvő szintfeltétel élettartam-haladás, nem minden körben újrajátszandó XP-grind. A költség ellenőrzés, nem a reseten FELÜLI második levonás. Megmarad minden pet/tojás/hatch-progress, slotvásárlás, hatcher/ház, treadmill/license, fegyver/lőszer/speciális és equip, receipt/pass/boost, cím/collection/tutorial/settings/postaláda és tartós cooldown. Üres kéz, nincs folyamatban raid-transzfer, boss vagy heist. Nincs új hatch XP régi petre; szintjutalom élettartam során szintenként egyszer, régi tojás GUID nem számít új kör hatchfeltételébe. A körön belül vadon felvett és ténylegesen kikelt új tojás számít.

Petmegőrzés: a pet aktív, ha eredetbiomja az aktuális Speed ÉS rebirth szerint elérhető. A többi megmarad, de nem termel és nem adható el; kijelzés `Dormant — reach {biome} to restore income`. Slotot foglal, ezért szabad archiválás van, archivált pet0 income; visszahelyezés szabad helyre ingyenes. B1-es petek azonnal termelnek, magasabbak biomonként visszakapcsolnak. Ezzel nem termel a B15 pet már Speed0-nál milliókat.

A táblában a célidő az előző rebirth óta eltelt teljes aktív kör becslése; nem jogosultsági timer. A visszaépítés az adott sor rebirthje UTÁN, a sor Speedértékének újraeléréséhez számolt training-idő; minden addig elért licence tulajdonával, .85 aktivitással, r=új rebirth és cashvárakozás nélkül. A tervezett valós visszaépítés ehhez3–8 perc kezelési tartalék; a következő sor magasabb Speedje és pénze ezen felül munka.

| R | Speed | Lv | Cash | Új hatch | Különböző fészek | Income / training utána | Free bonus slot | Feloldás | Kör cél perc | Speed-visszaépítés perc |
| --- | ---: | ---: | ---: | ---: | ---: | --- | ---: | --- | --- | ---: |
| 1 | 2000 | 8 | 20 000 | 8 | 3 | 1.10× / 1.25× | +1 | Nutcracker | 45–65 | 28.71 |
| 2 | 4000 | 12 | 250 000 | 10 | 3 | 1.20× / 1.50× | +2 | Golem | 45–90 | 30.46 |
| 3 | 6000 | 14 | 2 000 000 | 10 | 3 | 1.30× / 1.75× | +3 | Yeti | 45–90 | 33.95 |
| 4 | 10000 | 16 | 8 000 000 | 10 | 3 | 1.40× / 2.00× | +4 | Krampus, GreatTree | 45–90 | 34.61 |
| 5 | 14000 | 18 | 30 000 000 | 10 | 3 | 1.50× / 2.25× | +5 | B6, Brute | 45–90 | 36.86 |
| 6 | 18000 | 20 | 86 400 000 | 10 | 3 | 1.60× / 2.50× | +6 | B7 | 60–120 | 36.31 |
| 7 | 22000 | 22 | 129 600 000 | 10 | 3 | 1.70× / 2.75× | +7 | B8 | 60–120 | 35.63 |
| 8 | 26000 | 24 | 194 400 000 | 10 | 3 | 1.80× / 3.00× | +8 | B9 | 60–120 | 34.78 |
| 9 | 30000 | 26 | 291 600 000 | 10 | 3 | 1.90× / 3.25× | +9 | B10 | 60–120 | 33.92 |
| 10 | 34000 | 28 | 437 400 000 | 10 | 3 | 2.00× / 3.50× | +10 | B11 | 60–120 | 33.08 |
| 11 | 38000 | 30 | 656 100 000 | 10 | 3 | 2.10× / 3.75× | +11 | B12 | 60–120 | 32.3 |
| 12 | 42000 | 32 | 984 153 600 | 10 | 3 | 2.20× / 4.00× | +12 | B13 | 60–120 | 31.56 |
| 13 | 46000 | 34 | 1 476 223 200 | 10 | 3 | 2.30× / 4.25× | +13 | B14 | 60–120 | 30.89 |
| 14 | 50000 | 36 | 2 214 338 400 | 10 | 3 | 2.40× / 4.50× | +14 | B15 | 60–120 | 30.26 |
| 15 | 54000 | 38 | 3 321 504 000 | 10 | 3 | 2.50× / 4.75× | +15 | Cosmetic rank | 60–120 | 29.68 |
| 16 | 55200 | 40 | 4 151 880 000 | 10 | 4 | 2.60× / 5.00× | +16 | Cosmetic rank | 60–120 | 28.47 |
| 17 | 56400 | 42 | 4 982 256 000 | 10 | 5 | 2.70× / 5.25× | +17 | Cosmetic rank | 60–120 | 27.39 |
| 18 | 57600 | 44 | 5 812 632 000 | 10 | 6 | 2.80× / 5.50× | +18 | Cosmetic rank | 60–120 | 26.41 |
| 19 | 58800 | 46 | 6 643 008 000 | 10 | 7 | 2.90× / 5.75× | +19 | Cosmetic rank | 60–120 | 25.51 |
| 20 | 60000 | 48 | 7 473 384 000 | 10 | 8 | 3.00× / 6.00× | +20 | Cosmetic rank | 60–120 | 24.7 |

R1–R15 distinct delivery az aktuális sor RequiredCurrentBiome biomjában számít; R16–R20 B15-ben4/5/6/7/8 különböző fészek. Minden sor saját új körének hatches száma, nincs20 kötelező ritka pet. R16–R20 címek rendre `Dawn Runner`, `Wish Guardian`, `Festival Captain`, `Horizon Herald`, `Everlight Keeper`; a +1 slot és szorzó ezeknél is jár. A pet újraaktiválás, ingyenes archiválás és license-visszakapcsolás együtt szükséges: bármelyik nélkül a visszaépítési becslés érvénytelen.

Gazdasági ellenőrző példa B6: hat12000/s pet=72000/s; r5 szorzóval108000/s. B6 rebirthár86.4M=800 s aktív teljes rosterrel. B15: referencia2 767 920/s, R14-nél6 643 008/s, R15 ár3 321 504 000 ≈500 s. R20 ár7 473 384 000, előtte r19 2.9× roster ≈8.03M/s, tehát ≈15.5 perc. A pénz a kör trainingjével párhuzamosan gyűlik. A ritka pet gyorsíthat, de az új körös hatch és a valódi Speed-kapuk nem vásárolhatók ki. A legnagyobb ár is1e12 Cash cap alatt van.

Megerősítés két lépés: `Rebirth {next}` → összesítés → `Confirm Rebirth`. Kötelező sorok: `Reset: Cash, Speed`; `Keep: Level, XP, Pets, Eggs, Upgrades, Purchases`; `Gain now: +1 Barn Slot`; pontos új income/training, kapacitás és feloldások. A dormant roster utáni azonnali valós income is legyen kiírva, ne a reset előtti szám ígérete.

## 7. Pajta, slotok és kapacitás

6 kezdő szabad hely,14 külön megvásárolható hely és rebirthenként1 ingyenes, összesen40. Kapacitás=6+megvett helyek+rebirth+legacyExtra; új profilnál legacyExtra0. A vásárlás száma külön mező, nem a következő fizikai slot indexe, ezért egy ingyenes bónusz nem ugrik át árlépcsőt. R20 vásárlás nélkül26 hely; teljesen kiépítve40. Az összes megvett hely és bónusz tartós.

A tutorial utolsó feltétele ezért nem lehet többé a már ingyen meglévő Slot4 megvétele: `Buy your first extra Barn Slot` az első,200 Cash-es vásárlást figyeli (`PurchasedSlotCount >= 1`). A már teljesített tutorialt a migráció nem indítja újra.

| Vásárlás sorszáma | Cash | Aktuális biom |
| --- | ---: | --- |
| 1 | 200 | B1 |
| 2 | 1 500 | B1 |
| 3 | 8 000 | B2 |
| 4 | 40 000 | B2 |
| 5 | 200 000 | B3 |
| 6 | 1 000 000 | B3 |
| 7 | 5 000 000 | B4 |
| 8 | 25 000 000 | B4 |
| 9 | 75 000 000 | B5 |
| 10 | 150 000 000 | B6 |
| 11 | 300 000 000 | B8 |
| 12 | 600 000 000 | B10 |
| 13 | 1 200 000 000 | B12 |
| 14 | 2 400 000 000 | B15 |

A meglévő100×88 pajta maradhat, belső dekorációját át kell rendezni. Nyolc oszlop X=−40,−29,−18,−7,+7,+18,+29,+40; öt sor Z=−20,−9,+2,+13,+24. 8×8-as padok, pet vizuális footprint legfeljebb6×6; a Giant pénzbónusza és méretjelvénye megmarad, a kirakatmodell skáláját limitáljuk. A középfolyosó6 stud széles (−3..+3), a többi rés3 stud. Minden slot és prompt a saját folyosójáról elérhető. A pad legszélső pontja X44, Z28: falbelső X48 és hátsó Z42 előtt elfér. Row-major index, új hely mindig a legkisebb üres index.

Az első szervizsáv Z−40..−26, főbejárat26 stud. Hat hatchervizuál a frontfalnál X−36,−22,−8,+8,+22,+36, Z−34; legfeljebb8×6 footprint, a középbejárat X±3 sávja szabad. Collect/lock a bejárat két oldalára helyezendő X±18,Z−42, delivery X0,Z−28; nem lehet a slotokkal fedés. A dekor széna és ládák fal melletti sekély látványelemekké válnak. A world lock-volume továbbra is az egész pajtát fedi, a modellek nem lóghatnak ki.

Kezdő hatcher2, maximum6. Vásárlás: 3. hatcher: 30000/B2; 4.: 3M/B4; 5.: 30M/B6; 6.: 300M/B10. A meglévő tulajdont legalább2-re emeljük, a3. megvett hatcher megmarad. A petek jövedelme csak elhelyezve és aktívan jár. Nyolc játékos mellett320 kirakatmodell: nem humanoid/NPC, kliensoldali animációt távolság alapján ritkítani kell; szerver income egy1 s tickben összegez.15 biomon110 fészek és185 konfigurált őr van (régi35+új150); a távoli Idle őrök altatandók, az aktív chase soha nem tűnhet el streaming miatt.

## 8. Rebirthhez kötött bossok

A rebirth a tartós hozzáférési feltétel; az aktuális biom-Speed a helyszín eléréséhez és a normál fegyvervételhez kell. A boss megjelenésekor csak az eligible belépett roster számít,1–8 fő; késői join nincs, kilépés nem csökkenti a HP-t, újracsatlakozó ugyanabba a rosterbe térhet vissza. Alap Snow Fluff, nincs megkövetelt speciális/lőszer vagy fizetős bónusz. A javasolt fegyvert és szintet a belépési kártya kiírja; fegyver nélkül a belépést technikailag a rebirth jogosítja, de a ready-check csak a névleges minimum DPS elérésével fogad el részvételt.

Tervezett effektív DPS=névleges×.60: .80 találat×.85 kitérés melletti tüzelés×.88235 minion/célváltás. A töltés már a névleges ciklus része, nem vonjuk le kétszer. Ez szigorúbb a WEAPONS.md70%-os céljánál. Solo és vegyes csapatnál TTK=HP/sum(effektív DPS); kiemelt burst/overkill miatt az első találat időpontja néhány másodperc eltérést adhat.

| Boss | R / aktuális biom | Ajánlott fegyver, ár, Lv | HP solo / 4 / 8 | Névleges / effektív DPS | TTK solo / 4 / 8 (s) | Limit |
| --- | --- | --- | --- | --- | --- | ---: |
| Nutcracker | R1 / B2 | W03, 20 000, Lv5 | 2400/2400/2400 | 45.0/27.0 | 88.89/22.22/11.11 | 180 |
| Golem | R2 / B3 | W05, 1 000 000, Lv10 | 6000/6000/6000 | 100.0/60.0 | 100.0/25.0/12.5 | 180 |
| Yeti | R3 / B4 | W07, 30 000 000, Lv15 | 14000/14000/14000 | 200.0/120.0 | 116.67/29.17/14.58 | 180 |
| Brute | R5 / B5 | W09, 350 000 000, Lv25 | 26000/26000/26000 | 350.0/210.0 | 123.81/30.95/15.48 | 180 |
| Krampus | R4 / B4 | W07, 30 000 000, Lv15 | 30000/75000/135000 | 200.0/120.0 | 250.0/156.25/140.62 | 300 |

R1 után B2-ben W03 20000 Cash, hat12/s pet×1.1 mellett253 s; Golemhez W05 1M, hat80/s×1.2 mellett1736 s. Yeti/Krampushoz W07 30M, hat650/s×1.3 mellett5917 s ≈99 perc, ez túl hosszú: magasabb B4 roster szükséges. Hat Royal Icing Pup1800/s×1.3 mellett2137 s ≈36 perc, vagy már megőrzött B4 petek. Ezért a boss nem kötelező az adott rebirth teljesítéséhez és a W07-vásárlást a R3 előtti körben érdemes célként jelezni. Brute W09 350M, hat5500/s×1.5 mellett7071 s ≈118 perc; hatWishglow Fox12000/s×1.5 mellett3241 s ≈54 perc. A feloldás nem ingyen fegyverígéret; boss ready-check csak a ténylegesen megvett megfelelő felszereléssel nyílik.

Mini timeout180 s az első támadástól ténylegesen éljen. Krampus300 s. Siker: legalább max(30,HP×.03) tényleges bossdamage és45 s aktív részvétel, vagy a rövidebb teljes fight legalább80%-a. Rövid, erős csapat nem büntethető a45 s miatt. Krampus Cash=min(50000,500+floor(.2×damage)), XP250,E26; E26 explicit eredetB5 marad. Mini sorrend Nutcracker/Golem/Yeti/Brute: Cash200/700/2400/8000, XP70/100/140/180, E10+P11 / E15+P17 / E20+P23 / E24+P28. A minik változatlan HP-ja miatt multiplayer könnyebb; nincsen létszám utáni pénzszorzó.

Kudarc/timeout: legalább45 s aktív részvétel ÉS max(30,HP×.01) tényleges bossdamage után Cash=min(aktív alapincome,biomref)×10, XP25, tojás nincs. Cash a belépéskori kisebbik értéken rögzül; siker és fail azonos személyes cooldown-keretet fogyaszt: mini600 s, Krampus1800 s UTC. Nincs öngyilkossággal újrafarmolható részjutalom. A jutalom idempotens encounter/user kulccsal postaládába kerülhet; telítettség nem500 Cash-váltás. A mobsebzés önmagában nem elég boss részjutalomhoz.

## 9. Cooperative Great Tree

A fa B5-ben egy közös mérföldkő, utána a pálya továbbmegy. Belépés R4 ÉS14000 Speed, szabad kéz, nincs boss/job/raid; party1–4 fő. A fa60 studos körében30 s lobby, mindenki külön `Join Heist` és `Ready`. Indításkor a roster és a létszám rögzül, késői csatlakozás nincs. A fegyver nem kötelező; külön event-interakciók adják a segítséget. A teljesítés saját `Beyond the Great Tree` milestone-t és elsőre `Tree Thief` címet ad. B6 továbbra is R5/18000: heist nem kötelező multiplayerfal és nem ad B15-tojást.

Carrier: a fát viszi, walk=normál walk×.9, tojáscarry-szorzó nincs; B5-nél136.8 stud/s. Escort:30 studon belül együtt mozog, az event `Snow Screen` gombjával egy vadászt .6 s-ra staggerel,6 s cooldown; az arénában a jelzett kapunál2 s interakcióval időzíthető védőfény. Decoy:40 studon belül `Ring Decoy`,2 s aggro,10 s cooldown; csak a heist vadászaira. Az event-képességek ingyenesek és minden résztvevőnél elérhetők, szerepváltás szabad. Escort maximum152 walk; carrierhez visszalassíthat.

Átadás:8 stud, fogadó beleegyezés, .4 s közös hold,5 s átadási cooldown; ellenőrzött egyetlen CarrierUserId váltás, átadás közben a fa nem klónozódik. Az új hordozó1 s catch-grace-t kap, ugyanazon csapatnak összesen csak5 s-ként; a .4 s alatt régi hordozó felel. Leejtés/halál/kilépés: fa az utolsó hiteles, járható helyen marad12 s-ig, roster-tag felveheti .4 s hold után. Timer nem áll meg. Mind kiesett vagy12 s alatt nincs felvétel: fail. Rejoin30 s-on belül ugyanahhoz az encounterhöz visszajöhet, ha a csapat még játszik; személyes aktív idő/score nem nullázódik. Solónál12 s alatt saját respawnos visszavétel lehetséges, teleport a fával tilos.

Carry limit300 s, cél a jelenlegi keleti Escape Arena, X280..600,Z−640..−340. Érkezés után10 s gathering: a fa a szánon, a közelben járó roster beléphet, távoli társ nem teleportálódik. Ezután45 s közös arénaszakasz, mindenki walk30; legalább egy aktív túlélő szükséges. A szán körüli három interakciózóna és a külön célpontot választó vadászok a csapattársakat is lekötik. Arénahalál után az adott játékos néző; legalább egy túlélő mellett siker lehetséges. A résztvevőket nem dobja ki a kapuzárás; kívülállót igen.

A világ összes fészekőre a saját fészkén marad. Csak elkülönített heist-vadászok keletkeznek:1 s fényjelzés legalább70 studra a hordozótól, célpont előtt nem elkerülhetetlen ütközési pályán. Carry speed=carrier×.9, arénában19→28.5; spawn-periódus az alábbi. Elhagyott vadász40 s vagy260 stud távolság után törlődik. A sebesség nem skálázódik a csapatmérettel.

| Roster | Carry hunter cap | Arena cap | Spawn interval s | Cash/jogosult | Teljes Cash |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 5 | 8 | 3.2 | 60000 | 60000 |
| 2 | 7 | 10 | 2.6667 | 69000 | 138000 |
| 3 | 9 | 12 | 2.2857 | 78000 | 234000 |
| 4 | 11 | 14 | 2.0 | 87000 | 348000 |

Jutalom jogosultanként XP450, fix E24→P28, Cash a táblából, event/house/rebirth nélkül. Rosterlétszámot nem a szerver játékosszáma adja, a menetközbeni kiesés nem skáláz újra. UTC személyes cooldown1800 s; cooldownos játékos segíthet, de ezt a lobby előre kiírja, további jutalmat nem kap. Egy E24/P28 B5-ös jutalom, az új biomoktól független. Siker után60 s, fail után25 s újranövés; ez nem nullázza a személyes cooldown-t.

Anti-AFK: legalább45 s tényleges aktivitás ÉS legalább30 pont ÉS (20 s hordás VAGY20 s escort VAGY legalább3 különböző telegráfos hullám aktív kikerülése az arénában). Hordás2pont/s, escort1pont/s, hatásos decoy/stagger5pont/alkalom legfeljebb20+20 pont. Escort csak30 studon belül, carrierrel együtt legalább8 stud/s valid mozgással, legfeljebb3 s megszakítással számít. Faltól távol, mozdulatlanul nem termel pontot. Decoy csak akkor hatásos, ha vadász célpontját valóban váltja; stagger csak üldöző, közelítő vadászon számít. Az aktív hullámkerülésnél szerveresen követett mozgás és a megjelölt veszélyzónából való időben kilépés kell, puszta túlélés nem pont.

Fail részjutalom: legalább a carry út50%-a ÉS ugyanaz az anti-AFK jogosultság után3000 Cash+25 XP, tojás nincs; ugyanazt1800 s reward-cooldownt fogyasztja. Faelvesztés, timeout, mindenki kiesése vagy elhagyása egyetlen encounter-lezárást indít. Szerverleállás nem automatikus siker: a résztvevői snapshot és jogosult részjutalom tartós napló alapján rendezhető, nem új heistként duplázva. A cooldownos segítő cím/milestone-t első teljesítéskor kaphat, gazdasági jutalmat nem.

HUD csak rosternek: `Bring the Great Tree to the Escape Arena`, `Carrier: {name}`, `Recover the tree: {seconds}s`, `Survive together: {seconds}s`, `Contribution: {points}/30`, `Reward ready in {time}`. A globális faüzenetek csak heistre jogosultnak menjenek.

## 10. Mentésmigráció és kivitelezői átadás

`ProgressionVersion=4` marker ugyanabban a sikeres, lease-elt profilírásban, mint az átalakított payload; ismétlés idempotens. Meglévő Cash/XP/Speed/rebirth változatlan a migrációkor, nincs automatikus rebirth. A régi0–5 rebirth darabszáma megmarad, új megfelelő feloldásokkal és azonnali ingyenes slotokkal. Meglévő income-bónuszt nem veszünk el: LegacyIncomeFloor=1+.15×migrációkoriRebirth; végső bonus=max(LegacyIncomeFloor,1+.10×aktuálisRebirth), nem a kettő szorzata. A reaktiválás mindenkinél egységesen a következő önkéntes rebirthkor indul; addig a régi profil meglévő aktív petjei legacy-kivétellel keresnek. Újonnan szerzett, még elérhetetlen eredetű petre ez nem terjed ki.

Régi slots3+s → PurchasedSlotCount=s; új capacity6+s+régiRebirth. Példa régi12 slot,r5:6+9+5=20, összes korábbi tárgy és index megtartva. A már megszerzett fizetős/egyedi extrahelyeket külön LegacyExtraSlots őrzi. Ha a későbbi rendszerben az összeg40 fölött lenne, legacy overflow inventory és ingyenes lapozható kirakat fogadja, jövedelmi jogát nem törli a migráció; új vásárlás40-nél megáll. Soha ne töröljünk petet/tojást a reconcile során azért, mert a régi Slot index nem fér az új rácsba: előbb GUID szerint szabad slotra helyezés, aztán tartós overflow-archívum, egyértelmű visszahelyezéssel.

Minden pet/tojás eredetét a poolregiszterből explicit OriginBiome-ra oldjuk fel. `^B(%d+)$` szükséges B10-től; bossE26→B5, heistE24→B5. Ismeretlen ID teljes payloadja tartós archívumba kerül, nem helyettesítő alap-petté; javításig nincs új jövedelem vagy sale. Pet GUID, mutation, size, hatchremaining, kedvencjelölés és tárolt tulajdon megmarad. Mailbox/RewardQueue rekordok stabil jutalomazonosító alapján összefésülendők, nem500 Cashre váltandók. Softlimit128 után tartós DeferredGrant naplóba kerül az eredeti jutalom; később ugyanazzal az ID-val kézbesíthető. A gazdasági jóváírást és cooldown-t ugyanazon naplótranzakcióhoz kell kötni.

A régi LauncherTier→W01/W03/W05/W07 migráció és az aktuális Weapons/Weapon, Snowballs/Snowball, Specials/Special mezők megmaradnak; itt nem vezetünk be velük versenyző OwnedWeaponIds sémát. Megvett passok, receiptek, boostidő, skinek és hatályos cooldownok változatlanok. Régi szerververzió nem írhat V4 mentésre. A migrációt nem szabad loadhiba esetén üres alapadatokból véglegesíteni.

A kivitelezés érinteni fogja: biome-regiszter, Data.HighestBiome/eligibility, Speed cap/helper, edzéslicencek, pet/egg/look/model poolok, jutalomreferenciák/sell cap, gate signage, mini aréna belépés, admin teleportlista, heist fix reward, Map/Mountains/TrackBuilder/Scenery/HubDecor és kliens világítás. A jelenlegi `^G%d$`, `^B%dGround$` minták is többjegyűekre cserélendők. A régi scope és GDD darabszám nem validáció. A JSON nem automatikusan require-olható Luau: kódgenerálás/import és szerveroldali integráció szükséges.

## 11. Ellenőrzés és nyitott mérés

A leadott fájlok UTF-8 BOM nélkül készültek, a Markdown táblák a JSON-adatokból generálva. Statikusan ellenőrzött:15 biom,10 új,110 fészek,185 őr, minden biom≥6 fészek, poolonként1000 súly, pet ID-egyediségek, határok folytonossága, húsz rebirth,40 férőhelyes rács, árak és szorzók, négy tojásméret menekülési előjele és solo/4/8 boss TTK. A numerikus rebuild-idők F-integrálból származnak; nem Studio-tesztek.

Megvalósítás után nyitott: friss profil45–65 perces R1 útja vásárlási és petbeszerzési késéssel; .65/.85 aktivitás; R5/R10/R15/R20 teljes gazdasági kör; ward legrövidebb út és méretenként0/.6 s megállás; flanker útvonal és .1 s tick; mobil navigáció;1/2/4 fős heist halál/disconnect/rejoin/AFK; bossok tényleges lövés- és dodge-ideje; migráció megismétlése és savehiba;8-player streaming/FPS/memória. Kiemelt kockázat: a szűk3 studos mellékfolyosókat tényleges avatarokkal ellenőrizni kell. A megnyitandó fő place a README szerinti `Steal the XMAS.rbxl`; e tervezési munkában nem nyitottam és nem mentettem Studio place-t.

