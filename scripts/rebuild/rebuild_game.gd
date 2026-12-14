extends Control
## Independent entry point for the rebuilt game.

const Route := preload("res://scripts/rebuild/route.gd")
const TrackView := preload("res://scripts/rebuild/track_view.gd")
const Playtest := preload("res://scripts/rebuild/playtest.gd")
const FONT := preload("res://assets/fonts/rebuild_ui.ttf")
const HERO := preload("res://art/ui/title_night_route.webp")
const MUSIC := [
	preload("res://audio/music/kana_hosi.ogg"), preload("res://audio/music/kana_dash.ogg"),
	preload("res://audio/music/kana_hit.ogg"), preload("res://audio/music/kana_ryu.ogg"),
]
const QUICK_MUSIC := [
	preload("res://audio/music/arcade_platform.ogg"), preload("res://audio/music/arcade_viaduct.ogg"),
	preload("res://audio/music/arcade_market.ogg"), preload("res://audio/music/arcade_harbor.ogg"),
	preload("res://audio/music/arcade_slope.ogg"), preload("res://audio/music/arcade_atelier.ogg"),
	preload("res://audio/music/arcade_bamboo.ogg"), preload("res://audio/music/arcade_terrace.ogg"),
	preload("res://audio/music/arcade_fog.ogg"), preload("res://audio/music/arcade_terminus.ogg"),
]
const VOICE := {
	"あ": preload("res://audio/kana/a.mp3"), "い": preload("res://audio/kana/i.mp3"),
	"う": preload("res://audio/kana/u.mp3"), "え": preload("res://audio/kana/e.mp3"),
	"お": preload("res://audio/kana/o.mp3"), "か": preload("res://audio/kana/ka.mp3"),
	"き": preload("res://audio/kana/ki.mp3"), "く": preload("res://audio/kana/ku.mp3"),
	"け": preload("res://audio/kana/ke.mp3"), "こ": preload("res://audio/kana/ko.mp3"),
	"さ": preload("res://audio/kana/sa.mp3"), "し": preload("res://audio/kana/shi.mp3"),
	"す": preload("res://audio/kana/su.mp3"), "せ": preload("res://audio/kana/se.mp3"),
	"そ": preload("res://audio/kana/so.mp3"), "た": preload("res://audio/kana/ta.mp3"),
	"ち": preload("res://audio/kana/chi.mp3"), "つ": preload("res://audio/kana/tsu.mp3"),
	"て": preload("res://audio/kana/te.mp3"), "と": preload("res://audio/kana/to.mp3"),
	"な": preload("res://audio/kana/na.mp3"), "に": preload("res://audio/kana/ni.mp3"),
	"ぬ": preload("res://audio/kana/nu.mp3"), "ね": preload("res://audio/kana/ne.mp3"),
	"の": preload("res://audio/kana/no.mp3"), "は": preload("res://audio/kana/ha.mp3"),
	"ひ": preload("res://audio/kana/hi.mp3"), "ふ": preload("res://audio/kana/fu.mp3"),
	"へ": preload("res://audio/kana/he.mp3"), "ほ": preload("res://audio/kana/ho.mp3"),
	"ま": preload("res://audio/kana/ma.mp3"), "み": preload("res://audio/kana/mi.mp3"),
	"む": preload("res://audio/kana/mu.mp3"), "め": preload("res://audio/kana/me.mp3"),
	"も": preload("res://audio/kana/mo.mp3"), "や": preload("res://audio/kana/ya.mp3"),
	"ゆ": preload("res://audio/kana/yu.mp3"), "よ": preload("res://audio/kana/yo.mp3"),
	"ら": preload("res://audio/kana/ra.mp3"), "り": preload("res://audio/kana/ri.mp3"),
	"る": preload("res://audio/kana/ru.mp3"), "れ": preload("res://audio/kana/re.mp3"),
	"ろ": preload("res://audio/kana/ro.mp3"), "わ": preload("res://audio/kana/wa.mp3"),
	"を": preload("res://audio/kana/wo.mp3"), "ん": preload("res://audio/kana/n.mp3"),
	"ア": preload("res://audio/kana/a.mp3"), "イ": preload("res://audio/kana/i.mp3"),
	"ウ": preload("res://audio/kana/u.mp3"), "エ": preload("res://audio/kana/e.mp3"),
	"オ": preload("res://audio/kana/o.mp3"), "カ": preload("res://audio/kana/ka.mp3"),
	"キ": preload("res://audio/kana/ki.mp3"), "ク": preload("res://audio/kana/ku.mp3"),
	"ケ": preload("res://audio/kana/ke.mp3"), "コ": preload("res://audio/kana/ko.mp3"),
	"サ": preload("res://audio/kana/sa.mp3"), "シ": preload("res://audio/kana/shi.mp3"),
	"ス": preload("res://audio/kana/su.mp3"), "セ": preload("res://audio/kana/se.mp3"),
	"ソ": preload("res://audio/kana/so.mp3"), "タ": preload("res://audio/kana/ta.mp3"),
	"チ": preload("res://audio/kana/chi.mp3"), "ツ": preload("res://audio/kana/tsu.mp3"),
	"テ": preload("res://audio/kana/te.mp3"), "ト": preload("res://audio/kana/to.mp3"),
	"ナ": preload("res://audio/kana/na.mp3"), "ニ": preload("res://audio/kana/ni.mp3"),
	"ヌ": preload("res://audio/kana/nu.mp3"), "ネ": preload("res://audio/kana/ne.mp3"),
	"ノ": preload("res://audio/kana/no.mp3"), "ハ": preload("res://audio/kana/ha.mp3"),
	"ヒ": preload("res://audio/kana/hi.mp3"), "フ": preload("res://audio/kana/fu.mp3"),
	"ヘ": preload("res://audio/kana/he.mp3"), "ホ": preload("res://audio/kana/ho.mp3"),
	"マ": preload("res://audio/kana/ma.mp3"), "ミ": preload("res://audio/kana/mi.mp3"),
	"ム": preload("res://audio/kana/mu.mp3"), "メ": preload("res://audio/kana/me.mp3"),
	"モ": preload("res://audio/kana/mo.mp3"), "ヤ": preload("res://audio/kana/ya.mp3"),
	"ユ": preload("res://audio/kana/yu.mp3"), "ヨ": preload("res://audio/kana/yo.mp3"),
	"ラ": preload("res://audio/kana/ra.mp3"), "リ": preload("res://audio/kana/ri.mp3"),
	"ル": preload("res://audio/kana/ru.mp3"), "レ": preload("res://audio/kana/re.mp3"),
	"ロ": preload("res://audio/kana/ro.mp3"), "ワ": preload("res://audio/kana/wa.mp3"),
	"ヲ": preload("res://audio/kana/wo.mp3"), "ン": preload("res://audio/kana/n.mp3"),
	"きゃ": preload("res://audio/kana/kya.mp3"), "きゅ": preload("res://audio/kana/kyu.mp3"),
	"きょ": preload("res://audio/kana/kyo.mp3"), "しゃ": preload("res://audio/kana/sha.mp3"),
	"しゅ": preload("res://audio/kana/shu.mp3"), "しょ": preload("res://audio/kana/sho.mp3"),
	"ちゃ": preload("res://audio/kana/cha.mp3"), "ちゅ": preload("res://audio/kana/chu.mp3"),
	"ちょ": preload("res://audio/kana/cho.mp3"), "にゃ": preload("res://audio/kana/nya.mp3"),
	"にゅ": preload("res://audio/kana/nyu.mp3"), "にょ": preload("res://audio/kana/nyo.mp3"),
	"ひゃ": preload("res://audio/kana/hya.mp3"), "ひゅ": preload("res://audio/kana/hyu.mp3"),
	"ひょ": preload("res://audio/kana/hyo.mp3"), "みゃ": preload("res://audio/kana/mya.mp3"),
	"みゅ": preload("res://audio/kana/myu.mp3"), "みょ": preload("res://audio/kana/myo.mp3"),
	"りゃ": preload("res://audio/kana/rya.mp3"), "りゅ": preload("res://audio/kana/ryu.mp3"),
	"りょ": preload("res://audio/kana/ryo.mp3"), "ぎゃ": preload("res://audio/kana/gya.mp3"),
	"ぎゅ": preload("res://audio/kana/gyu.mp3"), "ぎょ": preload("res://audio/kana/gyo.mp3"),
	"じゃ": preload("res://audio/kana/ja.mp3"), "じゅ": preload("res://audio/kana/ju.mp3"),
	"じょ": preload("res://audio/kana/jo.mp3"), "びゃ": preload("res://audio/kana/bya.mp3"),
	"びゅ": preload("res://audio/kana/byu.mp3"), "びょ": preload("res://audio/kana/byo.mp3"),
	"ぴゃ": preload("res://audio/kana/pya.mp3"), "ぴゅ": preload("res://audio/kana/pyu.mp3"),
	"ぴょ": preload("res://audio/kana/pyo.mp3"),
	"キャ": preload("res://audio/kana/kya.mp3"), "キュ": preload("res://audio/kana/kyu.mp3"),
	"キョ": preload("res://audio/kana/kyo.mp3"), "シャ": preload("res://audio/kana/sha.mp3"),
	"シュ": preload("res://audio/kana/shu.mp3"), "ショ": preload("res://audio/kana/sho.mp3"),
	"チャ": preload("res://audio/kana/cha.mp3"), "チュ": preload("res://audio/kana/chu.mp3"),
	"チョ": preload("res://audio/kana/cho.mp3"), "ニャ": preload("res://audio/kana/nya.mp3"),
	"ニュ": preload("res://audio/kana/nyu.mp3"), "ニョ": preload("res://audio/kana/nyo.mp3"),
	"ヒャ": preload("res://audio/kana/hya.mp3"), "ヒュ": preload("res://audio/kana/hyu.mp3"),
	"ヒョ": preload("res://audio/kana/hyo.mp3"), "ミャ": preload("res://audio/kana/mya.mp3"),
	"ミュ": preload("res://audio/kana/myu.mp3"), "ミョ": preload("res://audio/kana/myo.mp3"),
	"リャ": preload("res://audio/kana/rya.mp3"), "リュ": preload("res://audio/kana/ryu.mp3"),
	"リョ": preload("res://audio/kana/ryo.mp3"), "ギャ": preload("res://audio/kana/gya.mp3"),
	"ギュ": preload("res://audio/kana/gyu.mp3"), "ギョ": preload("res://audio/kana/gyo.mp3"),
	"ジャ": preload("res://audio/kana/ja.mp3"), "ジュ": preload("res://audio/kana/ju.mp3"),
	"ジョ": preload("res://audio/kana/jo.mp3"), "ビャ": preload("res://audio/kana/bya.mp3"),
	"ビュ": preload("res://audio/kana/byu.mp3"), "ビョ": preload("res://audio/kana/byo.mp3"),
	"ピャ": preload("res://audio/kana/pya.mp3"), "ピュ": preload("res://audio/kana/pyu.mp3"),
	"ピョ": preload("res://audio/kana/pyo.mp3"),
}
const HIT := preload("res://audio/sfx_release/shatter.ogg")
const MISS := preload("res://audio/sfx_release/miss.ogg")
const FINISH := preload("res://audio/sfx_release/star.ogg")
const RUSH_SOUND := preload("res://audio/sfx_release/focus.ogg")
const SHIELD_SOUND := preload("res://audio/sfx_release/heal.ogg")
const SHIELD_BREAK := preload("res://audio/sfx_release/shatter_shield.ogg")
const PERFECT_SOUND := preload("res://audio/sfx_release/shatter_02.ogg")
const LANE_SOUND := preload("res://audio/sfx_release/shift.ogg")
const UI_TAP := preload("res://audio/sfx_release/tap.ogg")
const READY_TICK := preload("res://audio/sfx_release/tick.ogg")
const WIND := preload("res://audio/sfx_release/wind.ogg")
const COIN_SOUND := preload("res://audio/sfx_release/coin.ogg")
const STEP_SOUND := preload("res://audio/sfx_release/step.ogg")
const FEVER_SOUND := preload("res://audio/sfx_release/fever.ogg")
const RECORDS := "user://rebuild_route_stats.cfg"
const ROUTE_NAMES := [
	"夜櫻月台", "虹橋入口", "赤燈商街", "潮汐碼頭", "星見坂", "藍塔工房", "翠竹小徑", "夕陽台町", "霧島渡口", "終點站前",
	"藍霧通路", "雷鳥車站", "朱燈市場", "潮見台", "星屑坂", "雲上工房", "若竹小徑", "靜港台町", "霧港渡場", "北極星站前",
	"旋風坡道", "春嵐小徑", "茶屋通路", "猫屋坂", "氷柱台", "港町通路", "流星坂", "銀河工房", "蛇行市場", "美作台", "飛鳥台",
	"霧氷通路", "霜降坂", "夕映市場", "夜猫坂", "氷室台", "港霧通路", "流氷渡口", "銀霧工房", "蛇行通路", "美島台", "飛翔台",
]
const QUICK_RECORD := "quick_%d"
const OLD_QUICK_RECORD := "route_0_quick"
const HIT_PITCHES := [1.0, 1.12, 1.26, 1.41, 1.5]
const ROUTE_KANA := [
	"あ行", "か行", "さ行", "た行", "な行", "は行", "ま行", "や行", "ら行", "わ行",
	"ア行", "カ行", "サ行", "タ行", "ナ行", "ハ行", "マ行", "ヤ行", "ラ行", "ワ行",
	"きゃ行", "しゃ行", "ちゃ行", "にゃ行", "ひゃ行", "みゃ行", "りゃ行", "ぎゃ行", "じゃ行", "びゃ行", "ぴゃ行",
	"キャ行", "シャ行", "チャ行", "ニャ行", "ヒャ行", "ミャ行", "リャ行", "ギャ行", "ジャ行", "ビャ行", "ピャ行",
]
const BASIC_STATIONS := 10
const TIER_RANGES := [[0, 10], [10, 20], [20, 31], [31, 42]]
const AURAS := [
	{"name": "月白", "color": Color("dfeeff"), "cost": 0},
	{"name": "琥珀", "color": Color("ffb473"), "cost": 200},
	{"name": "薄荷", "color": Color("7dffc4"), "cost": 350},
	{"name": "緋紅", "color": Color("ff6b5e"), "cost": 550},
	{"name": "紫電", "color": Color("c9a7ff"), "cost": 900},
]
const ACHIEVEMENTS := [
	{"id": "first_clear", "name": "FIRST CLEAR"},
	{"id": "s_rank", "name": "S RANK"},
	{"id": "perfect_50", "name": "PERFECT 50"},
	{"id": "kata_unlock", "name": "KATAKANA"},
	{"id": "yoon_unlock", "name": "YOON"},
	{"id": "stations_20", "name": "STATION 20"},
	{"id": "fever_once", "name": "FEVER"},
	{"id": "streak_3", "name": "STREAK 3"},
]
const MISSION_POOL := [
	{"id": "perfect10", "text": "PERFECT x10", "key": "perfects", "target": 10, "reward": 80},
	{"id": "rush1", "text": "RUSH x1", "key": "rush_hits", "target": 1, "reward": 60},
	{"id": "shield1", "text": "SHIELD x1", "key": "shield_saves", "target": 1, "reward": 60},
	{"id": "srank1", "text": "S RANK x1", "key": "s_ranks", "target": 1, "reward": 100},
	{"id": "runs3", "text": "CLEAR x3", "key": "runs", "target": 3, "reward": 50},
]
const BGM_NAMES := ["PLATFORM", "VIADUCT", "MARKET", "HARBOR", "SLOPE", "ATELIER", "BAMBOO", "TERRACE", "FOG", "TERMINUS", "HOSHI", "DASH", "HIT", "RYU"]
## zh / en / ja. Keys are the exact source strings used at call sites.
const TR := {
	"暫停": ["暫停", "PAUSE", "一時停止"], "PAUSE": ["暫停", "PAUSE", "一時停止"],
	"RESUME": ["繼續", "RESUME", "再開"], "RETRY": ["重跑", "RETRY", "リトライ"],
	"SETTINGS": ["設定", "SETTINGS", "設定"], "HOME": ["首頁", "HOME", "ホーム"],
	"BACK": ["返回", "BACK", "もどる"], "CURRICULUM": ["課程", "CURRICULUM", "カリキュラム"],
	"ROMAJI": ["羅馬音", "ROMAJI", "ローマ字"], "ENDLESS": ["無盡", "ENDLESS", "エンドレス"],
	"WEAKNESS": ["弱點", "WEAKNESS", "弱点"], "AURA SHOP": ["光環", "AURA SHOP", "オーラショップ"],
	"DAILY MISSIONS": ["每日任務", "DAILY MISSIONS", "デイリーミッション"],
	"重聽   E": ["重聽 · E", "REPLAY · E", "リプレイE"], "按住提速": ["按住提速", "BOOST", "ブースト"],
	"試玩版 · 答題紀錄只存在此裝置": ["試玩版 · 答題紀錄只存在此裝置", "PLAYTEST · LOG STAYS ON THIS DEVICE", "試玩版 · ログはこの端末のみ"],
	"匯出上次試玩紀錄": ["匯出上次試玩紀錄", "EXPORT LAST LOG", "前回のログを書き出す"],
	"匯出試玩紀錄": ["匯出試玩紀錄", "EXPORT LOG", "ログを書き出す"],
	"試玩紀錄可在主畫面再次匯出": ["試玩紀錄可在主畫面再次匯出", "EXPORT FROM TITLE ANYTIME", "タイトル画面から書き出し可能"],
	"試玩紀錄暫時無法匯出": ["試玩紀錄暫時無法匯出", "EXPORT FAILED", "書き出し失敗"],
	"平假名": ["平假名", "HIRAGANA", "ひらがな"], "片假名": ["片假名", "KATAKANA", "カタカナ"],
	"拗音・平": ["拗音・平", "YON · H", "拗音・平"], "拗音・片": ["拗音・片", "YON · K", "拗音・片"],
	"月白": ["月白", "MOON", "月白"], "琥珀": ["琥珀", "AMBER", "琥珀"], "薄荷": ["薄荷", "MINT", "ミント"],
	"緋紅": ["緋紅", "CORAL", "緋紅"], "紫電": ["紫電", "VIOLET", "紫電"],
	"進站練跑": ["進站練跑", "WARM-UP", "ウォームアップ"], "高架分流": ["高架分流", "PREVIEW", "予告"],
	"末班快線": ["末班快線", "LOOK & LISTEN", "見て聞く"], "雙聲閘門": ["雙聲閘門", "DUO GATES", "デュオゲート"],
	"聽到哪個音，就跑向同一個字": ["聽到哪個音，就跑向同一個字", "RUN TO THE MATCHING KANA", "おととおなじかなへ"],
	"看遠一排，準備下一次換線": ["看遠一排，準備下一次換線", "NEXT GATE AHEAD", "つぎのゲートをみる"],
	"先看字，聽到音再選線": ["先看字，聽到音再選線", "LOOK, THEN LISTEN", "みてからきく"],
	"聽兩個音，依序穿過兩道門": ["聽兩個音，依序穿過兩道門", "TWO SOUNDS, TWO GATES", "2つのおとを順番に"],
	"快線開跑": ["快線開跑", "QUICK START", "クイックスタート"],
	"這個音再聽一次": ["這個音再聽一次", "LISTEN AGAIN", "もういちどきく"],
	"聽音換線": ["聽音換線", "LISTEN · MOVE", "きいてうごく"],
	"先看三個字": ["先看三個字", "LOOK FIRST", "まずみる"],
	"聽到音，切到同一個字": ["聽到音，切到同一個字", "MATCH THE SOUND", "おとにあわせる"],
	"記得第二聲嗎？": ["記得第二聲嗎？", "SECOND SOUND?", "2つめのおと？"],
	"最後一組，準備衝線": ["最後一組，準備衝線", "FINAL PAIR", "さいごのペア"],
	"%d 連擊": ["%d 連擊", "%d COMBO", "%d コンボ"],
	"剩餘命數 %d": ["命數 %d", "LIVES %d", "ライフ %d"],
	"完美切換": ["完美切換", "PERFECT", "パーフェクト"], "超速命中": ["超速命中", "RUSH", "ラッシュ"],
	"連擊提速": ["連擊提速", "COMBO UP", "コンボアップ"], "回擊": ["回擊", "REVIEW", "復習"],
	"快線": ["快線", "QUICK", "クイック"], "命中": ["命中", "HIT", "ヒット"],
	"撞到 %s · 正解 %s": ["撞到 %s · 正解 %s", "GOT %s · ANS %s", "%s · 正解 %s"],
	"漏接 · 正解 %s": ["漏接 · 正解 %s", "MISS · ANS %s", "ミス · 正解 %s"],
	"護盾 · 正解 %s": ["護盾 · 正解 %s", "SHIELD · ANS %s", "シールド · 正解 %s"],
	"超速中": ["超速中", "RUSHING", "ラッシュ中"], "超速 Q": ["超速 Q", "RUSH Q", "ラッシュ Q"],
	"護盾已啟用": ["護盾中", "SHIELD ON", "シールド作動"], "護盾 F": ["護盾 F", "SHIELD F", "シールド"],
	"快線中": ["快線中", "BOOSTING", "ブースト中"], "提速未開放": ["提速未開", "BOOST LOCKED", "ブースト不可"],
	"COMBO x%d": ["連擊 x%d", "COMBO x%d", "コンボ x%d"],
	"MUTE · ON": ["靜音 · 開", "MUTE · ON", "ミュート · ON"], "MUTE · OFF": ["靜音 · 關", "MUTE · OFF", "ミュート · OFF"],
	"VIBRATION · ON": ["震動 · 開", "VIBRATION · ON", "振動 · ON"], "VIBRATION · OFF": ["震動 · 關", "VIBRATION · OFF", "振動 · OFF"],
	"REDUCED MOTION · ON": ["減少動態 · 開", "REDUCED MOTION · ON", "モーション低減 · ON"],
	"REDUCED MOTION · OFF": ["減少動態 · 關", "REDUCED MOTION · OFF", "モーション低減 · OFF"],
	"MUSIC  %+d dB": ["音樂  %+d dB", "MUSIC  %+d dB", "おんがく  %+d dB"],
	"SFX  %+d dB": ["效果  %+d dB", "SFX  %+d dB", "効果音  %+d dB"],
	"BGM · AUTO": ["BGM · 自動", "BGM · AUTO", "BGM · 自動"],
	"BEST %d": ["最佳 %d", "BEST %d", "ベスト %d"], "NEW BEST %d": ["新紀錄 %d", "NEW BEST %d", "NEW BEST %d"],
	"+%d COIN · EXP +%d": ["+%d 金幣 · EXP +%d", "+%d COIN · EXP +%d", "+%d コイン · EXP +%d"],
	"ACC %d%% · COMBO %d · PERFECT %d\n%d:%02d · MISS %d · SPRINT %d": ["正確 %d%% · 連擊 %d · 完美 %d\n%d:%02d · 錯 %d · 提速 %d", "ACC %d%% · COMBO %d · PERFECT %d\n%d:%02d · MISS %d · SPRINT %d", "正答率 %d%% · コンボ %d · パーフェクト %d\n%d:%02d · ミス %d · スプリント %d"],
	"MISSION %s · +%d": ["任務 %s · +%d 金幣", "MISSION %s · +%d COIN", "ミッション %s · +%d コイン"],
	"ACH %s · +50 COIN": ["成就 %s · +50 金幣", "ACH %s · +50 COIN", "ACH %s · +50 コイン"],
	"LV UP %d · +100": ["升級 %d · +100 金幣", "LV UP %d · +100", "レベルUP %d · +100"],
	"DAILY +150 COIN · STREAK %d": ["每日 +150 金幣 · 連續 %d", "DAILY +150 COIN · STREAK %d", "デイリー +150 コイン · れんぞく %d"],
	"Lv.%d · EXP %d · COIN %d · STREAK %d · DAILY %s": ["Lv.%d · EXP %d · 金幣 %d · 連續 %d · 今日 %s", "Lv.%d · EXP %d · COIN %d · STREAK %d · DAILY %s", "Lv.%d · EXP %d · コイン %d · れんぞく %d · デイリー %s"],
	"%s  %s · +%d COIN": ["%s  %s · +%d 金幣", "%s  %s · +%d COIN", "%s  %s · +%d コイン"],
	"Lv.%d · COIN %d · BEST %d · DAILY %s": ["Lv.%d · 金幣 %d · 最佳 %d · 今日 %s", "Lv.%d · COIN %d · BEST %d · DAILY %s", "Lv.%d · コイン %d · ベスト %d · デイリー %s"],
	"Lv.%d · COIN %d · DAILY %s": ["Lv.%d · 金幣 %d · 今日 %s", "Lv.%d · COIN %d · DAILY %s", "Lv.%d · コイン %d · デイリー %s"],
	"QUICK · あ行 20": ["快線 · あ行 20", "QUICK · あ行 20", "クイック · あ行 20"],
	"TRAINING · あ行 60": ["練跑 · あ行 60", "TRAINING · あ行 60", "トレーニング · あ行 60"],
	"TRAINING · か行": ["練跑 · か行", "TRAINING · か行", "トレーニング · か行"],
	"START · あ行": ["出發 · あ行", "START · あ行", "スタート · あ行"],
	"QUICK · ": ["快線 · ", "QUICK · ", "クイック · "],
	"%s QUICK": ["%s 快線", "%s QUICK", "%s クイック"], "%s ROMAJI": ["%s 羅馬音", "%s ROMAJI", "%s ローマ字"],
	"LISTEN · MOVE · MATCH": ["聽 · 走 · 撞", "LISTEN · MOVE · MATCH", "きく · うごく · あわせる"],
	"← → MOVE · E REPLAY · SPACE BOOST": ["← → 換線 · E 重聽 · SPACE 提速", "← → MOVE · E REPLAY · SPACE BOOST", "← → 移動 · E リプレイ · SPACE ブースト"],
	"DELUXE EDITION": ["豪華典藏版", "DELUXE EDITION", "デラックス版"],
	"RESET RECORDS": ["清除全部紀錄", "RESET RECORDS", "データをリセット"],
	"TAP AGAIN TO ERASE": ["再按一次清除", "TAP AGAIN TO ERASE", "もう一度押して消去"],
	"COMBO LOST": ["連擊中斷", "COMBO LOST", "コンボ終了"],
	"%d km/h": ["%d km/h", "%d km/h", "%d km/h"],
	"● %d": ["● %d", "● %d", "● %d"],
	"COINS +%d": ["拾金 +%d", "COINS +%d", "コイン +%d"],
}
const INK := TrackView.INK
const PAPER := TrackView.PAPER
const MINT := TrackView.MINT
const AMBER := TrackView.AMBER
const CORAL := TrackView.CORAL
const FAINT := Color("aac0c4")

