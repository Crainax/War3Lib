"""Check Real getter geometry and behavior; retain failed capability checks separately."""
import argparse
import json
from pathlib import Path
import re

parser = argparse.ArgumentParser()
parser.add_argument('logs', nargs='+', type=Path)
parser.add_argument('--output', required=True, type=Path)
args = parser.parse_args()
result = {}
tolerance = 0.00001

def near(a, b):
    return abs(a-b) < tolerance

for path in args.logs:
    text = path.read_text(encoding='utf-8-sig', errors='replace').replace('\x00', '')
    assert '[UT_DONE] tooltip_metrics' in text, path
    assert not re.search(r'FAIL:|\[UT_FAIL\]', text), path
    rows = []
    for line in text.splitlines():
        if '[TIP_REAL] ' not in line:
            continue
        pairs = dict(re.findall(r'(\w+)=([^\s]+)', line.split('[TIP_REAL] ', 1)[1]))
        rows.append({k: v if k in ('case', 'moment') else float(v) for k, v in pairs.items()})
    index = {(r['round'], r['case'], r['moment']): r for r in rows}
    assert len(rows) == len(index) == 72, (path, len(rows))
    cases = {r['case']: r for r in rows if r['round'] == 0 and r['moment'] == 'after_350ms'}
    dimensions = [k for k in rows[0] if k.endswith(('_w', '_h'))]
    delayed = [r for r in rows if r["moment"] == "after_350ms"]
    checks = {}
    checks['all_dimensions_positive'] = all(r[k] > 0.00001 for r in delayed for k in dimensions)
    checks['fixed_frame_dimensions'] = all(near(r['control_w'], .13 + .01*r['round']) and near(r['control_h'], .07 + .001*list(cases).index(r['case'])) for r in delayed)
    for prefix in ('text', 'raw', 'title_body'):
        checks[prefix+'_longer_english_wider'] = cases['ascii_long'][prefix+'_w'] > cases['ascii_short'][prefix+'_w']
        checks[prefix+'_longer_chinese_wider'] = cases['cjk_long'][prefix+'_w'] > cases['cjk_short'][prefix+'_w']
        checks[prefix+'_multiline_taller'] = cases['explicit_multiline'][prefix+'_h'] > cases['cjk_short'][prefix+'_h']
        checks[prefix+'_larger_font_grows'] = all(cases['large_font'][prefix+'_'+a] > cases['cjk_long'][prefix+'_'+a] for a in ('w', 'h'))
        checks[prefix+'_restores_short'] = all(near(cases['restored_short'][prefix+'_'+a], cases['ascii_short'][prefix+'_'+a]) for a in ('w', 'h'))
    for prefix in ('text', 'raw', 'card_body'):
        checks[prefix+'_narrow_wrap_taller'] = cases['wrap_narrow'][prefix+'_h'] > cases['wrap_wide'][prefix+'_h']
        checks[prefix+'_configured_wrap_width'] = near(cases['wrap_narrow'][prefix+'_w'], .08) and near(cases['wrap_wide'][prefix+'_w'], .2)
    for prefix in ('text', 'raw'):
        checks[prefix+'_hidden_same_as_visible'] = all(near(cases['hidden_wrap'][prefix+'_'+a], cases['wrap_narrow'][prefix+'_'+a]) for a in ('w', 'h'))
        checks[prefix+'_fixed_size'] = near(cases['fixed_text_control'][prefix+'_w'], .2) and near(cases['fixed_text_control'][prefix+'_h'], .06)
    geometry_errors = {
        'box_padding': max(abs(r['box_'+a]-r['text_'+a]-.02) for r in delayed for a in ('w','h')),
        'proxy_padding': max(abs(r['proxy_'+a]-r['raw_'+a]-.02) for r in delayed for a in ('w','h')),
        'title_padding': max(abs(r['title_'+a]-r['title_body_'+a]-.02) for r in delayed for a in ('w','h')),
        'card_width_padding': max(abs(r['card_w']-r['card_body_w']-.02*r['resize_rate']) for r in delayed),
        'card_height_sum': max(abs(r['card_h']-r['card_body_h']-r['card_title_h']-.025) for r in delayed),
    }
    checks.update({k: v < tolerance for k,v in geometry_errors.items()})
    stable_keys = [k for k in dimensions if not k.startswith('control_')]
    timing = {moment: max(abs(r[k]-index[(r['round'],r['case'],'after_350ms')][k]) for r in rows if r['moment']==moment for k in stable_keys) for moment in ('immediate','after_50ms')}
    repeat_error = max(abs(r[k]-index[(1,r['case'],r['moment'])][k]) for r in delayed if r['round']==0 for k in stable_keys)
    checks['immediate_matches_delayed'] = timing['immediate'] < tolerance
    checks['50ms_matches_350ms'] = timing['after_50ms'] < tolerance
    checks['repeat_round_stable'] = repeat_error < tolerance
    result[path.name] = {'rows':rows, 'cases_after_350ms':cases, 'checks':checks, 'geometry_max_errors':geometry_errors, 'timing_max_errors':timing, 'repeat_max_error':repeat_error, 'summary':re.findall(r'\[TIP_METRIC_SUMMARY\].*',text)}
    print(path.name, 'checks',sum(checks.values()),'/',len(checks), 'failed', [k for k,v in checks.items() if not v])
    for name in ('ascii_short','ascii_long','explicit_multiline','wrap_wide','wrap_narrow','fixed_text_control','hidden_wrap'):
        print(name, json.dumps(cases[name],ensure_ascii=False))
if len(result)==2:
    clients = list(result.values())
    delta = max(abs(a[k]-b[k]) for a,b in zip(clients[0]['rows'],clients[1]['rows']) for k in dimensions)
    result['cross_client_max_error'] = delta
    print('cross_client_max_error',delta)
args.output.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
