extends Node
# Populasi logis Greenwood: 1.500.000 warga di dua dunia utama.
# Data dibuat deterministik per ID saat diminta; TIDAK membuat 1,5 juta Node/Dictionary
# di RAM. Hanya NPC dekat pemain yang dibuat oleh sistem dunia yang sudah ada.

const WORLD_TOTAL := 750000
const TOTAL_POPULATION := 1500000
const WORLD_COUNTS := {
    0: {0: 220000, 1: 120000, 2: 120000, 3: 120000, 4: 0, 8: 170000},
    1: {0: 180000, 11: 140000, 12: 140000, 13: 100000, 14: 100000, 15: 90000}
}

# Gunakan nama yang memang sudah dipakai Greenwood di scripts/npc.gd.
# Tidak membuat nama gabungan/fantasi baru; nama boleh berulang untuk populasi besar.
const NAMES := ["Budi", "Siti", "Joko", "Ayu", "Dewi", "Agus", "Rina", "Tono", "Wati", "Eko", "Lina", "Bayu", "Mira", "Rudi", "Sari", "Dani", "Putri", "Hendra", "Nina", "Galih", "Ratna", "Fajar", "Intan", "Wahyu", "Citra", "Bagas", "Yuni", "Arif", "Lestari", "Dimas", "Mega", "Raka", "Tari", "Surya", "Laras", "Gilang", "Maya", "Ilham", "Ratih", "Yoga", "Kirana", "Bima", "Sekar", "Teguh", "Anjani", "Pandu", "Wulan", "Satria", "Dian", "Reza", "Nia", "Okta", "Tika", "Herman", "Lilis", "Cahyo", "Rani", "Jaka", "Endang", "Slamet"]
const JOBS := ["warga", "petani", "pedagang", "pengrajin", "penjaga", "pemburu", "nelayan", "penambang", "tabib", "juru_masak", "penjahit", "pengangkut"]
const BIOME_JOBS := {
    0: ["warga", "pedagang", "pengrajin", "penjaga", "juru_masak", "penjahit"],
    1: ["penebang", "pemburu", "pengumpul", "tabib", "petani"],
    2: ["pedagang", "pengembara", "penjaga_oasis", "pengrajin", "pengangkut"],
    3: ["penambang", "pemburu", "penjaga", "pengrajin", "tabib"],
    8: ["penjaga_hutan", "pengumpul", "tabib", "pemburu", "pengrajin"],
    11: ["penjelajah", "penjaga_awan", "pedagang", "pengrajin"],
    12: ["penjaga_reruntuhan", "arkeolog", "pengangkut", "pedagang"],
    13: ["penyelam", "nelayan", "pengrajin_karang", "pedagang"],
    14: ["petani", "penjaga_akar", "pengumpul", "tabib"],
    15: ["penambang_kristal", "peneliti", "pengrajin", "penjaga"]
}

var _spawn_cursor: Dictionary = {}


static func total_population() -> int:
    return TOTAL_POPULATION


static func world_population(world_id: int) -> int:
    if not WORLD_COUNTS.has(world_id):
        return 0
    var total := 0
    for count in WORLD_COUNTS[world_id].values():
        total += int(count)
    return total


static func biome_population(world_id: int, biome_id: int) -> int:
    if not WORLD_COUNTS.has(world_id):
        return 0
    return int(WORLD_COUNTS[world_id].get(biome_id, 0))


static func _biome_offset(world_id: int, biome_id: int) -> int:
    if not WORLD_COUNTS.has(world_id):
        return -1
    var counts: Dictionary = WORLD_COUNTS[world_id]
    var keys: Array = counts.keys()
    keys.sort()
    var offset := 0
    for key in keys:
        if int(key) == biome_id:
            return offset
        offset += int(counts[key])
    return -1


static func _next_seed(world_id: int, biome_id: int, local_index: int) -> int:
    var raw: int = (world_id + 1) * 73856093 + (biome_id + 1) * 19349663 + (local_index + 1) * 83492791
    return int(posmod(raw, 2147483646)) + 1


static func _roll(seed: int) -> int:
    return int((seed * 48271) % 2147483647)


# Menghasilkan satu profil warga berdasarkan indeks. Profil yang sama selalu keluar
# untuk kombinasi dunia/biome/indeks yang sama, tanpa menyimpan seluruh populasi.
static func citizen(world_id: int, biome_id: int, local_index: int) -> Dictionary:
    var count := biome_population(world_id, biome_id)
    if local_index < 0 or local_index >= count:
        return {}
    var offset := _biome_offset(world_id, biome_id)
    if offset < 0:
        return {}
    var seed := _next_seed(world_id, biome_id, local_index)
    var a := _roll(seed)
    var b := _roll(a)
    var c := _roll(b)
    var job_list: Array = BIOME_JOBS.get(biome_id, JOBS)
    var display_name := String(NAMES[a % NAMES.size()])
    var variant_seed := _roll(c)
    return {
        "id": world_id * WORLD_TOTAL + offset + local_index + 1,
        "world": world_id + 1,
        "biome": biome_id,
        "index": local_index,
        "name": display_name,
        "job": String(job_list[variant_seed % job_list.size()]),
        "appearance_seed": _roll(variant_seed),
        "home_seed": _roll(_roll(variant_seed)),
        "schedule_seed": _roll(_roll(_roll(variant_seed))),
        "is_unique": false
    }


# Profil dipakai hanya untuk NPC yang benar-benar dibuat di scene saat ini.
func next_spawn_profile(world_id: int, biome_id: int) -> Dictionary:
    var key := "%d:%d" % [world_id, biome_id]
    var index := int(_spawn_cursor.get(key, 0))
    var count := biome_population(world_id, biome_id)
    if count <= 0:
        return {}
    index = posmod(index, count)
    _spawn_cursor[key] = index + 1
    return citizen(world_id, biome_id, index)


func reset_spawn_cursors() -> void:
    _spawn_cursor.clear()
