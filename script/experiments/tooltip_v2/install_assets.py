"""Install unchanged TooltipV2 slices into War3Lib's existing resource dependency tree."""
import argparse
from pathlib import Path
import shutil

parser = argparse.ArgumentParser()
parser.add_argument('--source', type=Path, required=True, help='External TooltipV2 asset source; never inferred from the checkout')
parser.add_argument('--destination', type=Path, default=Path('D:/War3Asset/Import/resource/ui/tooltip-v2'))
args = parser.parse_args()
source = args.source.resolve()
names = ('card-top', 'card-mid', 'card-bottom', 'title-left', 'title-mid', 'title-right', 'divider', 'icon-frame', 'icon-cooldown', 'icon-range')
for name in names:
    original = source / (name + '.blp')
    target = args.destination / original.name
    if not original.is_file():
        raise SystemExit('Missing source: ' + str(original))
    if target.exists() and target.read_bytes() != original.read_bytes():
        raise SystemExit('Refusing to overwrite differing asset: ' + str(target))
args.destination.mkdir(parents=True, exist_ok=True)
for name in names:
    shutil.copy2(source / (name + '.blp'), args.destination / (name + '.blp'))
print('Installed ten TooltipV2 assets:', args.destination)
