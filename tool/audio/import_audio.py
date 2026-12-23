"""시안님이 고른 소리를 게임 소리 파일로 바꿔요(12/22, 근로자가 만든 소리를 바꿈).

usage: python3 -I import_audio.py BGM_DIR KENNEY_DIR OUT_DIR
- BGM_DIR: Suno로 만든 배경음(mp3) 12개. 이름 앞부분으로 장면을 정해요.
    lullaby_* -> bgm_title_N   (오프닝)
    campfire_* -> bgm_lobby_N  (로비)
    drones_*, silence_* -> bgm_dungeon_N (던전)
    anvil_* -> bgm_boss_N      (보스방)
    curio_* -> bgm_shop_N      (올빼미 상점, Candlelit Crypt Curiosities)
    whisper_* -> bgm_treasure_N (보물방, The Vault's Whisper)
  앞뒤 무음을 자르고, 끝 3초를 처음 3초와 겹쳐 이어서 반복해도 끊기지 않게 해요.
- KENNEY_DIR: Kenney CC0 묶음을 푼 폴더(impact/Audio, iface/Audio, rpg/Audio).
  효과음 하나에 여러 파일을 두면 게임이 그중 하나를 무작위로 틀어요(<이름>_N.mp3).
출처는 assets/audio/CREDITS.md에 적어요.
"""
import os
import subprocess
import sys
import tempfile

import numpy as np

BGM, KEN, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(OUT, exist_ok=True)
SR = 44100


def decode(path, ch):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "s16le", "-ac", str(ch), "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16).astype(np.float32).reshape(-1, ch) / 32768.0


def encode(x, path, ch, kbps):
    with tempfile.NamedTemporaryFile(suffix=".raw", delete=False) as f:
        f.write((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
        tmp = f.name
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ac", str(ch), "-ar", str(SR), "-i", tmp,
                    "-codec:a", "libmp3lame", "-b:a", f"{kbps}k", path], check=True)
    os.remove(tmp)


def rms_db(x):
    return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)


def trim(x, thresh_db=-50):
    env = np.abs(x).max(axis=1)
    on = np.nonzero(env > 10 ** (thresh_db / 20))[0]
    return x[on[0]:on[-1] + 1] if len(on) else x


# ───────── 배경음 ─────────
SCENES = [("lullaby", "title"), ("campfire", "lobby"), ("drones", "dungeon"), ("silence", "dungeon"),
          ("anvil", "boss"), ("curio", "shop"), ("whisper", "treasure")]
count = {}
credits = []
for prefix, scene in SCENES:
    for name in sorted(os.listdir(BGM)):
        if not (name.startswith(prefix) and name.endswith(".mp3")):
            continue
        x = trim(decode(os.path.join(BGM, name), 2))
        cf = int(3.0 * SR)
        t = np.linspace(0, 1, cf)[:, None]
        # 끝 3초가 처음 3초로 스르르 넘어가게: [3초 .. 끝-3초] + (끝 3초 페이드아웃 + 처음 3초 페이드인)
        tail = x[-cf:] * np.cos(t * np.pi / 2) + x[:cf] * np.sin(t * np.pi / 2)
        loop = np.concatenate([x[cf:-cf], tail])
        loop *= 10 ** ((-20 - rms_db(loop)) / 20)  # 장면마다 크기를 비슷하게(평균 -20dB)
        peak = np.abs(loop).max()
        if peak > 0.95:
            loop *= 0.95 / peak
        n = count.get(scene, 0)
        count[scene] = n + 1
        out = f"bgm_{scene}_{n}.mp3"
        encode(loop, os.path.join(OUT, out), 2, 96)
        credits.append((out, f"Suno(시안님 Pro 구독으로 만듦) · 원본 {name} · {len(loop) / SR:.0f}초"))
        print(out, f"{len(loop) / SR:.1f}s")

