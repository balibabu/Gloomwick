import math
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 22050
TWO_PI = 2.0 * math.pi
OUTPUT_DIR = Path(__file__).resolve().parent.parent / "audio"
DEFAULT_PEAK = 0.8
SHORT_PEAK = 0.85
HEAVY_PEAK = 0.95
DC_CUTOFF_HZ = 15.0
LOOP_SEAM_LIMIT = 0.01


def clamp(value, low, high):
    return low if value < low else high if value > high else value


def sample_count(duration):
    return max(1, int(round(duration * SAMPLE_RATE)))


def waveform_value(waveform, phase, duty):
    if waveform == "sine":
        return math.sin(TWO_PI * phase)
    if waveform == "saw":
        return 2.0 * phase - 1.0
    if waveform == "triangle":
        return 4.0 * abs(((phase + 0.75) % 1.0) - 0.5) - 1.0
    if waveform == "square":
        return (1.0 if phase < duty else -1.0) - (2.0 * duty - 1.0)
    raise ValueError("unknown waveform " + waveform)


def envelope_value(time, duration, attack, decay, sustain, release):
    attack_ramp = 1.0 if attack <= 0.0 else clamp(time / attack, 0.0, 1.0)
    if time <= attack:
        decay_curve = 1.0
    else:
        decay_curve = sustain + (1.0 - sustain) * math.exp(-(time - attack) / max(decay, 1e-6))
    release_ramp = 1.0 if release <= 0.0 else clamp((duration - time) / release, 0.0, 1.0)
    return attack_ramp * decay_curve * release_ramp


def tremolo_gain(time, depth, rate):
    if depth <= 0.0:
        return 1.0
    return 1.0 - depth * (0.5 + 0.5 * math.sin(TWO_PI * rate * time))


def lowpass_alpha(cutoff_hz):
    return 1.0 - math.exp(-TWO_PI * cutoff_hz / SAMPLE_RATE)


def swept_cutoff(start_hz, end_hz, progress):
    return start_hz * (end_hz / start_hz) ** progress


def tone(duration, waveform, frequency, slide=0.0, slide_power=1.0, duty=0.5, steps=(), attack=0.003, decay=0.08, sustain=0.0, release=0.01, vibrato=0.0, vibrato_rate=6.0, vibrato_ramp=0.0, tremolo=0.0, tremolo_rate=20.0, lowpass=0.0, gain=1.0, phase=0.0):
    total = sample_count(duration)
    step_list = sorted(steps)
    next_step = 0
    current_semitones = 0.0
    phase_accumulator = phase % 1.0
    alpha = 0.0 if lowpass <= 0.0 else lowpass_alpha(lowpass)
    filtered = 0.0
    samples = []
    for index in range(total):
        time = index / SAMPLE_RATE
        progress = (time / duration) ** slide_power
        while next_step < len(step_list) and time >= step_list[next_step][0]:
            current_semitones = step_list[next_step][1]
            next_step += 1
        pitch = frequency * 2.0 ** (slide * progress + current_semitones / 12.0)
        if vibrato > 0.0:
            ramp = 1.0 if vibrato_ramp <= 0.0 else clamp(time / vibrato_ramp, 0.0, 1.0)
            pitch *= 2.0 ** (vibrato * ramp * math.sin(TWO_PI * vibrato_rate * time))
        phase_accumulator = (phase_accumulator + pitch / SAMPLE_RATE) % 1.0
        value = waveform_value(waveform, phase_accumulator, duty)
        value *= envelope_value(time, duration, attack, decay, sustain, release)
        value *= tremolo_gain(time, tremolo, tremolo_rate)
        if alpha > 0.0:
            filtered += alpha * (value - filtered)
            value = filtered
        samples.append(value * gain)
    return samples


