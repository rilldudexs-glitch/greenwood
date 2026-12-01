extends Node2D
# Dunia terbuka 1024x1024 tile. World 1 punya kerajaan pusat, hutan luas, padang rumput, dan frontier biome.
#   World 1 = desa + hutan/gurun/salju/gunung api + biome 5-10 (Shadow .. Mushroom)
#   World 2 = desa pos (hub) + biome 11-14 (Ethergrooves .. Verdan)
# Semua wilayah terhubung oleh jalan tanah berkelok dan dirender dengan chunk streaming.

const Art = preload("res://scripts/art.gd")
const Chunk = preload("res://scripts/chunk.gd")

const CastleDeco = preload("res://scripts/castle_deco.gd")
const TILE := 32
var W := 1024
var H := 1024
const CH := 16
const CHUNK_PX := CH * TILE            # 512 px
const BAKE_PER_FRAME := 2              # chunk yang digambar per frame saat loading
var CENTER := Vector2i(512, 512)
const OLD_C := Vector2i(64, 48)        # pusat koordinat desain desa lama
var VO := Vector2i(448, 464)            # = CENTER - OLD_C
# Pengaturan streaming chunk: hanya chunk di sekitar pemain yang ada di memori
const STREAM_LOAD := 1                 # bake chunk dalam jarak ini (satuan chunk)
const STREAM_KEEP := 2                 # buang chunk yang lebih jauh dari ini
const IDS := ["village", "forest", "desert", "snow", "volcano", "shadow", "undefined", "abyssal", "enchanted", "sakura", "mushroom", "ethergrooves", "forgotten", "lumins", "verdan", "crystal"]
const BNAMES := ["Desa Greenwood", "Hutan Greenwood", "Gurun Berdebu", "Puncak Salju", "Gunung Api", "Shadow Reach", "Undefined Land", "Abyssal Land", "Enchanted Forest", "Sakura Valley", "Mushroom Kingdom", "Ethergrooves", "Forgotten Kingdom", "Lumins Reef", "Verdan Height", "Crystal Cavern"]
const MUSIC := ["village", "forest", "desert", "snow", "volcano", "shadow", "undefined", "abyss", "enchanted", "sakura", "mushroom", "ether", "forgotten", "reef", "verdan", "crystal"]
const MAP_COL := [Color(0.6,0.42,0.25), Color(0.25,0.55,0.25), Color(0.88,0.74,0.42), Color(0.85,0.92,1.0), Color(0.6,0.2,0.15), Color(0.12,0.10,0.20), Color(0.38,0.32,0.52), Color(0.08,0.16,0.24), Color(0.22,0.48,0.25), Color(0.88,0.48,0.62), Color(0.55,0.32,0.68), Color(0.28,0.55,0.72), Color(0.42,0.36,0.28), Color(0.25,0.78,0.82), Color(0.36,0.62,0.32), Color(0.32,0.30,0.78)]
const BIOME_MULT := [1.0, 1.0, 1.7, 2.6, 3.8, 4.5, 5.0, 5.5, 4.2, 4.0, 4.8, 6.0, 6.5, 7.0, 7.5, 8.0]

enum K { GROUND, DIRT, PLAZA, WATER, TREE, BUSH, ROCK, HOUSE, STUMP, CLIFF }

# Sarang bos World 1 (koordinat absolut; digeser dari peta lama 256x192 ke pusat baru)
const LAIRS_W1 := [
    {"biome": 1, "style": "ent", "cell": Vector2i(200, 128), "name": "Ent Kuno"},
    {"biome": 2, "style": "scorpion", "cell": Vector2i(120, 640), "name": "Ratu Kalajengking"},
    {"biome": 3, "style": "yeti", "cell": Vector2i(660, 96), "name": "Yeti Perkasa"},
    {"biome": 4, "style": "dragon", "cell": Vector2i(240, 976), "name": "Naga Api"},
]
# Biome yang ada di tiap dunia (indeks = id dunia)
const WORLD_BIOMES := [
    [0, 1, 2, 3, 4, 8],
    [0, 11, 12, 13, 14, 15],
    [0, 5],
    [0, 6],
    [0, 7],
    [0, 9],
    [0, 10],
]
const PORTAL_W1 := Vector2i(712, 272)   # portal ke World 2, di jalur hutan timur laut
const PORTAL_W2 := Vector2i(256, 114)   # portal kembali ke World 1, di utara desa pos (World 2 tetap memakai ukuran lama)
# Portal di dunia utama: ke World 2 dan ke dunia biome tersendiri (Shadow, Undefined, Abyssal, Sakura, Mushroom)
const PORTALS_MAIN := [
    {"cell": Vector2i(712, 272), "to": 1, "label": "WORLD 2 • LV 200+", "lv": 200},
    {"cell": Vector2i(50, 88), "to": 2, "label": "SHADOW REACH • LV 330+", "lv": 330},
    {"cell": Vector2i(860, 120), "to": 3, "label": "UNDEFINED LAND • LV 420+", "lv": 420},
    {"cell": Vector2i(960, 320), "to": 4, "label": "ABYSSAL LAND • LV 490+", "lv": 490},
    {"cell": Vector2i(840, 440), "to": 5, "label": "SAKURA VALLEY • LV 640+", "lv": 640},
    {"cell": Vector2i(60, 248), "to": 6, "label": "MUSHROOM KINGDOM • LV 700+", "lv": 700},
]
# Wilayah World 1 memakai koordinat desain lama yang dipetakan 2x horizontal dan 4x vertikal ke peta 1024x1024. Sisa wilayah = Hutan Greenwood.
const REG_SNOW := [Vector2(123, 0), Vector2(393, 0), Vector2(393, 57), Vector2(132, 48), Vector2(122, 42)]
const REG_DESERT := [Vector2(0, 72), Vector2(75, 70), Vector2(97, 121), Vector2(170, 123), Vector2(172, 173), Vector2(187, 213), Vector2(167, 200), Vector2(117, 193), Vector2(72, 227), Vector2(0, 233)]
const REG_VOLCANO := [Vector2(57, 245), Vector2(103, 237), Vector2(227, 238), Vector2(233, 217), Vector2(333, 217), Vector2(333, 256), Vector2(57, 256)]
const REG_ENCHANT := [Vector2(345, 158), Vector2(447, 130), Vector2(512, 128), Vector2(512, 256), Vector2(345, 256)]
const PORTAL_ART := {2: "shadow", 3: "undefined", 4: "abyssal", 5: "sakura", 6: "mushroom"}   # World ke-N -> tema aset portal (assets/portals)
const TOWN_RX := 102.0
const TOWN_RY := 87.0

var world_id := 0
var LAIRS: Array = []

# [x0, y0, tipe, varian] ; semua 4x3 tile, menghadap selatan
const PLOTS := [
    [46, 42, "house", 0], [52, 42, "house", 1], [58, 42, "shop", 0], [66, 42, "smith", 0], [72, 42, "house", 2], [78, 42, "house", 3],
    [46, 52, "house", 4], [52, 52, "house", 0], [58, 52, "healer", 0], [66, 52, "gacha", 0], [72, 52, "house", 1], [78, 52, "house", 2],
    [38, 42, "house", 3], [38, 52, "house", 2], [86, 42, "house", 1], [86, 52, "house", 4],
    [30, 42, "house", 2], [30, 52, "house", 4], [94, 42, "house", 0], [94, 52, "house", 3],
    [46, 61, "house", 1], [52, 61, "house", 2], [58, 61, "house", 3], [66, 61, "house", 4], [72, 61, "house", 0], [78, 61, "house", 1],
]
# sprite rumah desa (assets/town) menurut tipe; sisanya bergantian
const TOWN_SPR := {"shop": 5, "healer": 18, "smith": 20, "gacha": 11}
const TOWN_HOUSE_POOL := [1, 2, 3, 4, 6, 7, 8, 9, 10, 12, 13, 14, 15, 16, 17, 19, 21, 22, 23, 24]

var kind := PackedByteArray()
var biome := PackedByteArray()
var ore := {}            # idx -> id bijih (untuk ROCK)
var hill := PackedByteArray()   # 1 = dataran tinggi (hanya hiasan, tetap bisa dilewati)
var hits := {}           # idx -> sisa pukulan
var regrow := {}         # idx -> {"t": detik, "to": K}
var houses: Array = []
var house_soft_cells := PackedByteArray() # bagian visual rumah yang boleh dilewati; baris alas tetap solid
var cbodies := {}        # Vector2i chunk -> StaticBody2D (tabrakan per chunk, digabung jadi kotak besar)
var slots := {}          # Vector2i chunk -> {"vp", "spr", "drawer", "free_in"} (hasil bake)
var _bake_queue: Array = []
var _bake_total := 0
var _pending: Array = []   # chunk yang penggambarnya masih menunggu selesai dirender
var _col_center := Vector2i(-99, -99)
var baked := false
signal baked_all
var textures: Array = []
var dirt_tex: Array = []
var dirt_by_biome: Array = []   # per biome: daftar tekstur jalan tanah
var edge_by_biome: Array = []   # per biome: strip 12 potongan tepi jalan (edges.png)
var plaza_tex: Texture2D
var reachable_mask := PackedByteArray()
var open_by_biome: Array = []
var sd := 0
var _acc := 0.0
var _noise_tree := FastNoiseLite.new()
var _noise_meadow := FastNoiseLite.new()
var _trail_dirty := {}            # chunk yang tabrakannya perlu dibangun ulang setelah jalan kecil digali
var trunk_pts: Array = []        # titik-titik jalan utama (untuk menyambung gubuk)
var safe_zones: Array = []       # Rect2i sel: area gubuk/perumahan (monster tidak muncul di sini)
var castles: Array = []          # kastil/istana tiap biome: {x, y, w, h, vis_h, biome}
var castle_props: Array = []     # dekorasi kastil berdiri (menara, patung, pohon...): {t, p, s}
var light_points: Array = []     # titik api/lampu dekorasi kastil (untuk cahaya malam)
var castle_decals: Array = []    # dekorasi kastil rata di tanah (alun-alun, ubin): {t, p, s}
var _deco_tex := {}
var plaza_cells := {}            # idx sel alun-alun yang tertutup benda (tetap digambar sebagai ubin alun-alun)
var _allow_plaza := false
var _allow_road_deco := false
var castle_by_biome: Array = []  # per biome: sprite kastil (assets/castles/<biome>.png) atau null
var _stream_t := 0.0
var _stream_ck := Vector2i(-99, -99)
var _player_ref = null


func _ready() -> void:
    add_to_group("world")
    world_id = clampi(Game.world_id(), 0, WORLD_BIOMES.size() - 1)
    # Hanya World 1 yang diperluas; world lain tetap memakai ukuran dan koordinat lama.
    if world_id != 0:
        W = 512
        H = 256
        CENTER = Vector2i(256, 128)
        VO = Vector2i(192, 80)
    sd = (int(Game.world_seed) + world_id * 7919) & 0x7fffffff
    LAIRS = LAIRS_W1.duplicate() if world_id == 0 else []
    open_by_biome.resize(IDS.size())
    for bi in IDS.size():
        open_by_biome[bi] = []
    _load_textures()
    _noise_tree.seed = sd + 13
    _noise_tree.frequency = 0.09
    _noise_meadow.seed = sd + 19
    _noise_meadow.frequency = 0.014
    _generate()
    _build_house_soft_mask()
    _build_collision()
    _compute_reachable()
    _queue_bake()


# ------------------------------------------------------------------ util
# Koordinat peta lama (128x96) -> peta baru. vil = bagian desa (geser saja), far = daerah luar (diskala 1.5x)
func vil(c: Vector2i) -> Vector2i:
    return c + VO


func far(c: Vector2i) -> Vector2i:
    var d: Vector2 = Vector2(c - OLD_C) * 1.5
    return CENTER + Vector2i(roundi(d.x * 2.0), roundi(d.y * 4.0))


func _h(x: int, y: int, s: int) -> int:
    var n: int = x * 374761393 + y * 668265263 + s * 1274126177 + sd
    n = (n ^ (n >> 13)) * 1274126177
    return absi(n ^ (n >> 16))


func idx(x: int, y: int) -> int:
    return y * W + x


func cell_of(pos: Vector2) -> Vector2i:
    return Vector2i(floori(pos.x / TILE), floori(pos.y / TILE))


func in_bounds(c: Vector2i) -> bool:
    return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H


func get_kind(c: Vector2i) -> int:
    if not in_bounds(c):
        return K.TREE
    return kind[idx(c.x, c.y)]


func is_solid_kind(k: int) -> bool:
    return k == K.WATER or k == K.TREE or k == K.BUSH or k == K.ROCK or k == K.HOUSE or k == K.CLIFF


func is_solid_cell(c: Vector2i) -> bool:
    return is_solid_kind(get_kind(c))


# Mask hanya untuk fisika: atap/area visual rumah bisa dilewati, alas bangunan tetap menahan pemain.
func _build_house_soft_mask() -> void:
    house_soft_cells = PackedByteArray()
    house_soft_cells.resize(W * H)
    for hs in houses:
        var x0: int = int(hs["x"])
        var y0: int = int(hs["y"])
        var ww: int = int(hs["w"])
        var hh: int = int(hs["h"])
        for yy in range(y0, y0 + maxi(hh - 1, 0)):
            for xx in range(x0, x0 + ww):
                if in_bounds(Vector2i(xx, yy)):
                    house_soft_cells[idx(xx, yy)] = 1


func _collision_solid_cell(c: Vector2i) -> bool:
    if not in_bounds(c):
        return true
    var i: int = idx(c.x, c.y)
    if kind[i] == K.HOUSE and house_soft_cells.size() == W * H and house_soft_cells[i] == 1:
        return false
    return is_solid_kind(kind[i])


func is_solid_at(pos: Vector2) -> bool:
    if has_meta("dungeon_node"):                       # di dalam dungeon: dinding gua (proyektil berhenti di dinding)
        var dg = get_meta("dungeon_node")
        if is_instance_valid(dg) and dg.contains(pos):
            return dg.is_wall_at(pos)
    return _collision_solid_cell(cell_of(pos))


func cell_center(c: Vector2i) -> Vector2:
    return (Vector2(c) + Vector2(0.5, 0.5)) * TILE


func world_size() -> Vector2:
    return Vector2(W * TILE, H * TILE)


func has_biome(b: int) -> bool:
    return (WORLD_BIOMES[world_id] as Array).has(b)


func portals() -> Array:
    if world_id == 0:
        return PORTALS_MAIN
    return [{"cell": PORTAL_W2, "to": 0, "label": "WORLD 1 • KEMBALI", "lv": 1}]


func portal_cell() -> Vector2i:
    return portals()[0]["cell"]


func _portal_dist(c: Vector2) -> float:
    var m := 1.0e9
    for pt in portals():
        m = minf(m, c.distance_to(Vector2(pt["cell"])))
    return m


func _in_poly(x: float, y: float, poly: Array) -> bool:
    return Geometry2D.is_point_in_polygon(Vector2(x, y), PackedVector2Array(poly))


func portal_pos() -> Vector2:
    return cell_center(portal_cell())


# Titik jalan utama dari desa ke tiap wilayah (portal dibuat jalannya terpisah)
func _anchor_points() -> Array:
    var out: Array = []
    if world_id == 0:
        return [Vector2i(512, 100), Vector2i(160, 600), Vector2i(480, 980), Vector2i(900, 720)]
    var n: int = 5 if world_id == 1 else 4
    var r: float = 100.0 if world_id == 1 else 70.0
    for k in n:
        var a: float = -PI + (float(k) + 0.5) * TAU / float(n)
        var c := Vector2i(CENTER.x + roundi(cos(a) * r), CENTER.y + roundi(sin(a) * r))
        out.append(Vector2i(clampi(c.x, 8, W - 9), clampi(c.y, 8, H - 9)))
    return out


func spawn_point() -> Vector2:
    return cell_center(Vector2i(CENTER.x, CENTER.y + 3))


func biome_at(pos: Vector2) -> int:
    var c := cell_of(pos)
    if not in_bounds(c):
        return 1
    return biome[idx(c.x, c.y)]


func in_village(pos: Vector2) -> bool:
    return biome_at(pos) == 0


func lair_center(i: int) -> Vector2:
    return cell_center(LAIRS[i]["cell"])


# ------------------------------------------------------------------ tekstur
func _load_textures() -> void:
    for id in IDS:
        var dir_id: String = "forest" if id == "village" else id
        var dir := "res://assets/biomes/%s/" % dir_id
        textures.append({
            "ground": load(dir + "ground.png"), "ground2": load(dir + "ground2.png"),
            "path": load(dir + "path.png"), "floor": load(dir + "floor.png"),
            "water": load(dir + "water.png"), "tree": load(dir + "tree.png"), "bush": load(dir + "bush.png"),
        })
    # tanah coklat: pakai PNG baru (fallback ke versi kode kalau file hilang)
    dirt_tex = []
    for n in ["dirt", "dirt2", "dirt3"]:
        var dp: String = "res://assets/tiles/%s.png" % n
        if ResourceLoader.exists(dp):
            dirt_tex.append(load(dp))
    if dirt_tex.size() < 3:
        dirt_tex = [_make_dirt(1, Color(0.56, 0.39, 0.23)), _make_dirt(2, Color(0.53, 0.37, 0.21)), _make_dirt(3, Color(0.58, 0.41, 0.25))]
    # jalan tanah per biome (assets/biomes/<biome>/dirt*.png); kalau tidak ada pakai set umum
    dirt_by_biome = []
    edge_by_biome = []
    for id in IDS:
        var did: String = "forest" if id == "village" else id
        var lst: Array = []
        for n in ["dirt", "dirt2", "dirt3", "dirt4"]:
            var bp: String = "res://assets/biomes/%s/%s.png" % [did, n]
            if ResourceLoader.exists(bp):
                lst.append(load(bp))
        if lst.is_empty():
            lst = dirt_tex
        dirt_by_biome.append(lst)
        var ep: String = "res://assets/biomes/%s/edges.png" % did
        edge_by_biome.append(load(ep) if ResourceLoader.exists(ep) else null)
    plaza_tex = load("res://assets/town/plaza.png") if ResourceLoader.exists("res://assets/town/plaza.png") else _make_plaza()
    # sprite kastil per biome (assets/castles/<biome>.png); kalau tidak ada, pakai kotak pengganti
    castle_by_biome = []
    for id in IDS:
        var cp: String = "res://assets/castles/%s.png" % id
        castle_by_biome.append(load(cp) if ResourceLoader.exists(cp) else null)


func _make_dirt(s: int, base: Color) -> ImageTexture:
    var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
    var r := RandomNumberGenerator.new()
    r.seed = s * 7919
    for y in 32:
        for x in 32:
            var c: Color = base
            var n: float = r.randf()
            if n < 0.12:
                c = base.darkened(0.14)
            elif n < 0.22:
                c = base.lightened(0.1)
            img.set_pixel(x, y, c)
    for i in 9:
        var px: int = r.randi_range(1, 29)
        var py: int = r.randi_range(1, 30)
        var pc: Color = Color(0.7, 0.62, 0.52) if i % 2 == 0 else base.darkened(0.3)
        img.set_pixel(px, py, pc)
        img.set_pixel(px + 1, py, pc.darkened(0.15))
    return ImageTexture.create_from_image(img)


func _make_plaza() -> ImageTexture:
    var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
    var r := RandomNumberGenerator.new()
    r.seed = 4242
    for y in 32:
        for x in 32:
            var row: int = y / 8
            var off: int = 0 if row % 2 == 0 else 8
            var edge: bool = (y % 8 == 0) or ((x + off) % 16 == 0)
            var c := Color(0.66, 0.6, 0.52) if not edge else Color(0.42, 0.37, 0.32)
            if not edge and r.randf() < 0.12:
                c = c.darkened(0.08)
            img.set_pixel(x, y, c)
    return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ pembuatan peta
