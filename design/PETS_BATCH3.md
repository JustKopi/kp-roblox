# Steal The XMas – 3. petcsomag (P41–P60)

Dátum: 2026-12-03. **Tervezési javaslat**, nem bekötött játéktartalom. A kísérő `pets_batch3.json` húsz önálló pet teljes adat- és modellbriefjét tartalmazza. A `src/` változatlan.

## Alapötlet és illeszkedés

Pontosan **10 állat és 10 karácsonyi lény**, biomonként két-két típus. A rét otthonos zöld–piros formáit a mentás cukorkák, jéglámpások, süteményes óraszerkezetek, majd sarki fényes ünnepi figurák követik. Minden név és modellprompt angol; a JSON `Description` mezője magyar tervezői leírás, nem közvetlen UI-szöveg. A fogalmak saját kombinációk, konkrét szereplő vagy ismert franchise vizuális jegyeinek átvétele nélkül.

Források: `GDD_v2.md` (különösen 5., 6., 14. és 21. fejezet), `MODEL_REGISTRY.md`, az aktuális `PetLooks.luau`, `GameConfig/Pets/P01..P30.luau`, `GameConfig/Eggs.luau` és `GameConfig/init.luau`. A bevételhez a jelenlegi forráskód számai az irányadók.

A P31–P40 **modellazonosítók**, amelyeket a `PetLooks.Apply` a P01–P30 hat gazdasági fokozatához rendel biomonként két fajként. Nem harminc plusz tíz mentett petfajról van szó. A P41–P60 itt húsz új gazdasági petazonosító és húsz saját modell terve; nincs új Frosted/Radiant fokozatsor. A már meglévő tíz faj neve és megjelenése megmarad.

## Áttekintés

A bevétel alap Cash/s, Plain + Regular méret, ház-, rebirth- és eseményszorzó nélkül. Az Egg/pool oszlopban a szám a végleges, 100 összsúlyú petpoolban kapott súly. A Type gépi értékei: animal = állat, entity = karácsonyi lény.

| Id | Name | Type | Biome | Rarity | Income (Cash/s) | Egg/pool |
| --- | --- | --- | --- | --- | ---: | --- |
| P41 | Holly Button Mouse | animal | B1 Tinsel Meadow | Common | 1 | E01 Bauble Bud / 20 |
| P42 | Ribbon Acorn Squirrel | animal | B1 Tinsel Meadow | Common | 2 | E02 Woolwrap / 20 |
| P43 | Tinsel Sprout | entity | B1 Tinsel Meadow | Uncommon | 3 | E03 Holly Parcel / 20 |
| P44 | Stocking Shuffle | entity | B1 Tinsel Meadow | Uncommon | 4 | E04 Candle Drop / 20 |
| P45 | Sleighbell Robin | animal | B2 Peppermint Pass | Uncommon | 12 | E06 Candy Twist / 20 |
| P46 | Peppermint Lop | animal | B2 Peppermint Pass | Rare | 16 | E07 Mint Bonbon / 20 |
| P47 | Cocoa Cupkin | entity | B2 Peppermint Pass | Rare | 22 | E08 Sugar Ribbon / 20 |
| P48 | Mintwheel Mirth | entity | B2 Peppermint Pass | Epic | 30 | E09 Peppermint Lantern / 20 |
| P49 | Lantern Pebble Seal | animal | B3 Glacier Lanterns | Rare | 80 | E11 Ice Pebble / 20 |
| P50 | Frostmitt Bear | animal | B3 Glacier Lanterns | Epic | 110 | E12 Glacier Wrap / 20 |
| P51 | Snowglobe Wink | entity | B3 Glacier Lanterns | Epic | 150 | E13 Frost Lantern / 20 |
| P52 | Candlebeam Cheery | entity | B3 Glacier Lanterns | Legendary | 210 | E14 Crystal Carol / 20 |
| P53 | Gingergear Beaver | animal | B4 Gingerclock Ridge | Epic | 650 | E16 Ginger Button / 20 |
| P54 | Toffee Pocket Hamster | animal | B4 Gingerclock Ridge | Legendary | 900 | E17 Cookie Parcel / 20 |
| P55 | Gingerstep Cottage | entity | B4 Gingerclock Ridge | Legendary | 1300 | E18 Toffee Clock / 20 |
| P56 | Carolclock Cadet | entity | B4 Gingerclock Ridge | Mythic | 2600 | E20 Molasses Monarch / 1 |
| P57 | Aurora Ribbon Swan | animal | B5 Aurora Crown | Legendary | 5500 | E21 Aurora Bauble / 20 |
| P58 | Crowncloud Lamb | animal | B5 Aurora Crown | Legendary | 8000 | E22 Prism Parcel / 20 |
| P59 | Prism Parcel Pal | entity | B5 Aurora Crown | Mythic | 18000 | E24 Solstice Bell / 20 |
| P60 | Solstice Starlet | entity | B5 Aurora Crown | Secret | 45000 | E25 Evernight Star / 1 |


