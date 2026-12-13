# 换到 Laficia 统一订阅

旧版合集、各插件的独立订阅和原测试订阅已停更。旧库只显示换源说明，**不需要安装提示插件**。原来装好的插件可以继续使用。

## 添加唯一的第三方订阅

```text
https://raw.githubusercontent.com/Laficia/DalamudPlugins/main/pluginmaster.json
```

1. 在国服卫月的「设置 → 插件 → 第三方插件」中添加上面这行地址。请保留卫月自带的官方库。
2. 保存并刷新，确认新库能找到下表中的插件，再停用之前添加的 Laficia 旧订阅。若本来就用上面的地址，可以跳过这一步。
3. 在「已安装」里核对插件来源。**已从主库安装的插件不需要重装**。添加新订阅不会自动替换旧插件的安装来源。
4. 仍绑定旧地址的插件，先备份配置和记录，停用后卸载旧来源的插件。不要选择「删除配置」或「重置」。如卫月提示需要重启，请重启后再从统一订阅安装。最后核对设置和记录，避免同时启用两个副本。

| 统一订阅中的名称 | 内部名 |
| --- | --- |
| RankA/S Helper | `RankA helper` |
| 魔法水桶 | `SrankFlag` |
| Party Finder | `PartyFinderScheduleCN` |
| LuckyStarMOGAI | `LuckyStarMOGAI` |
| 狩猎模型替换 | `HuntModelSwapCN` |

**还在用 HuntHelperCN 的玩家**请先停用旧插件并保留配置，再安装 RankA/S Helper。首次迁移仅补齐缺失文件，已有的新文件优先。安装后用 `/hht` 和 `/hhs` 确认车序、宏和记录。

如果同时添加过多个旧库，可能看到多条相同的迁移说明。停用旧地址后刷新即可。
