using System;
using System.Numerics;
using Dalamud.Bindings.ImGui;
using Dalamud.Interface.Utility;
using Dalamud.Plugin;
using Dalamud.Plugin.Services;

namespace LaficiaRepoNotice;

// Optional help window. This ID never replaces a gameplay plugin.
public sealed class Plugin : IDalamudPlugin
{
    internal const string Feed = "https://raw.githubusercontent.com/Laficia/DalamudPlugins/main/pluginmaster.json";
    private readonly IDalamudPluginInterface plugin;
    private readonly IClientState client;
    private bool visible = true;
    private bool requested;
    private string feedback = "";

    public Plugin(IDalamudPluginInterface plugin, IClientState client)
    {
        this.plugin = plugin;
        this.client = client;
        plugin.UiBuilder.OpenMainUi += Open;
        plugin.UiBuilder.OpenConfigUi += Open;
        plugin.UiBuilder.Draw += Draw;
    }

    private void Open()
    {
        feedback = "";
        visible = requested = true;
    }

    private void Draw()
    {
        if (!visible || (!requested && !client.IsLoggedIn)) return;
        var viewport = ImGui.GetMainViewport();
        var width = Math.Min(470 * ImGuiHelpers.GlobalScale, viewport.WorkSize.X * .93f);
        if (width <= 0 || viewport.WorkSize.Y <= 0) return;
        ImGui.SetNextWindowPos(viewport.WorkPos + viewport.WorkSize * .5f, ImGuiCond.Appearing, new Vector2(.5f));
        ImGui.SetNextWindowSize(new Vector2(width, 0), ImGuiCond.Always);
        ImGui.SetNextWindowSizeConstraints(Vector2.Zero, new Vector2(width, viewport.WorkSize.Y * .92f));
        const ImGuiWindowFlags flags = ImGuiWindowFlags.NoSavedSettings | ImGuiWindowFlags.NoCollapse |
            ImGuiWindowFlags.NoResize | ImGuiWindowFlags.AlwaysAutoResize;
        var draw = ImGui.Begin("旧库已停更，请迁移到主库###LaficiaRepoNotice", ref visible, flags);
        try
        {
            if (!draw || !visible) return;
            ImGui.TextWrapped("现有插件可以继续使用，后续更新只在主库发布。");
            ImGui.Separator();
            ImGui.TextWrapped("1. 复制主库地址，打开卫月设置的「第三方插件库」。");
            ImGui.TextWrapped("2. 添加并刷新主库，确认加载成功后停用旧地址。");
            ImGui.TextWrapped("3. 如插件仍绑定旧库，请先备份并保留配置，再从主库重装该插件。");
            ImGui.Separator();
            ImGui.TextWrapped("已经使用主库的玩家无需操作。可随时卸载本提示。");
            if (ImGui.Button("复制订阅地址"))
            {
                try { ImGui.SetClipboardText(Feed); feedback = "已复制主库地址"; }
                catch (Exception) { feedback = "剪贴板不可用，请稍后重试。"; }
            }
            var style = ImGui.GetStyle();
            var right = ImGui.GetItemRectMax().X + style.ItemSpacing.X + ImGui.CalcTextSize("知道了").X + 2*style.FramePadding.X;
            if (right <= ImGui.GetCursorScreenPos().X + ImGui.GetContentRegionAvail().X) ImGui.SameLine();
            if (ImGui.Button("知道了")) visible = false;
            if (feedback.Length != 0) ImGui.TextWrapped(feedback);
        }
        finally { ImGui.End(); }
    }

    public void Dispose()
    {
        plugin.UiBuilder.Draw -= Draw;
        plugin.UiBuilder.OpenConfigUi -= Open;
        plugin.UiBuilder.OpenMainUi -= Open;
        visible = false;
    }
}
