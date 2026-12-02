"""同步 LuaLib 字体兼容子集；下游副本由本文件生成，构建时按内容锁校验。"""
from pathlib import Path
import argparse
import hashlib
import json

ROOT = Path(__file__).resolve().parents[1]
FONT_FILES = tuple('lib/ui/innerjapi/' + name + '.lua' for name in
                   ('font_compat', 'game_build', 'font_size'))
LEGACY_FORWARDER = 'lib/ui/innerjapi/text_font.lua'


def digest(files):
    return hashlib.sha256(json.dumps(files, sort_keys=True, separators=(',', ':')).encode()).hexdigest()


def inventory(folder):
    files = {}
    for file in sorted(folder.rglob('*')):
        if file.is_symlink() or not file.resolve().is_relative_to(folder.resolve()):
            raise ValueError('snapshot contains a link: ' + str(file))
        if file.is_file() and file != folder / 'manifest.json':
            relative = file.relative_to(folder).as_posix()
            if not relative.startswith(('lib/', 'types/')):
                raise ValueError('unexpected snapshot file: ' + relative)
            files[relative] = hashlib.sha256(file.read_bytes()).hexdigest()
    return files


def verify(project=ROOT):
    lock = json.loads((project / 'lualib.lock.json').read_bytes())
    folder = (project / lock['path']).resolve()
    if not folder.is_relative_to((project / 'deps').resolve()):
        raise ValueError('LuaLib dependency outside deps')
    manifest = json.loads((folder / 'manifest.json').read_bytes())
    files = inventory(folder)
    version = digest(files)
    if files != manifest['files'] or version != manifest['content_version'] or version != lock['content_version']:
        raise ValueError('LuaLib snapshot differs from content lock')
    for name in FONT_FILES:
        if name not in files:
            raise ValueError('missing font compatibility dependency: ' + name)
    return folder, manifest


def sync(source, project=ROOT):
    """保留既有快照的其他文件，仅显式升级字体子集并重新生成内容版本。"""
    sources = {name: (source / name).read_bytes() for name in FONT_FILES}
    lock_file = project / 'lualib.lock.json'
    if lock_file.exists():
        lock = json.loads(lock_file.read_bytes())
        folder = (project / lock['path']).resolve()
        if not folder.is_relative_to((project / 'deps').resolve()):
            raise ValueError('LuaLib dependency outside deps')
        manifest = json.loads((folder / 'manifest.json').read_bytes())
        before = inventory(folder)
        version = digest(before)
        if before != manifest['files'] or version != manifest['content_version'] or version != lock['content_version']:
            raise ValueError('refusing to overwrite an edited snapshot')
        # 仅迁移字体专用快照的旧类型副本，完整 LuaLib 快照保留原类型声明。
        if set(before) <= set(FONT_FILES) | {LEGACY_FORWARDER, 'types/host.lua'}:
            (folder / 'types/host.lua').unlink(missing_ok=True)
        (folder / LEGACY_FORWARDER).unlink(missing_ok=True)
    else:
        folder = project / 'deps/lualib'
        if folder.exists():
            raise ValueError('unlocked dependency directory already exists')
        folder.mkdir(parents=True)
        manifest = {'schema': 1, 'included_grows': [], 'included_audios': [],
                    'origin_commit': None, 'origin_public_dirty': True}
        lock = {'path': 'deps/lualib'}
    previous = manifest.get('content_version')
    for name in FONT_FILES:
        target = folder / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(sources[name])
    manifest['files'] = inventory(folder)
    manifest['content_version'] = digest(manifest['files'])
    manifest['origin_public_dirty'] = True
    manifest['font_compat_source'] = {name: manifest['files'][name] for name in FONT_FILES}
    if previous and previous != manifest['content_version']:
        manifest['font_compat_base_version'] = previous
    lock['content_version'] = manifest['content_version']
    (folder / 'manifest.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + '\n', encoding='utf8')
    lock_file.write_text(json.dumps(lock, ensure_ascii=False, indent=2) + '\n', encoding='utf8')
    verify(project)
    print('FONT COMPAT SNAPSHOT', lock['content_version'])


def stage(payload, project=ROOT):
    folder, _ = verify(project)
    for name in FONT_FILES:
        target = payload / 'script/lualib' / name.removeprefix('lib/')
        data = (folder / name).read_bytes()
        if target.exists() and target.read_bytes() != data:
            raise ValueError('conflicting font module: ' + str(target))
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    action = parser.add_mutually_exclusive_group(required=True)
    action.add_argument('--source', type=Path, help='同步字体子集并更新内容锁')
    parser.add_argument('--project', type=Path, default=ROOT)
    action.add_argument('--verify', action='store_true', help='仅校验现有快照，不写入')
    args = parser.parse_args()
    if args.source:
        sync(args.source.resolve(), args.project.resolve())
    elif args.verify:
        print('FONT COMPAT LOCK PASS', verify(args.project.resolve())[1]['content_version'])
