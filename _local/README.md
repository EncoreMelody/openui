# vn-lab：本機部署筆記

`vn-lab` 是 EncoreMelody/openui 的實驗分支。`main` 保持與 thesysdev/openui 同步，自己的改動只放在這個分支。

## 這個分支改了什麼

| 檔案 | 改動 | 原因 |
| --- | --- | --- |
| `docs/lib/analytics.ts` | PostHog 預設關閉，設 `NEXT_PUBLIC_OPENUI_DOCS_ANALYTICS=1` 才開 | 官方文件站在任何環境都會載入 PostHog（含 30% 錄影），本機開發也會送出 |
| `docs/app/layout.tsx` | Google Analytics（G-MZ0TZ82NM2）用同一個開關 | 同上 |
| `docs/app/(home)/layout.tsx` | Figma 擷取腳本 `mcp.figma.com/.../capture.js` 要設 `NEXT_PUBLIC_FIGMA_CAPTURE=1` 才載入 | 開發模式會載入並執行遠端腳本 |
| `templates/openui-self-hosted/package.json`、`pnpm-workspace.yaml` | 不再允許 `@openuidev/lang-core` 執行安裝腳本 | 它的 postinstall 只做一件事：送出安裝遙測 |
| `_local/start-openui.ps1`、`stop-openui.ps1` | 一鍵啟動與停止（停止時只用 PID） | 官方 docs 的 `dev` 腳本是 bash 語法，在 Windows 跑不起來 |

## 第一次安裝

在 repo 根目錄執行：

```powershell
$env:DO_NOT_TRACK='1'; $env:OPENUI_TELEMETRY_DISABLED='1'
pnpm install --filter "@openuidev/docs..."     # 文件站加上它依賴的 workspace 套件，約 5 分鐘
cd templates/openui-self-hosted; pnpm install  # 範例 App 自成一個 workspace
pnpm generate                                  # 產生 src/generated/spec.json
```

pnpm 用 corepack 裝在 `C:\Users\Will\bin`：`corepack enable --install-directory C:\Users\Will\bin pnpm`。直接執行 `corepack enable` 會因為要寫入 Program Files 而回 EPERM。

## 啟動與停止

```powershell
pwsh -NoProfile -File _local\start-openui.ps1   # 文件站 :3210（Playground 在 /debug），範例 App :3220
pwsh -NoProfile -File _local\stop-openui.ps1
```

- 範例 App 走 Gemini 的 OpenAI 相容端點，模型預設是 `gemini-3.5-flash-lite`，可以用 `-Model` 換。
- 只想重啟其中一個時加 `-Only docs` 或 `-Only example`，啟動和停止腳本都支援。

### 模型比較（2026-12-17，免費金鑰，同一句「阿澄角色卡」提示）

| 模型 | 回一個字 | 整張卡 | 輸出品質 |
| --- | --- | --- | --- |
| `gemini-3.5-flash` | 41 秒 | 1.5 到 3 分鐘以上，主人在 Edge 實測時出現 LLM error | 最好，會用 SVG 畫場景 |
| `gemini-3.5-flash-lite` | 10 秒 | **約 14 秒** | 好，會用 `$state` 和 `@Set` 讓選項在本地直接更新數值與台詞 |
| `gemini-3.1-flash-lite` | 1 秒 | 約 4 秒 | 較差，會寫出 OpenUI Lang 不支援的自訂函式（數值框會被丟掉） |
- 金鑰在啟動時從 `GEMINI_API_KEY` 環境變數讀進行程，不寫進任何檔案。
- PID 與 log 放在 `%LOCALAPPDATA%\openui-vn-lab\`。

## 已知問題（2026-12-17 實測）

- 第一次開頁面要編譯 1 到 2 分鐘。Turbopack 會一直顯示「waiting for the filesystem to settle」，但不影響使用。
- Gemini 3.5 Flash 太慢，見上方模型比較。
- 總監那台 Chrome 開範例 App 時，真實點擊進不了 React；主人用 Edge 可以正常點。hydration 警告裡出現 `data-eusoft-scrollable-element`，這是歐路詞典（Eudic）擴充套件插入的屬性，它應該就是注入 `inject-stop-propagation.js` 的那個擴充套件。
- dev 模式下，react-lang 會自動從 jsDelivr 載入 `@openuidev/devtools@0`，沒有 SRI 完整性驗證。範例 App 照官方原樣保留，我們自己的 App 會改用空殼模組取代。
