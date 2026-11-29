"""Closing audit of the implemented P0 catalog; no database/network or account mutations."""
import collections, hashlib, json, math, pathlib, struct, sys
root=pathlib.Path(__file__).resolve().parents[1]
client=root/"client";world=client/"world";server=root/"server/internal"
def read(p):return json.loads(p.read_text(encoding="utf-8"))
def halfup(v):return math.floor(v+.5)
def req(level):
    if level>=50:return 0
    k=1 if level>=35 else .75 if level>=20 else .5 if level>=10 else .35
    return halfup((90*level**1.43+110)*k)
def table(headers,rows):
    return "| "+" | ".join(headers)+" |\n| "+" | ".join("---" for _ in headers)+" |\n"+"\n".join("| "+" | ".join(map(str,r))+" |" for r in rows)+"\n"
items=read(world/"items.json");assert items==read(server/"auth/items.json")
by_item={i["id"]:i for i in items};assert len(by_item)==len(items)==28
npcs=read(world/"npcs.json");assert npcs==read(server/"world/npcs.json")
npc_ids={n["id"] for n in npcs};assert len(npc_ids)==len(npcs)==12
for i in items:
    assert i["description"].strip() and i["stack"]>0 and i["weight_g"]>=0
    assert not i["vendor"] or i["vendor"] in npc_ids and i["price"]>0
nodes=read(world/"resources.json");assert nodes==read(server/"world/resources.json")
assert len({n["id"] for n in nodes})==len(nodes)==62
assert all(n["item"] in by_item and by_item[n["item"]]["tier"]==n["tier"] for n in nodes)
mobs=read(server/"world/mobs.json");assert len({m["id"] for m in mobs})==len(mobs)==38
assert read(world/"regions.json")==read(server/"world/regions.json")
layouts=[read(world/(name+".json")) for name in ["bravamar","forest","rust"]]
placements=[p for d in layouts for p in d["placements"]];assert len(placements)==929
geos=[read(world/(name+".json")) for name in ["collision","forest_collision","rust_collision"]]
assert sum(len(g["boxes"]) for g in geos)==395
atlas=(world/"item_icons/atlas.png").read_bytes();assert atlas[:8]==b"\x89PNG\r\n\x1a\n"
w,h=struct.unpack(">II",atlas[16:24]);assert (w,h)==(640,768)
glbs=sorted(client.rglob("*.glb"));assert len(glbs)==66
for path in glbs:
    data=path.read_bytes()
    magic,version,num=struct.unpack_from("<4sII",data);assert magic==b"glTF" and version==2 and num==len(data),path
    length,kind=struct.unpack_from("<I4s",data,12);assert kind==b"JSON",path
    obj=json.loads(data[20:20+length]);assert obj.get("meshes"),path
audio=sorted((world/"audio").glob("*.ogg"));assert len(audio)==13
for p in audio:assert p.read_bytes()[:4]==b"OggS",p
main_drops={"slime":"slime_essence","deer":"hide","pig":"meat","bee":"honey","rust_raider":"rust_scrap","cave_bat":"bat_wing","rock_crab":"rock_shell","stone_cyclops":"stone_core"}
extra_drops={"slime":"resin","deer":"bone","pig":"bone","bee":"wax","rust_raider":"bone","cave_bat":"bone","rock_crab":"rust_stone","stone_cyclops":"iron_ore"}
assert set(main_drops)=={m["species"] for m in mobs}
materials={i["id"] for i in items if i["kind"]=="material"}
assert materials==set(main_drops.values())|set(extra_drops.values())|{"essence"}|{n["item"] for n in nodes}
summary=collections.Counter(i["kind"] for i in items)
source={}
for i in items:
    name=i["id"]
    origins=[]
    if i["bound"]:origins.append("Kit inicial")
    if name=="potion_health":origins.append("Kit inicial ×2")
    if i["vendor"]:origins.append(f'{i["vendor"]} ({i["price"]} G)')
    origins += sorted({n["name"] for n in nodes if n["item"]==name})
    origins += sorted({m["name"] for m in mobs if main_drops[m["species"]]==name or extra_drops[m["species"]]==name})
    if name=="essence":origins.append("PvE (15%)")
    source[name]=", ".join(origins)
    assert origins,name
