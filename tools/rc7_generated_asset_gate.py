#!/usr/bin/env python3
"""Fail closed before candidate distribution if packed media differs from reviewed source.

The review is a source-provenance record, not inference from a hash. PCK inventory
must be generated independently from the exact candidate ZIP first.
"""
import argparse
import csv
import hashlib
import json
import zipfile
from pathlib import Path


def digest_file(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive', type=Path)
    parser.add_argument('inventory', type=Path)
    parser.add_argument('review', type=Path)
    parser.add_argument('--receipt', type=Path, required=True)
    args = parser.parse_args()
    review = json.loads(args.review.read_text(encoding='utf-8'))
    summary = json.loads((args.inventory / 'summary.json').read_text(encoding='utf-8'))
    with (args.inventory / 'imports.csv').open(encoding='utf-8', newline='') as stream:
        rows = list(csv.DictReader(stream))
    media = [(r['source'], r['source_sha256']) for r in rows]
    if len(set(p for p, _ in media)) != len(media):
        raise ValueError('Duplicate packed imports')
    manifest = ''.join(f'{path}\t{sha}\n' for path, sha in sorted(media)).encode()
    with zipfile.ZipFile(args.archive) as z:
        build = json.loads(z.read('Build.json'))
        component_hashes_ok = (hashlib.sha256(z.read('ProjectStarfall.pck')).hexdigest() == build['pack_sha256']
                               and hashlib.sha256(z.read('ProjectStarfall.exe')).hexdigest() == build['exe_sha256'])
        notices_ok = all(hashlib.sha256(z.read(n)).hexdigest() == h for n, h in summary['notice_file_sha256'].items())
    checks = {
        'exact_native_build_receipt': build == summary['build'] and build['native_windows_entry_verified'] and build['isolated_export_entry_verified'],
        'exact_archive_components': component_hashes_ok,
        'exact_engine_notice_hashes': notices_ok,
        'exact_reviewed_import_count': len(media) == review['import_count'] == summary['imports'],
        'exact_reviewed_asset_fingerprint': hashlib.sha256(manifest).hexdigest() == review['manifest_sha256'],
        'candidate_archive_matches_inventory': digest_file(args.archive) == summary['archive_sha256'],
        'engine_notices_in_inventory': set(summary['notice_file_sha256']) == {'Godot-LICENSE.txt', 'Godot-COPYRIGHT.txt', 'Credits.txt'},
        'all_source_families_reviewed': set(summary['source_families']) == set(review['families']),
    }
    if not all(checks.values()):
        raise ValueError('Generated-only asset gate failed: ' + json.dumps(checks))
    result = {'checks': checks, 'archive_sha256': summary['archive_sha256'],
              'commit': summary['build']['commit'], 'game_tree': summary['build']['game_tree'],
              'pck_sha256': summary['build']['pack_sha256'], 'source_review_sha256': digest_file(args.review),
              'manifest_sha256': review['manifest_sha256'], 'imports': len(media),
              'review_scope': 'Original project-created media and derivatives; engine dependency notices separately bundled.'}
    args.receipt.write_text(json.dumps(result, indent=2) + '\n', encoding='utf-8')
    print('Generated-only exact-archive asset gate PASS:', result['archive_sha256'])


if __name__ == '__main__':
    main()