## Petenkénti karakter és modellbrief

A promptok közvetlenül használható angol, legfeljebb 25 szavas vizuális briefek. Az animáció egysoros mozgáscél, nem új animációs script. A színek angol palettanevek; a fekete szem és a mosoly apró kontrasztrészlet lehet.

Minden figura elölnézetű, álló/támaszkodó generálási pózt kap, a repülők is letett lábbal és enyhén nyitott szárnnyal. A díszek, sálak, sapkák, szemek és száj a hordozó Body vagy Head meshbe kerüljenek; nincs külön címke, szöveg vagy logó, illetve külön nevű dekoralkatrész. A Head mindig valódi, külön arcot hordozó tömeg. A felsorolt nevekből egy-egy animálható mesh készüljön. A törzs legyen Body; a kétlábúaknál Foot1 bal, Foot2 jobb, négylábúaknál Foot1/2 elöl, Foot3/4 hátul. A fülek és szárnyak párosak, geometriailag is a megfelelő oldalra kerüljenek.

### P41 – Holly Button Mouse

Kíváncsi kisegér, aki minden masni alá bekukkant. Krémszínű, kerek testét piros sál és a füle tövébe simuló zöld magyaldísz teszi ünnepivé; vastag, ívelt farka messziről felismerhető.

- **prompt:** Cute chunky low-poly toy cream mouse, red scarf, green holly ears; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2, Foot3, Foot4, Tail, EarL, EarR
- **idle:** Softly bounces, twitches ears, and swishes its curved tail.
- **colors:** Cream, Christmas red, Pine green

### P42 – Ribbon Acorn Squirrel

Gondos kis gyűjtögető, aki képzeletbeli diókat számol. Kakaóbarna teste, rövid lábai és makkformára kerekített krémszínű bozontos farka saját sziluettet ad; nyakán nagy piros masni ül.

- **prompt:** Cute chunky low-poly toy cocoa squirrel, red ribbon, cream acorn-shaped tail; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2, Foot3, Foot4, Tail, EarL, EarR
- **idle:** Bobs its head and gently curls its oversized tail.
- **colors:** Cocoa brown, Christmas red, Cream

### P43 – Tinsel Sprout

Lelkes kis karácsonyfa, aki mindenkinek elsőként integetne a lombjával. Három tömzsi lombszint a teste, lekerekített arany csillagarc a feje, két piros csizma a lába; a gömbdíszek a testbe épülnek.

- **prompt:** Cute chunky low-poly toy smiling green Christmas sapling, gold star face, red boots; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2
- **idle:** Sways its layered body and takes tiny alternating steps.
- **colors:** Pine green, Gold, Christmas red

### P44 – Stocking Shuffle

Örökké jókedvű, kissé félénk zoknilény. Piros zsákteste fölött krémszínű, különálló mandzsettafej mosolyog; az oldalra forduló zokniorr és két zöld papucsláb könnyen olvasható formát ad.

