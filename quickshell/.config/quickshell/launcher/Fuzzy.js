.pragma library

// Match quality of `query` against `text`, 0 (no match) to 1 (exact).
// Tiers, best first: exact, prefix, word prefix, acronym ("vsc" -> Visual
// Studio Code), substring, scattered subsequence.
function score(query, text) {
    const q = (query ?? "").toLowerCase().trim()
    const t = (text ?? "").toLowerCase()
    if (q === "" || t === "")
        return 0
    if (t === q)
        return 1
    // Shorter texts win within a tier: "Files" over "Files Settings" for "fi".
    const tightness = q.length / t.length
    if (t.startsWith(q))
        return 0.9 + 0.08 * tightness
    const words = t.split(/[\s\-_.:/]+/).filter(w => w !== "")
    if (words.some(w => w.startsWith(q)))
        return 0.8 + 0.08 * tightness
    if (q.length > 1 && isSubsequence(q, words.map(w => w[0]).join("")))
        return 0.75
    if (t.includes(q))
        return 0.65 + 0.08 * tightness
    return subsequence(q, t)
}

// Best weighted score over several fields: [[text, weight], ...].
function best(query, fields) {
    let top = 0
    for (const [text, weight] of fields) {
        if (!text)
            continue
        top = Math.max(top, score(query, text) * weight)
    }
    return top
}

function isSubsequence(q, t) {
    let i = 0
    for (let j = 0; j < t.length && i < q.length; j++) {
        if (t[j] === q[i])
            i++
    }
    return i === q.length
}

// Characters of q in order with gaps: 0.2 to 0.5, fewer and shorter gaps
// score higher. Single characters never match this loosely.
function subsequence(q, t) {
    if (q.length < 2)
        return 0
    let i = 0
    let gaps = 0
    let last = -1
    for (let j = 0; j < t.length && i < q.length; j++) {
        if (t[j] !== q[i])
            continue
        if (last >= 0 && j > last + 1)
            gaps += j - last - 1
        last = j
        i++
    }
    if (i < q.length)
        return 0
    return 0.2 + 0.3 / (1 + gaps / q.length)
}
