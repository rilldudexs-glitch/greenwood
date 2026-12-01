extends Node
# Autoload "ExitConfirm": tombol kembali (back) Android tidak lagi langsung menutup game,
# melainkan menampilkan dialog konfirmasi "Apakah kamu ingin keluar?". Tekan back lagi = batal.

var _layer: CanvasLayer
var _was_paused := false


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    get_tree().set_auto_accept_quit(false)


func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        if _layer != null:
            _close()
        else:
            _open()
    elif what == NOTIFICATION_WM_CLOSE_REQUEST:
        _quit()


func _open() -> void:
    _was_paused = get_tree().paused
    get_tree().paused = true
    _layer = CanvasLayer.new()
    _layer.layer = 200
    _layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(_layer)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.6)
    dim.set_anchors_preset(Control.PRESET_FULL_RECT)
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    _layer.add_child(dim)
    var panel := PanelContainer.new()
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.custom_minimum_size = Vector2(420, 0)
    panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
    panel.grow_vertical = Control.GROW_DIRECTION_BOTH
    dim.add_child(panel)
    var m := MarginContainer.new()
    for s in ["left", "right", "top", "bottom"]:
        m.add_theme_constant_override("margin_" + s, 22)
    panel.add_child(m)
    var vb := VBoxContainer.new()
    vb.add_theme_constant_override("separation", 18)
    m.add_child(vb)
    var lb := Label.new()
    lb.text = "Apakah kamu ingin keluar?"
    lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lb.add_theme_font_size_override("font_size", 24)
    vb.add_child(lb)
    var sub := Label.new()
    sub.text = "Progres akan disimpan otomatis."
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    sub.add_theme_font_size_override("font_size", 15)
    sub.modulate = Color(1, 1, 1, 0.7)
    vb.add_child(sub)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 16)
    vb.add_child(row)
    var no := Button.new()
    no.text = "Tidak"
    no.custom_minimum_size = Vector2(0, 64)
    no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    no.add_theme_font_size_override("font_size", 22)
    no.pressed.connect(_close)
    row.add_child(no)
    var yes := Button.new()
    yes.text = "Ya, keluar"
    yes.custom_minimum_size = Vector2(0, 64)
    yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    yes.add_theme_font_size_override("font_size", 22)
    yes.pressed.connect(_quit)
    row.add_child(yes)
    no.grab_focus()


func _close() -> void:
    if _layer != null:
        _layer.queue_free()
        _layer = null
    get_tree().paused = _was_paused


func _quit() -> void:
    if Game.in_game:
        Game.save()
    get_tree().quit()
