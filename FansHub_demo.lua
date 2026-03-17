-- FansHub demo usage
-- Pakai sebagai LocalScript / test script setelah FansHub.lua dijadikan ModuleScript.

local FansHub = require(script.Parent:WaitForChild("FansHub"))

local hub = FansHub.new()
local window = hub:CreateWindow({
    Title = "FansHub",
    Subtitle = "Versi GUI pribadi",
    FloatText = "FH",
    AccentColor = Color3.fromRGB(126, 96, 255),
})

local dashboard = window:AddTab("Dashboard")
local tools = window:AddTab("Tools")
local settings = window:AddTab("Settings")

local overview = dashboard:AddSection("Overview")
overview:AddParagraph(
    "Selamat datang",
    "Ini adalah template FansHub yang bisa Anda sambungkan ke fungsi script Anda sendiri."
)

overview:AddButton("Tes Notifikasi", function()
    window:Notify("FansHub", "Notifikasi berhasil tampil.", 3, "success")
end)

local automation = tools:AddSection("Automation")
local autoFarm = automation:AddToggle("Auto Feature", false, function(state)
    print("Auto Feature:", state)
end)

automation:AddSlider("Speed", 0, 100, 20, function(value)
    print("Speed:", value)
end, {Step = 5})

automation:AddDropdown("Mode", {"Safe", "Balanced", "Fast"}, "Safe", function(value)
    print("Mode dipilih:", value)
end)

automation:AddTextBox("Target", "Masukkan nama target...", function(text)
    print("Target:", text)
end)

local uiSection = settings:AddSection("UI")
uiSection:AddButton("Buka Modal", function()
    window:ShowModal("FansHub", "Ini contoh modal untuk konfirmasi atau info.", {
        {Text = "Tutup", Color = Color3.fromRGB(126, 96, 255)}
    })
end)

uiSection:AddButton("Toggle Auto via API", function()
    autoFarm.Set(not autoFarm.Get())
end)