def noise(duration, attack=0.003, decay=0.08, sustain=0.0, release=0.01, lowpass_start=0.0, lowpass_end=0.0, highpass_start=0.0, highpass_end=0.0, poles=2, hold_rate=0.0, tremolo=0.0, tremolo_rate=20.0, gain=1.0, seed=1):
    total = sample_count(duration)
    rng = random.Random(seed)
    hold_period = 1 if hold_rate <= 0.0 else max(1, int(SAMPLE_RATE / hold_rate))
    lowpass_end = lowpass_start if lowpass_end <= 0.0 else lowpass_end
    highpass_end = highpass_start if highpass_end <= 0.0 else highpass_end
    lowpass_state_a = 0.0
    lowpass_state_b = 0.0
    highpass_state = 0.0
    raw = 0.0
    filtered = []
    for index in range(total):
        if index % hold_period == 0:
            raw = rng.uniform(-1.0, 1.0)
        progress = index / total
        value = raw
        if lowpass_start > 0.0:
            alpha = lowpass_alpha(swept_cutoff(lowpass_start, lowpass_end, progress))
            lowpass_state_a += alpha * (value - lowpass_state_a)
            if poles >= 2:
                lowpass_state_b += alpha * (lowpass_state_a - lowpass_state_b)
                value = lowpass_state_b
            else:
                value = lowpass_state_a
        if highpass_start > 0.0:
            alpha = lowpass_alpha(swept_cutoff(highpass_start, highpass_end, progress))
            highpass_state += alpha * (value - highpass_state)
            value = value - highpass_state
        filtered.append(value)
    highest = max((abs(value) for value in filtered), default=0.0)
    scale = gain if highest <= 0.0 else gain / highest
    samples = []
    for index in range(total):
        time = index / SAMPLE_RATE
        value = filtered[index] * envelope_value(time, duration, attack, decay, sustain, release)
        value *= tremolo_gain(time, tremolo, tremolo_rate)
        samples.append(value * scale)
    return samples


def mix(duration, layers):
    total = sample_count(duration)
    buffer = [0.0] * total
    for start_time, layer in layers:
        offset = sample_count(start_time)
        for index, value in enumerate(layer):
            position = offset + index
            if position >= total:
                break
            buffer[position] += value
    return buffer


def remove_dc_offset(samples):
    alpha = lowpass_alpha(DC_CUTOFF_HZ)
    state = 0.0
    cleaned = []
    for value in samples:
        state += alpha * (value - state)
        cleaned.append(value - state)
    return cleaned


def normalize_peak(samples, peak):
    highest = max((abs(value) for value in samples), default=0.0)
    if highest <= 0.0:
        return samples
    scale = peak / highest
    return [value * scale for value in samples]


