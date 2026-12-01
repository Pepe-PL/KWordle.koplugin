--[[--
Word lists and languages for KWordle.

Word files live in `<plugin>/words/<code>_answers.txt` (possible solutions) and
`<plugin>/words/<code>_accepted.txt` (valid guesses), one word per line.
They are generated from the original KWordle words.js by tools/convert_words.js.
--]]

local Words = {}

-- Same order as languageList in the original main.js
Words.LANGUAGES = {
    { code = "en", name = "English" },
    { code = "fr", name = "French" },
    { code = "de", name = "German" },
    { code = "es", name = "Spanish" },
    { code = "pt", name = "Portuguese" },
    { code = "sv", name = "Swedish", row1_extra = { "å" }, row2_extra = { "ö", "ä" } },
    { code = "it", name = "Italian" },
    { code = "la", name = "Latin" },
    { code = "pl", name = "Polish" },
}

local BASE_ROWS = { "qwertyuiop", "asdfghjkl", "zxcvbnm" }

local cache = {}

local function readList(path)
    local list = {}
    local f = io.open(path, "r")
    if not f then return list end
    for line in f:lines() do
        line = line:gsub("%s+", "")
        if line ~= "" then
            list[#list + 1] = line
        end
    end
    f:close()
    return list
end

local function chars(str)
    local t = {}
    for ch in str:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        t[#t + 1] = ch
    end
    return t
end

function Words.getLanguage(index)
    return Words.LANGUAGES[index] or Words.LANGUAGES[1]
end

function Words.indexOf(code)
    for i, lang in ipairs(Words.LANGUAGES) do
        if lang.code == code then return i end
    end
    return 1
end

--- Keyboard rows for a language: { row1 letters, row2 letters, row3 letters }.
function Words.keyboardRows(lang)
    local rows = {}
    for i, base in ipairs(BASE_ROWS) do
        rows[i] = chars(base)
    end
    for _, ch in ipairs(lang.row1_extra or {}) do table.insert(rows[1], ch) end
    for _, ch in ipairs(lang.row2_extra or {}) do table.insert(rows[2], ch) end
    return rows
end

--- All letters that can be typed for a language.
function Words.alphabet(lang)
    local letters = chars("abcdefghijklmnopqrstuvwxyz")
    for _, ch in ipairs(lang.row1_extra or {}) do letters[#letters + 1] = ch end
    for _, ch in ipairs(lang.row2_extra or {}) do letters[#letters + 1] = ch end
    return letters
end

--- Loads (and caches) the word lists of a language.
-- @return { answers = {...}, accepted = { word = true } }
function Words.load(plugin_dir, lang)
    if cache[lang.code] then return cache[lang.code] end
    local dir = plugin_dir .. "/words/"
    local answers = readList(dir .. lang.code .. "_answers.txt")
    local accepted = {}
    for _, w in ipairs(readList(dir .. lang.code .. "_accepted.txt")) do
        accepted[w] = true
    end
    -- Every possible answer is also a valid guess
    for _, w in ipairs(answers) do
        accepted[w] = true
    end
    local data = { answers = answers, accepted = accepted }
    cache[lang.code] = data
    return data
end

return Words
