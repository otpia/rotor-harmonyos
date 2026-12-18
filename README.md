# Rotor 身份验证器：HarmonyOS 上架素材

Rotor 身份验证器是一款面向 HarmonyOS 的两步验证工具，支持离线生成验证码、扫码迁移、服务图标、加密备份与可选云同步。本文档提供上架文案与宣传图素材。

## 应用名称

**Rotor 身份验证器**（英文：Rotor Authenticator）。

桌面与商店展示「Rotor 身份验证器」，应用内首页与关于页展示品牌名 Rotor。

## 一句话简介

**离线两步验证，扫码迁移与云同步**

共 15 个字符，含标点；商店字段上限为 17 个字符。

## 应用介绍

以下内容可粘贴到 AppGallery Connect：

```text
Rotor 身份验证器是一款面向 HarmonyOS 的两步验证工具。将网站或 App 提供的验证器账号添加到 Rotor，即可离线生成动态验证码，登录时点按复制使用。

- 离线取码：支持基于时间的 TOTP 和基于计数器的 HOTP。验证码大字号显示，点按即可复制；TOTP 圆环提示剩余时间，临近过期时变色提醒。
- 扫码迁移：扫描二维码、识别相册二维码，或手动输入设置密钥。支持 Google 身份验证器导出的迁移二维码，一次导入其中的多个账号，重复账号自动跳过。
- 服务图标：按账号名称自动匹配图标，也可搜索内置图标，或从图库选择图片作为自定义图标。
- 加密备份：选择账号并设置密码，导出 AES-256 加密的 .rotorbak 文件。换机后导入文件、输入密码即可恢复，重复账号自动跳过。
- 可选云同步：通过华为云空间，在登录同一华为账号的 HarmonyOS 设备间同步账号与密钥。需同时开启应用内与系统云空间中的 Rotor 同步开关。图库图标仅保存在本机。
- 账号整理：按名称和描述搜索，长按拖动排序，左滑编辑与删除，支持账号去重、批量删除和导出。
- 原生界面：底部悬浮栏集中提供搜索、添加与更多操作，深浅色模式跟随系统。折叠屏展开后，账号列表可分多列显示。

适用于支持 TOTP 或 HOTP 标准的两步验证服务（2FA）。可设置 15、30、60 秒周期，6 位或 8 位验证码，以及 SHA1、SHA256、SHA512 算法；参数需与对应服务一致。
```

## 2.1.0 版本特性

```text
- 在「更多」中选择「账号去重」，可查看重复账号数量，确认后合并。HOTP 账号保留最大计数值。
- 手动添加、扫码和导入备份时自动查重，跳过已有账号。
- 首次打开且本机没有账号时，可选择从华为云空间同步。云同步会自动合并重复账号，删除操作会同步到其他设备。
- 适配折叠屏，账号列表随屏幕宽度显示一至三列，编辑页和弹窗布局随屏幕调整。
```

## 文案依据

检索日期：2026 年 9 月 25 日。文案以当前代码和商店字段为准，竞品资料用于比较用户关注的功能。

