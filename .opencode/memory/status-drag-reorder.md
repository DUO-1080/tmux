# 状态栏窗口标签拖拽换序

## 实现（2026-12-06，最终版）

- 交互：按住状态栏窗口标签拖到另一标签上松开 → 源窗口移动到该位置（中间窗口顺移），源窗口保持当前选中；普通点击仍是切换窗口。
- `tmux.conf`（`mouse on` 之后）：
  - `bind -n MouseDown1Status switch-client -t =`（显式保留默认点击行为）
  - `bind -n MouseDrag1Status set -gF @drag_src '#{window_id}'`（拖动时才记录源窗口；此事件里 `#{window_id}` 是按下处窗口）
  - `bind -n MouseDragEnd1Status run-shell '~/.config/tmux/scripts/status-drag-window.sh "#{socket_path}" "#{window_id}"'`
  - `MouseDragEnd1StatusLeft/Right/Default` → `set -g @drag_src ''`（拖出窗口列表时清理）
  - `bind -n MouseDrag1Border set -g @drag_src '' \; resize-pane -M`（边框拖动前清理，保留默认缩放）
- 脚本 `scripts/status-drag-window.sh`：读 `@drag_src`，用 `list-windows -F '#{window_id}'` 取同 session 顺序，逐格 `swap-window -d -s <id> -t <id>` 实现“插入式移动”。

## 踩坑

1. **不要给 root `MouseDragEnd1Pane` 加任何绑定**：它会抢在默认“转发给 pane”之前匹配，导致开启了鼠标上报的应用（opencode/nvim）收不到松开事件，拖选复制失效。实测：有绑定时假 TUI 只收到按下，无绑定时收到按下+松开；用 `send-keys -M` 也补不回来（还报 no mouse target）。要清理状态只能放在不碰应用鼠标的事件上。
2. tmux 拖拽状态栏时会把鼠标目标冻结在按下处（server-client.c 的 `mouse_drag_status` 用 `mouse_drag_x/y`）：`MouseDrag1Status` 里的 `=`、`#{window_id}`、`#{mouse_status_range}` 全是按下窗口；只有 `MouseUp` / `MouseDragEnd` 用实时坐标。→ 正好用拖动事件记源窗口、用 DragEnd 记落点。
3. 拖拽后的松开事件是 `MouseDragEnd1Status`，不是 `MouseUp1Status`；松开点不在窗口列表则触发 `MouseDragEnd1StatusLeft/Right/Default`。
4. `unbind -n <key>` 会连默认绑定一起删掉（不会自动回落到默认），所以配置里要显式保留 `MouseDown1Status switch-client -t =`。
5. `set-option` 支持 `-F` 展开 format（`set -gF @x '#{format}'`），鼠标绑定里可纯 tmux 记录窗口 id，无需 run-shell 子进程。
6. `run-shell` 先展开 format 再交给 sh：`#{session_id}` → `$0` → 被 sh 展开成 `sh`。脚本里取 session id 要用 `tmux display -p -t "$src" '#{session_id}'`，不要直接把 format 值塞进双引号。
7. 交换用窗口 id 而不是索引，能正确处理索引空号；`-d` 保证拖动窗口始终是当前窗口。
8. 验证方法：临时 `tmux -L sock` + python pty attach，发送 SGR 鼠标序列（按下 `\x1b[<0;x;yM`、拖动 `\x1b[<32;x;yM`、松开 `\x1b[<0;x;ym`，坐标 1-based；状态栏在顶部时 y=1）。应用鼠标转发可用一个 `tty.setraw` + `\033[?1000h` 的假 TUI 记录收到的字节来测。

来源: 2026-12-06 本次会话，tmux 3.8 逐项实测；置信度: high。
