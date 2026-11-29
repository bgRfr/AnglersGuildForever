#!/usr/bin/env python3
"""Builds a review page of every English text of the addon (French below), grouped by window."""
import json, re, sys

src = open('AnglersGuildForever/Locales/Locales.lua', encoding='utf-8').read()
a = src.index('local enUS = {'); b = src.index('local frFR = {')
blocks = {'en': src[a:b], 'fr': src[b:]}
PAT = re.compile(r'([A-Za-z0-9_]+) = "((?:[^"\\]|\\.)*)"')

def unesc(t): return t.replace('\\"', '"').replace('\\n', '\n').replace('\\\\', '\\')

data = {}
for lang, blk in blocks.items():
    d = {}
    for k, v in PAT.findall(blk):
        d.setdefault(k, unesc(v))
    m = re.search(r'HELP = \{(.*?)\n    \}', blk, re.S)
    if m:
        for i, line in enumerate(re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(1)), 1):
            d['HELP_%02d' % i] = unesc(line)
    data[lang] = d
order = [k for k, _ in PAT.findall(blocks['en'])]
order += [k for k in data['en'] if k.startswith('HELP_')]
seen = set(); keys = [k for k in order if not (k in seen or seen.add(k))]

GROUPS = [
    ('tutorial', 'Tutorial (first launch)', ['TUTO_']),
    ('options', 'Options window (6 tabs)', ['OPT_', 'LANG_', 'KEY_', 'BTN_', 'CORNER_', 'MMB_', 'SOON', 'BG_', 'PIC_']),
    ('data', 'Options · Data tab (spot list, sources)', ['DATA_', 'SL_', 'PREFILL_']),
    ('sharing', 'Options · Sharing tab', ['SYNC_', 'MKT_OPT']),
    ('journal', 'Fishing journal', ['J_', 'H_', 'T_']),
    ('market', 'Journal · Market calculation', ['MKT_', 'MONEY_', 'AGE_', 'CHEST_']),
    ('sheet', 'Spot sheet (loot of a circle)', ['SHEET_', 'REGION_', 'ZONE_LVL', 'STATUS_', 'FAM_', 'VALIDATED_', 'LAST_', 'NEVER_', 'POSSIBLE', 'APPROX', 'TRAVEL_', 'GO_', 'STOP_', 'WATER_']),
    ('search', 'Search window', ['SEARCH_']),
    ('panel', 'Fishing panel, layer button, sound', ['PANEL_', 'LS_', 'LAYER_', 'SOUND_']),
    ('menus', 'Map & minimap: menus, tooltips', ['M_', 'HINT_', 'SEVERAL_', 'ERASE_', 'BIND_', 'ADDON_']),
    ('keys', 'Fishing key window, lure choice', ['KEYPICK_', 'LURE_']),
    ('import', 'Import / export window', ['IE_']),
    ('chat', 'Chat messages and /os help', ['MSG_', 'DETECT_', 'ZONES_', 'HELP_', 'N_']),
]
out = {g[0]: {'title': g[1], 'items': []} for g in GROUPS}
out['other'] = {'title': 'Other texts', 'items': []}
for k in keys:
    gid = 'other'
    for g in GROUPS:
        if any(k.startswith(p) for p in g[2]):
            gid = g[0]; break
    out[gid]['items'].append({'k': k, 'en': data['en'].get(k, ''), 'fr': data['fr'].get(k, '')})
order_ids = [g[0] for g in GROUPS] + ['other']
payload = [dict(id=i, **out[i]) for i in order_ids if out[i]['items']]
json.dump(payload, open(sys.argv[1], 'w', encoding='utf-8'), ensure_ascii=False)
print(sum(len(g['items']) for g in payload), 'texts in', len(payload), 'groups')
