import urllib.request,urllib.parse,json,pathlib,html,re,time,os
root=pathlib.Path(__file__).parent
out=root/'photo_references'
out.mkdir(exist_ok=True)
files={
  'sofia_cathedral_west.jpg':'Saint Sophia Cathedral in Novgorod pic1.JPG',
  'sofia_cathedral_elevation.jpg':'Veliky Novgorod. Cathedral of Saint Sophia P8130718 2800.jpg',
  'sofia_cathedral_from_belfry.jpg':'St. Sophia Cathedral in Veliky Novgorod (general view from the belfry).jpg',
  'spasskaya_tower_view_1.jpg':'Спасская башня (Новгород).jpg',
  'spasskaya_tower_view_2.jpg':'Великий Новгород - Кремль, Спасская башня.jpg',
  'kremlin_wall_section.jpg':'Wall Novgorod Kremlin Spasskaya Tower.jpg',
  'sofia_belfry_north.jpg':'Belfry of St. Sophia Cathedral in Veliky Novgorod (view from the north).jpg',
  'sofia_belfry_northwest.jpg':'Belfry of St. Sophia Cathedral in Veliky Novgorod (view from the northwest).jpg',
  'sofia_belfry_south.jpg':'Звонница Софийского собора - panoramio.jpg',
  'arcade_front.jpg':'Аркада Гостиного двора, Ярославово Дворище, Великий Новгород.jpg',
  'arcade_angle.jpg':'Аркада Гостиного двора (4).jpg',
  'st_nicholas_cathedral.jpg':'Никольский собор на Ярославовом Дворище, Великий Новгород - panoramio.jpg',
  'pedestrian_bridge.jpg':'Пешеходный мост (Великий Новгород).jpg'
}
def request(url):
    req=urllib.request.Request(url,headers={'User-Agent':'VolkhovAssetReferenceProject/1.0 (architecture reference collection) Python urllib'})
    return urllib.request.urlopen(req,timeout=40)
q={'action':'query','format':'json','titles':'|'.join('File:'+n for n in files.values()),'prop':'imageinfo','iiprop':'url|size|extmetadata','iiurlwidth':1800}
url='https://commons.wikimedia.org/w/api.php?'+urllib.parse.urlencode(q)
pages=json.loads(request(url).read())['query']['pages']
lookup={v['title'].removeprefix('File:'):v.get('imageinfo',[{}])[0] for v in pages.values()}
def plain(s): return html.unescape(re.sub('<[^>]*>','',s)).strip()
manifest=[]
for name,title in files.items():
    i=lookup.get(title,{}); meta=i.get('extmetadata',{})
    license=meta.get('LicenseShortName',{}).get('value','')
    if not (license.startswith('CC BY') or license in ('CC0','Public domain','CC0 1.0')): print('SKIP license',title,license); continue
    a=plain(meta.get('Artist',{}).get('value','')); li=meta.get('LicenseUrl',{}).get('value','')
    if not li and license=='Public domain':li='https://en.wikipedia.org/wiki/Public_domain'
    if not li and license.startswith('CC0'):li='https://creativecommons.org/publicdomain/zero/1.0/'
    if not a: print('SKIP author',title); continue
    dl=i.get('thumburl',i.get('url'))
    if not dl:continue
    print('GET',name,title,license,a)
    try:
       b=request(dl).read()
       # JPEG magic; exact downloaded thumbnail/original bytes only
       if b[:2]!=b'\xff\xd8':raise ValueError('not JPEG')
       (out/name).write_bytes(b)
       manifest.append({'filename':name,'title':title,'source_type':'photo_reference_not_generated','author':a,'license':license,'license_url':li,'source_page':i.get('descriptionurl'), 'source_original':i.get('url'), 'downloaded_from':dl,'downloaded_size_bytes':len(b),'original_size':[i.get('width'),i.get('height')],'note':'Photo as distributed by Wikimedia Commons, resized by Wikimedia only when thumburl provided; not imagegen, not orthographic or UV texture. Source photo license applies.'})
       time.sleep(.25)
    except Exception as e: print('FAILED',name,str(e))
(root/'photo_manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
print('DOWNLOADED',len(manifest))
