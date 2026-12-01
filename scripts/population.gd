extends Node
# Database virtual 1.500.000 warga. Profil dibuat saat diminta, bukan disimpan sebagai
# 1,5 juta Node/Dictionary di RAM. Hanya NPC dekat pemain yang menjadi Node Godot.

const WORLD_TOTAL := 750000
const TOTAL_POPULATION := 1500000
const WORLD_COUNTS := {
    0: {0: 220000, 1: 120000, 2: 120000, 3: 120000, 4: 0, 8: 170000},
    1: {0: 180000, 11: 140000, 12: 140000, 13: 100000, 14: 100000, 15: 90000}
}

# Nama Western yang wajar; kombinasi nama depan + keluarga memberi variasi luas.
const FIRST_NAMES_M := ["Arthur", "William", "Edward", "Henry", "Thomas", "Charles", "Albert", "George", "James", "Oliver", "Frederick", "Robert", "Alexander", "Theodore", "Edmund", "Richard", "Hugh", "Walter", "Edwin", "Leonard", "Francis", "Philip", "Nicholas", "Samuel", "Peter", "John", "Michael", "Daniel", "Christopher", "Jonathan", "Matthew", "Stephen", "Andrew", "Martin", "Gareth", "Cedric", "Roland", "Hector", "Benedict", "Elias", "Gideon", "Julian", "Marcus", "Victor", "Adrian", "Silas", "Caleb", "Alfred", "Louis", "Baldwin"]
const FIRST_NAMES_F := ["Alice", "Elizabeth", "Eleanor", "Rose", "Clara", "Amelia", "Victoria", "Margaret", "Beatrice", "Catherine", "Anne", "Mary", "Edith", "Agnes", "Florence", "Charlotte", "Isabel", "Matilda", "Helena", "Lucy", "Jane", "Martha", "Sarah", "Emma", "Sophia", "Lydia", "Cecilia", "Adelaide", "Evelyn", "Irene", "Audrey", "Eliza", "Josephine", "Miriam", "Thea", "Iris", "Rosalind", "Aveline", "Genevieve", "Diana", "Juliet", "Esther", "Louisa", "Penelope", "Violet", "Grace", "Agatha", "Anne", "Margot", "Sylvia"]
const SURNAMES := ["Blackwood", "Whitehall", "Ashford", "Rosewood", "Hawthorne", "Wellington", "Thatcher", "Bennett", "Crawford", "Fairfax", "Whitmore", "Briar", "Kingsley", "Oakley", "Windsor", "Lancaster", "Harrington", "Redgrave", "Sinclair", "Beaumont", "Caldwell", "Chamberlain", "Everett", "Fletcher", "Grantham", "Hadley", "Holloway", "Kensington", "Lockwood", "Montgomery", "Pemberton", "Radcliffe", "Sterling", "Underwood", "Vaughn", "Westbrook", "York", "Barrow", "Carver", "Dawson", "Ellsworth", "Falkner", "Graves", "Hale", "Irving", "Kirkland", "Marlowe", "Northcott", "Prescott", "Rutherford", "Shepherd", "Turner", "Waverly", "Ainsworth", "Bramwell", "Crowley", "Dunham", "Eldridge", "Farnsworth", "Goodwin", "Hartwell", "Loxley", "Merriweather", "Norwood", "Pendleton", "Quincy", "Rookwood", "Sutton", "Tremblay", "Whitaker", "Alder", "Baxter", "Clement", "Drake", "Frost", "Graham", "Hawkins", "Langley", "Mercer", "Parker", "Reed", "Sawyer", "Talbot", "Vale", "Wolfe", "Yorkshire", "Ashcombe", "Briarwood", "Colton", "Dunmore", "Easton", "Fenwick", "Grimsby", "Huxley", "Kendall", "Lennox", "Maddox", "Oakheart", "Pritchard", "Ravenscroft", "Thornton", "Westcott", "Wycliffe", "Aldridge", "Blackwell", "Cavendish", "Davenport", "Fairchild", "Gainsborough", "Hastings", "Lansbury", "Mowbray", "Penrose", "Stirling", "Templeton", "Winthrop", "Woodward", "Arden", "Bramley", "Chester", "Dunstan", "Evers", "Fielding", "Gordon", "Holland", "Ingram", "Jenkins", "Kenton", "Latham", "Mason", "Newman", "Osborne", "Palmer", "Quill", "Ryder", "Shelby", "Tanner", "Vernon", "Walker", "Abbott", "Bishop", "Clarke", "Dalton", "Emerson", "Fowler", "Grant", "Hughes", "Irons", "Jennings", "Knight", "Lawson", "Miller", "Noble", "Pike", "Rowe", "Shaw", "Taylor", "Vickers", "Ward", "Young"]
const JOBS := ["resident", "farmer", "merchant", "craftsman", "guard", "hunter", "fisher", "miner", "healer", "cook", "tailor", "porter"]
const BIOME_JOBS := {
    0: ["resident", "merchant", "craftsman", "guard", "cook", "tailor"],
    1: ["woodcutter", "hunter", "gatherer", "healer", "farmer"],
    2: ["merchant", "traveler", "oasis_guard", "craftsman", "porter"],
    3: ["miner", "hunter", "guard", "craftsman", "healer"],
    8: ["forest_guard", "gatherer", "healer", "hunter", "craftsman"],
    11: ["explorer", "sky_guard", "merchant", "craftsman"],
    12: ["ruin_guard", "archaeologist", "porter", "merchant"],
    13: ["diver", "fisher", "reef_crafter", "merchant"],
    14: ["farmer", "root_guard", "gatherer", "healer"],
    15: ["crystal_miner", "researcher", "craftsman", "guard"]
}
const SPECIES := ["Human", "Elf", "Dwarf", "Halfling"]
const SOCIAL_STATUSES := ["Commoner", "Artisan", "Merchant", "Noble", "Guard"]
const PERSONALITIES := ["Kind", "Reserved", "Curious", "Brave", "Cheerful", "Patient", "Stubborn", "Practical", "Wary", "Generous"]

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