lines=["# Catálogo e balanceamento implementados — P0.15","", "Gerado de catálogos cliente/servidor e fórmulas Go vigentes. Valores teóricos, não medição de tempo de jogo. O GDD permanece alvo de todo o jogo; esta auditoria restringe-se à P0.","", "## Inventário de conteúdo","",table(["Conteúdo","Quantidade"],[("Regiões",3),("NPCs",len(npcs)),("Inimigos",len(mobs)),("Espécies",len(main_drops)),("Nós",len(nodes)),("Colocações",len(placements)),("Colisores",395),("GLBs runtime (inclui duplicações entre menus/mundo)",len(glbs)),("Ícones de itens",len(items)),("Arquivos OGG do mundo",len(audio)),*[(k,v) for k,v in summary.items()]]),
"## Catálogo completo","", "Materiais ocupam bolsa e são obtidos; utilidades descritas são receitas futuras, **não** crafting já implementado. Equipamentos/poções têm uso atual. Durabilidade, venda e comércio entre jogadores ficam futuros.","",
table(["ID","Nome","Tier","Peso (g)","Pilha","Origem atual","Uso"],[(i["id"],i["name"],i["tier"],i["weight_g"],i["stack"],source[i["id"]],i["description"]) for i in items]),
"## Lojas e atributos","",table(["Item","Preço G","Poder","Armadura","Requisitos"],[(i["name"],i["price"],i["power"],i["armor"],", ".join(f"{k} {v}" for k,v in i["requirements"].items()) or "—") for i in items if i["vendor"]]),
"Bolsa 40 slots/80 kg; a partir de 64 kg, velocidade ×0,85. Kit inicial vinculado (espada, machado, picareta sem peso), 2 poções de 300 g. Ouro inicial zero. Poção: +20% HP máximo +20 a cada 45s, limitada à vida máxima. Sem perda de itens/XP ao morrer.",
"","## Progressão de Caçador e Coletor","", "Curva de XP compartilhada, experiências independentes. XP necessário = round((90×L^1,43+110)×k), k=0,35 (1–9), 0,50 (10–19), 0,75 (20–34), 1 (35–49). Teto 50; +5 pontos de Caçador por nível, atributos 10–120. Coletor não concede pontos de combate.","",
table(["Nível","XP próximo","XP acumulada para alcançar"],[(l,req(l),sum(req(i) for i in range(1,l))) for l in range(1,51)]),
"Base nível 1: 200 HP, 100 mana, 100 energia, ataque 26 com espada de madeira, defesa 8, crítico 5%. Espada: poder base +1,6×FOR. Mitigação = min(0,65, DEF/(DEF+100+4×nível atacante)); dano mínimo 1, crítico ×1,5, variação 0,95–1,05. Básico CD 0,9s; Corte ×1,5, 5s, 12 energia. Energia +12/s; regeneração de HP 1%/s após 8s fora de combate. Mana e resistência mágica ainda sem magia funcional.","",
"## Inimigos","",table(["Espécie","Nível","Quantidade","HP","Ataque bruto","CD (s)","XP base no tier/nível","Drop principal","Respawn (s)"],[(m["name"],level,len([x for x in mobs if x["species"]==species]),halfup((120+25*level+1.7*level*level)*(.65 if species in {"bee","cave_bat"} else 1.5 if species in {"pig","stone_cyclops"} else 1)),round((10+2.2*level)*(.8 if species in {"bee","cave_bat"} else .85 if species in {"pig","stone_cyclops"} else 1),2),1.467 if species=="slime" else 1.65 if species in {"bee","cave_bat"} else 2.2,24 if level<10 else 48,main_drops[species],30+5*level) for species,level in sorted({(m["species"],m["level"]) for m in mobs},key=lambda x:(x[1],x[0])) for m in [next(x for x in mobs if x["species"]==species)]]),
"XP de PvE reduzida por diferença de nível e tier (fatores 1−0,08×diferença e 1−0,22×diferença, pisos 0,1). Drop principal 1 unidade +35% chance de segunda; 15% essência, 5% secundário, 70% chance de ouro (round(1+0,1×nível), penalidade se diferença ≥15). Recompensa última batida, sem grupo. Ataque passivo de algumas famílias apenas após provocação; AI, respawn e colisões autoritativos.","",
"## Coleta","",table(["Material","Tier","Nós","Capacidade","Intervalo base","Respawn","Ferramenta"],[(by_item[id]["name"],n["tier"],sum(x["item"]==id for x in nodes),n["capacity"],str(n["interval_ms"]/1000)+"s",str(n["respawn_ms"]/1000)+"s",n["tool"]) for id in sorted({n["item"] for n in nodes}) for n in [next(x for x in nodes if x["item"]==id)]]),
"T1 8 XP manual/6 contínua; T2 16/12, 1–2 unidades por carga, redução com tier inferior ao nível de profissão. Requisito T2 Coletor 10 + picareta de ferro (potência 1,1; ~6,36 s/carga). Reserva exclusiva, alcance 2,8m, sem recompensa offline. Limite 15min por sessão contínua e lease 2s. Não há venda nem crafting no P0.","",
f"Estimativa teórica para Coletor 10: {sum(req(i) for i in range(1,10))} XP acumulados, cerca de {math.ceil(sum(req(i) for i in range(1,10))/8)} cargas manuais ou {math.ceil(sum(req(i) for i in range(1,10))/6)} contínuas, sem bônus e sem considerar caminhada/respawn. Essa progressão pertence à validação de economia futura; não alterada sem aprovação.","",
"**Conclusão:** 19 materiais possuem origem atual e destino projetado, mas nenhum sistema de consumo em receitas nesta fase. Não declarar ecossistema econômico completo. Balanceamento base congelado; ajustar tempo de progressão e utilidade real durante P1, com dados de jogo."]
result="\n".join(lines)+"\n"
if len(sys.argv)>1:pathlib.Path(sys.argv[1]).write_text(result,encoding="utf-8")
print("CW_P15_CATALOG_AUDIT_OK", len(items),len(mobs),len(nodes),len(glbs))
# File-level runtime asset inventory (geometry counts, not visible triangle draw calls).
asset_rows=[];unique=set()
for p in glbs:
    b=p.read_bytes();length=struct.unpack_from("<I",b,12)[0];d=json.loads(b[20:20+length])
    triangles=0
    for mesh in d["meshes"]:
        for q in mesh["primitives"]:
            if q.get("mode",4)==4:
                index=q.get("indices",q["attributes"]["POSITION"])
                triangles+=d["accessors"][index]["count"]//3
    sha=hashlib.sha256(b).hexdigest();unique.add(sha)
    provenance=p.parent/"PROVENANCE.md";assert provenance.is_file(),p
    asset_rows.append((p.relative_to(client),f"{triangles:,}",len(d.get("animations",[])),f"{len(b)/1024:.1f}",sha))