- **prompt:** Cute chunky low-poly toy red stocking creature, cream cuff face, green slipper feet; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2
- **idle:** Bounces on slipper feet while its cuff-shaped head tilts.
- **colors:** Christmas red, Cream, Pine green

### P45 – Sleighbell Robin

Társaságkedvelő vörösbegy, aki mindig képzeletbeli csilingelésre táncol. Kerek piros mellkasán arany csengőforma domborodik, krémszínű szárnyai rövidek és vastagok; a csengő nem külön animált alkatrész.

- **prompt:** Cute chunky low-poly toy red robin, cream wings, gold bell chest; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, WingL, WingR, Foot1, Foot2, Tail
- **idle:** Bobs gently above its perch and makes soft wing flaps.
- **colors:** Christmas red, Cream, Gold

### P46 – Peppermint Lop

Nyugodt, bújós nyuszi, aki a cukorkaösvény mellett szundikál. Hosszú, lekonyuló fülein piros csíkok futnak, krémszínű bundáját mentazöld csokornyakkendő töri meg; nincs vékony, törékeny szőrrészlet.

- **prompt:** Cute chunky low-poly toy cream lop rabbit, red striped ears, mint bow; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2, Foot3, Foot4, Tail, EarL, EarR
- **idle:** Makes small hops and lets its thick floppy ears sway.
- **colors:** Cream, Christmas red, Mint green

### P47 – Cocoa Cupkin

Vendégváró bögrelény, aki úgy bólogat, mintha meleg italt kínálna. Tömzsi piros bögréje a test, nagy krémszínű pillecukor az arcot hordozó fej; a vastag fül a testhez olvad, a mentaszínű lábak külön mozognak.

- **prompt:** Cute chunky low-poly toy red cocoa mug creature, cream marshmallow head, mint boots; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2
- **idle:** Waddles on short boots and nods its marshmallow head.
- **colors:** Christmas red, Cream, Mint green

### P48 – Mintwheel Mirth

Vidám cukorkakerék-lény, aki minden megérkezésnél kis örömtáncot jár. Mentazöld, piros mintás korongfeje egy rövid galléros test fölött ül; mosolya elöl van, a fej csak finoman billen, nem kell folyamatos forgatás.

- **prompt:** Cute chunky low-poly toy mint candy pinwheel sprite, red collar, cream boots; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2
- **idle:** Gently rocks its round head and bounces on alternating feet.
- **colors:** Mint green, Christmas red, Cream

### P49 – Lantern Pebble Seal

Békés fókakölyök, aki pihenés közben kavicsnak tetteti magát. Jégkék, csepp alakú teste krémszínű arcot és arany lámpásmintát kap; két rövid támasztóláb és egy széles hasi uszony teszi lehetővé a játékos totyogást.

- **prompt:** Cute chunky low-poly toy ice-blue seal pup, cream face, gold lantern chest; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2, Tail, Flipper
- **idle:** Waddles on two short feet and rocks its broad flipper.
- **colors:** Ice blue, Cream, Gold

### P50 – Frostmitt Bear

Álmos, barátságos jegesmedvebocs, aki mindenkit nyugodtan figyel. Négy tömzsi mancsán jégkék kesztyűformák ülnek, krémszínű fejét kis kerek fülek keretezik, arany sálja vastagon a testhez simul.

- **prompt:** Cute chunky low-poly toy cream polar bear cub, ice-blue mittens, gold scarf; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2, Foot3, Foot4, Tail, EarL, EarR
- **idle:** Shifts its weight between chunky paws and nods sleepily.
- **colors:** Cream, Ice blue, Gold

### P51 – Snowglobe Wink

Álmodozó hógömblény, aki a gleccser fényét őrzi. Arany talapzatteste fölött opálos jégkék gömbfej mosolyog; a hópihék krémszínű, felületi díszek, ezért az arc átlátszó üveg és belső részecskék nélkül is látható.

- **prompt:** Cute chunky low-poly toy snow-globe sprite, ice-blue dome face, gold base, cream boots; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2
- **idle:** Bobs its globe head and shuffles its rounded boots.
- **colors:** Ice blue, Gold, Cream

