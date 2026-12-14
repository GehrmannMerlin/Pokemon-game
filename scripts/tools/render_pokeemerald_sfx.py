#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把 pokeemerald 的音效 MIDI 渲染成 WAV。

上游仓库里的音效不是采样，而是 `sound/songs/midi/se_*.mid`：一段标准 MIDI，
由 mid2agb 转成 m4a 字节码，再由 GBA 的 m4a 引擎（4 个 PSG 声道 + DirectSound）
实时合成。这里按同一条链路离线合成出 44.1 kHz / 16 bit / 立体声 WAV：

* 音色：midi.cfg 里 `-G` 指定的 voicegroup（`sound/voicegroups/*.inc`）。
* 命令：MIDI 控制器按 mid2agb 的映射转成 m4a 命令（VOL/PAN/BEND/BENDR/LFOS/
  MODT/TUNE/LFODL/MOD、xIECV/xIECL 伪回声），力度走 `g_noteVelocityLUT`。
* 节拍：m4a 每帧累加 tempoI（=BPM），满 150 走一次主循环；等待与门限都以
  「主循环次数」计，所以 1 个 m4a tick = 150/BPM 帧。
* 合成：PSG 的占空比、扫频、硬件包络、噪声 LFSR 与 DirectSound 的重采样、
  包络、伪回声都照 `src/m4a.c`（CgbSound）和 `src/m4a_1.s`（SoundMainRAM）移植；
  频率表与包络表从 `src/m4a_tables.c` 读取，不手抄。
* 采样：`sound/direct_sound_samples/*.wav` 按 wav2agb 的规则还原成 m4a 的
  `struct WaveData`——`freq` 取 `agbp` chunk（或 采样率 × 1024），`size` 取 `agbl`。
  混音步进是 `divFreq * MidiKeyToFreq()`（23 位定点，每 pcmFreq 采样累加一次）。

用法：
    python scripts/tools/render_pokeemerald_sfx.py \
        --source third_party/pokeemerald_sound \
        --out assets/audio/sfx \
        se_select se_ball_throw ...

未实现、且用到会直接报错的 m4a 特性：可编程波形声道（voice_programmable_wave）、
压缩采样（voice_directsound_compressed）。键分割音色已能按音符解析成实际音色。

