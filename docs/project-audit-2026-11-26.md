# Kana Run 2.0 專案盤點與試玩紀錄

2026-11-26，本機「夜行站牌」版。以現有工作樹為基線。盤點涵蓋單人遊玩、學習與解鎖、存檔、視聽、平台輸入、Web 封包及上架素材。主要負載是一個遊戲程序或瀏覽器分頁。

## 專案現況

| 面向 | 目前實作與核對範圍 |
| --- | --- |
| 玩法 | 33 關，平假名 21 關、片假名 12 關，各有短／中／長程。三線聽音、競速、點放、巡航、突進、連擊、金碑、BOSS 多階段盾。從起跑輸入追到題目生成、碰撞、重答與結算。見 [關卡資料](../config/game_config.json)、[賽局](../scripts/game.gd)。 |
| 學習 | 三題教學、逐步淡出拼音、預錄語音、同音排除、錯題練習、五十音熟練度與自訂特訓。專案有 102 個假名 MP3。涵蓋題庫、同音選項、缺音鎖定、重播、錯題和重開讀檔。見 [關卡規則](../scripts/level_db.gd)、[出題規則](../scripts/rules.gd)、[圖鑑](../scripts/chart_screen.gd)。 |
| 進度 | 通關星數與最佳成績、首次過關與新星點數、改裝、成就、每日挑戰、無盡本機成績。進度 v2 JSON 使用暫存檔與上一代備份，盤點涵蓋 v1 遷移、舊存檔、寫入失敗與重試。見 [存檔](../scripts/save_data.gd)。 |
| 畫面與輸入 | Godot 4.7.2 的 3D 路面、立體看板、假名碑與 2D HUD，Web 使用 Compatibility。四種語系、鍵盤、手把、觸控和減少動態設定。涵蓋主標題、選關、教學、起跑、暫停／切背景、結算與錯題入口。 |
| 平台與發行 | 專案只有 Web 匯出預設。遊戲狀態留在本機，無遊戲帳號、雲端存檔或全球排行榜。檢視匯出、檔案快取、預覽檔案白名單與部署批次檔。開發模式統計內含假名題目及反應時間，寫在 `user://timing/`。見 [Web 匯出](../export-web.bat)、[預覽](../serve_web.py)、[計時紀錄](../scripts/dev_logger.gd)。 |

## 優先發現