func _generate() -> void:
    kind.resize(W * H)
    biome.resize(W * H)
    var wob := FastNoiseLite.new()
    wob.seed = sd + 3
    wob.frequency = 0.05
    var wob2 := FastNoiseLite.new()
    wob2.seed = sd + 7
    wob2.frequency = 0.05
    for y in H:
        for x in W:
            var dx: float = float(x - CENTER.x)
            var dy: float = float(y - CENTER.y)
            var d: float = sqrt(dx * dx + dy * dy)
            var b := 1
            var ex: float = dx + wob.get_noise_2d(x, y) * 8.0
            var ey: float = dy + wob2.get_noise_2d(x, y) * 8.0
            if (world_id == 0 and (dx * dx) / (TOWN_RX * TOWN_RX) + (dy * dy) / (TOWN_RY * TOWN_RY) < 1.0) or (world_id != 0 and d < 17.5):
                b = 0
            elif world_id >= 2:
                b = int((WORLD_BIOMES[world_id] as Array)[1])
            elif world_id == 1:
                # World 2: lima irisan biome 11-15 mengelilingi desa pos
                var sector2: int = int(floor((atan2(ey, ex) + PI) / TAU * 5.0)) % 5
                b = 11 + sector2
            else:
                # World 1: petak wilayah (garis batas digoyang noise supaya tidak kaku). Sisanya Hutan Greenwood.
                var wx: float = 256.0 + (float(x) - float(CENTER.x)) * 0.5 + wob.get_noise_2d(x, y) * 2.0
                var wy: float = 128.0 + (float(y) - float(CENTER.y)) * 0.25 + wob2.get_noise_2d(x, y) * 1.0
                if _in_poly(wx, wy, REG_SNOW):
                    b = 3
                elif _in_poly(wx, wy, REG_DESERT):
                    b = 2
                elif _in_poly(wx, wy, REG_VOLCANO):
                    b = 4
                elif _in_poly(wx, wy, REG_ENCHANT):
                    b = 8
            biome[idx(x, y)] = b
            kind[idx(x, y)] = K.GROUND

    var rng := RandomNumberGenerator.new()
    rng.seed = sd
    # danau / oasis / lava
    var lakes := {1: 20, 2: 7, 3: 13, 4: 13, 5: 8, 6: 5, 7: 12, 8: 12, 9: 10, 10: 14, 11: 10, 12: 8, 13: 18, 14: 12, 15: 10}
    for b in lakes.keys():
        if not has_biome(int(b)):
            continue
        var made := 0
        var tries := 0
        var want_lakes: int = int(lakes[b]) * (2 if int(b) >= 5 else 1)
        while made < want_lakes and tries < 900:
            tries += 1
            var cx: int = rng.randi_range(5, W - 6)
            var cy: int = rng.randi_range(5, H - 6)
            if biome[idx(cx, cy)] != b:
                continue
            if absi(cx - CENTER.x) < 8 or absi(cy - CENTER.y) < 8:
                continue
            _blob(K.WATER, cx, cy, rng.randi_range(2, 4), rng)
            made += 1
    _blob(K.WATER, 51 + VO.x, 63 + VO.y, 3, rng)   # kolam dekat desa (untuk memancing)

    # pohon, semak, batu
    for y in H:
        for x in W:
            var i := idx(x, y)
            if kind[i] != K.GROUND:
                continue
            var b: int = biome[i]
            var hv: int = _h(x, y, 3)
            var r1: float = float(hv % 1000) / 1000.0
            var r2: float = float((hv / 1000) % 1000) / 1000.0
            var nv: float = _noise_tree.get_noise_2d(x, y)
            var meadow_v: float = _noise_meadow.get_noise_2d(x, y) if b == 1 else 0.0
            var p_tree := 0.0
            var p_bush := 0.0
            var p_rock := 0.0
            match b:
                0:
                    p_tree = 0.012
                    p_bush = 0.03
                1:
                    # Hutan punya kantong padang rumput luas, hutan rapat, dan zona peralihan.
                    if meadow_v > 0.16:
                        p_tree = 0.025
                        p_bush = 0.035
                        p_rock = 0.012
                    elif meadow_v < -0.16:
                        p_tree = 0.52 if nv > -0.15 else 0.17
                        p_bush = 0.06
                        p_rock = 0.02
                    else:
                        p_tree = 0.36 if nv > 0.0 else 0.09
                        p_bush = 0.075
                        p_rock = 0.02
                2:
                    p_tree = 0.05 if nv > 0.2 else 0.012
                    p_bush = 0.05
                    p_rock = 0.03
                3:
                    p_tree = 0.5 if nv > 0.1 else 0.05
                    p_bush = 0.04
                    p_rock = 0.03
                4:
                    p_tree = 0.08 if nv > 0.25 else 0.015
                    p_bush = 0.06
                    p_rock = 0.045
                5:
                    p_tree = 0.18 if nv > -0.1 else 0.04
                    p_bush = 0.10
                    p_rock = 0.07
                6, 7:
                    p_tree = 0.025
                    p_bush = 0.035
                    p_rock = 0.16
                8, 9, 10:
                    p_tree = 0.48 if nv > -0.05 else 0.12
                    p_bush = 0.13
                    p_rock = 0.035
                11, 12, 13, 14, 15:
                    p_tree = 0.28 if nv > 0.0 else 0.06
                    p_bush = 0.10
                    p_rock = 0.12
            if nv < -0.45 and b != 0:
                p_rock += 0.15
            if r1 < p_tree:
                kind[i] = K.TREE
            elif r1 < p_tree + p_bush:
                kind[i] = K.BUSH
            elif r2 < p_rock:
                kind[i] = K.ROCK
                ore[i] = _pick_ore(b, float((hv / 7) % 1000) / 1000.0)

    # jalan tanah berkelok (menyambung desa ke tiap sarang bos), lalu cabang ke gubuk/perumahan
    trunk_pts = []
    for lr in LAIRS:
        var lc: Vector2i = lr["cell"]
        _wind_road(Vector2(CENTER), Vector2(lc), 15.0, 20 + int(lr["biome"]), rng, true, 2)
    # jalan utama ke tiap biome ekspansi / portal
    var ai := 0
    for ap in _anchor_points():
        _wind_road(Vector2(CENTER), Vector2(ap), 15.0, 60 + ai, rng, true, 3)
        ai += 1
    if world_id == 0:
        for pt in PORTALS_MAIN:
            _wind_road(Vector2(CENTER), Vector2(pt["cell"]), 15.0, 90 + ai, rng, true, 3)
            ai += 1
    # jalan melintang di depan rumah desa
    if world_id == 0:           # kota: bersihkan tumbuhan di dalam, lalu jalan melintang kedua + penghubung
        for y in range(CENTER.y - int(TOWN_RY) - 1, CENTER.y + int(TOWN_RY) + 2):
            for x in range(CENTER.x - int(TOWN_RX) - 1, CENTER.x + int(TOWN_RX) + 2):
                var ddx: float = float(x - CENTER.x) / TOWN_RX
                var ddy: float = float(y - CENTER.y) / TOWN_RY
                if ddx * ddx + ddy * ddy < 1.0 and in_bounds(Vector2i(x, y)):
                    var tk: int = kind[idx(x, y)]
                    if tk == K.TREE or tk == K.BUSH or tk == K.ROCK or tk == K.STUMP:
                        kind[idx(x, y)] = K.GROUND
                        ore.erase(idx(x, y))
        for x in range(CENTER.x - 54, CENTER.x + 55):
            _road(x, 66 + VO.y)
            _road(x, 67 + VO.y)
        for gx2 in [50, 56, 70, 76]:
            for y in range(58 + VO.y, 66 + VO.y):
                _road(gx2 + VO.x, y)
                _road(gx2 + 1 + VO.x, y)
    for x in range((28 if world_id == 0 else 36) + VO.x, (100 if world_id == 0 else 93) + VO.x):
        _road(x, 57 + VO.y)
        _road(x, 58 + VO.y)
    # alun-alun (lebih luas di kota)
    var px0: int = 54 if world_id == 0 else 60
    var px1: int = 75 if world_id == 0 else 68
    var py1: int = 52 if world_id == 0 else 50
    for y in range(46 + VO.y, py1 + VO.y):
        for x in range(px0 + VO.x, px1 + VO.x):
            kind[idx(x, y)] = K.PLAZA
    # rumah desa
    for pl in PLOTS:
        var x0: int = int(pl[0]) + VO.x
        var y0: int = int(pl[1]) + VO.y
        for yy in 3:
            for xx in 4:
                kind[idx(x0 + xx, y0 + yy)] = K.HOUSE
        var hspr: String = ""
        if world_id == 0:
            # Sebagian rumah di jalan kota memakai siluet rumah samping dari atlas baru;
            # rumah lain tetap memakai sprite lama agar kota tidak terlihat seragam.
            if houses.size() == 2 or houses.size() == 14:
                hspr = "res://assets/houses/b1_blue.png" if houses.size() == 2 else "res://assets/houses/b1_red.png"
            else:
                var hn: int = int(TOWN_SPR[pl[2]]) if TOWN_SPR.has(pl[2]) else int(TOWN_HOUSE_POOL[(houses.size() * 7 + int(pl[3])) % TOWN_HOUSE_POOL.size()])
                hspr = "res://assets/town/house_%02d.png" % hn
        houses.append({"x": x0, "y": y0, "w": 4, "h": 3, "kind": pl[2], "variant": pl[3], "spr": hspr})
        var north: bool = y0 < CENTER.y
        var yy2: int = y0 + 3
        var lim: int = (CENTER.y - 1) if north else (57 + VO.y)
        if y0 >= 61 + VO.y:
            lim = y0
        while yy2 < lim:
            _road(x0 + 1, yy2)
            _road(x0 + 2, yy2)
            yy2 += 1
    if world_id == 0:
        _place_town_houses(rng)


# Perluasan ibu kota: target 650 rumah termasuk plot inti.
# Lot 4x3 tile disusun dalam blok padat dengan gang lokal yang saling terhubung.
func _place_town_houses(rng: RandomNumberGenerator) -> void:
    # Kota dibangun dari jaringan jalan terlebih dahulu, baru lot rumah ditempatkan.
    var target: int = 650
    var x_min: int = CENTER.x - int(TOWN_RX) + 5
    var x_max: int = CENTER.x + int(TOWN_RX) - 5
    var y_min: int = CENTER.y - int(TOWN_RY) + 5
    var y_max: int = CENTER.y + int(TOWN_RY) - 5

    # Boulevard kerajaan utara-selatan dan jalan utama timur-barat.
    for y in range(CENTER.y - int(TOWN_RY) - 3, CENTER.y + int(TOWN_RY) + 4):
        for x in range(CENTER.x - 2, CENTER.x + 2):
            _road(x, y)
    for x in range(CENTER.x - int(TOWN_RX) - 3, CENTER.x + int(TOWN_RX) + 4):
        for y in range(CENTER.y - 2, CENTER.y + 2):
            _road(x, y)

    # Jalan distrik lebar dua tile; membentuk blok yang saling terhubung.
    for sx in range(x_min + 15, x_max - 2, 60):
        for y in range(y_min - 2, y_max + 2):
            _road(sx, y)
            _road(sx + 1, y)
    for sy in range(y_min + 12, y_max - 2, 40):
        for x in range(x_min - 2, x_max + 2):
            _road(x, sy)
            _road(x, sy + 1)

    # Kumpulkan lot 4x3 tile dengan gang satu tile di sela-selanya.
    # Urutan deterministik diacak berdasarkan koordinat agar rumah tersebar merata,
    # bukan memenuhi satu sisi kota lebih dahulu.
    var lots: Array[Vector2i] = []
    for y0 in range(y_min, y_max - 3, 4):
        for x0 in range(x_min, x_max - 4, 5):
            # Pusat kerajaan disisakan untuk kastil, gereja, alun-alun, dan jalan prosesi.
            if absi(x0 + 2 - CENTER.x) < 20 and absi(y0 + 1 - CENTER.y) < 30:
                continue
            var fits: bool = true
            for yy in range(y0, y0 + 3):
                for xx in range(x0, x0 + 4):
                    if not in_bounds(Vector2i(xx, yy)):
                        fits = false
                        break
                    var ex: float = float(xx - CENTER.x) / (TOWN_RX - 2.0)
                    var ey: float = float(yy - CENTER.y) / (TOWN_RY - 2.0)
                    if ex * ex + ey * ey > 0.86 or biome[idx(xx, yy)] != 0 or kind[idx(xx, yy)] != K.GROUND:
                        fits = false
                        break
                if not fits:
                    break
            if fits:
                lots.append(Vector2i(x0, y0))
    lots.sort_custom(func(a: Vector2i, b: Vector2i): return _h(a.x, a.y, 91) < _h(b.x, b.y, 91))

    for lot in lots:
        if houses.size() >= target:
            break
        var x0: int = lot.x
        var y0: int = lot.y
        var fits: bool = true
        for yy in range(y0, y0 + 3):
            for xx in range(x0, x0 + 4):
                if kind[idx(xx, yy)] != K.GROUND:
                    fits = false
                    break
            if not fits:
                break
        if not fits:
            continue

        var variant_seed: int = _h(x0, y0, 37)
        var house_no: int = int(TOWN_HOUSE_POOL[(houses.size() * 7 + variant_seed) % TOWN_HOUSE_POOL.size()])
        var sprite_path: String = "res://assets/town/house_%02d.png" % house_no
        var ax: int = absi(x0 - CENTER.x)
        var ay: int = absi(y0 - CENTER.y)
        var district: String = "residential"
        if ax < 34 and ay < 38:
            district = "market"
        elif y0 > CENTER.y + 22:
            district = "outer"
        elif x0 < CENTER.x - 30:
            district = "craft_west"
        elif x0 > CENTER.x + 30:
            district = "craft_east"

        for yy in range(y0, y0 + 3):
            for xx in range(x0, x0 + 4):
                kind[idx(xx, yy)] = K.HOUSE
        houses.append({
            "x": x0, "y": y0, "w": 4, "h": 3,
            "kind": "house", "variant": variant_seed % 5,
            "spr": sprite_path, "district": district
        })

        # Gang depan dan samping setiap rumah menyatu menjadi jaringan lokal.
        for yy in range(y0, y0 + 3):
            _road(x0 + 4, yy)
        for xx in range(x0, x0 + 5):
            _road(xx, y0 + 3)

    # Pass kedua mengisi celah lot yang tersisa dengan grid lebih rapat.
    # Jalan yang sudah ada tetap dipertahankan; sel yang bukan tanah kosong tidak akan ditimpa.
    for y0 in range(y_min, y_max - 3, 3):
        if houses.size() >= target:
            break
        for x0 in range(x_min, x_max - 4, 4):
            if houses.size() >= target:
                break
            if absi(x0 + 2 - CENTER.x) < 20 and absi(y0 + 1 - CENTER.y) < 30:
                continue
            var fits_dense := true
            for yy in range(y0, y0 + 3):
                for xx in range(x0, x0 + 4):
                    if not in_bounds(Vector2i(xx, yy)) or biome[idx(xx, yy)] != 0 or kind[idx(xx, yy)] != K.GROUND:
                        fits_dense = false
                        break
                if not fits_dense:
                    break
            if not fits_dense:
                continue
            var variant_seed_dense: int = _h(x0, y0, 137)
            var house_no_dense: int = int(TOWN_HOUSE_POOL[(houses.size() * 11 + variant_seed_dense) % TOWN_HOUSE_POOL.size()])
            var ax_dense: int = absi(x0 - CENTER.x)
            var ay_dense: int = absi(y0 - CENTER.y)
            var district_dense: String = "residential"
            if ax_dense < 34 and ay_dense < 38:
                district_dense = "market"
            elif y0 > CENTER.y + 22:
                district_dense = "outer"
            elif x0 < CENTER.x - 30:
                district_dense = "craft_west"
            elif x0 > CENTER.x + 30:
                district_dense = "craft_east"
            for yy in range(y0, y0 + 3):
                for xx in range(x0, x0 + 4):
                    kind[idx(xx, yy)] = K.HOUSE
            houses.append({
                "x": x0, "y": y0, "w": 4, "h": 3,
                "kind": "house", "variant": variant_seed_dense % 5,
                "spr": "res://assets/town/house_%02d.png" % house_no_dense,
                "district": district_dense
            })
            for yy in range(y0, y0 + 3):
                _road(x0 + 4, yy)
            for xx in range(x0, x0 + 5):
                _road(xx, y0 + 3)

    # Pass ketiga mencari lot pada setiap tile yang masih kosong. Ini mengisi celah tidak beraturan
    # tanpa menimpa jalan, rumah, plaza, air, atau area inti kerajaan.
    for y0 in range(y_min, y_max - 3):
        if houses.size() >= target:
            break
        for x0 in range(x_min, x_max - 4):
            if houses.size() >= target:
                break
            if absi(x0 + 2 - CENTER.x) < 20 and absi(y0 + 1 - CENTER.y) < 30:
                continue
            var ex_dense: float = float(x0 + 2 - CENTER.x) / (TOWN_RX - 2.0)
            var ey_dense: float = float(y0 + 1 - CENTER.y) / (TOWN_RY - 2.0)
            if ex_dense * ex_dense + ey_dense * ey_dense > 0.99:
                continue
            var fits_irregular := true
            for yy in range(y0, y0 + 3):
                for xx in range(x0, x0 + 4):
                    if not in_bounds(Vector2i(xx, yy)) or biome[idx(xx, yy)] != 0 or kind[idx(xx, yy)] != K.GROUND:
                        fits_irregular = false
                        break
                if not fits_irregular:
                    break
            if not fits_irregular:
                continue
            var seed_irregular: int = _h(x0, y0, 211)
            var no_irregular: int = int(TOWN_HOUSE_POOL[(houses.size() * 13 + seed_irregular) % TOWN_HOUSE_POOL.size()])
            var dx_irregular: int = absi(x0 - CENTER.x)
            var dy_irregular: int = absi(y0 - CENTER.y)
            var district_irregular: String = "residential"
            if dx_irregular < 34 and dy_irregular < 38:
                district_irregular = "market"
            elif y0 > CENTER.y + 22:
                district_irregular = "outer"
            elif x0 < CENTER.x - 30:
                district_irregular = "craft_west"
            elif x0 > CENTER.x + 30:
                district_irregular = "craft_east"
            for yy in range(y0, y0 + 3):
                for xx in range(x0, x0 + 4):
                    kind[idx(xx, yy)] = K.HOUSE
            houses.append({
                "x": x0, "y": y0, "w": 4, "h": 3,
                "kind": "house", "variant": seed_irregular % 5,
                "spr": "res://assets/town/house_%02d.png" % no_irregular,
                "district": district_irregular
            })
            for yy in range(y0, y0 + 3):
                _road(x0 + 4, yy)
            for xx in range(x0, x0 + 5):
                _road(xx, y0 + 3)

    if houses.size() < target:
        push_warning("Ibu kota hanya berhasil menempatkan %d dari target %d rumah" % [houses.size(), target])

    # Sambungkan empat gerbang kota ke jaringan jalan dunia di luar tembok.
    var city_gates: Array[Vector2i] = [
        Vector2i(CENTER.x, CENTER.y - int(TOWN_RY)),
        Vector2i(CENTER.x + int(TOWN_RX), CENTER.y),
        Vector2i(CENTER.x, CENTER.y + int(TOWN_RY)),
        Vector2i(CENTER.x - int(TOWN_RX), CENTER.y)
    ]
    var exits: Array = _anchor_points()
    for portal in PORTALS_MAIN:
        exits.append(portal["cell"])
    for gi in city_gates.size():
        var best_exit: Vector2i = exits[0]
        var best_dist: float = 1.0e9
        for exit_cell in exits:
            var d: float = Vector2(city_gates[gi]).distance_to(Vector2(exit_cell))
            if d < best_dist:
                best_dist = d
                best_exit = exit_cell
        _wind_road(Vector2(city_gates[gi]), Vector2(best_exit), 12.0, 810 + gi, rng, true, 2)

    # lahan portal dibersihkan
    for pt in portals():
        var pc: Vector2i = pt["cell"]
        for yy in range(pc.y - 5, pc.y + 6):
            for xx in range(pc.x - 5, pc.x + 6):
                if Vector2(xx - pc.x, yy - pc.y).length() <= 4.6 and in_bounds(Vector2i(xx, yy)):
                    var pidx := idx(xx, yy)
                    kind[pidx] = K.GROUND
                    ore.erase(pidx)
    _place_castles(rng)          # kastil dulu (di pusat tiap biome), lalu pos/perumahan menjauhinya
    if world_id == 0:
        _town_deco()
    _portal_deco()
    _place_shortcuts(rng)
    _place_outposts(rng)
    _thin_thickets()
    # sarang bos
    for lr in LAIRS:
        var lc: Vector2i = lr["cell"]
        for yy in range(lc.y - 6, lc.y + 7):
            for xx in range(lc.x - 6, lc.x + 7):
                if Vector2(xx - lc.x, yy - lc.y).length() <= 6.2 and in_bounds(Vector2i(xx, yy)):
                    var ii := idx(xx, yy)
                    if kind[ii] != K.DIRT:
                        kind[ii] = K.GROUND
    # tepi peta
    for y in H:
        for x in W:
            if x < 2 or y < 2 or x >= W - 2 or y >= H - 2:
                kind[idx(x, y)] = K.TREE
    _place_hills()
    _place_ridges()