def apply_edge_fades(samples, fade_seconds):
    fade_samples = min(sample_count(fade_seconds), len(samples) // 2)
    if fade_samples <= 0:
        return samples
    last = len(samples) - 1
    for index in range(fade_samples):
        gain = index / fade_samples
        samples[index] *= gain
        samples[last - index] *= gain
    return samples


def loop_chunk(total_samples):
    sample_period_ns = int(round(1e9 / SAMPLE_RATE))
    header = struct.pack("<9I", 0, 0, sample_period_ns, 60, 0, 0, 0, 1, 0)
    loop = struct.pack("<6I", 0, 0, 0, total_samples - 1, 0, 0)
    payload = header + loop
    return struct.pack("<4sI", b"smpl", len(payload)) + payload


def wav_bytes(samples, extra_chunks=()):
    frames = bytearray()
    for value in samples:
        frames += struct.pack("<h", int(round(clamp(value, -1.0, 1.0) * 32767)))
    format_chunk = struct.pack("<4sIHHIIHH", b"fmt ", 16, 1, 1, SAMPLE_RATE, SAMPLE_RATE * 2, 2, 16)
    data_header = struct.pack("<4sI", b"data", len(frames))
    body = b"WAVE" + format_chunk + b"".join(extra_chunks) + data_header + bytes(frames)
    return b"RIFF" + struct.pack("<I", len(body)) + body


def build_swing():
    duration = 0.18
    whoosh = noise(duration, attack=0.006, decay=0.14, sustain=0.3, release=0.03, lowpass_start=7000, lowpass_end=900, highpass_start=250, seed=11)
    body = tone(duration, "sine", 700, slide=-1.3, slide_power=1.2, attack=0.004, decay=0.07, release=0.03, gain=0.4)
    return mix(duration, [(0.0, whoosh), (0.0, body)])


def build_hit():
    duration = 0.12
    blip = tone(duration, "square", 620, slide=-1.8, slide_power=0.8, attack=0.002, decay=0.05, sustain=0.15, release=0.02, lowpass=4500)
    click = noise(0.05, attack=0.001, decay=0.018, release=0.008, lowpass_start=6000, seed=12, gain=0.9)
    thud = tone(duration, "sine", 160, slide=-1.0, slide_power=0.8, attack=0.001, decay=0.04, release=0.02, gain=0.7)
    return mix(duration, [(0.0, blip), (0.0, click), (0.0, thud)])


def build_hurt():
    duration = 0.3
    steps = [(0.1, -3), (0.19, -7)]
    voice = tone(duration, "saw", 466, slide=-0.25, steps=steps, attack=0.004, decay=0.12, sustain=0.55, release=0.07, vibrato=0.03, vibrato_rate=9, vibrato_ramp=0.05, lowpass=3800)
    sub = tone(duration, "square", 233, slide=-0.25, steps=steps, attack=0.004, decay=0.12, sustain=0.5, release=0.07, lowpass=2000, gain=0.25)
    return mix(duration, [(0.0, voice), (0.0, sub)])


def build_death():
    duration = 0.7
    layers = []
    for frequency, start, length, decay in ((440.0, 0.0, 0.19, 0.1), (349.23, 0.17, 0.19, 0.1), (293.66, 0.34, 0.36, 0.16)):
        layers.append((start, tone(length, "square", frequency, attack=0.004, decay=decay, release=0.04, lowpass=3500)))
        layers.append((start, tone(length, "sine", frequency / 2, attack=0.004, decay=decay, release=0.04, gain=0.35)))
    return mix(duration, layers)


def build_dash():
    duration = 0.15
    whoosh = noise(duration, attack=0.02, decay=0.06, sustain=0.3, release=0.03, lowpass_start=400, lowpass_end=7000, highpass_start=200, seed=13)
    rise = tone(duration, "sine", 320, slide=1.8, slide_power=1.3, attack=0.005, decay=0.08, sustain=0.3, release=0.03, gain=0.5)
    return mix(duration, [(0.0, whoosh), (0.0, rise)])


def build_flare():
    duration = 0.5
    sweep = tone(0.2, "sine", 420, slide=2.1, slide_power=1.4, attack=0.003, decay=0.1, sustain=0.4, release=0.04)
    sweep_square = tone(0.2, "square", 420, slide=2.1, slide_power=1.4, attack=0.003, decay=0.08, sustain=0.3, release=0.04, lowpass=6000, gain=0.3)
    ring_low = tone(0.4, "sine", 1760, attack=0.004, decay=0.16, release=0.06, tremolo=0.7, tremolo_rate=22, gain=0.7)
    ring_high = tone(0.4, "sine", 2637, attack=0.004, decay=0.12, release=0.06, tremolo=0.8, tremolo_rate=27, gain=0.45)
    return mix(duration, [(0.0, sweep), (0.0, sweep_square), (0.1, ring_low), (0.1, ring_high)])


def build_fizzle():
    duration = 0.2
    puff = noise(duration, attack=0.004, decay=0.12, sustain=0.15, release=0.03, lowpass_start=4000, lowpass_end=1200, hold_rate=8000, seed=15)
    body = tone(duration, "sine", 220, slide=-1.2, slide_power=0.8, attack=0.003, decay=0.06, release=0.03, gain=0.7)
    return mix(duration, [(0.0, puff), (0.0, body)])


def build_enemy_die():
    duration = 0.4
    ghost = tone(duration, "triangle", 660, slide=-1.6, slide_power=1.1, attack=0.01, decay=0.2, sustain=0.15, release=0.08, vibrato=0.05, vibrato_rate=7, vibrato_ramp=0.1, tremolo=0.4, tremolo_rate=16)
    mist = noise(duration, attack=0.01, decay=0.18, release=0.08, lowpass_start=3200, lowpass_end=700, seed=16, gain=0.5)
    return mix(duration, [(0.0, ghost), (0.0, mist)])


def build_ember():
    duration = 0.15
    first = tone(0.07, "sine", 1319, attack=0.002, decay=0.04, release=0.015)
    first_harmonic = tone(0.07, "sine", 2638, attack=0.002, decay=0.03, release=0.015, gain=0.3)
    second = tone(0.09, "sine", 1976, attack=0.002, decay=0.05, release=0.02)
    second_harmonic = tone(0.09, "sine", 3952, attack=0.002, decay=0.035, release=0.02, gain=0.3)
    return mix(duration, [(0.0, first), (0.0, first_harmonic), (0.06, second), (0.06, second_harmonic)])


def build_flask():
    duration = 0.2
    glug_low = tone(0.09, "sine", 170, slide=0.5, slide_power=0.8, attack=0.004, decay=0.05, release=0.02)
    glug_low_harmonic = tone(0.09, "sine", 340, slide=0.5, slide_power=0.8, attack=0.004, decay=0.04, release=0.02, gain=0.25)
    glug_high = tone(0.1, "sine", 230, slide=0.45, slide_power=0.8, attack=0.004, decay=0.05, release=0.02)
    glug_high_harmonic = tone(0.1, "sine", 460, slide=0.45, slide_power=0.8, attack=0.004, decay=0.04, release=0.02, gain=0.25)
    bubble_a = noise(0.03, attack=0.002, decay=0.01, release=0.008, lowpass_start=1500, seed=17, gain=0.2)
    bubble_b = noise(0.03, attack=0.002, decay=0.01, release=0.008, lowpass_start=1500, seed=18, gain=0.2)
    return mix(duration, [(0.0, glug_low), (0.0, glug_low_harmonic), (0.0, bubble_a), (0.095, glug_high), (0.095, glug_high_harmonic), (0.095, bubble_b)])


def build_heart():
    duration = 0.3
    layers = []
    for frequency, start in ((784.0, 0.0), (1046.5, 0.12)):
        length = duration - start
        layers.append((start, tone(length, "sine", frequency, attack=0.005, decay=0.11, release=0.05)))
        layers.append((start, tone(length, "sine", frequency * 2, attack=0.005, decay=0.08, release=0.05, gain=0.25)))
        layers.append((start, tone(length, "sine", frequency / 2, attack=0.005, decay=0.1, release=0.05, gain=0.2)))
    return mix(duration, layers)


def build_lamp_lit():
    duration = 0.5
    fundamental = tone(duration, "sine", 523.25, attack=0.004, decay=0.2, release=0.1)
    second_harmonic = tone(duration, "sine", 1046.5, attack=0.004, decay=0.14, release=0.1, gain=0.3)
    third_harmonic = tone(duration, "sine", 1569.75, attack=0.004, decay=0.1, release=0.1, gain=0.1)
    warm_third = tone(0.45, "sine", 659.26, attack=0.02, decay=0.18, release=0.1, gain=0.3)
    strike = noise(0.02, attack=0.001, decay=0.006, release=0.004, lowpass_start=5000, seed=29, gain=0.3)
    return mix(duration, [(0.0, fundamental), (0.0, second_harmonic), (0.0, third_harmonic), (0.04, warm_third), (0.0, strike)])


def build_rest():
    duration = 0.6
    layers = []
    for frequency, start in ((440.0, 0.0), (659.26, 0.2)):
        length = duration - start
        layers.append((start, tone(length, "sine", frequency, attack=0.01, decay=0.22, release=0.08)))
        layers.append((start, tone(length, "sine", frequency * 2, attack=0.01, decay=0.16, release=0.08, gain=0.2)))
    return mix(duration, layers)


def build_buy():
    duration = 0.2
    first = tone(0.08, "square", 987.77, attack=0.002, decay=0.035, release=0.02, lowpass=7000)
    second = tone(0.13, "square", 1318.51, attack=0.002, decay=0.055, release=0.03, lowpass=7000)
    return mix(duration, [(0.0, first), (0.07, second)])


def build_gate():
    duration = 0.8
    rumble = noise(0.6, attack=0.04, decay=0.25, sustain=0.6, release=0.04, lowpass_start=420, lowpass_end=140, tremolo=0.35, tremolo_rate=9, seed=19, gain=1.6)
    rumble_low = tone(0.6, "saw", 55, slide=-0.3, attack=0.04, decay=0.2, sustain=0.6, release=0.04, lowpass=300, tremolo=0.4, tremolo_rate=11, gain=0.9)
    clunk = tone(0.25, "sine", 130, slide=-1.8, slide_power=0.6, attack=0.002, decay=0.08, release=0.05, gain=0.9)
    clunk_noise = noise(0.08, attack=0.001, decay=0.025, release=0.01, lowpass_start=1800, lowpass_end=300, seed=20, gain=0.6)
    return mix(duration, [(0.0, rumble), (0.0, rumble_low), (0.55, clunk), (0.55, clunk_noise)])


def build_snuff_warning():
    duration = 0.6
    layers = []
    for start, frequency in ((0.0, 293.66), (0.3, 233.08)):
        layers.append((start, tone(0.12, "sine", frequency, attack=0.01, decay=0.2, sustain=0.5, release=0.02)))
        layers.append((start, tone(0.12, "sine", frequency * 3, attack=0.01, decay=0.15, sustain=0.4, release=0.02, gain=0.15)))
    return mix(duration, layers)


def build_soot_throw():
    duration = 0.15
    poot = tone(duration, "square", 230, slide=-1.1, slide_power=0.7, attack=0.003, decay=0.06, release=0.03, lowpass=2200)
    puff = noise(0.1, attack=0.003, decay=0.03, release=0.02, lowpass_start=1500, lowpass_end=500, seed=22, gain=0.35)
    return mix(duration, [(0.0, poot), (0.0, puff)])


def build_hound_growl():
    duration = 0.45
    growl = tone(duration, "saw", 105, slide=-0.35, attack=0.04, decay=0.2, sustain=0.7, release=0.1, vibrato=0.07, vibrato_rate=24, vibrato_ramp=0.08, tremolo=0.55, tremolo_rate=28, lowpass=1800)
    growl_detuned = tone(duration, "saw", 108, slide=-0.35, attack=0.04, decay=0.2, sustain=0.7, release=0.1, tremolo=0.5, tremolo_rate=31, lowpass=1800, gain=0.6)
    breath = noise(duration, attack=0.04, decay=0.2, sustain=0.6, release=0.1, lowpass_start=900, lowpass_end=600, tremolo=0.6, tremolo_rate=28, seed=23, gain=0.45)
    return mix(duration, [(0.0, growl), (0.0, growl_detuned), (0.0, breath)])


def build_hound_charge():
    duration = 0.3
    snarl = tone(duration, "saw", 170, slide=1.2, slide_power=1.2, attack=0.015, decay=0.1, sustain=0.6, release=0.06, vibrato=0.1, vibrato_rate=32, tremolo=0.5, tremolo_rate=36, lowpass=3500)
    snarl_detuned = tone(duration, "saw", 180, slide=1.2, slide_power=1.2, attack=0.015, decay=0.1, sustain=0.6, release=0.06, tremolo=0.5, tremolo_rate=39, lowpass=3500, gain=0.5)
    rush = noise(duration, attack=0.015, decay=0.1, sustain=0.5, release=0.06, lowpass_start=350, lowpass_end=3500, highpass_start=150, tremolo=0.5, tremolo_rate=40, seed=24, gain=0.7)
    return mix(duration, [(0.0, snarl), (0.0, snarl_detuned), (0.0, rush)])


def build_slam():
    duration = 0.4
    thud = tone(duration, "sine", 200, slide=-1.7, slide_power=0.7, attack=0.002, decay=0.2, release=0.06)
    impact = noise(0.12, attack=0.001, decay=0.05, release=0.02, lowpass_start=2500, lowpass_end=200, seed=25, gain=1.0)
    crack = noise(0.03, attack=0.001, decay=0.008, release=0.005, lowpass_start=8000, seed=26, gain=0.7)
    return mix(duration, [(0.0, thud), (0.0, impact), (0.0, crack)])


def build_boss_roar():
    duration = 1.2
    roar = tone(duration, "saw", 95, slide=-0.3, attack=0.09, decay=0.35, sustain=0.75, release=0.35, vibrato=0.12, vibrato_rate=9, vibrato_ramp=0.3, tremolo=0.35, tremolo_rate=14, lowpass=3000)
    roar_detuned = tone(duration, "saw", 98, slide=-0.3, attack=0.09, decay=0.35, sustain=0.75, release=0.35, tremolo=0.3, tremolo_rate=17, lowpass=3000, gain=0.6)
    roar_sub = tone(duration, "square", 47.5, slide=-0.3, attack=0.09, decay=0.35, sustain=0.75, release=0.35, lowpass=1500, gain=0.3)
    breath = noise(duration, attack=0.09, decay=0.35, sustain=0.7, release=0.35, lowpass_start=1400, lowpass_end=900, tremolo=0.4, tremolo_rate=14, seed=27, gain=0.5)
    return mix(duration, [(0.0, roar), (0.0, roar_detuned), (0.0, roar_sub), (0.0, breath)])


def build_summon():
    duration = 0.5
    rise = tone(duration, "sine", 300, slide=2.4, slide_power=1.3, attack=0.08, decay=0.2, sustain=0.7, release=0.2, vibrato=0.05, vibrato_rate=7, tremolo=0.4, tremolo_rate=11)
    rise_fifth = tone(duration, "triangle", 450, slide=2.4, slide_power=1.3, attack=0.08, decay=0.2, sustain=0.7, release=0.2, tremolo=0.5, tremolo_rate=13, gain=0.4)
    shimmer = noise(duration, attack=0.12, decay=0.2, sustain=0.7, release=0.2, lowpass_start=3000, lowpass_end=8000, highpass_start=2000, tremolo=0.6, tremolo_rate=9, seed=28, gain=0.25)
    return mix(duration, [(0.0, rise), (0.0, rise_fifth), (0.0, shimmer)])


def build_bell():
    duration = 2.5
    prime = 392.0
    partials = ((0.5, 0.55, 1.1), (1.0, 1.0, 0.9), (1.004, 0.4, 0.6), (1.2, 0.5, 0.6), (1.5, 0.35, 0.5), (2.0, 0.55, 0.45), (2.51, 0.22, 0.3), (3.0, 0.3, 0.25), (4.2, 0.15, 0.18), (5.4, 0.08, 0.12))
    layers = [(0.0, tone(duration, "sine", prime * ratio, attack=0.002, decay=decay, release=0.25, gain=amplitude)) for ratio, amplitude, decay in partials]
    layers.append((0.0, noise(0.03, attack=0.001, decay=0.008, release=0.006, lowpass_start=7000, seed=31, gain=0.35)))
    return mix(duration, layers)


def build_menu_move():
    duration = 0.08
    blip = tone(duration, "square", 1100, slide=0.25, attack=0.002, decay=0.03, release=0.012, lowpass=7000)
    return mix(duration, [(0.0, blip)])


def build_menu_select():
    duration = 0.15
    first = tone(0.07, "square", 880, attack=0.002, decay=0.03, release=0.015, lowpass=7000)
    second = tone(0.09, "square", 1318.51, attack=0.002, decay=0.045, release=0.025, lowpass=7000)
    return mix(duration, [(0.0, first), (0.06, second)])


def build_maren_talk():
    duration = 0.1
    voice = tone(duration, "triangle", 640, slide=-0.25, attack=0.004, decay=0.05, sustain=0.2, release=0.02, vibrato=0.06, vibrato_rate=14, vibrato_ramp=0.02)
    nasal = tone(duration, "sine", 1280, slide=-0.25, attack=0.004, decay=0.04, sustain=0.2, release=0.02, vibrato=0.06, vibrato_rate=14, vibrato_ramp=0.02, gain=0.15)
    return mix(duration, [(0.0, voice), (0.0, nasal)])


def build_crumble():
    duration = 0.5
    rattle = noise(duration, attack=0.01, decay=0.15, sustain=0.6, release=0.1, lowpass_start=1800, lowpass_end=600, tremolo=0.6, tremolo_rate=18, seed=41, gain=1.3)
    gravel = noise(duration, attack=0.02, decay=0.2, sustain=0.5, release=0.1, highpass_start=900, highpass_end=1800, tremolo=0.7, tremolo_rate=23, seed=42, gain=0.6)
    rumble = tone(duration, "sine", 70, slide=-0.2, attack=0.02, decay=0.2, sustain=0.6, release=0.1, tremolo=0.3, tremolo_rate=16, gain=0.7)
    return mix(duration, [(0.0, rattle), (0.0, gravel), (0.0, rumble)])


def build_crumble_break():
    duration = 0.6
    crack = noise(0.05, attack=0.001, decay=0.02, release=0.01, lowpass_start=7000, seed=43, gain=1.0)
    crumble = noise(0.35, attack=0.002, decay=0.12, sustain=0.3, release=0.1, lowpass_start=2200, lowpass_end=500, seed=44, gain=1.2)
    splash = noise(0.45, attack=0.03, decay=0.15, sustain=0.35, release=0.15, lowpass_start=3000, lowpass_end=400, highpass_start=200, seed=45, gain=0.9)
    plop = tone(0.25, "sine", 220, slide=-1.6, slide_power=0.7, attack=0.003, decay=0.1, release=0.08, gain=0.6)
    return mix(duration, [(0.0, crack), (0.0, crumble), (0.08, splash), (0.12, plop)])


def build_rock_push():
    duration = 0.3
    scrape = noise(duration, attack=0.01, decay=0.1, sustain=0.6, release=0.06, lowpass_start=1400, lowpass_end=700, tremolo=0.5, tremolo_rate=31, seed=46, gain=1.4)
    grind = tone(duration, "square", 62, slide=-0.15, attack=0.01, decay=0.1, sustain=0.6, release=0.06, lowpass=400, tremolo=0.4, tremolo_rate=27, gain=0.6)
    settle = tone(0.08, "sine", 140, slide=-1.2, attack=0.002, decay=0.04, release=0.02, gain=0.6)
    return mix(duration, [(0.0, scrape), (0.0, grind), (0.22, settle)])


def build_plate():
    duration = 0.18
    clack = noise(0.04, attack=0.001, decay=0.015, release=0.01, lowpass_start=5000, seed=47, gain=0.9)
    thunk = tone(0.14, "triangle", 240, slide=-1.4, slide_power=0.8, attack=0.002, decay=0.06, release=0.03, gain=0.9)
    stone = tone(0.1, "sine", 95, slide=-0.8, attack=0.001, decay=0.05, release=0.02, gain=0.7)
    return mix(duration, [(0.0, clack), (0.0, thunk), (0.0, stone)])


def build_bridge():
    duration = 0.7
    layers = []
    for start, frequency in ((0.0, 190), (0.12, 150), (0.24, 112)):
        layers.append((start, tone(0.16, "triangle", frequency, slide=-0.9, attack=0.003, decay=0.07, release=0.04, gain=0.8)))
        layers.append((start, noise(0.05, attack=0.001, decay=0.02, release=0.01, lowpass_start=2500, seed=48 + int(start * 100), gain=0.5)))
    splash = noise(0.35, attack=0.02, decay=0.12, sustain=0.3, release=0.12, lowpass_start=2600, lowpass_end=500, seed=49, gain=0.7)
    return mix(duration, layers + [(0.28, splash)])


def build_puff():
    duration = 0.45
    whoosh = noise(duration, attack=0.06, decay=0.12, sustain=0.5, release=0.15, lowpass_start=2600, lowpass_end=500, seed=50, gain=1.2)
    drop = tone(duration, "sine", 520, slide=-1.1, slide_power=1.1, attack=0.05, decay=0.15, sustain=0.3, release=0.15, gain=0.5)
    return mix(duration, [(0.0, whoosh), (0.0, drop)])


def build_tick():
    duration = 0.09
    blip = tone(duration, "square", 1250, slide=-0.3, attack=0.001, decay=0.03, release=0.01, lowpass=6000)
    click = noise(0.02, attack=0.001, decay=0.008, release=0.004, highpass_start=3000, seed=51, gain=0.7)
    return mix(duration, [(0.0, blip), (0.0, click)])


def build_wave():
    duration = 0.9
    horn = tone(duration, "saw", 110, attack=0.06, decay=0.3, sustain=0.7, release=0.3, vibrato=0.06, vibrato_rate=7, lowpass=2200)
    fifth = tone(duration, "saw", 165, attack=0.06, decay=0.3, sustain=0.7, release=0.3, vibrato=0.06, vibrato_rate=7, lowpass=2200, gain=0.6)
    drum = tone(0.25, "sine", 120, slide=-1.5, slide_power=0.7, attack=0.002, decay=0.12, release=0.05, gain=0.9)
    return mix(duration, [(0.0, horn), (0.0, fifth), (0.0, drum)])


EFFECTS = {
    "swing": (build_swing, SHORT_PEAK, 0.003, False),
    "hit": (build_hit, SHORT_PEAK, 0.003, False),
    "hurt": (build_hurt, DEFAULT_PEAK, 0.003, False),
    "death": (build_death, 0.76, 0.003, False),
    "dash": (build_dash, SHORT_PEAK, 0.003, False),
    "flare": (build_flare, DEFAULT_PEAK, 0.003, False),
    "fizzle": (build_fizzle, SHORT_PEAK, 0.003, False),
    "enemy_die": (build_enemy_die, DEFAULT_PEAK, 0.003, False),
    "ember": (build_ember, SHORT_PEAK, 0.003, False),
    "flask": (build_flask, SHORT_PEAK, 0.003, False),
    "heart": (build_heart, DEFAULT_PEAK, 0.003, False),
    "lamp_lit": (build_lamp_lit, DEFAULT_PEAK, 0.003, False),
    "rest": (build_rest, DEFAULT_PEAK, 0.003, False),
    "buy": (build_buy, 0.75, 0.003, False),
    "gate": (build_gate, DEFAULT_PEAK, 0.003, False),
    "snuff_warning": (build_snuff_warning, 0.7, 0.004, True),
    "soot_throw": (build_soot_throw, SHORT_PEAK, 0.003, False),
    "hound_growl": (build_hound_growl, DEFAULT_PEAK, 0.003, False),
    "hound_charge": (build_hound_charge, SHORT_PEAK, 0.003, False),
    "slam": (build_slam, HEAVY_PEAK, 0.004, False),
    "boss_roar": (build_boss_roar, DEFAULT_PEAK, 0.003, False),
    "summon": (build_summon, 0.72, 0.003, False),
    "bell": (build_bell, HEAVY_PEAK, 0.005, False),
    "menu_move": (build_menu_move, DEFAULT_PEAK, 0.003, False),
    "menu_select": (build_menu_select, 0.75, 0.003, False),
    "maren_talk": (build_maren_talk, SHORT_PEAK, 0.003, False),
    "crumble": (build_crumble, DEFAULT_PEAK, 0.003, False),
    "crumble_break": (build_crumble_break, DEFAULT_PEAK, 0.003, False),
    "rock_push": (build_rock_push, DEFAULT_PEAK, 0.003, False),
    "plate": (build_plate, SHORT_PEAK, 0.003, False),
    "bridge": (build_bridge, DEFAULT_PEAK, 0.003, False),
    "puff": (build_puff, 0.7, 0.003, False),
    "tick": (build_tick, 0.6, 0.003, False),
    "wave": (build_wave, DEFAULT_PEAK, 0.003, False),
}


def render(name, builder, peak, fade_seconds, loop):
    samples = apply_edge_fades(remove_dc_offset(builder()), fade_seconds)
    samples = normalize_peak(samples, peak)
    extra_chunks = (loop_chunk(len(samples)),) if loop else ()
    (OUTPUT_DIR / (name + ".wav")).write_bytes(wav_bytes(samples, extra_chunks))


def dbfs(rms):
    return -120.0 if rms <= 0.0 else 20.0 * math.log10(rms)


def loudest_window_rms(values, window_seconds=0.3):
    window = min(len(values), sample_count(window_seconds))
    if window <= 0:
        return 0.0
    running = sum(value * value for value in values[:window])
    best = running
    for index in range(window, len(values)):
        running += values[index] * values[index] - values[index - window] * values[index - window]
        best = max(best, running)
    return math.sqrt(best / window)


def verify(name, loop):
    path = OUTPUT_DIR / (name + ".wav")
    with wave.open(str(path), "rb") as stream:
        channels = stream.getnchannels()
        sample_width = stream.getsampwidth()
        rate = stream.getframerate()
        frames = stream.getnframes()
        raw = stream.readframes(frames)
    values = [frame[0] / 32767.0 for frame in struct.iter_unpack("<h", raw)]
    peak = max((abs(value) for value in values), default=0.0)
    rms = math.sqrt(sum(value * value for value in values) / len(values))
    loud = loudest_window_rms(values)
    dc = sum(values) / len(values)
    duration = frames / rate
    start = values[0] if values else 0.0
    end = values[-1] if values else 0.0
    problems = []
    if (channels, sample_width, rate) != (1, 2, SAMPLE_RATE):
        problems.append("format is %d ch / %d bytes / %d Hz" % (channels, sample_width, rate))
    if loop and (abs(start) > LOOP_SEAM_LIMIT or abs(end) > LOOP_SEAM_LIMIT):
        problems.append("loop seam is not silent")
    if peak > 1.0:
        problems.append("clipping")
    if abs(dc) > 0.002:
        problems.append("dc offset %+.4f" % dc)
    print("%-14s %6.3f s  peak %.3f  rms %.3f (%5.1f dBFS)  loudest 300 ms %5.1f dBFS  dc %+.4f  start %+.4f  end %+.4f  %s" % (name, duration, peak, rms, dbfs(rms), dbfs(loud), dc, start, end, "OK" if not problems else "PROBLEM: " + "; ".join(problems)))
    return problems


def check_directory(expected_names):
    present = sorted(path.name for path in OUTPUT_DIR.iterdir())
    missing = sorted(set(expected_names) - set(present))
    stray_wavs = sorted(name for name in present if name.endswith(".wav") and name not in expected_names)
    foreign = sorted(name for name in present if not name.endswith(".wav"))
    for name in missing:
        print("missing file: " + name)
    for name in stray_wavs:
        print("unexpected wav in audio/: " + name)
    for name in foreign:
        print("note: audio/%s was not created by this script" % name)
    print("audio/ holds %d wav files (%d expected) plus %d other files" % (len(present) - len(foreign), len(expected_names), len(foreign)))
    return missing + stray_wavs


def main():
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    expected_names = [name + ".wav" for name in EFFECTS]
    problems = []
    for name, (builder, peak, fade_seconds, loop) in EFFECTS.items():
        render(name, builder, peak, fade_seconds, loop)
        problems.extend(verify(name, loop))
    problems.extend(check_directory(expected_names))
    print("generated %d effects, %d problems" % (len(EFFECTS), len(problems)))
    return 1 if problems else 0


if __name__ == "__main__":
    raise SystemExit(main())
