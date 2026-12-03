"""Read-only Tooltip migration inventory; comments/string literals are excluded from matching."""
import argparse
import collections
import hashlib
import json
from pathlib import Path
import re
import subprocess


def code_mask(text):
    pattern = r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*[\s\S]*?\*/'
    return re.sub(pattern, lambda m: ''.join('\n' if c == '\n' else ' ' for c in m[0]), text)


def scan(roots, output):
    sources = []
    for name, root, source_dir in roots:
        names = subprocess.check_output(['rg', '--files', str(root/source_dir), '-g', '*.j', '-g', '*.h'], text=True, encoding='utf-8').splitlines()
        for name_path in sorted(names):
            path = Path(name_path)
            text = path.read_text(encoding='utf-8-sig')
            sources.append((name, root, path, text, code_mask(text)))
    factories = sorted({m[1] for *_, code in sources for m in re.finditer(r'\bfunction\s+(\w+)\s*\([^)]*\)\s*->\s*tooltip\b', code)})
    factory_re = re.compile(r'\b('+'|'.join(map(re.escape,factories))+r')\s*\(') if factories else re.compile(r'(?!)')
    patterns = {
        'create': re.compile(r'\btooltip\s*\.\s*create\s*\('),
        'layout_title': re.compile(r'\.layoutTitle\s*\('),
        'layout_title_desc': re.compile(r'\.layoutTitleDesc\s*\('),
        'layout_flexible': re.compile(r'\.layoutFlexible\s*\('),
        'first_text': re.compile(r'\.getFirstText\s*\('),
        'stack': re.compile(r'\btooltipStack\s*\.',re.I),
        'native_anchor': re.compile(r'\bDzFrameGetTooltip\s*\('),
        'tooltip_type': re.compile(r'\btooltip\b'),
        'factory': factory_re,
    }
    rows = []
    for name, root, path, text, code in sources:
        hits = []
        tooltip_vars = set(re.findall(r'\btooltip\s+(\w+)',code))
        raw = re.compile(r'\b(?:'+ '|'.join(map(re.escape,sorted(tooltip_vars))) +r')\s*\.\s*(?:text|ic|border|relative|relativeTop|alignWidth|textCount|iconCount)\b') if tooltip_vars else None
        for key, pattern in patterns.items():
            for m in pattern.finditer(code):
                line = code.count('\n',0,m.start())+1
                if key == 'factory' and re.search(r'\bfunction\s+$',code[max(0,m.start()-25):m.start()]):
                    continue
                hits.append({'kind':key,'line':line,'text':text.splitlines()[line-1].strip()})
        if raw:
            for m in raw.finditer(code):
                line = code.count('\n',0,m.start())+1
                hits.append({'kind':'raw_member','line':line,'text':text.splitlines()[line-1].strip()})
        if not hits:
            if re.search(r'\brequires\b[^\n]*\b(?:Tooltip|ToolTipStack)\b',code):
                rows.append({'repo':name,'file':path.relative_to(root).as_posix(),'test':'_Test' in path.name or path.name=='EditTest.j','categories':['dependency_only'],'counts':{},'hits':[],'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
            continue
        counts = dict(collections.Counter(h['kind'] for h in hits))
        active = any(k in counts for k in ('create','tooltip_type','factory','layout_title','layout_title_desc','layout_flexible','first_text'))
        categories=[]
        if active: categories.append('custom_tooltip')
        if counts.get('raw_member'): categories.append('raw_members_review')
        if counts.get('first_text'): categories.append('content_reference_review')
        if counts.get('stack'): categories.append('stack_lifecycle')
        if counts.get('native_anchor'): categories.append('native_anchor')
        rows.append({'repo':name,'file':path.relative_to(root).as_posix(),'test':'_Test' in path.name or path.name=='EditTest.j','categories':categories,'counts':counts,'hits':sorted(hits,key=lambda h:(h['line'],h['kind'])),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
    output.mkdir(parents=True,exist_ok=True)
    summary={}
    for name,root,_ in roots:
        subset=[r for r in rows if r['repo']==name]
        summary[name]={'root':root.as_posix(),'head':subprocess.check_output(['git','-c','safe.directory='+root.as_posix(),'-C',str(root),'rev-parse','HEAD'],text=True).strip(),'custom_files':sum('custom_tooltip' in r['categories'] for r in subset),'custom_production_files':sum('custom_tooltip' in r['categories'] and not r['test'] for r in subset),'custom_test_files':sum('custom_tooltip' in r['categories'] and r['test'] for r in subset),'counts':dict(sum((collections.Counter(r['counts']) for r in subset),collections.Counter()))}
    data={'scope':'War3Lib/Jass and Xlimon/edit; lexical inventory, not a compiler reachability proof','factories':factories,'summary':summary,'files':rows}
    (output/'call-inventory.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    lines=['# Tooltip 调用清单','', '扫描仅匹配代码，排除注释和字符串。覆盖 War3Lib/Jass 与 Xlimon/edit 的 .j/.h；不声称每个静态调用点都会被当前发布配置编译。','', '计数是静态调用表达式次数，不是运行时 Tooltip 实例数。first_text 包含内容样式修改与对齐参照，需结合源码区分。','']
    for name in summary:
        lines += ['## '+name,'', '源码版本：`'+summary[name]['head']+'`。','', '| 文件 | 创建点 | 标题/说明/自由布局 | 内容引用 | 原始成员访问 | 工厂调用 | 栈操作 | 类型 |','|---|---:|---|---:|---:|---:|---:|---|']
        for row in rows:
            if row['repo']!=name: continue
            c=row['counts']; kinds='/'.join(str(c.get(k,0)) for k in ['layout_title','layout_title_desc','layout_flexible'])
            lines.append(f"| {row['file']} | {c.get('create',0)} | {kinds} | {c.get('first_text',0)} | {c.get('raw_member',0)} | {c.get('factory',0)} | {c.get('stack',0)} | {'测试' if row['test'] else '源码'}；{', '.join(row['categories'])} |")
        lines.append('')
    lines += ['## 精确定位','', '每个命中的行号、源码片段、分类及文件 SHA-256 见 `call-inventory.json`。返回 tooltip 的工厂：',''] + ['- `'+f+'`' for f in factories]
    (output/'call-inventory.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
    print(json.dumps(summary,ensure_ascii=False,indent=2))

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--war3lib',type=Path,required=True)
    parser.add_argument('--xlimon',type=Path,required=True)
    parser.add_argument('--output',type=Path,required=True)
    args=parser.parse_args()
    scan([('War3Lib',args.war3lib,'Jass'),('Xlimon',args.xlimon,'edit')],args.output)
