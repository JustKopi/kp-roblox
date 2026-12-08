--!nonstrict
-- GameConfig.Pets.P121 – a Nagy Fa (Great Tree Heist, B5) jutalma: maga a fa kel ki a díszéből.
-- A B5 legjobb petje (a B5 Secret 45k fölött), de a B6 Secret (72k) alatt marad: a saját szintjén erős,
-- később nem OP. Nem része az Index-gyűjteménynek (NoIndex), csak heisttel szerezhető.
local TreeLook = require(script.Parent.Parent.Parent.TreeLook)

return {
    ["Id"] = "P121",
    ["Name"] = "Great Tree",
    ["Rarity"] = "Secret",
    ["IncomePerSecond"] = 60000,
    ["Biome"] = "B5",
    ["Kind"] = "Tree",
    ["Model"] = "XmasTree",
    ["Species"] = "Great Tree",
    ["TreeStyle"] = "Great",
    ["NoIndex"] = true,
    ["Recipe"] = TreeLook.Recipe("Great"),
}
