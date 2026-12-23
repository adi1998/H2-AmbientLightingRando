local roomCache = {}
local biomeCache = {}

function mod.ClearCache()
    roomCache = {}
    biomeCache = {}
end

local base_address = rom.memory.get_module_base_address()
local sgg_world_ptr_ptr = base_address:add(0x4DCC1B0)

function SetMapAmbientLight(vector)
    vector = vector or {}
    local sgg_world_ptr = sgg_world_ptr_ptr:deref()
    local map_ptr = sgg_world_ptr:add(0x80)
    local ambient_light_ptr = map_ptr:add(0x10)
    for i = 1, 3 do
        local value = ambient_light_ptr:add((i-1) * 4):get_float()
        ambient_light_ptr:add((i-1) * 4):set_float(vector[i] or value)
    end
end

function GetMapAmbientLight()
    local vector = {}
    local sgg_world_ptr = sgg_world_ptr_ptr:deref()
    local map_ptr = sgg_world_ptr:add(0x80)
    local ambient_light_ptr = map_ptr:add(0x10)
    for i = 1, 3 do
        vector[i] = ambient_light_ptr:add((i-1) * 4):get_float()
    end
    return vector
end

function ResetMapAmbientLight()
    local vector = {}
    local sgg_world_ptr = sgg_world_ptr_ptr:deref()
    local map_ptr = sgg_world_ptr:add(0x80)
    local map_data_ptr = map_ptr:add(0x20):deref()
    local ambient_light_data_ptr = map_data_ptr:add(0x30):add(0x40) -- mapData->mDef.mAmbientLightColor
    for i = 1, 3 do
        vector[i] = ambient_light_data_ptr:add((i-1) * 4):get_float()
    end
    SetMapAmbientLight(vector)
end

rom.gui.add_imgui(function ()
    if rom.ImGui.Begin("Ambient Light Control") then
        DrawMenu()
        rom.ImGui.End()
    end
end)

local vector = {0.5, 0.5, 0.5}

function mod.GetRandomHue()
    if config.random_each == 1 then
        local currentRoomName = modutil.mod.Path.Get("CurrentRun.CurrentRoom.Name") or "UnknownRoom"
        roomCache[currentRoomName] = roomCache[currentRoomName] or math.random()
        return roomCache[currentRoomName]
    end
    if config.random_each == 2 then
        local currentRoomSet = modutil.mod.Path.Get("CurrentRun.CurrentRoom.RoomSetName") or "UnknownRoomSet"
        biomeCache[currentRoomSet] = biomeCache[currentRoomSet] or math.random()
        return biomeCache[currentRoomSet]
    end
end

function mod.ApplyRandomHue()
    if config.enabled then
        vector = GetMapAmbientLight()
        local h,s,v = rom.ImGui.ColorConvertRGBtoHSV(table.unpack(vector))
        h = mod.GetRandomHue()
        s = config.saturation
        vector = table.pack(rom.ImGui.ColorConvertHSVtoRGB(h,s,v))
        SetMapAmbientLight(vector)
    end
end

game.OnAnyLoad({
    function ()
        table.insert(mod.OnRenderOnce, {mod.ApplyRandomHue})
    end
})

mod.OnRenderOnce = {}
rom.gui.add_always_draw_imgui(function ()
    if not game.IsEmpty(mod.OnRenderOnce) then
        for key, value in pairs(mod.OnRenderOnce) do
            local func, arg1, arg2, arg3 = table.unpack(value)
            func(arg1, arg2, arg3)
        end
        mod.OnRenderOnce = {}
    end
end)

function DrawMenu()
    local value, selected = rom.ImGui.Checkbox("Enabled", config.enabled)
    if selected then
        config.enabled = value
        if not value then
            ResetMapAmbientLight()
        else
            mod.ApplyRandomHue()
        end
    end
    value, selected = rom.ImGui.SliderFloat("Saturation", config.saturation, 0, 1)
    if selected then
        config.saturation = value
        mod.ApplyRandomHue()
    end
    rom.ImGui.Text("Random color every:")
    value, selected = rom.ImGui.SliderInt("###randomconfig", config.random_each, 1, 2, (config.random_each == 1 and "Room") or "Region")
    if selected then
        print(value)
        config.random_each = value
        mod.ApplyRandomHue()
    end
    selected = rom.ImGui.Button("Reroll")
    if selected then
        config.enabled = true
        mod.ClearCache()
        mod.ApplyRandomHue()
    end
end