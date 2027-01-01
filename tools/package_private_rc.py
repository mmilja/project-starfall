"""Build/verify the private Core candidate without altering the public project."""
import argparse
import hashlib
import io
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import urllib.request
import zipfile
if __package__:
    from .staged_import_retry import run_staged_import
    from .packaging_timing import PackagingTiming
else:
    from staged_import_retry import run_staged_import
    from packaging_timing import PackagingTiming

ROOT = Path(__file__).resolve().parents[1]
VERSION = '4.7.2'
ENTRY = 'res://rc/private_core_entry.tscn'
MARKER = 'R01 actual private Core entry Tier3 cap20 shield3 Classic return failures=0'
PAGE_MARKER = 'R02 console pages and scale/focus 100-175 passed'
FIT_MARKER = 'R03 actual fitting preview six primaries and all secondary/utility art plus preserved draft passed'
SETTINGS_MARKER = 'R04 settings four pages, private rebind, audio persistence, scale focus passed'
DISPLAY_MARKER = 'R04 native display preview and revert passed'
HUD_MARKER = 'R05 actual collected pickups, shield absorb, tier loss, fatal and compact HUD passed'
PRACTICE_MARKER = 'R06 flat keyboard and mouse practice, visible emitter actual shield shot and Extras return passed'
LAB_MARKER = 'R07 Test Lab actual 13 routes, fresh retry, boss clear and zero bank passed'
LAB_BOSS_MARKER = 'R07 boss-only actual 13 terminal entries and fatal no bank passed'
TIER_MARKER = 'R12 actual fitting tier control and preview-only authority passed'
INTEGRATED_MARKER = 'R32 actual integrated private entry and thirteen expanded Lab routes passed'
FULL_MODES_MARKER = 'R37 actual four modes 24 full routes and 24 bosses zero bank passed'
FINAL_PACING_MARKER = 'R38 actual final paced Expert and Expert Bullet Lab source verified'
STRATEGY_MARKER = 'S19a actual strategic default and 24 current Lab sources, 24 bosses zero bank passed'
TITLE_VERSION_MARKER = 'A22 actual visible RC5 title build label passed'
# PrivateScope authenticates this established diagnostic namespace.
DIAGNOSTIC_APP_NAME = 'Project Starfall RC2'
SENTINEL = b'ordinary-profile-do-not-change'

# Preserve every existing source/packed verifier marker and independently
# bind the actual 24 full-scene entries that the verifier already emits.
# The same game script implements both native paths. This validates receipts,
# not a replacement simulation, fixture or proof.
VERIFICATION_MARKERS = (
    MARKER, PAGE_MARKER, FIT_MARKER, SETTINGS_MARKER, HUD_MARKER,
    PRACTICE_MARKER, LAB_MARKER, LAB_BOSS_MARKER, TIER_MARKER,
    INTEGRATED_MARKER, FULL_MODES_MARKER, FINAL_PACING_MARKER,
    STRATEGY_MARKER, TITLE_VERSION_MARKER,
)
FULL_LAB_ENTRY_PREFIX = 'R37 full Lab entry '
BOSS_MATRIX_MARKER = 'R46c actual 24 boss routes compact salvage and secondary readout passed'


def validate_verification_report(report, headless):
    lines = report.splitlines()
    markers = VERIFICATION_MARKERS + (BOSS_MATRIX_MARKER,) + (() if headless else (DISPLAY_MARKER,))
    for marker in markers:
        if lines.count(marker) != 1:
            raise RuntimeError('Missing or repeated exact private verification marker: ' + marker)
    expected_routes = [f'{FULL_LAB_ENTRY_PREFIX}{mode}/{route}'
                       for mode in range(4) for route in range(6)]
    actual_routes = [line for line in lines if line.startswith(FULL_LAB_ENTRY_PREFIX)]
    if actual_routes != expected_routes or not (
            lines.index(PRACTICE_MARKER) < lines.index(expected_routes[0])
            < lines.index(expected_routes[-1]) < lines.index(BOSS_MATRIX_MARKER) < lines.index(FULL_MODES_MARKER)):
        raise RuntimeError('Incomplete, stale or reordered actual private Lab route markers')
    # Match the existing Windows error guard elsewhere in full qualification.
    # An explicitly tolerated Godot resource-at-exit warning is not a
    # successful proof by itself; all actual assertions still must be present.
    if 'SCRIPT ERROR:' in report or any(
            line.startswith('ERROR:') and not re.fullmatch(r'ERROR: [0-9]+ resources still in use at exit(?: \(run with --verbose for details\))?\.?', line)
            for line in lines):
        raise RuntimeError('Unexpected private verification source error: ' + report[-4000:])


