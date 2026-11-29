"""Find candidate recordings on Freesound for the pod and incubator loops.
Searches each material twice, CC0 and CC BY, most downloaded first, and writes catalogue.json."""
import json, re, time, html, urllib.parse, subprocess

MATERIALS = {
    'egg': (['egg on table', 'egg place', 'egg tap', 'egg roll table', 'eggs carton', 'ceramic tap small'], 0.05, 10),
    'chow': (['wet dog food', 'cat food can', 'dog food scoop', 'kibble pour', 'pet food bowl', 'wet food squish'], 0.1, 15),
    'canister': (['metal canister place', 'can put down table', 'metal can handle', 'tin can set down', 'small metal object table'], 0.05, 8),
}
LICENCES = {'CC0': '"Creative Commons 0"', 'CC BY': '"Attribution"'}


def get(url):
    r = subprocess.run(['curl', '-s', '-L', '-m', '40', '-A', 'Mozilla/5.0', url], capture_output=True, text=True)
    return r.stdout


def parse(page, licence, material, query):
    out = []
    for m in re.finditer(r'<div\s+class="bw-player"(.*?)</div>', page, re.S):
        a = dict(re.findall(r'data-([a-z0-9-]+)="([^"]*)"', m.group(1)))
        if 'sound-id' not in a:
            continue
        tail = page[m.end():m.end() + 4000]
        rating = re.search(r'Average rating of ([0-9.]+)', tail)
        out.append(dict(id=int(a['sound-id']), user=html.unescape(a['username']), title=html.unescape(a.get('title', '')),
                        duration=float(a.get('duration', 0)), downloads=int(a.get('num-downloads', 0) or 0),
                        rating=float(rating.group(1)) if rating else None, licence=licence, material=material,
                        query=query, preview=a['mp3'].replace('-lq.mp3', '-hq.mp3'),
                        page=f"https://freesound.org/people/{urllib.parse.quote(a['username'])}/sounds/{a['sound-id']}/"))
    return out


cat = {}
for material, (queries, lo, hi) in MATERIALS.items():
    for q in queries:
        for lic, f in LICENCES.items():
            url = ('https://freesound.org/search/?q=' + urllib.parse.quote_plus(q) + '&f=' +
                   urllib.parse.quote_plus('license:' + f) + '&s=' + urllib.parse.quote_plus('Downloads (most first)'))
            for r in parse(get(url), lic, material, q):
                if lo <= r['duration'] <= hi and r['id'] not in cat:
                    cat[r['id']] = r
            time.sleep(0.7)  # be gentle with the site
    n = sum(1 for r in cat.values() if r['material'] == material)
    print(f'{material:10s} {n} candidates')
json.dump(list(cat.values()), open('catalogue6.json', 'w'), indent=1)
