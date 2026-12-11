// SPDX-License-Identifier: LGPL-2.1-or-later
// Scores how well a search query matches a text. Both sides go through
// fold() first. Higher is better; 0 is no match.
.pragma library

// Lowercase without diacritics, so "lacz" finds "łącz".
function fold(text) {
    return String(text || "").toLowerCase().normalize("NFD")
        .replace(/[\u0300-\u036f]/g, "").replace(/ł/g, "l")
}

function isWordStart(text, i) {
    return i === 0 || !/[a-z0-9]/.test(text[i - 1])
}

// Whole matches only: for long texts such as descriptions, where letters
// in order would match nearly anything. Below 3 letters, only at word
// starts: "di" would otherwise find "Audio".
function exact(query, text) {
    if (text === query)
        return 100
    if (text.startsWith(query))
        return 90
    let i = text.indexOf(query)
    while (i > 0) {
        if (isWordStart(text, i))
            return 80
        i = text.indexOf(query, i + 1)
    }
    return query.length >= 3 && text.includes(query) ? 70 : 0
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
        for (let i = 0; i < text.length; i++) {
            if (isWordStart(text, i) && withinOneEdit(query, text.substr(i, query.length + 1)))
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
