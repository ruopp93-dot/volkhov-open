#!/usr/bin/env python3
"""Install the project-local lean edit skill and verified RTK OSS; optionally install context-mode into the active Codex profile. No privilege, proxy, or approval changes."""
import argparse, hashlib, io, os, pathlib, platform, shutil, subprocess, tarfile, urllib.request, zipfile
BASE=pathlib.Path(__file__).resolve().parent
VERSION='v1.4.0'; RELEASE=f'https://github.com/rtk-ai/rtk/releases/download/{VERSION}/'
parser=argparse.ArgumentParser();parser.add_argument('--project',required=True,type=pathlib.Path);parser.add_argument('--apply',action='store_true');parser.add_argument('--skip-plugin',action='store_true');args=parser.parse_args()
project=args.project.resolve(strict=True)
if not project.is_dir():raise SystemExit('Project must be an existing directory')
if not any((project/n).exists() for n in ('project.godot','.git','AGENTS.md','package.json','pyproject.toml','Cargo.toml')):print('Warning: verify this is the intended project root before applying')
arch=platform.machine().lower();system=platform.system()
if arch in ('x86_64','amd64'):a='x86_64'
elif arch in ('aarch64','arm64'):a='aarch64'
else:raise SystemExit('Unsupported architecture: '+arch)
if system=='Linux':asset=f'rtk-oss-{a}-unknown-linux-musl.tar.gz';binary='rtk'
elif system=='Darwin':asset=f'rtk-oss-{a}-apple-darwin.tar.gz';binary='rtk'
elif system=='Windows' and a=='x86_64':asset='rtk-oss-x86_64-pc-windows-msvc.zip';binary='rtk.exe'
else:raise SystemExit('Unsupported platform; use official RTK release for your architecture')
# Restrict all local files to explicitly selected project; do not follow existing symlinks.
def safe(rel):
 p=project/rel
 if not p.resolve().is_relative_to(project):raise SystemExit(f'Path outside project: {rel}')
 for q in (p,*p.parents):
  if q==project:break
  if q.is_symlink():raise SystemExit(f'Refusing symlink: {q}')
 return p
binpath=safe('.codex-tools/bin/'+binary);skillpath=safe('.agents/skills/lean-code-edits/SKILL.md');agents=safe('AGENTS.md');progress=safe('WORK_PROGRESS.md');fragment=(BASE/'AGENTS_FRAGMENT.md').read_text(encoding='utf-8');skill=(BASE/'skills/lean-code-edits/SKILL.md').read_bytes()
print(f'RTK: {VERSION} {asset}\nProject: {project}\nLocal executable: {binpath}\nProject skill: {skillpath}\nMerge short guidance into: {agents}\nPlugin context-mode: {not args.skip_plugin}\nNo proxy, automatic hook trust, or sandbox changes.')
if not args.apply:print('Dry run, no changes. Add --apply after verifying project.');raise SystemExit(0)
# Do not overwrite any existing unrelated skill or unrecognized AGENTS marker.
if skillpath.exists() and skillpath.read_bytes()!=skill:raise SystemExit(f'Existing different skill: {skillpath}; review manually')
old=agents.read_bytes() if agents.exists() else b'';txt=old.decode('utf-8');start='<!-- lean-code-edits:start -->';end='<!-- lean-code-edits:end -->'
if (start in txt)!=(end in txt):raise SystemExit('Incomplete existing AGENTS marker; review manually')
if start in txt and fragment.strip() not in txt:raise SystemExit('Different existing lean-code-edits fragment; review manually')
if not binpath.exists():
 def fetch(url):
  with urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'Volkhov-Codex-Token-Kit/1.0'}),timeout=120) as r:return r.read()
 checks=fetch(RELEASE+'checksums.txt').decode();expected=None
 for line in checks.splitlines():
  parts=line.split()
  if len(parts)>=2 and parts[-1].lstrip('*')==asset:expected=parts[0];break
 if not expected:raise SystemExit('Official digest absent')
 raw=fetch(RELEASE+asset);assert hashlib.sha256(raw).hexdigest()==expected,'RTK archive checksum mismatch'
 if asset.endswith('.zip'):
  with zipfile.ZipFile(io.BytesIO(raw)) as z:
   m=[n for n in z.namelist() if pathlib.PurePosixPath(n).name==binary];assert len(m)==1;exe=z.read(m[0]);lic=[n for n in z.namelist() if pathlib.PurePosixPath(n).name=='LICENSE'];license_bytes=z.read(lic[0]) if lic else None
 else:
  with tarfile.open(fileobj=io.BytesIO(raw),mode='r:gz') as t:
   m=[n for n in t.getmembers() if n.isfile() and pathlib.PurePosixPath(n.name).name==binary];assert len(m)==1;exe=t.extractfile(m[0]).read();lic=[n for n in t.getmembers() if n.isfile() and pathlib.PurePosixPath(n.name).name=='LICENSE'];license_bytes=t.extractfile(lic[0]).read() if lic else None
 binpath.parent.mkdir(parents=True,exist_ok=True);tmp=binpath.with_suffix(binpath.suffix+'.tmp');safe(str(tmp.relative_to(project)));tmp.write_bytes(exe);tmp.chmod(0o755);tmp.replace(binpath)
 if license_bytes:safe('.codex-tools/RTK-LICENSE.txt').write_bytes(license_bytes)
else:print('Existing RTK retained; not overwritten.')
subprocess.run([str(binpath),'--version'],cwd=project,check=True)
skillpath.parent.mkdir(parents=True,exist_ok=True);skillpath.write_bytes(skill)
if start not in txt:
 if agents.exists():
  backup=safe('AGENTS.md.before-lean-code-edits');
  if not backup.exists():backup.write_bytes(old)
 agents.write_bytes(old + (b'\n\n' if old and not old.endswith(b'\n\n') else b'') + fragment.encode('utf-8'))
if not progress.exists():progress.write_bytes((BASE/'WORK_PROGRESS_TEMPLATE.md').read_bytes())
print('Project skill and guidance installed. No unrelated code changed.')
if not args.skip_plugin:
 c=shutil.which('codex')
 if not c:print('Codex CLI not found: project RTK and skill installed; context-mode must be installed via supported Codex UI/CLI.');raise SystemExit(2)
 result=subprocess.run([c,'plugin','marketplace','list','--json'],cwd=project,capture_output=True,text=True)
 if 'context-mode' not in result.stdout:
  subprocess.run([c,'plugin','marketplace','add','mksglu/context-mode'],cwd=project,check=True)
 result=subprocess.run([c,'plugin','list'],cwd=project,capture_output=True,text=True)
 if 'context-mode@context-mode' not in result.stdout or 'installed, enabled' not in result.stdout:
  subprocess.run([c,'plugin','add','context-mode@context-mode'],cwd=project,check=True)
 subprocess.run([c,'plugin','list'],cwd=project,check=True)
 subprocess.run([c,'mcp','list'],cwd=project,check=True)
 print('Restart Codex. Manage and independently review hooks using native /hooks; this installer did not auto-trust hooks.')
print('Use RTK explicitly through project path, e.g. .codex-tools/bin/rtk log <log-file>. No automatic RTK hook installed to avoid competing hooks.')
