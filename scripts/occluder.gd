extends Node2D
# Penutup: benda baked (gedung besar, kastil, lampu, tembok, pohon pinus, dll.) yang digambar di dunia selalu berada
# di bawah karakter. Di sini sprite benda digambar ulang DI ATAS karakter yang berdiri di belakangnya
# (kaki lebih utara dari dasar benda) dan menutupi benda itu, jadi pemain/NPC/monster tampak "hilang" di balik benda.
# Rumah tidak ikut: mereka sudah jadi node Y-sort sendiri (world.attach_house_layer).

var shd
var player
var _ents: Array = []
var _acc := 1.0
var _hit: Array = []


func setup(s, pl) -> void:
    shd = s
    player = pl


func _process(delta: float) -> void:
    if shd == null or player == null or not is_instance_valid(player) or Perf.tier >= 3:
        if not _hit.is_empty():
            _hit = []
            queue_redraw()
        return
    _acc += delta
    if _acc >= 0.25:
        _acc = 0.0
        _ents = [player]
        var cand: Array = []
        for g in ["npcs", "enemies"]:
            for n in get_tree().get_nodes_in_group(g):
                if is_instance_valid(n):
                    var dd: float = n.global_position.distance_squared_to(player.global_position)
                    if dd < 640000.0:
                        cand.append([dd, n])
        cand.sort_custom(func(a, b): return a[0] < b[0])
        for k in mini(cand.size(), 10):
            _ents.append(cand[k][1])
    var hit: Array = []
    var seen := {}
    for e in _ents:
        if not is_instance_valid(e):
            continue
        var ep: Vector2 = e.global_position
        var er := Rect2(ep.x - 15.0, ep.y - 46.0, 30.0, 52.0)
        for ii in shd.world._grid_query(shd.grid, er):
            if seen.has(ii):
                continue
            var it: Dictionary = shd.items[ii]
            if not bool(it["occ"]):
                continue
            if ep.y < float(it["by"]) - 3.0 and er.intersects(Rect2(it["p"], it["s"])):
                seen[ii] = true
                hit.append(it)
    var changed: bool = hit.size() != _hit.size()
    if not changed:
        for i in hit.size():
            if not is_same(hit[i], _hit[i]):
                changed = true
                break
    _hit = hit
    if changed or not hit.is_empty():
        queue_redraw()


func _draw() -> void:
    for it in _hit:
        draw_texture(it["t"], it["p"])
