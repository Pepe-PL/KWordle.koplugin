// Converts the original KWordle words.js (wordList + accepted arrays) into
// plain-text word files used by the KOReader plugin.
//
// Usage: node tools/convert_words.js <path/to/words.js> <output/words/dir>

const fs = require("fs");
const path = require("path");

const [, , src, outDir] = process.argv;
if (!src || !outDir) {
  console.error("Usage: node convert_words.js <words.js> <out dir>");
  process.exit(1);
}

// Must match the order of the original languageList in main.js
const LANGS = [
  { code: "en", letters: "abcdefghijklmnopqrstuvwxyz" },
  { code: "fr", letters: "abcdefghijklmnopqrstuvwxyz" },
  { code: "de", letters: "abcdefghijklmnopqrstuvwxyz" },
  { code: "es", letters: "abcdefghijklmnopqrstuvwxyz" },
  { code: "pt", letters: "abcdefghijklmnopqrstuvwxyz" },
  { code: "sv", letters: "abcdefghijklmnopqrstuvwxyzåäö" },
  { code: "it", letters: "abcdefghijklmnopqrstuvwxyz" },
  { code: "la", letters: "abcdefghijklmnopqrstuvwxyz" },
  { code: "pl", letters: "abcdefghijklmnopqrstuvwxyz" },
];

const code = fs.readFileSync(src, "utf8").replace(/^\s*console\.log.*$/gm, "");
const [wordList, accepted] = new Function(code + "\nreturn [wordList, accepted];")();

fs.mkdirSync(outDir, { recursive: true });

LANGS.forEach((lang, i) => {
  const allowed = new Set([...lang.letters]);
  const typable = (w) => [...w].length === 5 && [...w].every((c) => allowed.has(c));
  const uniq = (arr) => [...new Set(arr.map((w) => w.trim().toLowerCase()))];

  // Answers: only words that can actually be typed on the on-screen keyboard
  const answers = uniq(wordList[i]).filter(typable);
  const acc = uniq(accepted[i]).filter(typable);

  fs.writeFileSync(path.join(outDir, `${lang.code}_answers.txt`), answers.join("\n") + "\n");
  fs.writeFileSync(path.join(outDir, `${lang.code}_accepted.txt`), acc.join("\n") + "\n");
  console.log(`${lang.code}: ${answers.length} answers, ${acc.length} accepted`);
});