# ------------------------------------------------------------------ bukit & tebing
# Sel yang aman dipakai untuk relief: bukan jalan/rumah/air/alun-alun di sekitarnya dan jauh dari desa, portal, sarang bos.
func _relief_ok(x: int, y: int, margin: int) -> bool:
    if x < 6 or y < 6 or x >= W - 6 or y >= H - 6:
        return false
    if Vector2(x - CENTER.x, y - CENTER.y).length() < 24.0:
        return false
    if biome[idx(x, y)] == 0 or _in_safe_zone(x, y):
        return false
    if _portal_dist(Vector2(x, y)) < 12.0:
        return false
    for lr in LAIRS:
        var lc: Vector2i = lr["cell"]
        if Vector2(x - lc.x, y - lc.y).length() < 12.0:
            return false
    for dy in range(-margin, margin + 1):
        for dx in range(-margin, margin + 1):
            var k: int = kind[idx(x + dx, y + dy)]
            if k == K.DIRT or k == K.PLAZA or k == K.HOUSE or k == K.WATER or k == K.CLIFF:
                return false
    return true


# Kontur bukit dekoratif yang tetap bisa dilewati. Noise skala besar membentuk
# punggung bukit menyambung; noise kecil memecah tepinya agar tidak kotak.
func _place_hills() -> void:
    hill = PackedByteArray()
    hill.resize(W * H)
    var broad := FastNoiseLite.new()
    broad.seed = sd + 41
    broad.frequency = 0.022
    broad.fractal_octaves = 3
    broad.fractal_gain = 0.55
    var detail := FastNoiseLite.new()
    detail.seed = sd + 143
    detail.frequency = 0.085
    for y in range(7, H - 7):
        for x in range(7, W - 7):
            if not _relief_ok(x, y, 1):
                continue
            var large: float = broad.get_noise_2d(x, y)
            var small: float = detail.get_noise_2d(x, y)
            if large > 0.12 and small > -0.48:
                hill[idx(x, y)] = 1


# Punggung tebing (menghalangi): tembok pendek 2 baris dengan celah, supaya peta terasa bertingkat tanpa menutup jalan.
func _place_ridges() -> void:
    var rr := RandomNumberGenerator.new()
    rr.seed = sd + 77
    var placed := 0
    var tries := 0
    while placed < 300 and tries < 9000:
        tries += 1
        var x0: int = rr.randi_range(8, W - 9)
        var y0: int = rr.randi_range(8, H - 9)
        var horiz: bool = rr.randf() < 0.7
        var ln: int = rr.randi_range(9, 16) if horiz else rr.randi_range(5, 8)
        var gap: int = ln / 2
        var cells: Array = []
        var ok := true
        for i in ln:
            if i == gap or i == gap + 1:
                continue
            var yy: int = y0 + int(round(sin(float(i) * 0.5 + float(x0)) * 1.0)) if horiz else y0 + i
            var xx: int = x0 + i if horiz else x0
            if not _relief_ok(xx, yy, 3) or (horiz and not _relief_ok(xx, yy + 1, 3)):
                ok = false
                break
            cells.append(Vector2i(xx, yy))
            if horiz:
                cells.append(Vector2i(xx, yy + 1))
        if not ok:
            continue
        for c in cells:
            var ci: int = idx(c.x, c.y)
            kind[ci] = K.CLIFF
            ore.erase(ci)
        placed += 1


# ------------------------------------------------------------------ kastil / kerajaan
# Satu kastil di tiap biome ekspansi (id >= 5). Ukuran tapak dihitung dari sprite-nya:
# lebar = lebar sprite (tile) - 1, tinggi tapak (padat) = 60% tinggi sprite, sisanya menjulang di atas.
func _place_castles(rng: RandomNumberGenerator) -> void:
    castles = []
    castle_props = []
    castle_decals = []
    light_points = []
    for b in range(1, IDS.size()):
        if not has_biome(b):
            continue
        var tex: Texture2D = castle_by_biome[b]
        var cw := 7
        var ch := 4
        var vis_h := 6
        if tex != null:
            cw = maxi(4, int(tex.get_width() / TILE) - 1)
            vis_h = int(ceil(float(tex.get_height()) / float(TILE)))
            ch = maxi(3, int(float(vis_h) * 0.6))
        var site: Vector2i = _find_castle_site(b, cw, ch, vis_h, rng)
        if b == 1 and world_id == 0:
            site = Vector2i(CENTER.x - cw / 2, 106)      # kastil Greenwood: di tengah wilayah pemula, di belakang kota
        if site.x < 0:
            continue
        _build_castle(site, cw, ch, vis_h, b, rng)


# Kastil diletakkan di PUSAT tiap biome: rata-rata posisi semua sel biome itu, lalu cari lokasi valid
# terdekat dari pusat dengan menyusuri cincin yang makin lebar.
func _find_castle_site(b: int, cw: int, ch: int, vis_h: int, _rng: RandomNumberGenerator) -> Vector2i:
    var up: int = vis_h - ch                       # bagian sprite yang menjulang di atas tapak
    var sx := 0.0
    var sy := 0.0
    var n := 0
    for y in range(4, H - 4):
        for x in range(4, W - 4):
            if biome[idx(x, y)] == b:
                sx += float(x)
                sy += float(y)
                n += 1
    if n == 0:
        return Vector2i(-1, -1)
    var ctr := Vector2(sx / float(n), sy / float(n))
    var pc := Vector2(portal_cell())
    for pass_i in 2:                               # putaran ke-2 lebih longgar terhadap sarang bos
        var lair_gap: float = 20.0 if pass_i == 0 else 10.0
        for rad in range(0, 80, 2):
            var steps: int = 1 if rad == 0 else maxi(8, rad * 2)
            for s in steps:
                var cc: Vector2 = ctr + Vector2.from_angle(TAU * float(s) / float(steps)) * float(rad)
                var x: int = roundi(cc.x) - cw / 2
                var y: int = roundi(cc.y) - ch / 2
                if x < 10 or y < up + 8 or x > W - 11 - cw or y > H - 14 - ch:
                    continue
                if _castle_fits(x, y, cw, ch, up, vis_h, b, lair_gap, pc):
                    return Vector2i(x, y)
    push_warning("Kastil biome %d tidak menemukan lokasi" % b)
    return Vector2i(-1, -1)


func _castle_fits(x: int, y: int, cw: int, ch: int, up: int, vis_h: int, b: int, lair_gap: float, pc: Vector2) -> bool:
    for yy in [y - up, y, y + ch + 4]:
        for xx in [x, x + cw / 2, x + cw]:
            if biome[idx(xx, yy)] != b:
                return false
    var c := Vector2i(x, y)
    if _portal_dist(Vector2(c)) < 24.0:
        return false
    for lr in LAIRS:
        if Vector2(c - Vector2i(lr["cell"])).length() < lair_gap:
            return false
    var area := Rect2i(x - 12, y - up - 5, cw + 24, vis_h + 22)
    for sz in safe_zones:
        if area.intersects(sz):
            return false
    for yy in range(y - up - 3, y + ch + 6):
        for xx in range(x - 3, x + cw + 4):
            if kind[idx(xx, yy)] == K.WATER:
                return false
    return true


func _build_castle(site: Vector2i, cw: int, ch: int, vis_h: int, b: int, rng: RandomNumberGenerator) -> void:
    var up: int = vis_h - ch
    # bersihkan lahan (pohon/semak/batu)
    for yy in range(site.y - up - 3, site.y + ch + 6):
        for xx in range(site.x - 3, site.x + cw + 4):
            var i := idx(xx, yy)
            if kind[i] != K.WATER:
                kind[i] = K.GROUND
                ore.erase(i)
    # tapak kastil (padat)
    for yy in ch:
        for xx in cw:
            kind[idx(site.x + xx, site.y + yy)] = K.HOUSE
    # jalan dari gerbang
    var gx: int = site.x + cw / 2 - 1
    for yy in range(site.y + ch, site.y + ch + 3):
        _road(gx, yy)
        _road(gx + 1, yy)
    castles.append({"x": site.x, "y": site.y, "w": cw, "h": ch, "vis_h": vis_h, "biome": b})
    safe_zones.append(Rect2i(site.x - 12, site.y - up - 5, cw + 24, vis_h + 22))
    # jalan utama dari desa ke gerbang kastil (kastil di pusat biome = tujuan jalan utama)
    var start := Vector2i(gx, site.y + ch + 3)
    _wind_road(Vector2(CENTER), Vector2(start), 15.0, 300 + site.x * 5 + site.y, rng, true, 3)
    _castle_deco(site, cw, ch, vis_h, b)


var _edge_cache := {}
var _gcol_cache := {}
var _tone: FastNoiseLite = null


# Warna rata-rata seluruh tekstur tanah biome (untuk gradasi perbatasan & rumput)
func _gcol(b: int) -> Color:
    if _gcol_cache.has(b):
        return _gcol_cache[b]
    var col: Color = MAP_COL[b]
    var t: Texture2D = textures[b]["ground"]
    var img: Image = t.get_image() if t != null else null
    if img != null and not img.is_empty():
        if img.is_compressed():
            img.decompress()
        var r := Vector3.ZERO
        var n := 0
        for yy in range(0, img.get_height(), 2):
            for xx in range(0, img.get_width(), 2):
                var px: Color = img.get_pixel(xx, yy)
                r += Vector3(px.r, px.g, px.b)
                n += 1
        if n > 0:
            col = Color(r.x / n, r.y / n, r.z / n)
    _gcol_cache[b] = col
    return col


# Perbatasan biome: gradasi lembut warna tanah tetangga masuk ke tile (bukan tambalan tile acak)
func _biome_edge(ci: CanvasItem, pos: Vector2, nb: int, d: Vector2i, hv: int) -> void:
    var col: Color = _gcol(nb)
    var w: float = 9.0 + float(hv % 8)
    var c0 := Color(col.r, col.g, col.b, 0.7)
    var c1 := Color(col.r, col.g, col.b, 0.0)
    var T: float = float(TILE)
    var pts := PackedVector2Array()
    var cols := PackedColorArray()
    if d.x == 1:
        pts = PackedVector2Array([Vector2(T - w, 0), Vector2(T, 0), Vector2(T, T), Vector2(T - w, T)])
        cols = PackedColorArray([c1, c0, c0, c1])
    elif d.x == -1:
        pts = PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, T), Vector2(0, T)])
        cols = PackedColorArray([c0, c1, c1, c0])
    elif d.y == 1:
        pts = PackedVector2Array([Vector2(0, T - w), Vector2(T, T - w), Vector2(T, T), Vector2(0, T)])
        cols = PackedColorArray([c1, c1, c0, c0])
    else:
        pts = PackedVector2Array([Vector2(0, 0), Vector2(T, 0), Vector2(T, w), Vector2(0, w)])
        cols = PackedColorArray([c0, c0, c1, c1])
    for i in pts.size():
        pts[i] += pos
    ci.draw_polygon(pts, cols)


# Variasi tanah tambahan di semua biome: kerikil, rumput/ilalang kecil, bercak tanah gelap
func _decor_extra(ci: CanvasItem, b: int, pos: Vector2, x: int, y: int) -> void:
    var hv: int = _h(x, y, 7)
    var r: float = float(hv % 1000) / 1000.0
    var g: Color = _gcol(b)
    if r < 0.05:
        var px: float = pos.x + float((hv / 7) % 24) + 3.0
        var py: float = pos.y + float((hv / 31) % 22) + 6.0
        var st: Color = g.lerp(Color(0.6, 0.6, 0.62), 0.55)
        ci.draw_rect(Rect2(px, py, 3, 2), st.darkened(0.15))
        ci.draw_rect(Rect2(px, py, 2, 1), st.lightened(0.25))
        if hv % 3 == 0:
            ci.draw_rect(Rect2(px + 4, py + 1, 2, 1), st.darkened(0.25))
    elif r < 0.14:
        var gx: float = pos.x + float((hv / 7) % 24) + 3.0
        var gy: float = pos.y + float((hv / 31) % 18) + 12.0
        for j in 4:
            var lean: float = float(((hv >> j) & 3) - 1)
            ci.draw_line(Vector2(gx + float(j) * 1.5, gy), Vector2(gx + float(j) * 1.5 + lean, gy - 4.0 - float(j % 2)), g.lightened(0.18 + 0.06 * float(j)), 1.0)
    elif r < 0.17:
        Art.ellipse(ci, Vector2(pos.x + float((hv / 7) % 20) + 6.0, pos.y + float((hv / 31) % 18) + 8.0), 6.0, 3.2, Color(g.r * 0.6, g.g * 0.55, g.b * 0.55, 0.22), 10)


# Pinggir jalan: bayangan tipis + helai rumput menjulur ke jalan
func _road_fringe(ci: CanvasItem, x: int, y: int, pos: Vector2, b: int, hv: int) -> void:
    var gcol: Color = _gcol(b).lightened(0.12)
    var T: float = float(TILE)
    for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
        if _is_path(x + d.x, y + d.y):
            continue
        var n: int = 2 + (hv + d.x * 3 + d.y * 7) % 3
        for j in n:
            var t: float = (float(((hv >> (j * 3)) & 15)) + 1.0) / 17.0 * (T - 6.0) + 3.0
            var bp: Vector2
            var dir: Vector2
            if d.y == -1:
                bp = pos + Vector2(t, 1)
                dir = Vector2(0.4, 1)
            elif d.y == 1:
                bp = pos + Vector2(t, T - 1)
                dir = Vector2(-0.4, -1)
            elif d.x == 1:
                bp = pos + Vector2(T - 1, t)
                dir = Vector2(-1, 0.4)
            else:
                bp = pos + Vector2(1, t)
                dir = Vector2(1, -0.4)
            ci.draw_line(bp, bp + dir * 3.0, gcol, 1.0)
            ci.draw_line(bp + Vector2(1, 0), bp + Vector2(1, 0) + dir * 2.0, gcol.darkened(0.15), 1.0)


# Pohon/semak: skala, cermin, dan warna sedikit berbeda per sel (tidak terlihat berulang)
func _draw_obj_var(ci: CanvasItem, t: Texture2D, pos: Vector2, hv: int) -> void:
    var sz: Vector2 = t.get_size()
    var sc: float = 0.9 + float(hv % 21) / 100.0
    var w: float = sz.x * sc
    var h: float = sz.y * sc
    var flip: bool = (hv / 21) % 2 == 0
    var v: float = 0.9 + float((hv / 7) % 17) / 100.0
    var tint := Color(v * (1.0 + float((hv / 3) % 5 - 2) * 0.012), v, v * (1.0 - float((hv / 5) % 5 - 2) * 0.012))
    if flip:
        # cermin lewat transform (lebar negatif di draw_texture_rect tidak dijamin tergambar di semua renderer)
        ci.draw_set_transform(Vector2(pos.x + float(TILE) / 2.0, 0.0), 0.0, Vector2(-1.0, 1.0))
        ci.draw_texture_rect(t, Rect2(-w / 2.0, pos.y + float(TILE) - h, w, h), false, tint)
        ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    else:
        ci.draw_texture_rect(t, Rect2(pos.x + float(TILE) / 2.0 - w / 2.0, pos.y + float(TILE) - h, w, h), false, tint)


func _tone_at(x: int, y: int) -> float:
    if _tone == null:
        _tone = FastNoiseLite.new()
        _tone.seed = 4242
        _tone.frequency = 0.035
    return _tone.get_noise_2d(float(x), float(y))



# Warna rata-rata tepi bawah sprite (untuk menyatukan alas bangunan dengan tanah)
func _edge_col(t: Texture2D, fallback: Color) -> Color:
    if t == null:
        return fallback
    if _edge_cache.has(t):
        return _edge_cache[t]
    var col: Color = fallback
    var img: Image = t.get_image()
    if img != null and not img.is_empty():
        if img.is_compressed():
            img.decompress()
        var r := Vector3.ZERO
        var n := 0
        var h: int = img.get_height()
        for yy in range(maxi(0, h - 14), h):
            for xx in range(0, img.get_width(), 3):
                var px: Color = img.get_pixel(xx, yy)
                if px.a > 0.9:
                    r += Vector3(px.r, px.g, px.b)
                    n += 1
        if n > 8:
            col = Color(r.x / n, r.y / n, r.z / n)
    _edge_cache[t] = col
    return col


# Alas bangunan melebur ke tanah: lingkaran lembut berlapis + kerikil/rumput kecil di tepi
func _apron(ci: CanvasItem, cx: float, by: float, rx: float, col: Color, seed_v: int) -> void:
    var ry: float = clampf(rx * 0.2, 6.0, 16.0)
    for k in 5:
        var f: float = 1.0 - 0.14 * float(k)
        Art.ellipse(ci, Vector2(cx, by), rx * f, ry * f, Color(col.r, col.g, col.b, 0.13), 22)
    var rr := RandomNumberGenerator.new()
    rr.seed = seed_v
    for i in int(rx / 5.0):
        var px: float = cx + rr.randf_range(-rx, rx) * 0.95
        var py: float = by + rr.randf_range(-ry, ry) * 0.9
        var tone: float = rr.randf_range(0.7, 1.25)
        var c2 := Color(clampf(col.r * tone, 0, 1), clampf(col.g * tone, 0, 1), clampf(col.b * tone, 0, 1), 0.85)
        if rr.randf() < 0.5:
            ci.draw_rect(Rect2(px, py, 2.0, 2.0), c2)
        else:
            ci.draw_rect(Rect2(px, py, 1.0, 3.0), c2)
            ci.draw_rect(Rect2(px + 2.0, py + 1.0, 1.0, 2.0), c2)


func _dtex(path: String) -> Texture2D:
    if not _deco_tex.has(path):
        _deco_tex[path] = load(path) if ResourceLoader.exists(path) else null
    return _deco_tex[path]


# Pasang satu benda dekorasi berdiri: alasnya (footprint) harus tanah kosong & tidak menimpa benda lain.
func _put(path: String, cx: float, by: float, keep: Array, solid_frac: float = -1.0, rows: int = 0) -> bool:
    var t: Texture2D = _dtex(path)
    if t == null:
        return false
    var sz: Vector2 = t.get_size()
    var fw: float = minf(sz.x * 0.7, 64.0) if solid_frac < 0.0 else sz.x * solid_frac
    var nrow: int = rows if rows > 0 else (1 if sz.y < 90.0 else 2)
    var x0: int = int(floor((cx - fw / 2.0) / TILE))
    var x1: int = int(floor((cx + fw / 2.0 - 1.0) / TILE))
    var fy: int = int(floor((by - 2.0) / TILE))
    var cells: Array = []
    for yy in range(fy - nrow + 1, fy + 1):
        for xx in range(x0, x1 + 1):
            if not in_bounds(Vector2i(xx, yy)):
                return false
            var kk: int = kind[idx(xx, yy)]
            var road_ok: bool = _allow_road_deco and kk == K.DIRT
            if kk != K.GROUND and not (_allow_plaza and kk == K.PLAZA) and not road_ok:
                return false
            cells.append(idx(xx, yy))
    var fr := Rect2(float(x0 * TILE), float((fy - nrow + 1) * TILE), float((x1 - x0 + 1) * TILE), float(nrow * TILE))
    for kr in keep:
        if fr.intersects(kr):
            return false
    for c in cells:
        if kind[c] == K.PLAZA or kind[c] == K.DIRT:
            plaza_cells[c] = true
        kind[c] = K.HOUSE
    keep.append(fr)
    castle_props.append({"t": path, "p": Vector2(cx - sz.x / 2.0, by - sz.y), "s": sz, "by": by})
    if path.contains("/lights_") or path.contains("/special_"):
        light_points.append(Vector2(cx, by - sz.y * 0.72))
    return true


func _put_near(path: String, cx: float, by: float, keep: Array, solid_frac: float = -1.0, rows: int = 0) -> bool:
    for off in [Vector2(0, 0), Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16), Vector2(32, 0), Vector2(-32, 0), Vector2(24, 24), Vector2(-24, 24)]:
        if _put(path, cx + off.x, by + off.y, keep, solid_frac, rows):
            return true
    return false


func _decal(path: String, cx: float, top: float) -> void:
    var t: Texture2D = _dtex(path)
    if t == null:
        return
    var sz: Vector2 = t.get_size()
    castle_decals.append({"t": path, "p": Vector2(cx - sz.x / 2.0, top), "s": sz})


