"""Recreate runtime audio from the acquired, immutable OpenGameArt sources.
Usage: python tools/p14/import_audio.py <repository-root> (requires ffmpeg).
"""
import pathlib, subprocess, sys, zipfile
root=pathlib.Path(sys.argv[1]).resolve()
src=root/"assets/source"
dest=root/"client/world/audio";dest.mkdir(parents=True,exist_ok=True)
for path,name in [("cynicmusic/M02/original.mp3","bravamar"),("pauliuw/M04/original.mp3","bosque"),("haeldb/M06/original.ogg","ferrugem")]:
    subprocess.run(["ffmpeg","-hide_banner","-loglevel","error","-y","-i",str(src/path),"-ar","44100","-c:a","libvorbis","-q:a","2",str(dest/(name+".ogg"))],check=True)
entries={"blade_01.ogg":"swing","blade_02.ogg":"cut","creature_hurt_01.ogg":"hit","creature_die_01.ogg":"defeat","item_coins_01.ogg":"loot","spell_01.ogg":"heal","wood_02.ogg":"wood","stones_01.ogg":"stone","item_misc_02.ogg":"herb","item_gem_02.ogg":"level"}
with zipfile.ZipFile(src/"rubberduck/S02/original.zip") as z:
    for name,out in entries.items():(dest/(out+".ogg")).write_bytes(z.read(name))