### P52 – Candlebeam Cheery

Derűs gyertyalény, aki kicsi fényfoltként járja a jégösvényt. Krémszínű viaszteste fölött lekerekített arany cseppfej ül, azon van az arc; a játékos fényforma szilárd játékalkatrész, a két csizma jégkék.

- **prompt:** Cute chunky low-poly toy cream candle creature, gold teardrop head, ice-blue boots; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2
- **idle:** Sways softly and tilts its rounded glowing head.
- **colors:** Cream, Gold, Ice blue

### P53 – Gingergear Beaver

Szorgalmas kis barkácsoló, aki képzeletbeli süteményhidakat ellenőriz. Mézeskalácsbarna testét krémszínű mázcsíkok fogják össze; lapos, lekerekített fogaskerékmintás arany farka külön mozog, élei puhák.

- **prompt:** Cute chunky low-poly toy gingerbread beaver, cream icing trim, gold cog-shaped tail; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2, Foot3, Foot4, Tail, EarL, EarR
- **idle:** Nods industriously and slowly swishes its broad paddle tail.
- **colors:** Gingerbread brown, Cream, Gold

### P54 – Toffee Pocket Hamster

Izgatott hörcsög, aki mindig úgy néz ki, mintha túl sok ünnepi falatot gyűjtött volna. Karamellbarna teste nagy krémszínű pofazacskókat és arany, számjegyek nélküli óramintát kap; a minta nem igényel új alkatrésznevet.

- **prompt:** Cute chunky low-poly toy toffee hamster, cream cheeks, gold clock belly; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2, Foot3, Foot4, Tail, EarL, EarR
- **idle:** Bounces lightly and turns its oversized cheeks side to side.
- **colors:** Toffee brown, Cream, Gold

### P55 – Gingerstep Cottage

Otthonos kis mézeskalácsház, aki mindig helyet keres a következő ünnepségnek. A házdoboz a test, a vastag krémszínű tető homlokzatán ülő arc a külön fej; két piros csizmán sétál, ablaka és ajtaja a test felületi dísze.

- **prompt:** Cute chunky low-poly toy walking gingerbread cottage, cream roof face, red boots; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2
- **idle:** Rocks its roof-shaped head and takes short marching steps.
- **colors:** Gingerbread brown, Cream, Christmas red

### P56 – Carolclock Cadet

B4 ritka díszdarabja egy udvarias, mosolygó fajátékkatona. Piros, hordó alakú kabátját arany óramotívum, kerek állát és vastag sapkáját puha ívek jellemzik; a karok a testre festett díszek, kezében nincs tárgy.

- **prompt:** Cute chunky low-poly toy smiling red wooden toy soldier, gold clockwork hat, cream boots; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2
- **idle:** Makes tiny parade steps and gives a gentle head bow.
- **colors:** Christmas red, Gold, Cream

### P57 – Aurora Ribbon Swan

Méltóságteljes, mégis kíváncsi hattyú, aki a sarki fényt követi. Krémszínű teste mellett mentazöld, szalagmintás szárnyak nyílnak; rövid, vastag nyaka a fej része, lilás csillagbóbitája tömör és lekerekített.

- **prompt:** Cute chunky low-poly toy cream swan, mint ribbon wings, lilac star crest; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, WingL, WingR, Foot1, Foot2, Tail
- **idle:** Gently hovers, flaps its broad wings, and bows its head.
- **colors:** Cream, Mint green, Lilac

### P58 – Crowncloud Lamb

Bújós sarki bárány, aki felhőnek képzeli a bundáját. Krémszínű, nagy gömbfürtjeit kevés lila gyapjúforma tagolja; fején alacsony arany csillagkorona ül, külön kiálló hegyes részletek nélkül.

- **prompt:** Cute chunky low-poly toy cream arctic lamb, lilac wool curls, gold star crown; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2, Foot3, Foot4, Tail, EarL, EarR
- **idle:** Bounces its rounded wool body and flicks its soft ears.
- **colors:** Cream, Lilac, Gold

