#!/usr/bin/env python3
"""Local BAZSET MRA qualification and exact-package check. No downloads or uploads."""
import argparse
import hashlib
import json
import re
import subprocess
import tempfile
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path


def digest(path):
    h = hashlib.sha256()
    with path.open('rb') as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b''):
            h.update(chunk)
    return h.hexdigest()


def describe(mra):
    root = ET.parse(mra).getroot()
    if root.tag != 'misterromdescription':
        raise ValueError(f'{mra}: not a conventional MRA root')
    if not root.findtext('setname'):
        raise ValueError(f'{mra}: missing setname')
    roms = root.findall('rom')
    if not any(r.get('index') == '0' for r in roms):
        raise ValueError(f'{mra}: missing ROM index 0')
    for rom in roms:
        for part in rom.iter('part'):
            if part.get('name') and not re.fullmatch(r'[0-9a-fA-F]{8}', part.get('crc', '')):
                raise ValueError(f'{mra}: source chip without CRC: {part.get("name")}')
    return root


def require_match(path, size, sha, label):
    if not path.is_file():
        raise ValueError(f'{label}: output missing')
    if path.stat().st_size != size:
        raise ValueError(f'{label}: expected {size} bytes, got {path.stat().st_size}')
    if digest(path) != sha:
        raise ValueError(f'{label}: SHA-256 mismatch')


def qualify(args):
    root = describe(args.mra)
    sha = args.expected_sha256.lower()
    if not re.fullmatch(r'[0-9a-f]{64}', sha):
        raise ValueError('Expected SHA-256 must be 64 hexadecimal digits')
    if not args.rom_dir.is_dir() or args.expected_size <= 0:
        raise ValueError('A local ROM directory and positive expected size are required')
    require_match(args.builder_output, args.expected_size, sha, 'existing Windows/qualified builder output')
    if len(root.findall('rom')) != 1 or root.find('rom').get('index') != '0':
        raise ValueError('Multi-slot MRA output needs separate explicit qualification for each output; this command handles one output only.')
    # Do not trust exit status alone: some standalone tools silently fall back by
    # name on CRC mismatch or emit partial output. Validate exact size and SHA.
    with tempfile.TemporaryDirectory(prefix='bazset-mra-') as tmp:
        output = Path(tmp) / 'qualification.rom'
        subprocess.run([args.mra_tool, '-z', str(args.rom_dir.resolve()), '-O', tmp,
                        '-o', output.name, str(args.mra.resolve())], check=True)
        require_match(output, args.expected_size, sha, 'standalone MRA output')
        with output.open('rb') as actual, args.builder_output.open('rb') as expected:
            while True:
                a, b = actual.read(1024 * 1024), expected.read(1024 * 1024)
                if a != b:
                    raise ValueError('Byte-for-byte comparison failed')
                if not a:
                    break
    print(json.dumps({'setname': root.findtext('setname'), 'mra_file_sha256': digest(args.mra),
                      'output_size': args.expected_size, 'output_sha256': sha,
                      'real_local_builder_parity': 'pass'}, indent=2))


def package(args):
    source = args.mra_dir
    if not (source / 'README.md').is_file():
        raise ValueError('Missing mra/README.md (required even for unsupported cores)')
    files = {f'mra/{p.relative_to(source).as_posix()}': p for p in source.rglob('*') if p.is_file()}
    count = 0
    for name, path in files.items():
        if path.suffix.lower() == '.mra':
            describe(path)
            count += 1
        elif path.suffix.lower() not in {'.md', '.json', '.txt', '.py'}:
            raise ValueError(f'{name}: not a recipe, text guide, metadata or audited verifier source')
    with zipfile.ZipFile(args.zip) as archive:
        members = archive.namelist()
        if len(members) != len(set(members)):
            raise ValueError('ZIP contains duplicate members')
        if archive.testzip() is not None:
            raise ValueError('ZIP CRC test failed')
        actual = {name for name in members if name.startswith('mra/') and not name.endswith('/')}
        if actual != set(files):
            raise ValueError(f'mra/ archive inventory mismatch: missing {set(files)-actual}; extra {actual-set(files)}')
        for name, path in files.items():
            if archive.read(name) != path.read_bytes():
                raise ValueError(f'mra/ archive source mismatch: {name}')
    print(f'PASS: {count} MRA recipe(s), {len(files)} exact text files in package; ROM parity requires separate receipts.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest='command', required=True)
    p = sub.add_parser('qualify', help='Compare real local builder output with independent MRA converter')
    p.add_argument('--mra', type=Path, required=True)
    p.add_argument('--rom-dir', type=Path, required=True)
    p.add_argument('--builder-output', type=Path, required=True)
    p.add_argument('--expected-size', type=int, required=True)
    p.add_argument('--expected-sha256', required=True)
    p.add_argument('--mra-tool', default='mra')
    p = sub.add_parser('package', help='Check exact source/ZIP MRA files; does not certify ROM parity')
    p.add_argument('--zip', type=Path, required=True)
    p.add_argument('--mra-dir', type=Path, required=True)
    args = parser.parse_args()
    try:
        (qualify if args.command == 'qualify' else package)(args)
    except (ValueError, OSError, ET.ParseError, subprocess.CalledProcessError, zipfile.BadZipFile) as e:
        parser.exit(1, f'FAIL: {e}\n')


if __name__ == '__main__':
    main()
