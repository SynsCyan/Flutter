# 소리 파일 만들기(12/21): 잼민이 인트로 HTML의 Web Audio 소리를 그대로 옮기고,
# 게임 효과음·배경음도 같은 방식(발진기 + 노이즈 + 필터 + 볼륨 곡선)으로 만들어요.
# 녹음한 소리가 아니라 수식으로 만든 소리라 저작권 걱정이 없어요.
# 쓰는 법: python3 tool/audio/make_sfx.py assets/audio   (ffmpeg가 있으면 mp3로 바꿔요)
import os
import subprocess
import sys
import wave

import numpy as np

SR = 44100
OUT = sys.argv[1]
rng = np.random.default_rng(7)


def t_of(dur):
    return np.arange(int(SR * dur)) / SR


def pink_noise(dur):
    """HTML과 같은 부드러운 노이즈(세 단계 저역 통과 + 흰 노이즈)."""
    n = int(SR * dur)
    white = rng.uniform(-1, 1, n)
    out = np.empty(n)
    b0 = b1 = b2 = 0.0
    for i in range(n):
        w = white[i]
        b0 = 0.997 * b0 + w * 0.029
        b1 = 0.985 * b1 + w * 0.032
        b2 = 0.950 * b2 + w * 0.048
        out[i] = (b0 + b1 + b2 + w * 0.18) * 1.4
    return np.clip(out, -1, 1)


NOISE = pink_noise(3.5)


def noise(dur, offset=0.0):
    a = int(offset * SR)
    n = int(dur * SR)
    return NOISE[a:a + n].copy() if a + n <= len(NOISE) else np.resize(NOISE, n)


def ramp(points, dur, kind="lin"):
    """points = [(시간, 값), ...] 사이를 선형(lin) 또는 지수(exp)로 이어요."""
    t = t_of(dur)
    out = np.zeros_like(t)
    out[:] = points[0][1]
    for (t0, v0), (t1, v1) in zip(points, points[1:]):
        m = (t >= t0) & (t < t1)
        k = (t[m] - t0) / max(1e-9, t1 - t0)
        if kind == "exp" and v0 > 0 and v1 > 0:
            out[m] = v0 * (v1 / v0) ** k
        else:
            out[m] = v0 + (v1 - v0) * k
    out[t >= points[-1][0]] = points[-1][1]
    return out


def env(points, dur):
    """HTML처럼: 0.0001에서 선형으로 오르고, 지수로 내려가요. points=[(t,v,'lin'|'exp')]"""
    t = t_of(dur)
    out = np.full_like(t, points[0][1])
    for (t0, v0, _), (t1, v1, kind) in zip(points, points[1:]):
        m = (t >= t0) & (t < t1)
        k = (t[m] - t0) / max(1e-9, t1 - t0)
        if kind == "exp":
            out[m] = max(v0, 1e-4) * (max(v1, 1e-4) / max(v0, 1e-4)) ** k
        else:
            out[m] = v0 + (v1 - v0) * k
    out[t >= points[-1][0]] = points[-1][1]
    out[t < points[0][0]] = 0
    return out


def osc(kind, freq):
    ph = np.cumsum(freq) / SR
    if kind == "sine":
        return np.sin(2 * np.pi * ph)
    f = ph % 1.0
    if kind == "triangle":
        return 4 * np.abs(f - 0.5) - 1
    if kind == "square":
        return np.where(f < 0.5, 1.0, -1.0)
    if kind == "sawtooth":
        return 2 * f - 1
    raise ValueError(kind)


