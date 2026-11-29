#!/usr/bin/env python3
"""Upload the release ZIP of Titan Approx DPS to its CurseForge project.

    python3 tools/curseforge_upload.py plan --game-version 17053           # what would be uploaded (no network write)
    python3 tools/curseforge_upload.py upload --apply --game-version 17053

The ZIP is dist/TitanApproxDPS-<version>.zip from tools/package.py (the same file as the GitHub release asset) and the
file changelog is release-notes/ref-v<version>.md. The author upload token (CF_UPLOAD_TOKEN) is read from
../curseforge/.env and never printed. Every sent file is recorded in ../curseforge/ref-uploaded-files.json, because a
file under review is not visible in the API: a file in the ledger is never sent again.
"""
import argparse
import json
import re
import sys
import urllib.error
import urllib.request
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
API = 'https://wow.curseforge.com/api'
ENV = ROOT.parent / 'curseforge' / '.env'
LEDGER = ROOT.parent / 'curseforge' / 'ref-uploaded-files.json'
FOLDER = 'TitanApproxDPS'
PROJECT = 1811140
TITLE = 'Titan Approx DPS'


def token():
    for line in ENV.read_text().splitlines():
        match = re.match(r'^\s*CF_UPLOAD_TOKEN\s*=\s*(.*?)\s*$', line)
        if match:
            return match.group(1).strip('\'"')
    raise SystemExit('CF_UPLOAD_TOKEN is not in ' + str(ENV))


def request(path, data=None, headers=None):
    req = urllib.request.Request(API + path, data=data, headers={'X-Api-Token': token(), **(headers or {})})
    try:
        with urllib.request.urlopen(req, timeout=120) as reply:
            return json.loads(reply.read().decode() or 'null')
    except urllib.error.HTTPError as error:
        raise SystemExit('HTTP %s from %s: %s' % (error.code, path, error.read().decode(errors='replace')[:400]))


def already_sent(ledger, project, name):
    try:
        return name in json.loads(ledger.read_text()).get(str(project), {})
    except (OSError, ValueError):
        return False


def record_sent(ledger, project, name, file_id):
    try:
        data = json.loads(ledger.read_text())
    except (OSError, ValueError):
        data = {}
    data.setdefault(str(project), {})[name] = file_id
    ledger.write_text(json.dumps(data, indent=2, sort_keys=True) + '\n')


def version(root=ROOT):
    match = re.search(r'^## Version:\s*(\S+)', (root / FOLDER / (FOLDER + '.toc')).read_text(), re.M)
    if not match:
        raise SystemExit('No version in the manifest')
    return match.group(1)


def changelog(release, root=ROOT):
    path = root / 'release-notes' / ('ref-v%s.md' % release)
    if not path.exists():
        raise SystemExit('Missing release notes: ' + str(path))
    return path.read_text()


def multipart(metadata, path):
    boundary = uuid.uuid4().hex
    parts = [
        b'--' + boundary.encode() + b'\r\nContent-Disposition: form-data; name="metadata"\r\n\r\n'
        + json.dumps(metadata).encode() + b'\r\n',
        b'--' + boundary.encode() + b'\r\nContent-Disposition: form-data; name="file"; filename="' + path.name.encode()
        + b'"\r\nContent-Type: application/zip\r\n\r\n' + path.read_bytes() + b'\r\n',
        b'--' + boundary.encode() + b'--\r\n',
    ]
    return b''.join(parts), 'multipart/form-data; boundary=' + boundary


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('command', choices=('plan', 'upload'))
    parser.add_argument('--game-version', type=int, action='append', required=True)
    parser.add_argument('--release-type', default='release', choices=('alpha', 'beta', 'release'))
    parser.add_argument('--release-dir', type=Path, default=ROOT / 'dist')
    parser.add_argument('--apply', action='store_true')
    args = parser.parse_args()
    release = version()
    path = args.release_dir / ('%s-%s.zip' % (FOLDER, release))
    if not path.exists():
        raise SystemExit('Missing %s: run tools/package.py first' % path)
    meta = {'changelog': changelog(release), 'changelogType': 'markdown', 'displayName': '%s %s' % (TITLE, release),
            'gameVersions': args.game_version, 'releaseType': args.release_type}
    print('%s -> project %d: %s, %d bytes, %s' % (FOLDER, PROJECT, path.name, path.stat().st_size, args.release_type))
    if args.command == 'upload' and args.apply:
        if already_sent(LEDGER, PROJECT, path.name):
            print('   skipped: this file was already sent (see ref-uploaded-files.json in the curseforge folder)')
            return
        body, content_type = multipart(meta, path)
        reply = request('/projects/%d/upload-file' % PROJECT, body, {'Content-Type': content_type})
        file_id = reply.get('id') if isinstance(reply, dict) else reply
        record_sent(LEDGER, PROJECT, path.name, file_id)
        print('   uploaded, file id', file_id)
    else:
        print('Nothing was uploaded: use upload --apply.')


if __name__ == '__main__':
    sys.exit(main())