# Semua dekorasi dari atlas kastil dipasang di sekitar kastil: alun-alun & ubin di depan gerbang, patung,
# lampu, panji, air mancur/kios di tepi, menara & tembok berjajar di sisi, balai samping, dan benda alam
# (pohon, semak, batu, pagar...) tersebar di sekeliling. Semua deterministik dari posisi kastil.
func _castle_deco(site: Vector2i, cw: int, ch: int, vis_h: int, b: int) -> void:
    var id: String = IDS[b]
    var deco_id: String = "forest" if id == "enchanted" else id
    if not CastleDeco.DATA.has(deco_id):
        return
    var D: Dictionary = CastleDeco.DATA[deco_id]
    var r := RandomNumberGenerator.new()
    r.seed = site.x * 7919 + site.y * 104729 + b * 31
    var up: int = vis_h - ch
    # lahan sekeliling dibersihkan dari pohon/semak/batu/tebing (air tetap)
    for yy in range(site.y - up - 4, site.y + ch + 15):
        for xx in range(site.x - 12, site.x + cw + 13):
            if not in_bounds(Vector2i(xx, yy)):
                continue
            var ci2 := idx(xx, yy)
            var k0: int = kind[ci2]
            if k0 == K.TREE or k0 == K.BUSH or k0 == K.ROCK or k0 == K.STUMP or k0 == K.CLIFF:
                kind[ci2] = K.GROUND
                ore.erase(ci2)
            if hill.size() == W * H:
                hill[ci2] = 0
    var cxp: float = float((site.x + cw / 2) * TILE)
    var y0: float = float((site.y + ch) * TILE)
    var wpx: float = float(cw * TILE)
    var vis_px: float = float(vis_h * TILE)
    var keep: Array = [Rect2(cxp - wpx / 2.0 - 4.0, y0 - vis_px - 4.0, wpx + 8.0, vis_px + 8.0), Rect2(cxp - 40.0, y0, 80.0, 190.0)]
    # alun-alun di depan gerbang
    var plaza_h: float = 120.0
    var plaza_w: float = 150.0
    for pp in D["plaza"]:
        var pt: Texture2D = _dtex(String(pp))
        if pt != null:
            plaza_w = pt.get_width()
            plaza_h = pt.get_height()
        _decal(String(pp), cxp, y0 - 2.0)
    # ubin: berjajar di kedua sisi alun-alun
    var tl: Array = D["tiles"]
    for i in tl.size():
        var side: float = -1.0 if i % 2 == 0 else 1.0
        var row: int = i / 2
        var tcx: float = cxp + side * (plaza_w / 2.0 + 16.0 + float(row % 2) * 22.0)
        var ty: float = y0 + 6.0 + float(row) * 24.0
        var tc := Vector2i(int(tcx) / TILE, int(ty + 12.0) / TILE)
        if in_bounds(tc) and kind[idx(tc.x, tc.y)] == K.GROUND:
            _decal(String(tl[i]), tcx, ty)
    # perimeter: menara & tembok bergantian, memanjang ke kiri dan kanan di depan kastil
    var peri: Array = []
    var tw: Array = D["towers"]
    var wl: Array = D["walls"]
    for i in maxi(tw.size(), wl.size()):
        if i < tw.size():
            peri.append(tw[i])
        if i < wl.size():
            peri.append(wl[i])
    var cur: Array = [wpx / 2.0 + 14.0, wpx / 2.0 + 14.0]
    for i in peri.size():
        var sd: int = i % 2
        var pt2: Texture2D = _dtex(String(peri[i]))
        if pt2 == null:
            continue
        var w2: float = pt2.get_width()
        var sgn: float = -1.0 if sd == 0 else 1.0
        if float(cur[sd]) + w2 > 11.5 * TILE:
            sd = 1 - sd
            sgn = -sgn
        _put(String(peri[i]), cxp + sgn * (float(cur[sd]) + w2 / 2.0), y0 + 28.0, keep, 0.9, 1)
        cur[sd] = float(cur[sd]) + w2 + 3.0
    # patung berbaris di kedua sisi jalan
    var st: Array = D["statues"]
    for i in st.size():
        var sg: float = -1.0 if i % 2 == 0 else 1.0
        _put_near(String(st[i]), cxp + sg * 56.0, y0 + plaza_h + 26.0 + float(i / 2) * 54.0, keep)
    # lampu, obor & brazier berpasangan
    var lt: Array = D["lights"]
    for i in lt.size():
        var sg2: float = -1.0 if i % 2 == 0 else 1.0
        _put_near(String(lt[i]), cxp + sg2 * 48.0, y0 + 50.0 + float(i / 2) * 46.0, keep)
    # panji & bendera
    var bn: Array = D["banners"]
    for i in bn.size():
        var sg3: float = -1.0 if i % 2 == 0 else 1.0
        _put_near(String(bn[i]), cxp + sg3 * (plaza_w / 2.0 + 30.0 + float((i / 2) % 3) * 20.0), y0 + 96.0 + float(i / 6) * 40.0, keep)
    # benda khusus (air mancur, kios, altar) di tepi alun-alun
    var sp: Array = D["special"]
    for i in sp.size():
        var sg4: float = -1.0 if i % 2 == 0 else 1.0
        _put_near(String(sp[i]), cxp + sg4 * (plaza_w / 2.0 + 70.0), y0 + 70.0 + float(i / 2) * 76.0, keep)
    # balai samping di belakang perimeter, dan pemandangan besar di sisi lain
    var mside: float = -1.0 if r.randf() < 0.5 else 1.0
    for mp in D["manor"]:
        var mt: Texture2D = _dtex(String(mp))
        if mt != null:
            _put_near(String(mp), cxp + mside * (wpx / 2.0 + mt.get_width() / 2.0 + 10.0), y0 - 6.0, keep, 0.9, 2)
    for sc in D["scene"]:
        var sct: Texture2D = _dtex(String(sc))
        if sct != null:
            _put_near(String(sc), cxp - mside * (wpx / 2.0 + sct.get_width() / 2.0 + 10.0), y0 - 8.0, keep, 0.8, 2)
    # benda alam: tersebar di sekeliling (tiap benda dipasang sekali)
    var pool: Array = (D["scatter"] as Array).duplicate()
    for i in range(pool.size() - 1, 0, -1):
        var j: int = r.randi_range(0, i)
        var tmp = pool[i]
        pool[i] = pool[j]
        pool[j] = tmp
    for pth in pool:
        var tex: Texture2D = _dtex(String(pth))
        if tex == null:
            continue
        for _try in 24:
            var px2: float = cxp + r.randf_range(-11.0 * TILE, 11.0 * TILE)
            var py2: float = y0 + r.randf_range(-vis_px * 0.7, 14.0 * TILE)
            if tex.get_height() >= 60 and absf(px2 - cxp) < wpx * 0.6 and py2 < y0 + 40.0:
                continue
            if tex.get_height() < 22:
                var dc := Vector2i(int(px2) / TILE, int(py2) / TILE)
                if in_bounds(dc) and kind[idx(dc.x, dc.y)] == K.GROUND and absf(px2 - cxp) > 44.0:
                    _decal(String(pth), px2, py2 - float(tex.get_height()))
                    break
            elif _put(String(pth), px2, py2, keep):
                break
    castle_props.sort_custom(func(a, c): return float(a["by"]) < float(c["by"]))


# ------------------------------------------------------------------ dekorasi kota (World 1)
func _tp(path: String, tx: int, ty: int, keep: Array, rows: int = 0, frac: float = -1.0) -> bool:
    return _put_near(path, float(tx * TILE + 16), float((ty + 1) * TILE), keep, frac, rows)


func _try_any(path: String, cands: Array, keep: Array, rows: int = 0, frac: float = -1.0) -> bool:
    for c in cands:
        if _tp(path, int(c.x), int(c.y), keep, rows, frac):
            return true
    return false


func _plaza_cell(x: int, y: int) -> void:
    if not in_bounds(Vector2i(x, y)):
        return
    var ex: float = float(x - CENTER.x) / (TOWN_RX - 1.0)
    var ey: float = float(y - CENTER.y) / (TOWN_RY - 1.0)
    if ex * ex + ey * ey >= 1.0:
        return
    var i: int = idx(x, y)
    var k: int = kind[i]
    if k == K.HOUSE or k == K.WATER or k == K.CLIFF:
        return
    kind[i] = K.PLAZA
    ore.erase(i)


func _town_deco() -> void:
    var T := "res://assets/town/"
    # Jalan prosesi dari gerbang kastil sampai gerbang selatan kota.
    var av_x0: int = CENTER.x - 2
    var av_y0: int = (int(_castle_gate(0).y) - 1) if castles.size() > 0 else CENTER.y - 12
    for y in range(av_y0, CENTER.y + int(TOWN_RY) - 2):
        for x in range(av_x0, av_x0 + 4):
            _plaza_cell(x, y)
    for rowy in [CENTER.y + 8, CENTER.y + 17]:
        for y in range(rowy, rowy + 4):
            for x in range(CENTER.x - 28, CENTER.x + 35):
                _plaza_cell(x, y)
    var keep: Array = []
    for hs in houses:
        keep.append(Rect2(float(int(hs["x"]) * TILE), float(int(hs["y"]) * TILE), float(int(hs["w"]) * TILE), float(int(hs["h"]) * TILE)).grow(6.0))
    var r := RandomNumberGenerator.new()
    r.seed = 777 + sd
    var gate: Vector2 = _castle_gate(0) if castles.size() > 0 else Vector2(CENTER.x - 1, CENTER.y - 12)
    var gx: int = int(gate.x)
    var gy: int = int(gate.y)
    # Beberapa petak taman terbuka diisi kolam dekoratif; _put menjaga jarak dari rumah/objek lain.
    var pond_sites: Array[Vector2i] = [
        Vector2i(CENTER.x - 62, CENTER.y - 42),
        Vector2i(CENTER.x + 61, CENTER.y - 39),
        Vector2i(CENTER.x - 58, CENTER.y + 43),
        Vector2i(CENTER.x + 60, CENTER.y + 41),
        Vector2i(CENTER.x - 5, CENTER.y + 57)
    ]
    var ponds_added := 0
    for ps in pond_sites:
        if _put_near(T + "pond.png", float(ps.x * TILE + 16), float((ps.y + 1) * TILE), keep, 0.72, 2):
            ponds_added += 1
        if ponds_added >= 4:
            break
    # alun-alun: air mancur, kios, lampu
    _allow_plaza = true
    _put(T + "fountain.png", float(CENTER.x * TILE), float((CENTER.y + 2) * TILE), keep, 0.7, 1)
    var stalls := [[CENTER.x - 7, CENTER.y], [CENTER.x + 7, CENTER.y], [CENTER.x - 7, CENTER.y + 3], [CENTER.x + 7, CENTER.y + 3], [CENTER.x - 3, CENTER.y + 3], [CENTER.x + 3, CENTER.y + 3]]
    var si := 1
    for st in stalls:
        _tp(T + "stall_%d.png" % si, int(st[0]), int(st[1]), keep, 1)
        si = si % 8 + 1
    for lp in [[CENTER.x - 10, CENTER.y - 2], [CENTER.x + 10, CENTER.y - 2], [CENTER.x - 10, CENTER.y + 3], [CENTER.x + 10, CENTER.y + 3], [CENTER.x, CENTER.y - 2], [CENTER.x, CENTER.y + 4]]:
        _tp(T + "lights_%d.png" % (1 + r.randi() % 15), int(lp[0]), int(lp[1]), keep, 1)
    _put(T + "well.png", float((CENTER.x - 5) * TILE), float((CENTER.y + 4) * TILE), keep, 0.7, 1)
    _allow_plaza = false
    # jalan menuju kastil: patung, panji, lampu
    _tp(T + "statue_1.png", gx - 3, gy + 1, keep, 1)
    _tp(T + "statue_2.png", gx + 4, gy + 1, keep, 1)
    for k in 3:
        _tp(T + "lights_%d.png" % (1 + r.randi() % 15), gx - 2, gy + 2 + k * 3, keep, 1)
        _tp(T + "lights_%d.png" % (1 + r.randi() % 15), gx + 3, gy + 2 + k * 3, keep, 1)
    _tp(T + "banner_1.png", gx - 4, gy, keep, 1)
    _tp(T + "banner_2.png", gx + 5, gy, keep, 1)
    _tp(T + "monument.png", gx + 1, gy + 5, keep, 1)
    # bangunan besar di tepi utara dan sisi kota
    var cx0: int = CENTER.x
    _try_any(T + "church.png", [Vector2(cx0 - 20, CENTER.y - 12), Vector2(cx0 - 22, CENTER.y - 10), Vector2(cx0 - 18, CENTER.y - 14)], keep, 3, 0.75)
    _try_any(T + "bld_a.png", [Vector2(cx0 + 20, CENTER.y - 12), Vector2(cx0 + 22, CENTER.y - 10), Vector2(cx0 + 18, CENTER.y - 14)], keep, 3, 0.75)
    _try_any(T + "bld_b.png", [Vector2(cx0 - 28, CENTER.y - 8), Vector2(cx0 - 30, CENTER.y - 4), Vector2(cx0 - 27, CENTER.y - 16)], keep, 3, 0.75)
    _try_any(T + "keep.png", [Vector2(cx0 + 28, CENTER.y - 8), Vector2(cx0 + 30, CENTER.y - 4), Vector2(cx0 + 27, CENTER.y - 16)], keep, 3, 0.75)
    _try_any(T + "windmill.png", [Vector2(cx0 + 24, CENTER.y + 22), Vector2(cx0 + 26, CENTER.y + 18), Vector2(cx0 + 22, CENTER.y + 24)], keep, 2, 0.6)
    _try_any(T + "tower.png", [Vector2(cx0 - 24, CENTER.y + 22), Vector2(cx0 - 26, CENTER.y + 18), Vector2(cx0 - 22, CENTER.y + 24)], keep, 2, 0.8)
    # tembok keliling (elips) + ubin dasar; jalan tanah dibiarkan terbuka sebagai gerbang
    var ring: Array = []
    for y in range(CENTER.y - int(TOWN_RY) - 1, CENTER.y + int(TOWN_RY) + 2):
        for x in range(CENTER.x - int(TOWN_RX) - 1, CENTER.x + int(TOWN_RX) + 2):
            if not in_bounds(Vector2i(x, y)):
                continue
            var ex: float = float(x - CENTER.x) / TOWN_RX
            var ey: float = float(y - CENTER.y) / TOWN_RY
            var e: float = ex * ex + ey * ey
            if e >= 0.955 and e < 1.0:
                # Empat gerbang utama dibiarkan terbuka dan bertemu langsung dengan boulevard.
                var gate_open: bool = (absi(x - CENTER.x) <= 3) or (absi(y - CENTER.y) <= 3)
                if not gate_open:
                    ring.append(Vector2i(x, y))
    for c in ring:
        var ci2: int = idx(c.x, c.y)
        var kk: int = kind[ci2]
        if kk == K.TREE or kk == K.BUSH or kk == K.ROCK or kk == K.STUMP:
            kind[ci2] = K.GROUND
            ore.erase(ci2)
    for c in ring:
        var ci3: int = idx(c.x, c.y)
        if kind[ci3] != K.GROUND and kind[ci3] != K.DIRT:
            continue
        kind[ci3] = K.HOUSE
        _decal(T + "wall_tile.png", float(c.x * TILE + 16), float(c.y * TILE))
        if (c.x + c.y) % 2 == 0:
            var wt: Texture2D = _dtex(T + "wallblock.png")
            if wt != null:
                var wsz: Vector2 = wt.get_size()
                var wby: float = float((c.y + 1) * TILE)
                castle_props.append({"t": T + "wallblock.png", "p": Vector2(float(c.x * TILE + 16) - wsz.x / 2.0, wby - wsz.y), "s": wsz, "by": wby})
    # sebaran benda kecil di dalam tembok
    var small_solid := ["barrel_1", "barrel_2", "crate_1", "crate_2", "crate_3", "basket", "bench", "trough", "cart", "planter", "hedge", "bush_1", "bush_2", "bush_3", "pine_1", "pine_2", "sign_1", "sign_2", "post", "notice", "clock", "cart2"]
    var flat := ["flw_1", "flw_2", "flw_3", "flw_4", "flw_5", "bed"]
    var wells := 0
    var thin: float = 2.0 if (bool(Game.settings.get("low_mode", false)) or bool(Game.settings.get("ultra_mode", false))) else 1.0
    for y in range(CENTER.y - int(TOWN_RY) + 3, CENTER.y + int(TOWN_RY) - 2):
        for x in range(CENTER.x - int(TOWN_RX) + 3, CENTER.x + int(TOWN_RX) - 2):
            var ex2: float = float(x - CENTER.x) / (TOWN_RX - 2.5)
            var ey2: float = float(y - CENTER.y) / (TOWN_RY - 2.5)
            if ex2 * ex2 + ey2 * ey2 >= 1.0 or not in_bounds(Vector2i(x, y)):
                continue
            if kind[idx(x, y)] != K.GROUND:
                continue
            var roll: float = r.randf() * thin
            if roll < 0.012:
                _decal(T + flat[r.randi() % flat.size()] + ".png", float(x * TILE + 16), float(y * TILE))
            elif roll < 0.035:
                var nm: String = small_solid[r.randi() % small_solid.size()]
                _tp(T + nm + ".png", x, y, keep, 1)
    for i in 6:
        _try_any(T + "well.png", [Vector2(cx0 - 20 + i * 8, CENTER.y + 14 + (i % 2) * 6)], keep, 1)
    # Lampu berjajar di boulevard, jalan utama, dan beberapa jalan distrik.
    # Lampu ditempatkan pada bahu jalan; sistem footprint tetap memeriksa rumah/dekorasi.
    _allow_plaza = true
    _allow_road_deco = true
    for ly in range(CENTER.y - int(TOWN_RY) + 9, CENTER.y + int(TOWN_RY) - 5, 8):
        _tp(T + "lights_%d.png" % (1 + r.randi() % 15), CENTER.x - 4, ly, keep, 1)
        _tp(T + "lights_%d.png" % (1 + r.randi() % 15), CENTER.x + 5, ly, keep, 1)
    for lx in range(CENTER.x - int(TOWN_RX) + 9, CENTER.x + int(TOWN_RX) - 5, 10):
        _tp(T + "lights_%d.png" % (1 + r.randi() % 15), lx, CENTER.y - 4, keep, 1)
        _tp(T + "lights_%d.png" % (1 + r.randi() % 15), lx, CENTER.y + 5, keep, 1)
    for sx in range(CENTER.x - 60, CENTER.x + 61, 20):
        for ly in range(CENTER.y - int(TOWN_RY) + 12, CENTER.y + int(TOWN_RY) - 8, 12):
            _tp(T + "lights_%d.png" % (1 + r.randi() % 15), sx - 2, ly, keep, 1)
            _tp(T + "lights_%d.png" % (1 + r.randi() % 15), sx + 3, ly, keep, 1)
    _allow_road_deco = false
    _allow_plaza = false
    # pohon tinggi (pinus) mengapit jalan besar dan alun-alun
    var pines := [Vector2(-4, -7), Vector2(5, -7), Vector2(-4, -3), Vector2(5, -3), Vector2(-12, 0), Vector2(13, 0), Vector2(-14, 3), Vector2(15, 3),
        Vector2(-4, 9), Vector2(5, 9), Vector2(-4, 15), Vector2(5, 15), Vector2(-9, 6), Vector2(10, 6), Vector2(-16, -4), Vector2(17, -4)]
    var pi2 := 1
    for pv in pines:
        _tp(T + "pine_%d.png" % pi2, CENTER.x + int(pv.x), CENTER.y + int(pv.y), keep, 2, 0.3)
        pi2 = pi2 % 2 + 1
    castle_props.sort_custom(func(a, c): return float(a["by"]) < float(c["by"]))


# ------------------------------------------------------------------ portal bertema
func _portal_key(pt: Dictionary) -> String:
    var w: int = int(pt["to"]) if world_id == 0 else world_id
    var key: String = String(PORTAL_ART.get(w, ""))
    if key != "" and ResourceLoader.exists("res://assets/portals/%s.png" % key):
        return key
    return ""