def biquad(x, ftype, freq, q):
    """RBJ 필터. freq는 숫자나 시간에 따라 바뀌는 배열(64샘플마다 다시 계산)."""
    freq = np.broadcast_to(np.asarray(freq, dtype=float), x.shape)
    y = np.zeros_like(x)
    x1 = x2 = y1 = y2 = 0.0
    for s in range(0, len(x), 64):
        f0 = min(max(freq[s], 10.0), SR * 0.45)
        w0 = 2 * np.pi * f0 / SR
        cw, sw = np.cos(w0), np.sin(w0)
        al = sw / (2 * q)
        if ftype == "lowpass":
            b0, b1, b2 = (1 - cw) / 2, 1 - cw, (1 - cw) / 2
        elif ftype == "highpass":
            b0, b1, b2 = (1 + cw) / 2, -(1 + cw), (1 + cw) / 2
        else:  # bandpass (constant 0 dB peak, Web Audio와 같음)
            b0, b1, b2 = al, 0.0, -al
        a0, a1, a2 = 1 + al, -2 * cw, 1 - al
        b0, b1, b2, a1, a2 = b0 / a0, b1 / a0, b2 / a0, a1 / a0, a2 / a0
        for i in range(s, min(s + 64, len(x))):
            xi = x[i]
            yi = b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            x2, x1, y2, y1 = x1, xi, y1, yi
            y[i] = yi
    return y


def place(total, part, at):
    a = int(at * SR)
    total[a:a + len(part)] += part[: max(0, len(total) - a)]


MASTER = 0.85


# 휴대폰 스피커에서도 들리게 소리마다 가장 큰 곳을 맞춰요(dB, 0이 최대).
# 웹 HTML 원래 크기는 아주 작아서, 서로의 크기 차이만 살리고 전체를 올렸어요.
PEAK_DB = {"ui_click": -12, "swing": -10, "dodge": -11, "pickup": -10, "wind_loop": -18,
           "bgm_dungeon": -12, "bgm_boss": -11, "reveal_swell": -8}


