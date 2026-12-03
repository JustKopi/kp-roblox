# Hub dekoráció – elhelyezési terv

A `HubDecor.hubLife(parent)` belső függvényt a `HubDecor.Build` hívja. Az elrendezés fix, véletlen eltolás nincs. A koordináták világkoordináták, studban; a táblázatban az épületek talajközéppontja szerepel. A játékosnak megjelenő biome-nevek és sebességfeliratok angolul maradnak.

## Új életképek

| Elem | Hely (X, Y, Z) | Kialakítás |
| --- | --- | --- |
| HollyWarmingCabin | (-110, 0, -615) | 24 × 18-as rönkház, piros nyeregtető hóval, fa oromfalak, két meleg ablak, füstölgő kémény. Eleje +Z felé néz. |
| FirWarmingCabin | (110, 0, -615) | Az előző zöld tetős párja, ugyancsak +Z felé néz. |
| Faházak előtti padok | (-103, 0, -599), (117, 0, -599) | Zöld támlás, 8 stud hosszú padok. |
| Faházak előtti tűzkosarak | (-115, 0, -598), (105, 0, -598) | Fém tűzkosár, Fire effekt és meleg fény. |
| Faházak lámpásai | (-120, 0.3, -603), (100, 0.3, -603) | Kis meleg fényű lámpások. |
| CocoaDiningHut | (-154, 0, -360) | Nyitott, négyoszlopos étkező, 32 × 22-es tető hóval. Teljes tetővetület kb. X -172..-136, Z -374..-346. |
| Hosszú asztalok | (-154, 0, -365), (-154, 0, -355) | Két 23 stud hosszú asztal, piros futóval, összesen négy paddal, nyolc kakaós bögrével és nyolc süteménnyel. A bögrék füle és kakaófelszíne külön kis Part. |
| Étkező lámpásai | (-168, 1, -360), (-140, 1, -360) | Két kis lámpás; a négy oldal nyitva marad. |

A faházak homlokzatán egy-egy, az étkező két oszloppárja között további két lelógó fényfüzér van. A vezeték is látszik, a színes izzók Neon anyagúak.

## Kisebb díszek

| Elem | Elhelyezés |
| --- | --- |
| 8 karácsonyfa | X = -85 és 85; mindkét oldalon Z = -220, -100, 20, 140; Y = 0. Modellmagasság legfeljebb 18, vízszintes méret legfeljebb 12 stud. |
| Fadíszek, fények | Fánként 12 színes gömb, emelkedő spirálban, Y = 3..13.45. Váltakozó Neon és sima felületek. |
| 8 ajándékhalom | Minden fa mellett három ajándék: X = fa.X - 4, fa.X - 1, fa.X + 2; Z = fa.Z + 8; Y = 0. Magasság 2.2, 2.6, 3 stud. |
| 4 havas fenyő | X = -210 és 210, Z = -600 és -350; Y = 0. SnowyRedwood, legfeljebb 25 magas és 12 széles. |
| 4 hókupac | Az előző fákhoz képest (+10, 0, +6) eltolás; SnowPile, legfeljebb 6 széles. |
| 2 hóember | (-60, 0, -605), (60, 0, -605); legfeljebb 7 magas, 6 széles. |
| 2 cukorbot | (-60, 0, -630), (60, 0, -630); legfeljebb 9 magas, 4 széles. |
| Déli oszlopos fényfüzérek | Nyugaton X = -146 és -174, keleten X = 146 és 174; minden oszlop Z = -630, magasság 10. A végpontokon lámpások. |

## Biome-útjelzők

A `World.Build` dekorációs ciklusában a `d.Model == "Gate"` ága a régi boltív helyett külön fatáblát épít. A Village `woodSign()` megjelenését helyben másolja: két hengeres rönkoszlop, kőtalpak, keretezett deszkatábla, havas felső lap és kis meleg lámpás. A felirat mindkét oldalon Montserrat ExtraBold; a szükséges sebesség továbbra is szerepel.

Az alapbeállításokkal a táblák talajközéppontjai: **(65, 0, 200), (65, 0, 800), (65, 0, 1600), (65, 0, 2600), (65, 0, 3800)**. X képlete: `TrackWidth / 2 + 17`. A hósapka legközelebbi széle X = 56.8, tehát a 96 stud széles futópálya szélétől 8.8 studra marad.

A `Gates` mappát építő blokk, a `Gate_<id>` BasePartok mérete, pozíciója, tulajdonságai, attribútumai és a `World.Gates` hozzárendelések változatlanok.

## Szabadon hagyott területek és keret

- A pajták, keresztutak, boltok, futópadok, promptok és meglévő díszek körül a kód alapján legalább 8 stud távolság marad az új életképekig. A középső, X -30..30 közötti NPC-sávok és a spawn előtti X -90..90, Z -415..-345 sétatér érintetlenek.
- A Jingle Loop nyugati nyílása (Z -480..-420), az Escape Arena keleti nyílása (Z -510..-450), a Krampus-portál és a Z -300 körüli arénaút szabad marad. A vásári falu Z 215-től kezdődő sétaterületeire nem kerül új hubdekoráció.
- Az új látható alkatrészek és modellek rögzítettek, `CanCollide`, `CanQuery`, `CanTouch` értékük false. Csak a két zárt díszfaház kap egy-egy láthatatlan, 23 × 10 × 17-es dobozütközőt. Az étkező és a bútorok nem ütköznek.
- Az importált modellek összesített BasePart-kerete 350. Hiányzó vagy túl részletes modell esetén kis Part-alapú helyettesítő készül. A kézzel épített rész helyettesítőkkel együtt is 700 Part alatt marad; az öt tábla további 60 Part. Az új elemek összesített felső becslése 1110 Part alatt van, a meglévő világot nem számítva.
- A korábban meglévő plaza, kert- és biome-dekoráció működése nem változik.

## Ellenőrzés

Statikus ellenőrzés: blokk- és zárójelpárok, UTF-8 BOM nélkül, az útjelzők környezetére korlátozott World-módosítás és változatlan játéklogikai kapublokk. Studio nem indult; a vizuális megjelenés és a bejárhatóság futás közbeni ellenőrzése még hátravan.
