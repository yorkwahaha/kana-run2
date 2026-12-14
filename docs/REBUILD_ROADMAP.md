# Kana Run 重製路線圖與交接

## 產品目標

每一扇閘門都以跑酷三選一練熟假名。首個可試玩版本是一條完整街區，從認識あ行到能在連續換線和雙聲閘門中靠聽力選線。結算可立即重跑同一街區追紀錄，或進下一站開始練か行。

首次玩家的設計目標是首街區約五分鐘。總長跟失誤、重聽和提速有關。真人初玩需另量測。熟練玩家應能從預讀、提速時機和失誤後回到節奏獲得重跑動機。

## 執行階段

| 階段 | 交付 | 驗證門檻 | 狀態 |
| --- | --- | --- | --- |
| 0 立項 | 重製目標、遊戲規則、內容範圍、接手資訊 | 能指出每個階段的成果和重開入口 | 完成 |
| 1 跑酷與出題核心 | 自動跑、三線撞門、準確與提速回饋、延後重問、種子重跑 | 20／60 FPS 完成賽局，有錯題換位、計分、時間及重跑回歸 | 完成 |
| 2 首街區與雙聲終點 | あ行帶跑、路線預讀、先看字再聽音、雙聲雙門終點、か行短線 | 首街區 60 門、下一站 34 門。10 個題音都能載入，兩區規則自動通關 | 完成 |
| 3 實際遊戲入口與呈現 | 新場景、主畫面、軌道與閘門、拖曳或點按、鍵盤與手把、暫停、重聽、成績和續跑 | 直橫畫面與正常事件操作。整條路跑完一次，刻意答錯再找回該音 | 完成 |
| 4 獨立預覽與驗收 | 本機 Web 包、操作路線與截圖、README 入口 | 新版 31 項規則及 20 項流程通過。Chromium 模擬觸控成功起跑、換線、切背景、繼續與重聽 | 完成 |
| 5 首次玩家驗收 | 獨立試玩包、匿名答題紀錄、雙聲及錯音摘要、真人觀察表 | 手機與鍵盤真人各跑一輪，另驗證 Safari、實體手把和聲音混音 | 已收 1 份真人首輪。玩家確認背景速度同步，回饋 30 題仍偏慢。20 題版待真人複驗 |
| 6 內容擴充 | 逐區加入剩餘平假名與片假名，替每區設計可辨識的路段及終點 | 逐區保持可聽辨、可讀與三選一，重跑仍有不同策略 | 42 站完成（平/片假名基礎＋拗音、158 組合、羅馬音提示與拼讀模式）；待真人校準 |

## 重製設計合約

1. 每扇門固定三個可讀的假名，只有一個正解。同一題不得出現同音答案。初次接觸的新字先建立字形與聲音的對照。
2. 角色自動前進。左右切線、重聽、按住提速是共通操作。提速有分數回報和更短的作答時間，入門與雙聲廣播期間保留基本聽辨窗口。
3. 路線由四段組成。先跟讀進站，再預讀下一排，接著先亮選項後放音，最後把兩聲依序記住並穿過兩扇閘門。
4. 撞錯會減速與斷連擊。顯示所選字與正確字，錯題隔幾門換位再問。結算分開顯示首次答對率與重問找回的字。
5. 同一街區可重跑同題序並追個人成績。新版使用自己的本機紀錄，便於公平比較兩次重跑。
6. 繁體中文先驗證完整體驗。假名、配音與可讀指示為主要資訊。新主選單進新版遊戲，原版維持獨立場景及啟動方式。

## 目前交接