def save(name, x, loop=False):
    x = x * MASTER
    peak = np.max(np.abs(x)) or 1
    x = x * (10 ** (PEAK_DB.get(name, -6) / 20) / peak)
    if not loop:
        fade = int(0.004 * SR)
        x[-fade:] *= np.linspace(1, 0, fade)
    pcm = (x * 32767).astype(np.int16)
    wav = os.path.join(OUT, name + ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    # mp3로 바꿔요: 아이폰 사파리(웹 데모)는 ogg를 못 틀어서, 안드로이드·아이폰·웹 모두 되는 mp3로 맞춰요.
    mp3 = os.path.join(OUT, name + ".mp3")
    try:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libmp3lame", "-q:a", "4", mp3], check=True)
        os.remove(wav)
    except Exception:
        pass
    print(name, f"{len(x) / SR:.2f}s")


# ───────── 인트로(잼민이 HTML 그대로) ─────────

def ui_click():
    d = 0.07
    f = ramp([(0, 640), (0.045, 380)], d, "exp")
    return osc("triangle", f) * env([(0, 0.055, ""), (0.055, 0.0001, "exp")], d)


def ignite():
    d = 0.6
    out = np.zeros(int(SR * d))
    n = noise(0.55, 0.3)
    bp = biquad(n, "bandpass", ramp([(0, 340), (0.14, 1150), (0.48, 480)], 0.55, "exp"), 1.6)
    place(out, bp * env([(0, 0.0001, ""), (0.07, 0.11, "lin"), (0.52, 0.0001, "exp")], 0.55), 0)
    pop = osc("triangle", ramp([(0, 320), (0.055, 110)], 0.07, "exp"))
    place(out, pop * env([(0, 0.09, ""), (0.065, 0.0001, "exp")], 0.07), 0)
    return out


def reveal_swell():
    d = 3.3
    out = np.zeros(int(SR * d))
    n = noise(3.25)
    lp = biquad(n, "bandpass", ramp([(0, 190), (1.5, 520), (3.1, 240)], 3.25), 1.2)
    place(out, lp * env([(0, 0.0001, ""), (1.2, 0.065, "lin"), (3.2, 0.0001, "exp")], 3.25), 0)
    for i, fr in enumerate([73.42, 110.0, 174.61]):
        o = osc("sine" if i == 2 else "triangle", np.full(int(SR * 3.2), fr))
        o = biquad(o, "lowpass", ramp([(0, 340), (1.4, 620), (3.1, 260)], 3.2), 0.707)
        g = env([(0, 0.0001, ""), (1.15, 0.022 if i == 2 else 0.036, "lin"), (3.15, 0.0001, "exp")], 3.2)
        place(out, o * g, 0)
    return out


def gate():
    d = 1.35
    out = np.zeros(int(SR * d))
    latch = osc("square", ramp([(0, 480), (0.075, 120)], 0.095, "exp"))
    place(out, latch * env([(0, 0.05, ""), (0.09, 0.0001, "exp")], 0.095), 0)
    cd = 0.99
    creak = osc("sawtooth", ramp([(0, 98), (0.34, 142), (0.90, 72)], cd))
    creak = biquad(creak, "bandpass", ramp([(0, 340), (0.36, 520), (0.90, 240)], cd), 4.8)
    place(out, creak * env([(0, 0.0001, ""), (0.16, 0.075, "lin"), (0.96, 0.0001, "exp")], cd), 0.06)
    sd = 1.18
    sub = osc("sine", ramp([(0, 108), (1.13, 40)], sd, "exp"))
    place(out, sub * env([(0, 0.0001, ""), (0.16, 0.14, "lin"), (1.16, 0.0001, "exp")], sd), 0.12)
    return out


def flicker():
    d = 0.09
    n = noise(0.08, rng.uniform(0, 1.8))
    bp = biquad(n, "bandpass", 2100, 3.5)
    out = np.zeros(int(SR * d))
    place(out, bp * env([(0, 0.0001, ""), (0.008, 0.022, "lin"), (0.065, 0.0001, "exp")], 0.08), 0)
    return out


def wind_loop(dur=8.0):
    """밤바람: 대역 통과 260Hz, 0.125Hz로 천천히 흔들려요. 8초 안에 한 바퀴라 이어 붙여도 끊기지 않아요."""
    n = np.resize(NOISE, int(SR * (dur + 1)))
    t = t_of(dur + 1)
    f = 260 + 110 * np.sin(2 * np.pi * 0.125 * t)
    w = biquad(n, "bandpass", f, 0.7) * 0.032
    # 끝 1초를 앞과 겹쳐 이음매를 지워요.
    a = w[: int(SR * dur)].copy()
    tail = w[int(SR * dur):]
    k = np.linspace(0, 1, len(tail))
    a[: len(tail)] = a[: len(tail)] * k + tail * (1 - k)
    # 멀리서 들리는 불꽃 튐을 몇 번 섞어요.
    for at in (1.3, 3.9, 6.2):
        place(a, flicker(), at)
    return a


# ───────── 게임 효과음(같은 느낌으로 새로 만듦) ─────────

def swing(heavy=False):
    d = 0.32 if heavy else 0.2
    n = noise(d, rng.uniform(0, 2))
    f = ramp([(0, 500 if heavy else 900), (d * 0.45, 1600 if heavy else 2600), (d, 600)], d, "exp")
    w = biquad(n, "bandpass", f, 1.8) * env([(0, 0.0001, ""), (d * 0.35, 0.22 if heavy else 0.16, "lin"), (d, 0.0001, "exp")], d)
    if heavy:
        sub = osc("sine", ramp([(0, 140), (d, 60)], d, "exp")) * env([(0, 0.0001, ""), (0.06, 0.08, "lin"), (d, 0.0001, "exp")], d)
        w = w + sub
    return w


def hit():
    d = 0.14
    n = noise(d, rng.uniform(0, 2))
    thud = osc("triangle", ramp([(0, 260), (0.1, 90)], d, "exp")) * env([(0, 0.16, ""), (0.12, 0.0001, "exp")], d)
    crack = biquad(n, "bandpass", 1800, 2.0) * env([(0, 0.12, ""), (0.06, 0.0001, "exp")], d)
    return thud + crack


def enemy_die():
    d = 0.45
    n = noise(d, rng.uniform(0, 2))
    puff = biquad(n, "lowpass", ramp([(0, 2400), (d, 300)], d, "exp"), 0.8) * env([(0, 0.0001, ""), (0.02, 0.2, "lin"), (d, 0.0001, "exp")], d)
    squeak = osc("square", ramp([(0, 900), (0.12, 420)], d, "exp")) * env([(0, 0.03, ""), (0.12, 0.0001, "exp")], d)
    return puff + biquad(squeak, "lowpass", 2500, 0.7)


def player_hurt():
    d = 0.35
    o = osc("sawtooth", ramp([(0, 220), (0.3, 70)], d, "exp"))
    o = biquad(o, "lowpass", 900, 1.0) * env([(0, 0.0001, ""), (0.02, 0.16, "lin"), (0.32, 0.0001, "exp")], d)
    n = biquad(noise(d, 1.0), "bandpass", 700, 1.2) * env([(0, 0.1, ""), (0.15, 0.0001, "exp")], d)
    return o + n


def pickup():
    """재·영혼 줍기: 작은 두 음 딩."""
    d = 0.3
    out = np.zeros(int(SR * d))
    for at, fr in ((0, 880), (0.07, 1318.5)):
        o = osc("triangle", np.full(int(SR * 0.22), fr)) * env([(0, 0.07, ""), (0.2, 0.0001, "exp")], 0.22)
        place(out, o, at)
    return out


def oil_pickup():
    """기름 방울: 꿀렁 하는 물방울."""
    d = 0.25
    o = osc("sine", ramp([(0, 300), (0.08, 900), (0.2, 500)], d, "exp")) * env([(0, 0.0001, ""), (0.02, 0.12, "lin"), (0.22, 0.0001, "exp")], d)
    return o


def lantern_throw():
    """불꽃 던지기: 점화 + 날아가는 바람."""
    d = 0.55
    out = ignite()[: int(SR * d)] * 0.9
    n = noise(d, 0.9)
    w = biquad(n, "bandpass", ramp([(0, 600), (d, 1900)], d, "exp"), 2.2) * env([(0, 0.0001, ""), (0.1, 0.08, "lin"), (d, 0.0001, "exp")], d)
    return out + w


def fire_hit():
    """불꽃이 맞을 때: 퍽 + 지글."""
    d = 0.4
    n = noise(d, 1.5)
    boom = biquad(n, "lowpass", ramp([(0, 1800), (d, 200)], d, "exp"), 0.9) * env([(0, 0.0001, ""), (0.015, 0.22, "lin"), (d, 0.0001, "exp")], d)
    sizzle = biquad(noise(d, 2.2), "highpass", 3500, 0.7) * env([(0, 0.05, ""), (0.35, 0.0001, "exp")], d)
    return boom + sizzle


def dodge():
    d = 0.22
    n = noise(d, 0.4)
    return biquad(n, "bandpass", ramp([(0, 1400), (d, 500)], d, "exp"), 1.4) * env([(0, 0.0001, ""), (0.04, 0.13, "lin"), (d, 0.0001, "exp")], d)


def doors_open():
    """방을 정리하면 문이 열려요: 가벼운 철문."""
    return gate()[: int(SR * 1.0)] * 0.7


def stairs_open():
    """보스방 계단 문: 돌이 갈라지는 우르릉 + 불꽃 등장."""
    d = 1.6
    out = np.zeros(int(SR * d))
    n = noise(1.4, 0.2)
    rumble = biquad(n, "lowpass", 220, 0.9) * env([(0, 0.0001, ""), (0.2, 0.5, "lin"), (1.3, 0.0001, "exp")], 1.4)
    place(out, rumble, 0)
    for at in (0.05, 0.22, 0.41, 0.6):
        c = biquad(noise(0.07, rng.uniform(0, 2)), "bandpass", 2600, 3.0) * env([(0, 0.12, ""), (0.06, 0.0001, "exp")], 0.07)
        place(out, c, at)
    place(out, reveal_swell()[: int(SR * 1.0)] * 1.4, 0.6)
    place(out, ignite() * 0.8, 0.85)
    return out


def altar_chime():
    d = 1.6
    out = np.zeros(int(SR * d))
    for i, fr in enumerate([587.33, 880.0, 1174.66]):
        o = osc("sine", np.full(int(SR * 1.4), fr)) * env([(0, 0.0001, ""), (0.01, 0.06 - i * 0.012, "lin"), (1.35, 0.0001, "exp")], 1.4)
        place(out, o, i * 0.08)
    return out


def boss_roar():
    """쥐 왕 울음: 낮은 끽끽."""
    d = 0.9
    vib = 1 + 0.08 * np.sin(2 * np.pi * 18 * t_of(d))
    o = osc("sawtooth", ramp([(0, 180), (0.25, 320), (0.8, 120)], d, "exp") * vib)
    o = biquad(o, "bandpass", 900, 1.6) * env([(0, 0.0001, ""), (0.08, 0.28, "lin"), (0.85, 0.0001, "exp")], d)
    return o + biquad(noise(d, 0.5), "lowpass", 400, 0.8) * env([(0, 0.0001, ""), (0.1, 0.15, "lin"), (0.85, 0.0001, "exp")], d)


def fear_tick():
    """기름이 떨어져 공포가 쌓일 때: 낮은 심장 소리."""
    d = 0.55
    out = np.zeros(int(SR * d))
    for at, g in ((0, 0.3), (0.2, 0.22)):
        b = osc("sine", ramp([(0, 70), (0.12, 45)], 0.16, "exp")) * env([(0, 0.0001, ""), (0.01, g, "lin"), (0.15, 0.0001, "exp")], 0.16)
        place(out, b, at)
    return out


def dungeon_loop(dur=16.0, boss=False):
    """던전 배경음: 밤바람 + 낮은 고딕 화음(D2·A2·F3) + 가끔 불꽃 튐. 16초에 맞춰 끊김 없이 돌아가요."""
    t = t_of(dur)
    out = np.resize(wind_loop(8.0), len(t)) * (0.8 if boss else 1.0)
    chords = [[73.42, 110.0, 174.61], [65.41, 98.0, 155.56]] if not boss else [[73.42, 110.0, 155.56], [69.30, 103.83, 146.83]]
    half = len(t) // 2
    for ci, chord in enumerate(chords):
        seg = np.zeros(len(t))
        for i, fr in enumerate(chord):
            o = osc("sine" if i == 2 else "triangle", np.full(len(t), fr))
            o = biquad(o, "lowpass", 300 + 220 * np.sin(2 * np.pi * t / dur) ** 2, 0.707)
            seg += o * (0.02 if i == 2 else 0.03)
        # 반씩 번갈아(8초마다 화음이 바뀌고, 사이를 부드럽게 겹쳐요)
        w = 0.5 - 0.5 * np.cos(2 * np.pi * (t / dur - ci * 0.5))
        out += seg * w
    if boss:
        # 북 같은 낮은 박: 2박자 0.75초 간격
        beat = osc("sine", ramp([(0, 90), (0.15, 45)], 0.2, "exp")) * env([(0, 0.0001, ""), (0.01, 0.2, "lin"), (0.18, 0.0001, "exp")], 0.2)
        for k in range(int(dur / 0.75)):
            place(out, beat * (1.0 if k % 2 == 0 else 0.6), k * 0.75)
    return out


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, fn in [
        ("ui_click", ui_click), ("ignite", ignite), ("reveal_swell", reveal_swell), ("gate", gate),
        ("swing", lambda: swing(False)), ("swing_heavy", lambda: swing(True)), ("hit", hit),
        ("enemy_die", enemy_die), ("player_hurt", player_hurt), ("pickup", pickup), ("oil_pickup", oil_pickup),
        ("lantern_throw", lantern_throw), ("fire_hit", fire_hit), ("dodge", dodge), ("doors_open", doors_open),
        ("stairs_open", stairs_open), ("altar_chime", altar_chime), ("boss_roar", boss_roar), ("fear_tick", fear_tick),
    ]:
        save(name, fn())
    save("wind_loop", wind_loop(), loop=True)
    save("bgm_dungeon", dungeon_loop(), loop=True)
    save("bgm_boss", dungeon_loop(boss=True), loop=True)
