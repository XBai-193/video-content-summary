# 环境自检与排错

## 开始前自检

```bash
command -v ffmpeg ffprobe yt-dlp
```

任一缺失即先解决：

- `ffmpeg` / `ffprobe`：需可执行文件，**不是** PyPI 上同名 Python 包
- `yt-dlp`：`pip install -U yt-dlp`，或直接下载单文件可执行版

## Windows + Git Bash 注意事项

- 路径写成 `/c/Users/...` 或 `C:/Users/...`，含空格时用双引号包裹
- 脚本用 LF 换行（CRLF 会导致 `bad interpreter` 或参数解析错乱）
- 批处理（.bat）必须 CRLF，且不要写中文注释（cmd 按 GBK 解析 UTF-8 会报"命令语法不正确"）

## 透明加密环境

若所在机器装有企业级透明加密客户端：

- **会被加密**：`.txt` `.js` `.java` `.py`
- **不会被加密**：`.log` `.json` `.md` `.html` `.xml` `.sql`
- 因此本技能的脚本一律用 `.sh`，清单与中间产物用 `.log` / `.json` / `.md`，报告用 `.html`
- 读到文件首行为 `%TSD-Header-###%` 即说明已被加密，需申请解密后再执行

## 网络与代理

- `yt-dlp` 访问外网需要代理，读环境变量 `http_proxy` / `https_proxy` 即可
- 本机探活（`curl` 健康检查）需加 `--noproxy '*'`，否则会走代理失败
- 下载失败先确认不是站点需要登录：需要时用 `--cookies-from-browser chrome`

## 常见报错

| 现象 | 原因与处理 |
|---|---|
| `ffprobe` 无输出或报错 | 路径含中文/空格未加引号；或文件损坏 |
| 字幕检测显示 `NONE` | 视频确实无字幕轨，转 ASR |
| 抽帧全是黑/白屏 | 抽到了转场帧，丢弃即可；或调整场景阈值 |
| 转写结果为空 | 音频路径不对，或时长超过 5 小时上限需切段 |
| 型号/人名明显错误 | ASR 同音字，结合画面与上下文校正 |
| Python 图像库不可用 | 不要依赖 PIL 拼图，改用 ffmpeg 或逐帧查看 |

## 抖音等强反爬平台取流

`yt-dlp` 直连抖音短链会返回 403 `Fresh cookies (not necessarily logged in) are needed`，常规 cookie 方案往往无效：

- Edge **运行中**：cookie 数据库被独占锁定，`--cookies-from-browser edge` 报 `Could not copy Chrome cookie database`
- Edge **已关闭**：排版绑定加密（ABE）导致 `Failed to decrypt with DPAPI`
- curl 取得的访客 cookie（仅 `__ac_nonce`）也不够

**已验证可用的方案**：用独立浏览器会话取流，绕开系统 cookie 库。

1. `playwright-cli open --browser=chromium "https://www.douyin.com/video/<aweme_id>"`
2. `playwright-cli state-save auth.json`，用 Python 把 `cookies` 数组转成 Netscape 格式（`.log` 扩展名）
3. `playwright-cli eval "() => performance.getEntriesByType('resource').map(e=>e.name).filter(n=>n.includes('douyinvod.com'))"` 取得真实流地址
4. 筛出 `media-video`（avc1）与 `media-audio`（mp4a）两条 URL，用 `curl -b cookies.log -A "<UA>"` 分别下载
5. `ffmpeg -i video.mp4 -i audio.mp4 -c copy source.mp4` 合并

注意：

- 流地址带临时签名（`dy_q=...`、`temp=1`），取得后尽快下载
- 抖音视频常是 DASH 音视频分离，只下视频流会没有声音
- 提取 URL 时输出里有 `### Result` 包装，用正则截取 JSON 数组再解析
- 短链会重定向到 `www.douyin.com/video/<aweme_id>`，可直接用长链打开

## 合规提醒

- 只处理有权访问的内容，遵守站点服务条款与当地法律
- 涉及国家主权与领土的表述须使用规范表述（如"中国台湾""台湾地区"），评论类节目的观点只作客观转述，不作立场背书
