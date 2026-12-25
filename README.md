# Laficia 卫月插件库

《最终幻想 XIV》国服（API 15）卫月第三方插件唯一主订阅库。

## 订阅地址

在国服 XIVLauncherCN 的「卫月设置 → 第三方插件库」添加下面这个地址，保存并刷新即可：

```text
https://raw.githubusercontent.com/Laficia/DalamudPlugins/main/pluginmaster.json
```

若仅需订阅 **S车助手**（纯绿色无自动化独立版，不显示主库内其他插件），可使用独立单插件库链：

```text
https://raw.githubusercontent.com/Laficia/DalamudPlugins/main/STrainHelper.json
```

> 此前使用的旧版合集与各独立源码仓地址已停更，仅保留换源提示。老用户换源请查看 [换源说明](MIGRATION.md)。

## 插件列表

<!-- PLUGIN_TABLE_START -->
| 插件名称 | 版本 | 打开命令 | 简介 | 独立源码仓库 |
| --- | --- | --- | --- | --- |
| **RankA/S Helper** | `1.0.0.98` | `/hht` `/hhs` `/hh` | 国服 A/S 怪狩猎车、报点宏与 Sonar/雀巢同步 | [Laficia/RankAS-Helper](https://github.com/Laficia/RankAS-Helper) |
| **S车助手** | `1.0.0.1` | `/hhs` `/hh` | 纯绿色无自动化 S 怪车头辅助（S 车录制、带车、雷达与点位中心） | [Laficia/STrainHelper](https://github.com/Laficia/STrainHelper) |
| **魔法水桶** | `1.2.14.13` | `/水桶` `/srankflag` | 四大区 S 怪开闸计时、条件提醒、绿点排点图与联机计数 | [Laficia/MagicBucket](https://github.com/Laficia/MagicBucket) |
| **Party Finder** | `0.0.27.0` | `/zm` | 定时排班招募、自动续期、预设草稿与屏蔽词检查 | [Laficia/PartyFinderScheduleCN](https://github.com/Laficia/PartyFinderScheduleCN) |
| **LuckyStarMOGAI** | `0.0.0.22` | `/luckystar` | S 怪触发农怪（含红玉海三洞）、进闸查询与 B 怪巡航 | [Laficia/LuckyStarMOGAI](https://github.com/Laficia/LuckyStarMOGAI) |
| **狩猎模型替换** | `0.1.0.25` | `/hms` | 本地替换小怪或木人为狩猎怪外观，支持动作与台词演示 | [Laficia/HuntModelSwapCN](https://github.com/Laficia/HuntModelSwapCN) |
<!-- PLUGIN_TABLE_END -->

## 维护与新插件规范

- **一插件一仓库**：每款插件（含后续新增插件）均独立建立同名 GitHub 仓库存放源码与 Release，根目录只放纯迁移提示，不单独提供可安装订阅。
- **唯一主订阅库**：本仓库只维护 `main` 分支，所有插件的新版本统一更新至 `plugins/<仓库名>/manifest.json`，再运行 `scripts/Sync-Feeds.ps1` 自动校验、重建 `pluginmaster.json`、同步上方表格并仅推送至 `main`。
