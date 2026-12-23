# -*- coding: utf-8 -*-
"""Real window UI automation and screenshots for the exported Windows playtest.
Usage: python exported_item_ability_automation.py <session>
Sessions: probe, session1, session2.
Requires Pillow only (uses Win32 user32 via ctypes).
"""
import ctypes
import os
import subprocess
import sys
import time
from ctypes import wintypes
from PIL import Image, ImageChops, ImageGrab

try:
    ctypes.windll.shcore.SetProcessDpiAwareness(2)
except Exception:
    try:
        ctypes.windll.user32.SetProcessDPIAware()
    except Exception:
        pass

USER32 = ctypes.windll.user32
ROOT = r"D:/Develop/game/Pokemon game"
EXE = os.path.join(ROOT, "build", "HoennArenaPlaytest-HitGuard.exe")
OUT = os.path.join(ROOT, "docs", "携带物回收与夺取五种特性验收", "截图")

USER32.GetWindowThreadProcessId.argtypes = [ctypes.c_void_p, ctypes.POINTER(wintypes.DWORD)]
USER32.IsWindowVisible.argtypes = [ctypes.c_void_p]
USER32.GetWindowTextLengthW.argtypes = [ctypes.c_void_p]
USER32.GetWindowTextW.argtypes = [ctypes.c_void_p, wintypes.LPWSTR, ctypes.c_int]
USER32.EnumWindows.argtypes = [ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p), ctypes.c_void_p]
USER32.GetClientRect.argtypes = [ctypes.c_void_p, ctypes.POINTER(wintypes.RECT)]
USER32.ClientToScreen.argtypes = [ctypes.c_void_p, ctypes.POINTER(wintypes.POINT)]
USER32.SetForegroundWindow.argtypes = [ctypes.c_void_p]
USER32.ShowWindow.argtypes = [ctypes.c_void_p, ctypes.c_int]
USER32.SetCursorPos.argtypes = [ctypes.c_int, ctypes.c_int]
USER32.SetWindowPos.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_uint]
USER32.BringWindowToTop.argtypes = [ctypes.c_void_p]
USER32.VkKeyScanW.argtypes = [wintypes.WCHAR]
USER32.VkKeyScanW.restype = ctypes.c_short

VK = {
    "down": 0x28, "up": 0x26, "left": 0x25, "right": 0x27,
    "enter": 0x0D, "esc": 0x1B, "space": 0x20, "shift": 0x10,
    "u": 0x55, "i": 0x49, "o": 0x4F, "p": 0x50,
    "1": 0x31, "2": 0x32, "3": 0x33, "4": 0x34, "5": 0x35, "6": 0x36,
}


class Window:
    def __init__(self, hwnd):
        self.hwnd = hwnd
        self.origin = (0, 0)
        self.size = (896, 640)
        self.refresh()

    def refresh(self):
        rc = wintypes.RECT()
        USER32.GetClientRect(self.hwnd, ctypes.byref(rc))
        pt = wintypes.POINT(0, 0)
        USER32.ClientToScreen(self.hwnd, ctypes.byref(pt))
        self.origin = (pt.x, pt.y)
        self.size = (rc.right - rc.left, rc.bottom - rc.top)

    def screen_point(self, x, y):
        sx = self.origin[0] + x * self.size[0] / 896.0
        sy = self.origin[1] + y * self.size[1] / 640.0
        return int(round(sx)), int(round(sy))


def log(msg):
    print(msg, flush=True)


def find_window(pid):
    found = []

    def cb(hwnd, lparam):
        wpid = wintypes.DWORD()
        USER32.GetWindowThreadProcessId(hwnd, ctypes.byref(wpid))
        if wpid.value != pid or not USER32.IsWindowVisible(hwnd):
            return True
        n = USER32.GetWindowTextLengthW(hwnd)
        buf = ctypes.create_unicode_buffer(n + 1)
        USER32.GetWindowTextW(hwnd, buf, n + 1)
        rc = wintypes.RECT()
        USER32.GetClientRect(hwnd, ctypes.byref(rc))
        if buf.value and rc.right - rc.left >= 500 and rc.bottom - rc.top >= 400:
            found.append((hwnd, buf.value))
        return True

    proc = ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_void_p, ctypes.c_void_p)(cb)
    USER32.EnumWindows(proc, 0)
    return found[0] if found else (None, "")


