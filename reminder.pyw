"""
Friday 9:55 AM Reminder Program
- Shows banner: 中石化 广发 浦东消费券
- Shows floating Beijing-time clock (HH:MM:SS) at top center of screen
- Duration: 5 minutes (9:55 – 10:00)
- Auto-closes after 5 minutes; Esc to dismiss early
"""

import sys
import os
from datetime import datetime

# ── HiDPI awareness (must be set before tkinter import) ──────────────
try:
    import ctypes
    ctypes.windll.shcore.SetProcessDpiAwareness(1)
except Exception:
    pass

import tkinter as tk

# ── Single-instance guard (named mutex) ──────────────────────────────
MUTEX_NAME = "Global\\FridayReminder_Mutex_9x55"

def ensure_single_instance():
    """Prevent duplicate windows via a Win32 named mutex."""
    try:
        import win32event
        import win32api
        import winerror
        mutex = win32event.CreateMutex(None, False, MUTEX_NAME)
        if win32api.GetLastError() == winerror.ERROR_ALREADY_EXISTS:
            sys.exit(0)
        return mutex  # keep reference alive
    except ImportError:
        # pywin32 not available — fall through (best-effort)
        return None


# ── Day / Time guard ─────────────────────────────────────────────────
def should_run(test_mode=False):
    """Return True only if it's Friday between 09:55 and 10:00 (inclusive start, exclusive end).
    In test mode the guard is bypassed."""
    if test_mode:
        return True
    now = datetime.now()
    if now.weekday() != 4:            # Monday=0, Friday=4
        return False
    minutes = now.hour * 60 + now.minute
    return 595 <= minutes < 600       # 9*60+55 = 595, 10*60 = 600


# ── Parse command-line arguments ─────────────────────────────────────
TEST_MODE = "--test" in sys.argv

# ── Guards ────────────────────────────────────────────────────────────
_mutex = ensure_single_instance()

if not should_run(test_mode=TEST_MODE):
    sys.exit(0)

# ── Constants ─────────────────────────────────────────────────────────
DURATION_MS = 5 * 60 * 1000 if not TEST_MODE else 30 * 1000  # 5 min / 30 s
BG_COLOR    = "#0d1117"       # dark blue-gray
CLOCK_COLOR = "#58a6ff"       # bright blue
BANNER_COLOR = "#ff69b4"      # hot pink
CLOCK_FONT  = ("Consolas", 56, "bold")
BANNER_FONT = ("Microsoft YaHei", 24, "bold")
BANNER_LINES = [
    "中石化 广发 浦东消费券",
]

# ── Build window ─────────────────────────────────────────────────────
root = tk.Tk()
root.title("Friday Reminder")
root.overrideredirect(True)                      # no title bar / borders
root.attributes("-topmost", True)                # always on top
root.attributes("-alpha", 0.88)                  # 88% opacity
root.attributes("-toolwindow", True)             # hide from Alt+Tab
root.configure(bg=BG_COLOR)
root.bind("<Escape>", lambda e: root.destroy())  # Esc to close

# ── Clock label ──────────────────────────────────────────────────────
clock_label = tk.Label(
    root,
    text="",
    font=CLOCK_FONT,
    fg=CLOCK_COLOR,
    bg=BG_COLOR,
)
clock_label.pack(pady=(16, 8))

# ── Banner labels ────────────────────────────────────────────────────
for line in BANNER_LINES:
    tk.Label(
        root,
        text=line,
        font=BANNER_FONT,
        fg=BANNER_COLOR,
        bg=BG_COLOR,
    ).pack(pady=2)

# ── Position window at top-center ────────────────────────────────────
root.update_idletasks()
win_w = root.winfo_reqwidth()
win_h = root.winfo_reqheight()
screen_w = root.winfo_screenwidth()
x = (screen_w - win_w) // 2
y = 10  # 10px from absolute top edge
root.geometry(f"+{x}+{y}")

# ── Clock update loop ────────────────────────────────────────────────
def update_clock():
    """Refresh the clock display every ~50ms — shows HH:MM:SS.mmm"""
    now = datetime.now()
    clock_label.configure(text=now.strftime("%H:%M:%S.") + f"{now.microsecond // 1000:03d}")
    root.after(50, update_clock)

update_clock()

# ── Auto-close timer ─────────────────────────────────────────────────
root.after(DURATION_MS, root.destroy)

# ── Enter mainloop ───────────────────────────────────────────────────
root.mainloop()