| 優先 | 發現與具體影響 | 處理狀態 |
| --- | --- | --- |
| P0 | 上架文件描述 11/19 的原創合成音源。現行素材清單與匯出已切回 `audio/sfx/` 及 `audio/music/*.mp3`，排除 `audio/sfx_release/` 和 `kana_*.ogg`。舊音效的權利文件有缺口。實際 Web 封包亦列出 `shatter.mp3` 與 `dash.mp3`。街景畫面可辨認 SEGA 等品牌字樣。 | 已在 [上架素材來源](store-disclosure.md) 補註現行差異。正式上架前須逐項核對音源、街景字樣和前作知識文字權利，保留核准素材的封包證據。 |
| P0 | 真機切背景、Safari 音訊解鎖、記憶體、長時段回復、初玩節奏與價格接受度需要實機或真人。固定幀率自動駕駛可穩定過首 BOSS，首次玩家能否聽出選項並在時限內換線仍無樣本。 | 保留既有關卡配速與獎勵門檻。另見 [既有初玩流程](release-acceptance.md)。 |
| P1 | 原突進邏輯在同一幀內先扣計時、再檢查撞碑。在 20 FPS 的 50 ms 幀內，剩 20 ms 突進時撞上的碑會少拿獎勵，位移也把整幀當突進。 | 已依兩段時間計算位移，於碰撞位置判定獎勵，加入邊界回歸。 |
| P1 | 結算動畫攔下第一個按鈕點擊或 Enter。操作路線中，鍵盤卡在 BOSS 後的錯題入口，模擬觸控卡在第一關的下一關。 | 已提早顯示操作，在保留進場防誤觸後讓有效按鈕事件直接通過。三種輸入路線已重跑。 |
| P1 | 舊版回鍋題只換題序與題位，玩家無法看出再次作答有何用處。突進也缺少可命中的距離提示。 | 已有回擊標記、明確回饋和突進提示，詳見下節。 |
| P1 | 舊主畫面用整塊中央面板遮街景。選關名稱與右側成績共用一段寬度，長標題有重疊風險。跑道旁高亮看板與假名碑爭焦點。 | 已重排主畫面、保留選關右側欄位、拉開不同狀態、加大觸控列，副景降亮度。設定、商城與圖鑑仍保留現有版面與樣式。 |
| P2 | `game_config_override.json` 會直接合併。有人在開發調校把 `levels` 的個別項目改成純字串時，`GameConfig.levels()` 會把項目讀成 Dictionary。錯誤會發生在建立賽局之前。 | 在發行驗收時補覆寫欄位型別測試，優先於擴充可調欄位。見 [設定載入](../scripts/game_config.gd)。 |
| P2 | 擊碎時為每塊碎片建立節點、材質和動畫，街景本身已有 9 段循環。持續命中的真機幀時間沒有量測。 | 保留既有碎片回收。先用同一個無盡路線量測幀時間，再決定是否池化。見 [打擊特效](../scripts/feedback.gd)、[街景](../scripts/cyber_street.gd)。 |
| P2 | Web 用 `all_resources` 加上排除清單。無呼叫的 `cyber_hud.gd` 仍被打包，發行腳本採直接 force push。今版 PCK 約 21.7 MB，11/19 歷史封包約 8.5 MB。 | 已另建本機匯出作核對。封包中的實際資產與引用圖需在正式版再核對，體積變化涵蓋兩版之間的多項素材差異。見 [匯出預設](../export_presets.cfg)、[發行腳本](../deploy-pages.bat)。 |

## 本輪實作

1. **回擊。** 故事關卡與無盡模式在曾答錯或漏答的題目上顯示「回擊」。撞到正確字才取得獎勵。故事最多取回 0.65 秒，受已累積罰時上限約束。無盡最多額外回復 6 HP。結算仍顯示原始錯漏與罰時，獎勵在用時旁列出。每日與特訓沿用原本重問規則。
2. **有時機的突進。** 接近有效碰撞範圍且速度足夠時顯示 Shift、R3 或向上滑。以既有突進輸入完成，接觸邊界按真實的幀內作用時間計算。
3. **夜行站牌。** 主標題以三條短線對應跑道，用墨色、暖紙白、橘與薄荷綠。寬螢幕左側操作、右側跑者，直式採上方標題、下方操作。選關以區段與站牌排列，成績和鎖定文字靠右。賽局 HUD 以已答進度及目前題目作重心。結算以成績和下一步並列，操作區快速出現。
4. **可讀性。** 暫停與重播用實底、周邊街景降亮度。在測試尺寸中驗證結算和關卡觸控列高度，以及進度、回擊、突進、鎖定等狀態訊號。減少動態設定略過標題脈動及轉場淡入淡出。

### 美術取捨

| 方向 | 構圖與互動 | 取捨 |
| --- | --- | --- |
| 夜行站牌，採用 | 不對稱印刷海報、直排跑道標記、實底選項牌。跑者輪廓先於輔助文字，區段沿同一豎軸排列。 | 以路面三線、聽音題牌與成績共同辨識這款遊戲，保留既有關卡材質。 |
| 關卡車票 | 打孔票券統整地圖和結算，米色厚紙、窄體數字、上下摺頁切換。 | 印刷風強，畫面如果泛用於各模式，無盡的即時回饋會變弱。 |
| 街口實景看板 | 將選關、題音及 BOSS 階段投射到街道招牌，店面伸縮當過場。 | 空間敘事最完整，觸控需處理透視、鏡頭移動與閱讀尺寸。 |
| 三線脈衝 | 以三道擴散和收束表示進入判定窗，狹長字牌隨玩家站位位移。 | 力道直接，額外動態容易和假名、正確線索、輔助模式競爭。 |