func _portal_deco() -> void:
    var keep: Array = []
    var r := RandomNumberGenerator.new()
    r.seed = 31337 + sd
    for pt in portals():
        var key: String = _portal_key(pt)
        if key == "":
            continue
        var A := "res://assets/portals/"
        var c: Vector2i = pt["cell"]
        var ctr: Vector2 = cell_center(c)
        var pl: Texture2D = _dtex(A + key + "_plat.png")
        if pl != null:
            _decal(A + key + "_plat.png", ctr.x, ctr.y + 10.0 - pl.get_height() / 2.0)
        var mt: Texture2D = _dtex(A + key + ".png")
        var wby: float = ctr.y + 30.0
        castle_props.append({"t": A + key + ".png", "p": Vector2(ctr.x - mt.get_width() / 2.0, wby - mt.get_height()), "s": mt.get_size(), "by": wby})
        light_points.append(Vector2(ctr.x, ctr.y - 6.0))
        keep.append(Rect2(ctr.x - 60.0, ctr.y - 40.0, 120.0, 70.0))
        # tiang/obelisk mengapit, panji, lalu hiasan bertema tersebar di sekeliling
        var pil: Array = []
        for n in ["p1", "p2", "p3"]:
            if ResourceLoader.exists(A + key + "_" + n + ".png"):
                pil.append(A + key + "_" + n + ".png")
        var lamps: Array = []
        for sn in ["t1", "c1", "l1", "l2", "l3"]:
            var sf: String = A + "special_" + key + "_" + sn + ".png"
            if ResourceLoader.exists(sf):
                lamps.append(sf)
        if not pil.is_empty():
            _tp_abs(pil[0], c.x - 5, c.y + 2, keep)
            _tp_abs(pil[pil.size() - 1], c.x + 5, c.y + 2, keep)
            _tp_abs(pil[pil.size() / 2], c.x - 7, c.y + 5, keep)
            _tp_abs(pil[(pil.size() + 1) / 2 % pil.size()], c.x + 7, c.y + 5, keep)
        var bn: String = A + key + "_ban.png"
        _tp_abs(bn, c.x - 3, c.y + 5, keep)
        _tp_abs(bn, c.x + 3, c.y + 5, keep)
        for li in lamps.size():
            var ang: float = TAU * (float(li) + 0.5) / float(maxi(lamps.size(), 1)) * 0.5 + 0.4
            _tp_abs(String(lamps[li]), c.x + int(round(cos(ang) * 7.0)) * (1 if li % 2 == 0 else -1), c.y + 1 + li * 2, keep)
        var decs: Array = []
        for n in ["d1", "d2", "d3", "d4", "d5"]:
            if ResourceLoader.exists(A + key + "_" + n + ".png"):
                decs.append(A + key + "_" + n + ".png")
        if not decs.is_empty():
            for k in 12:
                var ang2: float = r.randf() * TAU
                var dist: float = r.randf_range(6.0, 11.0)
                _tp_abs(String(decs[r.randi() % decs.size()]), c.x + int(round(cos(ang2) * dist)), c.y + int(round(sin(ang2) * dist * 0.8)), keep)
    castle_props.sort_custom(func(a, c2): return float(a["by"]) < float(c2["by"]))


func _tp_abs(path: String, tx: int, ty: int, keep: Array) -> bool:
    return _put_near(path, float(tx * TILE + 16), float((ty + 1) * TILE), keep, -1.0, 1)


func _castle_gate(i: int) -> Vector2:
    var cs: Dictionary = castles[i]
    return Vector2(int(cs["x"]) + int(cs["w"]) / 2 - 1, int(cs["y"]) + int(cs["h"]) + 3)


# Jalan pintas: tiap kastil disambung ke 2 kastil terdekat (tanpa lewat desa), jadi antar-biome bisa dilintasi langsung.
func _place_shortcuts(rng: RandomNumberGenerator) -> void:
    var n: int = castles.size()
    if n < 2:
        return
    var done := {}
    for i in n:
        var ds: Array = []
        for j in n:
            if j != i:
                ds.append([_castle_gate(i).distance_to(_castle_gate(j)), j])
        ds.sort_custom(func(p, q): return p[0] < q[0])
        for k in mini(2, ds.size()):
            var j2: int = int(ds[k][1])
            var key: String = "%d_%d" % [mini(i, j2), maxi(i, j2)]
            if done.has(key) or float(ds[k][0]) > 150.0:
                continue
            done[key] = true
            _wind_road(_castle_gate(i), _castle_gate(j2), 10.0, 700 + i * 31 + j2, rng, true, 2)


# Menipiskan hutan terlalu rapat: pohon yang dikelilingi >= 5 pohon lain sebagian dibuka supaya bisa dilewati.
func _thin_thickets() -> void:
    for y in range(4, H - 4):
        for x in range(4, W - 4):
            var i := idx(x, y)
            if kind[i] != K.TREE:
                continue
            var n := 0
            for dy in range(-1, 2):
                for dx in range(-1, 2):
                    if (dx != 0 or dy != 0) and kind[idx(x + dx, y + dy)] == K.TREE:
                        n += 1
            if n >= 5 and (_h(x, y, 11) % 100) < 45:
                kind[i] = K.GROUND


# Jalan kecil dari jalan utama terdekat ke sebuah titik menarik (gerbang gua, prasasti, tugu jurnal).
# Dipanggil main.gd sebelum dunia digambar.
func carve_trail(pos: Vector2) -> void:
    var c: Vector2i = cell_of(pos)
    if not in_bounds(c) or trunk_pts.is_empty():
        return
    var best := Vector2i(-1, -1)
    var bd := 1.0e9
    for tp in trunk_pts:
        var d: float = Vector2(tp - c).length()
        if d < bd:
            bd = d
            best = tp
    if best.x >= 0 and bd > 4.0 and bd < 130.0:
        var r := RandomNumberGenerator.new()
        _wind_road(Vector2(c), Vector2(best), 6.0, 900 + c.x * 3 + c.y, r, false, 1)
        var lo := Vector2i(maxi(mini(c.x, best.x) - 14, 0), maxi(mini(c.y, best.y) - 14, 0))
        var hi := Vector2i(mini(maxi(c.x, best.x) + 14, W - 1), mini(maxi(c.y, best.y) + 14, H - 1))
        for cy in range(lo.y / CH, hi.y / CH + 1):
            for cx in range(lo.x / CH, hi.x / CH + 1):
                _trail_dirty[Vector2i(cx, cy)] = true


func finish_trails() -> void:
    for ck in _trail_dirty.keys():
        _build_chunk_collision(ck)
    _trail_dirty.clear()


func castle_front(i: int) -> Vector2:
    var cs: Dictionary = castles[i]
    return cell_center(Vector2i(int(cs["x"]) + int(cs["w"]) / 2, int(cs["y"]) + int(cs["h"]) + 2))


# Jalan berkelok dari a ke b: simpangan memakai noise 1D, mengecil dekat ujung-ujungnya
func _wind_road(a: Vector2, b: Vector2, amp: float, seed_i: int, rng: RandomNumberGenerator, store: bool = true, tier: int = 1) -> void:
    var nz := FastNoiseLite.new()
    nz.seed = sd + seed_i
    nz.frequency = 0.045
    var dist: float = a.distance_to(b)
    var steps: int = int(dist * 1.6)
    if steps < 2:
        return
    var dirv: Vector2 = (b - a).normalized()
    var perp: Vector2 = dirv.orthogonal()
    for s in range(steps + 1):
        var t: float = float(s) / float(steps)
        var env: float = clampf((minf(t * dist, (1.0 - t) * dist) - 12.0) / 12.0, 0.0, 1.0)
        var off: float = nz.get_noise_1d(t * dist) * amp * 1.6 * env
        var p: Vector2 = a.lerp(b, t) + perp * off
        var cx: int = roundi(p.x)
        var cy: int = roundi(p.y)
        _stamp_road(cx, cy, tier)
        if store and s % 3 == 0:
            trunk_pts.append(Vector2i(cx, cy))


# Gubuk tunggal dan perumahan kecil di hutan/gurun/salju (tidak di gunung api), disambung jalan setapak
func _place_outposts(rng: RandomNumberGenerator) -> void:
    # [biome, jumlah cluster permukiman, jumlah gubuk tunggal]. Gunung Api sengaja dikecualikan: tidak ada desa biasa.
    var plan := [[1, 36, 42], [2, 30, 36], [3, 30, 36], [5, 18, 24], [6, 18, 24], [7, 18, 24], [8, 22, 28], [9, 18, 24], [10, 18, 24], [11, 18, 24], [12, 18, 24], [13, 18, 24], [14, 18, 24], [15, 18, 24]]
    var taken: Array = []
    for lr in LAIRS:
        taken.append(lr["cell"])
    for pt in portals():
        taken.append(pt["cell"])
    for cs in castles:
        taken.append(Vector2i(int(cs["x"]), int(cs["y"])))
    for pr in plan:
        var b: int = int(pr[0])
        if not has_biome(b):
            continue
        var mult: int = 2 if b >= 5 else 1       # biome ekspansi lebih luas -> lebih banyak pos
        for k in (int(pr[1]) + int(pr[2])) * mult:
            var hamlet: bool = k < int(pr[1]) * mult
            var n_house: int = rng.randi_range(3, 6) if hamlet else 1
            var site: Vector2i = _find_site(b, n_house, taken, rng)
            if site.x < 0:
                continue
            taken.append(site)
            _build_outpost(site, n_house, b, hamlet, rng)


func _find_site(b: int, n_house: int, taken: Array, rng: RandomNumberGenerator) -> Vector2i:
    var wdt: int = 4 + (n_house - 1) * 6
    for tr in 1400:
        var x: int = rng.randi_range(8, W - 9 - wdt)
        var y: int = rng.randi_range(8, H - 14)
        var c := Vector2i(x, y)
        if biome[idx(x, y)] != b or biome[idx(x + wdt, y + 4)] != b:
            continue
        if Vector2(c - CENTER).length() < 42.0 or Vector2(c - CENTER).length() > 190.0:
            continue
        var ok := true
        for t in taken:
            if Vector2(c - Vector2i(t)).length() < 15.0:
                ok = false
                break
        if not ok:
            continue
        # Jangan menimpa air, rumah, plaza, atau jalan yang sudah ada.
        # Ini juga mencegah cluster baru bertumpuk dengan permukiman sebelumnya.
        for yy in range(y - 1, y + 6):
            for xx in range(x - 1, x + wdt + 1):
                var occupied: int = kind[idx(xx, yy)]
                if occupied == K.WATER or occupied == K.HOUSE or occupied == K.DIRT or occupied == K.PLAZA:
                    ok = false
        if ok:
            return c
    return Vector2i(-1, -1)


func _build_outpost(site: Vector2i, n_house: int, b: int, hamlet: bool, rng: RandomNumberGenerator) -> void:
    var wdt: int = 4 + (n_house - 1) * 6
    # bersihkan lahan (pohon/semak/batu) dengan margin
    for yy in range(site.y - 2, site.y + 8):
        for xx in range(site.x - 2, site.x + wdt + 2):
            var i := idx(xx, yy)
            if kind[i] != K.WATER:
                kind[i] = K.GROUND
                ore.erase(i)
    var variants := [2, 0, 1, 4]
    for h in n_house:
        var x0: int = site.x + h * 6
        for yy in 3:
            for xx in 4:
                kind[idx(x0 + xx, site.y + yy)] = K.HOUSE
        var v: int = 2 if not hamlet else int(variants[rng.randi() % variants.size()])
        var house_styles := ["thatch", "red", "blue", "manor"]
        var style_i: int = (h + site.x + site.y) % house_styles.size()
        var house_sprite: String = "res://assets/houses/b%d_%s.png" % [b, house_styles[style_i]]
        houses.append({"x": x0, "y": site.y, "w": 4, "h": 3, "kind": "hut" if not hamlet else "house", "variant": v, "biome": b, "spr": house_sprite})
        # halaman depan
        _road(x0 + 1, site.y + 3)
        _road(x0 + 2, site.y + 3)
    if hamlet:
        # Jalan kampung dua tile dengan plaza kecil di titik kumpul.
        for xx in range(site.x - 1, site.x + wdt + 1):
            _road(xx, site.y + 4)
            _road(xx, site.y + 5)
        var plaza_cx: int = site.x + int(wdt / 2)
        for py in range(site.y + 6, site.y + 9):
            for px in range(plaza_cx - 2, plaza_cx + 3):
                if in_bounds(Vector2i(px, py)) and kind[idx(px, py)] == K.GROUND:
                    kind[idx(px, py)] = K.PLAZA
    safe_zones.append(Rect2i(site.x - 3, site.y - 3, wdt + 6, 14))
    # Trotoar batu tipis di sisi jalan kampung, hanya di sekitar cluster.
    for yy in range(site.y + 3, site.y + 7):
        for xx in range(site.x - 2, site.x + wdt + 2):
            if not in_bounds(Vector2i(xx, yy)) or kind[idx(xx, yy)] != K.GROUND:
                continue
            var beside_road: bool = false
            for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
                var nx: int = xx + d.x
                var ny: int = yy + d.y
                if in_bounds(Vector2i(nx, ny)) and kind[idx(nx, ny)] == K.DIRT:
                    beside_road = true
                    break
            if beside_road:
                kind[idx(xx, yy)] = K.PLAZA
    # jalan setapak ke jalan utama terdekat
    var start := Vector2i(site.x + 1, site.y + 4)
    var best := Vector2i(-1, -1)
    var bd := 1.0e9
    for tp in trunk_pts:
        var d: float = Vector2(tp - start).length()
        if d < bd:
            bd = d
            best = tp
    if best.x >= 0 and bd > 3.0:
        _wind_road(Vector2(start), Vector2(best), 5.0, 100 + site.x * 7 + site.y, rng, false)

    # Furniture ringan khas biome: gunakan atlas dekorasi biome yang sudah ada.
    var deco_id: String = "forest" if b == 8 else IDS[b]
    if CastleDeco.DATA.has(deco_id):
        var deco: Dictionary = CastleDeco.DATA[deco_id]
        var deco_keep: Array = []
        for hidx in range(n_house):
            var hx: int = site.x + hidx * 6
            deco_keep.append(Rect2(float(hx * TILE), float(site.y * TILE), 4.0 * TILE, 3.0 * TILE).grow(8.0))
        var lights: Array = deco.get("lights", [])
        if not lights.is_empty():
            var light_path: String = String(lights[(site.x + site.y) % lights.size()])
            _put_near(light_path, float((site.x - 2) * TILE + 16), float((site.y + 3) * TILE), deco_keep, 0.55, 1)
            _put_near(light_path, float((site.x + wdt + 2) * TILE + 16), float((site.y + 3) * TILE), deco_keep, 0.55, 1)
        var specials: Array = deco.get("special", [])
        if hamlet and not specials.is_empty():
            var special_path: String = String(specials[(site.x + site.y + 1) % specials.size()])
            _put_near(special_path, float((site.x + wdt / 2) * TILE + 16), float((site.y + 5) * TILE), deco_keep, 0.55, 1)
        # Scatter props mengisi sudut kampung: pagar, batu hias, vegetasi, dan detail atlas biome.
        var scatter: Array = deco.get("scatter", [])
        if hamlet and not scatter.is_empty():
            var scatter_count: int = mini(5, scatter.size())
            for si in scatter_count:
                var scatter_path: String = String(scatter[(site.x * 3 + site.y + si * 7) % scatter.size()])
                var spread: int = maxi(wdt - 3, 1)
                var side_x: float = float((site.x + 1 + ((si * 7 + site.y) % spread)) * TILE + 16)
                var side_y: float = float((site.y + 6 + si % 2) * TILE)
                _put_near(scatter_path, side_x, side_y, deco_keep, 0.45, 1)


# Tiga tingkat jalan. tier 3 = jalan utama (lebar 4, pinggir 2 petak dibersihkan dari pohon),
# tier 2 = jalan pintas (lebar 3, pinggir 1), tier 1 = jalan kecil/setapak (lebar 2, pinggir 1).
func _stamp_road(cx: int, cy: int, tier: int) -> void:
    var w: int = 2 if tier <= 1 else (3 if tier == 2 else 4)
    var v: int = 2 if tier >= 3 else 1
    var r0: int = -(w - 1) / 2
    for yy in range(r0 - v, r0 + w + v):
        for xx in range(r0 - v, r0 + w + v):
            var x: int = cx + xx
            var y: int = cy + yy
            if x < 1 or y < 1 or x >= W - 1 or y >= H - 1:
                continue
            if xx >= r0 and xx < r0 + w and yy >= r0 and yy < r0 + w:
                _road(x, y)
            else:
                var i := idx(x, y)
                var k: int = kind[i]
                if k == K.TREE or k == K.BUSH or k == K.ROCK:
                    kind[i] = K.GROUND
                    ore.erase(i)


func _road(x: int, y: int) -> void:
    if x < 1 or y < 1 or x >= W - 1 or y >= H - 1:
        return
    var i := idx(x, y)
    if kind[i] == K.HOUSE:
        return
    kind[i] = K.DIRT
    ore.erase(i)


func _pick_ore(b: int, r: float) -> String:
    match b:
        1:
            if r < 0.28:
                return "copper"
            if r < 0.4:
                return "iron"
        2:
            if r < 0.3:
                return "iron"
            if r < 0.5:
                return "gold"
        3:
            if r < 0.35:
                return "crystal"
            if r < 0.5:
                return "iron"
        4, 5, 7, 11, 12:
            if r < 0.35:
                return "coal"
            if r < 0.6:
                return "obsidian"
            if r < 0.7:
                return "ruby"
        6, 13, 15:
            if r < 0.45:
                return "crystal"
            if r < 0.65:
                return "gold"
        8, 9, 10, 14:
            if r < 0.3:
                return "copper"
            if r < 0.55:
                return "crystal"
    return "stone"


func _blob(tile: int, cx: int, cy: int, r: int, rng: RandomNumberGenerator) -> void:
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            if dx * dx + dy * dy > r * r + rng.randi_range(-1, 2):
                continue
            var x := cx + dx
            var y := cy + dy
            if x < 3 or y < 3 or x >= W - 3 or y >= H - 3:
                continue
            var i := idx(x, y)
            if kind[i] == K.GROUND or kind[i] == K.TREE or kind[i] == K.BUSH or kind[i] == K.ROCK:
                kind[i] = tile
                ore.erase(i)


# ------------------------------------------------------------------ collision
# Tabrakan dibuat per chunk. Sel padat yang berdekatan digabung jadi kotak besar (jauh lebih
# sedikit shape), dan hanya chunk di sekitar pemain (3x3) yang aktif di mesin fisika.
# Pasang sprite rumah sebagai child dari layer Y-sort bersama pemain/NPC.
# Sprite tidak lagi dibake ke tekstur tanah, sehingga karakter bisa berada di belakang/depan rumah
# berdasarkan posisi kaki, bukan selalu tampak berdiri di atas atap.
func attach_house_layer(parent: Node2D) -> void:
    if parent == null:
        return
    for hs in houses:
        var path: String = String(hs.get("spr", ""))
        if path == "":
            continue
        var tex: Texture2D = _dtex(path)
        if tex == null:
            continue
        var hcx: float = float(int(hs["x"]) * TILE) + float(int(hs["w"]) * TILE) * 0.5
        var hby: float = float((int(hs["y"]) + int(hs["h"])) * TILE) - 2.0
        var target_w: float = float(tex.get_width())
        var target_h: float = float(tex.get_height())
        if path.contains("/refresh/"):
            target_w = 84.0
            target_h = minf(156.0, float(tex.get_height()) * target_w / float(tex.get_width()))
        var spr := Sprite2D.new()
        spr.texture = tex
        spr.centered = true
        spr.position = Vector2(hcx, hby + 6.0)
        spr.offset = Vector2(0.0, -target_h * 0.5)
        spr.scale = Vector2(target_w / float(tex.get_width()), target_h / float(tex.get_height()))
        spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        parent.add_child(spr)


func _build_collision() -> void:
    # Jangan membuat 4096 StaticBody saat world 1 membesar. Collision dibuat hanya
    # untuk ring 3x3 di sekitar pemain, lalu dipindahkan saat pemain pindah chunk.
    _col_center = Vector2i(-99, -99)
    update_collision_ring(spawn_point(), true)


func _build_chunk_collision(ck: Vector2i) -> void:
    var body: StaticBody2D = cbodies.get(ck)
    if body == null:
        body = StaticBody2D.new()
        body.collision_layer = 1
        body.collision_mask = 0
        body.process_mode = Node.PROCESS_MODE_DISABLED
        add_child(body)
        cbodies[ck] = body
    else:
        for ch in body.get_children():
            body.remove_child(ch)
            ch.queue_free()
    var x0: int = ck.x * CH
    var y0: int = ck.y * CH
    var open := {}                  # kunci "xa,xb" -> [xa, xb, y_awal]
    var rects: Array = []           # [xa, xb, ya, yb]
    for y in range(y0, y0 + CH):
        var runs := {}
        var x := x0
        while x < x0 + CH:
            if _collision_solid_cell(Vector2i(x, y)):
                var xs := x
                while x < x0 + CH and _collision_solid_cell(Vector2i(x, y)):
                    x += 1
                runs[xs * 1000 + x] = [xs, x]
            else:
                x += 1
        for k in open.keys():
            if not runs.has(k):
                var o: Array = open[k]
                rects.append([o[0], o[1], o[2], y])
                open.erase(k)
        for k in runs.keys():
            if not open.has(k):
                var r: Array = runs[k]
                open[k] = [r[0], r[1], y]
    for k in open.keys():
        var o2: Array = open[k]
        rects.append([o2[0], o2[1], o2[2], y0 + CH])
    for r in rects:
        var cs := CollisionShape2D.new()
        var sh := RectangleShape2D.new()
        sh.size = Vector2(float(int(r[1]) - int(r[0])) * TILE, float(int(r[3]) - int(r[2])) * TILE)
        cs.shape = sh
        cs.position = Vector2(float(int(r[0]) + int(r[1])) * 0.5 * TILE, float(int(r[2]) + int(r[3])) * 0.5 * TILE)
        body.add_child(cs)


