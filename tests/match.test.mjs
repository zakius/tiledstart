// node tests/match.test.mjs
import { readFileSync } from "node:fs"
import assert from "node:assert/strict"

const source = readFileSync(new URL("../package/contents/ui/Components/scripts/match.js", import.meta.url), "utf8")
const M = new Function(source.replace(".pragma library", "") + "; return { fold, exact, fuzzy, letters, possible, exactLine }")()
const f = (q, t) => M.fuzzy(M.fold(q), M.fold(t))

assert.equal(M.fold("Łącz Się"), "lacz sie")
assert.equal(f("firefox", "Firefox"), 100)
assert.equal(f("fire", "Firefox"), 90)
assert.equal(f("fox", "Mozilla Firefox"), 70)
assert.equal(f("fire", "Mozilla Firefox"), 80)
assert.ok(f("ffx", "firefox") >= 40, "letters in order")
assert.ok(f("sysset", "System Settings") > f("sysset", "sssyyyyyyyyyyyysssssset"), "word starts score higher")
assert.equal(f("fz", "f" + "a".repeat(20) + "z"), 0, "letters spread too far")
assert.ok(f("firfox", "Firefox") >= 40, "missing letter is letters in order")
assert.equal(f("fierfox", "Firefox"), 30, "swapped letters")
assert.equal(f("firwfox", "Firefox"), 30, "wrong letter")
assert.equal(f("fiirefox", "Firefox"), 30, "extra letter")
assert.equal(f("fbx", "Firefox"), 0)
assert.equal(f("dolpin", "Menedżer plików Dolphin"), 30, "typo in a later word")
assert.equal(f("x", "Firefox"), 0, "short queries match word starts only")
assert.equal(f("di", "Audio CDs"), 0)
assert.equal(f("di", "Day-Night Cycle"), 0)
assert.equal(f("di", "Discover"), 90)
assert.equal(f("cd", "Audio CDs"), 80)
assert.equal(f("q", "Firefox"), 0)
assert.equal(M.exact("ffx", "firefox"), 0, "descriptions need whole matches")

// possible() may only skip texts that fuzzy() gives 0.
let seed = 1
const random = n => (seed = seed * 48271 % 2147483647) % n
const word = (length, alphabet) => Array.from({ length }, () => alphabet[random(alphabet.length)]).join("")
let skipped = 0
for (let i = 0; i < 200000; i++) {
    const alphabet = i % 2 ? "abcd" : "abcdefghijklmnop 0я"
    const text = word(1 + random(12), alphabet)
    const query = word(1 + random(7), alphabet)
    if (!M.possible(query, M.letters(query), M.letters(text))) {
        skipped++
        assert.equal(M.fuzzy(query, text), 0, `${query} in ${text}`)
    }
}
assert.ok(skipped > 50000)

for (let i = 0; i < 50000; i++) {
    const texts = Array.from({ length: random(4) }, () => word(1 + random(8), "ab "))
    const query = word(1 + random(4), "ab ")
    assert.equal(M.exactLine(query, ["", ...texts, ""].join("\n")), Math.max(0, ...texts.map(text => M.exact(query, text))),
        `${query} in ${texts}`)
}
console.log("match: ok")
