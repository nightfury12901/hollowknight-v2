"""Every line the game speaks, by character, numbered, for recording.  python tools/voice/make_script.py  (from the project folder)"""
import json, re, glob, os, collections, sys
sys.stdout.reconfigure(encoding="utf-8")
NAMES = {"VOICE": "THE VOICE / HOLLOW KING", "HOLLOW KING": "THE VOICE / HOLLOW KING", "OSRIC": "THE VOICE / HOLLOW KING", "VARYNTH": "THE VOICE / HOLLOW KING", "THE VOICE": "THE VOICE / HOLLOW KING", "THE HOLLOW KING": "THE VOICE / HOLLOW KING", "A KIND VOICE": "THE VOICE / HOLLOW KING", "GUARDIAN ILYRA": "ILYRA",
    "IONE MARR": "IONE", "JORIC FEN": "JORIC", "SEFA ROOK": "SEFA", "ORIN PELL": "ORIN", "CASS RENN": "CASS", "NERA VALE": "NERA", "OLD KETTER": "KETTER", "TOBIN REED": "TOBIN",
    "WREN TALLOW": "WREN", "AMA FENNICK": "AMA", "THE FIRST KAEL": "FIRST KAEL", "MOTHER AUNE": "AUNE", "HOLLIS BRACK": "HOLLIS", "DOV MARREN": "DOV", "KEEPER HALDEN": "HALDEN"}
SKIP = {"", "NARRATOR", "III", "VII", "LMB", "RMB", "MMB", "SHUT", "T  E  R  X  Z"}   # words on the screen, nobody's voice
REG = ["sanctuary", "vareth", "aetherion", "ashen", "drowned", "frost", "depths"]
lines = collections.OrderedDict()   # who -> [(chapter, place, text)]
seen = set()
def add(who, ch, where, text, kind="scene"):
    who = who.strip().upper(); who = NAMES.get(who, who); text = text.strip()
    if who in SKIP or not text or not re.search(r"[A-Za-z]", text) or (who, text) in seen: return
    seen.add((who, text)); lines.setdefault(who, []).append((ch, where, text, kind))
STR = r'"((?:[^"\\]|\\.)*)"'
CON = re.compile(r'^const ([A-Z]+) *:?=+ *"([A-Z ]+)"', re.M)
base = {"K": "KAEL", "V": "VOICE", "VOICE": "VOICE"}
FILES = [(n, "scripts/story/chapter%d.gd" % n) for n in range(1, 10)]
FILES += [(2, "scripts/world/vareth/*.gd"), (3, "scripts/world/aetherion/**/*.gd"), (4, "scripts/world/ashen/*.gd"), (4, "scripts/combat/ashen_tyrant.gd"), (5, "scripts/world/drowned/*.gd"),
    (5, "scripts/combat/drowned_sovereign.gd"), (6, "scripts/world/frost/*.gd"), (6, "scripts/combat/memory_warden.gd"), (6, "scripts/combat/aera_duel.gd"),
    (7, "scripts/world/depths/*.gd"), (7, "scripts/combat/last_king.gd"), (8, "scripts/combat/first_kael.gd"), (9, "scripts/story/*.gd"), (1, "scripts/world/sanctuary/**/*.gd"), (1, "scripts/combat/*.gd")]
