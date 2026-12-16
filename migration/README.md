# 旧订阅迁移提示

旧地址保留可搜索的换源说明。展开条目即可查看地址，[迁移步骤](../MIGRATION.md)也可直接在浏览器阅读。已安装的旧库插件另有一次保留功能的[迁移提醒更新](../legacy-notices/README.md)。

卫月仍会显示安装按钮。如玩家主动安装，独立的 `LaficiaRepoNotice` 仅提供说明和复制地址。它不注册游戏命令、不修改订阅或配置，不会覆盖五款正常插件或 HuntHelperCN。可以直接卸载。

在已安装国服卫月 API 15 的 Windows 环境下，从本目录运行 `dotnet build LaficiaRepoNotice.csproj -c Release`。只将提示包用于已停更的订阅。统一主库始终只发布正常插件。