def launch():
    proc = subprocess.Popen([EXE], cwd=ROOT)
    hwnd = None
    title = ""
    for _ in range(80):
        time.sleep(0.25)
        hwnd, title = find_window(proc.pid)
        if hwnd:
            break
    if not hwnd:
        raise RuntimeError("window not found for pid %s" % proc.pid)
    win = Window(hwnd)
    try:
        ctypes.windll.imm32.ImmAssociateContext(hwnd, None)
    except Exception:
        pass
    log("launched pid %s window %s title=%s client=%s" % (proc.pid, hwnd, title, win.size))
    USER32.ShowWindow(hwnd, 5)
    # Raise above other desktop windows so real screen capture sees the game.
    USER32.SetWindowPos(hwnd, ctypes.c_void_p(-1), 0, 0, 0, 0, 0x0043)
    USER32.BringWindowToTop(hwnd)
    USER32.SetForegroundWindow(hwnd)
    time.sleep(3.0)
    win.refresh()
    return proc, win


def shot(win, name):
    path = os.path.join(OUT, name)
    for attempt in range(8):
        win.refresh()
        x, y = win.origin
        w, h = win.size
        if w >= 64 and h >= 64:
            try:
                img = ImageGrab.grab(bbox=(x, y, x + w, y + h), all_screens=True)
                if img.width >= 64 and img.height >= 64:
                    img.save(path)
                    log("SHOT %s size=%s" % (name, win.size))
                    return True
            except Exception as exc:
                log("SHOT_RETRY %s attempt=%d err=%s" % (name, attempt, exc))
        time.sleep(0.2)
    log("SHOT_FAILED %s" % name)
    return False


def click(win, x, y, right=False):
    sx, sy = win.screen_point(x, y)
    USER32.SetCursorPos(sx, sy)
    time.sleep(0.06)
    down, up = (0x0008, 0x0010) if right else (0x0002, 0x0004)
    USER32.mouse_event(down, 0, 0, 0, 0)
    time.sleep(0.05)
    USER32.mouse_event(up, 0, 0, 0, 0)
    time.sleep(0.12)


def key(vk, count=1, delay=0.014):
    for _ in range(count):
        USER32.keybd_event(vk, 0, 0, 0)
        time.sleep(0.004)
        USER32.keybd_event(vk, 0, 0x0002, 0)
        time.sleep(delay)


def press(name, count=1, delay=0.014):
    key(VK[name] if isinstance(name, str) else name, count, delay)


_CLIPBOARD = {"root": None}


def set_clipboard(text):
    k32 = ctypes.windll.kernel32
    k32.GlobalAlloc.argtypes = [wintypes.UINT, ctypes.c_size_t]
    k32.GlobalAlloc.restype = ctypes.c_void_p
    k32.GlobalLock.argtypes = [ctypes.c_void_p]
    k32.GlobalLock.restype = ctypes.c_void_p
    k32.GlobalUnlock.argtypes = [ctypes.c_void_p]
    USER32.OpenClipboard.argtypes = [ctypes.c_void_p]
    USER32.SetClipboardData.argtypes = [wintypes.UINT, ctypes.c_void_p]
    USER32.SetClipboardData.restype = ctypes.c_void_p
    data = (text + "\0").encode("utf-16-le")
    for _ in range(20):
        if USER32.OpenClipboard(None):
            break
        time.sleep(0.05)
    else:
        raise RuntimeError("OpenClipboard failed")
    USER32.EmptyClipboard()
    hmem = k32.GlobalAlloc(0x0002, len(data))
    ptr = k32.GlobalLock(hmem)
    ctypes.memmove(ptr, data, len(data))
    k32.GlobalUnlock(hmem)
    USER32.SetClipboardData(13, hmem)
    USER32.CloseClipboard()
    time.sleep(0.15)


def paste():
    USER32.keybd_event(0x11, 0, 0, 0)
    time.sleep(0.03)
    USER32.keybd_event(0x56, 0, 0, 0)
    time.sleep(0.04)
    USER32.keybd_event(0x56, 0, 0x0002, 0)
    time.sleep(0.03)
    USER32.keybd_event(0x11, 0, 0x0002, 0)
    time.sleep(0.1)


_CLIPBOARD = {"root": None}


