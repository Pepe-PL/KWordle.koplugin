# KWordle.koplugin

Wordle for KOReader — a plugin port of [KWordle](https://github.com/crizmo/KWordle) by crizmo (kurizu).

It keeps the look, style and mechanics of the original Kindle booklet:

- 5-letter words, 6 attempts
- black & white friendly indicators: **■** correct spot, **□** wrong spot, **×** not in word
- grayscale cells and keys exactly like the original stylesheet
- 9 languages: English, French, German, Spanish, Portuguese, Swedish (with Å Ä Ö keys), Italian, Latin, Polish
- statistics (played, win %, current / max streak, guess distribution)
- credits dialog

Additions made for KOReader:

- an unfinished game is resumed when you reopen KWordle
- the chosen language is remembered
- works with physical / Bluetooth keyboards (letters, Enter, Backspace)
- can be bound to a gesture (Dispatcher action "KWordle")

## Installation

1. Copy the whole `kwordle.koplugin` folder (this repository, without `tools/`) into KOReader's `plugins` folder:
   - Kindle: `koreader/plugins/`
   - Kobo: `.adds/koreader/plugins/`
   - PocketBook: `applications/koreader/plugins/`
   - Android: `koreader/plugins/` on internal storage
2. Restart KOReader.
3. Open the top menu → **Tools** (🛠) → **KWordle** (it may be listed under *More tools*).

The folder name must end with `.koplugin`.

## Files

| File | Purpose |
| --- | --- |
| `_meta.lua`, `main.lua` | plugin registration, menu entry, dispatcher action |
| `kwordle_game.lua` | game logic (port of `main.js`) |
| `kwordle_words.lua` | languages, keyboard layouts, word list loading |
| `kwordle_screen.lua` | main game screen |
| `kwordle_modal.lua` | Statistics and Credits dialogs |
| `kwordle_style.lua` | colors (from `main.css`), fonts, drawing helpers |
| `words/` | `<lang>_answers.txt` and `<lang>_accepted.txt` word lists |
| `tools/convert_words.js` | regenerates `words/` from the original `words.js` |
| `tests/test_game.lua` | game logic tests (`lua tests/test_game.lua`) |

Settings, statistics and the current game are stored in `koreader/settings/kwordle.lua`.

## Credits

- KOReader plugin port by [Pepe-PL](https://github.com/Pepe-PL)
- Game by [kurizu](https://kurizu.vercel.app/)
- Illusion engine by [Penguins184](https://github.com/polish-penguin-dev/)
- Additional development by [kbarni](https://github.com/kbarni)
- Word lists: English — [Sean Patlan](https://github.com/seanpatlan/wordle-words), French — [Simon Cambier](https://github.com/scambier/mo-mo-motus), German — [Katherine Oelsner](https://github.com/octokatherine/word-master), Spanish — [jeheda](https://github.com/jeheda), Portuguese — [Victor Santos](https://github.com/tilnoene), Swedish — [Jesper Olsson](https://github.com/jsprolsson), Italian — [Napolux](https://github.com/napolux/paroleitaliane), Latin — [LatinWord Net](https://github.com/latinwordnet/latinwordnet-archive), Polish — [Pepe-PL](https://github.com/Pepe-PL)

MIT License — see [LICENSE](LICENSE).
