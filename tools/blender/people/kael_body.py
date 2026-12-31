import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from human import *

M = "macrodetails/"
MACROS = {M + "caucasian-male-young": 0.92, M + "caucasian-male-old": 0.08,
    M + "universal-male-young-averagemuscle-averageweight": 0.26, M + "universal-male-young-maxmuscle-averageweight": 0.66, M + "universal-male-old-averagemuscle-averageweight": 0.08,
    M + "proportions/male-young-averagemuscle-averageweight-idealproportions": 0.35, M + "proportions/male-young-maxmuscle-averageweight-idealproportions": 0.3,
    M + "height/male-young-averagemuscle-averageweight-maxheight": 0.02}
FACE = {"head/head-rectangular": 0.22, "head/head-oval": 0.35, "head/head-fat-decr": 0.65, "chin/chin-width-incr": 0.05, "chin/chin-bones-incr": 0.50, "chin/chin-jaw-drop-decr": 0.15,
    "chin/chin-prominent-incr": 0.35, "chin/chin-height-decr": 0.15, "head/head-scale-vert-decr": 0.05, "head/head-back-scale-depth-incr": 0.35, "head/head-scale-horiz-decr": 0.22, "cheek/*-cheek-bones-incr": 0.75, "cheek/*-cheek-volume-decr": 0.65, "cheek/*-cheek-inner-decr": 0.35,
    "nose/nose-hump-incr": 0.18, "nose/nose-scale-horiz-decr": 0.30, "nose/nose-width2-decr": 0.30, "nose/nose-width3-decr": 0.25, "nose/nose-point-width-decr": 0.25, "nose/nose-scale-depth-incr": 0.10,
    "eyebrows/eyebrows-trans-down": 0.55, "eyebrows/eyebrows-trans-forward": 0.55, "eyebrows/eyebrows-angle-down": 0.18,
    "eyes/*-eye-height2-decr": 0.30, "eyes/*-eye-scale-incr": 0.12, "eyes/*-eye-push1-in": 0.25, "mouth/mouth-scale-horiz-incr": 0.05, "mouth/mouth-upperlip-volume-decr": 0.05,
    "mouth/mouth-angles-down": 0.15, "ears/*-ear-wing-decr": 0.5, "forehead/forehead-temple-decr": 0.10,
    "neck/neck-scale-horiz-incr": 0.35, "neck/neck-scale-depth-incr": 0.25, "neck/neck-scale-vert-decr": 0.20, "neck/neck-back-scale-depth-incr": 0.30, "arms/*-upperarm-shoulder-muscle-incr": 0.35, "arms/*-lowerarm-muscle-incr": 0.25, "legs/*-upperleg-muscle-incr": 0.25, "legs/*-lowerleg-muscle-incr": 0.30, "torso/torso-muscle-pectoral-incr": 0.2, "torso/torso-vshape-incr": 0.40, "torso/torso-muscle-dorsi-incr": 0.2, "torso/measure-shoulder-dist-incr": 0.18, "stomach/stomach-tone-incr": 0.5,
    "legs/measure-upperleg-height-incr": 0.25, "legs/measure-lowerleg-height-incr": 0.22}

# a fuller, rested face: the first one read as starved and ill (hollow cheeks, sunk eyes, mouth turned down)
FACE.update({"head/head-fat-decr": 0.42, "cheek/*-cheek-volume-decr": 0.22, "cheek/*-cheek-inner-decr": 0, "cheek/*-cheek-bones-incr": 0.55, "head/head-scale-horiz-decr": 0.17, "head/head-rectangular": 0.32, "head/head-oval": 0.22, "eyebrows/eyebrows-trans-down": 0.32, "eyebrows/eyebrows-trans-forward": 0.35, "eyes/*-eye-height2-decr": 0.08, "eyes/*-eye-push1-in": 0.1, "eyes/*-eye-bag-decr": 0.6, "mouth/mouth-angles-down": 0, "mouth/mouth-lowerlip-volume-incr": 0.15, "chin/chin-width-incr": 0.1, "head/head-square": 0.05, "chin/chin-bones-incr": 0.6})
# v5: a face with years on it: broken nose, heavy brow, hard jaw, lids that do not open all the way
FACE.update({"head/head-fat-decr": 0.42, "cheek/*-cheek-volume-decr": 0.55, "cheek/*-cheek-inner-decr": 0.2, "cheek/*-cheek-bones-incr": 0.7, "head/head-scale-horiz-decr": 0.17, "head/head-rectangular": 0.32, "head/head-oval": 0.22, "eyebrows/eyebrows-trans-down": 0.55, "eyebrows/eyebrows-trans-forward": 0.6, "eyes/*-eye-height2-decr": 0.55, "eyes/*-eye-push1-in": 0.35, "eyes/*-eye-bag-decr": 0.2, "mouth/mouth-angles-down": 0, "mouth/mouth-lowerlip-volume-incr": 0, "chin/chin-width-incr": 0.3, "head/head-square": 0.05, "chin/chin-bones-incr": 0.8, "nose/nose-hump-incr": 0.6, "nose/nose-scale-depth-incr": 0.25, "nose/nose-width1-incr": 0.25, "chin/chin-prominent-incr": 0.45, "forehead/forehead-nubian-decr": 0.0, "eyes/*-eye-height1-decr": 0.3, "eyes/*-eye-height3-decr": 0.3, "eyebrows/eyebrows-angle-down": 0.35, "nose/nose-width2-incr": 0.2, "mouth/mouth-scale-horiz-incr": 0.2, "mouth/mouth-upperlip-volume-decr": 0.35})
FACE = {k: v for k, v in FACE.items() if v}

def kael(): return Human(MACROS, FACE)
