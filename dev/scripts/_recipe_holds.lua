-- _recipe_holds.lua: recipe ids the merge holds by hand, by profession skill id.
--
-- duplicate: the extra id of a same-name pair, which no rule can tell from its twin.
-- seasonal: taught only by an item that may not be available. The client tables can
-- keep a recipe a hotfix removed, so a recipe with no skill line row, or an id found
-- gone in game, goes here too.
-- notRecipe: rows an input lists that are not recipes.
--
-- An id no input holds prints at generation and does nothing.
return {
    duplicate = {
        [171] = { 439960 },
        [164] = {
            439120, 439122, 439124, 439126, 439128, 439130, 439132, 460460, 1213709, 1213711,
            1213715, 1213746, 1213748, 1214257, 1214270, 1214274, 1215507, 1223787, 1223789, 1223791,
        },
        [333] = { 439134, 1217203 },
        [165] = {
            439105, 439108, 439110, 439112, 439114, 439116, 439118, 1213717, 1213720, 1213723,
            1213726, 1213728, 1213731, 1213734, 1213736, 1213738, 1213751, 1223774, 1223776, 1223778,
            1223780, 1223782, 1223784,
        },
        [197] = {
            439085, 439086, 439088, 439091, 439093, 439094, 439097, 439098, 439100, 439102,
            463972, 1213740, 1213742, 1213744, 1223760, 1223762, 1223764, 1223766,
        },
    },
    seasonal = {
        [171] = { 435969, 435971, 1251750 },
        [164] = { 435906, 435910, 1224636, 1224637, 1224638, 1224639 },
        [333] = { 448624, 1231164 },
        [202] = { 435956, 435958, 435960, 435964, 435966, 1226213, 1228088 },
        [197] = { 435610, 435827, 1227723, 1227724 },
        [185] = { 1225758, 1225759, 1225760, 1225762, 1225763 },
    },
    notRecipe = { 1235244, 1235230, 43308 },
}
