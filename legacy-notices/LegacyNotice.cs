#nullable enable
using System;
using System.Collections.Generic;
using System.Numerics;
using Dalamud.Bindings.ImGui;
using Dalamud.Interface.Utility;
using Dalamud.Plugin;
using Dalamud.Plugin.Services;

namespace LaficiaRepoNotice;

// Compiled into the final updates of retired subscriptions only.
// Share strings/booleans, never plugin objects, across Dalamud load contexts.
internal sealed class LegacyNotice : IDisposable
{
    internal const string Feed = "https://raw.githubusercontent.com/Laficia/DalamudPlugins/main/pluginmaster.json";
    private const string Prefix = "Laficia.LegacyFeeds.202612.";
    private static readonly (string Id, string Label)[] Labels =
    {
        ("HuntHelperCN", "HuntHelperCN"),
        ("RankA helper", "RankA/S Helper"),
        ("SrankFlag", "魔法水桶"),
        ("PartyFinderScheduleCN", "Party Finder"),
        ("LuckyStarMOGAI", "LuckyStarMOGAI"),
        ("HuntModelSwapCN", "狩猎模型替换")
    };

    private readonly IDalamudPluginInterface plugin;
    private readonly IClientState client;
    private readonly string token = Guid.NewGuid().ToString("N");
    private readonly string registration;
    private bool listening;
    private bool visible = true;
    private string feedback = "";

    internal static bool IsLegacySource(string? url, bool dev) =>
        !dev && Uri.TryCreate(url?.Trim(), UriKind.Absolute, out var address) &&
        (address.Scheme == Uri.UriSchemeHttps || address.Scheme == Uri.UriSchemeHttp) &&
        !string.Equals(url!.Trim(), Feed, StringComparison.Ordinal);

    internal static bool NewHelperActive(IDalamudPluginInterface plugin)
    {
        foreach (var other in plugin.InstalledPlugins)
            if (other.InternalName == "RankA helper" && other.IsLoaded) return true;
        return false;
    }

    internal LegacyNotice(IDalamudPluginInterface plugin, IClientState client)
    {
        this.plugin = plugin;
        this.client = client;
        registration = Prefix + plugin.InternalName;
        if (!IsLegacySource(plugin.SourceRepository, plugin.IsDev) || Dismissed) return;
        AppDomain.CurrentDomain.SetData(registration, token);
        listening = true;
        plugin.UiBuilder.Draw += Draw;
    }

    private static bool Dismissed => AppDomain.CurrentDomain.GetData(Prefix + "Closed") is true;

    private void Draw()
    {
        if (Dismissed) { Dispose(); return; }
        if (!client.IsLoggedIn) return;
        var viewport = ImGui.GetMainViewport();
        var width = Math.Min(490 * ImGuiHelpers.GlobalScale, viewport.WorkSize.X * .94f);
        if (width <= 0 || viewport.WorkSize.Y <= 0) return;
        // Draw callbacks run sequentially on the UI thread.
        var session = AppDomain.CurrentDomain;
        if (session.GetData(Prefix + "Owner") is string owner && owner != token) return;
        session.SetData(Prefix + "Owner", token);
        ImGui.SetNextWindowPos(viewport.WorkPos + viewport.WorkSize * .5f, ImGuiCond.Appearing, new Vector2(.5f));
        ImGui.SetNextWindowSize(new Vector2(width, 0), ImGuiCond.Always);
        ImGui.SetNextWindowSizeConstraints(Vector2.Zero, new Vector2(width, viewport.WorkSize.Y * .92f));
        const ImGuiWindowFlags flags = ImGuiWindowFlags.NoSavedSettings | ImGuiWindowFlags.NoCollapse |
            ImGuiWindowFlags.NoResize | ImGuiWindowFlags.AlwaysAutoResize;
        var draw = ImGui.Begin("插件库已迁移###LaficiaLegacySource", ref visible, flags);
        try
        {
            if (!draw || !visible) return;
            var names = new List<string>();
            foreach (var (id, label) in Labels)
                if (session.GetData(Prefix + id) is string) names.Add(label);
            ImGui.TextWrapped("旧库插件  " + string.Join("、", names));
            ImGui.Separator();
            ImGui.TextWrapped("旧库已停更。请更换主库，才能继续接收更新。");
            ImGui.TextWrapped("1. 复制地址，在卫月「第三方插件库」添加主库并刷新。");
            ImGui.TextWrapped("2. 确认主库加载成功，停用旧库，备份配置和记录。");
            ImGui.TextWrapped("3. 保留配置，卸载旧来源的插件。确认已移除后，再从主库安装。");
            if (session.GetData(Prefix + "HuntHelperCN") is string)
                ImGui.TextWrapped("HuntHelperCN 请换装 RankA/S Helper，勿同时启用。");
            ImGui.Separator();
            if (ImGui.Button("复制主库地址"))
            {
                try { ImGui.SetClipboardText(Feed); feedback = "已复制主库地址"; }
                catch (Exception) { feedback = "复制失败，请在卫月旧库条目中查看主库地址。"; }
            }
            var style = ImGui.GetStyle();
            var right = ImGui.GetItemRectMax().X + style.ItemSpacing.X + ImGui.CalcTextSize("知道了").X + 2*style.FramePadding.X;
            if (right <= ImGui.GetCursorScreenPos().X + ImGui.GetContentRegionAvail().X) ImGui.SameLine();
            if (ImGui.Button("知道了")) visible = false;
            if (feedback.Length > 0) ImGui.TextWrapped(feedback);
        }
        finally
        {
            ImGui.End();
            if (!visible)
            {
                session.SetData(Prefix + "Closed", true);
                Dispose();
            }
        }
    }

    public void Dispose()
    {
        if (!listening) return;
        listening = false;
        plugin.UiBuilder.Draw -= Draw;
        var session = AppDomain.CurrentDomain;
        if (session.GetData(registration) as string == token) session.SetData(registration, null);
        if (session.GetData(Prefix + "Owner") as string == token) session.SetData(Prefix + "Owner", null);
    }
}
