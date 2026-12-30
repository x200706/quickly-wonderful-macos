![笑咪咪的蘋果和彩虹：Quickly Wonderful macOS，用對話快速設定新的 Mac](cover.png)

# Quickly Wonderful macOS

用對話快速設定一台新的 Mac。

跟 AI 說你平常用電腦做什麼，它就幫你裝好軟體、排好 Dock、把終端機換成好看的深色。不想用 AI，也可以自己跑同一套腳本。每一項都可以跳過，也都可以還原。

大概會像這樣（示範，不是真實紀錄）：

> **你：** 幫我設定這台新的 Mac
>
> **AI：** 先問四題：平常用電腦做什麼、Dock 要放什麼、終端機喜歡哪種深色、要不要順便改幾個系統設定？
>
> **你：** 寫程式和文書，Dock 只留常用的，深色選 Mocha，設定都改。
>
> **AI：** 我會用 Homebrew 裝 Git、VS Code 和 ONLYOFFICE，Dock 照這個順序排，終端機換成 Mocha，再改三個系統設定。不在清單裡的 App 只是從 Dock 拿掉，不會刪除。這樣可以嗎？
>
> **你：** 可以。
>
> **AI：** 這台還沒有 Homebrew，要輸入 Mac 密碼，請你自己在終端機貼這一行。裝好跟我說，剩下的我一路做完。
>
> **你：** 裝好了。
>
> **AI：** 都弄好了。你的選擇我記下來了，下次換電腦可以直接照做。

## 用對話設定

這個 repo 是一個 AI 技能（skill）。第一次用會先問你幾題，列出要做的事，你同意一次，它就一路做完，最後告訴你怎麼還原。

