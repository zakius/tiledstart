// SPDX-License-Identifier: LGPL-2.1-or-later
// Scores how well a search query matches a text. Both sides go through
// fold() first. Higher is better; 0 is no match.
.pragma library

// Lowercase without diacritics, so "lacz" finds "łącz".
function fold(text) {
    const lower = String(text || "").toLowerCase()
    // Most names are plain ASCII.
    return !/[^\0-\x7f]/.test(lower) ? lower : lower.normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "").replace(/ł/g, "l")
}

// Which characters a text has, as bits. Several characters share a bit, so
// it can only tell that one is absent.
function letters(text) {
    let bits = 0
    for (let i = 0; i < text.length; i++)
        bits |= 1 << (text.charCodeAt(i) & 31)
    return bits
}

// False where fuzzy() is sure to give 0, from the letters() of both sides:
// every match needs all of the query's letters, except that a typo can
// leave one out.
function possible(query, queryLetters, textLetters) {
    const absent = queryLetters & ~textLetters
    return absent === 0 || (query.length >= 4 && (absent & (absent - 1)) === 0)
}

// The better score of an entry's two names, which are often the same.
function nameScore(entry, query, queryLetters) {
    const name = possible(query, queryLetters, entry.nameLetters) ? fuzzy(query, entry.name) : 0
    if (name >= 100 || !entry.english || entry.english === entry.name
            || !possible(query, queryLetters, entry.englishLetters))
        return name
    return Math.max(name, fuzzy(query, entry.english))
}

// By char code: a regex test made a one-letter string per call.
function isWordStart(text, i) {
    if (i === 0)
        return true
    const c = text.charCodeAt(i - 1)
    return !((c >= 97 && c <= 122) || (c >= 48 && c <= 57)) // a-z, 0-9
}

// Whole matches only: for long texts such as descriptions, where letters
// in order would match nearly anything. Below 3 letters, only at word
// starts: "di" would otherwise find "Audio".
function exact(query, text) {
    const first = text.indexOf(query)
    if (first === 0)
        return text.length === query.length ? 100 : 90
    let i = first
    while (i > 0) {
        if (isWordStart(text, i))
            return 80
        i = text.indexOf(query, i + 1)
    }
    return query.length >= 3 && first > 0 ? 70 : 0
}

// The best exact() score among several texts, given as one string with a line
// break before, between and after them.
function exactLine(query, lines) {
    if (!lines.includes(query))
        return 0
    if (lines.includes("\n" + query))
        return lines.includes("\n" + query + "\n") ? 100 : 90
    return exact(query, lines)
}

// Also letters in order ("ffx" for "firefox") and, from 4 letters on, one
// typo against the start of a word ("firfox", "fierfox").
function fuzzy(query, text) {
    const whole = exact(query, text)
    if (whole > 0)
        return whole
    if (query.length < 3)
        return 0
    const inOrder = lettersInOrder(query, text)
    if (inOrder > 0)
        return inOrder
    if (query.length >= 4) {
        // One edit leaves one of the query's first two letters among the
        // word's first two.
        const q0 = query.charCodeAt(0), q1 = query.charCodeAt(1)
        let t0 = 0, t1 = text.charCodeAt(0)
        for (let i = 0; i < text.length; i++) {
            t0 = t1
            t1 = text.charCodeAt(i + 1)
            if (t0 !== q0 && t0 !== q1 && t1 !== q0 && t1 !== q1 || !isWordStart(text, i))
                continue
            if (withinOneEdit(query, text.substr(i, query.length + 1)))
                return 30
        }
    }
    return 0
}

// 40 to 60: more letters at word starts or next to each other score higher.
// No match when the letters spread over more than three times the query.
function lettersInOrder(query, text) {
    let at = text.indexOf(query[0])
    if (at < 0)
        return 0
    const first = at
    let bonus = isWordStart(text, at) ? 1 : 0
    for (let q = 1; q < query.length; q++) {
        const next = text.indexOf(query[q], at + 1)
        if (next < 0)
            return 0
        if (next === at + 1 || isWordStart(text, next))
            bonus++
        at = next
    }
    if (at - first + 1 > query.length * 3)
        return 0
    return 40 + Math.round(20 * bonus / query.length)
}

// Whether query is one insertion, deletion, substitution or swap of two
// neighbours away from text, or from text without its last letter.
function withinOneEdit(query, text) {
    if (text.length > query.length && withinOneEdit(query, text.substr(0, query.length)))
        return true
    const a = query, b = text
    if (Math.abs(a.length - b.length) > 1)
        return false
    let i = 0
    while (i < a.length && i < b.length && a[i] === b[i])
        i++
    if (i === a.length && i === b.length)
        return true
    const rest = (x, y) => a.substr(x) === b.substr(y)
    return rest(i + 1, i + 1) || rest(i + 1, i) || rest(i, i + 1)
        || (a[i] === b[i + 1] && a[i + 1] === b[i] && rest(i + 2, i + 2))
}
