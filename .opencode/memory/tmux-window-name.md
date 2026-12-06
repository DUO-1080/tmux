# tmux 窗口名与标签

## 最终方案（2026-11-07）

- 窗口名（choose-tree/脚本用）：`▶目录名`；有程序：`▶目录名 󰆍 程序名`。**窗口名内不放颜色码。**
- 标签在 `window-status-format` / `window-status-current-format` 里按窗口实时计算：
  - 目录：绿色 `#a7c080`，前缀 `▶`（U+25B6）。
  - 程序：`󰆍`（U+F018D）+ 程序名；当前 tab 橙色 `#e69875`，非当前 tab 主题色 `#d3c6aa`。
- 必须在 `run tpm` 之后设置状态栏格式，否则会被 everforest 主题覆盖。
- 主题 dark-hard 色：bg0=#272e33，bg2=#374145，fg=#d3c6aa，green=#a7c080，orange=#e69875，blue=#7fbbb3；index 与分隔符沿用主题原样式（含 U+E0B4）。
- 目录名截断：使用 `#{=/13/..:#{b:pane_current_path}}`，超过 13 字符取前 13 再补 `..`（≤13 不变）；窗口名与状态栏标签共 6 处都套用。
- 右侧只保留 session：tpm 之后 `set -g status-right '<session 段>'`。everforest 把目录段和 session 段用同一个逗号拼成一个 `#{?client_prefix,红,绿}` 条件，直接按逗号切会破坏格式；应从 `#{?client_prefix,#[fg=` 开始截到结尾，保留 U+E0B6 圆角和 U+E795 图标。目录的 U+F07B 图标和路径随之消失。

## 踩坑

- `automatic-rename-format` 的展开上下文里 `window_active`、`window_flags` 均为空，且切换 tab 不会触发改名 → 不能用窗口名实现「仅当前 tab 着色」。
- tmux format 只展开一次：窗口名里存 `#{?...}` 不会在渲染时再展开。
- `m:` 是 glob；正则必须用 `m/r:`（tmux 3.8 实测）。
- 状态栏里的 `#[fg=...]` 会输出 SGR；可用 python pty attach 临时 server 抓包验证。
- 状态栏格式 source 后立即生效，不需要刷新窗口名。

来源: 2026-11-07 本次会话，逐项 PTY 实测；置信度: high。
