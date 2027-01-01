"""The music, made ready for the game: every piece brought to the same loudness (-20 LUFS, two passes) and saved as Ogg.
   python tools/audio/prepare_music.py <folder with the mp3 files>
Sources: incompetech.com, Kevin MacLeod, CC BY 4.0 (CREDITS.md lists each one)."""
import json, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
SRC, OUT = sys.argv[1], os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "music")
NAMES = {"tenebrous_brothers_carnival_mermaid": "mermaid"}
N = "loudnorm=I=-20:TP=-2:LRA=20"
def one(f):
    n = os.path.splitext(f)[0]; o = os.path.join(OUT, NAMES.get(n, n) + ".ogg")
    if os.path.exists(o) and os.path.getsize(o) > 200000: return n, "kept"
    r = subprocess.run(["ffmpeg", "-hide_banner", "-i", os.path.join(SRC, f), "-af", N + ":print_format=json", "-f", "null", "-"], capture_output=True, text=True, errors="replace").stderr
    m = json.loads(re.findall(r"\{[^{}]*\}", r)[-1]); a = f"{N}:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", os.path.join(SRC, f), "-map", "0:a", "-map_metadata", "-1", "-af", a, "-ar", "44100", "-c:a", "libvorbis", "-q:a", "3.5", o], check=True)
    return n, m["input_i"], round(os.path.getsize(o) / 1e6, 1)
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with ThreadPoolExecutor(4) as T:
        for x in T.map(one, sorted(f for f in os.listdir(SRC) if f.endswith(".mp3"))): print(*x)