def set_clipboard(text):
    k32 = ctypes.windll.kernel32
    k32.GlobalAlloc.argtypes = [wintypes.UINT, ctypes.c_size_t]
    k32.GlobalAlloc.restype = ctypes.c_void_p
    k32.GlobalLock.argtypes = [ctypes.c_void_p]
    k32.GlobalLock.restype = ctypes.c_void_p
    k32.GlobalUnlock.argtypes = [ctypes.c_void_p]
    USER32.OpenClipboard.argtypes = [ctypes.c_void_p]
    USER32.SetClipboardData.argtypes = [wintypes.UINT, ctypes.c_void_p]
    USER32.SetClipboardData.restype = ctypes.c_void_p
    data = (text + "\0").encode("utf-16-le")
    for _ in range(20):
        if USER32.OpenClipboard(None):
            break
        time.sleep(0.05)
    else:
        raise RuntimeError("OpenClipboard failed")
    USER32.EmptyClipboard()
    hmem = k32.GlobalAlloc(0x0002, len(data))
    ptr = k32.GlobalLock(hmem)
    ctypes.memmove(ptr, data, len(data))
    k32.GlobalUnlock(hmem)
    USER32.SetClipboardData(13, hmem)
    USER32.CloseClipboard()
    time.sleep(0.15)


def paste():
    USER32.keybd_event(0x11, 0, 0, 0)
    time.sleep(0.03)
    USER32.keybd_event(0x56, 0, 0, 0)
    time.sleep(0.04)
    USER32.keybd_event(0x56, 0, 0x0002, 0)
    time.sleep(0.03)
    USER32.keybd_event(0x11, 0, 0x0002, 0)
    time.sleep(0.1)


def type_ascii(text):
    for ch in text:
        res = USER32.VkKeyScanW(ch)
        vk = res & 0xFF
        shift = (res >> 8) & 0xFF
        if shift & 1:
            USER32.keybd_event(0x10, 0, 0, 0)
        USER32.keybd_event(vk, 0, 0, 0)
        time.sleep(0.012)
        USER32.keybd_event(vk, 0, 0x0002, 0)
        if shift & 1:
            USER32.keybd_event(0x10, 0, 0x0002, 0)
        time.sleep(0.035)


def run_probe():
    proc, win = launch()
    shot(win, "probe_title.png")
    click(win, 448, 507)
    time.sleep(1.8)
    shot(win, "probe_selection.png")
    # Try adding one team member using Down 105 times + Enter (Tropius).
    press("down", 105, 0.010)
    time.sleep(0.3)
    press("enter")
    time.sleep(0.5)
    shot(win, "probe_after_add.png")
    proc.terminate()
    try:
        proc.wait(timeout=5)
    except Exception:
        proc.kill()
    log("probe done")




def add_team(win, targets, total=536, start_index=251):
    current = start_index
    for target in targets:
        down = (target - current) % total
        up = (current - target) % total
        if down <= up:
            press("down", down, 0.009)
        else:
            press("up", up, 0.009)
        time.sleep(0.25)
        press("enter")
        time.sleep(0.3)
        current = target
        log("added index %d" % target)


def choose_ability(win, slot, downs):
    x = 189 + 70 * slot
    click(win, x, 549, right=True)
    time.sleep(0.45)
    press("down", downs, 0.08)
    time.sleep(0.15)
    press("enter")
    time.sleep(0.45)
    log("ability slot %d chosen with %d downs" % (slot, downs))


def configure_item(win, slot, item_id, shot_prefix=None):
    x = 189 + 70 * slot
    click(win, x, 549, right=True)
    time.sleep(0.45)
    press("down", 1, 0.08)
    press("enter")
    time.sleep(0.8)
    if shot_prefix:
        shot(win, shot_prefix + "_picker.png")
    # Search box in the 800x520 panel at (48,60): absolute center about (248,131)
    click(win, 248, 131)
    time.sleep(0.25)
    set_clipboard(item_id)
    paste()
    time.sleep(0.7)
    if shot_prefix:
        shot(win, shot_prefix + "_filtered.png")
    # First filtered cell center: panel + left_panel + scroll + GRID_PAD + half cell
    click(win, 147, 249)
    time.sleep(0.35)
    # Confirm button at panel + (672,464,112,40): center (776,544)
    click(win, 776, 544)
    time.sleep(0.7)
    log("item %s configured on slot %d" % (item_id, slot))


