import argparse, json, urllib.request, xml.etree.ElementTree as ET

def load_key(xml_path: str) -> str:
    return ET.parse(xml_path).getroot().findtext('ApiKey', '').strip()

def get_json(url: str, key: str):
    req = urllib.request.Request(url, headers={'X-Api-Key': key})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.loads(r.read().decode('utf-8', errors='replace'))

def check_arr(name: str, base_url: str, key: str) -> bool:
    ok = True
    dps = get_json(f'{base_url}/api/v3/delayprofile', key)
    dp1 = next((d for d in dps if d.get('id') == 1), None)
    if not dp1 or dp1.get('enableUsenet') is not False or dp1.get('enableTorrent') is not True:
        print(f'[{name}] FAIL delay profile 1: {dp1}')
        ok = False
    idxs = get_json(f'{base_url}/api/v3/indexer', key)
    auto_names = [i['name'] for i in idxs if i.get('enableAutomaticSearch')]
    print(f'[{name}] auto_search={auto_names}')
    if not auto_names:
        ok = False
    return ok

def main():
    p = argparse.ArgumentParser()
    p.add_argument('--radarr-url', default='http://127.0.0.1:7878')
    p.add_argument('--radarr-xml', required=True)
    p.add_argument('--sonarr-url', default='http://127.0.0.1:8989')
    p.add_argument('--sonarr-xml', required=True)
    args = p.parse_args()
    ok = check_arr('radarr', args.radarr_url, load_key(args.radarr_xml))
    ok = check_arr('sonarr', args.sonarr_url, load_key(args.sonarr_xml)) and ok
    raise SystemExit(0 if ok else 1)

if __name__ == '__main__':
    main()