与原作的有意偏差：midi.cfg 的 `-R` 混响未实现；居中声道的 PSG 包络按 15 截断；
DirectSound 按 m4a 的左右音量公式渲染立体声（原作 SOUNDCNT_H 只开左声道）；
写出 WAV 时去掉直流分量并加首尾 2 ms 淡入淡出（硬件靠输出耦合电容隔直）。
详见 docs/pokeemerald_sfx_integration.md。
"""

from __future__ import annotations

import argparse
import math
import os
import re
import struct
import sys
import wave
from dataclasses import dataclass, field

import numpy as np

FRAME_RATE = 59.7275          # GBA VBlank
SAMPLE_RATE = 44100
# SampleFreqSet(SOUND_MODE_FREQ_13379)：freq 索引 4 → gPcmSamplesPerVBlankTable[3] = 224
PCM_SAMPLES_PER_VBLANK = 224
PCM_FREQ = (597275 * PCM_SAMPLES_PER_VBLANK + 5000) // 10000      # = 13379 Hz
# soundInfo->divFreq = (16777216 / pcmFreq + 1) >> 1
PCM_DIV_FREQ = (16777216 // PCM_FREQ + 1) >> 1                     # = 627
# SoundMainRAM 里 DirectSound 的步进：每输出一个 pcmFreq 采样，
# fw += divFreq * MidiKeyToFreq()，整数部分取 fw >> 23。
PCM_STEP_SHIFT = 23
# 硬件混合：SOUNDCNT_H 未设 PSG/DS 音量位 → PSG 25%、DirectSound 50%；
# PSG 满幅 15/128*0.25，DirectSound 满幅 128/128*0.5，按峰峰值折算后取此比例。
PSG_GAIN = 0.117
DEFAULT_TEMPO = 500000        # MIDI 默认 120 BPM

SF_START = 0x80
SF_STOP = 0x40
SF_LOOP = 0x10
SF_IEC = 0x04
SF_ENV = 0x03
SF_ENV_ATTACK = 0x03
SF_ENV_DECAY = 0x02
SF_ENV_SUSTAIN = 0x01
SF_ENV_RELEASE = 0x00
SF_ON = SF_START | SF_STOP | SF_IEC | SF_ENV
MO_PIT = 0x02
MO_VOL = 0x01
ENV_DIR_INC = 0x08
ENV_DIR_DEC = 0x00
TONEDATA_TYPE_CGB = 0x07
TONEDATA_TYPE_SPL = 0x40
TONEDATA_TYPE_RHY = 0x80
MPT_FLG_VOLCHG = 0x03
MPT_FLG_PITCHG = 0x0C


def s8(value: int) -> int:
    value &= 0xFF
    return value - 0x100 if value & 0x80 else value


# ───────────────────────── 上游数据表 ─────────────────────────

class Tables:
    """从 src/m4a_tables.c 与 tools/mid2agb/tables.cpp 读表。"""

    def __init__(self, source: str) -> None:
        text = open(os.path.join(source, "src", "m4a_tables.c"), "r", encoding="utf-8", errors="replace").read()
        self.cgb_scale = self._array(text, "gCgbScaleTable")
        self.cgb_freq = self._array(text, "gCgbFreqTable")
        self.noise = self._array(text, "gNoiseTable")
        self.scale = self._array(text, "gScaleTable")
        self.freq = self._array(text, "gFreqTable")
        self.clock = self._array(text, "gClockTable")
        mid2agb = os.path.join(source, "tools", "mid2agb", "tables.cpp")
        if os.path.exists(mid2agb):
            self.velocity = self._array(open(mid2agb, encoding="utf-8", errors="replace").read(),
                                        "g_noteVelocityLUT")
        else:  # 与 tables.cpp 等价：4 的倍数，127 封顶
            self.velocity = [0] + [min(127, 4 * math.ceil(v / 4)) for v in range(1, 128)]

    @staticmethod
    def _array(text: str, name: str) -> list[int]:
        match = re.search(r"\b%s\[\]\s*=\s*\{(.*?)\};" % name, text, re.S)
        if not match:
            raise SystemExit("找不到数据表 %s" % name)
        body = re.sub(r"//.*", "", match.group(1))
        body = re.sub(r"/\*.*?\*/", "", body, flags=re.S)
        values = []
        for token in body.replace("\n", " ").split(","):
            token = token.strip().rstrip("uU")
            if token:
                values.append(int(token, 0))
        return values


def umul3232_h32(a: int, b: int) -> int:
    return ((a & 0xFFFFFFFF) * (b & 0xFFFFFFFF)) >> 32


# ───────────────────────── 音色 ─────────────────────────

@dataclass
class Tone:
    type: int = 0
    key: int = 60
    length: int = 0
    pan_sweep: int = 0
    wav: int = 0
    attack: int = 0
    decay: int = 0
    sustain: int = 0
    release: int = 0
    sample: str = ""
    split_group: str = ""
    split_table: str = ""

    @property
    def cgb_channel(self) -> int:
        return self.type & TONEDATA_TYPE_CGB


def parse_voicegroup(path: str) -> list[Tone]:
    tones: list[Tone] = []
    for raw in open(path, "r", encoding="utf-8", errors="replace"):
        line = raw.split("@")[0].strip()
        if not line or line.startswith(".") or line.startswith("voice_group"):
            continue
        macro, _, rest = line.partition(" ")
        args = [a.strip() for a in rest.split(",")] if rest.strip() else []
        args = [int(a, 0) if re.fullmatch(r"(0x[0-9A-Fa-f]+|\d+)", a) else a for a in args]
        tone = Tone()
        if macro in ("voice_square_1", "voice_square_1_alt"):
            tone.type = 1 if macro == "voice_square_1" else 9
            tone.key, tone.length, tone.pan_sweep, tone.wav = args[0], args[1], args[2], args[3]
            tone.attack, tone.decay = args[4] & 7, args[5] & 7
            tone.sustain, tone.release = args[6] & 0xF, args[7] & 7
        elif macro in ("voice_square_2", "voice_square_2_alt"):
            tone.type = 2 if macro == "voice_square_2" else 10
            tone.key, tone.length, tone.wav = args[0], args[1], args[2]
            tone.attack, tone.decay = args[3] & 7, args[4] & 7
            tone.sustain, tone.release = args[5] & 0xF, args[6] & 7
        elif macro in ("voice_noise", "voice_noise_alt"):
            tone.type = 4 if macro == "voice_noise" else 12
            tone.key, tone.length, tone.wav = args[0], args[1], args[2] & 1
            tone.attack, tone.decay = args[3] & 7, args[4] & 7
            tone.sustain, tone.release = args[5] & 0xF, args[6] & 7
        elif macro in ("voice_keysplit", "voice_keysplit_all"):
            tone.type = 0x40 if macro == "voice_keysplit" else 0x80
            tone.split_group = args[0].replace("voicegroup_", "")
            tone.split_table = args[1].replace("keysplit_", "") if len(args) > 1 else ""
        elif macro.startswith("voice_directsound"):
            flags = {
                "voice_directsound": 0x00,
                "voice_directsound_no_resample": 0x08,
                "voice_directsound_reverse": 0x10,
                "voice_directsound_compressed": 0x20,
                "voice_directsound_compressed_reverse": 0x30,
            }[macro]
            tone.type = flags
            tone.key, tone.length = args[0], args[1]
            tone.sample = args[2].replace("DirectSoundWaveData_", "")
            tone.attack, tone.decay, tone.sustain, tone.release = args[3], args[4], args[5], args[6]
        else:
            raise SystemExit("%s 里的音色宏 %s 暂未支持" % (path, macro))
        tones.append(tone)
    if len(tones) != 128:
        raise SystemExit("%s 解析出 %d 个音色，应为 128" % (path, len(tones)))
    return tones


def parse_direct_sound_data(path: str) -> dict[str, str]:
    """DirectSoundWaveData_xxx 标签 → 采样文件名（direct_sound_data.inc）。"""
    mapping: dict[str, str] = {}
    label = None
    for raw in open(path, "r", encoding="utf-8", errors="replace"):
        line = raw.split("@")[0].strip()
        if not line:
            continue
        if line.endswith("::"):
            label = line[:-2].replace("DirectSoundWaveData_", "")
        elif line.startswith(".incbin") and label:
            match = re.search(r'"([^"]+)"', line)
            if match:
                mapping[label] = os.path.basename(match.group(1)).replace(".bin", ".wav")
            label = None
    return mapping


def load_wave_data(path: str) -> Wave:
    """按 wav2agb 的规则把上游 .wav 还原成 m4a 的 struct WaveData。

    wav2agb（tools/wav2agb/converter.cpp）写出的头是：

        flags   u32   bit0 = DPCM 压缩，bit30 = 循环
        pitch   u32   = agbp chunk，或 sampleRate * 2^((60-midiKey)/12 + tuning/1200) * 1024
        loopStart u32
        size    u32   = agbl chunk，或 min(loopEnd, 采样数)

    上游仓库里 direct_sound_samples 下的 .wav 都带 smpl / agbp / agbl chunk，
    所以 pitch 与 size 可以无损还原，不能把 wav 头的采样率直接当成 WaveData.freq。
    """
    with open(path, "rb") as handle:
        blob = handle.read()
    if blob[:4] != b"RIFF" or blob[8:12] != b"WAVE":
        raise SystemExit("不是 RIFF/WAVE 文件：%s" % path)

    chunks: dict[str, bytes] = {}
    offset = 12
    while offset + 8 <= len(blob):
        chunk_id = blob[offset:offset + 4].decode("latin1")
        length = struct.unpack("<I", blob[offset + 4:offset + 8])[0]
        chunks[chunk_id] = blob[offset + 8:offset + 8 + length]
        offset += 8 + length + (length & 1)

    if "fmt " not in chunks or "data" not in chunks:
        raise SystemExit("缺少 fmt / data chunk：%s" % path)
    fmt = chunks["fmt "]
    _tag, channels, sample_rate, _byte_rate, _align, bits = struct.unpack("<HHIIHH", fmt[:16])
    if channels != 1:
        raise SystemExit("采样不是单声道：%s" % path)

    raw = chunks["data"]
    if bits == 8:
        # wav2agb：s = clamp(floor(ds * 128), -128, 127)，u8 的 ds = (u8 - 128) / 128
        samples = np.frombuffer(raw, dtype=np.uint8).astype(np.int16) - 128
    elif bits == 16:
        samples = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 256.0
        samples = np.clip(np.floor(samples), -128, 127).astype(np.int16)
    else:
        raise SystemExit("不支持的位深 %d：%s" % (bits, path))
    num_samples = len(samples)

    midi_key = 60
    tuning = 0.0
    loop_start = 0
    loop_end = None
    loop_enabled = False
    if "smpl" in chunks:
        smpl = chunks["smpl"]
        midi_key = min(struct.unpack("<I", smpl[12:16])[0], 127)
        tuning = struct.unpack("<I", smpl[16:20])[0] / (4294967296.0 * 100.0)
        if struct.unpack("<I", smpl[28:32])[0] >= 1:
            loop_start = struct.unpack("<I", smpl[36 + 8:36 + 12])[0]
            loop_end = struct.unpack("<I", smpl[36 + 12:36 + 16])[0] + 1
            loop_enabled = True

    agb_pitch = struct.unpack("<I", chunks["agbp"][:4])[0] if "agbp" in chunks else 0
    agb_loop_end = struct.unpack("<I", chunks["agbl"][:4])[0] if "agbl" in chunks else 0

    if agb_pitch:
        pitch = agb_pitch
    elif midi_key == 60 and tuning == 0.0:
        pitch = sample_rate * 1024
    else:
        pitch = int(sample_rate * (2.0 ** ((60.0 - midi_key) / 12.0 + tuning / 1200.0)) * 1024.0)

    if agb_loop_end:
        size = agb_loop_end
    elif loop_end is not None:
        size = min(loop_end, num_samples)
    else:
        size = num_samples
    size = max(1, min(size, num_samples))

    return Wave(
        data=samples.astype(np.float64),
        rate=pitch,
        loop=loop_enabled,
        loop_start=loop_start if loop_enabled else 0,
        size=size,
        compressed=False,
    )


def parse_keysplits(path: str) -> dict[str, dict[int, int]]:
    tables: dict[str, dict[int, int]] = {}
    current: dict[int, int] | None = None
    start = 0
    for raw in open(path, "r", encoding="utf-8", errors="replace"):
        line = raw.split("@")[0].strip()
        if not line:
            continue
        macro, _, rest = line.partition(" ")
        args = [a.strip() for a in rest.split(",")] if rest.strip() else []
        if macro == "keysplit":
            current = {}
            tables[args[0]] = current
            start = int(args[1], 0) if len(args) > 1 else 0
        elif macro == "split" and current is not None:
            index, ending = int(args[0], 0), int(args[1], 0)
            for note in range(start, min(ending + 1, 128)):
                current.setdefault(note, index)
            start = ending + 1
    return tables


def parse_midi_cfg(path: str) -> dict[str, dict]:
    options: dict[str, dict] = {}
    for raw in open(path, "r", encoding="utf-8", errors="replace"):
        line = raw.strip()
        if not line or ":" not in line:
            continue
        name, rest = line.split(":", 1)
        entry = {"voicegroup": None, "volume": 127, "reverb": -1, "priority": 0, "exact_gate": False}
        for token in rest.split():
            flag, value = token[:2], token[2:]
            if flag in ("-G", "-g"):
                entry["voicegroup"] = value.lstrip("_")
            elif flag in ("-V", "-v"):
                entry["volume"] = int(value, 10)
            elif flag in ("-R", "-r"):
                entry["reverb"] = int(value, 10)
            elif flag in ("-P", "-p"):
                entry["priority"] = int(value, 10)
            elif flag in ("-E", "-e"):
                entry["exact_gate"] = True
        options[name.strip().replace(".mid", "")] = entry
    return options


# ───────────────────────── MIDI ─────────────────────────

@dataclass
class Note:
    tick: int
    key: int
    velocity: int
    length: int


@dataclass
class Track:
    events: list = field(default_factory=list)   # (tick, kind, payload)
    notes: list = field(default_factory=list)


def read_midi(path: str) -> tuple[int, list[Track]]:
    data = open(path, "rb").read()
    if data[:4] != b"MThd":
        raise SystemExit("%s 不是 MIDI" % path)
    _fmt, _track_count, division = struct.unpack(">HHH", data[8:14])
    pos = 14
    chunks = []
    while pos + 8 <= len(data) and data[pos:pos + 4] == b"MTrk":
        size = struct.unpack(">I", data[pos + 4:pos + 8])[0]
        chunks.append(data[pos + 8:pos + 8 + size])
        pos += 8 + size

    tracks: list[Track] = []
    for chunk in chunks:
        track = Track()
        index = 0
        tick = 0
        running = None
        pending: dict[int, tuple[int, int]] = {}
        while index < len(chunk):
            delta, index = _varlen(chunk, index)
            tick += delta
            status = chunk[index]
            if status == 0xFF:
                meta = chunk[index + 1]
                length, index = _varlen(chunk, index + 2)
                body = chunk[index:index + length]
                index += length
                if meta == 0x51 and length == 3:
                    tempo = (body[0] << 16) | (body[1] << 8) | body[2]
                    track.events.append((tick, "tempo", tempo))
                continue
            if status in (0xF0, 0xF7):
                length, index = _varlen(chunk, index + 1)
                index += length
                continue
            if status & 0x80:
                running = status
                index += 1
            kind = running & 0xF0
            if kind in (0xC0, 0xD0):
                payload = chunk[index]
                index += 1
                if kind == 0xC0:
                    track.events.append((tick, "program", payload))
                continue
            first, second = chunk[index], chunk[index + 1]
            index += 2
            if kind == 0x90 and second > 0:
                pending[first] = (tick, second)
            elif kind == 0x80 or (kind == 0x90 and second == 0):
                start = pending.pop(first, None)
                if start is not None:
                    track.notes.append(Note(start[0], first, start[1], max(1, tick - start[0])))
            elif kind == 0xB0:
                track.events.append((tick, "cc", (first, second)))
            elif kind == 0xE0:
                # mid2agb 只取高字节：bend = msb - 64
                track.events.append((tick, "bend", second - 64))
        for key, (start_tick, velocity) in pending.items():
            track.notes.append(Note(start_tick, key, velocity, 1))
        track.events.sort(key=lambda item: item[0])
        track.notes.sort(key=lambda item: item.tick)
        tracks.append(track)
    return division, tracks


def _varlen(data: bytes, index: int) -> tuple[int, int]:
    value = 0
    while True:
        byte = data[index]
        index += 1
        value = (value << 7) | (byte & 0x7F)
        if not byte & 0x80:
            return value, index


# ───────────────────────── 合成状态 ─────────────────────────

@dataclass
class CgbChannel:
    number: int = 0
    flags: int = 0
    type: int = 0
    right: int = 0
    left: int = 0
    attack: int = 0
    decay: int = 0
    sustain: int = 0
    release: int = 0
    key: int = 0
    envelope_volume: int = 0
    envelope_goal: int = 0
    envelope_counter: int = 0
    pseudo_echo_volume: int = 0
    pseudo_echo_length: int = 0
    sustain_goal: int = 0
    modify: int = 0
    length: int = 0
    sweep: int = 0
    frequency: int = 0
    wave_pointer: int = 0
    gate: int = 0
    track: object = None
    # 硬件侧
    duty: int = 2
    freq_reg: int = 0
    hw_volume: int = 0
    env_period: int = 0
    env_dir: int = 0
    env_clock: float = 0.0
    phase: float = 0.0
    sweep_clock: float = 0.0
    noise_lfsr: int = 0x7FFF
    noise_clock: float = 0.0
    nr43: int = 0
    on: bool = False


@dataclass
class PcmChannel:
    flags: int = 0
    type: int = 0
    right: int = 0
    left: int = 0
    attack: int = 0
    decay: int = 0
    sustain: int = 0
    release: int = 0
    envelope_volume: int = 0
    pseudo_echo_volume: int = 0
    pseudo_echo_length: int = 0
    gate: int = 0
    frequency: int = 0
    wav: object = None
    pos: float = 0.0
    count: int = 0
    track: object = None
    left_gain: float = 0.0
    right_gain: float = 0.0


@dataclass
class Wave:
    """m4a 的 struct WaveData。

    rate 不是采样率，而是 wav2agb 写进头的 pitch 值（`agbp` chunk，
    或 sampleRate * 2^((60 - midiKey)/12 + tuning/1200) * 1024），
    MidiKeyToFreq() 用它算出实际播放步进。
    """

    data: np.ndarray            # s8 采样
    rate: int                   # WaveData.freq（pitch 值）
    loop: bool = False          # WaveData.flags bit 30
    loop_start: int = 0         # WaveData.loopStart
    size: int = 0               # WaveData.size（agbl chunk，或 loopEnd / 采样数）
    compressed: bool = False    # WaveData.type != 0（DPCM）


class TrackState:
    """struct MusicPlayerTrack 里影响音量与音高的字段。"""

    def __init__(self, volume: int) -> None:
        self.program = 0
        self.vol = volume
        self.vol_x = 64
        self.pan = 0
        self.bend = 0
        self.bend_range = 2
        self.tune = 0
        self.key_shift = 0
        self.pit_x = 0
        self.mod = 0
        self.mod_t = 0
        self.lfo_speed = 0x16
        self.lfo_delay = 0
        self.lfo_delay_c = 0
        self.lfo_speed_c = 0
        self.mod_m = 0
        self.pseudo_echo_volume = 0
        self.pseudo_echo_length = 0
        self.flags = 0
        self.vol_mr = 0
        self.vol_ml = 0
        self.key_m = 0
        self.pit_m = 0

    # ── mid2agb 的控制器映射 ──
    def apply(self, kind: str, payload) -> None:
        if kind == "program":
            self.program = payload & 0x7F
        elif kind == "tempo":
            pass
        elif kind == "bend":
            self.bend = max(-64, min(63, payload))
            self.flags |= MPT_FLG_PITCHG
        elif kind == "cc":
            controller, value = payload
            if controller == 0x01:      # MOD
                self.mod = value
            elif controller == 0x07:    # VOL = cc7 * mvl / mxv
                self.vol = value * self.master_volume // 127
                self.flags |= MPT_FLG_VOLCHG
            elif controller == 0x0A:    # PAN
                self.pan = value - 64
                self.flags |= MPT_FLG_VOLCHG
            elif controller == 0x14:    # BENDR
                self.bend_range = value
                self.flags |= MPT_FLG_PITCHG
            elif controller == 0x15:    # LFOS
                self.lfo_speed = value
            elif controller == 0x16:    # MODT
                self.mod_t = value
            elif controller == 0x18:    # TUNE
                self.tune = value - 64
                self.flags |= MPT_FLG_PITCHG
            elif controller == 0x1A:    # LFODL
                self.lfo_delay = value
            elif controller == 0x1D or controller == 0x1F:   # xIECV / xIECL
                if self.extended == 0x08:
                    self.pseudo_echo_volume = value
                elif self.extended == 0x09:
                    self.pseudo_echo_length = value
            elif controller == 0x1E:    # 扩展命令选择
                self.extended = value
        elif kind == "xcmd":
            pass

    extended = 0
    master_volume = 127

    def lfo_step(self) -> None:
        """MPlayMain 里的三角波 LFO。"""
        if self.lfo_speed == 0 or self.mod == 0:
            return
        if self.lfo_delay_c != 0:
            self.lfo_delay_c -= 1
            return
        self.lfo_speed_c = (self.lfo_speed_c + self.lfo_speed) & 0xFF
        value = self.lfo_speed_c
        if (value - 0x40) & 0x80 == 0:
            triangle = 0x80 - value
        else:
            triangle = s8(value)
        self.mod_m = s8((self.mod * triangle) >> 6)
        self.flags |= MPT_FLG_PITCHG if self.mod_t == 0 else MPT_FLG_VOLCHG

    def compute(self) -> None:
        """TrkVolPitSet。"""
        x = (self.vol * self.vol_x) >> 5
        if self.mod_t == 1:
            x = (x * (self.mod_m + 128)) >> 7
        y = 2 * self.pan
        if self.mod_t == 2:
            y += self.mod_m
        y = max(-128, min(127, y))
        self.vol_mr = ((y + 128) * x) >> 8
        self.vol_ml = ((127 - y) * x) >> 8

        bend = self.bend * self.bend_range
        value = (self.tune + bend) * 4 + (self.key_shift << 8) + self.pit_x
        if self.mod_t == 0:
            value += 16 * self.mod_m
        self.key_m = value >> 8
        self.pit_m = value & 0xFF
        self.flags &= ~(MPT_FLG_VOLCHG | MPT_FLG_PITCHG)


class Renderer:
    def __init__(self, source: str) -> None:
        self.source = source
        self.tables = Tables(source)
        self.cfg = parse_midi_cfg(os.path.join(source, "sound", "songs", "midi", "midi.cfg"))
        self._voicegroups: dict[str, list[Tone]] = {}
        self._samples: dict[str, Wave] = {}
        self._keysplits: dict[str, dict[int, int]] | None = None
        self._sample_files: dict[str, str] | None = None
        self.c15 = 0

    def keysplit(self, name: str) -> dict[int, int]:
        if self._keysplits is None:
            self._keysplits = parse_keysplits(os.path.join(self.source, "sound", "keysplit_tables.inc"))
        return self._keysplits.get(name, {})

    def resolve(self, tone: Tone, key: int) -> Tone:
        """键分割 / 鼓组音色：按音符查表换成实际音色。"""
        if not (tone.type & (TONEDATA_TYPE_SPL | TONEDATA_TYPE_RHY)):
            return tone
        group = self.voicegroup(tone.split_group)
        if tone.type & TONEDATA_TYPE_SPL:
            index = self.keysplit(tone.split_table).get(key, 0)
        else:
            index = key
        return self.resolve(group[index & 0x7F], key)

    # ── 资源 ──
    def voicegroup(self, name: str) -> list[Tone]:
        if name not in self._voicegroups:
            path = os.path.join(self.source, "sound", "voicegroups", name + ".inc")
            self._voicegroups[name] = parse_voicegroup(path)
        return self._voicegroups[name]

    def sample(self, name: str) -> Wave:
        if name not in self._samples:
            if self._sample_files is None:
                self._sample_files = parse_direct_sound_data(
                    os.path.join(self.source, "sound", "direct_sound_data.inc"))
            filename = self._sample_files.get(name, name + ".wav")
            path = os.path.join(self.source, "sound", "direct_sound_samples", filename)
            self._samples[name] = load_wave_data(path)
        return self._samples[name]

    # ── 音高 ──
    def midi_key_to_cgb_freq(self, channel: int, key: int, fine: int) -> int:
        if channel == 4:
            if key <= 20:
                key = 0
            else:
                key = min(key - 21, 59)
            return self.tables.noise[key]
        if key <= 35:
            fine = 0
            key = 0
        else:
            key -= 36
            if key > 130:
                key = 130
                fine = 255
        first = self.tables.cgb_scale[key]
        first = self.tables.cgb_freq[first & 0xF] >> (first >> 4)
        second = self.tables.cgb_scale[key + 1]
        second = self.tables.cgb_freq[second & 0xF] >> (second >> 4)
        return first + ((fine * (second - first)) >> 8) + 2048

    def midi_key_to_freq(self, wav: Wave, key: int, fine: int) -> int:
        fine_shifted = (fine & 0xFF) << 24
        if key > 178:
            key = 178
            fine_shifted = 255 << 24
        first = self.tables.scale[key]
        first = self.tables.freq[first & 0xF] >> (first >> 4)
        second = self.tables.scale[key + 1]
        second = self.tables.freq[second & 0xF] >> (second >> 4)
        value = first + umul3232_h32(second - first, fine_shifted)
        return umul3232_h32(wav.rate, value)

    # ── 主流程 ──
    def render(self, name: str) -> np.ndarray:
        options = self.cfg.get(name)
        if options is None:
            raise SystemExit("midi.cfg 里没有 %s" % name)
        voicegroup = self.voicegroup(options["voicegroup"] or "dummy")
        division, tracks = read_midi(os.path.join(self.source, "sound", "songs", "midi", name + ".mid"))

        # MIDI tick → m4a tick（mid2agb：24 * clocksPerBeat / division）
        scale = 24.0 / division
        states = []
        for _ in tracks:
            state = TrackState(options["volume"])
            state.master_volume = options["volume"]
            states.append(state)

        last_tick = 0
        for track in tracks:
            for tick, _kind, _payload in track.events:
                last_tick = max(last_tick, tick)
            for note in track.notes:
                last_tick = max(last_tick, note.tick + note.length)
        last_tick = int(round(last_tick * scale))

        tempo_i = 150                    # MPlayStart 的初始 tempoI（150 BPM）
        tempo_c = 0
        iteration = 0
        cgb = [CgbChannel(number=index + 1) for index in range(4)]
        pcm: list[PcmChannel] = []
        note_cursors = [0] * len(tracks)
        event_cursors = [0] * len(tracks)
        note_ticks = [[int(round(note.tick * scale)) for note in track.notes] for track in tracks]
        note_lengths = [[max(1, int(round(note.length * scale))) for note in track.notes] for track in tracks]

        samples_per_frame = SAMPLE_RATE / FRAME_RATE
        # 预留尾巴：门限 + 释放 + 伪回声
        total_frames = int((last_tick * 150.0 / max(1, tempo_i)) * 1.0) + 240
        total_samples = int(total_frames * samples_per_frame)
        left = np.zeros(total_samples, dtype=np.float64)
        right = np.zeros(total_samples, dtype=np.float64)

        for frame in range(total_frames):
            # ── MPlayMain：节拍累加，满 150 走一次主循环 ──
            tempo_c += tempo_i
            while tempo_c >= 150:
                tempo_c -= 150
                iteration += 1
                # MPlayMain 先递减各声道的门限，再处理本轨命令
                for channel in cgb:
                    if (channel.flags & SF_ON) and channel.gate > 0:
                        channel.gate -= 1
                        if channel.gate == 0:
                            channel.flags |= SF_STOP
                for channel in pcm:
                    if (channel.flags & SF_ON) and channel.gate > 0:
                        channel.gate -= 1
                        if channel.gate == 0:
                            channel.flags |= SF_STOP
                for index, track in enumerate(tracks):
                    state = states[index]
                    while event_cursors[index] < len(track.events) and \
                            int(round(track.events[event_cursors[index]][0] * scale)) < iteration:
                        _tick, kind, payload = track.events[event_cursors[index]]
                        event_cursors[index] += 1
                        if kind == "tempo":
                            bpm = int(round(60000000.0 / payload))
                            tempo_i = bpm          # ply_tempo：tempoI = (BPM/2)*2
                            continue
                        state.apply(kind, payload)
                    while note_cursors[index] < len(track.notes) and note_ticks[index][note_cursors[index]] < iteration:
                        cursor = note_cursors[index]
                        note = track.notes[cursor]
                        note_cursors[index] += 1
                        self._note_on(state, voicegroup, note, int(round(note.length * scale)),
                                      cgb, pcm)
                    state.lfo_step()

            # ── 每帧：音量 / 音高变化写回声道 ──
            for index, state in enumerate(states):
                if not (state.flags & (MPT_FLG_VOLCHG | MPT_FLG_PITCHG)):
                    continue
                state.compute()
                self._apply_track(state, cgb, pcm)

            # ── CgbSound / SoundMainRAM ──
            if self.c15:
                self.c15 -= 1
            else:
                self.c15 = 14
            prev_c15 = self.c15
            for channel in cgb:
                if channel.flags & SF_ON:
                    self._cgb_frame(channel, prev_c15)
            for channel in pcm:
                if channel.flags & SF_ON:
                    self._pcm_frame(channel)

            # ── 采样 ──
            start = int(frame * samples_per_frame)
            end = min(total_samples, int((frame + 1) * samples_per_frame))
            if end <= start:
                continue
            span = end - start
            for channel in cgb:
                if not channel.on:
                    continue
                mono = self._cgb_samples(channel, span)
                left[start:end] += mono * (channel.left / 255.0) * PSG_GAIN
                right[start:end] += mono * (channel.right / 255.0) * PSG_GAIN
            for channel in pcm:
                if not (channel.flags & SF_ON):
                    continue
                mono = self._pcm_samples(channel, span)
                left[start:end] += mono * channel.left_gain
                right[start:end] += mono * channel.right_gain

            if iteration > last_tick + 200 and not any(c.flags & SF_ON for c in cgb) \
                    and not any(c.flags & SF_ON for c in pcm):
                break

        samples = np.stack([left, right], axis=1)
        # 裁掉尾部静音：缓冲区按最坏情况分配，实际长度以最后一个非零采样为准
        audible = np.nonzero(np.abs(samples).sum(axis=1) > 1e-5)[0]
        if len(audible):
            samples = samples[:min(len(samples), audible[-1] + int(SAMPLE_RATE * 0.03))]
        return samples

    # ── 音符起音（ply_note） ──
    def _note_on(self, state: TrackState, voicegroup: list[Tone], note: Note, length: int,
                 cgb: list[CgbChannel], pcm: list[PcmChannel]) -> None:
        tone = voicegroup[state.program]
        tone = self.resolve(tone, note.key)
        if tone.type & (TONEDATA_TYPE_SPL | TONEDATA_TYPE_RHY):
            raise SystemExit("暂不支持键分割 / 鼓组音色")
        state.compute()
        key = max(0, note.key + state.key_m)
        velocity = self.tables.velocity[min(127, max(0, note.velocity))]
        right = min(0xFF, (state.vol_mr * (0x80 * velocity)) >> 14)
        left = min(0xFF, (state.vol_ml * (0x7F * velocity)) >> 14)

        if tone.type & TONEDATA_TYPE_CGB:
            number = tone.cgb_channel
            channel = cgb[number - 1]
            channel.flags = SF_START
            channel.type = tone.type
            channel.right, channel.left = right, left
            channel.attack, channel.decay = tone.attack, tone.decay
            channel.sustain, channel.release = tone.sustain, tone.release
            channel.key = key
            channel.length = tone.length
            channel.wave_pointer = tone.wav
            channel.sweep = 8 if (tone.pan_sweep & 0x80) else tone.pan_sweep
            channel.frequency = self.midi_key_to_cgb_freq(number, key, state.pit_m)
            channel.pseudo_echo_volume = state.pseudo_echo_volume
            channel.pseudo_echo_length = state.pseudo_echo_length
            channel.gate = length
            channel.track = state
            channel.on = True
            state.lfo_delay_c = state.lfo_delay
        else:
            wav = self.sample(tone.sample)
            if tone.type & 0x20:
                raise SystemExit("暂不支持压缩采样音色：%s" % tone.sample)
            channel = next((c for c in pcm if not (c.flags & SF_ON)), None)
            if channel is None:
                channel = PcmChannel()
                pcm.append(channel)
            channel.flags = SF_START
            channel.type = tone.type
            channel.right, channel.left = right, left
            channel.attack, channel.decay = tone.attack, tone.decay
            channel.sustain, channel.release = tone.sustain, tone.release
            channel.wav = wav
            channel.frequency = self.midi_key_to_freq(wav, key, state.pit_m)
            channel.pos = 0.0
            channel.count = len(wav.data)
            channel.pseudo_echo_volume = state.pseudo_echo_volume
            channel.pseudo_echo_length = state.pseudo_echo_length
            channel.gate = length
            channel.track = state
            state.lfo_delay_c = state.lfo_delay

    def _apply_track(self, state: TrackState, cgb: list[CgbChannel], pcm: list[PcmChannel]) -> None:
        """MPlayMain 的第二段循环：把音高 / 音量变化写回声道。"""
        for channel in cgb:
            if channel.track is not state or not (channel.flags & SF_ON):
                continue
            if state.flags & MPT_FLG_VOLCHG:
                velocity = self.tables.velocity[127]
                channel.right = min(0xFF, (state.vol_mr * (0x80 * velocity)) >> 14)
                channel.left = min(0xFF, (state.vol_ml * (0x7F * velocity)) >> 14)
                channel.modify |= MO_VOL
            if state.flags & MPT_FLG_PITCHG:
                channel.frequency = self.midi_key_to_cgb_freq(channel.number, max(0, channel.key + state.key_m),
                                                              state.pit_m)
                channel.modify |= MO_PIT
        for channel in pcm:
            if channel.track is not state or not (channel.flags & SF_ON):
                continue
            if state.flags & MPT_FLG_VOLCHG:
                velocity = self.tables.velocity[127]
                channel.right = min(0xFF, (state.vol_mr * (0x80 * velocity)) >> 14)
                channel.left = min(0xFF, (state.vol_ml * (0x7F * velocity)) >> 14)
            if state.flags & MPT_FLG_PITCHG:
                channel.frequency = self.midi_key_to_freq(channel.wav, max(0, channel.key + state.key_m),
                                                          state.pit_m)

    # ── PSG 每帧（src/m4a.c 的 CgbSound） ──
    def _cgb_frame(self, channel: CgbChannel, prev_c15: int) -> None:
        step_time_dir = 0
        if channel.flags & SF_START:
            mode = "start"
        elif channel.flags & SF_IEC:
            mode = "iec"
        elif (channel.flags & SF_STOP) and (channel.flags & SF_ENV):
            mode = "release"
        else:
            mode = "repeat"

        while True:
            if mode == "start":
                if not (channel.flags & SF_STOP):
                    channel.flags = SF_ENV_ATTACK
                    channel.modify = MO_PIT | MO_VOL
                    self._cgb_mod_vol(channel)
                    if channel.number in (1, 2):
                        channel.duty = channel.wave_pointer
                    elif channel.number == 4:
                        channel.nr43 = (channel.wave_pointer << 3) & 0xFF
                    step_time_dir = channel.attack + ENV_DIR_INC
                    channel.envelope_counter = channel.attack
                    if channel.attack:
                        channel.envelope_volume = 0
                        mode = "step_complete"
                    else:
                        mode = "decay_start"
                else:
                    mode = "osc_off"
            elif mode == "iec":
                channel.pseudo_echo_length = (channel.pseudo_echo_length - 1) & 0xFF
                mode = "osc_off" if s8(channel.pseudo_echo_length) <= 0 else "apply"
            elif mode == "release":
                channel.flags &= ~SF_ENV
                channel.envelope_counter = channel.release
                if channel.release:
                    channel.modify |= MO_VOL
                    step_time_dir = channel.release | ENV_DIR_DEC
                    mode = "step_complete"
                else:
                    mode = "pseudoecho_start"
            elif mode == "repeat":
                if channel.envelope_counter == 0:
                    self._cgb_mod_vol(channel)
                    state = channel.flags & SF_ENV
                    if state == SF_ENV_RELEASE:
                        channel.envelope_volume = (channel.envelope_volume - 1) & 0xFF
                        if s8(channel.envelope_volume) <= 0:
                            mode = "pseudoecho_start"
                        else:
                            channel.envelope_counter = channel.release
                            mode = "step_complete"
                    elif state == SF_ENV_SUSTAIN:
                        channel.envelope_volume = channel.sustain_goal
                        channel.envelope_counter = 7
                        mode = "step_complete"
                    elif state == SF_ENV_DECAY:
                        channel.envelope_volume = (channel.envelope_volume - 1) & 0xFF
                        if s8(channel.envelope_volume) <= s8(channel.sustain_goal):
                            mode = "sustain_start"
                        else:
                            channel.envelope_counter = channel.decay
                            mode = "step_complete"
                    else:
                        channel.envelope_volume = (channel.envelope_volume + 1) & 0xFF
                        if channel.envelope_volume >= channel.envelope_goal:
                            mode = "decay_start"
                        else:
                            channel.envelope_counter = channel.attack
                            mode = "step_complete"
                else:
                    mode = "step_complete"
            elif mode == "decay_start":
                channel.flags -= 1
                channel.envelope_counter = channel.decay
                if channel.decay:
                    channel.modify |= MO_VOL
                    channel.envelope_volume = channel.envelope_goal
                    step_time_dir = channel.decay | ENV_DIR_DEC
                    mode = "step_complete"
                else:
                    mode = "sustain_start"
            elif mode == "sustain_start":
                if channel.sustain == 0:
                    channel.flags &= ~SF_ENV
                    mode = "pseudoecho_start"
                else:
                    channel.flags -= 1
                    channel.modify |= MO_VOL
                    step_time_dir = ENV_DIR_INC
                    channel.envelope_volume = channel.sustain_goal
                    channel.envelope_counter = 7
                    mode = "step_complete"
            elif mode == "pseudoecho_start":
                channel.envelope_volume = ((channel.envelope_goal * channel.pseudo_echo_volume) + 0xFF) >> 8
                if channel.envelope_volume:
                    channel.flags |= SF_IEC
                    channel.modify |= MO_VOL
                    step_time_dir = ENV_DIR_INC
                    mode = "apply"
                else:
                    mode = "osc_off"
            elif mode == "step_complete":
                channel.envelope_counter = (channel.envelope_counter - 1) & 0xFF
                if prev_c15 == 0:
                    prev_c15 = -1
                    mode = "repeat"
                else:
                    mode = "apply"
            elif mode == "apply":
                if channel.modify & MO_PIT:
                    if channel.number == 4:
                        channel.nr43 = (channel.nr43 & 0x08) | (channel.frequency & 0xFF)
                    else:
                        channel.freq_reg = channel.frequency & 0x7FF
                if channel.modify & MO_VOL:
                    channel.hw_volume = max(0, min(15, channel.envelope_volume))
                    channel.env_period = step_time_dir & 0x7
                    channel.env_dir = 1 if (step_time_dir & ENV_DIR_INC) else -1
                    channel.env_clock = 0.0
                    channel.phase = 0.0
                    channel.noise_lfsr = 0x7FFF
                    channel.sweep_clock = 0.0
                channel.modify = 0
                return
            elif mode == "osc_off":
                channel.flags = 0
                channel.on = False
                return

    def _cgb_mod_vol(self, channel: CgbChannel) -> None:
        goal = (channel.left + channel.right) // 16
        channel.envelope_goal = min(15, goal)      # 居中声道在硬件上会溢出，这里按上限截断
        channel.sustain_goal = (channel.envelope_goal * channel.sustain + 15) >> 4

    # ── PSG 采样 ──
    def _cgb_samples(self, channel: CgbChannel, count: int) -> np.ndarray:
        out = np.zeros(count, dtype=np.float64)
        step = 1.0 / SAMPLE_RATE
        if channel.number in (1, 2):
            for index in range(count):
                self._hardware_envelope(channel, step)
                if channel.number == 1:
                    self._hardware_sweep(channel, step)
                freq = 131072.0 / max(1.0, 2048.0 - channel.freq_reg)
                channel.phase += freq * step
                if channel.phase >= 1.0:
                    channel.phase -= 1.0
                duty = (0.125, 0.25, 0.5, 0.75)[channel.duty & 3]
                out[index] = (1.0 if channel.phase < duty else -1.0) * (channel.hw_volume / 15.0)
        elif channel.number == 4:
            for index in range(count):
                self._hardware_envelope(channel, step)
                ratio = channel.nr43 & 0x7
                shift = (channel.nr43 >> 4) & 0x7
                divisor = 0.5 if ratio == 0 else float(ratio)
                freq = 524288.0 / divisor / (2 ** (shift + 1))
                channel.noise_clock += freq * step
                while channel.noise_clock >= 1.0:
                    channel.noise_clock -= 1.0
                    bit = (channel.noise_lfsr ^ (channel.noise_lfsr >> 1)) & 1
                    channel.noise_lfsr = (channel.noise_lfsr >> 1) | (bit << 14)
                    if channel.nr43 & 0x08:
                        channel.noise_lfsr = (channel.noise_lfsr & ~(1 << 6)) | (bit << 6)
                out[index] = (1.0 if channel.noise_lfsr & 1 else -1.0) * (channel.hw_volume / 15.0)
        else:
            raise SystemExit("暂不支持可编程波形声道")
        return out

    @staticmethod
    def _hardware_envelope(channel: CgbChannel, step: float) -> None:
        if channel.env_period == 0:
            return
        channel.env_clock += step
        period = channel.env_period / 64.0
        while channel.env_clock >= period:
            channel.env_clock -= period
            channel.hw_volume = max(0, min(15, channel.hw_volume + channel.env_dir))

    @staticmethod
    def _hardware_sweep(channel: CgbChannel, step: float) -> None:
        sweep_time = (channel.sweep >> 4) & 0x7
        shift = channel.sweep & 0x7
        if sweep_time == 0 or shift == 0:
            return
        channel.sweep_clock += step
        period = sweep_time / 128.0
        while channel.sweep_clock >= period:
            channel.sweep_clock -= period
            delta = channel.freq_reg >> shift
            channel.freq_reg = channel.freq_reg - delta if (channel.sweep & 0x08) else channel.freq_reg + delta
            if channel.freq_reg > 2047 or channel.freq_reg < 0:
                channel.hw_volume = 0
                channel.freq_reg = max(0, min(2047, channel.freq_reg))

    # ── DirectSound 每帧（src/m4a_1.s 的 SoundMainRAM） ──
    def _pcm_frame(self, channel: PcmChannel) -> None:
        if channel.flags & SF_START:
            if channel.flags & SF_STOP:
                channel.flags = 0
                return
            channel.flags = SF_ENV_ATTACK
            if channel.wav.loop:
                channel.flags |= SF_LOOP
            channel.pos = 0.0
            channel.count = channel.wav.size
            channel.envelope_volume = 0
        elif channel.flags & SF_IEC:
            channel.pseudo_echo_length = (channel.pseudo_echo_length - 1) & 0xFF
            if s8(channel.pseudo_echo_length) <= 0:
                channel.flags = 0
                return
        elif channel.flags & SF_STOP:
            channel.envelope_volume = (channel.envelope_volume * channel.release) >> 8
            if channel.envelope_volume <= channel.pseudo_echo_volume:
                if channel.pseudo_echo_volume == 0:
                    channel.flags = 0
                    return
                channel.flags |= SF_IEC
                channel.envelope_volume = channel.pseudo_echo_volume
        else:
            state = channel.flags & SF_ENV
            if state == SF_ENV_DECAY:
                channel.envelope_volume = (channel.envelope_volume * channel.decay) >> 8
                if channel.envelope_volume <= channel.sustain:
                    channel.envelope_volume = channel.sustain
                    if channel.envelope_volume == 0:
                        channel.flags = 0
                        return
                    channel.flags -= 1
            elif state == SF_ENV_ATTACK:
                channel.envelope_volume += channel.attack
                if channel.envelope_volume >= 0xFF:
                    channel.envelope_volume = 0xFF
                    channel.flags -= 1
        scale = ((channel.release + 1) * channel.envelope_volume) >> 4
        # m4a 把结果存进 u8 的 envelopeVolumeLeft / Right
        channel.left_gain = (((channel.left * scale) >> 8) & 0xFF) / 256.0
        channel.right_gain = (((channel.right * scale) >> 8) & 0xFF) / 256.0

    def _pcm_samples(self, channel: PcmChannel, count: int) -> np.ndarray:
        """SoundMainRAM 的重采样循环（src/m4a_1.s `_081DD19C`）。

        m4a 每个 pcmFreq 采样把 `divFreq * frequency` 累加到 23 位定点的 fw 上，
        `fw >> 23` 是前进的源采样数；TONEDATA_TYPE_FIX 走固定步进 0x800000
        （每输出采样正好 1 个源采样），TONEDATA_TYPE_REV 从末尾倒放。
        循环采样只播 [loopStart, size) 这一段。
        """
        wav = channel.wav
        data = wav.data
        end = max(2, min(wav.size, len(data)))
        start = wav.loop_start if (channel.flags & SF_LOOP) else 0
        start = max(0, min(start, end - 2))
        out = np.zeros(count, dtype=np.float64)

        if channel.type & 0x08:
            per_output = 1.0
        else:
            per_output = (PCM_DIV_FREQ * max(0, channel.frequency)) / float(1 << PCM_STEP_SHIFT)
        step = per_output * PCM_FREQ / SAMPLE_RATE

        reverse = bool(channel.type & 0x10)
        span = end - 1 - start
        for index in range(count):
            position = channel.pos
            if reverse:
                position = span - position
            position += start
            base = int(math.floor(position))
            frac = position - base
            if base >= end - 1:
                value = data[end - 1]
            elif base < 0:
                value = data[start]
            else:
                value = data[base] * (1.0 - frac) + data[base + 1] * frac
            out[index] = value / 128.0
            channel.pos += step
            if channel.pos >= span:
                if channel.flags & SF_LOOP:
                    channel.pos -= span
                else:
                    channel.flags = 0
                    out[index + 1:] = 0.0
                    break
        return out


def write_wav(path: str, samples: np.ndarray, peak: float = 0.89) -> None:
    """写成 44.1 kHz / 16 bit / 立体声 WAV。

    GBA 的 PSG 输出是单极性的 0..15，靠硬件的输出耦合电容隔直；离线成 WAV 后
    必须自己去掉直流分量，并在首尾加极短淡入淡出，否则播放时会有明显爆音。
    """
    if samples.size:
        samples = samples - samples.mean(axis=0, keepdims=True)
        fade = min(len(samples) // 4, int(SAMPLE_RATE * 0.002))
        if fade > 1:
            ramp = np.linspace(0.0, 1.0, fade).reshape(-1, 1)
            samples = samples.copy()
            samples[:fade] *= ramp
            samples[-fade:] *= ramp[::-1]
    peak_value = float(np.max(np.abs(samples))) if samples.size else 0.0
    if peak_value > 0.0:
        samples = samples * (peak / peak_value)
    pcm = (np.clip(samples, -1.0, 1.0) * 32767.0).astype("<i2")
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with wave.open(path, "wb") as handle:
        handle.setnchannels(2)
        handle.setsampwidth(2)
        handle.setframerate(SAMPLE_RATE)
        handle.writeframes(pcm.tobytes())


def main() -> int:
    parser = argparse.ArgumentParser(description="渲染 pokeemerald 音效")
    parser.add_argument("--source", required=True, help="含 sound/、src/m4a_tables.c、tools/mid2agb/tables.cpp 的目录")
    parser.add_argument("--out", required=True, help="输出 WAV 目录")
    parser.add_argument("names", nargs="+", help="音效名，例如 se_select")
    args = parser.parse_args()

    renderer = Renderer(args.source)
    for name in args.names:
        samples = renderer.render(name)
        target = os.path.join(args.out, name + ".wav")
        write_wav(target, samples)
        print("%-22s %6.3f s  ->  %s" % (name, len(samples) / SAMPLE_RATE, target))
    return 0


if __name__ == "__main__":
    sys.exit(main())
