"""Validate complete probe logs and retain numeric metrics, independently from runner PASS."""
import argparse
import json
from pathlib import Path
import re

parser=argparse.ArgumentParser()
parser.add_argument('logs',nargs='+',type=Path)
parser.add_argument('--output',required=True,type=Path)
args=parser.parse_args()
result={}
for path in args.logs:
    text=path.read_text(encoding='utf-8-sig',errors='replace').replace('\x00','')
    rows=[]
    for line in text.splitlines():
        if '[TIP_METRIC] ' not in line: continue
        pairs=dict(re.findall(r'(\w+)=([^\s]+)',line.split('[TIP_METRIC] ',1)[1]))
        for key in list(pairs):
            if key not in ('case','moment'): pairs[key]=float(pairs[key])
        rows.append(pairs)
    assert '[UT_DONE] tooltip_metrics' in text, f'incomplete: {path}'
    assert not re.search(r'FAIL:|\[UT_FAIL\]',text), f'assertion failure: {path}'
    assert len(rows)==72, (path,len(rows))
    assert len({(r['round'],r['case'],r['moment']) for r in rows})==72
    stable=[r for r in rows if r['round']==0 and r['moment']=='after_350ms']
    by_case={r['case']:r for r in stable}
    measurements={}
    for key in ('text_w','text_h','box_w','box_h','raw_w','raw_h','proxy_w','proxy_h','card_body_w','card_body_h','card_w','card_h'):
        measurements[key]={
            'short':by_case['ascii_short'][key],
            'long':by_case['ascii_long'][key],
            'multiline':by_case['explicit_multiline'][key],
            'wide':by_case['wrap_wide'][key],
            'narrow':by_case['wrap_narrow'][key],
            'fixed':by_case['fixed_text_control'][key],
            'stable_across_rounds':all(abs(r[key]-next(q[key] for q in rows if q['round']==1 and q['case']==r['case'] and q['moment']==r['moment']))<0.00001 for r in rows if r['round']==0),
            'immediate_matches_delayed':all(abs(r[key]-next(q[key] for q in rows if q['round']==r['round'] and q['case']==r['case'] and q['moment']=='after_350ms'))<0.00001 for r in rows if r['moment']=='immediate'),
        }
    result[path.name]={'rows':rows,'metrics':measurements,'summary':re.findall(r'\[TIP_METRIC_SUMMARY\].*',text),'assertions_passed':len(re.findall(r'PASS: tooltip_metrics',text))-1}
args.output.parent.mkdir(parents=True,exist_ok=True)
args.output.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
for file, data in result.items():
    print(file,json.dumps(data['metrics'],ensure_ascii=False))
