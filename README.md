# Kana Run 2.0

## 重製版《末班快線》

- 雙擊 `play.bat` 啟動重製版。左右鍵、手把方向鍵或點／滑跑道換線，E 重聽。快線開放時按住空白鍵、手把右肩鍵或畫面上的提速鍵。
- 一般版主畫面預選快線，課程共 42 站：平假名基礎、片假名基礎、平假名拗音、片假名拗音（158 種假名組合），每站 20 題、約半分鐘，下一站需初答正確率 ≥90% 才解鎖；「修煉總覽」可直選任一已解鎖站，並含羅馬音拼讀、無盡快線（240 題/3 命）、弱點急行軍、每日任務與光環商店。v1.2 版另有金幣收集路線與五連 COIN RUSH 加分、聽音後猶豫消耗連擊保鮮、最後一刻切入的 CLOSE! 獎勵、3-2-1 倒數開跑、腳步聲同步、十站五種編曲變體配樂與假名語音響度正規化（峰值差 <1 dB），設定可兩段式清除全部紀錄。音效後迅速進入正確線為「完美切換」（多充能、加分），12 連擊觸發 FEVER 分數 ×2，快線答對可按 Q 超速或 F 啟動護盾，手把為 X／B，也可直接點技能按鈕。練跑另提供あ行 60 題與か行 34 題。設定（音量／靜音／震動／減少動態）可由標題或暫停開啟並存檔。交接、進度和驗證見 [重製路線圖](docs/REBUILD_ROADMAP.md)，商業化改造與自評見 [商業化大改造驗收報告](docs/COMMERCIAL_OVERHAUL.md)。Windows 版可用 `python tools/export_rebuild.py --windows` 匯出。
- 首次玩家可用獨立試玩版，結算或中途暫停可匯出匿名紀錄。 [首次玩家驗收與試玩入口](docs/REBUILD_FIRST_PLAYTEST.md)
- `python tools/export_rebuild.py` 建立獨立的 `build/rebuild/web/` 本機包。原版可用 `play-legacy.bat` 或編輯器開啟 `scenes/main.tscn`。

## 原版《夜行站牌》（33 關）