LINE = re.compile(r'\[(?:[^\[\],"]+, *)?("[A-Za-z][A-Za-z\' ]+"|[A-Z]{1,5}), *' + STR + r'(?: if [^\[\]]*? else ' + STR + r')?')
SAY = re.compile(r'(?:speak|_say|say_line|subtitle|\.say|talk_line)\(("[A-Z][A-Z \']+"|[A-Z]{1,5}), *' + STR)
done = set()
for n, pat in FILES:
    for f in sorted(glob.glob(pat, recursive=True)):
        f = f.replace("\\", "/")
        if f in done: continue
        done.add(f)
        src = open(f, encoding="utf8").read()
        con = dict(base)
        if "late_chapter" in src[:200]: con.update(CON.findall(open("scripts/story/late_chapter.gd", encoding="utf8").read()))
        con.update(CON.findall(src))
        scene = os.path.basename(f)[:-3].replace("_", " ")
        for l in src.split("\n"):
            m = re.match(r"(?:static )?func (\w+)", l)
            if m: scene = m[1].strip("_").replace("_", " ")
            m = re.search(r'"id": "(c\d\.[\w.]+)"', l)
            where = m[1].split(".", 1)[1].replace("_", " ") if m else scene
            for g in LINE.findall(l) + [x + ("",) for x in SAY.findall(l)]:
                w = g[0]
                who = w.strip('"') if w[0] == '"' else con.get(w)
                if not who or (who != who.upper()) or (w[0] == '"' and (len(who) < 3 or who in ("MULTIMESH",))): continue
                for t in g[1:]:
                    if " " in t or t.endswith((".", "?", "!")): add(who, n, where, t.replace('\\"', '"').replace("\\n", " "))
for i, r in enumerate(REG):
    p = "data/%s/dialogue.json" % r
    if not os.path.exists(p): continue
    def walk(o, key, who):
        if isinstance(o, dict):
            w = o.get("speaker", who)
            for x in o.get("lines", []) if isinstance(o.get("lines"), list) else []:
                if isinstance(x, list) and len(x) > 1 and isinstance(x[1], str): add(x[0], i + 1, key, x[1], "talk")
            t = o.get("text")
            if isinstance(t, str) and w: add(w, i + 1, key, t, "talk")
            for k, v in o.items():
                if k in ("choices", "options"):
                    for c in v if isinstance(v, list) else v.values():
                        if isinstance(c, dict):
                            if isinstance(c.get("text"), str): add("KAEL", i + 1, key, c["text"], "choice")
                            for kk, vv in c.items():
                                if kk != "text": walk(vv, key, w)
                elif isinstance(v, (dict, list)): walk(v, key if key else k, w)
        elif isinstance(o, list):
            for x in o: walk(x, key, who)
    walk(json.load(open(p, encoding="utf8")), "", "")

NOTE = {
 "KAEL": "Our hero, a tired soldier. Plain and quiet; says less than he means. Dry humour. He almost never shouts.",
 "THE VOICE / HOLLOW KING": "A warm, patient, slightly amused older voice, close to the ear, like a good friend. Never evil, never grand, never a villain laugh. In chapter 6 he is frightened. In chapter 7 he is simply old, tired and sorry.",
 "AERA": "Kael's younger sister, a young woman. Tired and guarded, then breaking open. Brave, stubborn, with a sudden laugh.",
 "ILYRA": "The old guardian of the Sanctuary. Calm and exact, with a tenderness that she hides.",
 "BEXA": "A blacksmith in the Ashen Reach. Loud, warm, blunt, funny.",
 "JORIC": "Quartermaster. Fussy, counts everything, kind underneath.",
 "IONE": "A scholar of Aetherion. Clever and quick; talks fast to keep from being sad.",
 "SORN": "The Tyrant. A heavy, exhausted man who believed he was protecting people. Not a monster.",
 "SUNNA": "An old woman of the frozen north. Unhurried, practical, very gentle.",
 "FIRST KAEL": "Kael again, but older in himself and at peace. The same person who records Kael, slower and lower.",
 "ORIN": "Old, precise, enjoys explaining.", "NERA": "Map-maker. Brisk and curious.", "PERRIN": "A young record-keeper, earnest, easily flustered.",
 "MARIS": "The drowned queen. Soft and formal, with grief under it.", "VAELTHAR": "Lord of the sky city. Certain, cold, elegant.", "SEFA": "A soldier who once left her post. Ashamed, honest.",
 "LINNET": "A child.", "TAM": "A boy.", "THE MONARCH": "Something very old and slow, like wood creaking."}