def run_session1():
    proc, win = launch()
    shot(win, "exported_01_title.png")
    click(win, 448, 507)
    time.sleep(2.0)
    shot(win, "exported_02_selection_empty.png")
    # Order: 357 Tropius (105), 653 Fennekin (277), 273 Seedot (21), 422 Shellos (170), 255 Torchic (3), 52 Meowth (340)
    add_team(win, [101, 506, 272, 421, 254, 51])
    shot(win, "exported_03_team.png")
    choose_ability(win, 0, 3)  # Harvest (hidden, second ability on Exeggcute)
    choose_ability(win, 1, 3)  # Magician (hidden, second ability)
    choose_ability(win, 2, 4)  # Pickpocket (hidden, third ability)
    shot(win, "exported_04_abilities_selected.png")
    for slot in range(3):
        click(win, 189 + 70 * slot, 549, right=True)
        time.sleep(0.5)
        shot(win, "exported_04_ability_slot%d.png" % slot)
        press("esc")
        time.sleep(0.35)
    configure_item(win, 0, "sitrusberry", "exported_05_sitrus")
    configure_item(win, 3, "leftovers")
    configure_item(win, 4, "leftovers")
    shot(win, "exported_06_team_configured.png")
    click(win, 470, 601)  # start battle
    time.sleep(1.2)
    shot(win, "exported_07_entrance.png")
    time.sleep(5.2)
    shot(win, "exported_08_battle_lead.png")
    # Click party slot 1 (Fennekin): position 20+45..+42, y=640-77..+42
    click(win, 20 + 45 + 21, 640 - 77 + 21)
    time.sleep(2.4)
    shot(win, "exported_09_switch_fennekin.png")
    time.sleep(2.0)  # shared 180-frame voluntary switch cooldown
    click(win, 20 + 21, 640 - 77 + 21)
    time.sleep(2.6)
    shot(win, "exported_10_back_tropius.png")
    # Move cursor away from party slots so no tooltip covers field feedback.
    sx, sy = win.screen_point(448, 330)
    USER32.SetCursorPos(sx, sy)
    time.sleep(0.3)
    # Let the computer fight for up to 40s; sample frames to look for Harvest recovery.
    for i in range(70):
        time.sleep(0.5)
        shot(win, "wait_%02d.png" % i)
    shot(win, "exported_11_battle_after_wait.png")
    proc.terminate()
    time.sleep(0.5)
    try:
        proc.wait(timeout=3)
    except Exception:
        proc.kill()
    log("session1 done")


LOG_DIR = os.path.join(ROOT, "docs", "携带物回收与夺取五种特性验收", "日志")


def _grab(win):
    win.refresh()
    x, y = win.origin
    w, h = win.size
    if w < 64 or h < 64:
        return None
    try:
        img = ImageGrab.grab(bbox=(x, y, x + w, y + h), all_screens=True).convert("RGB")
    except Exception:
        return None
    if img.width < 64 or img.height < 64:
        return None
    return img


def _region_avg(img, box):
    """box in 896x640 client coordinates."""
    w, h = img.size
    sx = w / 896.0
    sy = h / 640.0
    x1, y1, x2, y2 = [int(round(v)) for v in (box[0] * sx, box[1] * sy, box[2] * sx, box[3] * sy)]
    crop = img.crop((max(0, x1), max(0, y1), min(w, x2), min(h, y2))).resize((1, 1), Image.BOX)
    return crop.getpixel((0, 0))


def _box_white_frac(img, box, threshold=230, sat=16):
    w, h = img.size
    sx = w / 896.0
    sy = h / 640.0
    box_img = img.crop((int(box[0] * sx), int(box[1] * sy), int(box[2] * sx), int(box[3] * sy)))
    px = list(box_img.get_flattened_data()) if hasattr(box_img, "get_flattened_data") else list(box_img.getdata())
    whites = 0
    for r, g, b in px:
        if min(r, g, b) >= threshold and (max(r, g, b) - min(r, g, b)) <= sat:
            whites += 1
    return whites / float(len(px)) if px else 0.0


def _frame_stats(img):
    """Return (footer_white, footer_avg, frame_mean, field_white, enemy_card_white).

    The held-item footer is a near-white rounded bar (#fffffff0) at
    x 16..292, y 539..559 regardless of the arena's day/dusk lighting, so it is
    detected by counting neutral near-white pixels instead of raw brightness.
    The team selection page is also mostly white paper, so battle frames are
    told apart by the arena floor (never white) and the enemy status card.
    """
    small = img.resize((32, 20), Image.BOX).convert("L")
    data = list(small.get_flattened_data()) if hasattr(small, "get_flattened_data") else list(small.getdata())
    mean = sum(data) / float(len(data))
    frac = _box_white_frac(img, (18, 540, 290, 558))
    fpx = _region_avg(img, (218, 541, 288, 557))
    favg = (fpx[0] + fpx[1] + fpx[2]) / 3.0
    field = _box_white_frac(img, (330, 430, 560, 520), 215, 24)
    enemy_card = _box_white_frac(img, (600, 12, 880, 88))
    return frac, favg, mean, field, enemy_card


