wallkit — wallpaper engine + config integration for Omarchy-style Hyprland

Licences and provenance
=======================
wallkit's own files (install.sh, bin/wallkit-set, bin/wallkit-palette,
bin/wallkit-cutout, bin/wallkit-awwwd-start.sh, hypr/wallkit.lua,
wal/templates/vicinae.toml, overlays/, README.md, plan/) are new work for
jackz's dotfiles; treat them as under the same licence as the surrounding
dotfiles repository.

Derived from pocket-dots (https://github.com/diegoMalagrida/pocket-dots,
GPL-3.0), copied unmodified or minimally adapted:
  bin/wallfx                     verbatim (559-line map generator)
  bin/wall-thumbs.sh             verbatim
  quickshell/Colors.qml          verbatim
  quickshell/WallpaperFx.qml     header + comment changes only
  quickshell/WallpaperPicker.qml stripped of the rice's shared components
                                 (ShellState/Appearance/I18n/StyledText),
                                 apply() now calls wallkit-set
  quickshell/shaders/*           verbatim
Those files remain GPL-3.0; see the headers. If you distribute wallkit, the
GPL-3.0 text applies to them — bundle a copy of the licence as upstream does.

Wallpapers (wallpapers/anime/) are NOT covered by any code licence: they come
from the Kagerou Omarchy theme pack
(https://github.com/qaxxorovxd/omarchy-themes, MIT for the pack's own
configuration — explicitly NOT for the artwork). Each image belongs to its
original artist; see wallpapers/WALLPAPERS.md for provenance per file.
