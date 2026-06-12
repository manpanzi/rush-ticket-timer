# 抢票计时器

每周五上午 9:55 自动弹出屏幕悬浮窗，显示精确到毫秒的北京时间时钟 + 抢票提醒横幅。

## 功能

- ⏰ **每周五 9:55** 自动触发，持续 5 分钟（9:55–10:00）
- 🕐 北京时间数字时钟，**精确到毫秒**（HH:MM:SS.mmm）
- 📢 自定义横幅提醒文字
- 🖥️ 屏幕正上方悬浮窗，半透明深色背景，不遮挡工作区
- ⌨️ 按 **Esc** 随时关闭
- 🔄 关机/重启不影响，开机自启兜底

## 文件说明

| 文件 | 说明 |
|------|------|
| `reminder.pyw` | 主程序（tkinter 悬浮窗） |
| `setup_task.ps1` | 注册 Windows 计划任务 |
| `remove_task.ps1` | 卸载计划任务 |
| `run_reminder.bat` | 启动器（计划任务调用） |

## 安装

以**管理员**身份运行 PowerShell：

```powershell
powershell -ExecutionPolicy Bypass -File "C:\Users\songnx\friday-reminder\setup_task.ps1"
```

管理员权限可获得完整功能（开机触发 + 睡眠唤醒）。

## 测试

```powershell
python reminder.pyw --test
```

测试模式：立即显示窗口，30 秒后自动关闭。

## 自定义

编辑 `reminder.pyw` 中的常量即可：

```python
BANNER_LINES = [
    "你的自定义文字",
]
BANNER_COLOR = "#ff69b4"   # 横幅颜色
CLOCK_COLOR  = "#58a6ff"   # 时钟颜色
BG_COLOR     = "#0d1117"   # 背景颜色
```

## 计划任务

| 任务名 | 触发条件 |
|--------|---------|
| `FridayReminder` | 每周五 09:55 |
| `FridayReminder_Boot` | 每次开机 + 2 分钟延迟 |

## 卸载

```powershell
powershell -ExecutionPolicy Bypass -File remove_task.ps1
```