enum State { TITLE, RUNNING, PAUSED, RESULTS }
var state := State.TITLE
var route := Route.new()
var records := ConfigFile.new()
var records_path := RECORDS
var playtest: Playtest
var playtest_link: Button
var playtest_status: Label
var track: Control
var title_screen: Control
var title_art: TextureRect
var title_wash: TextureRect
var title_copy: VBoxContainer
var title_actions: VBoxContainer
var start_button: Button
var quick_button: Button
var next_choices: HBoxContainer
var open_next_button: Button
var open_quick_next_button: Button
var station_row: HBoxContainer
var station_chips: Array[Button] = []
var title_best_label: Label
var title_settings_button: Button
var hub_button: Button
var curriculum_overlay: Control
var curriculum_scroll: ScrollContainer
var curriculum_stats_label: Label
var mission_label: Label
var curriculum_chips: Array[Button] = []
var tier_buttons: Array[Button] = []
var shop_buttons: Array[Button] = []
var curriculum_return: Control
var curriculum_tier := 0
var romaji_button: Button
var endless_button: Button
var weak_button: Button
var mastery: Dictionary = {}
var daily: Dictionary = {}
var lives_label: Label
var hud: Control
var headline: VBoxContainer
var section_label: Label
var rail: HBoxContainer
var progress_fill: ColorRect
var progress_rest: ColorRect
var charge_pips: Array[ColorRect] = []
var charge_row: HBoxContainer
var banner_label: Label
var banner_tween: Tween
var reading_label: Label
var cue_box: VBoxContainer
var instruction: Label
var guide_label: Label
var feedback: Label
var meter: VBoxContainer
var meter_bg: Panel
var score_label: Label
var streak_label: Label
var speed_label: Label
var coin_label: Label
var combo_fill: ColorRect
var combo_rest: ColorRect
var countdown_label: Label
var cue_bg: Panel
var cue_style: StyleBoxFlat
var pause_button: Button
var controls: VBoxContainer
var skill_buttons: GridContainer
var rush_button: Button
var shield_button: Button
var replay_button: Button
var sprint_button: Button
var pause_overlay: Control
var resume_button: Button
var motion_button: Button
var result_overlay: Control
var result_title: Label
var result_rank: Label
var result_stars: Label
var result_score_big: Label
var result_reward: Label
var result_metrics: Label
var result_learning: Label
var result_record: Label
var result_bar_fill: ColorRect
var result_bar_rest: ColorRect
var reset_button: Button
var settings_overlay: Control
var music_slider: HSlider
var sfx_slider: HSlider
var music_value_label: Label
var sfx_value_label: Label
var mute_button: Button
var haptics_button: Button
var settings_motion_button: Button
var settings_sliders: Array[HSlider] = []
var settings_return: Control
var bgm_button: Button
var bgm_override := -1
var lang_button: Button
var lang := 0
var title_buttons: Array[Button] = []
var next_button: Button
var retry_button: Button
var result_home: Button
var panels: Array[PanelContainer] = []
var labels: Array[Label] = []
var buttons: Array[Button] = []
var voice: AudioStreamPlayer
var music: AudioStreamPlayer
var hit: AudioStreamPlayer
var chime: AudioStreamPlayer
var skill_sound: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_pool_index := 0
var wind: AudioStreamPlayer
var music_offset_db := 0.0
var sfx_offset_db := 0.0
var muted := false
var haptics_enabled := true
var voice_queue: Array = []
var correction := ""
var sprint_inputs: Dictionary = {}
var touch_index := -1
var sprint_finger := -1
var touch_origin := Vector2.ZERO
var touch_swiped := false
var stick_armed := true
var reduced_motion := false
var intro_left := 0.0
var hitstop_left := 0.0
var _countdown_step := 99
var _step_marks := 0
var _reset_armed := false
var _cue_left := 0.0
var _cue_right := 0.0
var _cue_top := 0.0
var _js_visibility_cb: Variant

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if OS.has_feature("playtest") or OS.get_cmdline_user_args().has("--playtest"):
		playtest = Playtest.new()
	else:
		records.load(records_path)
	reduced_motion = bool(records.get_value("settings", "reduced_motion", false))
	music_offset_db = float(records.get_value("settings", "music_db", 0.0))
	sfx_offset_db = float(records.get_value("settings", "sfx_db", 0.0))
	muted = bool(records.get_value("settings", "muted", false))
	haptics_enabled = bool(records.get_value("settings", "haptics", true))
	bgm_override = clampi(int(records.get_value("settings", "bgm_index", -1)), -1, BGM_NAMES.size() - 1)
	lang = clampi(int(records.get_value("settings", "lang", 0)), 0, 2)
	_load_mastery()
	_load_daily()
	track = TrackView.new()
	track.route = route
	track.reduced_motion = reduced_motion
	_fill(track, self)
	_build_audio()
	_apply_mute()
	_apply_aura()
	_build_hud()
	_build_title()
	_build_menus()
	_build_settings()
	_build_curriculum()
	route.section_changed.connect(_section_changed)
	route.prompt.connect(_broadcast)
	route.resolved.connect(_answer)
	route.completed.connect(_finish_run)
	route.coin_taken.connect(_on_coin_taken)
	route.coin_rush.connect(_on_coin_rush)
	route.combo_expired.connect(_on_combo_expired)
	resized.connect(_layout)
	_layout()
	_show_title()
	if OS.has_feature("web"):
		_js_visibility_cb = JavaScriptBridge.create_callback(_on_web_visibility)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _js_visibility_cb)