### P59 – Prism Parcel Pal

Nagylelkű ajándéklény, aki örömmel tipeg a többi pet mellé. Lila doboztestét mentaszínű szalag fogja át; különálló arany masnifeje közepén van az arc, a két alacsony láb stabilan tartja a nagy tömeget.

- **prompt:** Cute chunky low-poly toy lilac gift creature, mint ribbon, gold bow face; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2
- **idle:** Sways its box body and bobs its bow-shaped head.
- **colors:** Lilac, Mint green, Gold

### P60 – Solstice Starlet

A csomag fő gyűjtői díszdarabja egy apró, boldog ünnepi csillaglény. Rövid arany teste fölött túlméretezett, öt lekerekített ágú csillagfej ragyog; lila sál és mentaszínű csizmák teszik felismerhetővé külön részecskeeffekt nélkül is.

- **prompt:** Cute chunky low-poly toy gold rounded Christmas star creature, lilac scarf, mint boots; readable silhouette, facing forward, standing pose, no text/logos.
- **partNames:** Body, Head, Foot1, Foot2
- **idle:** Gently bounces, sways its star-shaped head, and makes tiny steps.
- **colors:** Gold, Lilac, Mint green

## Tojás- és poolintegráció

Nem kell új tojásazonosító: az alábbiak a meglévő díszgömbök **teljes új PetPooljai**, nem a jelenlegi 100-ra ráadandó pluszsúlyok. Az új sor mindig a megjelölt meglévő pet súlyából kap. Minden sor összege pontosan 100; súly = feltételes százalék az adott tojásnál. A spawn-weight, hatch-idő, ritkaság és biome változatlan, így B1–B5 spawn-összsúlya továbbra is 1000.

| Egg | Teljes javasolt PetPool | Összeg | Új pet esélye normál biome-spawnonként |
| --- | --- | ---: | ---: |
| E01 Bauble Bud | P01: 50, P02: 30, P41: 20 | 100 | P41: 10.4% |
| E02 Woolwrap | P02: 50, P03: 30, P42: 20 | 100 | P42: 5.6% |
| E03 Holly Parcel | P03: 50, P04: 30, P43: 20 | 100 | P43: 2.8% |
| E04 Candle Drop | P04: 50, P05: 30, P44: 20 | 100 | P44: 1.1% |
| E06 Candy Twist | P07: 50, P08: 30, P45: 20 | 100 | P45: 10.4% |
| E07 Mint Bonbon | P08: 50, P09: 30, P46: 20 | 100 | P46: 5.6% |
| E08 Sugar Ribbon | P09: 50, P10: 30, P47: 20 | 100 | P47: 2.8% |
| E09 Peppermint Lantern | P10: 50, P11: 30, P48: 20 | 100 | P48: 1.1% |
| E11 Ice Pebble | P13: 50, P14: 30, P49: 20 | 100 | P49: 10.4% |
| E12 Glacier Wrap | P14: 50, P15: 30, P50: 20 | 100 | P50: 5.6% |
| E13 Frost Lantern | P15: 50, P16: 30, P51: 20 | 100 | P51: 2.8% |
| E14 Crystal Carol | P16: 50, P17: 30, P52: 20 | 100 | P52: 1.1% |
| E16 Ginger Button | P19: 50, P20: 30, P53: 20 | 100 | P53: 10.4% |
| E17 Cookie Parcel | P20: 50, P21: 30, P54: 20 | 100 | P54: 5.6% |
| E18 Toffee Clock | P21: 50, P22: 30, P55: 20 | 100 | P55: 2.8% |
| E20 Molasses Monarch | P23: 97, P24: 2, P56: 1 | 100 | P56: 0.005% |
| E21 Aurora Bauble | P25: 50, P26: 30, P57: 20 | 100 | P57: 10.4% |
| E22 Prism Parcel | P26: 50, P27: 30, P58: 20 | 100 | P58: 5.6% |
| E24 Solstice Bell | P28: 50, P29: 30, P59: 20 | 100 | P59: 1.18% |
| E25 Evernight Star | P29: 97, P30: 2, P60: 1 | 100 | P60: 0.001% |