🌐 **線上免安裝立即試玩**：[《末班快線》v1.2](https://yorkwahaha.github.io/kana-run2/)（原版《夜行站牌》在 [/legacy/](https://yorkwahaha.github.io/kana-run2/legacy/)。部署用 `deploy-pages.bat`，同時匯出並推送兩版到 GitHub Pages。）

Godot **4.7.2**（`I:\Projects\Godot_v4.7.2`），**Mobile** 渲染器（Web 匯出時自動改用 Compatibility）。
舊專案 `I:\Projects\Kana Run` 是凍結的 1.0 Beta，**不要修改**；本專案只從那裡複製了素材。

## 怎麼玩
- 電腦：雙擊 `play-legacy.bat`（開發者計時模式：`play-dev.bat`），或 `editor.bat` 開編輯器後按 F5。
- 主畫面和選關都能進入「新手練習」。用三題練加速、換線與重播，完成後可接第一關。練習沒有時限或扣血，也不計分。
- 看到「突進」時，用 **Shift／手把 R3／向上滑** 撞擊正確石碑。答錯或漏答後，同一題會再出現。故事關卡的回擊可取回最多 0.65 秒，無盡模式額外回復最多 6 HP。
- 本機「夜行站牌」版的完整盤點、玩法細節與驗證見 [專案盤點與試玩紀錄](docs/project-audit-2026-11-26.md)。
- 手機（同一個 Wi‑Fi）：
  1. `export-web.bat` → 產生 `build/web/`
  2. `python serve_web.py` → https://<電腦IP>:8443 （例：https://192.168.50.107:8443）。預覽只提供遊戲匯出檔與授權文件。
  3. Godot 4.7 Web 一定要 https（secure context），所以用 1.0 的自簽憑證（已複製到 `build/certs/`；若手機沒裝過，見 `serve_web.py` 開頭說明；要重產用 `python make_certs.py`）。
- 自動測試：`selftest.bat` 跑單元、回歸、雙模式自動駕駛與發行回歸。發行回歸包含備份救援、排行榜判定、手機點按、每日題序與商城寫檔失敗。
- 最新候選版、真機流程與首次玩家記錄表見 [付費上架驗收](docs/release-acceptance.md)。

## 速度模式（選關畫面「設定」或暫停選單切換，存在存檔裡）
- **賽車模式**（預設）：按住加速／按住煞車／都不按自然減速。**定速鎖定**：「鎖定」鈕或 F 鍵，鎖住當下速度；鎖定時不按任何鍵會維持速度；仍可暫時按住加速或煞車，放開後沿加速／煞車曲線回到鎖定速度（不是瞬間）。再按一次解除。HUD 顯示「鎖定 xx」。
- **點放模式**：點一下加速 = 目標 +5 km/h，點一下煞車 = −5（0～60，`speed.step_kmh`）。實際速度沿加速／煞車曲線追目標；不按就維持目標，不會自然減速。HUD 顯示「目前 → 目標 km/h」。撞錯仍是速度減半；`speed.step_wrong_halves_target`（**目前預設 false**）決定目標要不要一起減半，false 時撞錯只減速、不動目標，避免節奏被一次失誤打亂。鍵盤長按的自動重複（echo）會被忽略，一次按下只算一格。
- 跑到一半切換：賽車→點放時，目標 = 目前速度取到最近的 5 km/h；點放→賽車時解除鎖定、保留目前速度。切換時放開所有輸入。
- 兩種模式共用時限。結算畫面、計時 JSON／CSV 都會記錄模式（摘要檔 `runs_v5.csv` 保留 `mode`、`distance`、`target`、`points` 欄）。

## 操作
| 動作 | 手機 / 滑鼠 | 鍵盤 | 手把（Xbox / Steam Deck） |
|---|---|---|---|
| 加速 | 右下「加速」（賽車：按住；點放：點一下 +5） | W / Space / ↑ | A / RT |
| 煞車 | 左下「煞車」（賽車：按住；點放：點一下 −5） | S / ↓ | B / LT |
| 定速鎖定（賽車） | 「加速」上方「鎖定」 | F | X |
| 換線 | 左右滑動（另一隻手指，或按著「加速」的手指直接左右滑） | A / D / ← / → | 左搖桿 / 十字鍵 ← / → |
| 重播語音 | 右上「重播」 | E | Y |
| 結算錯題練習 | 點選假名；首次答錯重播，第二次才揭答 | 1 / 2 / 3 選擇、E 重播、Esc 返回 | D-Pad 選擇、Y 重播、B 返回 |
| 暫停 | 右上「II」 | Esc / P | Menu / Start |
| 暫停選單 | 「繼續」「重來」「模式切換」「回選關」 | Esc 繼續、R 重來、Q 回選關 |
| 開發者計時 | — | F3（或啟動參數 `-- --dev`、設定 `dev.timing_mode`） |

- 觸控按鈕大小依畫面短邊等比例縮放（加速約 28%、煞車 24%、鎖定 17%），直式和橫式都夠大。
- 輸入裝置會自動切換提示：真觸控裝置（`DisplayServer.is_touchscreen_available()`）顯示觸控操作說明並隱藏鍵盤徽章，手把顯示 pad 提示列，其餘顯示鍵盤提示。標題畫面點擊非按鈕區域即可開始。
- 選單可用手把方向鍵移動焦點、A 確認。錯題練習作答期間，方向鍵 ←／↓／→ 對應三個選項。
- 多點觸控：從按鈕開始的手指控制該按鈕。賽道可滑動，或短點賽道左右兩側換線。
- 賽車模式需達 5 km/h 才能啟用定速；任何速度均可解除。滑動換線需以水平方向為主，減少按住加速時上下微動造成誤換線。
- 自動暫停：視窗失焦、App 進背景、網頁分頁切走（`visibilitychange`）時自動暫停，並放開所有按住的輸入。暫停時間不計入時間；暫停時隱藏羅馬拼音提示。

## 關卡（依 Kana Warrior 骨架）
- 33 關：平假名 21（5 區 ×〔3 關單行 + BOSS〕+ 究極魔王）、片假名 12（片1 區、片2 區各 3 關 + BOSS，片3 區 3 關 + 究極魔王）。只從 `Kana Warrior/assets/js/learning-system.js` 取 poolRows、順序、哪些是 BOSS、小知識文字、`KATA_LOOKALIKES`；名稱中性（「1-1 あ行」「1-BOSS あ・か・さ行綜合」「究極魔王 平假名全範圍」），沒有任何敵人圖、名字或美術。小知識裡提到 KW 戰鬥機制（奧義、血量）的 8 句改寫成只講假名。
- 資料在 `config/game_config.json`：`levels`（id、name、script、zone、type normal/boss/ultimate、rows、knowledge、可選 `unlock_after`／`count_override`／`limits`／`max_hp`…）、`kana_rows`、`kata_lookalikes`。`scripts/level_db.gd` 算出每關實際題庫、題數、時限。
- 小知識：開場說明與結算畫面都會顯示。
- 輕複習：`review.ratio`（0.2）的題目從同一套假名之前學過的行出（仿 `getLearnedPoolRows`）；每套的第一關（1-1、片1-1）沒有複習。
- 出題時，本關題庫和複習題庫各自優先輪到較少出現的假名。錯題立即重出時，被替換的未答題目會回到輪替。
- 片假名的石碑錯誤選項優先放一個形似字（`KATA_LOOKALIKES`，例：シ → ツ／ソ／ン）。同音字（お／を）不會同排出現（`same_sound`）。
- 語音：片假名共用同 romaji 的音檔。唯一缺的是 ぢ／づ（di/du，含片假名 ヂ／ヅ）——這兩個不出題也不當選項，其他假名照常；因此沒有關卡因缺音檔而鎖住（若某關可出題假名 < 3 會自動標「缺語音」並鎖住）。
- BOSS 護盾（P1，`boss_shield`）：BOSS／究極魔王在題數的 30%、60% 升起護盾，連續答對 N 題（BOSS 2、究極 3）擊破；護盾期間答對不算進度，答錯或漏題連擊歸零。

## 距離（短程／中程／長程）
| 類型 | 短程 | 中程 | 長程 |
|---|---|---|---|
| 單行關 | 15 | 20 | 30 |
| BOSS | 25 | 35 | 50 |
| 究極魔王 | 40 | 55 | 75 |
- 時限（**暫定**，`limit_formula`）：T = 題數 × 1.6 秒（BOSS／究極 × 1.8 秒）。三星 T×1.15、二星 T×1.5、過關 T×2.0，無條件進位到整秒。1-1 的三星另有 2 秒起步緩衝，短程過關／二星／三星為 48／36／30 秒，中程為 64／48／39 秒。
- 點數（`points`、`distances.points_multiplier`）：第一次在該距離過關 10、每多一顆新星 +5、重複過關 2；再乘距離倍率 短×1、中×1.5、長×2.2，**四捨五入**到整數。結算顯示「獲得點數」和總點數，總點數存在存檔。
- 星數、最佳時間按「關卡 × 距離」分開記錄；任何距離過關都會解鎖下一關。選關畫面的「短程／中程／長程」可直接選擇，遊戲會記住上次選擇。
- 開啟拼音提示或實用改裝的局數可推進關卡，但不寫入星數、最佳時間或無盡排行。今日特快同日題庫與開場題序固定，首勝 +100 點，同日重跑可練習。無盡依累計距離計分，特訓獎勵有上限。

## 存檔
- 本輪盤點複查、修復與限制見 [Gemini 複查紀錄](docs/gemini-review-2026-11-07.md)。`selftest.bat` 同時執行完整測試與 `tools/report_regression.gd` 專項回歸。
- 每次成功儲存保留上一份可讀 `.bak`。若寫入失敗，結算與選關會顯示「未存檔」並提供重試；重試不會重複發點數。
- `user://save.json`（version 2）記錄各關各距離的通關、星數、最快時間，以及總點數和設定。先寫暫存檔再替換。主檔缺失或 JSON 無法讀取時，會嘗試從 `save.json.bak` 恢復。若有存檔但兩份都無法讀取，選關會顯示「讀不到紀錄」，並以預設進度啟動。
- 解鎖：依清單順序；片1-1 設 `unlock_after: "1-BOSS"`（過了平假名第 1 區 BOSS 就開片假名，可在 config 改）。
- 首次通過 1-BOSS 可在結算直接選擇繼續平假名或開始片假名；未達三星時會顯示下一顆星需要縮短的秒數。
- 舊存檔遷移：v1 的 level_01／level_02 → 1-1／1-2 的「短程已過關」（保留解鎖），星數與時間歸零（題數不同不可比），不補點數。
- 選關畫面分「平假名／片假名」分頁、依區分組，可上下捲動。結算畫面提供「重玩」「下一關」「回選關」。選單可用 Tab 切換焦點、Enter 確認。
- 想重置進度：關閉遊戲，刪除 `%APPDATA%\Godot\app_userdata\Kana Run 2.0\save.json` 和同資料夾的 `save.json.bak`（若存在）。

## 體力（HP）
- 數值血條，左上「HP 65 / 100」＋底下方條。預設 `hp.max_hp` 100、撞錯 `wrong_damage` 35（三次就倒）、漏題 `miss_damage` 0；各關可覆寫。撞錯仍 −2 秒、速度減半。沒有自然扣血。
- 受傷時紅色殘血延遲 `delayed_bar_wait_s` 後才縮回；只有血條閃紅晃動，不晃畫面。
- 0 HP 立即結束，結算「體力耗盡」（時間用完是「時間到」），不算過關；計時紀錄 outcome = `hp_out`／`time_up`／`clear`。
- 強化接口（game.gd）：`set_max_hp_bonus(value)`、`set_damage_reduction(pct)`、`add_shield(n)`（每點擋一整下）、`heal(value)`、`take_damage(n)`；訊號 `hp_changed(hp, max_hp, shield)`、`damaged(amount, blocked)`。

## 規則
- 三條跑道，石碑每 `row_spacing_m` 公尺一排三塊。聽語音，撞對應假名。
- 答對該關該距離的題數過關。撞錯：+2 秒、速度減半，**下一排重出同一題，正確假名換到別條跑道**。三塊都沒撞到（從兩塊石碑中間穿過）：漏題 +1 秒，**這個假名排到之後新生成的一排重出**。
- 題目提示：畫面上方顯示羅馬拼音。每個假名前 `hints.romaji_first_n`（3）次出現才顯示，而且進度未達 `hints.voice_only_after_progress`（50%）；過了之後全部只播聲音（顯示「?」），切換時畫面出現「聽音模式」。
- 連擊：連續答對次數（2 以上顯示「N 連擊」並彈跳）。撞錯或漏題都歸零；不影響時間。結算顯示最佳連擊。
- 時間 = 實際時間 + 罰秒。時限見「距離」。
- 有撞錯或漏題時，關卡和無盡結算可進入「錯題練習」。可以重聽正解、對照撞錯的字，或直接開五題針對這局錯字的特訓。

## 參數
速度、跑道與換線時間、石碑間距、各關時限和星數門檻在 `config/game_config.json`。打擊特效由 `scripts/feedback.gd` 管理。
不重新匯出也能在裝置上調：把要覆寫的欄位寫進 `user://game_config_override.json`。

## 開發者計時模式
過關或失敗時寫到 `user://timing/`（Windows：`%APPDATA%\Godot\app_userdata\Kana Run 2.0\timing\`）：
- `run_<時間>.json` / `.csv`：每題目標、結果、反應時間（語音開始→撞到）、當下速度、時間
- `runs_v5.csv` 每局一行，保留 `runs_v4.csv` 欄位，另記 `shield_hits`（答對擊盾的題數）和 `avg_reaction_success_s`（含擊盾的答對平均反應時間）。`correct` 仍計入推進通關進度的題數。舊 `runs_v4.csv` 可用於查閱歷史資料。
畫面右上角同時顯示即時數據。

## 美術素材與授權

- **現行發行包**的夜街、跑者、石板與紙紋來源見 [素材與上架揭露](docs/store-disclosure.md)。
- **歷史美術：屁卡手手繪**（`/workspace/kana-run-2.0/art/` 交付包）
  - batch01：天空、跑道、石板、HUD、護盾特效
  - batch02：無字 UI、粒子（花瓣／火花／速度線）
  - batch03 + batch07/props：跑道兩側道具（房子、商店、櫻花、長椅、販賣機…）
  - batch04：暫停、選關、結算、倒數 GO、App 圖示
  - batch07：跑者 9 組 sprite sheet + JSON（錨點、回切幀）
  - 版權屬屁卡手／本專案，僅供 Kana Run 使用。
- **字型**
  - Zen Maru Gothic Bold（石板假名、選關徽章）：SIL Open Font License 1.1，`art/fonts/OFL-ZenMaruGothic.txt`
  - Noto Sans TC（HUD 子集）與 Noto Sans SC（備援子集）：共用 `assets/fonts/OFL-NotoSansTC.txt`。
- **音訊**：四首配樂和 20 個效果音可分別以 `python tools/make_release_music.py` 和 `python tools/make_release_sfx.py` 重製，需既有的 ffmpeg。假名語音來源與使用條件見 [素材與上架揭露](docs/store-disclosure.md)。
- 基準解析度 1080×1920（canvas_items stretch, aspect expand）；3D 玩法不變，美術貼在 quad／Sprite3D 上。
- 跑者呼吸、換道側移在程式；答錯白閃是 shader，不震螢幕。
- Web 快取破壞：`export-web.bat` 會呼叫 `tools/cachebust.py` 把 js/wasm/pck 改名為 `kr2_時間戳.*` 並改寫 index.html；`serve_web.py` 送 no-store / Clear-Site-Data 標頭。

## 結構
```
config/game_config.json   所有可調參數與關卡資料
scenes/main.tscn          只有根節點；世界、HUD、音效都用程式建
scripts/game.gd           主遊戲流程（狀態、生成、判定、輸入、玩家資料、設定、暫停、觸控）
scripts/ui_theme.gd       共用樣式、字型／面板／按鈕助手（純函式）
scripts/feedback.gd       打擊感（震波、碎片、閃光、浮字、命中音效）
scripts/audio_helper.gd   音樂／音量／SFX 池／震動
scripts/chart_data.gd     五十音表資料與分區助手
scripts/chart_screen.gd   五十音圖鑑 + 自訂特訓
scripts/shop_screen.gd    改裝商城（塗裝／升級）
scripts/achievements_screen.gd  成就面板 + 解鎖 toast
scripts/endless_screen.gd 無盡模式面板（最佳紀錄／TOP 5）
scripts/title_screen.gd   標題畫面 + 全域淡入淡出
scripts/tutorial_screen.gd 新手練習 HUD 與步驟判定
scripts/select_screen.gd   選關（ profile、每日、分頁、距離、關卡列表）
scripts/results_screen.gd  結算儀表板 + 錯題練習
scripts/speed_controller.gd  速度邏輯（純邏輯，可單元測試）
scripts/rules.gd          星數、碰撞車道、出題
scripts/save_data.gd      存檔／解鎖／每日／熟練度／段位
scripts/level_db.gd       關卡有效資料（題庫、題數、時限）
scripts/dev_logger.gd     計時紀錄
scripts/i18n.gd           四國語言字串
scripts/asset_manifest.gd 所有執行期資源都要在這裡 preload，否則 Web 匯出會漏檔
scripts/art_manifest.gd   美術素材與跑者影格表
scripts/runner_sprite.gd  跑者 sprite sheet 播放
scripts/stone_tablet.gd   石碑幾何
tools/smoke_test.gd       無頭測試（含多種解析度的版面置中檢查）
tools/report_regression.gd 專項回歸
tools/screenshot.gd       需視窗：各解析度截圖，含教學、開跑、護盾、結算與錯題練習（-- --out=資料夾）
audio/ assets/fonts/      從 1.0 複製的語音、音效、音樂、字型
```
> 畫面子系統（chart／shop／achievements／endless／title／tutorial／select／results）各自持有自己的 UI 節點，
> 但都透過 `game.gd` 當作中心樞鈕：節點參考仍存放在 `game.gd`，方便其他流程與測試存取。

## 注意
- HUD 加新中文字時可用 `python tools/make_hud_font.py NotoSansTC-full.ttf NotoSansSC-full.ttf` 更新兩份子集，工具會掃描 `scripts/` 和 `config/`。
- 只裝了 Web 匯出模板（沒有 Windows/Android 模板），所以沒有 Windows exe / APK 預設。

## 開發路線圖與發布計畫

完整進度與下一階段請見 👉 [ROADMAP.md](ROADMAP.md)。

- **目前已完成**：33 關（平假 21 + 片假 12）、三程距、BOSS 護盾／究極魔王、雙速度模式（賽車／點放＋巡航定速）、教學、錯題練習、每日挑戰與連續簽到、五十音熟練度與弱點急行軍、段位、改裝商城、成就、無盡模式、自訂特訓、四國語言、手把與震動、安全區／減少動態、Web 匯出（https + 快取破壞）。
- **下一階段（P0／P1）**：真機生命週期驗收（切背景、音訊恢復、安全區）、用 `user://timing` 數據校準時限與星數、Web／手機效能與匯出體積最佳化。
- **規畫中**：玩法內容（單字模式、角色能力、主題賽道）與留存（排行、每日補卡、成果分享）。
- **暫緩**：Steamworks／Steam Deck（目前以 Web 與手機為主，無 Desktop 匯出模板）。