# Aktifkan tabrakan hanya untuk chunk di sekitar 'pos' (dipanggil tiap pemain pindah chunk)
func update_collision_ring(pos: Vector2, force: bool = false) -> void:
    var ck := Vector2i(floori(pos.x / CHUNK_PX), floori(pos.y / CHUNK_PX))
    if ck == _col_center and not force:
        return
    _col_center = ck
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            var near_ck := ck + Vector2i(dx, dy)
            if near_ck.x < 0 or near_ck.y < 0 or near_ck.x >= W / CH or near_ck.y >= H / CH:
                continue
            if not cbodies.has(near_ck):
                _build_chunk_collision(near_ck)
    for key in cbodies.keys():
        var want: bool = absi(key.x - ck.x) <= 1 and absi(key.y - ck.y) <= 1
        var body: StaticBody2D = cbodies[key]
        if want:
            if body.process_mode != Node.PROCESS_MODE_INHERIT:
                body.process_mode = Node.PROCESS_MODE_INHERIT
        else:
            body.queue_free()
            cbodies.erase(key)


func _set_kind(c: Vector2i, k: int) -> void:
    var i := idx(c.x, c.y)
    kind[i] = k
    _build_chunk_collision(Vector2i(c.x / CH, c.y / CH))
    _patch_cell(c)


# ------------------------------------------------------------------ bake chunk -> tekstur
# Tiap chunk digambar SEKALI ke sebuah SubViewport (saat loading), lalu hanya ditampilkan
# sebagai Sprite2D. Perubahan kecil (pohon ditebang/tumbuh) hanya menambal beberapa sel.
func _queue_bake() -> void:
    _bake_queue = []
    _bake_total = 0
    request_around(spawn_point())


func _chunk_of(pos: Vector2) -> Vector2i:
    return Vector2i(clampi(floori(pos.x / CHUNK_PX), 0, W / CH - 1), clampi(floori(pos.y / CHUNK_PX), 0, H / CH - 1))


# Pastikan chunk di sekitar 'pos' sudah / akan di-bake (dipanggil main saat pemain muncul & saat bermain)
func request_around(pos: Vector2) -> void:
    var c: Vector2i = _chunk_of(pos)
    var added := 0
    for dy in range(-STREAM_LOAD, STREAM_LOAD + 1):
        for dx in range(-STREAM_LOAD, STREAM_LOAD + 1):
            var ck := Vector2i(c.x + dx, c.y + dy)
            if ck.x < 0 or ck.y < 0 or ck.x >= W / CH or ck.y >= H / CH:
                continue
            if slots.has(ck) or _bake_queue.has(ck):
                continue
            _bake_queue.append(ck)
            added += 1
    if not baked:
        _bake_total += added
    var kept: Array = []
    for ck in _bake_queue:
        if maxi(absi(ck.x - c.x), absi(ck.y - c.y)) <= STREAM_KEEP:
            kept.append(ck)
        elif not baked:
            _bake_total -= 1
    _bake_queue = kept
    _bake_queue.sort_custom(func(a, b):
        return (Vector2(a) * CHUNK_PX).distance_squared_to(pos) < (Vector2(b) * CHUNK_PX).distance_squared_to(pos))
    # buang chunk yang sudah jauh
    for ck in slots.keys():
        if maxi(absi(ck.x - c.x), absi(ck.y - c.y)) > STREAM_KEEP and not _pending.has(ck):
            var sl: Dictionary = slots[ck]
            sl["vp"].queue_free()
            sl["spr"].queue_free()
            slots.erase(ck)


func bake_progress() -> float:
    if baked:
        return 1.0
    var done: int = _bake_total - _bake_queue.size() - _pending.size()
    return clampf(float(done) / float(maxi(_bake_total, 1)), 0.0, 1.0)


func _bake_step() -> void:
    # buang penggambar yang sudah selesai dirender (beberapa frame setelah UPDATE_ONCE)
    var i := 0
    while i < _pending.size():
        var sl: Dictionary = slots[_pending[i]]
        sl["free_in"] = int(sl["free_in"]) - 1
        if int(sl["free_in"]) <= 0:
            sl["drawer"].queue_free()
            sl["drawer"] = null
            _pending.remove_at(i)
        else:
            i += 1
    for n in BAKE_PER_FRAME:
        if _bake_queue.is_empty():
            break
        var nk: Vector2i = _bake_queue.pop_front()
        if not slots.has(nk):
            _bake_chunk(nk)
    if not baked and _bake_queue.is_empty() and _pending.is_empty():
        baked = true
        baked_all.emit()


func _bake_chunk(ck: Vector2i) -> void:
    var origin := Vector2(ck.x * CHUNK_PX, ck.y * CHUNK_PX)
    var vp := SubViewport.new()
    vp.size = Vector2i(CHUNK_PX, CHUNK_PX)
    vp.transparent_bg = false
    vp.disable_3d = true
    vp.gui_disable_input = true
    vp.msaa_2d = Viewport.MSAA_DISABLED
    vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
    vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
    vp.render_target_update_mode = SubViewport.UPDATE_ONCE
    add_child(vp)
    var d = Chunk.new()
    d.world = self
    d.cx = ck.x
    d.cy = ck.y
    d.position = -origin
    vp.add_child(d)
    var spr := Sprite2D.new()
    spr.centered = false
    spr.texture = vp.get_texture()
    spr.position = origin
    spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    add_child(spr)
    slots[ck] = {"vp": vp, "spr": spr, "drawer": d, "free_in": 3}
    _pending.append(ck)


# Tambal ulang sel di sekitar 'c' pada semua chunk yang bersinggungan (tanpa bake ulang penuh)
func _patch_cell(c: Vector2i) -> void:
    var x0 := maxi(c.x - 1, 0)
    var x1 := mini(c.x + 1, W - 1)
    var y0 := maxi(c.y - 1, 0)
    var y1 := mini(c.y + 1, H - 1)
    for ky in range(maxi((y0 - 1) / CH, 0), mini((y1 + 1) / CH, H / CH - 1) + 1):
        for kx in range(maxi((x0 - 1) / CH, 0), mini((x1 + 1) / CH, W / CH - 1) + 1):
            var ck := Vector2i(kx, ky)
            if not slots.has(ck):
                continue
            var ex0: int = kx * CH - 1
            var ex1: int = kx * CH + CH
            var ey0: int = ky * CH - 1
            var ey1: int = ky * CH + CH
            var list: Array = []
            for y in range(y0, y1 + 1):
                for x in range(x0, x1 + 1):
                    if x >= ex0 and x <= ex1 and y >= ey0 and y <= ey1:
                        list.append(Vector2i(x, y))
            if list.is_empty():
                continue
            var sl: Dictionary = slots[ck]
            var d = sl["drawer"]
            if d != null and d.cells.is_empty():
                continue   # bake penuh chunk ini masih berjalan; ia sudah memakai data terbaru
            if d == null:
                d = Chunk.new()
                d.world = self
                d.cx = kx
                d.cy = ky
                d.position = -Vector2(kx * CHUNK_PX, ky * CHUNK_PX)
                sl["vp"].add_child(d)
                sl["drawer"] = d
                d.cells = list
                _pending.append(ck)
            else:
                # sudah ada tambalan menunggu: gabungkan daftar sel
                for cc in list:
                    if not d.cells.has(cc):
                        d.cells.append(cc)
                d.cells.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
                d.queue_redraw()
            sl["free_in"] = 3
            sl["vp"].render_target_update_mode = SubViewport.UPDATE_ONCE


func _compute_reachable() -> void:
    reachable_mask.resize(W * H)
    var start: Vector2i = Vector2i(CENTER.x, CENTER.y + 3)
    # PackedInt32Array menghindari Array Vector2i raksasa saat flood-fill map 1M tile.
    var stack := PackedInt32Array()
    stack.append(idx(start.x, start.y))
    reachable_mask[idx(start.x, start.y)] = 1
    while not stack.is_empty():
        var cur_i: int = stack[stack.size() - 1]
        stack.resize(stack.size() - 1)
        var cur := Vector2i(cur_i % W, int(cur_i / W))
        for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
            var n: Vector2i = cur + d
            if not in_bounds(n):
                continue
            var ni := idx(n.x, n.y)
            if reachable_mask[ni] == 0 and not is_solid_cell(n):
                reachable_mask[ni] = 1
                stack.append(ni)
    # Titik spawn/monster/NPC cukup disampel tiap 2 tile; mengurangi pemakaian RAM
    # open_by_biome tanpa membuat zona penempatan terasa jarang.
    for y in range(0, H, 2):
        for x in range(0, W, 2):
            var i := idx(x, y)
            if reachable_mask[i] == 1 and _is_open(Vector2i(x, y), 1) and not _in_safe_zone(x, y):
                open_by_biome[biome[i]].append(Vector2i(x, y))


func _in_safe_zone(x: int, y: int) -> bool:
    for z in safe_zones:
        if z.has_point(Vector2i(x, y)):
            return true
    return false


func _is_open(c: Vector2i, clearance: int) -> bool:
    for dy in range(-clearance, clearance + 1):
        for dx in range(-clearance, clearance + 1):
            if is_solid_cell(c + Vector2i(dx, dy)):
                return false
    return true


# Posisi acak yang bisa dijangkau di biome tertentu, menjauh dari 'avoid'
func random_pos_in_biome(b: int, avoid: Vector2 = Vector2.ZERO, min_d: float = 0.0, rng: RandomNumberGenerator = null) -> Vector2:
    if b < 0 or b >= open_by_biome.size():
        return spawn_point()
    var lst: Array = open_by_biome[b]
    if lst.is_empty():
        return spawn_point()
    for i in 80:
        var n: int = (rng.randi() if rng else randi()) % lst.size()
        var p: Vector2 = cell_center(lst[n])
        if p.distance_to(avoid) >= min_d:
            return p
    return cell_center(lst[0])


# Cari titik terbuka terdekat dari sebuah sel
func find_open(c: Vector2i, clearance: int = 1) -> Vector2:
    for r in range(0, 12):
        for dy in range(-r, r + 1):
            for dx in range(-r, r + 1):
                if maxi(absi(dx), absi(dy)) != r:
                    continue
                var cc := c + Vector2i(dx, dy)
                if in_bounds(cc) and _is_open(cc, clearance):
                    return cell_center(cc)
    return cell_center(c)


func house_front(i: int) -> Vector2:
    var hs: Dictionary = houses[i]
    return Vector2((int(hs["x"]) + 2) * TILE, (int(hs["y"]) + 3) * TILE + 20.0)


func house_index(kind_name: String) -> int:
    for i in houses.size():
        if houses[i]["kind"] == kind_name:
            return i
    return 0


# ------------------------------------------------------------------ aksi mengumpulkan
# Cari tebangan/tambang/air tepat di depan pemain
func gather_target(pos: Vector2, dir: Vector2) -> Dictionary:
    for dist in [12.0, 22.0, 32.0]:
        var c := cell_of(pos + dir * dist)
        if not in_bounds(c):
            continue
        var k := get_kind(c)
        if k == K.TREE:
            return {"type": "tree", "cell": c}
        if k == K.ROCK:
            return {"type": "rock", "cell": c}
        if k == K.WATER:
            return {"type": "water", "cell": c}
    return {}


# Pukul pohon/batu. Kembalikan {"done": bool, "ore": String}
func hit_cell(c: Vector2i) -> Dictionary:
    var i := idx(c.x, c.y)
    var k: int = kind[i]
    if k != K.TREE and k != K.ROCK:
        return {"done": false}
    if not hits.has(i):
        hits[i] = 3 if k == K.TREE else 4
    hits[i] = int(hits[i]) - 1
    if int(hits[i]) > 0:
        return {"done": false}
    hits.erase(i)
    var o: String = String(ore.get(i, "stone"))
    if k == K.TREE:
        _set_kind(c, K.STUMP)
        regrow[i] = {"t": 90.0, "to": K.TREE}
    else:
        ore.erase(i)
        _set_kind(c, K.GROUND)
        regrow[i] = {"t": 150.0, "to": K.ROCK, "ore": o}
    return {"done": true, "ore": o}


func _process(delta: float) -> void:
    if not _bake_queue.is_empty() or not _pending.is_empty():
        _bake_step()
    if baked and not has_meta("in_dungeon"):
        _stream_t -= delta
        if _stream_t <= 0.0:
            _stream_t = 0.3
            if _player_ref == null or not is_instance_valid(_player_ref):
                _player_ref = get_tree().get_first_node_in_group("player")
            if _player_ref != null:
                var ck: Vector2i = _chunk_of(_player_ref.global_position)
                if ck != _stream_ck:
                    _stream_ck = ck
                    request_around(_player_ref.global_position)
    _acc += delta
    if _acc < 1.0:
        return
    var dt := _acc
    _acc = 0.0
    var done: Array = []
    for i in regrow.keys():
        regrow[i]["t"] = float(regrow[i]["t"]) - dt
        if float(regrow[i]["t"]) <= 0.0:
            var c := Vector2i(int(i) % W, int(i) / W)
            var pl = get_tree().get_first_node_in_group("player")
            if pl and pl.global_position.distance_to(cell_center(c)) < 28.0:
                regrow[i]["t"] = 5.0
                continue
            if regrow[i].has("ore"):
                ore[i] = regrow[i]["ore"]
            _set_kind(c, int(regrow[i]["to"]))
            done.append(i)
    for i in done:
        regrow.erase(i)


# ------------------------------------------------------------------ minimap
func make_minimap() -> ImageTexture:
    var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
    for y in H:
        for x in W:
            var i := idx(x, y)
            var c: Color = MAP_COL[biome[i]]
            match int(kind[i]):
                K.WATER:
                    c = Color(0.25, 0.5, 0.9)
                K.TREE:
                    c = c.darkened(0.35)
                K.DIRT, K.PLAZA:
                    c = Color(0.55, 0.38, 0.22)
                K.HOUSE:
                    c = Color(0.9, 0.3, 0.25)
                K.ROCK:
                    c = Color(0.5, 0.5, 0.55)
                K.CLIFF:
                    c = Color(0.42, 0.4, 0.38)
            img.set_pixel(x, y, c)
    return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ gambar
func draw_chunk(ci: CanvasItem, cx: int, cy: int) -> void:
    var x0 := cx * CH
    var y0 := cy * CH
    # margin 1 sel supaya garis tepi/overhang dari sel tetangga ikut tergambar (viewport memotong)
    for y in range(maxi(y0 - 1, 0), mini(y0 + CH + 1, H)):
        for x in range(maxi(x0 - 1, 0), mini(x0 + CH + 1, W)):
            _draw_cell(ci, x, y)
    var area := Rect2(Vector2(x0 * TILE, y0 * TILE), Vector2(CHUNK_PX, CHUNK_PX))
    _draw_structures(ci, area)


func _draw_structures(ci: CanvasItem, area: Rect2) -> void:
    for pt in portals():
        var portal: Vector2 = cell_center(pt["cell"])
        if not Rect2(portal - Vector2(100, 100), Vector2(200, 200)).intersects(area):
            continue
        if _portal_key(pt) != "":
            ci.draw_string(ThemeDB.fallback_font, portal + Vector2(-90, 66), String(pt["label"]), HORIZONTAL_ALIGNMENT_CENTER, 180, 12, Color(0.85, 0.95, 1.0))
            continue
        ci.draw_arc(portal, 52.0, 0.0, TAU, 48, Color(0.35, 0.85, 1.0, 0.95), 7.0)
        ci.draw_arc(portal, 39.0, 0.0, TAU, 48, Color(0.62, 0.38, 1.0, 0.9), 3.0)
        ci.draw_line(portal + Vector2(-26, 28), portal + Vector2(0, -36), Color(0.65, 0.9, 1.0), 4.0)
        ci.draw_line(portal + Vector2(0, -36), portal + Vector2(26, 28), Color(0.65, 0.9, 1.0), 4.0)
        ci.draw_line(portal + Vector2(26, 28), portal + Vector2(-26, 28), Color(0.65, 0.9, 1.0), 4.0)
        ci.draw_string(ThemeDB.fallback_font, portal + Vector2(-90, 82), String(pt["label"]), HORIZONTAL_ALIGNMENT_CENTER, 180, 12, Color(0.75, 0.9, 1.0))
    for hs in houses:
        var hr := Rect2(float(int(hs["x"]) * TILE), float(int(hs["y"]) * TILE), float(int(hs["w"]) * TILE), float(int(hs["h"]) * TILE)).grow(56.0)
        if hr.intersects(area):
            var hcx: float = float(int(hs["x"]) * TILE) + float(int(hs["w"]) * TILE) * 0.5
            var hby: float = float((int(hs["y"]) + int(hs["h"])) * TILE) - 2.0
            var hspr: String = String(hs.get("spr", ""))
            var htex: Texture2D = _dtex(hspr) if hspr != "" else null
            if htex == null:
                _apron(ci, hcx, hby, float(int(hs["w"]) * TILE) * 0.62, MAP_COL[int(hs.get("biome", 0))].darkened(0.45), int(hs["x"]) * 131 + int(hs["y"]))
            Art.ellipse(ci, Vector2(hcx, hby), float(int(hs["w"]) * TILE) * 0.52, 9.0, Color(0, 0, 0, 0.2), 20)
            if htex == null:
                Art.draw_house(ci, int(hs["x"]) * TILE, int(hs["y"]) * TILE, hs["w"], hs["h"], hs["kind"], hs["variant"], int(hs.get("biome", 0)))
    for lr in LAIRS:
        var lc: Vector2 = cell_center(lr["cell"])
        if Rect2(lc - Vector2(190, 190), Vector2(380, 380)).intersects(area):
            _draw_lair(ci, lc, int(lr["biome"]))
    _ensure_grids()
    for di in _grid_query(_dg, area):
        var d: Dictionary = castle_decals[di]
        if Rect2(d["p"], d["s"]).intersects(area):
            ci.draw_texture(_dtex(String(d["t"])), d["p"])
    var pidx: Array = _grid_query(_pg, area)
    for pi in pidx:
        var d: Dictionary = castle_props[pi]
        var dsz: Vector2 = d["s"]
        if Rect2(d["p"], dsz).intersects(area):
            Art.ellipse(ci, Vector2(float(d["p"].x) + dsz.x / 2.0, float(d["by"]) - 2.0), dsz.x * 0.42, minf(8.0, dsz.x * 0.1 + 2.0), Color(0, 0, 0, 0.22), 14)
    for cs in castles:
        _draw_castle(ci, cs, area)
    for pi in pidx:
        var d: Dictionary = castle_props[pi]
        if Rect2(d["p"], d["s"]).intersects(area):
            ci.draw_texture(_dtex(String(d["t"])), d["p"])


# Indeks spasial (ember 256px) untuk dekorasi: bake chunk tidak lagi menelusuri ribuan benda tiap kali.
const GRID_B := 256.0
var _pg := {}
var _dg := {}
var _pg_n := -1
var _dg_n := -1


func _ensure_grids() -> void:
    if _pg_n != castle_props.size():
        _pg = _grid_build(castle_props)
        _pg_n = castle_props.size()
    if _dg_n != castle_decals.size():
        _dg = _grid_build(castle_decals)
        _dg_n = castle_decals.size()


func _grid_build(arr: Array) -> Dictionary:
    var g := {}
    for i in arr.size():
        var d: Dictionary = arr[i]
        var p: Vector2 = d["p"]
        var sz: Vector2 = d["s"]
        for bx in range(floori(p.x / GRID_B), floori((p.x + sz.x) / GRID_B) + 1):
            for by in range(floori(p.y / GRID_B), floori((p.y + sz.y) / GRID_B) + 1):
                var k := Vector2i(bx, by)
                if not g.has(k):
                    g[k] = []
                g[k].append(i)
    return g


func _grid_query(g: Dictionary, area: Rect2) -> Array:
    var seen := {}
    for bx in range(floori(area.position.x / GRID_B), floori(area.end.x / GRID_B) + 1):
        for by in range(floori(area.position.y / GRID_B), floori(area.end.y / GRID_B) + 1):
            var k := Vector2i(bx, by)
            if g.has(k):
                for i in g[k]:
                    seen[i] = true
    var out: Array = seen.keys()
    out.sort()
    return out


