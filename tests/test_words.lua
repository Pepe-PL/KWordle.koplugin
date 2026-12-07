-- Word list and language tests. Run from the plugin root: lua tests/test_words.lua
package.path = "./?.lua;" .. package.path
local Game = require("kwordle_game")
local Words = require("kwordle_words")

local failures = 0
local function check(cond, msg)
    if not cond then
        failures = failures + 1
        print("FAIL: " .. msg)
    end
end

local function readLines(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local lines = {}
    for line in f:lines() do lines[#lines + 1] = line end
    f:close()
    return lines
end

local function toSet(list)
    local set = {}
    for _, v in ipairs(list) do set[v] = true end
    return set
end

-- Unique language codes and names
do
    local codes, names = {}, {}
    for _, lang in ipairs(Words.LANGUAGES) do
        check(not codes[lang.code], "duplicate language code: " .. lang.code)
        check(not names[lang.name], "duplicate language name: " .. lang.name)
        codes[lang.code], names[lang.name] = true, true
    end
end

-- Language lookup helpers
do
    check(Words.indexOf("en") == 1, "indexOf en")
    check(Words.indexOf("xx") == 1, "indexOf falls back to the first language")
    check(Words.getLanguage(#Words.LANGUAGES).code == Words.LANGUAGES[#Words.LANGUAGES].code, "getLanguage last")
    check(Words.getLanguage(999) == Words.LANGUAGES[1], "getLanguage falls back to the first language")
    for i, lang in ipairs(Words.LANGUAGES) do
        check(Words.indexOf(lang.code) == i, "indexOf " .. lang.code)
    end
end

for _, lang in ipairs(Words.LANGUAGES) do
    local code = lang.code
    local alphabet = Words.alphabet(lang)
    local allowed = toSet(alphabet)

    -- Every letter can be typed on the on-screen keyboard, and every key is a letter
    local keys = {}
    for _, row in ipairs(Words.keyboardRows(lang)) do
        for _, ch in ipairs(row) do
            check(not keys[ch], code .. ": duplicate key " .. ch)
            keys[ch] = true
            check(allowed[ch], code .. ": key not in alphabet: " .. ch)
        end
    end
    for _, ch in ipairs(alphabet) do
        check(keys[ch], code .. ": letter missing from keyboard: " .. ch)
        -- Letters must have an uppercase form for display (see UPPER_EXTRA)
        check(Game.upper(ch) ~= ch, code .. ": no uppercase mapping for " .. ch)
    end

    -- Word files: 5 typable letters per line, lowercase, no duplicates, LF line endings
    for _, kind in ipairs({ "answers", "accepted" }) do
        local file = "words/" .. code .. "_" .. kind .. ".txt"
        local lines = readLines(file)
        check(lines ~= nil, "missing word file: " .. file)
        if lines then
            check(#lines > 0, "empty word file: " .. file)
            local seen, bad = {}, 0
            for n, line in ipairs(lines) do
                local ok = not line:find("\r", 1, true)
                local chars = Game.splitChars(line)
                ok = ok and #chars == Game.WORD_LENGTH
                for _, ch in ipairs(chars) do
                    ok = ok and allowed[ch] == true
                end
                if not ok then
                    bad = bad + 1
                    if bad <= 5 then
                        check(false, ("%s:%d: invalid word %q"):format(file, n, line))
                    end
                end
                check(not seen[line], ("%s:%d: duplicate word %q"):format(file, n, line))
                seen[line] = true
            end
            check(bad <= 5, ("%s: %d invalid words in total"):format(file, bad))
        end
    end

    -- Loading: every answer is a valid guess, and a real game can be won
    local data = Words.load(".", lang)
    check(#data.answers > 0, code .. ": no answers loaded")
    for _, w in ipairs(data.answers) do
        if not data.accepted[w] then
            check(false, code .. ": answer not accepted: " .. w)
            break
        end
    end
    check(Words.load(".", lang) == data, code .. ": word lists are cached")

    local target = data.answers[#data.answers]
    if target then
        local g = Game.new{ answers = data.answers, accepted = data.accepted, alphabet = alphabet, target = target }
        for _, ch in ipairs(Game.splitChars(target)) do g:addLetter(ch) end
        check(g:submit() == "won", code .. ": winning with answer " .. target)
    end
end

-- tools/convert_words.js must list the same languages, in the same order, with the same letters
do
    local f = io.open("tools/convert_words.js", "rb")
    check(f ~= nil, "missing tools/convert_words.js")
    if f then
        local src = f:read("*a")
        f:close()
        local i = 0
        for code, letters in src:gmatch('code:%s*"([^"]+)",%s*letters:%s*"([^"]+)"') do
            i = i + 1
            local lang = Words.LANGUAGES[i]
            check(lang and lang.code == code,
                  ("convert_words.js: language #%d is %s, kwordle_words.lua has %s")
                      :format(i, code, lang and lang.code or "none"))
            if lang then
                local expected, got = Words.alphabet(lang), Game.splitChars(letters)
                local same = #expected == #got
                local set = toSet(got)
                for _, ch in ipairs(expected) do same = same and set[ch] == true end
                check(same, ("convert_words.js: letters of %s differ from the keyboard"):format(code))
            end
        end
        check(i == #Words.LANGUAGES,
              ("convert_words.js has %d languages, kwordle_words.lua has %d"):format(i, #Words.LANGUAGES))
    end
end

if failures == 0 then
    print("All tests passed")
else
    print(failures .. " test(s) failed")
    os.exit(1)
end
