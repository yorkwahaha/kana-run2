# 上架素材來源與揭露

下表對應 11/19 候選封包。11/26 本機預覽仍使用舊版配樂與音效，素材差異及新生成主視覺已記錄於 [專案盤點與試玩紀錄](project-audit-2026-11-26.md)。

## 實際 Web 封包

| 封包檔案 | 來源證據與狀態 |
| --- | --- |
| `art/stage/night_road.png`、`night_corridor.png`、`night_sky_reveal.png` | 夜街原圖由 ImageGen 生成，原圖與封包來源 PNG 位元組相同。另兩張由 `tools/bake_night_corridor.py` 以同一原圖製作。生成提示在 `build/night-road/art-prompts.md`，版本紀錄為 `2cbdffd`。 |
| `art/runner/night_runner.png`、`art/tablet/night_slate.png`、`art/ui/night_paper.png` | 同批 ImageGen 生成。`build/night-prep.py` 記錄跑者對位與石板裁切，生成提示另記載紙面縮圖。原始圖在圖像生成工作階段 `01a1bed4-b542-78f0-bf48-1d050e037244`。以預先生成美術揭露，並保存該工作階段的輸入與帳戶來源。 |
| `art/icon/release_icon.png`、`index.icon.png`、`index.apple-touch-icon.png` | 專案內 `tools/redraw_station_art.py` 的 `app_icon()` 生成圖示，套用 Zen Maru Gothic 的「あ」，後兩檔由 Godot 匯出。 |
| `audio/music/kana_dash.ogg`、`kana_hit.ogg`、`kana_hosi.ogg`、`kana_ryu.ogg` | `tools/make_release_music.py` 的原創譜面與振盪器，無外部取樣。 |
| `audio/sfx_release/` 中下列 20 檔 | `tools/make_release_sfx.py` 以振盪器與噪音合成，基本音效沿用 1.0 程式合成的音色設計，10 種連擊音高和破盾音預先渲染。舊 `audio/sfx/` 音檔的來源權利缺證，已從發行包排除。 |
| `assets/fonts/bold.ttf`、`ui.ttf`、`hud_cjk.ttf`、`hud_noto_sc.ttf` | 前三檔為 Noto Sans TC 子集，簡中備援為 Noto Sans SC 子集。兩個上游 OFL 文本的 SHA-256 相同，封包使用共用的 `OFL-NotoSansTC.txt`。 |
| `art/fonts/kana_main.ttf` | 內嵌名稱為 Zen Maru Gothic Bold，隨包有 `OFL-ZenMaruGothic.txt`。 |
| `index.png`、Web 引擎與依賴 | Godot 4.7.2 Web 匯出產物，`licenses/` 隨附上游 `LICENSE.txt` 與 `COPYRIGHT.txt`。 |
| `audio/kana/` 中下列 102 檔 | 已逐檔核對封包 MP3、兩個中繼專案與《Kana Warrior》`dfad507`（2026-07-10）的 Git blob，全數相同。該提交同時新增音檔及素材清單，記載以 Google Cloud Text-to-Speech `ja-JP-Neural2-B`、語速 0.82 生成。Google 文件允許把輸出音檔用於應用程式及媒體，使用須符合服務條款。 |

OpenAI 個人服務條款的輸出權利以適用法律為限，並另列輸入權利與第三方輸出的條件。素材清單可用於填寫首發平台的生成內容問卷。[OpenAI 使用條款](https://openai.com/policies/terms-of-use/)

假名語音按預先合成內容揭露，使用原有 102 檔。[Google Cloud 語音清單](https://docs.cloud.google.com/text-to-speech/docs/list-voices-and-types) · [Google Cloud 語音輸出使用說明](https://docs.cloud.google.com/text-to-speech/docs/basics)

Microsoft YaHei 子集 `assets/fonts/hud_sc.ttf` 已自封包排除。Noto Sans SC 上游固定於 `2894aab31764f10f29c421bdfd2340d3b382d384`，原始 TTF SHA-256 為 `a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da`。[Microsoft 字型再散布說明](https://learn.microsoft.com/en-us/typography/fonts/font-faq) · [Noto Sans SC OFL](https://github.com/google/fonts/blob/2894aab31764f10f29c421bdfd2340d3b382d384/ofl/notosanssc/OFL.txt) · [Godot 發行授權指引](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html)

### 合成音效

```text
back.ogg focus.ogg heal.ogg miss.ogg shatter.ogg
shatter_02.ogg shatter_03.ogg shatter_04.ogg shatter_05.ogg
shatter_06.ogg shatter_07.ogg shatter_08.ogg shatter_09.ogg
shatter_10.ogg shatter_shield.ogg shift.ogg star.ogg tab.ogg tap.ogg tick.ogg
```

舊效果音排除清單為 `audio/sfx/` 下的 `back.mp3`、`focus.mp3`、`heal.mp3`、`miss.mp3`、`shatter.mp3`、`shift.mp3`、`star.mp3`、`tab.mp3`、`tap.mp3`、`tick.mp3`、`shatter_02.ogg` 至 `shatter_10.ogg`、`shatter_shield.ogg`。

### 假名語音

```text
a.mp3 ba.mp3 be.mp3 bi.mp3 bo.mp3 bu.mp3 bya.mp3 byo.mp3 byu.mp3
cha.mp3 chi.mp3 cho.mp3 chu.mp3 da.mp3 de.mp3 do.mp3 e.mp3 fu.mp3
ga.mp3 ge.mp3 gi.mp3 go.mp3 gu.mp3 gya.mp3 gyo.mp3 gyu.mp3
ha.mp3 he.mp3 hi.mp3 ho.mp3 hya.mp3 hyo.mp3 hyu.mp3 i.mp3
ja.mp3 ji.mp3 jo.mp3 ju.mp3 ka.mp3 ke.mp3 ki.mp3 ko.mp3 ku.mp3
kya.mp3 kyo.mp3 kyu.mp3 ma.mp3 me.mp3 mi.mp3 mo.mp3 mu.mp3
mya.mp3 myo.mp3 myu.mp3 n.mp3 na.mp3 ne.mp3 ni.mp3 no.mp3 nu.mp3
nya.mp3 nyo.mp3 nyu.mp3 o.mp3 pa.mp3 pe.mp3 pi.mp3 po.mp3 pu.mp3
pya.mp3 pyo.mp3 pyu.mp3 ra.mp3 re.mp3 ri.mp3 ro.mp3 ru.mp3
rya.mp3 ryo.mp3 ryu.mp3 sa.mp3 se.mp3 sha.mp3 shi.mp3 sho.mp3 shu.mp3
so.mp3 su.mp3 ta.mp3 te.mp3 to.mp3 tsu.mp3 u.mp3 wa.mp3 wo.mp3
ya.mp3 yo.mp3 yu.mp3 za.mp3 ze.mp3 zo.mp3 zu.mp3
```

專案 README 另記載 `config/game_config.json` 的關卡編排與部分小知識來自《Kana Warrior》。其 `assets/js/learning-system.js` 可追溯同 GitHub 帳號的 `df14736` 起始提交。送審前由發行方確認兩專案權利歸屬，尤其是直接沿用的 `levels[].knowledge` 文字。