func _draw_castle(ci: CanvasItem, cs: Dictionary, area: Rect2) -> void:
    var cb: int = int(cs["biome"])
    var ct: Texture2D = castle_by_biome[cb]
    var px: float = float(int(cs["x"]) * TILE)
    var base_y: float = float((int(cs["y"]) + int(cs["h"])) * TILE)
    var wpx: float = float(int(cs["w"]) * TILE)
    var pos := Vector2(px, base_y - float(int(cs["vis_h"]) * TILE))
    var sz := Vector2(wpx, float(int(cs["vis_h"]) * TILE))
    if ct != null:
        sz = ct.get_size()
        pos = Vector2(floorf(px + (wpx - sz.x) / 2.0), base_y - sz.y + 4.0)
    if not Rect2(pos - Vector2(0, 24), sz + Vector2(0, 24)).intersects(area):
        return
    if ct != null:
        _apron(ci, pos.x + sz.x / 2.0, base_y - 6.0, sz.x * 0.56, _edge_col(ct, MAP_COL[cb].darkened(0.4)), int(cs["x"]) * 17 + int(cs["y"]))
        Art.ellipse(ci, Vector2(pos.x + sz.x / 2.0, base_y + 2.0), sz.x * 0.48, 12.0, Color(0, 0, 0, 0.26), 24)
        ci.draw_texture(ct, pos)
    else:
        var col: Color = MAP_COL[cb]
        ci.draw_rect(Rect2(pos, sz), col.darkened(0.45))
        ci.draw_rect(Rect2(pos, sz), col.lightened(0.2), false, 3.0)
    var label: String = "Kastil " + String(BNAMES[cb])
    ci.draw_string(ThemeDB.fallback_font, pos + Vector2(sz.x * 0.5 - 70.0, -6.0), label, HORIZONTAL_ALIGNMENT_CENTER, 140, 12, Color(1, 1, 1, 0.9))


# Gambar ulang sel tertentu (tambalan). 'cells' sudah terurut baris demi baris.
func draw_cells(ci: CanvasItem, list: Array) -> void:
    var bb := Rect2(Vector2(list[0]) * TILE, Vector2(TILE, TILE))
    for c in list:
        _draw_cell(ci, c.x, c.y)
        bb = bb.merge(Rect2(Vector2(c) * TILE, Vector2(TILE, TILE)))
    _draw_structures(ci, bb)


func _draw_lair(ci: CanvasItem, c: Vector2, b: int) -> void:
    var col: Color = MAP_COL[b].darkened(0.5)
    ci.draw_arc(c, 150.0, 0.0, TAU, 56, Color(col.r, col.g, col.b, 0.55), 4.0)
    ci.draw_arc(c, 120.0, 0.0, TAU, 56, Color(col.r, col.g, col.b, 0.35), 2.0)
    for i in 8:
        var a: float = TAU * i / 8.0
        ci.draw_line(c + Vector2.from_angle(a) * 120.0, c + Vector2.from_angle(a + 0.4) * 150.0, Color(col.r, col.g, col.b, 0.6), 3.0)
        var sp: Vector2 = c + Vector2.from_angle(a + 0.2) * 162.0
        Art.ellipse(ci, sp, 7.0, 5.0, Color(0.4, 0.4, 0.45))
        Art.ellipse(ci, sp + Vector2(-1, -2), 4.0, 2.5, Color(0.6, 0.6, 0.66))


func _draw_cell(ci: CanvasItem, x: int, y: int) -> void:
    var i := idx(x, y)
    var k: int = kind[i]
    var b: int = biome[i]
    var pos := Vector2(x * TILE, y * TILE)
    var tx: Dictionary = textures[b]
    var hv := _h(x, y, 1)
    match k:
        K.WATER:
            ci.draw_texture(tx["water"], pos)
            _shore(ci, x, y, pos, b)
            if hv % 7 == 0:
                var sx: float = pos.x + float(hv % 20) + 4.0
                ci.draw_line(Vector2(sx, pos.y + 12), Vector2(sx + 6, pos.y + 12), Color(1, 1, 1, 0.35), 1.0)
            return
        K.DIRT:
            var dx_town: float = float(x - CENTER.x) / TOWN_RX
            var dy_town: float = float(y - CENTER.y) / TOWN_RY
            var city_road: bool = world_id == 0 and b == 0 and dx_town * dx_town + dy_town * dy_town < 1.08
            if city_road:
                ci.draw_texture(plaza_tex, pos)
                _town_road_curb(ci, x, y, pos)
            else:
                var dl: Array = dirt_by_biome[b]
                ci.draw_texture(dl[hv % dl.size()], pos)
                _dirt_edges(ci, x, y, pos, b, hv)
                _road_fringe(ci, x, y, pos, b, hv)
                _biome_road_detail(ci, x, y, pos, b, hv)
            return
        K.PLAZA:
            ci.draw_texture(plaza_tex, pos)
            if world_id == 0 and b == 0:
                _town_road_curb(ci, x, y, pos)
            return
    # tanah dasar + variasi warna + percampuran antar biome
    var tn: float = _tone_at(x, y)
    var v: float = 0.93 + float(hv % 100) / 100.0 * 0.10 + tn * 0.07
    var gtex: Texture2D = tx["ground2"] if hv % 5 == 0 else tx["ground"]
    ci.draw_texture(gtex, pos, Color(v * (1.0 + tn * 0.03), v, v * (1.0 - tn * 0.03)))
    for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
        var nx: int = x + d.x
        var ny: int = y + d.y
        if nx >= 0 and ny >= 0 and nx < W and ny < H:
            var nb: int = biome[idx(nx, ny)]
            if nb != b and nb != 0 and b != 0 and kind[idx(nx, ny)] != K.WATER:
                _biome_edge(ci, pos, nb, d, hv)
    if k == K.CLIFF:
        _draw_cliff(ci, x, y, pos, b, hv)
        return
    if hill.size() == W * H and hill[i] == 1:
        _draw_hill(ci, x, y, pos, b, hv)
    match k:
        K.GROUND, K.STUMP:
            _decor(ci, b, pos, hv)
            _decor_extra(ci, b, pos, x, y)
            _biome_sidewalk(ci, x, y, pos, b, hv)
            if k == K.STUMP:
                Art.draw_stump(ci, pos + Vector2(16, 16))
        K.TREE:
            Art.ellipse(ci, pos + Vector2(16, 27), 13.0, 4.5, Color(0, 0, 0, 0.2), 12)
            _draw_obj_var(ci, tx["tree"], pos, hv)
        K.BUSH:
            _decor(ci, b, pos, hv)
            Art.ellipse(ci, pos + Vector2(16, 27), 10.0, 3.5, Color(0, 0, 0, 0.18), 10)
            _draw_obj_var(ci, tx["bush"], pos, hv)
        K.ROCK:
            Art.draw_rock(ci, pos + Vector2(16, 17), String(ore.get(i, "stone")), IDS[b], hv / 3)
        K.HOUSE:
            if plaza_cells.has(i):
                ci.draw_texture(plaza_tex, pos)


func _is_hill(x: int, y: int) -> bool:
    return x >= 0 and y >= 0 and x < W and y < H and hill.size() == W * H and hill[idx(x, y)] == 1


# Kontur permukaan: bibir atas, sisi teduh, garis lapisan tanah, dan aksen kecil
# mengikuti warna biome tanpa menambah node atau animasi.
func _draw_hill(ci: CanvasItem, x: int, y: int, pos: Vector2, b: int, hv: int) -> void:
    var base: Color = MAP_COL[b]
    var surface: Color = base.lightened(0.10)
    var accent: Color = base.lightened(0.34)
    match b:
        0, 1, 8, 9, 10, 14:
            surface = base.lerp(Color(0.24, 0.48, 0.22), 0.28)
            accent = Color(0.63, 0.76, 0.43, 0.85)
        2:
            surface = base.lerp(Color(0.82, 0.65, 0.38), 0.24)
            accent = Color(1.0, 0.86, 0.58, 0.9)
        3:
            surface = base.lerp(Color(0.83, 0.91, 0.98), 0.30)
            accent = Color(1.0, 1.0, 1.0, 0.95)
        4:
            surface = base.lerp(Color(0.34, 0.12, 0.10), 0.25)
            accent = Color(1.0, 0.48, 0.18, 0.85)
        5, 6, 7:
            surface = base.lerp(Color(0.12, 0.12, 0.22), 0.25)
            accent = Color(0.62, 0.48, 0.82, 0.75)
        11, 13, 15:
            surface = base.lerp(Color(0.22, 0.58, 0.68), 0.22)
            accent = Color(0.65, 0.92, 1.0, 0.85)
        12:
            surface = base.lerp(Color(0.48, 0.39, 0.30), 0.25)
            accent = Color(0.83, 0.72, 0.55, 0.8)
    var top_open: bool = not _is_hill(x, y - 1)
    var left_open: bool = not _is_hill(x - 1, y)
    var right_open: bool = not _is_hill(x + 1, y)
    var bottom_open: bool = not _is_hill(x, y + 1)
    ci.draw_rect(Rect2(pos, Vector2(TILE, TILE)), surface)
    if top_open:
        ci.draw_rect(Rect2(pos.x + 1, pos.y + 1, TILE - 2, 3), accent)
        ci.draw_line(pos + Vector2(3, 6), pos + Vector2(TILE - 4, 6), Color(1, 1, 1, 0.16), 1.0)
    if left_open:
        ci.draw_rect(Rect2(pos.x, pos.y, 2, TILE), surface.lightened(0.16))
    if right_open:
        ci.draw_rect(Rect2(pos.x + TILE - 3, pos.y, 3, TILE), Color(0, 0, 0, 0.13))
    if bottom_open:
        var face: Color = base.darkened(0.34)
        ci.draw_rect(Rect2(pos.x, pos.y + TILE - 8, TILE, 8), face)
        ci.draw_rect(Rect2(pos.x, pos.y + TILE - 8, TILE, 2), base.lightened(0.18))
        ci.draw_line(pos + Vector2(2, TILE - 3), pos + Vector2(TILE - 2, TILE - 3), Color(0, 0, 0, 0.22), 1.0)
    # Detail permukaan kecil mengikuti karakter biome, semuanya statis dan deterministik.
    if hv % 11 == 0:
        var sx: float = pos.x + float((hv >> 4) % 20) + 5.0
        var sy: float = pos.y + float((hv >> 9) % 12) + 9.0
        ci.draw_line(Vector2(sx, sy), Vector2(sx + 5, sy - 1), base.darkened(0.22), 1.0)
    if hv % 37 == 0:
        var rx: float = pos.x + float((hv >> 7) % 20) + 5.0
        var ry: float = pos.y + float((hv >> 12) % 16) + 8.0
        ci.draw_rect(Rect2(rx, ry, 3, 2), base.darkened(0.28))
    if b == 3 and hv % 5 == 0:
        var sx2: float = pos.x + float((hv >> 5) % 22) + 4.0
        var sy2: float = pos.y + float((hv >> 10) % 20) + 5.0
        ci.draw_circle(Vector2(sx2, sy2), 1.2, Color(1, 1, 1, 0.75))
    elif b == 4 and hv % 7 == 0:
        var cx2: float = pos.x + float((hv >> 6) % 20) + 5.0
        var cy2: float = pos.y + float((hv >> 11) % 18) + 7.0
        ci.draw_line(Vector2(cx2, cy2), Vector2(cx2 + 3, cy2 + 4), Color(1.0, 0.42, 0.12, 0.75), 1.0)
    elif (b == 8 or b == 9 or b == 10) and hv % 9 == 0:
        var fx: float = pos.x + float((hv >> 4) % 22) + 4.0
        var fy: float = pos.y + float((hv >> 9) % 18) + 7.0
        ci.draw_circle(Vector2(fx, fy), 1.0, accent)
    elif (b == 11 or b == 13 or b == 15) and hv % 13 == 0:
        var gx: float = pos.x + float((hv >> 3) % 22) + 4.0
        var gy: float = pos.y + float((hv >> 8) % 18) + 7.0
        ci.draw_line(Vector2(gx, gy + 3), Vector2(gx + 2, gy - 2), accent, 1.0)


# Tebing penghalang: tembok batu 2 baris. Baris atas = permukaan, baris bawah = dinding bergaris.
func _draw_cliff(ci: CanvasItem, x: int, y: int, pos: Vector2, b: int, hv: int) -> void:
    var base: Color = MAP_COL[b].lerp(Color(0.5, 0.48, 0.45), 0.55)
    var top_open: bool = get_kind(Vector2i(x, y - 1)) != K.CLIFF
    var bot_open: bool = get_kind(Vector2i(x, y + 1)) != K.CLIFF
    var v: float = 0.9 + float(hv % 100) / 100.0 * 0.2
    var col: Color = base * Color(v, v, v, 1.0)
    # permukaan dataran; hanya baris paling bawah yang jadi dinding tebing
    ci.draw_rect(Rect2(pos, Vector2(TILE, TILE)), col.lightened(0.12) if not bot_open else col.darkened(0.15))
    if not bot_open:
        for j in 3:
            var sx: float = pos.x + float((hv >> (j * 4)) % 24) + 3.0
            var sy: float = pos.y + float((hv >> (j * 4 + 2)) % 24) + 3.0
            ci.draw_rect(Rect2(sx, sy, 3, 2), col.lightened(0.22))
            ci.draw_rect(Rect2(sx + 5, sy + 4, 2, 2), col.darkened(0.18))
    if top_open:
        ci.draw_rect(Rect2(pos.x, pos.y, TILE, 3), Color(1, 1, 0.92, 0.35))
    if bot_open:
        for j in 4:
            var cx: float = pos.x + float(j * 8) + float((hv >> j) % 5) + 2.0
            ci.draw_line(Vector2(cx, pos.y + 2), Vector2(cx, pos.y + TILE - 2), col.darkened(0.35), 2.0)
    if get_kind(Vector2i(x - 1, y)) != K.CLIFF:
        ci.draw_rect(Rect2(pos.x, pos.y, 3, TILE), Color(1, 1, 0.92, 0.18))
    if get_kind(Vector2i(x + 1, y)) != K.CLIFF:
        ci.draw_rect(Rect2(pos.x + TILE - 3, pos.y, 3, TILE), Color(0, 0, 0, 0.3))
    if bot_open:
        ci.draw_rect(Rect2(pos.x, pos.y + TILE - 4, TILE, 4), Color(0, 0, 0, 0.4))


func _draw_obj(ci: CanvasItem, t: Texture2D, pos: Vector2) -> void:
    # sprite pohon/semak: rata tengah-bawah di dalam sel, boleh lebih tinggi dari 1 tile
    var sz: Vector2 = t.get_size()
    ci.draw_texture(t, pos + Vector2(floorf((float(TILE) - sz.x) / 2.0), float(TILE) - sz.y))


func _shore(ci: CanvasItem, x: int, y: int, pos: Vector2, b: int) -> void:
    var col := Color(1, 1, 1, 0.5)
    if b == 4:
        col = Color(1.0, 0.8, 0.3, 0.55)
    var c0: Color = col
    var c1 := Color(col.r, col.g, col.b, 0.0)
    var dk := Color(0, 0, 0, 0.22)
    var dk1 := Color(0, 0, 0, 0.0)
    var T: float = float(TILE)
    var hv: int = _h(x, y, 5)
    var land := 0
    if get_kind(Vector2i(x, y - 1)) != K.WATER:
        ci.draw_polygon(PackedVector2Array([pos, pos + Vector2(T, 0), pos + Vector2(T, 6), pos + Vector2(0, 6)]), PackedColorArray([c0, c0, c1, c1]))
        land += 1
    if get_kind(Vector2i(x, y + 1)) != K.WATER:
        ci.draw_polygon(PackedVector2Array([pos + Vector2(0, T - 7), pos + Vector2(T, T - 7), pos + Vector2(T, T), pos + Vector2(0, T)]), PackedColorArray([dk1, dk1, dk, dk]))
        land += 1
    if get_kind(Vector2i(x - 1, y)) != K.WATER:
        ci.draw_polygon(PackedVector2Array([pos, pos + Vector2(6, 0), pos + Vector2(6, T), pos + Vector2(0, T)]), PackedColorArray([c0, c1, c1, c0]))
        land += 1
    if get_kind(Vector2i(x + 1, y)) != K.WATER:
        ci.draw_polygon(PackedVector2Array([pos + Vector2(T - 6, 0), pos + Vector2(T, 0), pos + Vector2(T, T), pos + Vector2(T - 6, T)]), PackedColorArray([c1, c0, c0, c1]))
        land += 1
    if land == 0:
        # air dalam: sedikit lebih gelap, plus daun teratai di perairan hijau
        ci.draw_rect(Rect2(pos, Vector2(T, T)), Color(0, 0.05, 0.12, 0.12))
        if hv % 23 == 0 and (b == 0 or b == 1 or b == 8 or b == 9 or b == 10 or b == 14):
            var lc: Vector2 = pos + Vector2(float(8 + hv % 14), float(9 + (hv / 5) % 14))
            Art.ellipse(ci, lc, 6.0, 4.0, Color(0.16, 0.45, 0.22), 12)
            ci.draw_line(lc, lc + Vector2(6, -1), Color(0.05, 0.2, 0.1, 0.9), 1.0)
            if hv % 2 == 0:
                ci.draw_circle(lc + Vector2(-1, -1), 1.6, Color(1.0, 0.6, 0.75))
        elif hv % 11 == 0:
            ci.draw_line(pos + Vector2(6, 16), pos + Vector2(14, 16), Color(1, 1, 1, 0.16), 1.0)
    # Kilau air dan butiran tepian dibedakan menurut jenis perairan biome.
    if land > 0 and hv % 3 == 0:
        var wx: float = pos.x + float((hv >> 5) % 18) + 6.0
        var wy: float = pos.y + float((hv >> 10) % 20) + 6.0
        var foam := Color(0.88, 0.96, 1.0, 0.48)
        if b == 2:
            foam = Color(0.94, 0.79, 0.52, 0.58)
        elif b == 3:
            foam = Color(1.0, 1.0, 1.0, 0.72)
        elif b == 4:
            foam = Color(1.0, 0.62, 0.24, 0.58)
        elif b == 13:
            foam = Color(0.55, 1.0, 0.94, 0.62)
        ci.draw_line(Vector2(wx, wy), Vector2(wx + 4.0, wy - 1.0), foam, 1.0)
        if hv % 2 == 0:
            ci.draw_circle(Vector2(wx + 6.0, wy + 2.0), 1.0, foam)


# Transisi tepi jalan: tanah dasar biome "merembes" ke pinggir tile jalan dengan bentuk bergerigi.
# edges.png = 12 potongan 32x32: N0 N1 E0 E1 S0 S1 W0 W1 lalu sudut NW NE SE SW.
func _dirt_edges(ci: CanvasItem, x: int, y: int, pos: Vector2, b: int = 0, hv: int = 0) -> void:
    var et: Texture2D = edge_by_biome[b]
    if et == null:
        _dirt_edges_plain(ci, x, y, pos, b)
        return
    var pn: bool = _is_path(x, y - 1)
    var pe: bool = _is_path(x + 1, y)
    var ps: bool = _is_path(x, y + 1)
    var pw: bool = _is_path(x - 1, y)
    if not pn:
        _edge_piece(ci, et, pos, hv % 2)
    if not pe:
        _edge_piece(ci, et, pos, 2 + (hv / 2) % 2)
    if not ps:
        _edge_piece(ci, et, pos, 4 + (hv / 4) % 2)
    if not pw:
        _edge_piece(ci, et, pos, 6 + (hv / 8) % 2)
    if pn and pw and not _is_path(x - 1, y - 1):
        _edge_piece(ci, et, pos, 8)
    if pn and pe and not _is_path(x + 1, y - 1):
        _edge_piece(ci, et, pos, 9)
    if ps and pe and not _is_path(x + 1, y + 1):
        _edge_piece(ci, et, pos, 10)
    if ps and pw and not _is_path(x - 1, y + 1):
        _edge_piece(ci, et, pos, 11)


func _edge_piece(ci: CanvasItem, et: Texture2D, pos: Vector2, i: int) -> void:
    ci.draw_texture_rect_region(et, Rect2(pos, Vector2(TILE, TILE)), Rect2(float(i * 32), 0.0, 32.0, 32.0))


func _dirt_edges_plain(ci: CanvasItem, x: int, y: int, pos: Vector2, b: int = 0) -> void:
    # garis tepi jalan dibuat tipis & sesuai biome supaya tekstur tanah tetap kelihatan
    var e := Color(0.30, 0.20, 0.10, 0.45)
    var g := Color(0.28, 0.5, 0.2, 0.35)
    var use_g := true
    match IDS[b]:
        "desert":
            e = Color(0.45, 0.28, 0.12, 0.4)
            use_g = false
        "snow":
            e = Color(0.32, 0.28, 0.30, 0.4)
            use_g = false
        "volcano":
            e = Color(0.08, 0.04, 0.06, 0.55)
            use_g = false
    var t := 2.0
    if not _is_path(x, y - 1):
        ci.draw_rect(Rect2(pos.x, pos.y, TILE, t), e)
        if use_g:
            ci.draw_rect(Rect2(pos.x, pos.y - 2, TILE, 2), g)
    if not _is_path(x, y + 1):
        ci.draw_rect(Rect2(pos.x, pos.y + TILE - t, TILE, t), e)
    if not _is_path(x - 1, y):
        ci.draw_rect(Rect2(pos.x, pos.y, t, TILE), e)
    if not _is_path(x + 1, y):
        ci.draw_rect(Rect2(pos.x + TILE - t, pos.y, t, TILE), e)


