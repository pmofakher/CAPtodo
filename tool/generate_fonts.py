"""Generate missing Estedad text weights from the user-supplied variable font.

Requires: python -m pip install fonttools brotli
Run from the repository root. Native app builds use committed TTFs directly.
"""

from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

folder = Path("estedad fonts")
source = next(folder.glob("*FD*.woff2"))
for weight, name in [(400, "Regular"), (500, "Medium"), (600, "SemiBold")]:
    font = TTFont(source)
    axes = {
        axis.axisTag: weight if axis.axisTag == "wght" else axis.defaultValue
        for axis in font["fvar"].axes
    }
    instance = instantiateVariableFont(font, axes, inplace=True)
    instance.flavor = None
    instance.save(folder / f"Estedad-{name}.ttf")
