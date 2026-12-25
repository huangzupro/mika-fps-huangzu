# PL 电竞俱乐部（AndLua）

《和平精英》陪玩/代练服务的 **AndLua（Lua 版安卓界面）** 客户端。

- 版本：v4.70
- 包名：`com.huangzu.plclub`
- 入口：`main.lua`（`init.lua` 为 AndLua 工程配置）

## 界面

底部五板块：首页 / 订单 / 客服 / 会员 / 我的。

| 文件 | 说明 |
| --- | --- |
| `main.lua` | 主界面：首页、订单、客服、会员、设置、注册/登录/找回密码、底部导航 |
| `core.lua` | 核心逻辑：工具函数、多语言、订单记录、开屏动画、支付弹窗、管理员面板 |
| `init.lua` | AndLua 工程配置：应用名、版本、包名、权限 |
| `layout.aly` | 布局文件（AndLua 工程自带） |
| `res/` | 图片与音频资源 |

## 安装

APK 在仓库的 `apk/PL电竞_4.70.apk`，下载后直接安装。

## 用 AndLua 打包

1. 把整个 `plclub/` 目录放到 `/sdcard/AndLua/project/PL电竞/`
2. 用 AndLua 打开工程并打包
3. 生成的 APK 在 `/sdcard/AndLua/bin/`

> 资源文件名全部使用英文，避免打包后 APK 损坏。

## 说明

- 账号、订单、VIP 状态只保存在本机，没有服务器。
- “支付成功”只是本地提示，不核实真实到账。
- 管理员密码在 `main.lua` 里硬编码，仅适合个人/演示使用。