AI 要能在你的 Mac 上執行指令才行，例如 Claude Code，安裝方法和需要的帳號看[官方教學](https://code.claude.com/docs/en/quickstart)。網頁版的聊天碰不到你的電腦。

**1. 下載。** 打開「終端機」，貼上這段：

```bash
cd ~/Downloads
curl -fL -o quickly-wonderful-macos.zip https://github.com/x200706/quickly-wonderful-macos/archive/refs/heads/main.zip
unzip -q quickly-wonderful-macos.zip
```

**2. 放到 Claude Code 讀技能的地方：**

```bash
mkdir -p ~/.claude/skills
cp -R ~/Downloads/quickly-wonderful-macos-main ~/.claude/skills/quickly-wonderful-macos
```

**3. 開始聊。** 在 Claude Code 裡用平常的話說，或輸入 `/quickly-wonderful-macos`：

```text
幫我設定這台新的 Mac
```

你的選擇會存在 `~/.quickly-wonderful-macos/preferences.md`，只存選了什麼，不存個人資料。下次再用，它會先讀這個檔，只問要不要改。換新電腦時，把這個檔複製過去放在同一個位置，就不用重新回答。

其他能執行指令的 AI 代理也可以，請它先讀這個資料夾裡的 `SKILL.md`。

## 不用 AI，自己跑

先照上面第 1 步下載，然後：

```bash
cd ~/Downloads/quickly-wonderful-macos-main
bash setup.sh
```

它會一項一項問，直接按 Enter 就是跳過。Dock 要放哪些 App、要裝哪些軟體，可以先打開 `dock.sh` 和 `apps.sh`，改最上面的清單。

### 每支腳本做什麼

不用全部跑，想要哪一項就跑哪一支。檔案請放在同一個資料夾，它們有時候會互相用到。

| 腳本 | 做什麼 | 怎麼跑 |
|---|---|---|
| `setup.sh` | 一項一項問，幫你跑下面這幾支 | `bash setup.sh` |
| `dock.sh` | 清掉 Dock，照清單重排，沒裝的自動跳過 | `bash dock.sh` |
| `colors.sh` | 終端機換深色配色 Catppuccin | `bash colors.sh` |
| `prompt.sh` | 提示列換成彩色色塊 | `bash prompt.sh` |
| `apps.sh` | 用 Homebrew 裝軟體，已經有的跳過 | `bash apps.sh` |
| `settings.sh` | 輕點就是點擊、顯示副檔名、深色模式 | `bash settings.sh` |

### 其他用法

```bash
bash dock.sh apply "Notes" "Safari"   # 不改清單，直接指定 Dock 要放什麼
bash dock.sh size 40                  # Dock 圖示大小
bash colors.sh macchiato              # 比預設的 Mocha 淺一階，還有 frappe
bash prompt.sh simple                 # 簡單版提示列，不用裝任何東西
bash apps.sh install iina             # 只裝指定的軟體
bash settings.sh dark                 # 只改深色模式，還有 tap、ext
```

### 提示列長這樣

![彩色色塊提示列](prompt.png)

由左到右是：系統圖示和使用者名稱、資料夾、git 分支、程式語言版本、現在時間。指令跑超過 2 秒，後面會寫跑了多久。git 分支後面有 `!` 代表檔案改過還沒提交。上一個指令失敗，箭頭會變紅。

樣式是 [Starship](https://starship.rs/) 官方的 [Catppuccin Powerline](https://starship.rs/presets/catppuccin-powerline)，只關掉毫秒和桌面通知。顏色會跟著 `colors.sh` 選的 Mocha、Macchiato 或 Frappé。

（圖是真的 zsh 和 Starship 在 Linux 上跑出來的畫面，系統圖示換成 Mac 上會看到的那個。）

- **會多裝兩樣東西：** Starship，還有一個有圖示的字型 MesloLGS Nerd Font。用 Homebrew 裝，安裝前會先問。
- **字型會自動換：** 內建「終端機」現在用的描述檔會換成這個字型。macOS 還沒認到剛裝好的字型時，腳本會先幫你登錄。沒換成功的話圖示會變方塊，腳本會告訴你怎麼手動換。
- **VS Code 的終端機要自己換：** 設定裡搜尋 `terminal.integrated.fontFamily`，填 `MesloLGS Nerd Font`。
- **macOS 要 26 以上：** 舊版內建的終端機顯示不出這些顏色，腳本會停下來，請你改用簡單版。
- **想自己改樣式：** 改 `~/.quickly-wonderful-macos/starship.toml`。例如覺得打字的空間太小，把 `[line_break]` 下面的 `disabled = true` 改成 `false`，指令就會換到下一行。你原本的 `~/.config/starship.toml` 不會動。
- **截圖貼上網之前：** 最前面是你的使用者名稱，不想給人看就先遮掉。

## 還原

一項一項問要不要還原：

```bash
bash setup.sh restore
```

也可以只還原一項，例如 `bash dock.sh restore`。五支都有 `restore`。

| 腳本 | 還原以後 |
|---|---|
| `dock.sh` | 回到第一次執行之前的 Dock。想回到剛買來的樣子用 `bash dock.sh reset` |
| `colors.sh` | 換回原本的配色。Catppuccin 會留在描述檔清單，可以自己刪 |
| `prompt.sh` | 拿掉它加在 `~/.zshrc` 的那一段，字型換回原本的，你自己加的設定不會動。Starship 和字型要移除的話，跑 `bash apps.sh restore` |
| `apps.sh` | 只移除這支腳本裝的，移除前會先問。Homebrew 會留著 |
| `settings.sh` | 回到改之前的值。外觀原本是「自動」的話，要自己再選一次 |

備份都放在 `~/.quickly-wonderful-macos`，還原完之前不要刪。

## 跑之前先知道

- **在 Mac 上跑過的：** Homebrew 官方安裝指令，還有用 Homebrew 裝 Git、VS Code、ONLYOFFICE，在 macOS 27.2 上裝成功過。Dock 清掉重排、終端機換 Mocha，也用過更早的寫法。
- **還沒在 Mac 上跑過的：** 這裡的六支腳本都是後來重新整理的，還沒有整支在 Mac 上跑過，`SKILL.md` 也還沒實際聊過一遍。`settings.sh`、彩色色塊提示列、自動換字型和各支的還原，連裡面的指令都還沒在 Mac 上試過。
- **已經做過的檢查：** 在 Linux 上用跟 Mac 內建同版的 bash 3.2 和假的 Mac 指令，模擬跑過執行、重跑和還原。提示列用真的 zsh 和 Starship 在 Linux 上跑過。
- **會跳出詢問：** `colors.sh` 和 `prompt.sh` 會要求控制「終端機」，`settings.sh` 的深色模式會要求控制「System Events」，按允許才能繼續。
- **裝 Homebrew：** 沒有的話，`apps.sh` 會先問，你說好才執行 [Homebrew 官方](https://brew.sh/)的安裝指令。那會從網路下載安裝程式來跑，也要輸入 Mac 密碼。腳本裡只有這裡會從網路抓程式直接執行。
- **fastfetch 的截圖：** 會印出使用者名稱、電腦名稱和區網 IP，貼上網之前先遮掉。

## 常用指令小抄

Mac 才有、很好用的：

| 想做的事 | 指令 |
|---|---|
| 用 Finder 打開現在的資料夾 | `open .` |
| 把檔案內容複製到剪貼簿 | `pbcopy < a.txt` |
| 把剪貼簿存成檔案 | `pbpaste > b.txt` |
| 一小時內不要睡著 | `caffeinate -t 3600` |
| 跑完某個指令之前不要睡著 | `caffeinate -i python3 train.py` |
| 全機找檔案 | `mdfind "關鍵字"` |
| 不開 App 直接預覽 | `qlmanage -p a.pdf` |
| 測網速 | `networkQuality` |
| 圖片縮到最長邊 1200（會改原檔） | `sips -Z 1200 a.png` |
| 讓電腦唸出來 | `say "你好"` |

從 Linux 過來會踩到的：

| | Linux | Mac |
|---|---|---|
| 裝軟體 | `apt install wget` | `brew install wget` |
| 直接改檔案 | `sed -i 's/舊/新/g' a.txt` | `sed -i '' 's/舊/新/g' a.txt` |
| 昨天的日期 | `date -d yesterday +%F` | `date -v-1d +%F` |
| 內建的 bash | 多半是 5 版 | 停在 3.2 版 |

## 出處

- 終端機配色是 [Catppuccin for Terminal.app](https://github.com/catppuccin/Terminal.app)，MIT 授權。這裡沒有放它的檔案，執行時才從官方 repo 下載固定的版本，核對過內容才匯入。
- 提示列用 [Starship](https://github.com/starship/starship)，ISC 授權，樣式由它自己產生。字型是 [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts) 改過的 Meslo LG，Apache 2.0 授權。這裡都沒有放它們的檔案。
- 軟體用 [Homebrew](https://brew.sh/) 安裝，電腦資訊用 [fastfetch](https://github.com/fastfetch-cli/fastfetch)。
- 封面的蘋果是自己畫的。這個專案跟 Apple 沒有關係，macOS 是 Apple Inc. 的商標。
