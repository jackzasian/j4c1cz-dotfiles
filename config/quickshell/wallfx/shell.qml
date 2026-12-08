// shell.qml — wallkit's wallfx shell. This is a SEPARATE, minimal quickshell
// instance (run as `quickshell -n -p ~/.config/quickshell/wallfx`); it lives
// next to the desktop's main shell (Omarchy's bar) and only owns two things:
//
//   WallpaperFx       the wallpaper transitions, drawn by the shell instead
//                     of by awww (see its header for the awww hand-over)
//   WallpaperPicker   the Super+Shift+W coverflow picker
//
// Stripped from pocket-dots' full shell (GPL-3.0, diegoMalagrida/pocket-dots):
// bar, notch, launcher, settings, i18n and everything else the desktop shell
// already does. IPC target is still "wallfx"; call it with
//   quickshell -p ~/.config/quickshell/wallfx ipc call wallfx play ...
// which is what ~/.local/bin/wallkit-set does.
import Quickshell

Scope {
    id: root
    WallpaperPicker {}
    WallpaperFx {}
}