A JSON `Pools` mezője csak az adott új pet céltojását és végleges súlyát tartalmazza; a régi sorok csökkentéséhez a fenti teljes táblát kell használni. E05, E10, E15, E19, E23 és E26 teljes poolja változatlan. Az összes régi pet továbbra is elérhető. E20-ban P24 súlya 2 marad; E25-ben P30 súlya szintén 2 marad, így egyik régi csúcsjutalom esélye sem csökken.

A tutorial E01/P01, a Golden Bauble Rain E01/P02, a Rivalry E01/P03 és a garantált mini-boss petek felülírásai maradjanak érvényben: ezek nem használják az új normál poolt. E26 bossjutalom nem kap új petet; a kezdők számára elérhető boss így nem ad új rövidítést a batch ritkaságaihoz.

P56 csak E20 normál pooljában 1%: B4 összes normál új fészektojására vetítve 0,5% × 1% = **0,005%** (1/20 000 várható spawn). P60 csak E25 normál pooljában 1%: B5-re 0,1% × 1% = **0,001%** (1/100 000 várható spawn). Ezek nem játékosonkénti garantált próbálkozásszámok vagy megszerzési idők; a pet már spawnkor látható, és a játékos választhat, melyik tojást viszi haza. P30 normál B5-esélye továbbra is **0,002%**, E26-ban 2%. Nincs új pity vagy fizetett szerencseszorzó.

## Egyensúly és gazdasági hatás

Az új fajok a saját biomjuk meglévő bevételi sávjában maradnak. B1: 1–9, B2: 12–60, B3: 80–450, B4: 650–3800, B5: 5500–45000 Cash/s a régi referencia. A csomag ezt nem emeli meg; P60 a P30 45000-es csúcsát éri el. A ritkaság gyűjtői gyakoriságot is jelent, nem globális, biomoktól független bevételi szintet.

A 20-ból 19 új pet pontosan annyit termel, mint az a régi pet, amelytől súlyt kap, és annak ritkaságát is követi. Így e 19 pool várható alapbevétele és ritkaságonkénti hatch XP-eloszlása változatlan. P56 a P23 Mythic, 2600-as oldalváltozata; ritka megjelenése gyűjtői cél, nem új bevételi fölény.

Egyetlen tudatos kivétel P60: E25-ben P29 Mythic súlya 98-ról 97-re csökken. P30 Secret 2 pontja megmarad; P60 további 1 Secret pontot kap, ezért az összes Secret feltételes esély E25-ben **2%-ról 3%-ra** nő. A konkrét P30 esélye változatlan, a Secret kategória gyűjtése enyhén könnyebb. E25 várható alapbevétele 28340-ről 28510-re nő (+170, +0,600%); normál B5 spawnra vetítve ez csak +0,17 Cash/s pet-alapbevétel. E25 várható hatch XP-je a GDD 90/150 Mythic/Secret értékeivel 91,2-ről 91,8-ra nő; B5 spawnra vetítve +0,0006 XP.

Az alábbi számítás nem a játékos tényleges Cash/s termelése: egy normál új fészektojásból kapott pet **várható alap IncomePerSecond értéke**, a jelenlegi spawn- és petpool súlyokkal, mutáció és méret nélkül, szelekció, futás, keltetés és lopás nélkül.

| Biome | Jelenlegi várható alap IncomePerSecond | Javasolt | Eltérés |
| --- | ---: | ---: | ---: |
| B1 | 2.06530 | 2.06530 | +0.00000 |
| B2 | 17.32380 | 17.32380 | +0.00000 |
| B3 | 118.51000 | 118.51000 | +0.00000 |
| B4 | 990.92000 | 990.92000 | +0.00000 |
| B5 | 9025.34000 | 9025.51000 | +0.17000 |

