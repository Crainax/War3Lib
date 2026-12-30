"""Synchronize only the War3Lib-owned files used by a locked terrain build."""
import argparse
import os
import stat
import tempfile
from pathlib import Path


REQUIRED = ('debug/logger.lua', 'debug/memory_leak.lua', 'slk/spellutils.lua', 'slk/tooltip_numbers.lua')


def snapshot(root):
    files = {}
    for item in root.iterdir():
        info = item.lstat()
        if item.is_symlink() or getattr(info, 'st_file_attributes', 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT:
            raise ValueError(f'依赖目录包含链接: {item}')
        if stat.S_ISDIR(info.st_mode):
            for name, data in snapshot(item).items():
                files[f'{item.name}/{name}'] = data
        elif stat.S_ISREG(info.st_mode):
            files[item.name] = item.read_bytes()
        else:
            raise ValueError(f'异常依赖文件: {item}')
    return files


def sync(source, stage, check_only=False):
    target = stage / 'script/depends'
    if (len(stage.parents) < 4 or stage.parent.name not in ('Classic', 'World') or stage.parents[1].name != 'terrain'
            or stage.parents[2].name != '.local' or stage.parents[3].name != stage.name
            or not stage.is_absolute() or target.resolve() != target or source.resolve() != source):
        raise ValueError(f'地形依赖路径异常: {target}')
    if not (stage / 'script/init.lua').is_file():
        raise ValueError(f'缺少地形本地入口，请先全量构建: {stage}/script/init.lua')
    expected = snapshot(source)
    for name in REQUIRED:
        if not expected.get(name):
            raise ValueError(f'War3Lib 运行依赖缺失或为空: {source / name}')
    current = snapshot(target) if target.exists() else {}
    extra = current.keys() - expected.keys()
    if extra:
        raise ValueError(f'地形依赖存在额外文件，保留现场: {target / min(extra)}')
    if not check_only:
        for name, data in expected.items():
            if current.get(name) == data:
                continue
            dst = target / name
            dst.parent.mkdir(parents=True, exist_ok=True)
            tmp = tempfile.NamedTemporaryFile(dir=dst.parent, delete=False)
            temp = Path(tmp.name)
            try:
                with tmp:
                    tmp.write(data)
                os.replace(temp, dst)
            finally:
                temp.unlink(missing_ok=True)
    if snapshot(source) != expected or snapshot(target) != expected:
        raise ValueError(f'地形运行依赖缺失或内容变化: {target}')
    print(f'[地形依赖] 已核对 {len(expected)} 个文件 {target}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('stage', type=Path)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    try:
        sync(Path(__file__).resolve().parent / 'depends', args.stage, args.check)
    except (ValueError, OSError) as error:
        parser.error(str(error))