func _is_path(x: int, y: int) -> bool:
    var k := get_kind(Vector2i(x, y))
    return k == K.DIRT or k == K.PLAZA or k == K.HOUSE


# Trotoar prosedural: strip batu kecil di tile tanah yang berbatasan dengan jalan kota.
func _town_sidewalk(ci: CanvasItem, x: int, y: int, pos: Vector2) -> void:
    var ex: float = float(x - CENTER.x) / (TOWN_RX + 2.0)
    var ey: float = float(y - CENTER.y) / (TOWN_RY + 2.0)
    if ex * ex + ey * ey > 1.0:
        return
    var stone := Color(0.48, 0.46, 0.41, 0.92)
    var seam := Color(0.22, 0.21, 0.19, 0.8)
    var highlight := Color(0.72, 0.68, 0.59, 0.72)
    if get_kind(Vector2i(x, y - 1)) == K.DIRT or get_kind(Vector2i(x, y - 1)) == K.PLAZA:
        ci.draw_rect(Rect2(pos.x, pos.y, TILE, 5), stone)
        ci.draw_rect(Rect2(pos.x, pos.y + 4, TILE, 1), seam)
        ci.draw_line(pos + Vector2(0, 1), pos + Vector2(TILE, 1), highlight, 1.0)
    if get_kind(Vector2i(x, y + 1)) == K.DIRT or get_kind(Vector2i(x, y + 1)) == K.PLAZA:
        ci.draw_rect(Rect2(pos.x, pos.y + TILE - 5, TILE, 5), stone)
        ci.draw_rect(Rect2(pos.x, pos.y + TILE - 5, TILE, 1), seam)
    if get_kind(Vector2i(x - 1, y)) == K.DIRT or get_kind(Vector2i(x - 1, y)) == K.PLAZA:
        ci.draw_rect(Rect2(pos.x, pos.y, 5, TILE), stone)
        ci.draw_rect(Rect2(pos.x + 4, pos.y, 1, TILE), seam)
    if get_kind(Vector2i(x + 1, y)) == K.DIRT or get_kind(Vector2i(x + 1, y)) == K.PLAZA:
        ci.draw_rect(Rect2(pos.x + TILE - 5, pos.y, 5, TILE), stone)
        ci.draw_rect(Rect2(pos.x + TILE - 5, pos.y, 1, TILE), seam)


# Detail jalan universal: batu pijakan, bekas roda, dan bahu jalan mengikuti biome.
# Semua bentuk deterministik dan digambar saat bake chunk; tidak membuat node tambahan.
func _biome_road_detail(ci: CanvasItem, x: int, y: int, pos: Vector2, b: int, hv: int) -> void:
    var edge := Color(0.28, 0.22, 0.16, 0.42)
    var light := Color(0.78, 0.69, 0.52, 0.30)
    var mark := Color(0.38, 0.31, 0.23, 0.28)
    match b:
        2:
            edge = Color(0.52, 0.37, 0.20, 0.42)
            light = Color(0.98, 0.82, 0.53, 0.34)
            mark = Color(0.68, 0.51, 0.30, 0.32)
        3:
            edge = Color(0.43, 0.50, 0.60, 0.42)
            light = Color(1.0, 1.0, 1.0, 0.48)
            mark = Color(0.76, 0.86, 0.96, 0.44)
        4:
            edge = Color(0.18, 0.08, 0.08, 0.55)
            light = Color(1.0, 0.42, 0.16, 0.34)
            mark = Color(0.10, 0.06, 0.08, 0.50)
        5, 6, 7, 12:
            edge = Color(0.16, 0.14, 0.24, 0.52)
            light = Color(0.64, 0.55, 0.82, 0.30)
            mark = Color(0.08, 0.07, 0.14, 0.40)
        8, 9, 10, 14:
            edge = Color(0.18, 0.32, 0.20, 0.42)
            light = Color(0.70, 0.82, 0.48, 0.32)
            mark = Color(0.24, 0.38, 0.22, 0.30)
        11, 13, 15:
            edge = Color(0.10, 0.28, 0.34, 0.48)
            light = Color(0.62, 0.94, 1.0, 0.38)
            mark = Color(0.08, 0.20, 0.28, 0.42)
    # Bahu jalan gelap tipis di sisi yang berbatasan dengan tanah.
    if not _is_path(x - 1, y):
        ci.draw_rect(Rect2(pos.x, pos.y + 2, 2, TILE - 4), edge)
    if not _is_path(x + 1, y):
        ci.draw_rect(Rect2(pos.x + TILE - 2, pos.y + 2, 2, TILE - 4), edge)
    if not _is_path(x, y - 1):
        ci.draw_rect(Rect2(pos.x + 2, pos.y, TILE - 4, 2), edge)
    if not _is_path(x, y + 1):
        ci.draw_rect(Rect2(pos.x + 2, pos.y + TILE - 2, TILE - 4, 2), edge)
    # Variasi paving/jejak roda kecil, jarang agar tekstur jalan tetap terbaca.
    if hv % 5 == 0:
        var px: float = pos.x + float((hv >> 4) % 20) + 6.0
        var py: float = pos.y + float((hv >> 9) % 20) + 6.0
        ci.draw_rect(Rect2(px, py, 4, 2), mark)
        ci.draw_line(Vector2(px, py), Vector2(px + 3, py), light, 1.0)
    if hv % 13 == 0:
        var sx: float = pos.x + float((hv >> 6) % 22) + 5.0
        var sy: float = pos.y + float((hv >> 11) % 22) + 5.0
        ci.draw_rect(Rect2(sx, sy, 2, 2), light)


# Trotoar/bahu jalan ringan untuk seluruh biome, bukan hanya ibu kota.
func _biome_sidewalk(ci: CanvasItem, x: int, y: int, pos: Vector2, b: int, hv: int) -> void:
    var north: bool = _is_path(x, y - 1)
    var south: bool = _is_path(x, y + 1)
    var west: bool = _is_path(x - 1, y)
    var east: bool = _is_path(x + 1, y)
    if not (north or south or west or east):
        return
    var stone := Color(0.48, 0.46, 0.41, 0.86)
    var seam := Color(0.20, 0.20, 0.20, 0.72)
    var hi := Color(0.78, 0.74, 0.65, 0.62)
    match b:
        2:
            stone = Color(0.67, 0.54, 0.37, 0.88)
            seam = Color(0.36, 0.27, 0.18, 0.70)
            hi = Color(0.91, 0.78, 0.57, 0.60)
        3:
            stone = Color(0.72, 0.80, 0.89, 0.90)
            seam = Color(0.40, 0.49, 0.60, 0.72)
            hi = Color(0.98, 1.0, 1.0, 0.76)
        4:
            stone = Color(0.27, 0.20, 0.22, 0.90)
            seam = Color(0.10, 0.07, 0.08, 0.78)
            hi = Color(0.78, 0.34, 0.18, 0.54)
        5, 6, 7, 12:
            stone = Color(0.34, 0.31, 0.43, 0.90)
            seam = Color(0.13, 0.12, 0.20, 0.78)
            hi = Color(0.68, 0.62, 0.82, 0.62)
        8, 9, 10, 14:
            stone = Color(0.39, 0.52, 0.36, 0.88)
            seam = Color(0.18, 0.30, 0.18, 0.72)
            hi = Color(0.73, 0.82, 0.55, 0.62)
        11, 13, 15:
            stone = Color(0.34, 0.57, 0.62, 0.90)
            seam = Color(0.12, 0.29, 0.34, 0.76)
            hi = Color(0.72, 0.96, 0.96, 0.68)
    if north:
        ci.draw_rect(Rect2(pos.x, pos.y, TILE, 5), stone)
        ci.draw_rect(Rect2(pos.x, pos.y + 4, TILE, 1), seam)
        ci.draw_line(pos + Vector2(1, 1), pos + Vector2(TILE - 1, 1), hi, 1.0)
    if south:
        ci.draw_rect(Rect2(pos.x, pos.y + TILE - 5, TILE, 5), stone)
        ci.draw_rect(Rect2(pos.x, pos.y + TILE - 5, TILE, 1), seam)
    if west:
        ci.draw_rect(Rect2(pos.x, pos.y, 5, TILE), stone)
        ci.draw_rect(Rect2(pos.x + 4, pos.y, 1, TILE), seam)
    if east:
        ci.draw_rect(Rect2(pos.x + TILE - 5, pos.y, 5, TILE), stone)
        ci.draw_rect(Rect2(pos.x + TILE - 5, pos.y, 1, TILE), seam)
    # Celah batu dan aksen khas medan, satu detail kecil tiap beberapa tile.
    if hv % 7 == 0:
        var sx: float = pos.x + float((hv >> 3) % 22) + 5.0
        var sy: float = pos.y + float((hv >> 8) % 22) + 5.0
        ci.draw_rect(Rect2(sx, sy, 2, 1), seam)
    if b == 3 and hv % 9 == 0:
        ci.draw_circle(pos + Vector2(25, 5), 1.2, Color(1, 1, 1, 0.85))
    elif b == 2 and hv % 11 == 0:
        ci.draw_rect(Rect2(pos.x + 24, pos.y + 24, 2, 2), Color(0.75, 0.56, 0.32, 0.8))
    elif (b == 8 or b == 9 or b == 10) and hv % 13 == 0:
        ci.draw_circle(pos + Vector2(25, 6), 1.2, Color(0.65, 0.78, 0.42, 0.8))



# Bibir jalan kota diberi garis batu tipis agar pertemuan jalan dan trotoar tidak terputus.
func _town_road_curb(ci: CanvasItem, x: int, y: int, pos: Vector2) -> void:
    var edge := Color(0.38, 0.36, 0.32, 0.95)
    var light := Color(0.66, 0.62, 0.54, 0.75)
    if get_kind(Vector2i(x, y - 1)) != K.DIRT and get_kind(Vector2i(x, y - 1)) != K.PLAZA:
        ci.draw_rect(Rect2(pos.x, pos.y, TILE, 2), edge)
        ci.draw_line(pos + Vector2(0, 1), pos + Vector2(TILE, 1), light, 1.0)
    if get_kind(Vector2i(x, y + 1)) != K.DIRT and get_kind(Vector2i(x, y + 1)) != K.PLAZA:
        ci.draw_rect(Rect2(pos.x, pos.y + TILE - 2, TILE, 2), edge)
    if get_kind(Vector2i(x - 1, y)) != K.DIRT and get_kind(Vector2i(x - 1, y)) != K.PLAZA:
        ci.draw_rect(Rect2(pos.x, pos.y, 2, TILE), edge)
    if get_kind(Vector2i(x + 1, y)) != K.DIRT and get_kind(Vector2i(x + 1, y)) != K.PLAZA:
        ci.draw_rect(Rect2(pos.x + TILE - 2, pos.y, 2, TILE), edge)


func _ox(hv: int, shift: int, span: int) -> float:
    return float((hv >> shift) % span) + 2.0


# Hiasan kecil di tanah: rumput, kerikil, bunga, jamur, retakan, kristal es, bara
func _decor(ci: CanvasItem, b: int, pos: Vector2, hv: int) -> void:
    var r1: float = float(hv % 100) / 100.0
    var r2: float = float((hv / 100) % 100) / 100.0
    var r3: float = float((hv / 10000) % 100) / 100.0
    match b:
        0, 1:
            var gc := Color(0.2, 0.5, 0.2, 0.9)
            if r1 < 0.6:
                for j in 3:
                    var bx: float = pos.x + _ox(hv, j * 3 + 1, 26)
                    var by: float = pos.y + 8.0 + _ox(hv, j * 3 + 2, 20)
                    var lean: float = 1.0 if (hv >> (j + 4)) % 2 == 0 else -1.0
                    ci.draw_line(Vector2(bx, by), Vector2(bx + lean, by - 3.0), gc.lightened(0.1 * j), 1.0)
                    ci.draw_line(Vector2(bx + 1, by), Vector2(bx + 1 - lean, by - 4.0), gc, 1.0)
            if r2 < 0.16:
                var fx: float = pos.x + _ox(hv, 5, 24)
                var fy: float = pos.y + 8.0 + _ox(hv, 9, 16)
                var cols := [Color(1, 1, 1), Color(1, 0.9, 0.25), Color(1, 0.55, 0.7), Color(0.75, 0.55, 1.0), Color(1, 0.4, 0.35), Color(0.5, 0.75, 1.0)]
                var fc: Color = cols[int(r3 * 100.0) % cols.size()]
                ci.draw_rect(Rect2(fx, fy, 1, 3), Color(0.2, 0.55, 0.25))
                ci.draw_rect(Rect2(fx - 1, fy - 2, 3, 1), fc)
                ci.draw_rect(Rect2(fx, fy - 3, 1, 3), fc)
                ci.draw_rect(Rect2(fx, fy - 2, 1, 1), Color(1, 0.85, 0.2))
            if r2 > 0.88:
                var kx: float = pos.x + _ox(hv, 7, 24)
                var ky: float = pos.y + 8.0 + _ox(hv, 11, 18)
                ci.draw_rect(Rect2(kx, ky, 3, 2), Color(0.55, 0.55, 0.58))
                ci.draw_rect(Rect2(kx + 1, ky - 1, 2, 1), Color(0.7, 0.7, 0.72))
                ci.draw_rect(Rect2(kx + 4, ky + 1, 1, 1), Color(0.45, 0.45, 0.48))
            if r3 < 0.03:
                var mx: float = pos.x + _ox(hv, 13, 22)
                var my: float = pos.y + 12.0 + _ox(hv, 3, 12)
                ci.draw_rect(Rect2(mx, my, 1, 3), Color(0.95, 0.9, 0.8))
                ci.draw_rect(Rect2(mx - 1, my - 2, 3, 2), Color(0.85, 0.2, 0.2))
                ci.draw_rect(Rect2(mx, my - 2, 1, 1), Color.WHITE)
        2:
            if r1 < 0.22:
                var kx2: float = pos.x + _ox(hv, 2, 24)
                var ky2: float = pos.y + _ox(hv, 6, 24)
                ci.draw_rect(Rect2(kx2, ky2, 3, 2), Color(0.62, 0.5, 0.36))
                ci.draw_rect(Rect2(kx2, ky2, 2, 1), Color(0.78, 0.66, 0.5))
            if r2 < 0.2:
                var gx: float = pos.x + _ox(hv, 4, 24)
                var gy: float = pos.y + 8.0 + _ox(hv, 8, 18)
                ci.draw_line(Vector2(gx, gy), Vector2(gx - 1, gy - 4), Color(0.7, 0.6, 0.3), 1.0)
                ci.draw_line(Vector2(gx + 1, gy), Vector2(gx + 2, gy - 3), Color(0.62, 0.55, 0.28), 1.0)
            if r3 < 0.1:
                var cx2: float = pos.x + _ox(hv, 10, 18)
                var cy2: float = pos.y + _ox(hv, 12, 18)
                ci.draw_polyline(PackedVector2Array([Vector2(cx2, cy2), Vector2(cx2 + 3, cy2 + 2), Vector2(cx2 + 2, cy2 + 5), Vector2(cx2 + 6, cy2 + 7)]), Color(0.5, 0.4, 0.25, 0.7), 1.0)
            if r3 > 0.985:
                var bx2: float = pos.x + _ox(hv, 3, 20)
                var by2: float = pos.y + _ox(hv, 9, 20)
                ci.draw_line(Vector2(bx2, by2), Vector2(bx2 + 7, by2 + 2), Color(0.95, 0.93, 0.85), 2.0)
                ci.draw_circle(Vector2(bx2, by2), 1.6, Color(0.95, 0.93, 0.85))
        3:
            if r1 < 0.28:
                var sx: float = pos.x + _ox(hv, 2, 26)
                var sy: float = pos.y + _ox(hv, 6, 26)
                ci.draw_rect(Rect2(sx, sy, 1, 1), Color(1, 1, 1, 0.95))
                ci.draw_rect(Rect2(sx - 1, sy, 3, 1), Color(0.85, 0.95, 1.0, 0.7))
                ci.draw_rect(Rect2(sx, sy - 1, 1, 3), Color(0.85, 0.95, 1.0, 0.7))
            if r2 < 0.2:
                var tx2: float = pos.x + _ox(hv, 4, 24)
                var ty2: float = pos.y + 8.0 + _ox(hv, 8, 18)
                ci.draw_line(Vector2(tx2, ty2), Vector2(tx2 - 1, ty2 - 3), Color(0.55, 0.75, 0.8), 1.0)
                ci.draw_line(Vector2(tx2 + 1, ty2), Vector2(tx2 + 2, ty2 - 4), Color(0.7, 0.88, 0.92), 1.0)
            if r3 < 0.08:
                var kx3: float = pos.x + _ox(hv, 7, 22)
                var ky3: float = pos.y + 8.0 + _ox(hv, 11, 16)
                ci.draw_rect(Rect2(kx3, ky3, 3, 2), Color(0.6, 0.65, 0.75))
                ci.draw_rect(Rect2(kx3, ky3, 3, 1), Color(0.95, 0.97, 1.0))
        4:
            if r1 < 0.22:
                var ex: float = pos.x + _ox(hv, 2, 20)
                var ey: float = pos.y + _ox(hv, 6, 20)
                ci.draw_polyline(PackedVector2Array([Vector2(ex, ey), Vector2(ex + 3, ey + 2), Vector2(ex + 1, ey + 4), Vector2(ex + 5, ey + 7)]), Color(1.0, 0.45, 0.1, 0.9), 1.0)
                ci.draw_polyline(PackedVector2Array([Vector2(ex, ey), Vector2(ex + 3, ey + 2), Vector2(ex + 1, ey + 4), Vector2(ex + 5, ey + 7)]), Color(1.0, 0.8, 0.3, 0.4), 3.0)
            if r2 < 0.2:
                var kx4: float = pos.x + _ox(hv, 4, 24)
                var ky4: float = pos.y + _ox(hv, 8, 24)
                ci.draw_rect(Rect2(kx4, ky4, 3, 2), Color(0.18, 0.15, 0.18))
                ci.draw_rect(Rect2(kx4, ky4, 2, 1), Color(0.32, 0.28, 0.32))
            if r3 < 0.1:
                ci.draw_rect(Rect2(pos.x + _ox(hv, 3, 28), pos.y + _ox(hv, 9, 28), 1, 1), Color(1.0, 0.6, 0.2, 0.9))
        15:
            # Crystal Cavern: kilau kristal kecil, serpihan, retakan bercahaya
            if r1 < 0.22:
                var sx5: float = pos.x + _ox(hv, 2, 26)
                var sy5: float = pos.y + _ox(hv, 6, 26)
                ci.draw_rect(Rect2(sx5, sy5, 1, 1), Color(0.85, 0.95, 1.0, 0.95))
                ci.draw_rect(Rect2(sx5 - 1, sy5, 3, 1), Color(0.45, 0.75, 1.0, 0.55))
                ci.draw_rect(Rect2(sx5, sy5 - 1, 1, 3), Color(0.45, 0.75, 1.0, 0.55))
            if r2 < 0.14:
                var kx5: float = pos.x + _ox(hv, 4, 24)
                var ky5: float = pos.y + 8.0 + _ox(hv, 8, 18)
                ci.draw_line(Vector2(kx5, ky5), Vector2(kx5 - 1, ky5 - 4), Color(0.55, 0.45, 0.95), 1.0)
                ci.draw_line(Vector2(kx5 + 1, ky5), Vector2(kx5 + 2, ky5 - 3), Color(0.4, 0.8, 1.0), 1.0)
                ci.draw_line(Vector2(kx5 + 3, ky5), Vector2(kx5 + 3, ky5 - 5), Color(0.8, 0.6, 1.0), 1.0)
            if r3 < 0.06:
                var cx5: float = pos.x + _ox(hv, 10, 18)
                var cy5: float = pos.y + _ox(hv, 12, 18)
                ci.draw_polyline(PackedVector2Array([Vector2(cx5, cy5), Vector2(cx5 + 3, cy5 + 2), Vector2(cx5 + 2, cy5 + 5), Vector2(cx5 + 6, cy5 + 7)]), Color(0.45, 0.8, 1.0, 0.55), 1.0)
