<div align="center">

<img src="wordle-icon.png" alt="KWordle" width="320" />

# KWordle.koplugin

**Wordle for KOReader** — a native plugin port of [KWordle](https://github.com/crizmo/KWordle) by crizmo (kurizu).

[![CI](https://github.com/Pepe-PL/KWordle.koplugin/actions/workflows/ci.yml/badge.svg)](https://github.com/Pepe-PL/KWordle.koplugin/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/Pepe-PL/KWordle.koplugin?label=release)](https://github.com/Pepe-PL/KWordle.koplugin/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/Pepe-PL/KWordle.koplugin/total)](https://github.com/Pepe-PL/KWordle.koplugin/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![KOReader](https://img.shields.io/badge/KOReader-plugin-black)](https://github.com/koreader/koreader)

[**⬇ Download the latest release**](https://github.com/Pepe-PL/KWordle.koplugin/releases/latest)

</div>

<!-- Screenshot: put an image in assets/ and uncomment
<p align="center"><img src="assets/screenshot.png" alt="KWordle in KOReader" width="400" /></p>
-->

---

## About

KWordle started as a Wordle booklet for jailbroken Kindles — a web page running in the Kindle's browser.
**KWordle.koplugin** brings the same game to [KOReader](https://github.com/koreader/koreader), rewritten from scratch in Lua as a native plugin.
It works on every device KOReader runs on — Kindle, Kobo, PocketBook, Android and more — no jailbreak-specific booklet needed.

The goal of the port is to stay faithful to the original: **same look, same style, same rules**.

## Features

- 🟩 **Classic Wordle rules** — guess the 5-letter word in 6 attempts
- ⬛ **Made for e-ink** — letter states are shown with symbols, not just colors, so they are readable on black & white screens
- 🎨 **Original look** — grayscale cells, keyboard, buttons and dialogs recreated from the original stylesheet
- 🌍 **9 languages** — English, French, German, Spanish, Portuguese, Swedish, Italian, Latin, Polish
- 📊 **Statistics** — games played, win %, current and max streak, guess distribution
- 💾 **Resume** — an unfinished game is restored when you reopen KWordle *(new in the KOReader version)*
- 🔤 **Remembers your language** *(new)*
- ⌨️ **Physical & Bluetooth keyboard support** — letters, Enter and Backspace *(new)*
- 👆 **Gesture action** — open KWordle with any KOReader gesture *(new)*

## Installation

1. Download **`kwordle.koplugin.zip`** from the [latest release](https://github.com/Pepe-PL/KWordle.koplugin/releases/latest).
2. Unzip it — you get a folder called `kwordle.koplugin`.
3. Connect your device to a computer and copy the `kwordle.koplugin` folder into KOReader's `plugins` folder:

   | Device | Plugins folder |
   | --- | --- |
   | Kindle | `koreader/plugins/` |
   | Kobo | `.adds/koreader/plugins/` |
   | PocketBook | `applications/koreader/plugins/` |
   | Android | `koreader/plugins/` (internal storage) |
   | Linux desktop | `~/.config/koreader/plugins/` or the `plugins/` folder of your install |

4. Eject the device and **restart KOReader**.

> [!NOTE]
> Copy the folder itself, not just the files inside it. The folder name must end with `.koplugin`.

### Updating

Replace the old `kwordle.koplugin` folder with the new one and restart KOReader.
Your statistics and current game are kept — they are stored separately in `koreader/settings/kwordle.lua`.

## How to open

- **Menu:** tap the top of the screen → **Tools** tab (🛠) → **KWordle**.
  It works both in the File Manager and while reading a book.
- **Gesture:** ⚙ **Settings** → **Taps and gestures** → **Gesture manager** → pick a gesture → **General** → **KWordle**.

## How to play

1. A random 5-letter word is chosen.
2. Type a guess with the on-screen keyboard and confirm it with **✓**. Use **←** to delete a letter.
3. After each guess, every letter is marked:

   | Symbol | Cell | Meaning |
   | :---: | --- | --- |
   | **■** | dark gray | the letter is in the word, in the **correct spot** |
   | **□** | light gray | the letter is in the word, but in the **wrong spot** |
   | **×** | white | the letter is **not in the word** (shown on the keyboard) |

4. You have **6 attempts**. Guesses must be valid words from the language's word list.

### Buttons

| Button | Action |
| --- | --- |
| **New Game** | start over with a new word |
| *language name* | switch to the next language (starts a new game) |
| **Stats** | show your statistics |
| **Credits** | authors and word list sources |
| **×** (top-right) | close KWordle |

## Languages

| Language | Possible answers | Accepted guesses | Word list by |
| --- | ---: | ---: | --- |
| English | 2 315 | 12 972 | [Sean Patlan](https://github.com/seanpatlan/wordle-words) |
| French | 1 509 | 5 908 | [Simon Cambier](https://github.com/scambier/mo-mo-motus) |
| German | 2 537 | 6 227 | [Katherine Oelsner](https://github.com/octokatherine/word-master) |
| Spanish | 1 469 | 1 469 | [jeheda](https://github.com/jeheda) |
| Portuguese | 639 | 8 149 | [Victor Santos](https://github.com/tilnoene) |
| Swedish | 4 448 | 4 448 | [Jesper Olsson](https://github.com/jsprolsson) |
| Italian | 2 730 | 2 730 | [Napolux](https://github.com/napolux/paroleitaliane) |
| Latin | 3 029 | 3 029 | [LatinWord Net](https://github.com/latinwordnet/latinwordnet-archive) |
| Polish | 1 700 | 25 584 | [Pepe-PL](https://github.com/Pepe-PL) ([Hugo0/wordle](https://github.com/Hugo0/wordle), [SJP.pl](https://sjp.pl/), [hermitdave/FrequencyWords](https://github.com/hermitdave/FrequencyWords)) |

Swedish adds **Å Ä Ö** keys to the keyboard. Words are written without diacritics in the other languages (e.g. Polish `aniol`).

## FAQ

**I can't find KWordle in the menu.**
Make sure the folder is called `kwordle.koplugin` (not `kwordle.koplugin-main` or nested twice, like `kwordle.koplugin/kwordle.koplugin/`) and that you restarted KOReader. Also check that the plugin is enabled in **Tools → More tools → Plugin management**.

**How do I reset my statistics?**
Close KWordle and delete `koreader/settings/kwordle.lua`. This also resets the saved game and language.

**The game crashed / something looks wrong.**
Please [open an issue](https://github.com/Pepe-PL/KWordle.koplugin/issues) with your device model, KOReader version and, if possible, `koreader/crash.log`.

## Development

<details>
<summary>Project structure</summary>

| File | Purpose |
| --- | --- |
| `_meta.lua`, `main.lua` | plugin registration, menu entry, gesture action |
| `kwordle_game.lua` | game logic (port of the original `main.js`), no KOReader dependencies |
| `kwordle_words.lua` | languages, keyboard layouts, word list loading |
| `kwordle_screen.lua` | main game screen |
| `kwordle_modal.lua` | Statistics and Credits dialogs |
| `kwordle_style.lua` | colors (from the original `main.css`), fonts, drawing helpers |
| `words/` | `<lang>_answers.txt` and `<lang>_accepted.txt`, one word per line |
| `tools/convert_words.js` | regenerates `words/` from the original `words.js` |
| `tests/test_game.lua` | game logic tests |
| `tests/test_words.lua` | word list and language checks (5 typable letters, no duplicates, matches `tools/convert_words.js`) |
| `.luacheckrc` | [luacheck](https://github.com/lunarmodules/luacheck) configuration |
| `.github/workflows/ci.yml` | CI: tests on LuaJIT and Lua 5.1–5.4, luacheck |

</details>

**Run the tests** (needs Lua 5.1+ or LuaJIT) from the plugin folder:

```sh
lua tests/test_game.lua
lua tests/test_words.lua
```

**Lint** with [luacheck](https://github.com/lunarmodules/luacheck):

```sh
luacheck .
```

Both run automatically on every push and pull request ([CI workflow](.github/workflows/ci.yml)).

**Regenerate the word lists** from the original KWordle `words.js` (needs Node.js):

```sh
node tools/convert_words.js path/to/KWordle/kwordle/js/words.js words
```

### Adding a language

New languages usually come from the original [KWordle](https://github.com/crizmo/KWordle) — its `kwordle/js/words.js` holds all word lists.
Adding one to the plugin takes a few lines:

1. **Get the latest `words.js`** — update your fork / clone of [crizmo/KWordle](https://github.com/crizmo/KWordle).

2. **Add the language to the converter.** Append an entry to `LANGS` in [`tools/convert_words.js`](tools/convert_words.js):

   ```js
   { code: "nl", letters: "abcdefghijklmnopqrstuvwxyz" },
   ```

   > [!IMPORTANT]
   > `LANGS` must keep **the same order** as `languageList` in the original `main.js` — `words.js` stores the lists by position, not by name.

3. **Generate the word files:**

   ```sh
   node tools/convert_words.js path/to/KWordle/kwordle/js/words.js words
   ```

   This creates `words/nl_answers.txt` and `words/nl_accepted.txt`.

4. **Register the language in the plugin.** Add it to `Words.LANGUAGES` in [`kwordle_words.lua`](kwordle_words.lua):

   ```lua
   { code = "nl", name = "Dutch" },
   ```

   The language button cycles through this list in order.

5. **Credit the word list author** in the `CREDITS` text in [`kwordle_modal.lua`](kwordle_modal.lua) and in the [Languages](#languages) table above.

6. **Test it:** run `lua tests/test_game.lua` and `lua tests/test_words.lua` (it checks that the new word files and `convert_words.js` match `Words.LANGUAGES`), copy the plugin to your device and play a round in the new language.

#### Languages with extra letters

If the language uses letters outside A–Z (like Swedish **Å Ä Ö**), add them in three places — otherwise words containing them are filtered out or cannot be typed:

| Where | What to add | Swedish example |
| --- | --- | --- |
| `tools/convert_words.js` → `letters` | the extra lowercase letters | `"abcdefghijklmnopqrstuvwxyzåäö"` |
| `kwordle_words.lua` → `Words.LANGUAGES` | keys at the end of keyboard row 1 / row 2 | `row1_extra = { "å" }, row2_extra = { "ö", "ä" }` |
| `kwordle_game.lua` → `UPPER_EXTRA` | lowercase → uppercase mapping for display | `["å"] = "Å", ["ä"] = "Ä", ["ö"] = "Ö"` |

Contributions are welcome — feel free to open an issue or a pull request.

## Credits

- KOReader plugin port by [Pepe-PL](https://github.com/Pepe-PL)
- Original KWordle by [kurizu](https://kurizu.vercel.app/) — [crizmo/KWordle](https://github.com/crizmo/KWordle)
- Illusion engine (original Kindle version) by [Penguins184](https://github.com/polish-penguin-dev/)
- Additional development of the original by [kbarni](https://github.com/kbarni)
- Word list authors — see [Languages](#languages)

## License

[MIT](LICENSE) — © 2026 Kurizu, © 2026 KWordle.koplugin contributors.