A mutáció, méret, ház, rebirth és event továbbra is a meglévő szorzókkal működjön; az új entitásoknak nincs külön bónusztermelése. Az album 30 mentett gazdasági petfajról 50-re bővül, nem 60-ra: P31–P40 továbbra is kinézeti modellkulcs. A gyűjtés hosszabbodhat, de nincs szükség új pénzcapre vagy kapuátárazásra ebből a csomagból.

## Bekötési és mentéskompatibilitási megjegyzések

1. Későbbi implementációkor a petlistához hozzáfűzendő P41–P60; P01–P30 Id, sorrend, bevétel és ritkaság megmarad. P31–P40 meglévő modellkulcsai sem változnak. Nem történik régi pet vagy kollekció átnevezése új mentett ID-ra.
2. Minden új konfiguráció kapjon explicit `Model = Id` értéket, a modell pedig a `ReplicatedStorage.Models.P41..P60` alatt legyen. Ez lényeges: a jelenlegi `PetLooks.Apply` csak a `Model` nélküli peteket képezi a régi fajokra; explicit modell nélkül az új nevek is felülíródnának. Az új fajok saját alapkinézetet kapnak, nincs automatikus Frosted/Radiant előtag. Az ilyen tiernév és a tényleges Frosted mutáció külön fogalom.
3. A JSON `Kind` szemantikus faj-/formatípus, nem meglévő animációs enum. A procedurális kliens a rig részeit vizsgálja: WingL/WingR esetén lebegő szárnyas mozgást, Flipper esetén totyogást választ. Ezért a madarak enyhe lebegése szándékos; a fóka Flipper része egyetlen széles hasi uszony. A többi figura lábas, test-/fejbillegéses mozgást használ. Az egyedi idle-mondatok művészeti célok, pontos ritmusuk Studio-ellenőrzést igényel.
4. A táblázat csak újonnan sorsolt tojásokra érvényes. Már mentett/kézben tartott/Inboxban vagy folyó átadásban lévő tojás előre kiválasztott PetId, mutáció, méret, GUID és hátralévő hatch ideje maradjon meg; tulajdonváltás vagy újracsatlakozás nem sorsolhat újra. Nincs szükség mentési séma cseréjére pusztán az új ismert ID-k miatt.
5. Az ismert ID-k validátora, név- és kollekciólista bővítendő ugyanabban a későbbi kiadásban, a poolok aktiválása előtt. Régi és új szerver közötti visszalépést kerülni kell: a régi build számára P41–P60 ismeretlen, ezért kiadáskor szerververzió-váltás és visszaállításkor az ID-ket továbbra is ismerő konfiguráció szükséges. A terv logikai mentéskompatibilitás, nem már lefuttatott DataStore-migrációs teszt.
6. A modellekhez új generálás szükséges; meglévő boss vagy dekoráció másolata nem számít új petmodellnek. A generálás után valódi assetazonosítóval frissítendő a modellregiszter. A JSON nem állítja, hogy ezek az assetek már elkészültek.

## Ellenőrzés és következő művészeti lépés

A két fájl gépi ellenőrzése: érvényes JSON; P41–P60 egyedi és hiánytalan; 10/10 típuseloszlás; biomonként 2 állat + 2 lény; létező biome, rarity és egg; pozitív egész bevétel és súly; 100-as teljes poolok; minden régi pet továbbra is elérhető; legfeljebb 25 szavas promptok; kizárólag engedélyezett, egyedi partnevek; 2–3 főszín; dokumentum/JSON egyezés; forrásfájlok változatlansága.

Nem történt meshgenerálás, moderációs próba vagy Studio Play teszt. Következő lépés: P43, P51, P56 és P60 mintamodell generálása, szegmentálásának és arcának ellenőrzése, majd a többi 16 modell. Studio-ban ellenőrizendő az álló alappóz, a kis méretben felismerhető sziluett, a Body/Head/Foot részek mozgása és a Wing/Flipper automatikus mozgásmód; mobilon a 96 petes karámnézet teljesítménye is.
