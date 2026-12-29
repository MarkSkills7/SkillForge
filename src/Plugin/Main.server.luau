-- Toolbar button and dock window. Everything inside the window is in App.
if game:GetService("RunService"):IsRunning() then
	return
end

local toolbar = plugin:CreateToolbar("SkillForge")
local toggle = toolbar:CreateButton("SkillForgeToggle", "Icons, UI, pets and maps", "", "SkillForge")
toggle.ClickableWhenViewportHidden = true

local widget = plugin:CreateDockWidgetPluginGui("SkillForgeWidget", DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Left, false, false, 400, 640, 330, 300))
widget.Name = "SkillForgeWidget"
widget.Title = "SkillForge"
toggle.Click:Connect(function()
	widget.Enabled = not widget.Enabled
end)
widget:GetPropertyChangedSignal("Enabled"):Connect(function()
	toggle:SetActive(widget.Enabled)
end)
toggle:SetActive(widget.Enabled)

require(script.Parent.App)(plugin, widget)