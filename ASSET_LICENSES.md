# Asset and Content Licensing

Every asset in this repository was generated for Crescent Command by the project's own
deterministic generators, from mathematical primitives (Pillow drawing, additive audio
synthesis, JSON data). No third-party images, sounds, fonts bundled as assets, maps, or code
from other games were used. Moonbase Commander was a gameplay inspiration only.

Copyright (C) 2026 Selene Workshop.

| Content | Source | License |
| --- | --- | --- |
| GDScript source, JSON data, shell/Python tools | Original project work | GPL-3.0-only (see LICENSE.md) |
| PNG artwork (terrain, buildings, projectiles, logo, background, icons, launcher icons) | `tools/gen_art.py`, `tools/gen_launcher_icons.py` | GPL-3.0-only |
| WAV music and sound effects | `tools/gen_audio.py`, original synthesis | GPL-3.0-only |
| Maps, campaign text, unit/building names, AI personalities | Original project data | GPL-3.0-only |

The project as a whole, including generated content, is licensed under the GNU General
Public License, version 3 only.

System fonts may be used at generation time by Pillow for the logo; the generated PNG is an
original composition and contains no bundled font file.

Godot Engine is a separate project distributed under the MIT license; its export templates
and Android runtime are not redistributed as source in this repository beyond the compiled
APK. Android SDK tools are governed by their own Google licenses. These third-party
components are not relicensed by this project's GPL-3.0 license.

No signing key, password, credential or generated cache is committed.
