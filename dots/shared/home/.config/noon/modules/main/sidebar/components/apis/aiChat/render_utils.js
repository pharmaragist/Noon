.pragma library

function escapeHtml(s) {
    return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
}

function toFileUrl(p) {
    return p.startsWith("file://") ? p : (p.startsWith("/") ? `file://${p}` : p)
}

function linkMediaPaths(text) {
    return text.replace(/(^|\s)(\/[^\s:*?"'<>|()\[\]]+\.(png|jpe?g|gif|webp|bmp|svg))/g, (m, pre, p) => `${pre}[${p}]`)
}

function processText(input, latexService, formulaMap) {
    if (!input)
        return ""

    const parts = input.split(/(\$\$[\s\S]*?\$\$)/g)
    let result = ""
    for (let i = 0; i < parts.length; i++) {
        const p = parts[i]
        if (p.startsWith("$$") && p.endsWith("$$")) {
            const formula = p.slice(2, -2).trim()
            if (formula) {
                const [hash, ready] = latexService.requestRender(formula)
                if (!hash) {
                    result += `$$${formula}$$`
                    continue
                }
                const imagePath = `${latexService.latexOutputPath}/${hash}.png`
                const prev = formulaMap[hash]
                if (prev && prev.ready) {
                    result += `[${prev.path}]`
                } else {
                    formulaMap[hash] = { path: imagePath, ready: !!ready }
                    if (ready)
                        result += `[${imagePath}]`
                }
            }
        } else {
            try {
                result += linkMediaPaths(p)
            } catch (e) {
                result += p
            }
        }
    }
    return result
}

function computeChunks(text, splitEnabled) {
    if (!text)
        return []
    return splitEnabled ? text.split(/\n{2,}/).filter(chunk => chunk.trim() !== "") : [text]
}

function renderInline(s, t) {
    const tokens = []
    const codeSize = Math.max(10, Math.round(t.baseSize * 0.88))
    const stash = html => {
        const idx = tokens.length
        tokens.push(html)
        return `\u0000T${idx}\u0000`
    }

    let out = s
    out = out.replace(/!\[([^\]]*)\]\(([^)]+)\)/g, (m, alt, url) => {
        return stash(`&nbsp;<img src="${toFileUrl(url.trim())}" />&nbsp;`)
    })
    out = out.replace(/\[(\/[^\]]+\.(?:png|jpe?g|gif|webp|bmp|svg))\]/gi, (m, url) => {
        return stash(`&nbsp;<img src="${toFileUrl(url.trim())}" />&nbsp;`)
    })
    out = out.replace(/`([^`]+)`/g, (m, code) => {
        return stash(`<span style="font-family:'${t.mono}';font-size:${codeSize}px;background-color:${t.codeBg};color:${t.codeFg};">&nbsp;${escapeHtml(code)}&nbsp;</span>`)
    })
    out = out.replace(/\[([^\]]+)\]\(([^)]+)\)/g, (m, label, url) => {
        return stash(`<a href="${escapeHtml(url.trim())}" style="color:${t.link};text-decoration:none;">${escapeHtml(label)}</a>`)
    })

    out = escapeHtml(out)
    out = out.replace(/\*\*\*([^*]+)\*\*\*/g, "<b><i>$1</i></b>")
    out = out.replace(/\*\*([^*]+)\*\*/g, "<b>$1</b>")
    out = out.replace(/__([^_]+)__/g, "<b>$1</b>")
    out = out.replace(/\*([^*\n]+)\*/g, "<i>$1</i>")
    out = out.replace(/~~([^~]+)~~/g, `<s style="color:${t.sub};">$1</s>`)

    return out.replace(/\u0000T(\d+)\u0000/g, (m, i) => tokens[Number(i)])
}

function parseTableRow(line) {
    return line.trim().replace(/^\|/, "").replace(/\|$/, "").split("|").map(c => c.trim())
}

function parseTableAlign(line) {
    return parseTableRow(line).map(c => {
        if (c.startsWith(":") && c.endsWith(":")) return "center"
        if (c.endsWith(":")) return "right"
        return "left"
    })
}

function shortRuleHtml(color) {
    return `<table width="100%" cellspacing="0" cellpadding="0" style="margin-top:14px;margin-bottom:14px;"><tr><td width="29%" style="font-size:1px;">&nbsp;</td><td width="42%" height="1" bgcolor="${color}" style="font-size:1px;">&nbsp;</td><td width="29%" style="font-size:1px;">&nbsp;</td></tr></table>`
}

function mdToRichHtml(md, t) {
    const lines = md.split("\n")
    const out = []
    let listTag = ""
    let quoteLines = []
    const bodyPx = t.baseSize
    const smallPx = Math.max(10, Math.round(bodyPx * 0.88))

    function flushList() {
        if (listTag) {
            out.push(`</${listTag}>`)
            listTag = ""
        }
    }

    function flushQuote() {
        if (quoteLines.length === 0)
            return
        const body = quoteLines.map(l => renderInline(l, t)).join("<br/>")
        out.push(`<table width="100%" cellspacing="0" cellpadding="0" style="margin-top:10px;margin-bottom:12px;"><tr><td width="3" bgcolor="${t.accent}">&nbsp;</td><td width="14">&nbsp;</td><td style="padding:4px 0px;color:${t.sub};font-style:italic;line-height:158%;">${body}</td></tr></table>`)
        quoteLines = []
    }

    for (let i = 0; i < lines.length; i++) {
        const line = lines[i]
        const trimmed = line.trim()

        const q = line.match(/^\s*>\s?(.*)$/)
        if (q) {
            flushList()
            quoteLines.push(q[1])
            continue
        }
        flushQuote()

        if (/^(\*{3,}|-{3,}|_{3,})$/.test(trimmed)) {
            flushList()
            out.push(shortRuleHtml(t.border))
            continue
        }

        if (line.includes("|") && i + 1 < lines.length && /^\s*\|?\s*:?-{2,}:?\s*(\|\s*:?-{2,}:?\s*)+\|?\s*$/.test(lines[i + 1])) {
            flushList()
            const headers = parseTableRow(line)
            const aligns = parseTableAlign(lines[i + 1])
            const cols = headers.length
            i += 2
            let html = `<table width="100%" cellspacing="0" cellpadding="0" style="margin-top:10px;margin-bottom:14px;">`
            html += `<tr>` + headers.map((h, idx) => `<th align="${aligns[idx] ?? "left"}" style="padding:8px 10px;color:${t.heading};font-weight:600;font-size:${smallPx}px;">${renderInline(h, t)}</th>`).join("") + `</tr>`
            html += `<tr><td colspan="${cols}" height="2" bgcolor="${t.heading}" style="font-size:1px;"></td></tr>`
            let rowIdx = 0
            while (i < lines.length && lines[i].includes("|") && lines[i].trim() !== "") {
                if (rowIdx > 0)
                    html += `<tr><td colspan="${cols}" height="1" bgcolor="${t.border}" style="font-size:1px;"></td></tr>`
                const cells = parseTableRow(lines[i])
                html += `<tr>` + cells.map((c, idx) => `<td valign="middle" align="${aligns[idx] ?? "left"}" style="padding:9px 10px;color:${t.fg};line-height:148%;">${renderInline(c, t)}</td>`).join("") + `</tr>`
                rowIdx++
                i++
            }
            i--
            html += `</table>`
            out.push(html)
            continue
        }

        const h = line.match(/^(#{1,4})\s+(.*)$/)
        if (h) {
            flushList()
            const lvl = h[1].length
            const scales = [1.6, 1.28, 1.12, 1.02]
            const weights = [700, 600, 600, 600]
            const mt = [16, 16, 12, 10][lvl - 1]
            const mb = [8, 6, 5, 4][lvl - 1]
            const px = Math.round(bodyPx * scales[lvl - 1])
            const col = lvl === 4 ? t.sub : t.heading
            out.push(`<p style="font-size:${px}px;font-weight:${weights[lvl - 1]};color:${col};margin-top:${mt}px;margin-bottom:${mb}px;line-height:124%;">${renderInline(h[2], t)}</p>`)
            continue
        }

        const task = line.match(/^\s*[-*+]\s+\[([ xX])\]\s+(.*)$/)
        if (task) {
            flushList()
            const done = task[1].toLowerCase() === "x"
            const box = done ? `<span style="color:${t.accent};">&#9745;</span>` : `<span style="color:${t.sub};">&#9744;</span>`
            const body = done ? `<span style="color:${t.sub};"><s>${renderInline(task[2], t)}</s></span>` : renderInline(task[2], t)
            out.push(`<p style="margin-top:0px;margin-bottom:6px;margin-left:8px;line-height:158%;">${box}&nbsp;&nbsp;${body}</p>`)
            continue
        }

        const ul = line.match(/^\s*[-*+]\s+(.*)$/)
        if (ul) {
            if (listTag !== "ul") {
                flushList()
                out.push(`<ul style="margin-top:4px;margin-bottom:10px;">`)
                listTag = "ul"
            }
            out.push(`<li style="margin-bottom:5px;line-height:158%;">${renderInline(ul[1], t)}</li>`)
            continue
        }

        const ol = line.match(/^\s*\d+[.)]\s+(.*)$/)
        if (ol) {
            if (listTag !== "ol") {
                flushList()
                out.push(`<ol style="margin-top:4px;margin-bottom:10px;">`)
                listTag = "ol"
            }
            out.push(`<li style="margin-bottom:5px;line-height:158%;">${renderInline(ol[1], t)}</li>`)
            continue
        }

        flushList()

        if (trimmed === "")
            continue

        out.push(`<p style="margin-top:0px;margin-bottom:11px;line-height:162%;">${renderInline(line, t)}</p>`)
    }

    flushQuote()
    flushList()
    return out.join("")
}