def _classify_stats(stats, baseline):
    frac, _favg, mean, field, enemy_card = stats
    if mean < 25.0 or (baseline > 0.0 and mean < baseline * 0.45):
        return "glitch"
    if field > 0.30 or enemy_card < 0.30:
        return "not_battle"
    if frac >= 0.45:
        return "held"
    if frac <= 0.18:
        return "absent"
    return "unknown"


def _save_png(img, name):
    path = os.path.join(OUT, name)
    img.save(path, compress_level=1)
    log("SHOT %s" % name)


def _region_diff(img_a, img_b, box):
    w, h = img_a.size
    sx = w / 896.0
    sy = h / 640.0
    rect = (int(box[0] * sx), int(box[1] * sy), int(box[2] * sx), int(box[3] * sy))
    a = img_a.crop(rect).convert("L")
    b = img_b.crop(rect).convert("L")
    diff = ImageChops.difference(a, b)
    hist = diff.histogram()
    total = sum(hist)
    return sum(i * c for i, c in enumerate(hist)) / float(total) if total else 0.0


def save_footer_zoom(src_name, dst_name):
    """Crop the footer + player HUD strip from a saved screenshot for close reading."""
    src = os.path.join(OUT, src_name)
    if not os.path.exists(src):
        return
    img = Image.open(src).convert("RGB")
    w, h = img.size
    sx = w / 896.0
    sy = h / 640.0
    top = img.crop((0, int(534 * sy), int(300 * sx), int(564 * sy)))
    hud = img.crop((int(10 * sx), int(8 * sy), int(302 * sx), int(96 * sy)))
    canvas = Image.new("RGB", (max(top.width, hud.width), top.height + hud.height + 6), (255, 255, 255))
    canvas.paste(hud, (0, 0))
    canvas.paste(top, (0, hud.height + 6))
    canvas = canvas.resize((canvas.width * 2, canvas.height * 2), Image.LANCZOS)
    canvas.save(os.path.join(OUT, dst_name))
    log("SHOT %s" % dst_name)


def _footer_text_diff(a, b):
    return _region_diff(a, b, (120, 541, 205, 557))


def _hud_name_diff(a, b):
    return _region_diff(a, b, (62, 22, 190, 42))


def _result_panel_white_fraction(img):
    """Share of near-white pixels in the centre result panel rectangle."""
    w, h = img.size
    sx = w / 896.0
    sy = h / 640.0
    crop = img.crop((int(256 * sx), int(256 * sy), int(640 * sx), int(390 * sy))).resize((96, 34), Image.BOX)
    px = list(crop.get_flattened_data()) if hasattr(crop, "get_flattened_data") else list(crop.getdata())
    whites = sum(1 for r, g, b in px if r >= 228 and g >= 228 and b >= 228)
    return whites / float(len(px))


def _terminate(proc):
    proc.terminate()
    time.sleep(0.5)
    try:
        proc.wait(timeout=3)
    except Exception:
        proc.kill()


