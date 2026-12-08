--!nonstrict
-- GameConfig.Pets.P122 – az Óriásfa (Colossal Tree Heist, a pálya vége, B15) jutalma: maga a fa kel ki a díszéből.
-- A játék legjobb petje (a B15 Secret ~2.77M fölött). Nem része az Index-gyűjteménynek (NoIndex).
local TreeLook = require(script.Parent.Parent.Parent.TreeLook)

return {
    ["Id"] = "P122",
    ["Name"] = "Colossal Tree",
    ["Rarity"] = "Secret",
    ["IncomePerSecond"] = 4000000,
    ["Biome"] = "B15",
    ["Kind"] = "Tree",
    ["Model"] = "XmasTree",
    ["Species"] = "Colossal Tree",
    ["TreeStyle"] = "Colossal",
    ["NoIndex"] = true,
    ["Recipe"] = TreeLook.Recipe("Colossal"),
}
