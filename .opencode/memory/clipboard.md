# tmux 剪贴板 / Ctrl+Shift+V 粘贴

## 结论（2026-11-11，已由用户实测确认可用）

Ghostty 1.4 + tmux 3.8（Wayland/KDE）下，**Ctrl+Shift+V 不再用 Ghostty 自带粘贴**，改成 tmux 自己读系统剪贴板再粘进 pane。

- `~/.config/ghostty/config`
  ```
  clipboard-paste-protection = false
  keybind = ctrl+shift+v=text:\x1b[118;6u     # 只发 CSI-u 的 Ctrl+Shift+V，不自己粘
  ```
  Ghostty 的 `text:` 用 Zig 字符串字面量语法，`\x1b` 就是 ESC（`+validate-config` 可校验）。
- `~/.config/tmux/tmux.conf`
  ```
  set -g set-clipboard on
  bind -n C-S-v run-shell -b 'tmp=$(mktemp); timeout 2 wl-paste --no-newline >"$tmp" 2>/dev/null; tmux load-buffer -b sysclip "$tmp" >/dev/null 2>&1 && tmux paste-buffer -p -b sysclip -t "#{pane_id}"; rm -f "$tmp"'
  ```

## 根因（当时定位到的现象）

- opencode（bun + OpenTUI）鼠标拖选复制**只发 OSC52**（无 wl-copy/xclip），并包在 tmux passthrough 里：
  `ESC Ptmux;` + `]52;c;<b64>` + `ESC ESC \` + `ESC \`。剪贴板内容本身正确（`wl-paste --no-newline` 可验证）。
- 之后按 Ctrl+Shift+V，**Ghostty 一个字节都不发**（pane 的 pipe-pane 日志 0 字节）；有时只发出 `0x16`（=Ctrl+V），在 zsh 里触发 quoted-insert。用浏览器/别处复制的内容则能正常粘贴。
- 推断：剪贴板最后一次是由 **Ghostty 自己**（收到 OSC52 后）持有的，它读自己持有的 selection 时拿到空内容；换别的应用复制后就没问题。未深挖 Ghostty 内部实现。
- 结论：绕开 Ghostty 的粘贴通道、由 tmux 侧 `wl-paste` 读剪贴板即可，已生效。

## 排查中确认过的次要点（省得再走一遍）

- tmux 3.8 的客户端输入解析**不依赖** `extended-keys` 开关：`\x1b[118;6u`（CSI-u）与 `\x1b[27;6;118~`（modifyOtherKeys）都会被识别成 `C-S-v` 并触发 `bind -n C-S-v`；`0x16` 只会命中 `C-v`。可用私有 tmux server + 伪终端客户端自测，无需真人按键。
- tmux 与 Ghostty 的 `set-clipboard on` / `client_termfeatures`（含 `extkeys,clipboard,bpaste`）本身没问题；`tmux show-options -s` 才看得到 `set-clipboard`/`extended-keys`（`show-options -g` 看不到）。
- `wl-paste` 要加 `--no-newline`；tmux server 的全局环境里必须有 `WAYLAND_DISPLAY`/`XDG_RUNTIME_DIR`（run-shell 用的是 server 环境）。
- Ghostty 没有“执行外部命令”的 keybind 动作，只有 `paste_from_clipboard` / `text:` / `esc:`，所以只能在 tmux 侧读剪贴板。
- 诊断坑：用 `timeout cat`/`dd` 抓 pane 输出会因 SIGTTIN 得到假 0 字节，需前台 `dd` 或 `tmux pipe-pane`。

## 副作用 / 注意事项

- **Ghostty 1.4.0 不会自动重载配置**：进程里没有任何 inotify fd（`ls -l /proc/<pid>/fd | grep inotify` 为 0）。改完 `~/.config/ghostty/config` 必须 `Ctrl+Shift+,`（reload_config）或开新窗口/重启；journal 里出现 `info: reading configuration file path=...` 就是这次读到了新配置（同一 PID 出现该行 = 热重载成功）。
- 判断一次 Ctrl+Shift+V 到底走的是 tmux 绑定还是 Ghostty 原生粘贴：`tmux list-buffers` 里有 `sysclip` 就是 tmux 路径（`load-buffer -b sysclip`），原生粘贴不会产生这个 buffer。
- 在**没有 tmux** 的 Ghostty 里按 Ctrl+Shift+V，会向 shell 发送字面序列 `ESC[118;6u`（不会粘贴）。本项目用户常驻 tmux，可接受。
- `shift+insert`（`paste_from_selection`，PRIMARY）未改；若也出现“粘不出”，同样可改成 tmux 侧 `wl-paste -p`。
- fcitx5 的 `Shift+Shift_L/R` 切换与本问题无关（曾怀疑并排除）。
- Ghostty 原生粘贴到底为什么失效（疑似“自己持有 selection 后读回空”）**没有最终证实**；当前方案不依赖它，所以未继续深挖。