# ───────── 효과음(Kenney CC0) ─────────
SFX = {  # 게임 소리 이름: [(묶음, 파일, 속도 배율)]
    "ui_click": [("iface", "click_001", 1), ("iface", "click_002", 1)],
    "ignite": [("rpg", "metalClick", 1)],  # 랜턴 뚜껑 딸깍(영혼 넣기·제단·모닥불)
    "gate": [("rpg", "metalLatch", 1), ("rpg", "creak1", 0.85)],  # 철문: 걸쇠 + 삐걱(이어 붙임)
    "swing": [("rpg", "knifeSlice", 1), ("rpg", "knifeSlice2", 1)],
    "swing_heavy": [("rpg", "chop", 0.9)],
    "hit": [("impact", f"impactPunch_medium_00{i}", 1) for i in range(5)],
    "enemy_die": [("impact", f"impactSoft_heavy_00{i}", 1) for i in range(3)],
    "player_hurt": [("impact", f"impactPunch_heavy_00{i}", 1) for i in range(3)],
    "dodge": [("rpg", f"footstep0{i}", 1) for i in range(4)],
    "pickup": [("rpg", "handleCoins", 1), ("rpg", "handleCoins2", 1)],
    "oil_pickup": [("impact", f"impactGlass_light_00{i}", 1) for i in range(3)],
    "lantern_throw": [("rpg", f"cloth{i}", 1) for i in range(1, 5)],
    "fire_hit": [("impact", f"impactSoft_medium_00{i}", 1) for i in range(3)],
    "doors_open": [("rpg", "doorOpen_1", 1), ("rpg", "doorOpen_2", 1)],
    "stairs_open": [("impact", "impactBell_heavy_000", 0.8)],
    "altar_chime": [("iface", "glass_001", 1), ("iface", "glass_002", 1)],
    "boss_roar": [("impact", "impactBell_heavy_003", 0.6)],  # 낮게 울리는 종
    "fear_tick": [("impact", "impactSoft_heavy_004", 0.6)],  # 느린 심장 소리
}
SUB = {"impact": "impact/Audio", "iface": "iface/Audio", "rpg": "rpg/Audio"}


def load_sfx(pack, base, rate):
    x = decode(os.path.join(KEN, SUB[pack], base + ".ogg"), 1)
    if rate != 1:  # 속도를 바꾸면 소리 높이도 같이 바뀌어요(낮고 느리게)
        idx = np.arange(0, len(x) - 1, rate)
        x = np.interp(idx, np.arange(len(x)), x[:, 0])[:, None]
    return x


for name, parts in SFX.items():
    pieces = [load_sfx(*p) for p in parts]
    if name == "gate":  # 하나로 이어 붙여요
        pieces = [np.concatenate([pieces[0], np.zeros((int(0.05 * SR), 1)), pieces[1]])]
    for i, x in enumerate(pieces):
        x = trim(x, -60)
        x *= 0.7 / max(np.abs(x).max(), 1e-6)  # 꼭대기를 -3dB에 맞춰요
        encode(x, os.path.join(OUT, f"{name}_{i}.mp3"), 1, 64)
    credits.append((f"{name}_0..{len(pieces) - 1}", "Kenney CC0 · " + ", ".join(f"{p[0]}/{p[1]}" for p in parts)))
    print(name, len(pieces))

with open(os.path.join(OUT, "CREDITS.md"), "w") as f:
    f.write("# 소리 출처\n\n")
    f.write("- 효과음: Kenney (www.kenney.nl) Impact Sounds 1.0, Interface Sounds 1.0, RPG Audio, "
            "모두 CC0(크레딧 필수 아님). tool/audio/import_audio.py로 잘라 크기를 맞췄어요.\n")
    f.write("- 배경음: 시안님이 Suno 유료(Pro) 구독으로 만든 곡이에요. 유료 구독으로 받은 곡은 상업용으로 쓸 수 있어요.\n\n")
    for a, b in credits:
        f.write(f"- `{a}`: {b}\n")
print(count)
