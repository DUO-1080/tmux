#!/bin/sh
# 状态栏窗口标签拖拽换序的落点处理（配合 tmux.conf 里的 MouseDragEnd1Status 绑定）
#   status-drag-window.sh <socket> <落点 window-id>
#
# 源窗口由 MouseDown1Status 用 set -gF @drag_src '#{window_id}' 记录。
# tmux 拖拽状态栏时会把鼠标目标冻结在按下处，只有松开时的目标才是实时坐标，
# 所以交换必须等到 MouseDragEnd1Status。
# 移动采用逐格 swap 实现“插入”：源窗口占据落点位置，中间窗口顺移，且保持源窗口为当前窗口。

sock=$1
win=$2

src=$(tmux -S "$sock" show -gv @drag_src 2>/dev/null)
tmux -S "$sock" set -g @drag_src ''
[ -n "$src" ] && [ "$src" != "$win" ] || exit 0

# 源窗口与落点必须在同一 session 的窗口列表里
sid=$(tmux -S "$sock" display -p -t "$src" '#{session_id}') || exit 0
ids=$(tmux -S "$sock" list-windows -t "$sid" -F '#{window_id}') || exit 0
sp=$(printf '%s\n' "$ids" | grep -nx -- "$src" | cut -d: -f1)
dp=$(printf '%s\n' "$ids" | grep -nx -- "$win" | cut -d: -f1)
[ -n "$sp" ] && [ -n "$dp" ] || exit 0

# 用窗口 id 逐格交换，避免受索引空号 / 目标会话影响
if [ "$sp" -lt "$dp" ]; then
	while [ "$sp" -lt "$dp" ]; do
		sp=$((sp + 1))
		next=$(printf '%s\n' "$ids" | sed -n "${sp}p")
		tmux -S "$sock" swap-window -d -s "$src" -t "$next"
	done
else
	while [ "$sp" -gt "$dp" ]; do
		sp=$((sp - 1))
		prev=$(printf '%s\n' "$ids" | sed -n "${sp}p")
		tmux -S "$sock" swap-window -d -s "$src" -t "$prev"
	done
fi
