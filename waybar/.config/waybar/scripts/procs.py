#!/usr/bin/env python3
"""Waybar popup: programas ordenados por uso de CPU o RAM (solo lectura)."""
import os
import sys
import time

MODE = 'mem' if 'mem' in sys.argv[1:] else 'cpu'
TOP_N = 15
REFRESH_S = 2
CLK_TCK = os.sysconf('SC_CLK_TCK')
NCPU = os.cpu_count() or 1
PAGE = os.sysconf('SC_PAGE_SIZE')


def human(value):
    value = float(value)
    for unit in ('B', 'KiB', 'MiB', 'GiB', 'TiB'):
        if value < 1024 or unit == 'TiB':
            return f'{value:.1f} {unit}'
        value /= 1024


def pids():
    return [int(e) for e in os.listdir('/proc') if e.isdigit()]


def proc_name(pid):
    try:
        with open(f'/proc/{pid}/cmdline', 'rb') as f:
            argv0 = f.read().split(b'\0', 1)[0].decode(errors='replace')
    except OSError:
        argv0 = ''
    if argv0:
        first = argv0.split(' ', 1)[0]
        name = os.path.basename(first).rsplit('\\', 1)[-1]
        if name:
            return name
    try:
        with open(f'/proc/{pid}/comm') as f:
            return f.read().strip() or None
    except OSError:
        return None


def cpu_ticks():
    ticks = {}
    for pid in pids():
        try:
            with open(f'/proc/{pid}/stat') as f:
                data = f.read()
            fields = data[data.rfind(')') + 2:].split()
            ticks[pid] = int(fields[11]) + int(fields[12])  # utime + stime
        except (OSError, IndexError, ValueError):
            continue
    return ticks


def cpu_total():
    with open('/proc/stat') as f:
        vals = [int(v) for v in f.readline().split()[1:9]]
    return sum(vals), vals[3] + vals[4]  # total, idle+iowait


def mem_usage(pid):
    try:
        with open(f'/proc/{pid}/smaps_rollup') as f:
            for line in f:
                if line.startswith('Pss:'):
                    return int(line.split()[1]) * 1024
    except OSError:
        pass
    try:
        with open(f'/proc/{pid}/statm') as f:
            return int(f.read().split()[1]) * PAGE
    except (OSError, IndexError, ValueError):
        return 0


def meminfo():
    info = {}
    with open('/proc/meminfo') as f:
        for line in f:
            key, rest = line.split(':', 1)
            info[key] = int(rest.split()[0]) * 1024
    return info['MemTotal'] - info['MemAvailable'], info['MemTotal']


def grouped(values):
    groups = {}
    for pid, value in values.items():
        if value <= 0:
            continue
        name = proc_name(pid)
        if not name:
            continue
        total, count = groups.get(name, (0, 0))
        groups[name] = (total + value, count + 1)
    return sorted(groups.items(), key=lambda kv: kv[1][0], reverse=True)[:TOP_N]


class Sampler:
    """Devuelve (encabezado, [(nombre, valor, texto, cantidad)]) o None si aún mide."""

    def __init__(self):
        self.prev = None

    def sample(self):
        if MODE == 'mem':
            used, total = meminfo()
            rows = grouped({pid: mem_usage(pid) for pid in pids()})
            header = f'En uso: {human(used)} de {human(total)} ({used / total:.0%})'
            return header, [(n, v, human(v), c) for n, (v, c) in rows]
        now = (time.monotonic(), cpu_ticks(), cpu_total())
        prev, self.prev = self.prev, now
        if prev is None:
            return None
        elapsed = max(now[0] - prev[0], 1e-6)
        deltas = {pid: t - prev[1].get(pid, t) for pid, t in now[1].items()}
        dtotal = max(now[2][0] - prev[2][0], 1)
        didle = now[2][1] - prev[2][1]
        header = f'Uso total: {100 * (1 - didle / dtotal):.0f}% · {NCPU} hilos'
        scale = 100 / (elapsed * CLK_TCK * NCPU)
        rows = grouped(deltas)
        return header, [(n, v * scale, f'{v * scale:.1f}%', c) for n, (v, c) in rows]


if '--dump' in sys.argv:
    s = Sampler()
    result = s.sample()
    if result is None:
        time.sleep(1)
        result = s.sample()
    print(result[0])
    for name, value, text, count in result[1]:
        print(f'{text:>12}  {name}' + (f' (×{count})' if count > 1 else ''))
    sys.exit(0)

