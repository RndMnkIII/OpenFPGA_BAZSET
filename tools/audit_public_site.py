#!/usr/bin/env python3
"""Check public catalogue links and images without downloading commercial ROMs."""
from pathlib import Path, PurePosixPath
from html.parser import HTMLParser
from urllib.parse import urlsplit, unquote
import html, posixpath, re, subprocess, sys
ROOT=Path(__file__).resolve().parents[1]
tracked=set(subprocess.check_output(['git','-C',str(ROOT),'ls-files','-z']).decode('utf-8').split('\0'))-{''}
dirs={'.',''}
for name in tracked:
 dirs.update(str(x) for x in PurePosixPath(name).parents)
known=tracked|dirs
class Parse(HTMLParser):
 def __init__(self):
  super().__init__(convert_charrefs=True);self.refs=[];self.anchors=set();self.cards=[]
 def handle_starttag(self,tag,attrs):
  d=dict(attrs)
  self.anchors.update(d[k] for k in ('id','name') if k in d and d[k])
  if tag=='article' and 'game-card' in d.get('class','').split():self.cards.append(d.get('id'))
  keys={'a':['href'],'img':['src'],'image':['href','xlink:href'],'iframe':['src'],'script':['src'],'link':['href'],'video':['src','poster'],'source':['src'],'use':['href']}
  for k in keys.get(tag,[]):
   if d.get(k):self.refs.append((tag,d[k]))
 def handle_startendtag(self,tag,attrs):self.handle_starttag(tag,attrs)
def target(src,url):
 u=urlsplit(url)
 if u.scheme in ('mailto','data','javascript') or not u.path and not u.netloc:return None
 if u.netloc=='raw.githubusercontent.com' and u.path.startswith('/bazset/OpenFPGA_BAZSET/main/'):return unquote(u.path.split('/main/',1)[1]).rstrip('/')
 if u.netloc=='github.com':
  m=re.match(r'/bazset/OpenFPGA_BAZSET/(?:raw/(?:refs/heads/)?|blob/|tree/)main/(.*)',u.path)
  if m:return unquote(m[1]).rstrip('/')
 if u.netloc=='bazset.github.io' and u.path.startswith('/OpenFPGA_BAZSET/'):
  tail=unquote(u.path[len('/OpenFPGA_BAZSET/'):]);return ('docs/'+tail).rstrip('/') or 'docs'
 if u.scheme or u.netloc:return None
 return posixpath.normpath(posixpath.join(posixpath.dirname(src),unquote(u.path)))
def main():
 pages=sorted(n for n in tracked if n in ('README.md','docs/pocket-manager/index.html') or re.fullmatch(r'[^/]+/README\.md',n) or re.fullmatch(r'docs/[^/]+\.(?:md|html)',n))
 errors=[];imgs=0;links=0;card_count=0
 for p in pages:
  f=ROOT/p
  if not f.is_file():errors.append((p,'missing catalogue file'));continue
  text=f.read_text(encoding='utf-8-sig')
  # Ignore code fences; ordinary Markdown and literal HTML links both count.
  text=re.sub(r'(?ms)^ *\x60\x60\x60.*?^ *\x60\x60\x60[^\n]*','',text)
  parser=Parse();parser.feed(text)
  if p=='docs/index.html':card_count=len(parser.cards);assert len(set(parser.cards))==card_count,'Duplicate catalogue ID'
  found=parser.refs
  if p.endswith('.md'):
   # Balanced one-level parentheses within URLs (e.g. Toki_(Arcade)).
   for m in re.finditer(r'(!?)\[([^]\n]*)\]\(\s*(<[^>]+>|(?:[^()\s]|\([^()\s]*\))+)(?:\s+["\'][^"\']*["\'])?\s*\)',text):
    found.append(('img' if m.group(1) else 'a',m.group(3).strip('<>')))
  for tag,url in found:
   links+=1
   if tag in ('img','image'):imgs+=1
   dst=target(p,url)
   if dst is not None and dst not in known:errors.append((p,'missing local target',url,dst))
   if tag in ('img','image') and dst is None and url.startswith(('https://','http://')) and urlsplit(url).netloc!='img.shields.io':errors.append((p,'remote image must be locally served',url))
   if p=='docs/index.html' and url.startswith('#') and url[1:] not in parser.anchors:errors.append((p,'missing page anchor',url))
  if p=='docs/index.html':
   # For each dialog, the complete details content must be inside its dossier: the JS moves only that node.
   for m in re.finditer(r'<article class="game-card"[^>]*>.*?</article>',text,re.S):
    card=m.group();ident=re.search(r'id="([^"]+)"',card).group(1)
    det=re.search(r'<details(?:\s[^>]*)?>.*?</details>',card,re.S)
    if not det:errors.append((ident,'missing details'));continue
    d=det.group();start=re.search(r'<div class="dossier"[^>]*>',d)
    if not start:errors.append((ident,'missing dossier'));continue
    level=1;end=None
    for match in re.finditer(r'<div\b[^>]*>|</div\s*>',d[start.end():],re.I):
     level+=-1 if match.group().startswith('</') else 1
     if level==0:end=start.end()+match.end();break
    if end is None or d[end:d.rfind('</details>')].strip():errors.append((ident,'details outside dossier (not shown in dialog)'))
    if 'class="playbook release-quick"' not in card:errors.append((ident,'missing setup/project quick links'))
 print(f'Checked {len(pages)} public pages, {card_count} cards, {links} references and {imgs} image references.')
 for error in errors:print('ERROR:',*error)
 print(f'{len(errors)} local link / picture / catalogue errors.')
 return bool(errors)
if __name__=='__main__':sys.exit(main())
