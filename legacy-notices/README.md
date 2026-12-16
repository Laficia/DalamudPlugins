# 旧订阅的最后一次更新

新用户请直接使用[主库](../MIGRATION.md)。以下版本仅用于向已安装的旧库用户显示迁移说明。卫月按订阅地址与内部名匹配插件，旧库提醒不会发给主库安装的插件。

| 内部名 | 旧功能基线 | 提醒版 |
| --- | --- | --- |
| HuntHelperCN | 1.0.0.44 | 1.0.0.45 |
| RankA helper | 1.0.0.72 | 1.0.0.73 |
| SrankFlag | 1.2.14.12 | 1.2.14.14 |
| PartyFinderScheduleCN | 0.0.24.0 | 0.0.24.1 |
| LuckyStarMOGAI | 0.0.0.16 | 0.0.0.17 |
| HuntModelSwapCN | 0.1.0.25 | 0.1.0.26 |

以上版本与主库的正式版本分开管理。维护主库时应避开同一内部名已用于迁移的版本号。旧的 HuntHelperCN 1.0.0.72 提示版不参与本次更新。

[LegacyNotice.cs](LegacyNotice.cs) 编译进旧库的最后一次更新。各插件在初始化后注册提示，卸载时解除注册。登录后按安装来源判断，多个插件合并到同一个提示窗口。它仅在点击复制时写入剪贴板，不改订阅、配置和记录。HuntHelperCN 检测到 RankA helper 已运行时仅显示提示，避免重复注册命令。

[发布附件和校验值](https://github.com/Laficia/DalamudPlugins/releases/tag/legacy-notice-20261216)包含 LuckyStarMOGAI 提醒版的对应源码及原授权文件。