# Satu ID unik untuk setiap slot warga. Nama dapat berulang secara alami,
# tetapi keseluruhan profil dan ID tiap slot tetap deterministik dan berbeda.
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
    var d := _roll(c)
    var e := _roll(d)
    var gender := "female" if (a % 2) == 0 else "male"
    var first_pool: Array = FIRST_NAMES_F if gender == "female" else FIRST_NAMES_M
    var first_name := String(first_pool[b % first_pool.size()])
    var last_name := String(SURNAMES[c % SURNAMES.size()])
    var job_list: Array = BIOME_JOBS.get(biome_id, JOBS)
    var status := String(SOCIAL_STATUSES[d % SOCIAL_STATUSES.size()])
    return {
        "id": world_id * WORLD_TOTAL + offset + local_index + 1,
        "world": world_id + 1,
        "biome": biome_id,
        "index": local_index,
        "name": first_name + " " + last_name,
        "first_name": first_name,
        "last_name": last_name,
        "gender": gender,
        "age": 18 + int(e % 61),
        "species": String(SPECIES[_roll(e) % SPECIES.size()]),
        "job": String(job_list[_roll(_roll(e)) % job_list.size()]),
        "social_status": status,
        "personality": String(PERSONALITIES[_roll(_roll(_roll(e))) % PERSONALITIES.size()]),
        "appearance_seed": _roll(_roll(_roll(_roll(e)))),
        "home_seed": _roll(_roll(_roll(_roll(_roll(e))))),
        "schedule_seed": _roll(_roll(_roll(_roll(_roll(_roll(e)))))),
        "home_region": biome_id,
        "is_unique": true
    }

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
