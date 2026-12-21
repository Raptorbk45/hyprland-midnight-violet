#!/usr/bin/env python3
"""Read-only storage status and a Waybar popup; never mounts devices."""
import json
import os
import subprocess
import sys


def human(value):
    value = float(value)
    for unit in ('B', 'KiB', 'MiB', 'GiB', 'TiB'):
        if value < 1024 or unit == 'TiB':
            return f'{value:.1f} {unit}'
        value /= 1024


def devices():
    result = subprocess.run(
        ['lsblk', '--json', '--bytes', '--paths', '--output',
         'NAME,TYPE,SIZE,FSTYPE,LABEL,MOUNTPOINTS,MODEL'],
        capture_output=True, text=True, check=True, timeout=5)
    return [d for d in json.loads(result.stdout)['blockdevices']
            if d['type'] == 'disk' and not d['name'].startswith('/dev/zram')]


def filesystems(device):
    if device.get('fstype') and device['fstype'] != 'swap':
        yield device
    for child in device.get('children', []):
        yield from filesystems(child)


def usage(partition):
    mounts = [p for p in partition.get('mountpoints', []) if p and p != '[SWAP]']
    mounts.sort(key=lambda p: (p != '/', len(p)))
    for path in mounts:
        try:
            st = os.statvfs(path)
            total = st.f_blocks * st.f_frsize
            used = (st.f_blocks - st.f_bfree) * st.f_frsize
            available = st.f_bavail * st.f_frsize
            if total:
                return path, total, used, available
        except OSError:
            continue
    return None


if '--status' in sys.argv:
    st = os.statvfs('/')
    total = st.f_blocks * st.f_frsize
    used = (st.f_blocks - st.f_bfree) * st.f_frsize
    available = st.f_bavail * st.f_frsize
    print(json.dumps({'text': f'  {used / total:.0%}',
                      'tooltip': f'Sistema: {human(used)} usados · {human(available)} disponibles\nClic para ver todas las unidades',
                      'class': 'warning' if used / total > .9 else 'normal'}))
    sys.exit(0)

os.environ["GDK_BACKEND"] = "wayland"
import gi
gi.require_version('Gtk', '3.0')
from gi.repository import GLib
GLib.set_prgname("io.local.WaybarDisks")
from gi.repository import Gtk, Gdk


class DiskPopup(Gtk.Application):
    def __init__(self):
        super().__init__(application_id='io.local.WaybarDisks')
        self.window = None

    def do_activate(self):
        if self.window is not None:
            self.window.destroy()
            self.quit()
            return
        self.window = Gtk.ApplicationWindow(application=self, title='Almacenamiento')
        self.window.set_default_size(500, 440)
        self.window.connect('key-press-event', self.on_key)
        css = Gtk.CssProvider()
        css.load_from_data(b'''
            window { background: #111923; color: #dce7f3; }
            label { color: #dce7f3; }
            .title { font-size: 20px; font-weight: bold; color: #79b8ff; }
            .device { font-size: 14px; font-weight: bold; color: #79b8ff; }
            .detail { color: #8496ad; font-size: 12px; }
            .card { background: #1c2938; border-radius: 10px; padding: 14px; }
            progressbar trough { background: #2a3b50; min-height: 7px; border-radius: 5px; }
            progressbar progress { background: #79b8ff; min-height: 7px; border-radius: 5px; }
            button { background: #1c2938; color: #dce7f3; border-radius: 7px; border: none; }
        ''')
        Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), css,
                                                 Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=14)
        outer.set_border_width(18)
        header = Gtk.Box(spacing=10)
        title = self.label('Almacenamiento', 'title')
        header.pack_start(title, True, True, 0)
        close = Gtk.Button(label='Cerrar')
        close.connect('clicked', lambda *_: self.window.destroy())
        header.pack_end(close, False, False, 0)
        outer.pack_start(header, False, False, 0)
        scroll = Gtk.ScrolledWindow()
        scroll.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        self.content = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        scroll.add(self.content)
        outer.pack_start(scroll, True, True, 0)
        outer.pack_end(self.label('Actualiza cada 10 s · Esc para cerrar', 'detail'), False, False, 0)
        self.window.add(outer)
        self.refresh()
        GLib.timeout_add_seconds(10, self.refresh)
        self.window.show_all()

    def label(self, text, style=None):
        label = Gtk.Label(label=text, xalign=0)
        label.set_line_wrap(True)
        label.set_selectable(True)
        if style:
            label.get_style_context().add_class(style)
        return label

    def on_key(self, widget, event):
        if event.keyval == Gdk.KEY_Escape:
            self.window.destroy()
            return True
        return False

    def refresh(self):
        for child in self.content.get_children():
            child.destroy()
        try:
            for disk in devices():
                box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=8)
                box.get_style_context().add_class('card')
                model = (disk.get('model') or '').strip()
                box.pack_start(self.label(f'{model or disk["name"]} · {human(disk["size"])}', 'device'), False, False, 0)
                box.pack_start(self.label(disk['name'], 'detail'), False, False, 0)
                partitions = list(filesystems(disk))
                if not partitions:
                    box.pack_start(self.label('Sin sistema de archivos accesible', 'detail'), False, False, 0)
                for part in partitions:
                    data = usage(part)
                    title = f'{part.get("label") or part["name"]} · {part["fstype"]}'
                    box.pack_start(self.label(title), False, False, 0)
                    if data:
                        path, total, used, available = data
                        box.pack_start(self.label(f'{human(used)} usados · {human(available)} disponibles', 'detail'), False, False, 0)
                        bar = Gtk.ProgressBar()
                        bar.set_fraction(min(1, max(0, used / total)))
                        box.pack_start(bar, False, False, 0)
                        box.pack_start(self.label(f'{path} · {used / total:.0%} utilizado', 'detail'), False, False, 0)
                    else:
                        box.pack_start(self.label(f'{human(part["size"])} · Sin montar; espacio disponible desconocido', 'detail'), False, False, 0)
                self.content.pack_start(box, False, False, 0)
        except (OSError, ValueError, subprocess.SubprocessError) as exc:
            self.content.pack_start(self.label(f'No se pudo consultar el almacenamiento: {exc}'), False, False, 0)
        self.content.show_all()
        return True


DiskPopup().run([sys.argv[0]])
