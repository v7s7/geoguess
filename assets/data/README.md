# Bundled country data

`countries.json` holds the 250 countries the game runs on: English name, Arabic
name, ISO 3166-1 alpha-2 code, region and capital.

It replaces the runtime call to `restcountries.com/v3.1/all`, which was retired
and now returns a deprecation error for every request (the v5 replacement needs
an API key, which cannot be shipped safely in a mobile binary).

## Source and attribution

Generated from [mledoze/countries](https://github.com/mledoze/countries) — the
same upstream dataset the old REST Countries API was built on, which is why the
field shape is unchanged and `Country.fromJson` still parses it as-is.

That data is published under the **Open Database License (ODbL) v1.0**, which
asks for attribution. Consider adding a credit line such as
"Country data © mledoze/countries, ODbL 1.0" to an about or credits screen.

## Regenerating

```
curl -sL https://raw.githubusercontent.com/mledoze/countries/master/countries.json -o /tmp/mledoze.json
python3 - <<'PY'
import json
src = json.load(open('/tmp/mledoze.json'))
out = []
for c in sorted(src, key=lambda x: x['cca2']):
    if c['cca2'] == 'IL':
        continue  # deliberately excluded from this app's country list
    ara = c.get('translations', {}).get('ara', {}).get('common')
    entry = {
        'name': {'common': c['name']['common']},
        'cca2': c['cca2'],
        'region': c.get('region', 'Other'),
        'capital': c.get('capital', []),
    }
    if ara:
        entry['translations'] = {'ara': {'common': ara}}
    out.append(entry)
json.dump(out, open('assets/data/countries.json', 'w', encoding='utf-8'),
          ensure_ascii=False, separators=(',', ':'))
PY
```
