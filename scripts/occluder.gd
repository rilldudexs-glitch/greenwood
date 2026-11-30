extends Node2D
# Penutup: benda baked (gedung besar, kastil, lampu, tembok, pohon pinus, dll.) yang digambar di dunia selalu berada
# di bawah karakter. Di sini sprite benda digambar ulang DI ATAS karakter yang berdiri di belakangnya
# (kaki lebih utara dari dasar benda) dan menutupi benda itu, jadi pemain/NPC/monster tampak "hilang" di balik benda.
# Rumah tidak ikut: mereka sudah jadi node Y-sort sendiri (world.attach_house_layer).

var shd
var player
var _near: Array = []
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
    if _acc >= 0.3:
        _acc = 0.0
        var inv: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
        var vr: Rect2 = (inv * get_viewport().get_visible_rect()).grow(60.0)
        _near = []
        for it in shd.items:
            if not bool(it["occ"]):
                continue
            if Rect2(it["p"], it["s"]).intersects(vr):
                _near.append(it)
        _ents = [player]
        for g in ["npcs", "enemies"]:
            for n in get_tree().get_nodes_in_group(g):
                if is_instance_valid(n) and vr.has_point(n.global_position):
                    _ents.append(n)
                    if _ents.size() > 48:
                        break
    var hit: Array = []
    for it in _near:
        var r := Rect2(it["p"], it["s"])
        var by: float = float(it["by"])
        for e in _ents:
            if not is_instance_valid(e):
                continue
            var ep: Vector2 = e.global_position
            if ep.y < by - 3.0 and Rect2(ep.x - 15.0, ep.y - 46.0, 30.0, 52.0).intersects(r):
                hit.append(it)
                break
    var changed: bool = hit.size() != _hit.size()
    if not changed:
        for i in hit.size():
            if hit[i] != _hit[i]:
                changed = true
                break
    _hit = hit
    if changed or not hit.is_empty():
        queue_redraw()


func _draw() -> void:
    for it in _hit:
        draw_texture(it["t"], it["p"])
