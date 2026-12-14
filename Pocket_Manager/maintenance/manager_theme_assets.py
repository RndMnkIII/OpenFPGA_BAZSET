import json,re,html,pathlib,shutil,subprocess,os
from PIL import Image,ImageOps
B=pathlib.Path(__file__).resolve().parent
S=B/'audit_site_20261213/docs'; M=B/'BAZSET_Pocket_Manager_Source'; A=M/'theme'; A.mkdir(exist_ok=True)
(A/'marquees').mkdir(exist_ok=True);(A/'fonts').mkdir(exist_ok=True)
for p in (S/'assets/type').iterdir():
    if p.is_file():shutil.copy2(p,A/'fonts'/p.name)
shutil.copy2(S/'assets/bazset-logo-transparent.png',A/'logo.png')
cat=json.loads((M/'catalogue.json').read_text(encoding='utf8'))
t=(S/'index.html').read_text(encoding='utf8')
cards={}
def clean(s):return html.unescape(re.sub('<[^>]*>','',s)).strip()
for a in re.findall(r'<article class="game-card".*?</article>',t,re.S):
    id=re.search(r'id="([^"]+)"',a).group(1)
    m=re.search(r'<div class="marquee[^"]*"><img src="([^"]+)"',a)
    if not m:continue
    img=S/html.unescape(m.group(1))
    if not img.exists():continue
    title=re.search(r'<h3>(.*?)</h3>',a,re.S)
    studio=re.search(r'<div class="studio"><p class="eyebrow">(.*?)</p>',a,re.S)
    desc=re.search(r'<p class="description">(.*?)</p>',a,re.S)
    cards[id]={'title':clean(title.group(1)) if title else id,'studio':clean(studio.group(1)) if studio else '','description':clean(desc.group(1)) if desc else '','marquee':f'marquees/{id}.jpg'}
    if id not in {c['id'] for c in cat['cores']}:continue
    with Image.open(img) as im:
        im=im.convert('RGB')
        # Use the exact website art, preserving its original aspect ratio on the app.
        # For artwork derived from tall flyers, use a centered marquee crop matching the site.
        if im.width/im.height<1.5:
            fit=ImageOps.fit(im,(782,248),Image.Resampling.LANCZOS,centering=(.5,.15 if id in ('b_rap_boys','mr_do') else .35))
        elif id=='sega_system_1_2':
            fit=Image.new('RGB',(782,248),(3,3,9));pic=ImageOps.contain(im,(750,225),Image.Resampling.LANCZOS);fit.paste(pic,((782-pic.width)//2,(248-pic.height)//2))
        else:
            fit=Image.new('RGB',(782,248),(3,3,9));pic=ImageOps.contain(im,(782,248),Image.Resampling.LANCZOS);fit.paste(pic,((782-pic.width)//2,(248-pic.height)//2))
        fit.save(A/'marquees'/f'{id}.jpg',quality=91,optimize=True)
missing=[c['id'] for c in cat['cores'] if not (A/'marquees'/f"{c['id']}.jpg").exists()]
assert not missing,missing
(A/'cards.json').write_text(json.dumps({c['id']:cards[c['id']] for c in cat['cores']},indent=2,ensure_ascii=False),encoding='utf8')
# Render the website's original vector sunset without modifying the original asset.
shutil.copy2(S/'assets/sunset.svg',A/'sunset.svg')
page=A/'render_sunset.html'
page.write_text('<html><head><style>html,body{margin:0;width:100%;height:100%;overflow:hidden;background:#090918}body{background:url(sunset.svg) center center/100% 100% no-repeat}</style></head><body></body></html>')
browser=pathlib.Path(r'C:\Program Files\Google\Chrome\Application\chrome.exe')
if not browser.exists():browser=pathlib.Path(r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe')
p=subprocess.run([str(browser),'--headless=new','--disable-gpu','--no-first-run','--no-default-browser-check','--hide-scrollbars','--window-size=1600,540','--user-data-dir='+str(B/'manager_theme_chrome_temp'),'--screenshot='+str(A/'sunset.png'),page.as_uri()],stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=45)
if not (A/'sunset.png').exists():raise RuntimeError(p.stderr.decode(errors='replace')[-2000:])
page.unlink()
print('Prepared',len(cat['cores']),'authentic website marquees, original logo, fonts and sunset; total bytes',sum(p.stat().st_size for p in A.rglob('*') if p.is_file()),flush=True)
