--[[--
KWordle game logic (pure Lua, no KOReader dependencies).

A 1:1 port of the game mechanics from the original KWordle (main.js) by crizmo.
--]]

local Game = {}
Game.__index = Game

Game.STATES = {
    empty   = 0,
    filled  = 1,
    correct = 2,
    present = 3,
    absent  = 4,
    unused  = 5,
}
local S = Game.STATES

Game.MAX_ATTEMPTS = 6
Game.WORD_LENGTH = 5

--- Splits an UTF-8 string into a list of characters.
function Game.splitChars(str)
    local chars = {}
    for ch in str:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        chars[#chars + 1] = ch
    end
    return chars
end

local UPPER_EXTRA = { ["å"] = "Å", ["ä"] = "Ä", ["ö"] = "Ö" }

--- Uppercases a word, including the Swedish special letters.
function Game.upper(str)
    local out = {}
    for _, ch in ipairs(Game.splitChars(str)) do
        out[#out + 1] = UPPER_EXTRA[ch] or ch:upper()
    end
    return table.concat(out)
end

--- Creates a new game.
-- @param opts table with `answers` (list), `accepted` (set word -> true), `alphabet` (list of letters)
function Game.new(opts)
    local self = setmetatable({}, Game)
    self.answers = opts.answers or {}
    self.accepted = opts.accepted or {}
    self.alphabet = opts.alphabet or {}
    self.max_attempts = Game.MAX_ATTEMPTS
    self.word_length = Game.WORD_LENGTH
    self:reset(opts.target)
    return self
end

function Game:randomWord()
    if #self.answers == 0 then return "" end
    return self.answers[math.random(#self.answers)]
end

--- Starts a fresh game (initGame in the original).
function Game:reset(target)
    self.target = target or self:randomWord()
    self.attempt = 0 -- number of submitted guesses (currentAttempt in the original)
    self.over = false
    self.won = false
    self.guesses = {}

    self.grid = {}
    for r = 1, self.max_attempts do
        local row = {}
        for c = 1, self.word_length do
            row[c] = { letter = "", state = S.empty }
        end
        self.grid[r] = row
    end

    self.keyboard = {}
    for _, letter in ipairs(self.alphabet) do
        self.keyboard[letter] = S.unused
    end
end

function Game:currentRow()
    return self.grid[self.attempt + 1]
end

function Game:addLetter(letter)
    if self.over then return false end
    local row = self:currentRow()
    if not row then return false end
    for i = 1, #row do
        if row[i].letter == "" then
            row[i].letter = letter
            row[i].state = S.filled
            return true
        end
    end
    return false
end

function Game:deleteLetter()
    if self.over then return false end
    local row = self:currentRow()
    if not row then return false end
    for i = #row, 1, -1 do
        if row[i].letter ~= "" then
            row[i].letter = ""
            row[i].state = S.empty
            return true
        end
    end
    return false
end

function Game:isRowFilled()
    local row = self:currentRow()
    if not row then return false end
    for i = 1, #row do
        if row[i].letter == "" then return false end
    end
    return true
end

function Game:currentGuess()
    local row = self:currentRow()
    if not row then return "" end
    local letters = {}
    for i = 1, #row do
        letters[i] = row[i].letter
    end
    return table.concat(letters)
end

function Game:isValidWord(word)
    return self.accepted[word] == true
end

--- Evaluates the guess against the target word (checkGuess in the original).
function Game:checkGuess(guess)
    local target = Game.splitChars(self.target)
    local letters = Game.splitChars(guess)
    local row = self:currentRow()

    -- First pass: mark correct letters
    for i = 1, #letters do
        if letters[i] == target[i] then
            row[i].state = S.correct
            self.keyboard[letters[i]] = S.correct
            target[i] = false -- mark as used
        end
    end

    -- Second pass: mark present / absent letters
    for i = 1, #letters do
        if row[i].state ~= S.correct then
            local found
            for j = 1, #target do
                if target[j] == letters[i] then
                    found = j
                    break
                end
            end
            local key_state = self.keyboard[letters[i]]
            if found then
                row[i].state = S.present
                if key_state ~= S.correct then
                    self.keyboard[letters[i]] = S.present
                end
                target[found] = false
            else
                row[i].state = S.absent
                if key_state ~= S.correct and key_state ~= S.present then
                    self.keyboard[letters[i]] = S.absent
                end
            end
        end
    end
end

--- Submits the current row.
-- @return one of "over", "not_enough", "invalid", "won", "lost", "ok"
function Game:submit()
    if self.over then return "over" end
    if not self:isRowFilled() then return "not_enough" end

    local guess = self:currentGuess()
    if not self:isValidWord(guess) then return "invalid" end

    self:checkGuess(guess)
    self.guesses[#self.guesses + 1] = guess
    self.attempt = self.attempt + 1

    if guess == self.target then
        self.over = true
        self.won = true
        return "won"
    elseif self.attempt >= self.max_attempts then
        self.over = true
        return "lost"
    end
    return "ok"
end

--- Returns a plain table describing the game, suitable for LuaSettings.
function Game:serialize()
    local guesses = {}
    for i, g in ipairs(self.guesses) do guesses[i] = g end
    return {
        target = self.target,
        guesses = guesses,
        partial = (not self.over) and self:currentGuess() or "",
    }
end

--- Restores a game saved with serialize(), replaying the guesses.
function Game:restore(data)
    if type(data) ~= "table" or type(data.target) ~= "string" or data.target == "" then
        return false
    end
    self:reset(data.target)
    for _, guess in ipairs(data.guesses or {}) do
        if self.over then break end
        local row = self:currentRow()
        for i, ch in ipairs(Game.splitChars(guess)) do
            if row[i] then
                row[i].letter = ch
                row[i].state = S.filled
            end
        end
        self:checkGuess(guess)
        self.guesses[#self.guesses + 1] = guess
        self.attempt = self.attempt + 1
        if guess == self.target then
            self.over = true
            self.won = true
        elseif self.attempt >= self.max_attempts then
            self.over = true
        end
    end
    if not self.over and type(data.partial) == "string" then
        for _, ch in ipairs(Game.splitChars(data.partial)) do
            self:addLetter(ch)
        end
    end
    return true
end

return Game