- 已完成階段 0 至 4，《末班快線》首個可玩版。共享工作樹有既有未提交檔案。第一次跑完首街區即可接續か行，成績獨立存於 `user://rebuild_route_stats.cfg`。
- Godot 4.7.2。Windows 雙擊 `play.bat` 啟動重製場景 `res://scenes/rebuild.tscn`，`play-legacy.bat` 和編輯器 F5 啟動原版。另有本機 Web 預覽，重建指令為 `python tools/export_rebuild.py`。 [本機預覽](http://127.0.0.1:8797/)
- 規則、音訊與輸入、畫面各自實作。測試直接使用同一場景與 Godot 輸入事件，難度和題數在 `Route.SECTIONS`、`Route.LENGTHS`。 [路線](../scripts/rebuild/route.gd) · [遊戲場景控制](../scripts/rebuild/rebuild_game.gd) · [跑道繪製](../scripts/rebuild/track_view.gd)
- 階段 5 已收到 1 份真人首輪，59/60，雙聲兩門各 8/8。第二門缺字已修正。玩家確認背景移動同步後，先後回饋 60 題與 30 題快線偏慢，且缺少命中刺激和續關動機。一般版改為 20 題街機節奏，首輪裝置、結算後選擇及其他初玩樣本仍待補。 [首次玩家驗收](REBUILD_FIRST_PLAYTEST.md)
- 目前錯題會在後方有適合的門時換位重問。終點的雙聲配對維持固定，沒有後續門的錯字列入結算。iPhone Safari、實體手把、音訊混音及正式部署仍待驗收。

## 共用前進距離與側街

| 等級 | 結果 | 證據 |
| --- | --- | --- |
| 已修改 | `Route.distance_m` 由既有題目秒數與固定步進的作答進度換算。地面標線、月台、循環街屋和石碑共用深度投影。預讀石碑保留同一座標直到撞線，終點由同一位置滑行約一秒。遠景的消失點固定。 | [路線](../scripts/rebuild/route.gd) · [跑道與街屋](../scripts/rebuild/track_view.gd) · [修正前錄影](../build/rebuild/roadside-motion.mp4) |
| 已靜態檢查 | Godot 匯入和修改檔案的空白檢查通過。 | [全套測試](../build/rebuild/world-motion-selftest.log) |
| 已測試 | 共用位置回歸在舊版先失敗。新版 38 項路線測試、一般版 24 項及首玩版 29 項場景流程通過。`selftest.bat` 共 974 項通過，比基準多 11 項。 | [修正前測試](../build/rebuild/world-motion-red.log) · [全套測試](../build/rebuild/world-motion-selftest.log) |
| 已測試 | 固定中線，直式 390 × 844 與橫式 1280 × 720 各 436 格、30 FPS。兩種比例近景窗格與屋簷移動都快於遠處結構，提速變快、收油及答錯依序放慢。暫停時距離固定，取樣影格逐像素一致。 | [直式錄影](../build/rebuild/world-motion-portrait.mp4) · [橫式錄影](../build/rebuild/world-motion-wide.mp4) · [影格量測](../build/rebuild/world-motion-review.log) |
| 已測試 | 減少動態模式保留石碑、路標與撞線。外側街屋位移停用，固定中線的外側取樣變動為 0%。 | [直式減少動態錄影](../build/rebuild/world-motion-reduced.mp4) |
| 已更新本機預覽 | 一般版 `kr2_1795697257973315400`，首玩版 `kr2_1795697231094498500`。Chromium 從兩個連接埠取得新版 PCK 和 WASM，進入第一題並播放假名。 | [一般版 8797](http://127.0.0.1:8797/) · [首玩版 8798](http://127.0.0.1:8798/) · [一般版瀏覽器紀錄](../build/rebuild/world-motion-browser-web.log) · [首玩版瀏覽器紀錄](../build/rebuild/world-motion-browser-playtest.log) |

錄影從第 13 題預讀段開始，固定中線。0.00 秒正常跑，1.20 秒提速，2.40 秒收油，4.30 秒答錯，5.80 秒暫停，6.70 秒繼續。8.20 秒切到最後兩題的獨立取樣，13.07 秒最後一題撞線。影片為實際尺寸的無聲 Godot 渲染，題音另在瀏覽器驗證。完整首街區由場景測試跑過。 [橫式影格一覽](../build/rebuild/world-motion-wide-review.png) · [直式影格一覽](../build/rebuild/world-motion-portrait-review.png) · [取樣腳本](../build/rebuild/world-motion-capture.gd)

| 比例 | 正常跑外側像素變動，左／右 | 近景位移中位數，正常／提速／收油／答錯 | 遠景位移中位數，正常／提速／收油／答錯 |
| --- | --- | --- | --- |
| 直式 | 46.67%／43.13% | 3.26／4.15／3.29／2.33 px | 0.65／0.78／0.54／0.51 px |
| 橫式 | 47.37%／44.26% | 17.14／21.14／16.97／13.06 px | 2.46／3.46／2.51／2.00 px |

外側像素為相隔 0.4 秒的取樣，近遠景位移為相隔 0.1 秒的影格特徵追蹤。兩種比例的遠景中心取樣均為 0% 變動。路線距離從正常跑 8.00 m/s 提到 10.48 m/s，收油回到 8.00 m/s，答錯後維持約 1.25 秒的 5.76 m/s。 [原始量測](../build/rebuild/world-motion-review.log)

## 第一版熟練玩家快線

- 一般版主畫面可選「快線 あ行・30 題」。順序為 5 題進站、8 題預讀、9 題先看再聽、四組雙聲共 8 題。開場巡航從 8.0 提到 11.2 m/s，單題基本作答時間約 2.9–3.8 秒。第一題即可提速，先看再聽與雙聲仍保留聽辨時段。 [路線](../scripts/rebuild/route.gd)
- 首玩版維持 60 題練跑供首玩驗收。一般版的快線與練跑各存最佳分數，完成任一條都可續跑既有的か行。暫停重跑和結算重跑沿用當局路線。 [主場景](../scripts/rebuild/rebuild_game.gd)
- 45 項路線測試通過。完整快線用正常換線操作、不按提速、全答對跑出 89.925 秒。直橫場景各 44 項通過，含字形、重跑及成績隔離。`selftest.bat` 共 989 項通過。 [全套測試](../build/rebuild/quick-route-selftest.log) · [直式主畫面](../build/rebuild/quick-route-portrait/10-quick-title.png) · [結算](../build/rebuild/quick-route-portrait/12-quick-result.png)
- 一般版 8797 為 `kr2_1795698166175751300`，Chromium 橫式鍵盤和直式模擬觸控都開啟快線、播出假名並在第一題提速。首玩版 8798 為 `kr2_1795698172428171200`，直式模擬觸控進入 60 題教學。 [一般版](http://127.0.0.1:8797/) · [首玩版](http://127.0.0.1:8798/) · [直式提速畫面](../build/rebuild/quick-route-browser-portrait/02-sprint.png)

## 20 題快線與連擊回饋

- 原版每排間距 24 m、滿速 60 km/h，固定滿速下約 1.44 秒撞一排。30 題快線全答對且不提速為 89.925 秒。新快線預選快線入口，16 m/s 起跑，第一題即聽音作答。兩站均為 4 題開跑、6 題預讀、6 題先看再聽及兩組雙聲。全答對且不提速為 31.200 秒。 [原版節奏參數](../config/game_config.json) · [快線規則](../scripts/rebuild/route.gd)
- 連中 3、6、9 題時，世界速度逐段提升，得分依次變為 2、3、4 倍。命中石碑碎裂，連擊門檻發出金色碎片和提示音。碎裂固定在命中跑線並在 0.36 秒內淡出。減少動態保留得分、倍率和提示音。答錯會清空倍率並減速 0.6 秒。
- 快線的配樂連續播放，題音前自動降音量。結算顯示 S／A／B，可立即重跑或直接進か行快線。兩站各存最佳分數，先前 30 題及練跑紀錄保留。
- 49 項快線與原路線規則測試通過，一般版直橫場景各 49 項通過，`selftest.bat` 共 997 項通過。帶聲影片為腳本操作的一局，有刻意答錯及續關。約 6.17 秒出現首次連擊提速，15.47 秒答錯斷連擊，31.47 秒結算，33.20 秒進か行。 [全套測試](../build/rebuild/arcade-selftest.log) · [帶聲示範](../build/rebuild/arcade-demo.mp4) · [直式連擊](../build/rebuild/arcade-portrait/12-first-surge.png)
- 本機一般版 8797 為 `kr2_1795703774605819000`，首玩版 8798 為 `kr2_1795703780954057700`。Chromium 核對橫式鍵盤和直式模擬觸控都能開快線、提速和播放首題，首玩版仍進 60 題。 [一般版](http://127.0.0.1:8797/) · [首玩版](http://127.0.0.1:8798/)

## 四站快線、固定音高配樂與技能

玩家確認 20 題版的速度更有感，接著指出配樂變調、曲子不夠有力，以及前兩站的街景和玩法缺乏變化。

| 站 | 題庫／節奏 | 街景 | 原創配樂 |
| --- | --- | --- | --- |
| 夜櫻月台 | あ行，兩組雙聲 | 夜櫻車站街道 | 160 BPM |
| 虹橋入口 | か行，較早進入預讀，兩組雙聲 | 紫色高架與玻璃塔樓 | 166 BPM |
| 赤燈商街 | さ行，增加先看再聽題型，兩組雙聲 | 赤燈、紅木窗與深紫屋簷 | 170 BPM |
| 潮汐碼頭 | た行，三組雙聲 | 晨霧、跨海橋與右側開放碼頭 | 174 BPM |

- 四站配樂保持固定音高。每站一首連續循環，鼓組、低音與旋律有自己的編排，題音時只降音量。四首可用 `python tools/make_rebuild_arcade_music.py` 重建。 [音樂生成程式](../tools/make_rebuild_arcade_music.py)
- 快線每答對一題充一格，共四格。超速可在開跑與預讀題消耗滿格，把當前一題的移速提高到巡航倍率的 1.48 倍，命中額外得分。護盾抵消一次失誤的減速和斷連擊，該題仍算錯並保留重問題機制。鍵盤 Q／F、手把 X／B、觸控按鈕各可啟動。每站重置充能與技能狀態。
- 背景使用內建 ImageGen。共通提示要求 16:9 手繪動漫環境、單點透視置中、中央空路及無文字，三張分別指定紫色鋼架高架、赤色紙燈商街、晨霧海港與橋。素材已轉 WebP，渲染時將消失點對齊，共用移動近景的色盤、屋簷、欄杆與實際深度。 [高架](../art/rebuild/viaduct_approach.webp) · [商街](../art/rebuild/market_approach.webp) · [碼頭](../art/rebuild/harbor_approach.webp)
- `selftest.bat` 1025 項通過，涵蓋四站通關、續關、各站成績、固定音高、鍵盤超速、觸控護盾和失誤仍入紀錄。帶聲示範 7.7 秒用超速、13.1 秒開盾、14.5 秒擋下失誤，18.4 秒起切到其餘三站的開場。 [帶聲示範](../build/rebuild/stations-demo.mp4) · [測試紀錄](../build/rebuild/stations-selftest.log)
- 一般版 8797 `kr2_1795710695379788500`，首玩版 8798 `kr2_1795710701617384600`。Chromium 橫式鍵盤、直式模擬觸控及首玩版皆載入新版資源並播出首題。 [一般版](http://127.0.0.1:8797/) · [首玩版](http://127.0.0.1:8798/)

## 商業化大改造（2026-12-14）

自評 90/100（改造前 54），完整分項、殘餘與證據見 [商業化大改造驗收報告](COMMERCIAL_OVERHAUL.md)。

- 內容：四站擴充為十站完整五十音（46 假名），每站獨立配樂（160→186 BPM）、街道主題與節奏；標題新增站牌晶片直選（逐站解鎖）與「今日快線」日期推薦。
- 玩法：新增完美判定（反應時間、離線失效、完美多充能 +40 分），結算顯示完美次數與正確率；階級徽章 + 分數跳字。
- 介面/音效：圓角陰影 UI、修復直式分數遮字、進度條、充能格、中央橫幅、速度線、撞錯閃光、跑者傾斜、標題音樂、風聲層、換線/UI/就緒音、多聲部音效池、設定畫面（音樂/效果音量、靜音、震動、減少動態，存檔）。
- 驗證：`selftest.bat` 共 1083 項通過；Windows 匯出 `build/rebuild/windows/KanaRun.exe` 啟動冒煙通過，Web 一般版與試玩版匯出成功。
- 殘餘：無 Steamworks；本機未裝 Android SDK；後五站底圖共用原圖靠主題色區隔；iOS 真機未驗。

## 精通課程與留存第二輪（2026-12-14）

- 課程擴為 42 站：平假名基礎、片假名基礎、平仮名拗音、片假名拗音（158 種假名組合），新字開頭附羅馬音提示；解鎖下一站需初答正確率 ≥90%。
- 新增羅馬音拼讀模式、無盡快線（240 題/3 命）、FEVER（12 連擊分數 ×2）、逐字熟練度與弱點急行軍。
- 留存：經驗等級、金幣與光環商店、成就、每日挑戰連續天數、每日三任務；入口集中在標題「修煉總覽」。
- 驗證：`selftest.bat` 1285 項通過；Windows/Web 已重匯出。待辦：真人首玩校準新課程節奏、間隔重複排程、iOS 真機。

## 第三輪豪華版 v1.1.0（2026-12-14）

親驗截圖後推翻舊自評再改一輪：跑者放大三倍並改在閘門後繪製、石碑閘門立體化、金幣收集軌、連擊保鮮計時、
3-2-1 倒數、hit-stop、腳步/金幣/FEVER 音效、十站 BGM 重編（響度 −12.9 dB）、緊湊控制坞（橫式 2×2）、
設定新增兩段式清除紀錄。自評 91/100，分項與殘餘見 [商業化大改造驗收報告](COMMERCIAL_OVERHAUL.md)。
驗證：`selftest.bat` EXIT=0（route 308、journey 75、playtest journey 30 等 486 項）、直橫截圖 103 項、
Windows exe 冒煙存活、Web `kr2_1797238335616102900` 匯出＋HTTP 200。生成器：
`tools/make_rebuild_arcade_music_v2.py`、`tools/make_rebuild_extra_sfx.py`。

## 下一輪交接提示詞

請接手 `I:\Projects\Kana Run 2.0` 的 Godot 4.7.2 重製版《末班快線》。目前在第 5 階段。先看上面的固定中線錄影、共用距離測試及 [首次玩家驗收](REBUILD_FIRST_PLAYTEST.md)。工作樹有既有未提交修改，請沿用現況。

請原回饋玩家在 8797 接著走十站快線，確認新站配樂與節奏、完美切換是否會想追、設定畫面是否好找。第一次玩的鍵盤與手機玩家請走 8798 跑完整首街區並匯出紀錄。iPhone Safari 的實際幀率、實體手把和真人混音仍待驗。 [一般版](http://127.0.0.1:8797/) · [首玩版](http://127.0.0.1:8798/)

快線節奏、完美判定、技能充能和得分在 `scripts/rebuild/route.gd`，舞台素材與場景投影在 `scripts/rebuild/track_view.gd`，配樂混音、設定與介面在 `scripts/rebuild/rebuild_game.gd`。`selftest.bat` 新基準 1083 項。用 `python tools/export_rebuild.py`、`--playtest`、`--windows` 各自匯出，實際開啟後把版本、證據、測試與待驗項目寫回本文件。商業改造內容見 [商業化大改造驗收報告](COMMERCIAL_OVERHAUL.md)。

## 階段 4 驗證證據

| 等級 | 結果 | 路徑 |
| --- | --- | --- |
| 已靜態檢查 | Godot 匯入、文字差異檢查、題音與繁中字形檢查。 | `build/rebuild-selftest.log` |
| 已測試 | 新版 31 項純規則與 20 項場景流程通過。原版 810 + 26 + 40 項通過。另有 5 項快取與預覽工具測試。 | `selftest.bat`、`build/rebuild-selftest.log` |
| 已測試 | 390 × 844 與 1280 × 720 各跑首街區、刻意撞錯再回擊、存檔、重跑及下一站。每種尺寸擷取 9 個狀態。含雙指提速與換線，及在按鈕外放開的情形。 | [直式](../build/rebuild/portrait/05-preview.png) · [橫式雙聲閘門](../build/rebuild/wide/07-duo.png) · [結算](../build/rebuild/portrait/08-result.png) |
| 已測試 | Chromium 158 的 390 × 844 模擬觸控成功起跑、換線。模擬切背景時畫面維持暫停，繼續後可重聽且 WebAudio 播到假名語音。 | `build/rebuild/browser-final.log`、`build/rebuild/browser-final/` |
| 已本機匯出 | `kr2_1795690604412226900`，PCK 8,706,776 bytes，SHA-256 `35391526348e3bcf28fe34bffa4765d2b570d19782d1cede844db2a34d0f1a0f`。獨立預覽回應 200。 | `build/rebuild/web/` · `build/rebuild/web-export.log` |

## 素材接手

- 新車站街景使用內建 ImageGen，原圖 `exec-a49b89c0-7f8e-40c1-ab33-a3755a815987.png`，生成記錄 `01a21752-dd03-7cf2-b441-93c5edfba4c6`。轉成 1672 × 941 WebP，497,828 bytes。 [車站街景](../art/rebuild/station_approach.webp)
- 標題圖沿用本機生成主視覺。假名語音使用 10 段既有錄音，遊戲音樂／效果使用專案內的 `kana_*.ogg` 和 `sfx_release`。原版音源與街景圖不在新 Web 包。 [既有素材披露](store-disclosure.md)
- UI 子集以 `python tools/make_rebuild_font.py build/NotoSansTC-full.ttf` 產生。新腳本增加繁中內容時重建子集，並重跑流程字形檢查。

車站街景的生成提示

> One widescreen 16:9 seamless-looking static environment plate for an original Japanese kana arcade runner, no title or UI. Viewing angle exactly centered one-point perspective low over an empty pedestrian railway approach in an imaginary Japanese city at blue hour, straight asphalt toward a tiny vanishing point at 50% width and 44% height. In the outer left and right thirds, compact rain-wet train station architecture, teal patinated railings, concrete eaves, warm amber lamps, red orange signals, restrained Japanese architectural detailing, faint pink cherry blossoms on upper side edges. The central 40 percent of the picture from the horizon down is clean dark desaturated teal asphalt with subtle reflections, ready for code-drawn lane markings and three foreground gates. Train overpasses and stepped roofs make a recognizable layered silhouette, large simple deep blue cyan shadow shapes. Hand-painted anime background art with film grain and premium indie arcade color direction, petrol teal, ink black, warm burnt orange, tiny ivory highlights. Dramatic depth but dim deliberate contrast in the center for legible Japanese gameplay glyphs. No characters, no cars, no letterforms, no signs with letters, no brands, no readable text, no logos, no foreground arches covering the track, no floating effects. Image must have balanced upright perspective so the center crop also works for portrait gameplay.