func _exit_tree() -> void:
	if playtest != null:
		_stop_playtest_attempt()
		playtest.write()
	if _js_visibility_cb != null:
		JavaScriptBridge.get_interface("document").removeEventListener("visibilitychange", _js_visibility_cb)

func _notification(what: int) -> void:
	if is_node_ready() and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_pause()

func _on_web_visibility(_args: Array) -> void:
	if bool(JavaScriptBridge.get_interface("document").hidden):
		_pause()

func _fill(child: Control, parent: Control) -> void:
	child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(child)
	child.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _box(parent: Control, separated := 14) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", separated)
	parent.add_child(box)
	return box

func _tr(text: String) -> String:
	var entry: Array = TR.get(text, [])
	return str(entry[lang]) if entry.size() > lang else text

func _trf(template: String, args: Array) -> String:
	return _tr(template) % args

func _label(parent: Control, text: String, units: float, color := PAPER) -> Label:
	var label := Label.new()
	label.text = _tr(text)
	if TR.has(text):
		label.set_meta("src", text)
	label.add_theme_font_override("font", FONT)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_meta("units", units)
	parent.add_child(label)
	labels.append(label)
	return label

func _style(fill: Color, color: Color, margin: float, focus := false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = color
	if focus:
		style.set_border_width_all(4)
		style.bg_color = Color(AMBER, 0.14)
		style.set_corner_radius_all(20)
	else:
		style.set_border_width_all(2)
		style.shadow_color = Color(0, 0, 0, 0.45)
		style.shadow_size = 10
		style.shadow_offset = Vector2(0, 4)
	style.corner_radius_top_left = 20
	style.corner_radius_top_right = 20
	style.corner_radius_bottom_left = 20
	style.corner_radius_bottom_right = 20
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _button(parent: Control, text: String, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = _tr(text)
	if TR.has(text):
		b.set_meta("src", text)
	b.add_theme_font_override("font", FONT)
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill := PAPER if primary else Color("17333b")
	var text_color := INK if primary else PAPER
	b.add_theme_stylebox_override("normal", _style(fill, AMBER if primary else Color("4d7777"), 16))
	b.add_theme_stylebox_override("hover", _style(fill.lightened(0.13), AMBER, 16))
	b.add_theme_stylebox_override("pressed", _style(fill.darkened(0.16), AMBER, 16))
	b.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, AMBER, 0, true))
	b.add_theme_stylebox_override("disabled", _style(Color("142b34"), Color("28464e"), 16))
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, text_color)
	parent.add_child(b)
	buttons.append(b)
	b.pressed.connect(func(): _play_sfx(UI_TAP, -19.0, 1.0))
	if action.is_valid():
		b.pressed.connect(action)
	return b

func _build_title() -> void:
	title_screen = Control.new()
	_fill(title_screen, self)
	var ground := ColorRect.new()
	ground.color = INK
	_fill(ground, title_screen)
	title_art = TextureRect.new()
	title_art.texture = HERO
	title_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fill(title_art, title_screen)
	title_wash = TextureRect.new()
	title_wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fill(title_wash, title_screen)
	title_copy = _box(title_screen, 12)
	var eyebrow := _label(title_copy, "KANA RUN", 38, MINT)
	eyebrow.add_theme_constant_override("shadow_offset_x", 3)
	eyebrow.add_theme_constant_override("shadow_offset_y", 3)
	eyebrow.add_theme_color_override("font_shadow_color", Color(INK, 0.75))
	var game_title := _label(title_copy, "末班快線", 112)
	game_title.text = "末班快線"
	game_title.remove_meta("src")
	game_title.add_theme_constant_override("shadow_offset_x", 5)
	game_title.add_theme_constant_override("shadow_offset_y", 5)
	game_title.add_theme_color_override("font_shadow_color", Color(INK, 0.85))
	var tagline := _label(title_copy, "LISTEN · MOVE · MATCH", 34)
	tagline.add_theme_constant_override("shadow_offset_x", 3)
	tagline.add_theme_constant_override("shadow_offset_y", 3)
	tagline.add_theme_color_override("font_shadow_color", Color(INK, 0.75))
	var badge := _label(title_copy, "DELUXE EDITION", 27, AMBER)
	badge.add_theme_color_override("font_shadow_color", Color(INK, 0.8))
	badge.add_theme_constant_override("shadow_offset_x", 2)
	badge.add_theme_constant_override("shadow_offset_y", 2)
	title_actions = _box(title_screen)
	if playtest == null:
		quick_button = _button(title_actions, "QUICK · あ行 20", _start_run.bind(0, true), true)
		title_buttons.append(quick_button)
	var training := "START · あ行" if playtest != null else "TRAINING · あ行 60"
	start_button = _button(title_actions, training, _start_run.bind(0), playtest != null)
	title_buttons.append(start_button)
	next_choices = HBoxContainer.new()
	next_choices.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_actions.add_child(next_choices)
	var continuation := "か行" if playtest != null else "TRAINING · か行"
	open_next_button = _button(next_choices, continuation, _start_run.bind(1))
	open_next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_buttons.append(open_next_button)
	if playtest == null:
		open_quick_next_button = _button(next_choices, "", func(): _start_run(_unlocked_quick(), true))
		open_quick_next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_buttons.append(open_quick_next_button)
	station_row = HBoxContainer.new()
	station_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	station_row.add_theme_constant_override("separation", 8)
	title_actions.add_child(station_row)
	for station in BASIC_STATIONS:
		var chip := _button(station_row, ROUTE_KANA[station].left(1), _start_run.bind(station, true))
		station_chips.append(chip)
	station_row.visible = false
	hub_button = _button(title_actions, "CURRICULUM", func(): _open_curriculum(hub_button))
	hub_button.visible = playtest == null
	title_buttons.append(hub_button)
	title_best_label = _label(title_actions, "", 27, AMBER)
	title_settings_button = _button(title_actions, "SETTINGS", func(): _open_settings(title_settings_button))
	title_settings_button.visible = playtest == null
	title_buttons.append(title_settings_button)
	_label(title_actions, "← → MOVE · E REPLAY · SPACE BOOST", 25, FAINT)
	if playtest != null:
		_label(title_actions, "試玩版 · 答題紀錄只存在此裝置", 27, FAINT)
		playtest_link = _button(title_actions, "匯出上次試玩紀錄", _export_playtest)
		playtest_status = _label(title_actions, "", 27, CORAL)

