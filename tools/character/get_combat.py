"""Resolve the public Free download button. Accept only the verified Godot archives."""
import hashlib
import http.cookiejar
import json
from pathlib import Path
import re
import urllib.parse
import urllib.request

def fetch(slug, upload, digest, folder):
    dest=folder/(slug+'.zip')
    if dest.exists() and hashlib.sha256(dest.read_bytes()).hexdigest()==digest:
        return dest
    page='https://kevdev.itch.io/human-'+slug+'-free'
    client=urllib.request.build_opener(urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()))
    client.addheaders=[('User-Agent','ColonyWorld/1.0 asset installer')]
    def post(url, ref, html):
        token=re.search(r'name="csrf_token" value="([^"]+)"',html).group(1)
        data=urllib.parse.urlencode({'csrf_token':token}).encode()
        req=urllib.request.Request(url,data,{'Referer':ref,'X-Requested-With':'XMLHttpRequest'})
        result=json.load(client.open(req,timeout=45))['url']
        if not result.startswith('https://'):raise ValueError('HTTPS required')
        return result
    source=client.open(page,timeout=45).read().decode()
    download=post(page+'/download_url',page,source)
    if not download.startswith(page+'/download/'):raise ValueError('Check download page')
    options=client.open(download,timeout=45).read().decode()
    if 'data-upload_id="'+upload+'"' not in options:raise ValueError('Archive version changed')
    link=post(page+'/file/'+upload+'?source=game_download&after_download_lightbox=1&as_props=1',download,options)
    content=client.open(link,timeout=120).read(32000000)
    if hashlib.sha256(content).hexdigest()!=digest:raise ValueError('Check archive version')
    dest.write_bytes(content)
    return dest

def archives(folder):
    folder.mkdir(exist_ok=True,parents=True)
    return [fetch('melee-animatons','17988857','bcd47d323e40419d4dda188d51bd5d91021e6ca42d8dc0c30f1e5053401244f5',folder),
            fetch('throwing-animations','15613988','0d04fca026bd870c0348566e8c3e17208ab0de1593e38c5bf337e2598857f1cf',folder)]