for w in ("FIRST KAEL", "SUNNA", "ILYRA", "BEXA"):      # too much of the story is in their talk to leave silent
    lines[w] = [(a, b, c, "scene") for a, b, c, _ in lines[w]]
def slug(w): return re.sub(r"[^A-Z]+", "_", w.replace("THE VOICE / HOLLOW KING", "VOICE")).strip("_")
def html():
    from html import escape as e
    who = sorted(lines, key=lambda w: (-sum(1 for l in lines[w] if l[3] == "scene"), -len(lines[w])))
    o = ["""<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>The Hollow Crown: voice script</title>
<style>body{font:17px/1.5 Georgia,serif;max-width:900px;margin:2em auto;padding:0 1em;color:#222;background:#fbf8f2}h1,h2{font-weight:normal}h2{border-bottom:2px solid #b08a48;margin-top:2.4em}
table{border-collapse:collapse;width:100%}td{padding:.45em .5em;border-bottom:1px solid #e2dac8;vertical-align:top}td:first-child{width:1.5em}td:nth-child(2){font:13px Consolas,monospace;white-space:nowrap;color:#7a5a20}td:last-child{font-size:13px;color:#777;width:10em}
.note{color:#555;font-style:italic}.opt td{color:#666}summary{cursor:pointer;color:#7a5a20;margin:1em 0}input:checked{accent-color:#7a5a20}@media print{h2{page-break-before:always}details{display:none}}</style>
<h1>The Hollow Crown: voice script</h1><p>Record the main list first. The second list under each name can stay as text. Every line has a file name: save the recording under exactly that name. Your ticks are remembered in this browser.</p>
<p><b>This gives away the whole story.</b> If someone in the family wants to play it fresh, send them only their own part.</p><ul>"""]
    for w in who:
        a = [l for l in lines[w] if l[3] == "scene"]; b = [l for l in lines[w] if l[3] != "scene"]
        o.append('<li><a href="#%s">%s</a>: %d main lines%s</li>' % (slug(w), e(w.title()), len(a), ", %d optional" % len(b) if b else ""))
    o.append("</ul>")
    for w in who:
        o.append('<h2 id="%s">%s</h2>' % (slug(w), e(w.title())))
        if w in NOTE: o.append('<p class="note">%s</p>' % e(NOTE[w]))
        n = 0
        for opt in (False, True):
            r = [l for l in lines[w] if (l[3] != "scene") == opt]
            if not r: continue
            if opt: o.append("<details><summary>%d optional lines (conversations and answers the player picks)</summary>" % len(r))
            o.append('<table%s>' % (' class="opt"' if opt else ""))
            for c, wh, t, k in r:
                n += 1; i = "%s_%03d" % (slug(w), n)
                o.append('<tr><td><input type="checkbox" id="%s"></td><td>%s.wav</td><td>%s</td><td>Ch %d, %s%s</td></tr>' % (i, i, e(t), c, e(wh), " (choice)" if k == "choice" else ""))
            o.append("</table>" + ("</details>" if opt else ""))
    o.append("<script>document.querySelectorAll('input').forEach(b=>{try{b.checked=localStorage[b.id]=='1';b.onchange=()=>localStorage[b.id]=b.checked?'1':'0'}catch(_){}})</script></html>")
    return "\n".join(o)
if __name__ == "__main__":
    tot = 0; wt = 0
    for w in sorted(lines, key=lambda w: -len(lines[w])):
        a = [l for l in lines[w] if l[3] == "scene"]; n = sum(len(l[2].split()) for l in a); tot += len(a); wt += n
        print("%-26s main %4d (%5d words)  optional %3d" % (w, len(a), n, len(lines[w]) - len(a)))
    print("main", tot, "lines", wt, "words; all", sum(map(len, lines.values())))
    os.makedirs("docs/voice", exist_ok=True)
    open("docs/voice/VOICE_SCRIPT.html", "w", encoding="utf8", newline="\n").write(html())