func _build_hud() -> void:
	hud = Control.new()
	_fill(hud, self)
	headline = _box(hud, 8)
	section_label = _label(headline, "", 43)
	rail = HBoxContainer.new()
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rail.add_theme_constant_override("separation", 7)
	headline.add_child(rail)
	for i in 4:
		var segment := ColorRect.new()
		segment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		segment.custom_minimum_size.y = 10
		segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rail.add_child(segment)
	var progress_box := HBoxContainer.new()
	progress_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_box.add_theme_constant_override("separation", 0)
	headline.add_child(progress_box)
	progress_fill = ColorRect.new()
	progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_fill.color = AMBER
	progress_fill.custom_minimum_size.y = 10
	progress_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_fill.size_flags_stretch_ratio = 0.001
	progress_box.add_child(progress_fill)
	progress_rest = ColorRect.new()
	progress_rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_rest.color = Color("2c454e")
	progress_rest.custom_minimum_size.y = 10
	progress_rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_rest.size_flags_stretch_ratio = 1.0
	progress_box.add_child(progress_rest)
	reading_label = _label(headline, "", 32, MINT)
	pause_button = _button(hud, "暫停", _pause)
	pause_button.focus_mode = Control.FOCUS_NONE
	cue_bg = Panel.new()
	cue_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cue_style = _style(Color(INK, 0.58), Color(MINT, 0.55), 18.0)
	cue_bg.add_theme_stylebox_override("panel", cue_style)
	hud.add_child(cue_bg)
	cue_box = _box(hud, 7)
	instruction = _label(cue_box, "", 41, PAPER)
	guide_label = _label(cue_box, "", 58, AMBER)
	feedback = _label(cue_box, "", 35, MINT)
	for label in [instruction, guide_label, feedback]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meter_bg = Panel.new()
	meter_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter_bg.add_theme_stylebox_override("panel", _style(Color(INK, 0.60), Color(MINT, 0.35), 18.0))
	hud.add_child(meter_bg)
	var cols := VBoxContainer.new()
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(cols)
	meter = cols
	score_label = _label(meter, "", 45)
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	streak_label = _label(meter, "", 27, FAINT)
	streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lives_label = _label(meter, "", 27, CORAL)
	lives_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lives_label.visible = false
	speed_label = _label(meter, "", 30, MINT)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	coin_label = _label(meter, "", 30, AMBER)
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	coin_label.visible = false
	var combo_box := HBoxContainer.new()
	combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_box.add_theme_constant_override("separation", 0)
	meter.add_child(combo_box)
	combo_fill = ColorRect.new()
	combo_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_fill.color = MINT
	combo_fill.custom_minimum_size.y = 8
	combo_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	combo_fill.size_flags_stretch_ratio = 0.001
	combo_box.add_child(combo_fill)
	combo_rest = ColorRect.new()
	combo_rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_rest.color = Color("28464e")
	combo_rest.custom_minimum_size.y = 8
	combo_rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	combo_rest.size_flags_stretch_ratio = 1.0
	combo_box.add_child(combo_rest)
	countdown_label = _label(hud, "", 150, AMBER)
	countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown_label.add_theme_constant_override("shadow_offset_x", 6)
	countdown_label.add_theme_constant_override("shadow_offset_y", 6)
	countdown_label.add_theme_color_override("font_shadow_color", Color(INK, 0.85))
	countdown_label.modulate.a = 0.0
	countdown_label.visible = false
	banner_label = _label(hud, "", 72, AMBER)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.add_theme_constant_override("shadow_offset_x", 4)
	banner_label.add_theme_constant_override("shadow_offset_y", 4)
	banner_label.add_theme_color_override("font_shadow_color", Color(INK, 0.8))
	banner_label.modulate.a = 0.0
	controls = _box(hud, 6)
	charge_row = HBoxContainer.new()
	charge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	charge_row.add_theme_constant_override("separation", 8)
	charge_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	controls.add_child(charge_row)
	for i in Route.SKILL_CAPACITY:
		var pip := ColorRect.new()
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.color = Color("28464e")
		pip.custom_minimum_size.y = 10
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		charge_row.add_child(pip)
		charge_pips.append(pip)
	skill_buttons = GridContainer.new()
	skill_buttons.columns = 4
	skill_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skill_buttons.add_theme_constant_override("h_separation", 10)
	skill_buttons.add_theme_constant_override("v_separation", 8)
	controls.add_child(skill_buttons)
	replay_button = _button(skill_buttons, "重聽   E", _replay)
	rush_button = _button(skill_buttons, "", _use_skill.bind(Route.Skill.RUSH), true)
	shield_button = _button(skill_buttons, "", _use_skill.bind(Route.Skill.SHIELD), true)
	sprint_button = _button(skill_buttons, "按住提速", Callable())
	replay_button.size_flags_stretch_ratio = 0.85
	rush_button.size_flags_stretch_ratio = 1.0
	shield_button.size_flags_stretch_ratio = 1.0
	sprint_button.size_flags_stretch_ratio = 1.1
	for button in [replay_button, sprint_button, rush_button, shield_button]:
		button.focus_mode = Control.FOCUS_NONE
	sprint_button.button_down.connect(func(): _set_sprint("touch", true))
	sprint_button.button_up.connect(func(): _set_sprint("touch", false))

func _overlay() -> Array:
	var cover := ColorRect.new()
	cover.color = Color(INK, 0.78)
	_fill(cover, self)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	_fill(center, cover)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", _style(Color("11272e"), AMBER, 30.0))
	center.add_child(sheet)
	panels.append(sheet)
	var padding := MarginContainer.new()
	padding.add_theme_constant_override("margin_top", 26)
	padding.add_theme_constant_override("margin_bottom", 26)
	sheet.add_child(padding)
	return [cover, _box(padding)]

func _build_menus() -> void:
	var bundle := _overlay()
	pause_overlay = bundle[0]
	var pause_box: VBoxContainer = bundle[1]
	_label(pause_box, "PAUSE", 60)
	resume_button = _button(pause_box, "RESUME", _resume, true)
	_button(pause_box, "RETRY", _retry_run)
	var pause_settings: Button
	pause_settings = _button(pause_box, "SETTINGS", func(): _open_settings(pause_settings))
	pause_settings.visible = playtest == null
	motion_button = _button(pause_box, "", _toggle_motion)
	_button(pause_box, "HOME", _show_title)
	if playtest != null:
		_button(pause_box, "匯出試玩紀錄", _export_playtest)
		_label(pause_box, "試玩紀錄可在主畫面再次匯出", 26, FAINT)
	bundle = _overlay()
	result_overlay = bundle[0]
	var content: VBoxContainer = bundle[1]
	content.add_theme_constant_override("separation", 6)
	result_title = _label(content, "", 46)
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_rank = _label(content, "", 104, AMBER)
	result_rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_stars = _label(content, "", 38, AMBER)
	result_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_score_big = _label(content, "0", 50)
	result_score_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_record = _label(content, "", 32, AMBER)
	result_record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_reward = _label(content, "", 32, AMBER)
	result_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_metrics = _label(content, "", 33)
	result_metrics.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var result_bar := HBoxContainer.new()
	result_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_bar.add_theme_constant_override("separation", 0)
	content.add_child(result_bar)
	result_bar_fill = ColorRect.new()
	result_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_bar_fill.color = AMBER
	result_bar_fill.custom_minimum_size.y = 12
	result_bar_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_bar_fill.size_flags_stretch_ratio = 0.001
	result_bar.add_child(result_bar_fill)
	result_bar_rest = ColorRect.new()
	result_bar_rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_bar_rest.color = Color("28464e")
	result_bar_rest.custom_minimum_size.y = 12
	result_bar_rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_bar_rest.size_flags_stretch_ratio = 1.0
	result_bar.add_child(result_bar_rest)
	result_learning = _label(content, "", 30, MINT)
	result_learning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next_button = _button(content, "", func(): _start_run(route.route_id + 1, route.quick, route.romaji_mode), true)
	retry_button = _button(content, "RETRY", _retry_run)
	result_home = _button(content, "HOME", _show_title)
	if playtest != null:
		_button(content, "匯出試玩紀錄", _export_playtest)
	_update_motion_text()

func _today_string(offset_days := 0) -> String:
	if offset_days == 0:
		return Time.get_date_string_from_system()
	var time := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) - offset_days * 86400)
	return "%04d-%02d-%02d" % [time.year, time.month, time.day]

func _today_station() -> int:
	return absi(_today_string().hash()) % (mini(_unlocked_quick(), BASIC_STATIONS - 1) + 1)

func _stat(key: String) -> int:
	return int(records.get_value("stats", key, 0))

func _add_stat(key: String, amount: int) -> void:
	records.set_value("stats", key, _stat(key) + amount)

func _coins() -> int:
	return _stat("coins")

func _add_coins(amount: int) -> void:
	_add_stat("coins", amount)
	if amount > 0:
		_add_stat("lifetime_coins", amount)

func _level_for_xp(xp: int) -> int:
	return int(sqrt(float(maxi(xp, 0)) / 100.0)) + 1

func _load_mastery() -> void:
	mastery = {}
	var parsed: Variant = JSON.parse_string(str(records.get_value("mastery", "data", "{}")))
	if parsed is Dictionary:
		mastery = parsed

func _save_mastery() -> void:
	if playtest != null:
		return
	records.set_value("mastery", "data", JSON.stringify(mastery))

func _record_mastery(answer: Dictionary) -> void:
	var kana: String = answer.get("kana", "")
	if kana.is_empty():
		return
	var entry: Dictionary = mastery.get(kana, {"a": 0, "c": 0, "p": 0, "r": -1.0})
	if not answer.get("review", false):
		entry.a = int(entry.get("a", 0)) + 1
		entry.c = int(entry.get("c", 0)) + int(bool(answer.get("ok", false)))
	if answer.get("perfect", false):
		entry.p = int(entry.get("p", 0)) + 1
	var reaction := float(answer.get("reaction_s", -1.0))
	if reaction >= 0.0 and (float(entry.get("r", -1.0)) < 0.0 or reaction < float(entry.r)):
		entry.r = reaction
	mastery[kana] = entry

func _weakest_station() -> int:
	var unlocked := _unlocked_quick()
	var best_station := unlocked
	var worst := -1
	for station in POOLS_LIMIT():
		for kana in Route.POOLS[station]:
			var entry: Dictionary = mastery.get(kana, {})
			var attempts := int(entry.get("a", 0))
			if attempts >= 3:
				var wrongs := attempts - int(entry.get("c", 0))
				if wrongs > worst:
					worst = wrongs
					best_station = station
	return best_station

func POOLS_LIMIT() -> int:
	return Route.POOLS.size()

func _load_daily() -> void:
	var parsed: Variant = JSON.parse_string(str(records.get_value("daily", "data", "{}")))
	if parsed is Dictionary and str(parsed.get("date", "")) == _today_string():
		daily = parsed
		return
	daily = {"date": _today_string(), "perfects": 0, "rush_hits": 0, "shield_saves": 0,
		"s_ranks": 0, "runs": 0, "daily_done": "", "rewarded": []}

func _save_daily() -> void:
	if playtest != null:
		return
	records.set_value("daily", "data", JSON.stringify(daily))

func _inc_daily(key: String, amount := 1) -> void:
	daily[key] = int(daily.get(key, 0)) + amount

func _missions_for_today() -> Array:
	var result: Array = []
	var seed := absi(_today_string().hash())
	var offset := seed % MISSION_POOL.size()
	for i in 3:
		result.append(MISSION_POOL[(offset + i) % MISSION_POOL.size()])
	return result

func _check_daily_missions() -> Array[String]:
	var lines: Array[String] = []
	var rewarded: Array = daily.get("rewarded", [])
	for mission in _missions_for_today():
		if rewarded.has(mission.id):
			continue
		if int(daily.get(mission.key, 0)) >= int(mission.target):
			rewarded.append(mission.id)
			_add_coins(int(mission.reward))
			lines.append(_trf("MISSION %s · +%d", [mission.text, int(mission.reward)]))
	daily.rewarded = rewarded
	return lines

func _achievement_met(id: String) -> bool:
	match id:
		"first_clear":
			return _stat("total_runs") > 0
		"s_rank":
			return _stat("s_ranks") > 0
		"perfect_50":
			return _stat("total_perfects") >= 50
		"kata_unlock":
			return _unlocked_quick() >= 10
		"yoon_unlock":
			return _unlocked_quick() >= 20
		"stations_20":
			return _unlocked_quick() >= 20
		"fever_once":
			return _stat("fevers") > 0
		"streak_3":
			return _stat("daily_streak") >= 3
	return false

func _check_achievements() -> Array[String]:
	var lines: Array[String] = []
	var parsed: Variant = JSON.parse_string(str(records.get_value("achievements", "data", "[]")))
	var unlocked: Array = parsed if parsed is Array else []
	for def in ACHIEVEMENTS:
		if not unlocked.has(def.id) and _achievement_met(def.id):
			unlocked.append(def.id)
			_add_coins(50)
			lines.append(_trf("ACH %s · +50 COIN", [def.name]))
	if playtest == null:
		records.set_value("achievements", "data", JSON.stringify(unlocked))
	return lines

func _apply_aura() -> void:
	if track == null:
		return
	var index := int(records.get_value("shop", "aura_index", 0))
	index = clampi(index, 0, AURAS.size() - 1)
	track.set("aura_color", AURAS[index].color)

