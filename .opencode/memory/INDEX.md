# 项目记忆索引（tmux）

- `tmux-window-name.md` — 窗口名/标签：目录绿、程序图标、当前 tab 着色、目录名 13 字符截断、右侧仅保留 session，含 format 坑
- `clipboard.md` — 剪贴板与 Ctrl+Shift+V：改为 tmux 侧 `wl-paste` 粘贴（Ghostty 自带粘贴在 opencode 拖选复制后会粘出空内容），含 OSC52/passthrough、CSI-u 解析等排查结论
- `status-drag-reorder.md` — 状态栏窗口标签拖拽换序：按下 `set -gF` 记录、`MouseDragEnd1Status` 落点、脚本逐格 swap；含 tmux 状态栏拖拽坐标冻结、DragEnd≠MouseUp、`#{session_id}`→`$0` 被 sh 吃掉等坑
