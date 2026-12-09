extends Node
## B站 Toy「关注UP主解锁全部功能」桥接。
##
## Toy 容器会在页面注入 window.toy，这里通过 JavaScriptBridge 调用
## window.toy.getAuthorRelation() 判断玩家是否已关注作者（UP主）。
## 桌面版、编辑器、普通网页没有 window.toy，会退化为手动确认解锁，
## 方便本地测试，也不会在没有 Toy SDK 的浏览器里把人卡死。

signal follow_checked(available: bool, followed: bool, message: String)

const UP_NAME := '学家多酒'
const UP_UID := '388214644'
const SPACE_URL := 'https://space.bilibili.com/388214644'
const CHECK_TIMEOUT := 10.0

var checking: bool = false
var checked_once: bool = false
var last_available: bool = false
var last_followed: bool = false
var last_message: String = ''

var _cb = null
var _cb_ready: bool = false
var _token: int = 0
var _auto_checked: bool = false


func _ready() -> void:
    if _bridge() != null:
        _ensure_callback()


func _bridge():
    if not OS.has_feature('web'):
        return null
    if not Engine.has_singleton('JavaScriptBridge'):
        return null
    return Engine.get_singleton('JavaScriptBridge')


func _eval(code: String):
    var b = _bridge()
    if b == null:
        return null
    return b.eval(code, true)


func _ensure_callback() -> bool:
    if _cb_ready:
        return true
    var b = _bridge()
    if b == null:
        return false
    _cb = b.create_callback(_on_js_result)
    if _cb == null:
        return false
    var win = b.get_interface('window')
    if win == null:
        return false
    win.__dshToyFollow = _cb
    _cb_ready = true
    return true


## 主界面每次启动只自动查询一次，避免反复请求平台接口。
func auto_check() -> void:
    if _auto_checked:
        return
    _auto_checked = true
    check_follow()


func check_follow() -> void:
    if checking:
        return
    _token += 1
    var token := _token
    checking = true
    last_message = 'checking'
    if _bridge() == null:
        _finish(token, false, false, 'desktop')
        return
    if not _ensure_callback():
        _finish(token, false, false, 'no_js')
        return
    _run_check(token)


func _run_check(token: int) -> void:
    var code := """
    (function(){
      function sdk(){
        try { if (window.toy) return window.toy; } catch(e) {}
        try { if (window.parent && window.parent.toy) return window.parent.toy; } catch(e) {}
        try { if (window.top && window.top.toy) return window.top.toy; } catch(e) {}
        return null;
      }
      function done(obj){
        try { window.__dshToyFollow(JSON.stringify(obj)); }
        catch(e) { try { console.error('[AI必须死] follow callback failed', e); } catch(_) {} }
      }
      var tries = 0;
      function attempt(){
        try {
          var t = sdk();
          if (!t || typeof t.getAuthorRelation !== 'function') {
            if (tries++ < 10) { setTimeout(attempt, 300); return; }
            done({available:false, ok:false, error:'no_api'});
            return;
          }
          var p = t.getAuthorRelation();
          if (!p || typeof p.then !== 'function') {
            done({available:true, ok:true, relation:p});
            return;
          }
          p.then(function(res){
            done({available:true, ok:true, relation:res});
          }, function(err){
            done({available:true, ok:false, error:String((err && err.message) ? err.message : err)});
          });
        } catch(e) {
          done({available:true, ok:false, error:String((e && e.message) ? e.message : e)});
        }
      }
      attempt();
    })();
    """
    _eval(code)
    _timeout_check(token)


func _timeout_check(token: int) -> void:
    await get_tree().create_timer(CHECK_TIMEOUT).timeout
    if token == _token and checking:
        _finish(token, true, false, 'timeout')


func _on_js_result(args: Variant) -> void:
    if not checking:
        return
    var raw: Variant = null
    if typeof(args) == TYPE_ARRAY:
        if args.is_empty():
            _finish(_token, true, false, 'empty')
            return
        raw = args[0]
    else:
        raw = args
    var data: Variant = raw
    if typeof(raw) == TYPE_STRING:
        data = JSON.parse_string(raw)
    if typeof(data) != TYPE_DICTIONARY:
        _finish(_token, true, false, 'bad_payload')
        return
    var d: Dictionary = data
    var available := bool(d.get('available', true))
    var ok := bool(d.get('ok', false))
    var err := str(d.get('error', ''))
    if not available:
        _finish(_token, false, false, 'no_api')
        return
    if not ok:
        _finish(_token, true, false, 'error:' + err)
        return
    var relation: Variant = d.get('relation', {})
    if relation is Dictionary and relation.get('status', '') in ['toy_context_unavailable', 'unsupported']:
        _finish(_token, false, false, 'no_api')
        return
    var followed_now := _relation_followed(relation)
    _finish(_token, true, followed_now, 'ok' if followed_now else 'not_followed')


func _finish(token: int, available: bool, followed_now: bool, message: String) -> void:
    if token != _token or not checking:
        return
    checking = false
    checked_once = true
    last_available = available
    last_followed = followed_now
    last_message = message
    follow_checked.emit(available, followed_now, message)


## 兼容不同版本的 Toy SDK：followed / follow / attribute / data 嵌套都能识别。
func _relation_followed(rel: Variant) -> bool:
    if typeof(rel) == TYPE_BOOL:
        return bool(rel)
    if typeof(rel) == TYPE_INT or typeof(rel) == TYPE_FLOAT:
        return int(rel) != 0
    if typeof(rel) != TYPE_DICTIONARY:
        return false
    var d: Dictionary = rel
    for key in ['isFollowing', 'followed', 'is_followed', 'isFollowed', 'is_following', 'following', 'is_follow', 'follow']:
        if not d.has(key):
            continue
        var v: Variant = d[key]
        if typeof(v) == TYPE_BOOL:
            return bool(v)
        if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
            return int(v) != 0
        if typeof(v) == TYPE_STRING:
            var s := str(v).to_lower()
            return s == '1' or s == 'true' or s == 'yes'
        if typeof(v) == TYPE_DICTIONARY and _relation_followed(v):
            return true
    if d.has('attribute'):
        var attr := int(d['attribute'])
        return attr == 2 or attr == 6
    for key in ['relation', 'data', 'result', 'status']:
        if d.has(key) and _relation_followed(d[key]):
            return true
    return false


## 是否可以退化为「我已关注」手动解锁：
## - 本地/普通网页没有 Toy SDK
## - 或 Toy SDK 调用失败、超时、缺少接口
func can_manual_unlock() -> bool:
    if not checked_once or last_followed:
        return false
    if not last_available:
        return true
    return last_message.begins_with('error:') or last_message == 'timeout' or last_message == 'no_api' or last_message == 'bad_payload' or last_message == 'empty'


func open_space() -> bool:
    var b = _bridge()
    if b == null:
        OS.shell_open(SPACE_URL)
        return true
    var code := "(function(){var u='" + SPACE_URL + "';try{var w=window.open(u,'_blank');if(w)return true;}catch(e){}try{var w2=window.top.open(u,'_blank');if(w2)return true;}catch(e){}return false;})();"
    b.eval(code, true)
    return true