def _harvest_once(attempt, trace):
    proc, win = launch()
    try:
        click(win, 448, 507)
        time.sleep(2.0)
        # Lead Groudon (Drought -> 晴天 lasts 3000 frames) and switch to
        # Exeggcute (hidden Harvest) holding a Sitrus Berry. In sunny weather
        # Harvest restores at the next 600-frame boundary with 100% chance.
        add_team(win, [382, 101, 506, 272, 421, 254])
        choose_ability(win, 1, 3)   # Exeggcute hidden Harvest (slot 1)
        choose_ability(win, 2, 3)   # Fennekin hidden Magician
        choose_ability(win, 3, 4)   # Seedot hidden Pickpocket
        configure_item(win, 1, "sitrusberry")
        configure_item(win, 4, "leftovers")
        configure_item(win, 5, "leftovers")
        click(win, 470, 601)
        t_click = time.time()
        sx, sy = win.screen_point(448, 330)
        USER32.SetCursorPos(sx, sy)
        time.sleep(0.5)
        deadline = time.time() + float(os.environ.get("HARVEST_TIMEOUT", "70"))
        state = "boot"
        boot_streak = 0
        switch_deadline = 0.0
        next_click = 0.0
        held_streak = 0
        absent_streak = 0
        last_held_img = None
        lead_saved = False
        consumed_t = None
        absent_since = None
        absent_marks = set()
        cand_absent = None
        cand_absent_t = 0.0
        restored_candidate = None
        restored_cand_t = 0.0
        collect_start = 0.0
        collect_marks = set()
        gap = 0.0
        baseline = 0.0
        while time.time() < deadline:
            t = time.time()
            img = _grab(win)
            if img is None:
                trace.append("%.3f\tno_frame\t0\t0\t0\t0\t0\t%.1f\t%s" % (
                    t - t_click, baseline, state))
                time.sleep(0.05)
                continue
            frac, favg, mean, field_white, enemy_white = _frame_stats(img)
            cls = _classify_stats((frac, favg, mean, field_white, enemy_white), baseline)
            if baseline <= 0.0 and cls == "held":
                baseline = mean
            trace.append("%.3f\t%s\t%.3f\t%.1f\t%.1f\t%.2f\t%.2f\t%.1f\t%s" % (
                t - t_click, cls, frac, favg, mean, field_white, enemy_white, baseline, state))
            if cls in ("glitch", "not_battle") and state != "boot":
                continue
            if state == "boot":
                if cls in ("held", "absent", "unknown"):
                    boot_streak += 1
                    baseline = baseline * 0.9 + mean * 0.1 if baseline > 0.0 else mean
                    if boot_streak >= 2:
                        log("HARVEST[%d]: battle view at t=%.2fs, switching to Exeggcute (baseline=%.1f)" % (
                            attempt, t - t_click, baseline))
                        state = "switch_wait"
                        switch_deadline = t + 14.0
                        next_click = 0.0
                else:
                    boot_streak = 0
                continue
            if state == "switch_wait":
                if cls == "held":
                    # Move the pointer off the party slot so the hover tooltip
                    # does not cover the held-item footer bar during sampling.
                    px, py = win.screen_point(448, 330)
                    USER32.SetCursorPos(px, py)
                    time.sleep(0.55)
                    state = "present"
                    held_streak = 1
                    last_held_img = img
                    _save_png(img, "exported_12a_harvest_lead_before.png")
                    log("HARVEST[%d]: Exeggcute on field with berry footer at t=%.2fs" % (attempt, t - t_click))
                    continue
                if t >= next_click and t <= switch_deadline:
                    click(win, 20 + 45 * 1 + 22, 640 - 77 + 21)
                    next_click = t + 0.7
                if t > switch_deadline:
                    log("HARVEST[%d]: switch to Exeggcute not observed (blocked or failed)" % attempt)
                    return False, 0.0
                continue
            if state == "present":
                if cls == "held":
                    baseline = baseline * 0.9 + mean * 0.1
                    last_held_img = img
                    absent_streak = 0
                    cand_absent = None
                elif cls == "absent":
                    if cand_absent is None:
                        cand_absent = img
                        cand_absent_t = t
                    absent_streak += 1
                    if absent_streak >= 2:
                        consumed_t = t - t_click
                        absent_since = t
                        gap = 0.0
                        state = "absent"
                        log("HARVEST[%d]: footer absent at t=%.2fs (consumed)" % (attempt, consumed_t))
                        if last_held_img is not None:
                            _save_png(last_held_img, "exported_12a_harvest_before.png")
                        _save_png(cand_absent, "exported_12_harvest_consumed.png")
                else:
                    # unknown (e.g. flash): if a single absent sample was followed
                    # by held, treat it as a very fast consume+restore.
                    if cand_absent is not None and cls == "held":
                        consumed_t = cand_absent_t - t_click
                        log("HARVEST[%d]: single-sample absence at t=%.2fs, footer back at %.2fs" % (
                            attempt, consumed_t, t - t_click))
                        _save_png(last_held_img, "exported_12a_harvest_before.png")
                        _save_png(cand_absent, "exported_12_harvest_consumed.png")
                        _save_png(img, "exported_13_harvest_restored.png")
                        restored_candidate = img
                        restored_cand_t = t
                        collect_start = t
                        saved_marks = set()
                        state = "collect"
                        gap = 0.0
                        continue
                    if cls == "absent":
                        cand_absent = img
                        cand_absent_t = t
                    elif cls == "held":
                        cand_absent = None
                continue
            if state == "absent":
                if cls == "absent":
                    restored_candidate = None
                    elapsed = t - absent_since
                    for mark in (0.12, 0.3, 0.6, 1.0, 2.0):
                        if elapsed >= mark and mark not in absent_marks:
                            absent_marks.add(mark)
                            _save_png(img, "exported_12b_harvest_consumed_%04dms.png" % int(mark * 1000))
                elif cls == "held":
                    if restored_candidate is None:
                        restored_candidate = img
                        restored_cand_t = t
                    if t - restored_cand_t >= 0.07:
                        gap = restored_cand_t - absent_since
                        log("HARVEST[%d]: footer restored %.2fs after consumption (t=%.2fs)" % (
                            attempt, gap, restored_cand_t - t_click))
                        _save_png(restored_candidate, "exported_13_harvest_restored.png")
                        collect_start = t
                        saved_marks = set()
                        state = "collect"
                continue
            if state == "collect":
                elapsed = t - collect_start
                for mark in (0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0):
                    if elapsed >= mark and mark not in saved_marks:
                        saved_marks.add(mark)
                        _save_png(img, "exported_13_restored_%04dms.png" % int(mark * 1000))
                if elapsed >= 1.05:
                    break
        if state != "collect":
            log("HARVEST[%d]: no harvest cycle captured (state=%s)" % (attempt, state))
            return False, 0.0
        restored_img = Image.open(os.path.join(OUT, "exported_13_harvest_restored.png")).convert("RGB")
        before_img = Image.open(os.path.join(OUT, "exported_12a_harvest_before.png")).convert("RGB")
        text_diff = _footer_text_diff(before_img, restored_img)
        hud_diff = _hud_name_diff(before_img, restored_img)
        log("HARVEST[%d]: gap=%.2fs footer_text_diff=%.2f hud_name_diff=%.2f" % (attempt, gap, text_diff, hud_diff))
        if text_diff > 14.0 or hud_diff > 14.0:
            log("HARVEST[%d]: restored footer/HUD differs from the Harvest holder; treating as not clean" % attempt)
            return False, gap
        ok = gap >= float(os.environ.get("HARVEST_MIN_GAP", "0.25"))
        return ok, gap
    finally:
        _terminate(proc)