目前畫面用三條短線、單側色軌與實色操作牌。選關欄位依區段分層。成功與失誤沿用 ○／× 並顯示獎勵或罰時。視覺檢查包括直橫式主畫面、選關、賽道、回擊、暫停與結算，優先檢查長字、可用區、焦點框和石碑可辨性。

### 主視覺來源

使用內建 ImageGen。來源檔為 `exec-d4f6c0d8-6b6f-4edf-b1d0-1f1ab7e47774.png`，生成記錄 `01a21752-dd03-7cf2-b441-93c5edfba4c6`。以 1024 × 1536 尺寸轉成 WebP，521,784 bytes。 [專案資產](../art/ui/title_night_route.webp)

> Create a portrait 2:3 original illustrated key art background for a Japanese kana listening arcade runner video game, a painted contemporary Japanese arcade cabinet poster with tasteful anime background painting, refined cel shading and screen printed ink texture. No text, no symbols that resemble lettering, no logos, no UI. Rainy midnight Tokyo back street with three narrow, clearly parallel warm ivory road lines bending toward a small red-orange lantern gate and a distant red radio tower. Through center and lower right, a single dark-haired teenage/adult Japanese arcade runner from behind in an active sprint, wearing a muted jade-teal bomber jacket with small salmon piping, dark charcoal track pants and luminous mint sneaker heels; body and head remain in the central half (runner center near x=57%, y=60%), face not visible. A few pink cherry petals arc behind the runner. Asymmetric framing with eaves and warm lanterns on right and dark petrol-blue walls transitioning to dark negative space top-left. Deep ink and teal with small practical vermilion and warm cream lighting, crisp silhouette, painterly rain-slick ground, layered depth and fine paper texture. Keep upper 20% mainly dark, the key subject at the center and bottom 15% subdued. Full bleed. Premium indie Japanese arcade game campaign illustration, rich detail against large calm shapes. No neon outlines, no rainbow, no purple glow, no fantasy armor, no floating fake characters. Single composition.

## 驗證與證據

| 等級 | 驗證 | 紀錄 |
| --- | --- | --- |
| 已靜態檢查 | 工作樹文字差異檢查與 Godot 4.7.2 匯入。比對當前素材清單、匯出規則、上架文件。 | `git diff --check`、`build/kana-polish-final.log`、`build/kana-polish/web-export.log` |
| 已測試 | 先重現 3 項回擊／提示差距，再重現突進最後 20 ms 誤判。最終 Godot 測試 810 + 26 + 40 項通過，含六種尺寸與雙模式自動通關。 | `build/kana-polish-red.log`、`build/kana-polish-dash-red.log`、`build/kana-polish-final.log` |
| 已測試 | 鍵盤 60 FPS、手把事件 20 FPS、模擬觸控 30 FPS，各完成三題教學、1-1 至首 BOSS、兩次破盾、錯題練習和跨程序讀檔。觸控的選單按鈕由滑鼠事件模擬。 | `build/kana-polish/{keyboard,pad,touch}.log` 與同目錄 `*-reopen.log` |
| 已測試 | 原生 Compatibility 直式、橫式共 12 張截圖。Chromium 158 以 390 × 844 模擬觸控完成教學、切背景、繼續、WebAudio 重播與重新啟動。 | [直式](../build/kana-polish/portrait/title.png)、[橫式](../build/kana-polish/wide/result.png)、[Web](../build/kana-polish/browser-final/05-tutorial-complete.png) |
| 已本機匯出 | 本機預覽跑獨立 Web 資料夾，五項匯出快取／預覽測試通過。 | [預覽](http://127.0.0.1:8796/)、`build/kana-polish/web/` |

Web 版號 `kr2_1795688757173753100`，PCK 21,653,684 bytes，SHA-256 `de2a21170164026f891358e8dbfdcc674037f5dab78c97a7744ca853d7268306`。

未完成實機手機、實體手把、首次玩家、低階機長跑、各關各距離真人通關及正式部署。原先工作樹已有多項未提交修改，本次以它們為基線。逐條檢視高風險路徑與關鍵畫面，未逐字檢聽 102 段語音或逐張鑑定素材權利。
