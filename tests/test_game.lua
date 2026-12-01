-- Game logic tests. Run from the plugin root: lua tests/test_game.lua
package.path = "./?.lua;" .. package.path
local Game = require("kwordle_game")
local S = Game.STATES

local failures = 0
local function check(cond, msg)
    if not cond then
        failures = failures + 1
        print("FAIL: " .. msg)
    end
end

local function newGame(target, accepted)
    local set = {}
    for _, w in ipairs(accepted) do set[w] = true end
    local alphabet = {}
    for c in ("abcdefghijklmnopqrstuvwxyzåäö"):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        alphabet[#alphabet + 1] = c
    end
    return Game.new{ answers = { target }, accepted = set, alphabet = alphabet, target = target }
end

local function type_word(g, w)
    for _, ch in ipairs(Game.splitChars(w)) do g:addLetter(ch) end
end

local function states(g, row)
    local t = {}
    for i, cell in ipairs(g.grid[row]) do t[i] = cell.state end
    return table.concat(t, ",")
end

-- Not enough letters / invalid word
do
    local g = newGame("crane", { "crane", "adieu" })
    type_word(g, "cra")
    check(g:submit() == "not_enough", "not enough letters")
    type_word(g, "zz")
    check(g:submit() == "invalid", "invalid word")
    check(g:deleteLetter() and g:currentGuess() == "craz", "delete letter")
end

-- Correct / present / absent, duplicate letters handled like the original
do
    local g = newGame("abbey", { "abbey", "babes", "kebab" })
    type_word(g, "kebab")
    check(g:submit() == "ok", "valid guess")
    -- k absent, e present, b correct(?), a present, b present
    -- target a b b e y ; guess k e b a b
    -- pos3 b == b -> correct; e present; a present; last b -> remaining b at pos2 -> present
    check(states(g, 1) == table.concat({ S.absent, S.present, S.correct, S.present, S.present }, ","),
          "duplicate letters: " .. states(g, 1))
    check(g.keyboard["b"] == S.correct and g.keyboard["k"] == S.absent and g.keyboard["e"] == S.present,
          "keyboard states")
end

-- Win
do
    local g = newGame("crane", { "crane" })
    type_word(g, "crane")
    check(g:submit() == "won" and g.over and g.won and g.attempt == 1, "win")
    check(g:addLetter("a") == false, "no input after game over")
end

-- Lose after 6 attempts
do
    local g = newGame("crane", { "crane", "adieu" })
    local r
    for _ = 1, 6 do
        type_word(g, "adieu")
        r = g:submit()
    end
    check(r == "lost" and g.over and not g.won, "lose")
end

-- Swedish letters & uppercase
do
    local g = newGame("affär", { "affär" })
    type_word(g, "affär")
    check(g:submit() == "won", "swedish word")
    check(Game.upper("affär") == "AFFÄR", "upper with umlaut")
end

-- Serialize / restore
do
    local g = newGame("crane", { "crane", "adieu", "trace" })
    type_word(g, "adieu"); g:submit()
    type_word(g, "tra")
    local data = g:serialize()
    local g2 = newGame("xxxxx", { "crane", "adieu", "trace" })
    check(g2:restore(data), "restore ok")
    check(g2.target == "crane" and g2.attempt == 1 and g2:currentGuess() == "tra", "restore state")
    check(states(g2, 1) == states(g, 1), "restore evaluation")
end

if failures == 0 then
    print("All tests passed")
else
    print(failures .. " test(s) failed")
    os.exit(1)
end