def digest(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


PRIVATE_ARCHIVE_MEMBERS = frozenset((
    'ProjectStarfall.exe', 'ProjectStarfall.pck', 'Build.json', 'Readme.txt',
    'Credits.txt', 'Godot-LICENSE.txt', 'Godot-COPYRIGHT.txt',
))


def _flat_private_member(name):
    return (isinstance(name, str) and bool(name) and name not in ('.', '..')
            and not any(ch in name for ch in ('/', '\\', ':', '\x00'))
            and Path(name).name == name)


def staged_archive_inventory(dist, proof):
    # The native archive is created from this exact flat, private stage.
    # Preserve the original pre-archive pack/exe hashes and additionally
    # bind each small generated or engine notice/manifest file.
    paths = {path.name: path for path in dist.iterdir()}
    if not PRIVATE_ARCHIVE_MEMBERS <= paths.keys() or any(
            not _flat_private_member(name) or not path.is_file() or path.is_symlink()
            for name, path in paths.items()):
        raise RuntimeError('Unexpected private staged archive inventory')
    if json.loads(paths['Build.json'].read_text(encoding='utf-8')) != proof:
        raise RuntimeError('Private staged Build.json differs from exact proof')
    return {
        name: (path.stat().st_size,
               proof['pack_sha256'] if name == 'ProjectStarfall.pck' else
               proof['exe_sha256'] if name == 'ProjectStarfall.exe' else digest(path))
        for name, path in paths.items()
    }


def extract_verified_private_archive(archive, extracted, expected):
    # ZIP extraction reads every regular member to EOF and verifies its
    # internal CRC. Read only once instead of testzip then extractall.
    # Independently reread every written file's SHA from disk, including the
    # two original component hashes and all five exact manifest/notice files.
    if (not PRIVATE_ARCHIVE_MEMBERS <= expected.keys() or not all(_flat_private_member(name) for name in expected)
            or not extracted.is_dir()
            or extracted.is_symlink() or any(extracted.iterdir())):
        raise RuntimeError('Wrong private archive inventory or nonempty extraction')
    with zipfile.ZipFile(archive) as z:
        members = z.infolist()
        names = [m.filename for m in members]
        if len(names) != len(expected) or set(names) != set(expected) or any(
                m.is_dir() or m.file_size != expected[m.filename][0]
                for m in members):
            raise RuntimeError('Missing, duplicate or unexpected private archive member')
        for member in members:
            name = member.filename  # one of the exact flat staged names
            output = extracted / name
            with z.open(member) as source, output.open('xb') as destination:
                shutil.copyfileobj(source, destination, length=1024 * 1024)
            if output.stat().st_size != expected[name][0] or digest(output) != expected[name][1]:
                raise RuntimeError('Private extracted archive member differs: ' + name)


def verify_copied_private_pack(pack, expected_sha):
    if digest(pack) != expected_sha:
        raise RuntimeError('Copied private matching-editor pack differs')


def git(*args):
    return subprocess.check_output(['git', *args], cwd=ROOT, text=True).strip()


def run(cmd, **kwargs):
    return subprocess.run([str(x) for x in cmd], check=True, timeout=kwargs.pop("timeout", 300), **kwargs)


def overlay(stage, commit):
    path = stage / 'project.godot'
    text = path.read_text(encoding='utf-8')
    old = 'config/name="Project Starfall"\nrun/main_scene="res://rc/core_entry.tscn"\nconfig/version="RC5"'
    assert text.count(old) == 1, 'Unexpected ordinary project entry'
    # The diagnostic app name is a save-isolation identity, not its release label.
    text = text.replace(old, f'config/name="{DIAGNOSTIC_APP_NAME}"\nconfig/version="RC5-private-{commit[:7]}"\nrun/main_scene="{ENTRY}"')
    path.write_text(text, encoding='utf-8')
    presets = stage / 'export_presets.cfg'
    text = presets.read_text(encoding='utf-8')
    assert text.count('custom_features=""') == 1
    presets.write_text(text.replace('custom_features=""', 'custom_features="starfall_private_rc"'), encoding='utf-8')


def verify_entry(command, profile_root, log, cwd, editor, verify_mode, headless=True):
    profile_root.mkdir(parents=True, exist_ok=True)
    env = os.environ.copy()
    env.update(APPDATA=str(profile_root), XDG_DATA_HOME=str(profile_root))
    godot = profile_root / ('Godot' if os.name == 'nt' else 'godot') / 'app_userdata'
    ordinary = godot / 'Project Starfall' / 'profile.save'
    ordinary.parent.mkdir(parents=True, exist_ok=True)
    ordinary.write_bytes(SENTINEL)
    # Use the same deterministic verification clock and audio backend as the
    # ordinary native candidate checker. Private verification checks settings
    # persistence, not host audio hardware; graphical display remains native.
    # Normal player launch and display/audio settings are unchanged.
    started = time.perf_counter()
    result = run([*command, *(['--headless'] if headless else []),
                  *(['--audio-driver', 'Dummy', '--fixed-fps', '60'] if verify_mode else []),
                  '--log-file', log, *(['--', '--verify-private-rc'] if verify_mode else [])],
                 cwd=cwd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=None if verify_mode else 600)
    report = log.read_text(encoding='utf-8', errors='replace') if log.exists() else result.stdout
    if verify_mode:
        validate_verification_report(report, headless)
        if not headless:
            print(DISPLAY_MARKER)
        print(SETTINGS_MARKER)
        print(HUD_MARKER)
        print(PRACTICE_MARKER)
        print(LAB_MARKER)
        print(LAB_BOSS_MARKER)
        print(PAGE_MARKER)
        print(FIT_MARKER)
        print(TIER_MARKER)
        print(INTEGRATED_MARKER)
        print(FULL_MODES_MARKER)
        print(FINAL_PACING_MARKER)
        print(STRATEGY_MARKER)
        print(TITLE_VERSION_MARKER)
    assert ordinary.read_bytes() == SENTINEL, 'Ordinary profile changed'
    if editor:
        assert (ordinary.parent / 'private_core_editor/settings.save').is_file()
        assert (ordinary.parent / 'c16-probe/rc2-editor/human-session.save').is_file()
    else:
        private = godot / DIAGNOSTIC_APP_NAME
        assert (private / 'private_core/settings.save').is_file()
        assert (private / 'c16-probe/rc2/human-session.save').is_file()
    if verify_mode:
        phase = 'source' if editor else 'pack'
        print(f"CI private deterministic verification {phase} seconds={time.perf_counter() - started:.3f} failures=0", flush=True)
        print(f"CI private deterministic verification {phase} passed", flush=True)
    return report


def package(godot, output, pack_only, verify, verify_phase='both'):
    if verify_phase not in ('both', 'source', 'pack') or (verify_phase != 'both' and not verify):
        raise ValueError('A split verification phase requires --verify')
    source_verify = verify and verify_phase in ('both', 'source')
    pack_verify = verify and verify_phase in ('both', 'pack')
    version = subprocess.check_output([godot, '--version'], text=True).strip()
    if not version.startswith(f'{VERSION}.stable'):
        raise ValueError(f'Use Godot {VERSION} stable, found {version}')
    commit, tree = git('rev-parse', 'HEAD'), git('rev-parse', 'HEAD^{tree}')
    output.mkdir(parents=True, exist_ok=True)
    identity = {'commit':commit,'tree':tree,'engine':version,'pack_only':pack_only}
    if os.getenv('STARFALL_PACKAGE_TIMINGS') == '1':
        identity['game_tree'] = git('rev-parse','HEAD:game')
    timer = PackagingTiming('private_'+verify_phase, identity)
    with tempfile.TemporaryDirectory(prefix='starfall-private-rc-') as name:
        work = Path(name)
        with zipfile.ZipFile(io.BytesIO(subprocess.check_output(['git','archive','--format=zip','HEAD','game'],cwd=ROOT))) as z:
            z.extractall(work)
        timer.mark('archive_and_extract')
        stage = work / 'game'
        args = [godot, '--headless', '--path', stage]
        # Import exact committed project before the source/editor entry test.
        run_staged_import(lambda: run([*args, '--editor','--import','--quit']), stage, work)
        timer.mark('ordinary_import')
        if source_verify:
            report = verify_entry([godot, '--path', stage, ENTRY], work / 'editor-data', work / 'editor.log', work, True, True)
            print('R01 source editor entry and ordinary save isolation passed')
            timer.mark('source_entry_proof')
        if verify_phase == 'source':
            timer.emit(output)
            return  # No export or archive is created by the source-only lane.
        overlay(stage, commit)
        run_staged_import(lambda: run([*args, '--editor','--import','--quit']), stage, work)
        timer.mark('overlaid_import')
        dist = work / 'dist'; dist.mkdir()
        exe = dist / 'ProjectStarfall.exe'; pack = exe.with_suffix('.pck')
        run([*args, '--export-pack' if pack_only else '--export-release', 'Windows Desktop', pack if pack_only else exe])
        if not pack.is_file() or (not pack_only and not exe.is_file()):
            raise RuntimeError('Private export missing required files')
        timer.mark('final_export')
        if pack_only:
            shutil.copyfile(pack, output / pack.name)
        else:
            for filename in ('Credits.txt',):
                shutil.copyfile(ROOT / 'docs/prototype/O04' / filename, dist / filename)
            for source, filename in [('LICENSE.txt', 'Godot-LICENSE.txt'),('COPYRIGHT.txt','Godot-COPYRIGHT.txt')]:
                with urllib.request.urlopen(f'https://raw.githubusercontent.com/godotengine/godot/{VERSION}-stable/{source}',timeout=30) as response:
                    (dist / filename).write_bytes(response.read())
            (dist / 'Readme.txt').write_text('Private Starfall RC5 isolated engineering candidate (separate diagnostic save namespace). Extract everything, open ProjectStarfall.exe, choose Campaign, then Start campaign. Core rules only. Separate saves. Extras > Test Lab allows all six sectors in Normal, Expert, Bullet Hell and Expert Bullet Hell, with temporary gear and boss-only practice; nothing banks there. Campaign unlocks full Expert and full Bullet Hell after a complete Normal clear, and Expert Bullet Hell after a complete Expert clear. No public release or redistribution. This is not a claim of human balance or rights clearance.\n', encoding='utf-8')
        timer.mark('copy_pack_or_notices')
        proof = {'commit':commit,'tree':tree,'version':version,'pack_sha256':digest(pack),'private':True,'source_qualification':'guarded_normal_live_candidate_v3','native_windows_verified':False}
        if not pack_only:
            proof['exe_sha256'] = digest(exe)
        # Verify the exact extracted ZIP rather than the source or a staged loose pack.
        archive = output / f'ProjectStarfall-RC5-Private-{commit}-Windows-x86_64.zip'
        if not pack_only:
            (dist / 'Build.json').write_text(json.dumps(proof,indent=2)+'\n',encoding='utf-8')
            inventory = staged_archive_inventory(dist, proof)
            with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
                for path in sorted(dist.iterdir()): z.write(path,path.name)
            extracted = work / 'extracted'; extracted.mkdir()
            extract_verified_private_archive(archive, extracted, inventory)
        else:
            extracted = output
            verify_copied_private_pack(extracted / pack.name, proof['pack_sha256'])
        timer.mark('archive_extract_and_hashes')
        if pack_verify:
            if not pack_only and os.name != 'nt':
                raise RuntimeError('Native Windows verification requires Windows; use pack-only for local pack proof')
            command = [godot,'--main-pack',extracted / pack.name] if pack_only else [extracted / exe.name]
            report = verify_entry(command, work / 'packed-data', work / 'packed.log', extracted, False, True, headless=pack_only)
            print(MARKER)
            print('R01 extracted private pack and ordinary save isolation passed')
            if not pack_only:
                print('R01 native Windows private candidate verified')
                print(f'R32 native verified component hashes commit={commit} tree={tree} pack_sha256={proof["pack_sha256"]} exe_sha256={proof["exe_sha256"]} archive_sha256={digest(archive)}')
        if pack_verify:
            timer.mark('extracted_entry_proof')
        if not pack_only:
            archive.with_suffix('.zip.sha256').write_text(f'{digest(archive)}  {archive.name}\n',encoding='ascii')
            print(archive)
        else:
            print(output/pack.name)
        timer.mark('archive_checksum_or_pack_path')
        timer.emit(output,proof)


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--godot',default='godot')
    parser.add_argument('--output-dir',type=Path,required=True)
    parser.add_argument('--pack-only',action='store_true',help='Only export pack for matching editor verification')
    parser.add_argument('--verify',action='store_true',help='Verify both source/editor and exact extracted entry with isolated data')
    parser.add_argument('--verify-phase', choices=('both', 'source', 'pack'), default='both',
                        help='Run an isolated verifier phase; both is the default')
    a=parser.parse_args()
    if a.verify_phase != 'both' and not a.verify:
        parser.error('--verify-phase requires --verify')
    package(a.godot,a.output_dir.resolve(),a.pack_only,a.verify,a.verify_phase)