asset_report="# Inventário técnico dos assets runtime — P0.15\n\n"
asset_report+=f"{len(glbs)} arquivos GLB ({len(unique)} conteúdos distintos por SHA-256), sem incluir pacotes-fonte nem cenas repetidas. Triângulos representam malhas do arquivo, não draw calls ou triângulos por frame. Animações são clipes exportados, não confirmação de uso de todos eles. Cada pasta possui PROVENANCE.md; as fontes adquiridas permanecem imutáveis.\n\n"
asset_report+=table(["Arquivo (client/)","Triângulos de malha","Clipes","KiB","SHA-256"],asset_rows)
asset_report+="\n## Áudio e UI\n\n"
asset_report+=table(["Arquivo (client/)","KiB","SHA-256"],[(p.relative_to(client),f"{p.stat().st_size/1024:.1f}",hashlib.sha256(p.read_bytes()).hexdigest()) for p in sorted(list((client/"menu_assets").glob("*.mp3"))+list((client/"menu_assets").glob("*.wav"))+audio+[world/"item_icons/atlas.png"])])
asset_report+="\nA arte é low-poly Quaternius, UI composta originalmente em código, áudio de fontes CC0 registradas. Modelos acima dos orçamentos de P00 são candidatos a LOD/perfil em fase futura, não eliminados sem teste visual. Não existe benchmark de GPU ou FPS nesta auditoria headless.\n"
if len(sys.argv)>2:pathlib.Path(sys.argv[2]).write_text(asset_report,encoding="utf-8")
print("CW_P15_ASSET_INVENTORY_OK",len(glbs),len(unique))
