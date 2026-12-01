extends Node2D
# Bayangan dinamis mengikuti matahari: lampu, pohon, tembok, rumah, kastil, dan dekorasi lain diproyeksikan
# miring ke arah yang berlawanan dengan matahari. Pagi memanjang ke barat, siang pendek, sore memanjang ke timur,
# malam tidak ada. Digambar di antara dunia (baked) dan para karakter; sprite benda digambar ulang di atasnya
# supaya bayangan tidak menutupi benda itu sendiri.

var main
var world
var player
var atmos
var items: Array = []
var grid := {}      # {t: Texture2D, p: Vector2 (kiri-atas), s: Vector2, by: float}
var _acc := 0.0
var _last_cam := Vector2(-9999, -9999)
var _last_h := -1.0
var _vis: Array = []
var _sx := 0.0
var _sy := 0.22
var _alpha := 0.0


func setup(m, pl, w, at) -> void:
    main = m
    player = pl
    world = w
    atmos = at
    for d in world.castle_props:
        var tex: Texture2D = world._dtex(String(d["t"]))
        if tex != null and tex.get_height() >= 24:
            items.append({"t": tex, "p": d["p"], "s": d["s"], "by": float(d["by"]), "nr": false, "occ": not String(d["t"]).contains("/portals/")})
    for hs in world.houses:
        var sp: String = String(hs.get("spr", ""))
        if sp == "":
            continue
        var ht: Texture2D = world._dtex(sp)
        if ht == null:
            continue
        var hcx: float = float(int(hs["x"]) * 32) + float(int(hs["w"]) * 32) * 0.5
        var hby: float = float((int(hs["y"]) + int(hs["h"])) * 32) - 2.0
        var tw: float = float(ht.get_width())
        var th: float = float(ht.get_height())
        if sp.contains("/refresh/"):      # sama dengan world.attach_house_layer
            tw = 84.0
            th = minf(156.0, float(ht.get_height()) * tw / float(ht.get_width()))
        # sprite rumah sudah jadi node Y-sort sendiri: di sini hanya bayangannya (nr = jangan digambar ulang)
        items.append({"t": ht, "p": Vector2(hcx - tw / 2.0, hby + 6.0 - th), "s": Vector2(tw, th), "by": hby, "nr": true, "occ": false})
    for cs in world.castles:
        var ct: Texture2D = world.castle_by_biome[int(cs["biome"])]
        if ct == null:
            continue
        var px: float = float(int(cs["x"]) * 32)
        var base_y: float = float((int(cs["y"]) + int(cs["h"])) * 32)
        var wpx: float = float(int(cs["w"]) * 32)
        items.append({"t": ct, "p": Vector2(floorf(px + (wpx - ct.get_width()) / 2.0), base_y - ct.get_height() + 4.0), "s": ct.get_size(), "by": base_y - 6.0, "nr": false, "occ": true})
    grid = world._grid_build(items)
    z_index = 0


func _sun() -> void:
    var h: float = atmos.hour()
    if h < 5.8 or h > 18.2:
        _alpha = 0.0
        return
    var t: float = clampf((h - 6.0) / 12.0, 0.0, 1.0)
    var elev: float = sin(PI * t)
    var k: float = lerpf(1.5, 0.18, clampf(elev * 1.4, 0.0, 1.0))
    _sx = -cos(PI * t) * k
    _sy = 0.2 + 0.1 * (1.0 - elev)
    _alpha = 0.34 * clampf(elev * 3.0, 0.0, 1.0)


func _process(delta: float) -> void:
    if atmos == null or player == null or not is_instance_valid(player) or main.dungeon != null or Perf.tier >= 1 or bool(Game.settings.get("low_mode", false)) or bool(Game.settings.get("ultra_mode", false)):
        visible = false
        return
    visible = true
    _acc += delta
    if _acc < (0.2 if Perf.tier == 0 else 0.4):
        return
    _acc = 0.0
    _sun()
    var cam: Vector2 = player.global_position
    var hnow: float = atmos.hour()
    if cam.distance_to(_last_cam) < 6.0 and absf(hnow - _last_h) < 0.02:
        return
    _last_cam = cam
    _last_h = hnow
    var inv: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
    var vr: Rect2 = inv * get_viewport().get_visible_rect()
    vr = vr.grow(40.0)
    _vis = []
    if _alpha > 0.01:
        for ii in world._grid_query(grid, vr.grow(300.0)):
            var it: Dictionary = items[ii]
            var p: Vector2 = it["p"]
            var s: Vector2 = it["s"]
            var reach: float = s.y * (absf(_sx) + 0.3)
            if Rect2(p.x - reach, p.y - 8.0, s.x + reach * 2.0, s.y + reach + 16.0).intersects(vr):
                _vis.append(it)
        if _vis.size() > 160:
            _vis.resize(160)
    queue_redraw()


func _draw() -> void:
    if _vis.is_empty():
        return
    var col := Color(0.04, 0.03, 0.10, _alpha)
    for it in _vis:
        var t: Texture2D = it["t"]
        var p: Vector2 = it["p"]
        var s: Vector2 = it["s"]
        var cx: float = p.x + s.x / 2.0
        var by: float = float(it["by"])
        var hgt: float = by - p.y
        # titik tekstur (u, v dari atas) -> (cx + u - w/2 + sx*z, by + sy*z), z = tinggi di atas dasar
        var org := Vector2(cx - s.x / 2.0 + _sx * hgt, by + _sy * hgt)
        draw_set_transform_matrix(Transform2D(Vector2(1.0, 0.0), Vector2(-_sx, -_sy), org))
        draw_texture_rect(t, Rect2(Vector2.ZERO, s), false, col)
    draw_set_transform_matrix(Transform2D.IDENTITY)
    for it in _vis:
        if not bool(it["nr"]):
            draw_texture(it["t"], it["p"])
