# Laficia DalamudPlugins

《最终幻想 XIV》国服（API 15）卫月第三方插件统一订阅库。

## 订阅地址

在国服 XIVLauncherCN 的「卫月设置 → 第三方插件库」添加以下地址并刷新：

```text
https://raw.githubusercontent.com/Laficia/DalamudPlugins/main/pluginmaster.json
```

旧版合集、单插件订阅和旧测试订阅已停止更新。已装插件可继续使用，后续更新只在上面的地址提供。[查看迁移步骤](MIGRATION.md)

## 包含插件

| 插件名称 | 内部名 | 当前版本 | 入口命令 | 简介与说明 |
| --- | --- | --- | --- | --- |
| **RankA/S Helper** | `RankA helper` | `1.0.0.75` | `/hht` `/hhs` `/hh` | 跨服自动找A怪，S车一键报点 · [源码与说明](https://github.com/Laficia/RankA-helper) |
| **魔法水桶** | `SrankFlag` | `1.2.14.12` | `/水桶` `/srankflag` | 四大区 S 怪开闸监控、条件订阅与倒计时 · [源码与说明](https://github.com/Laficia/MagicBucket) |
| **Party Finder** | `PartyFinderScheduleCN` | `0.0.24.0` | `/zm` | 招募助手与排班面板 · [发布与说明](https://github.com/Laficia/RankA-helper) |
| **LuckyStarMOGAI** | `LuckyStarMOGAI` | `0.0.0.16` | `/luckystar` | 原版六项农怪、红玉海三洞循环、S 怪停机与 B 级狩猎巡航 · [源码与说明](https://github.com/Laficia/RankA-helper/blob/source/LuckyStarMOGAI/README.md) |
| **狩猎模型替换** | `HuntModelSwapCN` | `0.1.0.25` | `/hms` | 本地狩猎外观、头标、体型与技能演示 · [源码与说明](https://github.com/Laficia/HuntModelSwapCN) |

## 维护订阅

正式订阅只使用 `main/pluginmaster.json`。历史回退快照用于临时恢复，不能代替正式订阅。

1. 在主库最新的 `main` 分支更新相应的 `plugins/<目录>/manifest.json`，每个文件只放一款插件的对象。核对新版本的附件可以公开下载。
2. 运行 `pwsh -File scripts/Sync-Feeds.ps1 -NoPush` 预览合并结果，使用 `-Check` 检查清单一致性。
3. 运行 `pwsh -File scripts/Sync-Feeds.ps1` 提交并推送正式清单。脚本只更新主库的清单文件。旧地址上的迁移提示独立保留。