os.environ['GDK_BACKEND'] = 'wayland'
import gi
gi.require_version('Gtk', '3.0')
from gi.repository import GLib
APP_ID = 'io.local.WaybarMem' if MODE == 'mem' else 'io.local.WaybarCpu'
GLib.set_prgname(APP_ID)
from gi.repository import Gtk, Gdk


class ProcPopup(Gtk.Application):
    def __init__(self):
        super().__init__(application_id=APP_ID)
        self.window = None
        self.sampler = Sampler()

    def do_activate(self):
        if self.window is not None:
            self.window.destroy()
            self.quit()
            return
        title_text = 'Memoria por programa' if MODE == 'mem' else 'CPU por programa'
        self.window = Gtk.ApplicationWindow(application=self, title=title_text)
        self.window.set_default_size(460, 540)
        self.window.connect('key-press-event', self.on_key)
        css = Gtk.CssProvider()
        css.load_from_data(b'''
            window { background: #111923; color: #dce7f3; }
            label { color: #dce7f3; }
            .title { font-size: 20px; font-weight: bold; color: #79b8ff; }
            .name { font-size: 13px; font-weight: bold; }
            .value { font-size: 13px; color: #79b8ff; font-weight: bold; }
            .detail { color: #8496ad; font-size: 12px; }
            .card { background: #1c2938; border-radius: 10px; padding: 10px 14px; }
            progressbar trough { background: #2a3b50; min-height: 6px; border-radius: 5px; }
            progressbar progress { background: #79b8ff; min-height: 6px; border-radius: 5px; }
            button { background: #1c2938; color: #dce7f3; border-radius: 7px; border: none; }
        ''')
        Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), css,
                                                 Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        outer.set_border_width(18)
        header = Gtk.Box(spacing=10)
        header.pack_start(self.label(title_text, 'title'), True, True, 0)
        close = Gtk.Button(label='Cerrar')
        close.connect('clicked', lambda *_: self.window.destroy())
        header.pack_end(close, False, False, 0)
        outer.pack_start(header, False, False, 0)
        self.summary = self.label('Midiendo…', 'detail')
        outer.pack_start(self.summary, False, False, 0)
        scroll = Gtk.ScrolledWindow()
        scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        self.content = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
        scroll.add(self.content)
        outer.pack_start(scroll, True, True, 0)
        note = 'RAM proporcional (PSS) agrupada por programa' if MODE == 'mem' else '% del total de la CPU, agrupado por programa'
        outer.pack_end(self.label(f'{note} · Actualiza cada {REFRESH_S} s · Esc para cerrar', 'detail'), False, False, 0)
        self.window.add(outer)
        self.refresh()
        GLib.timeout_add(700, lambda: self.refresh() and False)
        GLib.timeout_add_seconds(REFRESH_S, self.refresh)
        self.window.show_all()

    def label(self, text, style=None, xalign=0):
        label = Gtk.Label(label=text, xalign=xalign)
        label.set_ellipsize(3)  # Pango.EllipsizeMode.END
        if style:
            label.get_style_context().add_class(style)
        return label

    def on_key(self, widget, event):
        if event.keyval == Gdk.KEY_Escape:
            self.window.destroy()
            return True
        return False

    def refresh(self):
        try:
            result = self.sampler.sample()
        except (OSError, ValueError, KeyError) as exc:
            self.summary.set_text(f'No se pudo leer /proc: {exc}')
            return True
        if result is None:
            return True
        header, rows = result
        self.summary.set_text(header)
        for child in self.content.get_children():
            child.destroy()
        top = max((r[1] for r in rows), default=0) or 1
        for name, value, text, count in rows:
            card = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
            card.get_style_context().add_class('card')
            line = Gtk.Box(spacing=8)
            line.pack_start(self.label(name, 'name'), True, True, 0)
            if count > 1:
                line.pack_start(self.label(f'{count} procesos', 'detail', 1), False, False, 0)
            line.pack_end(self.label(text, 'value', 1), False, False, 0)
            card.pack_start(line, False, False, 0)
            bar = Gtk.ProgressBar()
            bar.set_fraction(min(1, max(0, value / top)))
            card.pack_start(bar, False, False, 0)
            self.content.pack_start(card, False, False, 0)
        if not rows:
            self.content.pack_start(self.label('Sin actividad', 'detail'), False, False, 0)
        self.content.show_all()
        return True


ProcPopup().run([sys.argv[0]])
