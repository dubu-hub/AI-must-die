extends Node

signal enabled_changed(enabled: bool)

const EFFECTS_TRIM_DB := -10.0

var music := AudioStreamPlayer.new()
var players: Array[AudioStreamPlayer] = []
var clips := {}
var last_play := {}
var track := ''
var suspended := false
var manual_pause := false

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(music)
    for i in 8:
        var voice := AudioStreamPlayer.new()
        add_child(voice)
        players.append(voice)
    apply_volume()
    music.finished.connect(_repeat_music)
    get_tree().node_added.connect(_watch_button)

func _repeat_music() -> void:
    if is_inside_tree():
        _sync_pause()


func _exit_tree() -> void:
    music.stop()
    music.stream = null
    for p in players:
        p.stop()
        p.stream = null
    clips.clear()


func _watch_button(node: Node) -> void:
    if node is Button:
        node.pressed.connect(effect.bind('ui'))

func play_track(id: String) -> void:
    manual_pause = false
    if id != track:
        track = id
        music.stop()
        music.stream = load('res://assets/audio/%s.wav' % id)
    apply_volume()

func apply_volume() -> void:
    AudioServer.set_bus_mute(AudioServer.get_bus_index(&'Master'), not Game.sound_enabled)
    music.volume_db = linear_to_db(maxf(Game.music_volume, 0.0001))
    for p in players:
        p.volume_db = linear_to_db(maxf(Game.effects_volume, 0.0001)) + EFFECTS_TRIM_DB
    _sync_pause()

func effect(id: String) -> void:
    var now := Time.get_ticks_msec()
    var min_interval := 85 if id == 'coin' else 45
    if not Game.sound_enabled or suspended or now-int(last_play.get(id,-1000)) < min_interval or Game.effects_volume <= 0:
        return
    last_play[id] = now
    if not clips.has(id):
        clips[id] = load('res://assets/audio/%s.wav' % id)
    for voice in players:
        if not voice.playing:
            voice.stream = clips[id]
            voice.play()
            return

func toggle_enabled() -> void:
    var previous := Game.sound_enabled
    Game.sound_enabled = not previous
    if Game.save_game() != OK:
        Game.sound_enabled = previous
    if not Game.sound_enabled:
        for voice in players:
            voice.stop()
    apply_volume()
    enabled_changed.emit(Game.sound_enabled)


func pause_music(on: bool) -> void:
    manual_pause = on
    _sync_pause()

func _sync_pause() -> void:
    if music.stream == null:
        return
    var pause_requested := suspended or manual_pause or not Game.sound_enabled
    if music.playing:
        music.stream_paused = pause_requested
    elif not pause_requested:
        music.play()

func _notification(what: int) -> void:
    if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN]:
        suspended = what == NOTIFICATION_APPLICATION_FOCUS_OUT
        if is_node_ready():
            _sync_pause()
            for voice in players:
                voice.stream_paused = suspended