| 官方资料 | 用户关注点 | Rotor 的对应表述 |
| --- | --- | --- |
| [Google 身份验证器](https://play.google.com/store/apps/details?hl=zh&id=com.google.android.apps.authenticator2) | 离线生成、扫码添加、二维码迁移。 | 首句说明使用场景，迁移注明支持 Google 身份验证器导出的二维码。 |
| [2FAS Auth](https://2fas.com/auth/) | 离线使用、备份与恢复。 | 区分离线取码、密码加密文件备份与可选云同步。 |
| [Ente Auth](https://ente.com/auth/) | 多设备访问、图标与账号查找。 | 明确同步范围为同一华为账号的 HarmonyOS 设备，说明图标与搜索能力。 |
| [Aegis](https://getaegis.app/) | 加密备份、图标与账号管理。 | 用具体操作描述备份恢复和账号整理。 |
| [华为应用提交指南](https://developer.huawei.com/consumer/cn/app/submit/) | 应用资料、素材和发布包。 | 介绍、版本特性、宣传图与发布包保持一致；草稿保存与提交审核分别操作。 |

简介突出「两步验证、离线、迁移、云同步」，名称保留「Rotor 身份验证器」。加密强度仅用于描述文件备份，云同步说明实际通道和设备范围。

## 宣传图

素材位于 [assets/store-v2](assets/store-v2/)，按下表顺序展示。

| 顺序 | 主题 | 主标题 | PNG 成图 | SVG 源文件 |
| --- | --- | --- | --- | --- |
| 1 | 离线取码 | 两步验证，离线也能取码。 | [01-hero.png](assets/store-v2/01-hero.png) | [01-hero.svg](assets/store-v2/01-hero.svg) |
| 2 | 验证码列表 | 验证码，点一下就复制。 | [02-codes.png](assets/store-v2/02-codes.png) | [02-codes.svg](assets/store-v2/02-codes.svg) |
| 3 | 扫码与迁移 | 扫码添加，批量迁移。 | [03-scan.png](assets/store-v2/03-scan.png) | [03-scan.svg](assets/store-v2/03-scan.svg) |
| 4 | 加密备份 | 加密备份，换机可恢复。 | [04-backup.png](assets/store-v2/04-backup.png) | [04-backup.svg](assets/store-v2/04-backup.svg) |
| 5 | 可选云同步 | 你的账号，多设备同步。 | [05-sync.png](assets/store-v2/05-sync.png) | [05-sync.svg](assets/store-v2/05-sync.svg) |

![Rotor 宣传图总览](assets/store-v2/overview.png)

### 素材规格

- 尺寸：`1080 x 1920 px`，比例为 `9:16`。
- 成图：5 张 PNG，单张小于 `1 MiB`。
- 源文件：5 张自包含 SVG，插画与品牌图标内嵌，无需加载外部图片。
- 可编辑内容：标题、说明、验证码、卡片、按钮、倒计时环与二维码示意均为独立矢量元素。
- 立体插画：使用内置 `image_gen` 生成，作为位图内嵌于 SVG；原图保存在 [artwork](assets/store-v2/artwork/)。
- 字体：正文与标题使用 `HarmonyOS Sans SC`，验证码使用 `HarmonyOS Sans Condensed`；SVG 保留文本节点，编辑环境需安装对应字体。
- 配色：品牌蓝 `#0A59F7`、浅蓝白背景、深蓝标题；应用界面示意使用浅灰背景与白色卡片。
- 展示内容：界面示意按当前组件结构绘制，底部包含「搜索、添加、更多」悬浮栏。账号、验证码与二维码均为示例，素材属于功能宣传图。

### 编辑与导出

修改 [build.mjs](assets/store-v2/build.mjs) 中的文案或排版后，在项目根目录执行：

```bash
node assets/store-v2/build.mjs
```

脚本使用 `rsvg-convert` 导出 PNG，使用 ImageMagick 生成总览图；运行环境需有 Node.js、librsvg、ImageMagick 与上述字体。输入为 `artwork/` 中的插画和应用内品牌图标，输出为同目录的 5 组 SVG、PNG 及 `overview.png`。

直接编辑 SVG 后，可单独导出对应 PNG：

```bash
rsvg-convert -w 1080 -h 1920 assets/store-v2/01-hero.svg -o assets/store-v2/01-hero.png
```

生成脚本以脚本中的文案和排版为准。全部插画的提示词见 [PROMPTS.md](assets/store-v2/PROMPTS.md)。

## 权限与数据说明

### 系统权限

应用声明 2 项系统权限，均为系统授予类型。

| 权限 | 用途 |
| --- | --- |
| `ohos.permission.GET_NETWORK_INFO` | 开启云同步后监听网络状态，显示同步连接状态，网络恢复后触发同步。 |
| `ohos.permission.VIBRATE` | 长按拖动账号卡片时播放触感反馈。 |

扫码使用 Scan Kit 默认界面，备份导入导出使用系统文件选择器，从图库选择图标使用系统图库选择器。应用未声明 `CAMERA`、`INTERNET`、`READ_MEDIA`、`WRITE_MEDIA` 权限。

### 存储与同步

首次打开应用时，如果本机没有账号且未设置过云同步，Rotor 会询问是否从云端同步账号。点「立即同步」会开启双向同步，系统云空间中也需打开 Rotor 的同步开关。点「稍后」则不再提示，仍可从「更多」进入「云同步」开启。

手动添加、扫码和导入备份会跳过已有账号。密钥、类型、算法、位数相同且 TOTP 周期一致的账号视为重复，密钥的大小写、空白、连字符和末尾的填充符不影响判断。没有有效密钥的记录不参与合并。

「更多」中的「账号去重」会显示待删除的重复账号数量，确认后合并。云同步会自动合并重复账号，并将删除操作同步到其他设备。合并时保留本机最先添加的账号名称、描述、图标和排序，HOTP 取最大计数值。

- 本机存储：账号名称、描述、密钥和算法参数位于应用沙箱内的关系型数据库 `rotor.db`，安全等级为 `S3`。
- 云同步：开启后经华为云空间同步，`secret`、`name`、`note` 为云侧加密字段。关闭同步后，本机数据保留，已同步的云端数据可在系统云空间中管理或删除。
- 自定义图标：从图库选择的图标缩小后保存在应用沙箱的 `files/issuer_icons` 目录，只保存在本机。开启云同步后，账号的图标选择随账号同步，其他设备上没有该图片时按名称自动识别。
- 文件备份：`.rotorbak` 文件采用密码加密，保存到用户通过系统文件选择器指定的位置。
- 系统备份：`EntryBackupAbility` 为非导出的备份扩展，`allowToBackupRestore` 为 `true`，应用数据可随系统备份恢复或换机通道迁移。

## 开源许可

- 本项目以 GPL-3.0 许可开源，全文见 `LICENSE`。
- 服务图标与匹配规则来自 [2FAS Auth](https://github.com/twofas/2fas-android)（GPL-3.0）。百度智能云、火山引擎、七牛云图标来自 [thesvg](https://github.com/glincker/thesvg)（MIT），Gitee、1Panel 图标来自 thesvg（CC0）。各品牌标志归其所有者。
- 图标资源与匹配数据由 `scripts/gen_issuer_icons.py` 生成，更新时运行 `uv run scripts/gen_issuer_icons.py`。
