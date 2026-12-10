# Laficia DalamudPlugins

《最终幻想 XIV》国服（API 15）卫月第三方插件统一订阅库。

## 订阅地址

在国服 XIVLauncherCN 的「卫月设置 → 第三方插件库」添加以下地址并刷新：

```text
https://raw.githubusercontent.com/Laficia/DalamudPlugins/main/pluginmaster.json
```

> 兼容说明：此前添加的旧订阅地址（`RankA-helper/main/pluginmaster.json`、`HuntHelperCN/main/pluginmaster.json`、`MagicBucket/main/repo.json`、`HuntModelSwapCN/main/pluginmaster.json`）会保持最新同步，老用户无需立即手动修改；新配置建议直接使用本统一地址。

## 包含插件

| 插件名称 | InternalName | 当前版本 | 入口命令 | 简介与说明 | 独立维护分支 |
| --- | --- | --- | --- | --- | --- |
| **RankA helper** | `RankA helper` | `1.0.0.54` | `/hht` `/hhs` `/hh` | 国服 A/S 狩猎车、原生窗口、Sonar 同步与 DR 巡航 · [源码与说明](https://github.com/Laficia/RankA-helper) | [`plugin/ranka-helper`](https://github.com/Laficia/DalamudPlugins/tree/plugin/ranka-helper) |
| **魔法水桶** | `SrankFlag` | `1.2.14.10` | `/水桶` `/srankflag` | 四大区 S 怪开闸监控、条件订阅与倒计时 · [源码与说明](https://github.com/Laficia/MagicBucket) | [`plugin/magicbucket`](https://github.com/Laficia/DalamudPlugins/tree/plugin/magicbucket) |
| **Party Finder** | `PartyFinderScheduleCN` | `0.0.19.0` | `/zm` | 招募助手与排班面板 · [发布与说明](https://github.com/Laficia/RankA-helper) | [`plugin/partyfinder`](https://github.com/Laficia/DalamudPlugins/tree/plugin/partyfinder) |
| **LuckyStarMOGAI** | `LuckyStarMOGAI` | `0.0.0.14` | `/luckystar` | 原版六项农怪、红玉海三洞循环、S 怪停机与 B 级狩猎巡航 · [源码与说明](https://github.com/Laficia/RankA-helper/blob/source/LuckyStarMOGAI/README.md) | [`plugin/luckystarmogai`](https://github.com/Laficia/DalamudPlugins/tree/plugin/luckystarmogai) |
| **狩猎模型替换** | `HuntModelSwapCN` | `0.1.0.25` | `/hms` | 本地狩猎外观、头标、体型与技能演示 · [源码与说明](https://github.com/Laficia/HuntModelSwapCN) | [`plugin/huntmodelswap`](https://github.com/Laficia/DalamudPlugins/tree/plugin/huntmodelswap) |

## 分支说明

- `main`：正式版总订阅分支，卫月请使用此分支的 `pluginmaster.json`。
- `testing`：测试通道分支（`https://raw.githubusercontent.com/Laficia/DalamudPlugins/testing/pluginmaster.json`），用于新版本公测验证。
- `plugin/ranka-helper`、`plugin/magicbucket`、`plugin/partyfinder`、`plugin/luckystarmogai`、`plugin/huntmodelswap`：各插件独立维护分支，仅保留对应插件的单条清单、单插件订阅文件与版本记录，互不干扰。
- `rollback/`：历史订阅回退快照。

## 同步脚本

更新 `plugins/<InternalName>/manifest.json` 后，可运行 `scripts/Sync-Feeds.ps1` 重新聚合总清单，并同步至 `Laficia/DalamudPlugins`（`main` / `testing` / 对应 `plugin/*` 分支）以及旧订阅兼容镜像仓库。