func _slider(parent: Control, minimum: float, maximum: float, value: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 1.0
	slider.set_value_no_signal(value)
	slider.custom_minimum_size.y = 44
	parent.add_child(slider)
	settings_sliders.append(slider)
	return slider

func _build_settings() -> void:
	var bundle := _overlay()
	settings_overlay = bundle[0]
	var box: VBoxContainer = bundle[1]
	_label(box, "SETTINGS", 54)
	music_value_label = _label(box, "", 32, MINT)
	music_slider = _slider(box, -12.0, 6.0, music_offset_db)
	music_slider.value_changed.connect(func(v: float):
		music_offset_db = v
		_sync_settings_labels()
		_save_settings())
	sfx_value_label = _label(box, "", 32, MINT)
	sfx_slider = _slider(box, -12.0, 6.0, sfx_offset_db)
	sfx_slider.value_changed.connect(func(v: float):
		sfx_offset_db = v
		_sync_settings_labels()
		_save_settings())
	mute_button = _button(box, "", func():
		muted = not muted
		_apply_mute()
		_save_settings())
	haptics_button = _button(box, "", func():
		haptics_enabled = not haptics_enabled
		_apply_mute()
		_save_settings()
		if haptics_enabled:
			_buzz(40))
	settings_motion_button = _button(box, "", _toggle_motion)
	lang_button = _button(box, "", _cycle_language)
	bgm_button = _button(box, "", _cycle_bgm)
	reset_button = _button(box, "RESET RECORDS", _reset_records)
	_button(box, "BACK", _close_settings, true)
	settings_overlay.hide()
	_sync_settings_labels()
	_update_motion_text()
	_apply_bgm_text()
	if lang_button != null:
		lang_button.text = "LANGUAGE · " + ["繁中", "EN", "日本語"][lang]

func _open_settings(return_to: Control) -> void:
	settings_return = return_to
	settings_overlay.show()
	if music_slider != null:
		music_slider.set_value_no_signal(music_offset_db)
		sfx_slider.set_value_no_signal(sfx_offset_db)
	_sync_settings_labels()
	music_slider.grab_focus()

func _close_settings() -> void:
	_reset_armed = false
	if reset_button != null:
		reset_button.text = _tr("RESET RECORDS")
	settings_overlay.hide()
	if settings_return != null and is_instance_valid(settings_return):
		settings_return.grab_focus()

func _reset_records() -> void:
	if playtest != null:
		return
	if not _reset_armed:
		_reset_armed = true
		reset_button.text = _tr("TAP AGAIN TO ERASE")
		_play_sfx(UI_TAP, -16.0, 0.8)
		return
	_reset_armed = false
	records = ConfigFile.new()
	records.save(records_path)
	mastery = {}
	music_offset_db = 0.0
	sfx_offset_db = 0.0
	muted = false
	haptics_enabled = true
	reduced_motion = false
	bgm_override = -1
	lang = 0
	track.reduced_motion = false
	if music_slider != null:
		music_slider.set_value_no_signal(0.0)
		sfx_slider.set_value_no_signal(0.0)
	_load_daily()
	_apply_aura()
	_apply_language()
	_apply_mute()
	_apply_bgm_text()
	_show_title()

func _build_curriculum() -> void:
	var bundle := _overlay()
	curriculum_overlay = bundle[0]
	var box: VBoxContainer = bundle[1]
	_label(box, "CURRICULUM", 54)
	curriculum_stats_label = _label(box, "", 29, AMBER)
	var tier_row := HBoxContainer.new()
	tier_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tier_row.add_theme_constant_override("separation", 8)
	box.add_child(tier_row)
	for i in TIER_RANGES.size():
		var tier_button := _button(tier_row, ["平假名", "片假名", "拗音・平", "拗音・片"][i], _select_tier.bind(i))
		tier_buttons.append(tier_button)
	curriculum_scroll = ScrollContainer.new()
	box.add_child(curriculum_scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	curriculum_scroll.add_child(grid)
	for station in ROUTE_KANA.size():
		var chip := _button(grid, ROUTE_KANA[station], func(): _close_curriculum())
		chip.pressed.connect(_start_run.bind(station, true))
		curriculum_chips.append(chip)
	var special_row := HBoxContainer.new()
	special_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	special_row.add_theme_constant_override("separation", 8)
	box.add_child(special_row)
	romaji_button = _button(special_row, "ROMAJI", func(): _start_run(mini(_unlocked_quick(), 9), true, true))
	endless_button = _button(special_row, "ENDLESS", func(): _start_run(_unlocked_quick(), true, false, true))
	weak_button = _button(special_row, "WEAKNESS", func(): _start_run(_weakest_station(), true))
	mission_label = _label(box, "", 24, MINT)
	_label(box, "AURA SHOP", 32, AMBER)
	var shop_row := GridContainer.new()
	shop_row.columns = 3
	shop_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_row.add_theme_constant_override("h_separation", 8)
	shop_row.add_theme_constant_override("v_separation", 8)
	shop_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(shop_row)
	for i in AURAS.size():
		var shop_button := _button(shop_row, "", _buy_or_equip_aura.bind(i))
		shop_buttons.append(shop_button)
	_button(box, "BACK", _close_curriculum, true)
	curriculum_overlay.hide()

func _select_tier(tier: int) -> void:
	curriculum_tier = clampi(tier, 0, TIER_RANGES.size() - 1)
	var range_values: Array = TIER_RANGES[curriculum_tier]
	for station in curriculum_chips.size():
		curriculum_chips[station].visible = station >= int(range_values[0]) and station < int(range_values[1])
		curriculum_chips[station].disabled = not _quick_unlocked(station)
	for i in tier_buttons.size():
		tier_buttons[i].disabled = i == curriculum_tier

func _open_curriculum(return_to: Control) -> void:
	curriculum_return = return_to
	curriculum_overlay.show()
	_load_daily()
	_select_tier(curriculum_tier)
	var xp := _stat("xp")
	curriculum_stats_label.text = _trf("Lv.%d · EXP %d · COIN %d · STREAK %d · DAILY %s", [
		_level_for_xp(xp), xp, _coins(), _stat("daily_streak"), ROUTE_KANA[_today_station()]])
	var mission_lines: Array[String] = [_tr("DAILY MISSIONS")]
	for mission in _missions_for_today():
		var progress := int(daily.get(mission.key, 0))
		var state := "OK" if progress >= int(mission.target) else "%d/%d" % [progress, int(mission.target)]
		mission_lines.append(_trf("%s  %s · +%d COIN", [mission.text, state, int(mission.reward)]))
	mission_label.text = "\n".join(mission_lines)
	for i in shop_buttons.size():
		var owned := bool(records.get_value("shop", "owned_%d" % i, i == 0))
		var equipped := int(records.get_value("shop", "aura_index", 0)) == i
		shop_buttons[i].text = _tr(AURAS[i].name) if equipped or owned else "%s %d" % [_tr(AURAS[i].name), int(AURAS[i].cost)]
		shop_buttons[i].disabled = equipped

func _close_curriculum() -> void:
	curriculum_overlay.hide()
	if curriculum_return != null and is_instance_valid(curriculum_return):
		curriculum_return.grab_focus()

func _buy_or_equip_aura(index: int) -> void:
	var owned := bool(records.get_value("shop", "owned_%d" % index, index == 0))
	if not owned:
		var cost := int(AURAS[index].cost)
		if _coins() < cost:
			return
		_add_coins(-cost)
		records.set_value("shop", "owned_%d" % index, true)
	records.set_value("shop", "aura_index", index)
	_save_settings()
	_apply_aura()
	_open_curriculum(curriculum_return)

func _build_audio() -> void:
	voice = AudioStreamPlayer.new()
	voice.volume_db = -1.0
	add_child(voice)
	voice.finished.connect(_play_next_voice)
	music = AudioStreamPlayer.new()
	music.volume_db = -17.0
	add_child(music)
	hit = AudioStreamPlayer.new()
	add_child(hit)
	chime = AudioStreamPlayer.new()
	chime.stream = FINISH
	chime.volume_db = -15.0
	add_child(chime)
	skill_sound = AudioStreamPlayer.new()
	skill_sound.volume_db = -11.0
	add_child(skill_sound)
	for i in 4:
		var player := AudioStreamPlayer.new()
		add_child(player)
		sfx_pool.append(player)
	wind = AudioStreamPlayer.new()
	var wind_stream := WIND.duplicate() as AudioStreamOggVorbis
	wind_stream.loop = true
	wind.stream = wind_stream
	wind.volume_db = -70.0
	add_child(wind)

func _play_sfx(stream: AudioStream, volume_db: float, pitch := 1.0) -> void:
	if sfx_pool.is_empty():
		return
	var player := sfx_pool[sfx_pool_index % sfx_pool.size()]
	sfx_pool_index += 1
	player.stream = stream
	player.volume_db = volume_db + sfx_offset_db
	player.pitch_scale = pitch
	player.play()

func _apply_mute() -> void:
	if AudioServer.get_bus_count() > 0:
		AudioServer.set_bus_mute(0, muted)
	if mute_button != null:
		mute_button.text = _tr("MUTE · ON") if muted else _tr("MUTE · OFF")
	if haptics_button != null:
		haptics_button.text = _tr("VIBRATION · ON") if haptics_enabled else _tr("VIBRATION · OFF")

func _buzz(ms: int) -> void:
	if haptics_enabled:
		Input.vibrate_handheld(ms)

func _save_settings() -> void:
	if playtest != null:
		return
	records.set_value("settings", "music_db", music_offset_db)
	records.set_value("settings", "sfx_db", sfx_offset_db)
	records.set_value("settings", "muted", muted)
	records.set_value("settings", "haptics", haptics_enabled)
	records.set_value("settings", "reduced_motion", reduced_motion)
	records.set_value("settings", "bgm_index", bgm_override)
	records.set_value("settings", "lang", lang)
	records.save(records_path)

func _bgm_stream(section: int) -> AudioStream:
	if bgm_override >= 0:
		var all_tracks: Array = QUICK_MUSIC + MUSIC
		return all_tracks[bgm_override]
	if route.quick or state == State.TITLE:
		var station := _unlocked_quick() if state == State.TITLE else route.route_id
		return QUICK_MUSIC[station % QUICK_MUSIC.size()]
	return MUSIC[clampi(section, 0, MUSIC.size() - 1)]

func _apply_bgm_text() -> void:
	if bgm_button != null:
		bgm_button.text = _tr("BGM · AUTO") if bgm_override < 0 else "BGM · %02d %s" % [bgm_override + 1, BGM_NAMES[bgm_override]]

func _cycle_bgm() -> void:
	bgm_override += 1
	if bgm_override >= BGM_NAMES.size():
		bgm_override = -1
	_apply_bgm_text()
	_save_settings()
	if music == null:
		return
	var was_playing := music.playing or music.stream_paused
	var section := 0
	if not route.gates.is_empty() and not route.finished:
		section = int(route.current().get("section", 0))
	var backing := _bgm_stream(section).duplicate() as AudioStreamOggVorbis
	backing.loop = true
	music.stream = backing
	music.pitch_scale = 1.0
	if was_playing:
		music.play()
		music.stream_paused = state == State.PAUSED

func _apply_language() -> void:
	for label in labels:
		if label.has_meta("src"):
			label.text = _tr(str(label.get_meta("src")))
	for button in buttons:
		if button.has_meta("src"):
			button.text = _tr(str(button.get_meta("src")))
	if lang_button != null:
		lang_button.text = "LANGUAGE · " + ["繁中", "EN", "日本語"][lang]
	if open_quick_next_button != null:
		open_quick_next_button.text = _tr("QUICK · ") + ROUTE_KANA[_unlocked_quick()]
	_update_title_best()
	_update_motion_text()
	_apply_mute()
	_sync_settings_labels()
	_apply_bgm_text()
	if curriculum_overlay != null and curriculum_overlay.visible:
		_open_curriculum(curriculum_return)
	if state == State.RUNNING or state == State.PAUSED:
		_update_hud()

func _cycle_language() -> void:
	lang = (lang + 1) % 3
	_apply_language()
	_save_settings()

func _update_title_best() -> void:
	if playtest != null or title_best_label == null:
		return
	var total := 0
	for station in ROUTE_KANA.size():
		var best := int(records.get_value("best", QUICK_RECORD % station, -1))
		if best > 0:
			total += best
	title_best_label.text = _trf("Lv.%d · COIN %d · BEST %d · DAILY %s", [_level_for_xp(_stat("xp")), _coins(), total, ROUTE_KANA[_today_station()].left(1)]) if total > 0 else _trf("Lv.%d · COIN %d · DAILY %s", [_level_for_xp(_stat("xp")), _coins(), ROUTE_KANA[_today_station()].left(1)])

func _sync_settings_labels() -> void:
	if music_value_label != null:
		music_value_label.text = _trf("MUSIC  %+d dB", [int(round(music_offset_db))])
	if sfx_value_label != null:
		sfx_value_label.text = _trf("SFX  %+d dB", [int(round(sfx_offset_db))])
	_apply_mute()

func _rect(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.set_anchor(SIDE_LEFT, 0)
	control.set_anchor(SIDE_TOP, 0)
	control.set_anchor(SIDE_RIGHT, 0)
	control.set_anchor(SIDE_BOTTOM, 0)
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom

func _layout() -> void:
	var s := minf(size.x, size.y) / 1080.0
	var wide := size.x >= size.y * 1.23
	var insets := DisplayServer.get_display_safe_area()
	var win := Vector2(get_window().size)
	var pixel_scale := win.y / maxf(size.y, 1.0)
	# Native fullscreen safe areas use physical pixels. Web returns the canvas bounds.
	var safe_left := 0.0
	var safe_right := 0.0
	var safe_top := 0.0
	var safe_bottom := 0.0
	if OS.has_feature("mobile") and pixel_scale > 0.0 and insets.size.x > 0:
		safe_left = maxf(0.0, insets.position.x / pixel_scale)
		safe_right = maxf(0.0, (win.x - insets.end.x) / pixel_scale)
		safe_top = maxf(0.0, insets.position.y / pixel_scale)
		safe_bottom = maxf(0.0, (win.y - insets.end.y) / pixel_scale)
	var pad := s * 66.0
	var left := safe_left + pad
	var right := size.x - safe_right - pad
	var top := safe_top + pad * 0.76
	var bottom := size.y - safe_bottom - pad * 0.76
	var touch_h := maxf(s * 100.0, ceilf(44.0 / maxf(pixel_scale, 0.001)))
	for label in labels:
		label.add_theme_font_size_override("font_size", maxi(13, roundi(float(label.get_meta("units")) * s)))
	for button in buttons:
		button.custom_minimum_size.y = touch_h
		button.add_theme_font_size_override("font_size", maxi(13, roundi(36.0 * s)))
	for dock_button in [replay_button, rush_button, shield_button, sprint_button]:
		if dock_button != null:
			dock_button.add_theme_font_size_override("font_size", maxi(11, roundi(30.0 * s)))
	for chip in station_chips:
		chip.custom_minimum_size.y = touch_h * 0.62
		chip.add_theme_font_size_override("font_size", maxi(12, roundi(27.0 * s)))
	for slider in settings_sliders:
		slider.custom_minimum_size.y = touch_h * 0.72
	for panel in panels:
		panel.custom_minimum_size.x = minf(right - left, s * (820.0 if wide else 980.0))
	if curriculum_scroll != null:
		var tier_count := int(TIER_RANGES[curriculum_tier][1]) - int(TIER_RANGES[curriculum_tier][0])
		var tier_rows := ceili(float(tier_count) / 5.0)
		curriculum_scroll.custom_minimum_size.y = minf(touch_h * float(tier_rows) + s * 46.0, size.y * 0.32)
	for shop_button in shop_buttons:
		shop_button.custom_minimum_size.y = touch_h * 0.72
		shop_button.add_theme_font_size_override("font_size", maxi(12, roundi(25.0 * s)))
	for tier_button in tier_buttons:
		tier_button.custom_minimum_size.x = 0.0
		tier_button.add_theme_font_size_override("font_size", maxi(11, roundi(24.0 * s)))
	if curriculum_stats_label != null:
		curriculum_stats_label.add_theme_font_size_override("font_size", maxi(12, roundi(24.0 * s)))

	_rect(title_art, size.x * (0.39 if wide else 0.0), 0.0, size.x, size.y)
	var texture := GradientTexture2D.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.40, 0.64, 1.0] if wide else [0.0, 0.38, 0.57, 1.0])
	gradient.colors = PackedColorArray([INK, INK, Color(INK, 0.0), Color(INK, 0.0)] if wide else
		[Color(INK, 0.55), Color(INK, 0.0), Color(INK, 0.0), INK])
	texture.fill_to = Vector2.RIGHT if wide else Vector2.DOWN
	texture.gradient = gradient
	title_wash.texture = texture
	var poster_right := minf(right, left + s * 710.0) if wide else right
	_rect(title_copy, left, top + s * 28.0, poster_right, top + s * 300.0)
	for title_button in title_buttons:
		if is_instance_valid(title_button):
			title_button.custom_minimum_size.y = touch_h * 0.62
			title_button.add_theme_font_size_override("font_size", maxi(13, roundi(31.0 * s)))
	var title_height := touch_h * 3.1 + s * 76.0 + 84.0 if playtest == null else touch_h * 1.9 + s * 96.0
	var actions_top := maxf(bottom - title_height, top + s * 334.0)
	_rect(title_actions, left, actions_top, poster_right, bottom)
	_rect(headline, left, top, minf(left + s * 464.0, right - s * 212.0), top)
	_rect(pause_button, right - s * 176.0, top, right, top + touch_h)
	var cue_w := minf(right - left, s * 770.0)
	var cue_y := maxf(top + s * 190.0, size.y * 0.188)
	_rect(cue_box, size.x * 0.5 - cue_w * 0.5, cue_y, size.x * 0.5 + cue_w * 0.5, cue_y)
	if cue_bg != null:
		_cue_left = size.x * 0.5 - cue_w * 0.5 - s * 22.0
		_cue_right = size.x * 0.5 + cue_w * 0.5 + s * 22.0
		_cue_top = cue_y - s * 14.0
		_rect(cue_bg, _cue_left, _cue_top, _cue_right, _cue_top + s * 152.0)
	var pip_height := maxf(s * 36.0, 20.0)
	if charge_row != null:
		charge_row.custom_minimum_size.y = pip_height
	for pip in charge_pips:
		pip.custom_minimum_size.y = maxf(s * 20.0, 7.0)
	var dock_rows := 2 if wide and route.quick else 1
	if skill_buttons != null:
		skill_buttons.columns = 2 if (wide or not route.quick) else 4
	var controls_height := touch_h * float(dock_rows) + (pip_height + 12.0 if route.quick else 0.0)
	if wide:
		_rect(meter, left, bottom - s * 225.0, left + s * 309.0, bottom)
		if meter_bg != null:
			_rect(meter_bg, left - s * 18.0, bottom - s * 225.0 - s * 16.0, left + s * 309.0 + s * 18.0, bottom + s * 4.0)
		_rect(controls, right - s * 330.0, bottom - controls_height, right, bottom)
	else:
		_rect(meter, right - s * 330.0, top + touch_h + s * 24.0, right, top + touch_h + s * 205.0)
		if meter_bg != null:
			_rect(meter_bg, right - s * 330.0 - s * 18.0, top + touch_h + s * 8.0, right + s * 18.0, top + touch_h + s * 205.0 + s * 16.0)
		_rect(controls, left, bottom - controls_height, right, bottom)
	_rect(banner_label, size.x * 0.08, size.y * (0.345 if wide else 0.30), size.x * 0.92, size.y * (0.345 if wide else 0.30) + s * 150.0)
	if countdown_label != null:
		_rect(countdown_label, size.x * 0.20, size.y * 0.40, size.x * 0.80, size.y * 0.40 + s * 190.0)
	track.queue_redraw()

func _station_cleared(station: int) -> bool:
	var key := QUICK_RECORD % station
	if not records.has_section_key("best", key):
		return false
	if not records.has_section_key("clear", key):
		return true
	return int(records.get_value("clear", key, 0)) >= 90

func _quick_unlocked(station: int) -> bool:
	if station <= 0:
		return true
	if _station_cleared(station - 1):
		return true
	return station == 1 and (records.has_section_key("best", "route_0")
		or records.has_section_key("best", OLD_QUICK_RECORD))

func _show_title() -> void:
	if playtest != null:
		if state == State.RESULTS:
			playtest.pick("home")
		_stop_playtest_attempt()
		playtest.write()
		playtest_link.visible = FileAccess.file_exists(playtest.path)
	_stop_audio()
	_release_input()
	state = State.TITLE
	track.running = false
	track.arrived = false
	track.queue_redraw()
	hud.hide()
	intro_left = 0.0
	if countdown_label != null:
		countdown_label.visible = false
	pause_overlay.hide()
	result_overlay.hide()
	if settings_overlay != null:
		settings_overlay.hide()
	if curriculum_overlay != null:
		curriculum_overlay.hide()
	title_screen.show()
	var unlocked := _unlocked_quick()
	next_choices.visible = records.has_section_key("best", "route_0") or unlocked > 0
	if quick_button != null:
		open_quick_next_button.text = _tr("QUICK · ") + ROUTE_KANA[unlocked]
		quick_button.grab_focus()
	else:
		start_button.grab_focus()
	if playtest == null:
		for station in station_chips.size():
			station_chips[station].disabled = not _quick_unlocked(station)
		_update_title_best()
		var title_music := _bgm_stream(0).duplicate() as AudioStreamOggVorbis
		title_music.loop = true
		music.stream = title_music
		music.pitch_scale = 1.0
		music.volume_db = -24.0 + music_offset_db
		music.play()

func _unlocked_quick() -> int:
	var unlocked := 1 if (records.has_section_key("best", "route_0")
		or records.has_section_key("best", OLD_QUICK_RECORD)) else 0
	for i in range(ROUTE_KANA.size() - 1):
		if _station_cleared(i):
			unlocked = i + 1
	return unlocked

func _start_run(route_id: int, quick := false, romaji := false, endless := false) -> void:
	if playtest != null:
		if state == State.RESULTS:
			playtest.pick("retry" if route_id == route.route_id else "advance")
		_stop_playtest_attempt()
		playtest.begin(route_id)
		playtest.write()
	_stop_audio()
	_release_input()
	state = State.RUNNING
	track.running = true
	track.reset_visuals()
	title_screen.hide()
	pause_overlay.hide()
	result_overlay.hide()
	if settings_overlay != null:
		settings_overlay.hide()
	if curriculum_overlay != null:
		curriculum_overlay.hide()
	hud.show()
	if cue_box != null:
		cue_box.visible = true
	if cue_bg != null:
		cue_bg.visible = true
	if endless and playtest == null:
		route.start_endless(route_id, romaji)
	else:
		route.start(route_id, quick and playtest == null, romaji and playtest == null)
	rush_button.visible = route.quick
	shield_button.visible = route.quick
	charge_row.visible = route.quick
	_layout()
	_update_hud()
	wind.play()
	_play_sfx(READY_TICK, -16.0, 1.5)
	var mode_text := " ENDLESS" if route.endless else (" ROMAJI" if route.romaji_mode else (" QUICK" if route.quick else " TRAINING"))
	_show_banner(ROUTE_NAMES[route.route_id] + mode_text, AMBER)
	intro_left = 0.75
	_countdown_step = 3
	hitstop_left = 0.0
	_step_marks = 0
	if countdown_label != null:
		countdown_label.text = "3"
		countdown_label.visible = true
		countdown_label.modulate.a = 1.0

func _retry_run() -> void:
	_start_run(route.route_id, route.quick, route.romaji_mode, route.endless)

func _pause() -> void:
	if state != State.RUNNING:
		return
	state = State.PAUSED
	_release_input()
	pause_overlay.show()
	if cue_box != null:
		cue_box.visible = false
	if cue_bg != null:
		cue_bg.visible = false
	voice.stream_paused = true
	music.stream_paused = true
	wind.stream_paused = true
	hit.stop()
	chime.stop()
	skill_sound.stop()
	if playtest != null:
		playtest.write()
	resume_button.grab_focus()

func _resume() -> void:
	if state != State.PAUSED:
		return
	state = State.RUNNING
	pause_overlay.hide()
	if cue_box != null:
		cue_box.visible = true
	if cue_bg != null:
		cue_bg.visible = true
	resume_button.release_focus()
	music.stream_paused = false
	voice.stream_paused = false
	wind.stream_paused = false

func _toggle_motion() -> void:
	reduced_motion = not reduced_motion
	track.reduced_motion = reduced_motion
	track.queue_redraw()
	records.set_value("settings", "reduced_motion", reduced_motion)
	_save_settings()
	_update_motion_text()

func _update_motion_text() -> void:
	var text := _tr("REDUCED MOTION · ON") if reduced_motion else _tr("REDUCED MOTION · OFF")
	if motion_button != null:
		motion_button.text = text
	if settings_motion_button != null:
		settings_motion_button.text = text

func _process(delta: float) -> void:
	if state == State.RESULTS and track.arrival_age < 1.1:
		route.advance_arrival(delta)
		track.animate_arrival(delta)
	if state != State.RUNNING:
		return
	if intro_left > 0.0:
		intro_left -= delta
		var step := clampi(ceili(intro_left / 0.25), 1, 3)
		if step != _countdown_step:
			_countdown_step = step
			countdown_label.text = str(step)
			_play_sfx(READY_TICK, -14.0, 0.95 + 0.28 * float(3 - step))
			if not reduced_motion:
				countdown_label.pivot_offset = countdown_label.size * 0.5
				countdown_label.scale = Vector2(1.35, 1.35)
				var pop := create_tween()
				pop.tween_property(countdown_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		track.animate(delta)
		if intro_left > 0.0:
			return
		countdown_label.visible = false
		_play_sfx(READY_TICK, -10.0, 1.9)
		_show_banner("GO!", MINT)
	var sim_delta := delta
	if hitstop_left > 0.0:
		hitstop_left -= delta
		sim_delta = delta * 0.16
	route.step(sim_delta, not sprint_inputs.is_empty())
	if state == State.RUNNING:
		track.animate(delta)
		_update_hud()
		var marks := int(route.distance_m / 2.7)
		if marks > _step_marks:
			_step_marks = marks
			var step_pitch := (0.94 if marks % 2 == 0 else 1.06) * (1.12 if route.sprinting else 1.0)
			_play_sfx(STEP_SOUND, -28.0, step_pitch)
		var music_target := -21.0 if voice.playing else -10.0
		if not route.quick:
			music_target = -31.0 if voice.playing else -17.0
		music.volume_db = move_toward(music.volume_db, music_target + music_offset_db, 75.0 * delta)
		var wind_target := -70.0
		if route.rush_active:
			wind_target = -23.0
		elif route.sprinting:
			wind_target = -28.0
		wind.volume_db = move_toward(wind.volume_db, wind_target + sfx_offset_db * 0.5, 55.0 * delta)

func _section_changed(section: int) -> void:
	if playtest != null:
		playtest.section(section, route.elapsed)
	for i in 4:
		rail.get_child(i).color = TrackView.PHASE_COLORS[section] if i <= section else Color("3a535c")
	if (route.quick or bgm_override >= 0) and section != 0:
		return
	var backing := _bgm_stream(section).duplicate() as AudioStreamOggVorbis
	backing.loop = true
	music.stream = backing
	music.pitch_scale = 1.0
	music.volume_db = -28.0 + music_offset_db
	music.play()
	if section > 0:
		_show_banner(_tr(str(Route.SECTIONS[section].name)), TrackView.PHASE_COLORS[section])

func _show_banner(text: String, color: Color) -> void:
	if banner_label == null:
		return
	banner_label.text = text
	banner_label.add_theme_color_override("font_color", color)
	if banner_tween != null:
		banner_tween.kill()
	banner_label.pivot_offset = banner_label.size * 0.5
	banner_label.scale = Vector2.ONE if reduced_motion else Vector2(1.28, 1.28)
	banner_label.modulate.a = 1.0
	banner_tween = create_tween()
	if not reduced_motion:
		banner_tween.tween_property(banner_label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banner_tween.tween_interval(0.35)
	banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.3)

func _broadcast(sounds: Array) -> void:
	voice_queue = sounds.duplicate()
	if not correction.is_empty():
		voice_queue.push_front(correction)
		correction = ""
	_play_next_voice()

func _play_next_voice() -> void:
	if state != State.RUNNING or voice_queue.is_empty():
		return
	voice.stream = VOICE[voice_queue.pop_front()]
	music.volume_db = minf(music.volume_db, -21.0 if route.quick else -27.0)
	voice.play()

func _stop_audio() -> void:
	correction = ""
	voice_queue.clear()
	voice.stop()
	voice.stream_paused = false
	music.stop()
	music.stream_paused = false
	hit.stop()
	chime.stop()
	skill_sound.stop()
	wind.stop()
	for player in sfx_pool:
		player.stop()
	if banner_tween != null:
		banner_tween.kill()
		banner_tween = null
	if banner_label != null:
		banner_label.modulate.a = 0.0

func _use_skill(skill: Route.Skill) -> void:
	if state != State.RUNNING or not route.activate_skill(skill):
		return
	skill_sound.stream = RUSH_SOUND if skill == Route.Skill.RUSH else SHIELD_SOUND
	skill_sound.play()
	_update_hud()

func _replay() -> void:
	if state == State.RUNNING:
		if playtest != null:
			playtest.replay(route.index)
		route.replay()

func _answer(answer: Dictionary) -> void:
	if playtest != null:
		var gate := route.current()
		playtest.answer(answer, gate.mode, gate.guide, route.elapsed)
		playtest.write()
	_record_mastery(answer)
	if answer.get("perfect", false):
		_inc_daily("perfects")
	if answer.get("rush", false) and answer.get("ok", false):
		_inc_daily("rush_hits")
	if answer.get("guarded", false):
		_inc_daily("shield_saves")
	if answer.get("fever_start", false):
		_show_banner("FEVER!", CORAL)
		_add_stat("fevers", 1)
		hitstop_left = maxf(hitstop_left, 0.12)
		_play_sfx(FEVER_SOUND, -9.0, 1.0)
	track.impact = answer
	track.impact_age = 0.0
	var perfect: bool = answer.get("perfect", false)
	var volume := -13.0 if answer.ok else -11.0
	var pitch := 1.0 + mini(route.combo, 10) * 0.035 if answer.ok else 1.0
	var stream: AudioStream = SHIELD_BREAK if answer.guarded else (HIT if answer.ok else MISS)
	if perfect:
		stream = PERFECT_SOUND
		pitch = 1.12
	if route.quick and answer.ok:
		volume = -10.5
		pitch = HIT_PITCHES[(route.combo - 1) % HIT_PITCHES.size()] if not perfect else 1.3
		if answer.surge:
			chime.pitch_scale = 1.0 + route.combo_tier * 0.1
			chime.play()
			_show_banner(_trf("COMBO x%d", [route.combo_tier + 1]), AMBER)
	_play_sfx(stream, volume, pitch)
	if perfect:
		hitstop_left = maxf(hitstop_left, 0.07)
	elif answer.get("close", false) and answer.ok:
		hitstop_left = maxf(hitstop_left, 0.05)
		_play_sfx(READY_TICK, -14.0, 1.7)
	if answer.get("skill_ready", false):
		_play_sfx(READY_TICK, -12.0, 1.45)
		_buzz(40)
	elif perfect:
		_buzz(25)
	elif not answer.ok and not answer.guarded:
		_buzz(70)
	if not answer.ok and not route.quick:
		correction = answer.kana
		_play_pending_correction.call_deferred()

func _on_coin_taken(total: int) -> void:
	if state != State.RUNNING:
		return
	_play_sfx(COIN_SOUND, -16.0, 1.0 + 0.045 * float(total % 10))
	if total % 5 == 0:
		_buzz(14)

func _on_coin_rush(_total: int) -> void:
	if state != State.RUNNING:
		return
	_show_banner("COIN RUSH +%d" % Route.COIN_RUSH_BONUS, AMBER)
	_play_sfx(COIN_SOUND, -10.0, 1.55)
	_buzz(20)

func _on_combo_expired() -> void:
	if state != State.RUNNING:
		return
	_show_banner(_tr("COMBO LOST"), CORAL)
	_play_sfx(READY_TICK, -18.0, 0.55)

func _play_pending_correction() -> void:
	if correction.is_empty() or state != State.RUNNING:
		return
	_broadcast([])

func _update_hud() -> void:
	var gate: Dictionary = route.current()
	var def: Dictionary = Route.SECTIONS[gate.section]
	section_label.text = _tr("快線開跑") if route.quick and gate.section == 0 else _tr(str(def.name))
	var mode_suffix := " ENDLESS" if route.endless else (" ROMAJI" if route.romaji_mode else (" QUICK" if route.quick else ""))
	var row: String = ROUTE_KANA[route.route_id] + mode_suffix
	reading_label.text = "%s   %02d / %02d" % [row, route.index + 1, route.gates.size()]
	score_label.text = str(route.score)
	streak_label.text = _trf("%d 連擊", [route.combo]) if route.combo > 1 else ROUTE_NAMES[route.route_id]
	guide_label.visible = gate.guide or gate.mode in [Route.DUO_FIRST, Route.DUO_SECOND]
	if gate.guide:
		guide_label.text = "%s   %s" % [gate.kana, Route.ROMAJI[gate.kana]]
	elif gate.mode in [Route.DUO_FIRST, Route.DUO_SECOND]:
		guide_label.text = "1 / 2" if gate.mode == Route.DUO_FIRST else "2 / 2"
	if route.quick and route.combo_tier > 0:
		streak_label.text += "  x%d" % (route.combo_tier + 1)
	if route.fever_active:
		streak_label.text += "  FEVER"
	streak_label.add_theme_color_override("font_color", CORAL if route.fever_active else (AMBER if route.combo_tier > 0 else FAINT))
	speed_label.text = _trf("%d km/h", [roundi(route.speed_mps * 3.6)])
	coin_label.visible = route.coins_collected > 0
	if coin_label.visible:
		coin_label.text = _trf("● %d", [route.coins_collected])
	if combo_fill != null:
		var combo_fraction := clampf(route.combo_timer / maxf(route.combo_window(), 0.01), 0.0, 1.0) if route.combo > 0 else 0.0
		combo_fill.size_flags_stretch_ratio = maxf(combo_fraction * 100.0, 0.001)
		combo_rest.size_flags_stretch_ratio = maxf((1.0 - combo_fraction) * 100.0, 0.001)
		combo_fill.color = CORAL if route.fever_active else (AMBER if route.combo_tier > 0 else MINT)
	if cue_style != null:
		cue_style.border_color = Color(TrackView.PHASE_COLORS[gate.section], 0.55)
	if cue_bg != null and size.x > 0.0:
		var unit := minf(size.x, size.y) / 1080.0
		var pill_h := 26.0 * unit
		var pill_lines := 0
		if not instruction.text.is_empty():
			pill_h += 54.0 * unit
			pill_lines += 1
		if guide_label.visible:
			pill_h += 74.0 * unit
			pill_lines += 1
		if feedback.visible:
			pill_h += 46.0 * unit
			pill_lines += 1
		pill_h += 7.0 * float(maxi(pill_lines - 1, 0))
		_rect(cue_bg, _cue_left, _cue_top, _cue_right, _cue_top + pill_h)
	lives_label.visible = route.endless
	if route.endless:
		lives_label.text = _trf("剩餘命數 %d", [route.lives])
	if gate.review:
		instruction.text = _tr("這個音再聽一次")
	elif route.quick and gate.section == 0:
		instruction.text = _tr("聽音換線")
	elif gate.mode == Route.LOOK:
		instruction.text = _tr("先看三個字") if route.progress < 0.27 else _tr("聽到音，切到同一個字")
	elif gate.mode == Route.DUO_SECOND:
		instruction.text = _tr("記得第二聲嗎？")
	elif gate.mode == Route.DUO_FIRST and route.gates.size() - route.index == 2:
		instruction.text = _tr("最後一組，準備衝線")
	else:
		instruction.text = _tr(str(def.cue))
	var latest: Dictionary = track.impact
	feedback.visible = track.impact_age < (1.0 if latest.get("ok", true) else 2.15) and not latest.is_empty()
	if feedback.visible:
		var ok: bool = latest.ok
		var praise := _tr("完美切換") if latest.get("perfect", false) else "CLOSE!" if latest.get("close", false) else _tr("超速命中") if latest.rush else _tr("連擊提速") if latest.surge else (_tr("回擊") if latest.review else (_tr("快線") if latest.sprint else _tr("命中")))
		feedback.text = "%s   +%d" % [praise, latest.points] if ok else (
			_trf("撞到 %s · 正解 %s", [latest.selected, latest.kana]) if not latest.selected.is_empty() else _trf("漏接 · 正解 %s", [latest.kana]))
		if latest.guarded:
			feedback.text = _trf("護盾 · 正解 %s", [latest.kana])
		feedback.add_theme_color_override("font_color", AMBER if latest.surge or latest.rush or latest.get("perfect", false) or latest.get("close", false) else (MINT if ok or latest.guarded else CORAL))
	if not route.gates.is_empty() and progress_fill != null:
		var fraction := clampf((float(route.index) + route.progress) / float(route.gates.size()), 0.0, 1.0)
		progress_fill.size_flags_stretch_ratio = maxf(fraction * 100.0, 0.001)
		progress_rest.size_flags_stretch_ratio = maxf((1.0 - fraction) * 100.0, 0.001)
		progress_fill.color = AMBER if route.rush_active else TrackView.PHASE_COLORS[gate.section]
	if route.quick:
		rush_button.disabled = not route.can_use_skill(Route.Skill.RUSH)
		shield_button.disabled = not route.can_use_skill(Route.Skill.SHIELD)
		rush_button.text = _tr("超速中") if route.rush_active else _tr("超速 Q")
		shield_button.text = _tr("護盾已啟用") if route.shield_armed else _tr("護盾 F")
		rush_button.add_theme_color_override("font_disabled_color", AMBER if route.rush_active else FAINT)
		shield_button.add_theme_color_override("font_disabled_color", MINT if route.shield_armed else FAINT)
		var pulse := 0.84 + 0.16 * sin(float(Time.get_ticks_msec()) / 130.0)
		rush_button.modulate.a = pulse if not rush_button.disabled else 1.0
		shield_button.modulate.a = pulse if not shield_button.disabled else 1.0
		for i in charge_pips.size():
			charge_pips[i].color = AMBER if i < route.skill_charge else Color("28464e")
	sprint_button.disabled = not route.can_sprint()
	sprint_button.text = _tr("快線中") if route.sprinting else (_tr("提速未開放") if sprint_button.disabled else _tr("按住提速"))
	pause_button.text = _tr("暫停")

func _finish_run() -> void:
	if playtest != null:
		playtest.end(true, route.elapsed)
		playtest.write()
	_stop_audio()
	_release_input()
	state = State.RESULTS
	hit.stream = FINISH
	hit.pitch_scale = 1.0
	hit.volume_db = -12.0 + sfx_offset_db
	hit.play()
	_buzz(60)
	track.arrived = true
	track.queue_redraw()
	hud.hide()
	result_overlay.show()
	result_overlay.modulate.a = 1.0
	if not reduced_motion:
		result_overlay.modulate.a = 0.0
		var reveal := create_tween().tween_property(result_overlay, "modulate:a", 1.0, 0.27 if route.quick else 0.48)
		reveal.set_delay(0.19 if route.quick else 0.26)
	var was_today_station := route.quick and not route.endless and not route.romaji_mode and route.route_id == _today_station()
	result_title.text = ("ENDLESS · %d" % route.first_total) if route.endless else ROUTE_NAMES[route.route_id]
	var ratio := (float(route.first_correct) / maxf(1.0, float(route.first_total))) if route.endless else float(route.correct) / maxf(1.0, float(route.gates.size()))
	var rank := "S" if ratio >= 1.0 else ("A" if ratio >= 0.9 else "B")
	result_rank.text = rank
	result_rank.add_theme_color_override("font_color", AMBER if rank == "S" else (MINT if rank == "A" else PAPER))
	if result_stars != null:
		result_stars.text = "★★★" if rank == "S" else ("★★☆" if rank == "A" else "★☆☆")
	result_score_big.text = "0"
	if reduced_motion:
		result_score_big.text = str(route.score)
	else:
		var countup := create_tween()
		countup.tween_interval(0.19 if route.quick else 0.26)
		countup.tween_method(func(v: float): result_score_big.text = str(int(v)), 0.0, float(route.score), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var key := "endless_%d" % route.route_id if route.endless else ("romaji_%d" % route.route_id if route.romaji_mode else (QUICK_RECORD if route.quick else "route_%d") % route.route_id)
	var old := int(records.get_value("best", key, -1))
	var now_best := maxi(old, route.score)
	records.set_value("best", key, now_best)
	if route.quick and not route.endless and not route.romaji_mode:
		var clear_pct := int(round(100.0 * float(route.first_correct) / maxf(1.0, float(route.first_total))))
		records.set_value("clear", key, maxi(int(records.get_value("clear", key, 0)), clear_pct))
	var reward_lines: Array[String] = []
	var coins_earned := route.perfects * 5 + 20 + route.coins_collected * Route.COIN_VALUE + (100 if rank == "S" else (50 if rank == "A" else 10))
	var xp_gain := route.score / 150 + route.perfects * 3 + (30 if rank == "S" else (15 if rank == "A" else 5))
	_add_stat("total_runs", 1)
	_add_stat("total_perfects", route.perfects)
	if rank == "S":
		_add_stat("s_ranks", 1)
		_inc_daily("s_ranks")
	if route.quick:
		_inc_daily("runs")
	_add_coins(coins_earned)
	var old_level := _level_for_xp(_stat("xp"))
	_add_stat("xp", xp_gain)
	if _level_for_xp(_stat("xp")) > old_level:
		_add_coins(100)
		reward_lines.append(_trf("LV UP %d · +100", [_level_for_xp(_stat("xp"))]))
	if was_today_station and str(daily.get("daily_done", "")) != _today_string():
		var last_daily := str(records.get_value("stats", "last_daily", ""))
		var streak := _stat("daily_streak") + 1 if last_daily == _today_string(1) else 1
		records.set_value("stats", "last_daily", _today_string())
		records.set_value("stats", "daily_streak", streak)
		daily.daily_done = _today_string()
		_add_coins(150)
		reward_lines.append(_trf("DAILY +150 COIN · STREAK %d", [streak]))
	reward_lines.append_array(_check_daily_missions())
	reward_lines.append_array(_check_achievements())
	_save_mastery()
	_save_daily()
	var saved := playtest != null or records.save(records_path) == OK
	result_record.text = _trf("NEW BEST %d", [now_best]) if route.score > old else _trf("BEST %d", [now_best])
	result_reward.text = _trf("+%d COIN · EXP +%d", [coins_earned, xp_gain])
	if route.coins_collected > 0:
		result_reward.text += "  " + _trf("COINS +%d", [route.coins_collected * Route.COIN_VALUE])
	if result_bar_fill != null:
		var bar_fraction := clampf(float(route.first_correct) / maxf(1.0, float(route.first_total)), 0.0, 1.0)
		result_bar_fill.size_flags_stretch_ratio = maxf(bar_fraction * 100.0, 0.001)
		result_bar_rest.size_flags_stretch_ratio = maxf((1.0 - bar_fraction) * 100.0, 0.001)
		result_bar_fill.color = AMBER if rank == "S" else (MINT if rank == "A" else PAPER)
	if not saved:
		result_record.text += " · !SAVE"
	var whole_s := int(route.elapsed)
	@warning_ignore("integer_division")
	var minutes := whole_s / 60
	var accuracy := int(round(100.0 * float(route.first_correct) / maxf(1.0, float(route.first_total))))
	result_metrics.text = _trf("ACC %d%% · COMBO %d · PERFECT %d\n%d:%02d · MISS %d · SPRINT %d", [
		accuracy, route.best_combo, route.perfects,
		minutes, whole_s % 60, route.wrong + route.missed, route.sprint_hits,
	])
	var remaining := route.mistakes.keys().filter(func(k): return not route.recovered.has(k))
	var learn_lines: Array[String] = []
	if not route.recovered.is_empty():
		learn_lines.append("OK " + " ".join(route.recovered.keys().slice(0, 12)))
	if not remaining.is_empty():
		learn_lines.append("X " + " ".join(remaining.slice(0, 12)))
	for line in reward_lines:
		if learn_lines.size() < 5:
			learn_lines.append(line)
	result_learning.text = "\n".join(learn_lines.slice(0, 5))
	result_learning.visible = not result_learning.text.is_empty()
	var next_limit := 10 if route.romaji_mode else (ROUTE_KANA.size() if route.quick else Route.LENGTHS.size())
	next_button.visible = not route.endless and route.route_id + 1 < next_limit
	if next_button.visible:
		next_button.text = _trf("%s ROMAJI", [ROUTE_KANA[route.route_id + 1]]) if route.romaji_mode else (_trf("%s QUICK", [ROUTE_KANA[route.route_id + 1]]) if route.quick else "か行")
	(next_button if next_button.visible else retry_button).grab_focus()

func _stop_playtest_attempt() -> void:
	if state in [State.RUNNING, State.PAUSED] and not playtest.current.is_empty():
		playtest.end(false, route.elapsed)

func _export_playtest() -> void:
	if state in [State.RUNNING, State.PAUSED] and not playtest.current.is_empty():
		playtest.end(false, route.elapsed)
	if not playtest.write() or not FileAccess.file_exists(playtest.path):
		_show_playtest_error()
		return
	if OS.has_feature("web"):
		var data := FileAccess.get_file_as_bytes(playtest.path)
		var saved: Variant = JSON.parse_string(data.get_string_from_utf8())
		if saved is Dictionary:
			JavaScriptBridge.download_buffer(data, "kana-playtest-%s.json" % saved.get("session", "latest"), "application/json")
		else:
			_show_playtest_error()
	else:
		if OS.shell_open(ProjectSettings.globalize_path(playtest.path.get_base_dir())) != OK:
			_show_playtest_error()

func _show_playtest_error() -> void:
	var focused := get_viewport().gui_get_focus_owner() as Button
	if focused != null:
		focused.text = _tr("試玩紀錄暫時無法匯出")
	else:
		playtest_status.text = _tr("試玩紀錄暫時無法匯出")

func _set_sprint(source: String, down: bool) -> void:
	if down and state == State.RUNNING:
		sprint_inputs[source] = true
	else:
		sprint_inputs.erase(source)

func _release_input() -> void:
	sprint_inputs.clear()
	touch_index = -1
	sprint_finger = -1
	stick_armed = true

func _is_track_point(point: Vector2) -> bool:
	return point.y >= size.y * 0.38 and point.y <= size.y * 0.94 and not controls.get_global_rect().has_point(point)

func _lane_to(destination: int) -> void:
	var target := clampi(destination, 0, 2)
	if target == route.target_lane:
		return
	var pitch := 1.14 if target > route.target_lane else 0.9
	route.steer(target)
	if state == State.RUNNING:
		_play_sfx(LANE_SOUND, -21.0, pitch)

func _tap_lane(point: Vector2) -> void:
	var spacing := minf(size.x * 0.294, size.y * 0.285)
	_lane_to(1 + roundi((point.x - size.x * 0.5) / maxf(1.0, spacing)))

func _input(event: InputEvent) -> void:
	if curriculum_overlay != null and curriculum_overlay.visible and event is InputEventKey \
			and event.keycode == KEY_ESCAPE and event.pressed and not event.echo:
		_close_curriculum()
		get_viewport().set_input_as_handled()
		return
	if settings_overlay != null and settings_overlay.visible and event is InputEventKey \
			and event.keycode == KEY_ESCAPE and event.pressed and not event.echo:
		_close_settings()
		get_viewport().set_input_as_handled()
		return
	if state == State.PAUSED:
		if ((event is InputEventKey and event.keycode in [KEY_ESCAPE, KEY_P] and event.pressed and not event.echo)
				or (event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START and event.pressed)):
			_resume()
			get_viewport().set_input_as_handled()
		return
	if state != State.RUNNING:
		return
	var used := true
	if event is InputEventKey and not event.echo:
		match event.keycode:
			KEY_A, KEY_LEFT:
				if event.pressed: _lane_to(route.target_lane - 1)
			KEY_D, KEY_RIGHT:
				if event.pressed: _lane_to(route.target_lane + 1)
			KEY_E:
				if event.pressed: _replay()
			KEY_Q:
				if event.pressed: _use_skill(Route.Skill.RUSH)
			KEY_F:
				if event.pressed: _use_skill(Route.Skill.SHIELD)
			KEY_SPACE, KEY_SHIFT:
				_set_sprint("key_%d" % event.keycode, event.pressed)
			KEY_ESCAPE, KEY_P:
				if event.pressed: _pause()
			_: used = false
	elif event is InputEventJoypadButton:
		match event.button_index:
			JOY_BUTTON_DPAD_LEFT:
				if event.pressed: _lane_to(route.target_lane - 1)
			JOY_BUTTON_DPAD_RIGHT:
				if event.pressed: _lane_to(route.target_lane + 1)
			JOY_BUTTON_Y:
				if event.pressed: _replay()
			JOY_BUTTON_X:
				if event.pressed: _use_skill(Route.Skill.RUSH)
			JOY_BUTTON_B:
				if event.pressed: _use_skill(Route.Skill.SHIELD)
			JOY_BUTTON_RIGHT_SHOULDER:
				_set_sprint("pad_shoulder", event.pressed)
			JOY_BUTTON_START:
				if event.pressed: _pause()
			_: used = false
	elif event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_TRIGGER_RIGHT]:
		if event.axis == JOY_AXIS_TRIGGER_RIGHT:
			_set_sprint("pad_trigger", event.axis_value > 0.40)
		elif absf(event.axis_value) < 0.30:
			stick_armed = true
		elif stick_armed and absf(event.axis_value) >= 0.55:
			stick_armed = false
			_lane_to(route.target_lane + (1 if event.axis_value > 0.0 else -1))
	elif event is InputEventScreenTouch:
		if event.pressed and sprint_finger < 0 and sprint_button.get_global_rect().has_point(event.position):
			sprint_finger = event.index
			_set_sprint("finger", true)
		elif not event.pressed and event.index == sprint_finger:
			sprint_finger = -1
			_set_sprint("finger", false)
		elif event.pressed and skill_buttons.visible and rush_button.get_global_rect().has_point(event.position):
			_use_skill(Route.Skill.RUSH)
		elif event.pressed and skill_buttons.visible and shield_button.get_global_rect().has_point(event.position):
			_use_skill(Route.Skill.SHIELD)
		elif event.pressed and touch_index < 0 and _is_track_point(event.position):
			touch_index = event.index
			touch_origin = event.position
			touch_swiped = false
		elif not event.pressed and event.index == touch_index:
			if not touch_swiped:
				_tap_lane(event.position)
			touch_index = -1
		else:
			used = false
	elif event is InputEventScreenDrag and event.index == touch_index:
		var movement: Vector2 = event.position - touch_origin
		if absf(movement.x) > minf(size.x, size.y) * 0.066 and absf(movement.x) > absf(movement.y) * 1.23:
			_lane_to(route.target_lane + (1 if movement.x > 0.0 else -1))
			touch_origin = event.position
			touch_swiped = true
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if state == State.RUNNING and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION and event.pressed and _is_track_point(event.position):
		_tap_lane(event.position)