def run_harvest_attempt():
    attempts = int(os.environ.get("HARVEST_MAX_ATTEMPTS", "3"))
    trace = []
    for attempt in range(1, attempts + 1):
        log("HARVEST_ATTEMPT_BEGIN %d" % attempt)
        ok, gap = _harvest_once(attempt, trace)
        if ok:
            for src, dst in (("exported_12a_harvest_before.png", "zoom_12a_footer_before.png"),
                             ("exported_12_harvest_consumed.png", "zoom_12_footer_consumed.png"),
                             ("exported_13_harvest_restored.png", "zoom_13_footer_restored.png")):
                save_footer_zoom(src, dst)
            break
        log("HARVEST_ATTEMPT_RETRY %d gap=%.2f" % (attempt, gap))
    os.makedirs(LOG_DIR, exist_ok=True)
    with open(os.path.join(LOG_DIR, "exported_harvest_trace.log"), "w", encoding="utf-8") as handle:
        handle.write("t_since_start_click\tfooter_class\tfooter_white_frac\tfooter_avg\tframe_mean\tfield_white\tenemy_card_white\tbaseline\tstate\n")
        handle.write("\n".join(trace) + "\n")
    return ok


def run_session2():
    proc, win = launch()
    trace = []
    try:
        shot(win, "exported_20_title.png")
        click(win, 448, 507)
        time.sleep(2.0)
        # Frail team (list indices by ascending dex): 向日种子 190, 皮丘 171,
        # 毽子草 186, 土狼犬 260, 刺尾虫 264, 丑丑鱼 348.
        add_team(win, [190, 171, 186, 260, 264, 348])
        # Configure held items on slot 0 and 2 to verify the rematch keeps them.
        # Quick Claw (not Leftovers) on slot 2 so it does not stall the battle.
        configure_item(win, 0, "sitrusberry")
        configure_item(win, 2, "quickclaw")
        shot(win, "exported_21_weak_team.png")
        click(win, 470, 601)
        t_start = time.time()
        time.sleep(1.2)
        shot(win, "exported_22_battle_entrance.png")
        # Sample until the result panel shows up (near-white centre rectangle).
        def wait_result(tag, limit):
            deadline = time.time() + limit
            last_shot = time.time()
            while time.time() < deadline:
                time.sleep(0.8)
                img = _grab(win)
                if img is None:
                    continue
                frac = _result_panel_white_fraction(img)
                _f, _a, fmean, _fld, enemy_white = _frame_stats(img)
                trace.append("%.2f\t%s\t%.3f\t%.1f\t%.2f" % (time.time() - t_start, tag, frac, fmean, enemy_white))
                if frac >= 0.70 and enemy_white >= 0.30 and fmean >= 90.0:
                    time.sleep(1.0)
                    shot(win, "exported_24_result_%s.png" % tag)
                    log("SESSION2: result panel visible for %s at %.1fs (white=%.2f)" % (tag, time.time() - t_start, frac))
                    return True
                if time.time() - last_shot > 25.0:
                    last_shot = time.time()
                    shot(win, "session2_%s_wait.png" % tag)
                    log("SESSION2: waiting %s t=%.1fs white=%.2f" % (tag, time.time() - t_start, frac))
            log("SESSION2: timeout waiting result for %s" % tag)
            return False
        if not wait_result("battle1", float(os.environ.get("SESSION2_BATTLE1_LIMIT", "780"))):
            return False
        # Rematch button: centre (448,320) + (-186, 26) size 116x34.
        click(win, 448 - 186 + 58, 320 + 26 + 17)
        time.sleep(1.0)
        shot(win, "exported_25_rematch_entrance.png")
        # Wait until the rematch battle HUD is up (not entrance, not result panel).
        in_battle = False
        t_wait = time.time()
        while time.time() - t_wait < 14.0:
            time.sleep(0.5)
            img = _grab(win)
            if img is None:
                continue
            frac_after, favg_after, mean_after, field_after, enemy_after = _frame_stats(img)
            if enemy_after >= 0.30 and field_after <= 0.30 and mean_after >= 60.0:
                panel_after = _result_panel_white_fraction(img)
                if panel_after < 0.30:
                    in_battle = True
                    break
        if not in_battle:
            log("SESSION2: rematch did not reach battle HUD in time")
            shot(win, "exported_25b_rematch_unknown.png")
            return False
        log("SESSION2: after rematch panel_white=%.3f footer_white=%.3f footer_avg=%.1f frame_mean=%.1f field_white=%.2f enemy_card=%.2f" % (
            panel_after, frac_after, favg_after, mean_after, field_after, enemy_after))
        shot(win, "exported_26_rematch_battle.png")
        # Hover the configured party slots so the tooltip shows the held item.
        for slot, name in ((0, "lead_berry"), (2, "slot3_quickclaw")):
            sx, sy = win.screen_point(20 + 45 * slot + 21, 640 - 77 + 21)
            USER32.SetCursorPos(sx, sy)
            time.sleep(1.3)
            shot(win, "exported_27_rematch_tooltip_%s.png" % name)
        sx, sy = win.screen_point(448, 330)
        USER32.SetCursorPos(sx, sy)
        if not wait_result("battle2", float(os.environ.get("SESSION2_BATTLE2_LIMIT", "540"))):
            # Fallback path: leave the rematch battle with Esc (更换队伍 -> selection),
            # then Esc again on the selection page (返回主菜单).
            log("SESSION2: falling back to Esc path for selection/menu return")
            press("esc")
            time.sleep(2.0)
            shot(win, "exported_28_selection_via_esc.png")
            press("esc")
            time.sleep(2.0)
            shot(win, "exported_29_title_via_esc.png")
            return False
        # Return-to-menu button: centre (448,320) + (70, 26) size 116x34.
        click(win, 448 + 70 + 58, 320 + 26 + 17)
        time.sleep(2.2)
        shot(win, "exported_28_title_after_menu.png")
        # Title -> selection, then Esc returns to the launcher title again.
        click(win, 448, 507)
        time.sleep(1.8)
        shot(win, "exported_29_selection_again.png")
        press("esc")
        time.sleep(1.8)
        shot(win, "exported_30_title_after_esc.png")
        return True
    finally:
        os.makedirs(LOG_DIR, exist_ok=True)
        with open(os.path.join(LOG_DIR, "exported_rematch_trace.log"), "w", encoding="utf-8") as handle:
            handle.write("seconds_since_battle_start\tphase\tresult_panel_white_fraction\tframe_mean\tenemy_card_white\n")
            handle.write("\n".join(trace) + "\n")
        _terminate(proc)


if __name__ == "__main__":
    session = sys.argv[1] if len(sys.argv) > 1 else "probe"
    os.makedirs(OUT, exist_ok=True)
    if session == "probe":
        run_probe()
    elif session == "session1":
        run_session1()
    elif session == "session2":
        ok = run_session2()
        log("SESSION2_RESULT " + ("SUCCESS" if ok else "INCOMPLETE"))
        sys.exit(0 if ok else 1)
    elif session == "harvest_attempt":
        ok = run_harvest_attempt()
        log("HARVEST_ATTEMPT_RESULT " + ("SUCCESS" if ok else "RETRY"))
        sys.exit(0 if ok else 1)
