#!/usr/bin/env python3
"""The optional console splash and Quickshell share a logo and local readings."""
import json
import os
from pathlib import Path
import signal
import sys
import time


LOGO = [
    "###  ### # # ### #    #  ### ###  #  #   #",
    "#  # #   # # #   #   # #  #   #  # # ##  #",
    "###  ### # # ### #   ###  #   #  # # # # #",
    "# #  #   # # #   #   # #  #   #  # # #  ##",
    "#  # ###  #  ### ### # #  #  ###  #  #   #"
]


def read(path):
    try:
        return Path(path).read_text(encoding="utf-8").strip()
    except (OSError, UnicodeError):
        return ""


def preferences():
    cfg = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    try:
        data = json.loads((cfg / "kiroshi-control.json").read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {"asciiEnabled": False}
    return data if isinstance(data, dict) else {"asciiEnabled": False}


def hardware():
    memory = read("/proc/meminfo").partition("\n")[0].split()
    return {
        "logo": LOGO,
        "threads": os.cpu_count() or 0,
        "memory": round(int(memory[1]) / 1048576, 1)
        if len(memory) > 1 and memory[0] == "MemTotal:" and memory[1].isdigit() else 0,
        "displays": sum(read(p) == "connected" for p in Path("/sys/class/drm").glob("*/status")),
        "audio": len(list(Path("/sys/class/sound").glob("card[0-9]*"))),
        "kernel": os.uname().release,
    }


def system_scan():
    data = hardware()
    cpu = next((line.partition(":")[2].strip() for line in read("/proc/cpuinfo").splitlines()
                if line.startswith(("model name", "Hardware"))), "")
    data["processor"] = cpu.replace("(R)", "").replace("(TM)", "").split(" @ ")[0][:56]
    memory = next((s.split()[1] for s in read("/proc/meminfo").splitlines()
                   if s.startswith("MemAvailable:") and len(s.split()) >= 2), "")
    data["available"] = round(int(memory)/1048576, 1) if memory.isdigit() else None
    try:
        fs = os.statvfs(Path.home())
        data["free"] = round(fs.f_bavail * fs.f_frsize / 2**30, 1)
    except OSError:
        data["free"] = None
    data["link"] = any(read(f) == "up" for f in Path("/sys/class/net").glob("*/operstate")
                       if f.parent.name != "lo")
    data["scan"] = True
    return data


def marker():
    return Path("/run") / f"kiroshi-boot-{os.getuid()}" / "shown"


def disabled(prefs):
    return (prefs.get("asciiEnabled") is False or prefs.get("asciiBoot") is False
            or prefs.get("powerMode") in ("eco", "ultra", "maximum"))


def console():
    # No user text or escape sequences from preferences are ever sent to tty1.
    if not sys.stdout.isatty():
        return
    prefs = preferences()
    if disabled(prefs):
        return
    cols, rows = os.get_terminal_size()
    if cols < 48 or rows < 17:
        return
    data = hardware()
    ru = prefs.get("language") != "en"
    speed = prefs.get("asciiSpeed") if prefs.get("asciiCustom") is not False else 1
    speed = speed if speed in (0.5, 1, 1.5, 2) else 1
    labels = [
        ("ПОТОКИ ЦП" if ru else "CPU THREADS", data["threads"]),
        ("ПАМЯТЬ" if ru else "MEMORY", str(data["memory"]) + (" ГиБ" if ru else " GiB")),
        ("ЭКРАНЫ" if ru else "DISPLAYS", data["displays"]),
        ("АУДИОКАРТЫ" if ru else "AUDIO CARDS", data["audio"]),
    ]
    left, top = (cols - 42) // 2 + 1, (rows - 14) // 2 + 1

    def line(y, value):
        sys.stdout.write(f"\033[{top + y};{left}H{value}")
        sys.stdout.flush()

    def interrupt(*_):
        raise SystemExit(0)

    signal.signal(signal.SIGTERM, interrupt)
    try:
        sys.stdout.write("\033[0m\033[2J\033[?25l\033[36m")
        for i, row in enumerate(LOGO):
            line(i, row.replace("#", "█"))
            time.sleep(0.065 / speed)
        for i, (label, value) in enumerate(labels):
            line(i + 6, f"\033[37m{label:.<30}{value!s:>12}")
            time.sleep(0.13 / speed)
        line(11, "\033[36m> " + ("ЗАПУСК ЭКРАНА ВХОДА" if ru else "STARTING GREETER"))
        for i in range(21):
            line(13, "[" + "██" * i + "  " * (20 - i) + "]")
            time.sleep(0.03 / speed)
        marker().touch()
    finally:
        sys.stdout.write("\033[0m\033[2J\033[H\033[?25h")
        sys.stdout.flush()


def main(mode):
    if mode == "--console":
        console()
    elif mode in ("--session", "--preview", "--scan-session", "--scan-preview"):
        if mode.endswith("session"):
            if mode == "--session" and marker().is_file():
                print("{}")
                return
            # Do not repeat the startup animation after a config hot reload.
            runtime = os.environ.get("XDG_RUNTIME_DIR")
            if runtime:
                try:
                    (Path(runtime) / "kiroshi-session-shown").touch(mode=0o600, exist_ok=False)
                except FileExistsError:
                    print("{}")
                    return
                except OSError:
                    pass
        print(json.dumps(system_scan() if mode.startswith("--scan-") else hardware()))
    else:
        raise SystemExit("ascii-boot.py --console | --[scan-]session | --[scan-]preview")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) == 2 else "")
