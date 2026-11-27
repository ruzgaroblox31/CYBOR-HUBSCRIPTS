getgenv().Edition = "Premium"
local P, RS, UIS, TS = game:GetService("Players"), game:GetService("RunService"), game:GetService("UserInputService"), game:GetService("TweenService")
local VIM = pcall(function() return game:GetService("VirtualInputManager") end) and game:GetService("VirtualInputManager") or nil
local CG = (gethui and gethui()) or game:GetService("CoreGui")
local Cam, LP = workspace.CurrentCamera, P.LocalPlayer
local C3, IN, U2 = Color3.fromRGB, Instance.new, UDim2.new
local isF, rF, wF = isfile or function() return false end, readfile or function() return "" end, writefile or function() end

-- Temizlik ve Yeniden Başlatma Koruması
local cyRuntime = getgenv()
if type(cyRuntime.CYBOR_V7_CONNECTIONS) == "table" then
    for _, c in ipairs(cyRuntime.CYBOR_V7_CONNECTIONS) do pcall(function() c:Disconnect() end) end
end
cyRuntime.CYBOR_V7_CONNECTIONS = {}
local cyToken = {}
cyRuntime.CYBOR_V7_TOKEN = cyToken
cyRuntime.CYBOR_SHIFTLOCK = false
cyRuntime.CYBOR_JUMPING = false

local function cyTrack(c) table.insert(cyRuntime.CYBOR_V7_CONNECTIONS, c) return c end
local function cyActive() return cyRuntime.CYBOR_V7_TOKEN == cyToken end

-- PC MODE Uyarı Ekranı
local function chooseInputMode()
    local p = CG:FindFirstChild("CYBOR_ModeWarning") if p then p:Destroy() end
    local g = IN("ScreenGui", CG)
    g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder = "CYBOR_ModeWarning", true, false, 10000
    
    local f = IN("Frame", g)
    f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), U2(0.5, 0, 0.5, 0), U2(0.88, 0, 0, 245)
    f.BackgroundColor3, f.BackgroundTransparency = C3(12, 12, 18), 0.23
    IN("UISizeConstraint", f).MaxSize = Vector2.new(485, 245)
    IN("UICorner", f).CornerRadius = UDim.new(0, 15)
    IN("UIStroke", f).Color, IN("UIStroke", f).Thickness = C3(255, 30, 60), 2
    
    local function label(t, y, h, s, c)
        local lb = IN("TextLabel", f)
        lb.Position, lb.Size, lb.BackgroundTransparency = U2(0, 12, 0, y), U2(1, -24, 0, h), 1
        lb.Text, lb.TextColor3, lb.TextSize, lb.Font, lb.TextWrapped = t, c, s, Enum.Font.GothamBold, true
        return lb
    end
    label("CYBOR HUB  |  INPUT MODE", 12, 34, 21, C3(255, 45, 70))
    label("PC Mode enables WASD, Jump, Shiftlock, 1-5 inventory slots and mouse controls.", 50, 102, 14, C3(240, 240, 245))
    
    local function btn(txt, pos, col)
        local bt = IN("TextButton", f)
        bt.Position, bt.Size = pos, U2(0.47, 0, 0, 49)
        bt.BackgroundColor3, bt.BackgroundTransparency, bt.TextColor3 = col, 0.16, C3(255, 255, 255)
        bt.Text, bt.TextScaled, bt.Font = txt, true, Enum.Font.GothamBold
        IN("UICorner", bt).CornerRadius = UDim.new(0, 9)
        return bt
    end
    
    local pc = btn("Continue (PC Mode)", U2(0.02, 0, 1, -67), C3(185, 28, 52))
    local mo = btn("Continue Mobile Mode (⚠)", U2(0.51, 0, 1, -67), C3(58, 58, 65))
    
    local d = IN("BindableEvent")
    pc.MouseButton1Click:Connect(function() d:Fire(true) end)
    mo.MouseButton1Click:Connect(function() d:Fire(false) end)
    local res = d.Event:Wait()
    d:Destroy() g:Destroy()
    return res
end
local PC_MODE = chooseInputMode()
getgenv().CYBOR_PC_MODE = PC_MODE

-- Sanal Klavye ve Mouse Motoru
local keyMap = {
    W=Enum.KeyCode.W, A=Enum.KeyCode.A, S=Enum.KeyCode.S, D=Enum.KeyCode.D,
    Space=Enum.KeyCode.Space, Shift=Enum.KeyCode.LeftShift, Ctrl=Enum.KeyCode.LeftControl,
    ["1"]=Enum.KeyCode.One, ["2"]=Enum.KeyCode.Two, ["3"]=Enum.KeyCode.Three, ["4"]=Enum.KeyCode.Four, ["5"]=Enum.KeyCode.Five
}
local activeKeys = {}

local function sendVirtualKey(kName, isDown)
    local kc = keyMap[kName] or Enum.KeyCode[kName]
    if not kc or activeKeys[kName] == isDown then return false end
    activeKeys[kName] = isDown
    local ok = false
    if VIM then ok = pcall(function() VIM:SendKeyEvent(isDown, kc, false, game) end) end
    return ok
end

local function sendVirtualClick(x, y)
    y = y + game:GetService("GuiService"):GetGuiInset().Y
    
    local pcGui = CG:FindFirstChild("CYBOR_PC_Controls")
    if pcGui then
        local dot = pcGui:FindFirstChild("TouchClickDot")
        if dot then
            dot.Position = U2(0, x, 0, y)
            dot.Visible = true
            task.delay(0.18, function() if dot then dot.Visible = false end end)
        end
    end
    
    local clicked = false
    if VIM then
        clicked = pcall(function()
            VIM:SendMouseMoveEvent(x, y, game)
            task.wait(0.01)
            VIM:SendMouseButtonEvent(x, y, 0, true, game, 1)
            task.wait(0.02)
            VIM:SendMouseButtonEvent(x, y, 0, false, game, 1)
        end)
    elseif type(mouse1click) == "function" then
        clicked = pcall(function()
            if type(mousemoveabs) == "function" then mousemoveabs(x, y) end
            mouse1click()
        end)
    end
    
    local char = LP.Character
    local tool = char and char:FindFirstChildOfClass("Tool")
    if tool then pcall(function() tool:Activate() end) clicked = true end
    return clicked
end

-- PC Ekran Düzeni ve Dokunmatik Arayüz (Joystick & WASD Düzeltildi)
local function createPCControls(sTab)
    if not PC_MODE then
        sTab:Section({Title="Mobile Mode"})
        sTab:Paragraph({Title="PC Controls Disabled", Desc="Shoot Murder and Ultra Auto Shoot are locked."})
        return
    end
    
    local Http = game:GetService("HttpService")
    local lFile = "CYBOR_PC_LAYOUT.json"
    local old = CG:FindFirstChild("CYBOR_PC_Controls")
    if old then old:Destroy() end
    
    local g = IN("ScreenGui", CG)
    g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder, g.ZIndexBehavior = "CYBOR_PC_Controls", true, false, 95, Enum.ZIndexBehavior.Sibling
    local cols = {default = C3(37,37,46), edit = C3(17,80,240), active = C3(185,28,52)}
    local editMode, mouseClickMode = false, true
    local controls, defaults, moveTouch, moveValue = {}, {}, nil, Vector2.zero
    local editTouch, editControl, editAction, editStartPos, editStartValue = nil, nil, nil, nil, nil
    local pendingMouseTouches = {}
    
    local function inRect(pos, el)
        local o, e = el.AbsolutePosition, el.AbsoluteSize
        return pos.X >= o.X and pos.X <= o.X + e.X and pos.Y >= o.Y and pos.Y <= o.Y + e.Y
    end
    
    local function addControl(name, cap, pos, sz, circ)
        local c = IN("Frame", g)
        c.Name, c.Size, c.Position = name, sz, pos
        c.BackgroundColor3, c.BackgroundTransparency = cols.default, circ and 0.27 or 0.55
        c.Active, c.ZIndex = true, 2
        IN("UICorner", c).CornerRadius = circ and UDim.new(1, 0) or UDim.new(0, 9)
        
        local st = IN("UIStroke", c)
        st.Color, st.Thickness = C3(190, 190, 202), 1.4
        
        local txt = IN("TextLabel", c)
        txt.Name, txt.BackgroundTransparency, txt.Size = "Caption", 1, U2(1,0,1,0)
        txt.Text, txt.TextColor3, txt.TextScaled, txt.Font, txt.ZIndex = cap, C3(255,255,255), true, Enum.Font.GothamBold, 3
        IN("UIPadding", txt).PaddingLeft, IN("UIPadding", txt).PaddingRight = UDim.new(0,5), UDim.new(0,5)
        
        local h = IN("TextButton", c)
        h.Name, h.Size, h.Position = "ResizeHandle", U2(0,19,0,19), U2(1,-19,1,-19)
        h.Text, h.TextScaled, h.TextColor3, h.BackgroundColor3 = "↘", true, C3(255,255,255), C3(40,125,255)
        h.ZIndex, h.Visible = 9, false
        IN("UICorner", h).CornerRadius = UDim.new(0, 4)
        
        controls[name] = {frame = c, stroke = st, resize = h, circular = circ, label = txt}
        defaults[name] = {p = pos, s = sz}
        return c
    end
    
    local stick = addControl("Joystick", "", U2(0, 23, 1, -202), U2(0, 165, 0, 165), true)
    local knob = IN("Frame", stick)
    knob.Name, knob.AnchorPoint, knob.Position, knob.Size = "Thumb", Vector2.new(0.5, 0.5), U2(0.5, 0, 0.5, 0), U2(0.29, 0, 0.29, 0)
    knob.BackgroundColor3, knob.BackgroundTransparency, knob.Active, knob.ZIndex = C3(255, 255, 255), 0.2, false, 4
    IN("UICorner", knob).CornerRadius = UDim.new(1, 0)
    
    local keyLabels = {}
    local function markKey(t, x, y)
        local l = IN("TextLabel", stick)
        l.Name, l.BackgroundTransparency, l.Size, l.Position = "Direction"..t, 1, U2(0.22,0,0.22,0), U2(x,0,y,0)
        l.Text, l.TextColor3, l.Font, l.TextScaled, l.Active, l.ZIndex = t, C3(250,250,255), Enum.Font.GothamBold, true, false, 3
        keyLabels[t] = l
    end
    markKey("W", 0.39, 0.06) markKey("A", 0.05, 0.4) markKey("D", 0.75, 0.4) markKey("S", 0.39, 0.75)
    
    addControl("Shift", "SHIFT", U2(0, 69, 1, -266), U2(0, 78, 0, 44), false)
    addControl("Ctrl", "CTRL", U2(0, 69, 1, -315), U2(0, 78, 0, 44), false)
    
    local slots = {}
    for i=1,5 do slots[i] = addControl("Slot"..i, tostring(i), U2(0.5, -150 + (i-1)*62, 1, -83), U2(0, 56, 0, 56), false) end
    
    addControl("Jump", "JUMP", U2(1, -126, 1, -210), U2(0, 58, 0, 58), true)
    addControl("Mouse", "LMB", U2(1, -126, 1, -143), U2(0, 58, 0, 58), false)
    addControl("WheelUp", "↑", U2(1, -57, 1, -191), U2(0, 42, 0, 43), false)
    addControl("WheelDown", "↓", U2(1, -57, 1, -141), U2(0, 42, 0, 43), false)
    
    local reticle = IN("TextLabel", g)
    reticle.Name, reticle.AnchorPoint, reticle.Position, reticle.Size = "LockedMouseCursor", Vector2.new(0.5, 0.5), U2(0.5,0,0.5,0), U2(0,30,0,30)
    reticle.BackgroundTransparency, reticle.Text, reticle.TextSize, reticle.Font = 1, "+", 30, Enum.Font.GothamBold
    reticle.TextColor3, reticle.TextStrokeTransparency, reticle.Active, reticle.ZIndex, reticle.Visible = C3(255,50,70), 0.2, false, 10, false
    
    local touchDot = IN("Frame", g)
    touchDot.Name, touchDot.AnchorPoint, touchDot.Size = "TouchClickDot", Vector2.new(0.5, 0.5), U2(0,22,0,22)
    touchDot.BackgroundColor3, touchDot.BackgroundTransparency, touchDot.Visible, touchDot.ZIndex = C3(255,35,65), 0.2, false, 20
    IN("UICorner", touchDot).CornerRadius = UDim.new(1, 0)

    local function updateMoveKeys(x, y)
        local w, s_key, a, d = y > 0.25, y < -0.25, x < -0.25, x > 0.25
        sendVirtualKey("W", w) sendVirtualKey("S", s_key) sendVirtualKey("A", a) sendVirtualKey("D", d)
        
        if keyLabels.W then keyLabels.W.TextColor3 = w and C3(255,45,70) or C3(250,250,255) end
        if keyLabels.S then keyLabels.S.TextColor3 = s_key and C3(255,45,70) or C3(250,250,255) end
        if keyLabels.A then keyLabels.A.TextColor3 = a and C3(255,45,70) or C3(250,250,255) end
        if keyLabels.D then keyLabels.D.TextColor3 = d and C3(255,45,70) or C3(250,250,255) end
    end
    
    local function setEditing(val)
        updateMoveKeys(0,0) editMode = val moveTouch, moveValue = nil, Vector2.zero
        editTouch, editControl, editAction = nil, nil, nil knob.Position = U2(0.5,0,0.5,0)
        for id, item in pairs(controls) do
            if id == "Shift" and cyRuntime.CYBOR_SHIFTLOCK and not val then
                item.frame.BackgroundColor3 = cols.active
            else
                item.frame.BackgroundColor3 = val and cols.edit or cols.default
            end
            item.stroke.Color = val and C3(75,170,255) or C3(190,190,202)
            item.resize.Visible = val
        end
    end
    
    local function restoreDefaults()
        for id, def in pairs(defaults) do
            controls[id].frame.Position = def.p
            controls[id].frame.Size = def.s
        end
    end
    
    local function loadLayout()
        if type(readfile) ~= "function" or type(isfile) ~= "function" or not isfile(lFile) then return end
        local ok, data = pcall(function() return Http:JSONDecode(readfile(lFile)) end)
        if ok and type(data) == "table" then
            for id, v in pairs(data) do
                if controls[id] and type(v) == "table" and #v == 8 then
                    controls[id].frame.Position = U2(v[1], v[2], v[3], v[4])
                    controls[id].frame.Size = U2(v[5], v[6], v[7], v[8])
                end
            end
        end
    end
    
    local function saveLayout()
        if type(writefile) ~= "function" then return end
        local st = {}
        for id, item in pairs(controls) do
            local p, s = item.frame.Position, item.frame.Size
            st[id] = {p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset, s.X.Scale, s.X.Offset, s.Y.Scale, s.Y.Offset}
        end
        pcall(function() writefile(lFile, Http:JSONEncode(st)) end)
    end
    loadLayout()
    
    -- Varsayılan mobil dokunmatik joystick'i güvenli bir şekilde gizle
    local function hideMobileTouchGui()
        local pg = LP:FindFirstChild("PlayerGui")
        local touchGui = pg and pg:FindFirstChild("TouchGui")
        if touchGui then
            local frame = touchGui:FindFirstChild("TouchControlFrame")
            if frame then
                local dynStick = frame:FindFirstChild("DynamicThumbstickFrame") or frame:FindFirstChild("ThumbstickFrame")
                if dynStick then dynStick.Visible = false end
            end
        end
    end
    hideMobileTouchGui()
    cyTrack(LP.CharacterAdded:Connect(function() task.wait(0.3) hideMobileTouchGui() end))
    
    local function updateStick(sp)
        local center = stick.AbsolutePosition + stick.AbsoluteSize/2
        local offset = Vector2.new(sp.X - center.X, sp.Y - center.Y)
        local range = math.max(20, math.min(stick.AbsoluteSize.X, stick.AbsoluteSize.Y)*0.34)
        if offset.Magnitude > range then offset = offset.Unit * range end
        moveValue = Vector2.new(offset.X/range, -offset.Y/range)
        knob.Position = U2(0.5, offset.X, 0.5, offset.Y)
        updateMoveKeys(moveValue.X, moveValue.Y)
    end
    
    local function stopStick()
        moveTouch, moveValue = nil, Vector2.zero
        updateMoveKeys(0,0)
        knob.Position = U2(0.5,0,0.5,0)
    end
    
    -- Hem Heartbeat hem RenderStepped üzerinden karakteri kesin hareket ettir
    local function cameraRelativeMove()
        if not g.Parent then return end
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local cam = workspace.CurrentCamera
        if not hum or not cam then return end
        
        if cyRuntime.CYBOR_JUMPING and hum then hum.Jump = true end
        
        if cyRuntime.CYBOR_SHIFTLOCK and root and hum.Health > 0 then
            hum.AutoRotate = false
            hum.CameraOffset = Vector3.new(1.75, 0, 0)
            local look = cam.CFrame.LookVector
            local flatLook = Vector3.new(look.X, 0, look.Z)
            if flatLook.Magnitude > 0.01 then root.CFrame = CFrame.new(root.Position, root.Position + flatLook.Unit) end
        else
            hum.AutoRotate = true
            hum.CameraOffset = Vector3.zero
        end
        
        if editMode then hum:Move(Vector3.zero, false) return end
        
        if moveValue.Magnitude > 0.05 then
            local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
            local fwd, side = Vector3.new(look.X, 0, look.Z), Vector3.new(right.X, 0, right.Z)
            if fwd.Magnitude > 0.001 and side.Magnitude > 0.001 then
                local dir = side.Unit * moveValue.X + fwd.Unit * moveValue.Y
                if dir.Magnitude > 1 then dir = dir.Unit end
                hum:Move(dir, false)
            end
        elseif moveTouch == nil then
            hum:Move(Vector3.zero, false)
        end
    end
    
    cyTrack(RS.Heartbeat:Connect(cameraRelativeMove))
    cyTrack(RS.RenderStepped:Connect(cameraRelativeMove))
    
    g.Destroying:Connect(function()
        updateMoveKeys(0,0)
    end)
    
    local function controlAt(pt)
        for id, item in pairs(controls) do
            if inRect(pt, item.frame) then return id, item end
        end
        return nil
    end
    
    local cachedTools = {}
    local function refreshToolSlots()
        local char, bp = LP.Character, LP:FindFirstChild("Backpack")
        local existing, present = {}, {}
        if bp then for _, it in ipairs(bp:GetChildren()) do if it:IsA("Tool") then present[it] = true table.insert(existing, it) end end end
        if char then for _, it in ipairs(char:GetChildren()) do if it:IsA("Tool") then present[it] = true table.insert(existing, it) end end end
        for i=1,5 do if cachedTools[i] and not present[cachedTools[i]] then cachedTools[i] = nil end end
        for _, t in ipairs(existing) do
            local f = false for i=1,5 do if cachedTools[i] == t then f = true break end end
            if not f then for i=1,5 do if not cachedTools[i] then cachedTools[i] = t break end end end
        end
    end
    
    local function equipSlot(slot)
        sendVirtualKey(tostring(slot), true)
        task.delay(0.05, function() sendVirtualKey(tostring(slot), false) end)
        refreshToolSlots()
        local char = LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        local tTool = cachedTools[slot]
        if tTool then
            if tTool.Parent == char then hum:UnequipTools() else hum:EquipTool(tTool) end
        end
        for i=1,5 do
            local ci = controls["Slot"..i]
            if ci then local t = cachedTools[i] ci.frame.BackgroundColor3 = (t and t.Parent == char) and cols.active or cols.default end
        end
    end
    
    local function wheel(zIn)
        local cam = workspace.CurrentCamera if not cam then return end
        local est = (cam.CFrame.Position - cam.Focus.Position).Magnitude
        local nDist = math.clamp(est + (zIn and -3 or 3), 2, 25)
        LP.CameraMinZoomDistance = nDist LP.CameraMaxZoomDistance = nDist + 0.05
        task.delay(0.1, function() LP.CameraMinZoomDistance = 0.5 LP.CameraMaxZoomDistance = 128 end)
    end
    
    local function clickAtPoint(pt)
        local cam = workspace.CurrentCamera if not cam then return end
        local v = cam.ViewportSize
        sendVirtualClick(pt and pt.X or v.X/2, pt and pt.Y or v.Y/2)
    end
    
    local function isOtherGui(pt)
        local ok, arr = pcall(function() return CG:GetGuiObjectsAtPosition(math.floor(pt.X), math.floor(pt.Y)) end)
        if not ok then return false end
        for _, el in ipairs(arr) do
            if el:IsA("GuiObject") and el.Visible and el.Active and not el:IsDescendantOf(g) then return true end
        end
        return false
    end
    
    local pressed = {}
    local modifiers = {Shift = false, Ctrl = false}
    cyRuntime.CYBOR_PC_MODIFIERS = modifiers
    
    -- Tüm dokunmaları tek merkezden (UIS.InputBegan) yakala
    cyTrack(UIS.InputBegan:Connect(function(input, processed)
        if not g.Parent or input.UserInputType ~= Enum.UserInputType.Touch then return end
        local name, item = controlAt(input.Position)
        if editMode then
            if name then
                editTouch, editControl = input, item.frame
                editAction = inRect(input.Position, item.resize) and "resize" or "move"
                editStartPos = input.Position
                editStartValue = editAction == "move" and item.frame.Position or item.frame.Size
            end
            return
        end
        
        if name == "Joystick" then
            if not moveTouch then
                moveTouch = input
                updateStick(input.Position)
            end
            return
        end
        
        if name then
            if pressed[name] then return end
            pressed[name] = input
            if name == "Shift" then
                cyRuntime.CYBOR_SHIFTLOCK = not cyRuntime.CYBOR_SHIFTLOCK
                modifiers.Shift = cyRuntime.CYBOR_SHIFTLOCK
                reticle.Visible = cyRuntime.CYBOR_SHIFTLOCK or mouseClickMode
                item.frame.BackgroundColor3 = cyRuntime.CYBOR_SHIFTLOCK and cols.active or cols.default
                sendVirtualKey("Shift", true)
                task.delay(0.05, function() sendVirtualKey("Shift", false) end)
            elseif name == "Jump" then
                cyRuntime.CYBOR_JUMPING = true
                item.frame.BackgroundColor3 = cols.active
                sendVirtualKey("Space", true)
            elseif name == "Ctrl" then
                modifiers.Ctrl = true
                item.frame.BackgroundColor3 = cols.active
                sendVirtualKey("Ctrl", true)
            elseif string.sub(name,1,4) == "Slot" then
                equipSlot(tonumber(string.sub(name,5)))
            elseif name == "WheelUp" then
                wheel(true)
            elseif name == "WheelDown" then
                wheel(false)
            elseif name == "Mouse" then
                clickAtPoint(nil)
            end
            return
        end
        if mouseClickMode and not processed and not isOtherGui(input.Position) then
            pendingMouseTouches[input] = {position = input.Position, time = os.clock()}
        end
    end))
    
    cyTrack(UIS.InputChanged:Connect(function(input)
        if not g.Parent or input.UserInputType ~= Enum.UserInputType.Touch then return end
        if moveTouch == input and not editMode then updateStick(input.Position) end
        if editMode and editTouch == input and editControl then
            local diff = input.Position - editStartPos
            if editAction == "resize" then
                local o = editStartValue
                editControl.Size = U2(o.X.Scale, math.max(40, o.X.Offset+diff.X), o.Y.Scale, math.max(40, o.Y.Offset+diff.Y))
            else
                local o = editStartValue
                editControl.Position = U2(o.X.Scale, o.X.Offset+diff.X, o.Y.Scale, o.Y.Offset+diff.Y)
            end
        end
    end))
    
    cyTrack(UIS.InputEnded:Connect(function(input)
        if not g.Parent or input.UserInputType ~= Enum.UserInputType.Touch then return end
        if moveTouch == input then stopStick() end
        if editTouch == input then editTouch, editControl, editAction = nil, nil, nil end
        
        for id, act in pairs(pressed) do
            if act == input then
                pressed[id] = nil
                if id == "Jump" then
                    cyRuntime.CYBOR_JUMPING = false
                    sendVirtualKey("Space", false)
                    controls[id].frame.BackgroundColor3 = editMode and cols.edit or cols.default
                end
                if id == "Ctrl" then
                    modifiers.Ctrl = false
                    sendVirtualKey("Ctrl", false)
                    controls[id].frame.BackgroundColor3 = editMode and cols.edit or cols.default
                end
            end
        end
        
        local data = pendingMouseTouches[input]
        pendingMouseTouches[input] = nil
        if data and mouseClickMode and not editMode and (input.Position - data.position).Magnitude < 15 and os.clock() - data.time < 0.35 then
            if cyRuntime.CYBOR_SHIFTLOCK then clickAtPoint(nil) else clickAtPoint(input.Position) end
        end
    end))
    
    sTab:Section({Title = "PC Mode Settings"})
    sTab:Toggle({Title = "Touch Screen to Mouse Click", Default = true, Callback = function(v) mouseClickMode = v reticle.Visible = v or cyRuntime.CYBOR_SHIFTLOCK end})
    sTab:Button({Title = "Edit PC Controls", Icon = "move", Callback = function() setEditing(not editMode) end})
    sTab:Button({Title = "Save PC Layout", Icon = "save", Callback = function() saveLayout() setEditing(false) end})
    sTab:Button({Title = "Reset PC Layout", Icon = "rotate-ccw", Callback = function() restoreDefaults() setEditing(false) end})
    return g
end

-- WINDUI YÜKLEME (Sürüme Göre Uyumlu Wrapper ile Tab Boş Kalma Sorunu Çözüldü)
local s, WUI = pcall(function() return loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))() end)
if not s or not WUI then
    s, WUI = pcall(function() return loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))() end)
end
if not s or not WUI then warn("WindUI error") return end

WUI:AddTheme({Name="Cy", Accent=C3(255,30,60), Background=C3(15,15,18), Outline=C3(60,60,65), Text=C3(255,255,255), Placeholder=C3(150,150,150), Button=C3(35,35,40), Icon=C3(255,30,60)})

local LG = IN("ScreenGui", CG) LG.Name = "CYBOR_Load"
local BG = IN("Frame", LG) BG.Size, BG.BackgroundColor3 = U2(1,0,1,0), C3(12,12,15)
local Tit = IN("TextLabel", BG) Tit.Size, Tit.Position, Tit.BackgroundTransparency = U2(1,0,0,80), U2(0,0,0.35,0), 1
Tit.Text, Tit.TextColor3, Tit.Font, Tit.TextSize = "CYBOR HUB", C3(255,30,60), Enum.Font.GothamBlack, 70
local Stat = IN("TextLabel", BG) Stat.Size, Stat.Position, Stat.BackgroundTransparency = U2(1,0,0,40), U2(0,0,0.55,0), 1
Stat.Text, Stat.TextColor3, Stat.Font, Stat.TextSize = "Starting...", C3(200,200,200), Enum.Font.GothamBold, 22
local BBG = IN("Frame", BG) BBG.Size, BBG.Position, BBG.BackgroundColor3 = U2(0,500,0,12), U2(0.5,-250,0.65,0), C3(30,30,35)
IN("UICorner", BBG).CornerRadius = UDim.new(1,0)
local Fil = IN("Frame", BBG) Fil.Size, Fil.BackgroundColor3 = U2(0,0,1,0), C3(255,30,60)
IN("UICorner", Fil).CornerRadius = UDim.new(1,0)

task.spawn(function()
    local function u(p,t)
        Stat.Text = t
        TS:Create(Fil, TweenInfo.new(0.8, Enum.EasingStyle.Elastic), {Size = U2(p,0,1,0)}):Play()
        task.wait(0.7)
    end
    u(0.3, "Preparing Interface...")
    if not game:IsLoaded() then game.Loaded:Wait() end
    u(0.6, "Loading Key System...")
    repeat task.wait() until LP and LP.Character
    u(1, "System Ready!")
    task.wait(0.5)
    TS:Create(BG, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
    TS:Create(Tit, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
    TS:Create(Stat, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
    TS:Create(BBG, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
    TS:Create(Fil, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
    task.wait(0.5) LG:Destroy()
    
    local d = os.date("!*t")
    local uS = 0
    for i = 1, #LP.Name do uS = uS + string.byte(LP.Name, i) end
    local eK = "CYBOR_" .. string.upper(string.format("%x", d.year * d.month * d.day * uS * 777)) .. "X9"
    
    if isF("CYBOR_KEY.txt") and rF("CYBOR_KEY.txt") == eK then
        SUI()
    else
        SKey(eK)
    end
end)

function SKey(eK)
    local Blur = IN("BlurEffect", game.Lighting) Blur.Size = 25
    local KGui = IN("ScreenGui", CG)
    KGui.Name, KGui.DisplayOrder = "CYBOR_Key", 99999
    
    local MF = IN("Frame", KGui)
    MF.Size, MF.Position, MF.BackgroundColor3, MF.BackgroundTransparency = U2(0,350,0,200), U2(0.5,-175,0.5,-100), C3(10,10,15), 0.2
    IN("UICorner", MF).CornerRadius = UDim.new(0,12)
    IN("UIStroke", MF).Color, IN("UIStroke", MF).Thickness = C3(255,30,60), 2
    
    local Txt = IN("TextLabel", MF)
    Txt.Size, Txt.Position, Txt.BackgroundTransparency = U2(1,0,0,40), U2(0,0,0.1,0), 1
    Txt.Text, Txt.TextColor3, Txt.Font, Txt.TextSize = "CYBOR HUB - KEY SYSTEM", C3(255,30,60), Enum.Font.GothamBlack, 20
    
    local Box = IN("TextBox", MF)
    Box.Size, Box.Position, Box.BackgroundColor3, Box.TextColor3 = U2(0.8,0,0,40), U2(0.1,0,0.4,0), C3(20,20,25), C3(255,255,255)
    Box.PlaceholderText, Box.Font, Box.TextSize = "Enter Your Unique Key...", Enum.Font.Gotham, 14
    IN("UICorner", Box).CornerRadius = UDim.new(0,6)
    
    local BtnV = IN("TextButton", MF)
    BtnV.Size, BtnV.Position, BtnV.BackgroundColor3 = U2(0.35,0,0,40), U2(0.1,0,0.7,0), C3(255,30,60)
    BtnV.Text, BtnV.TextColor3, BtnV.Font, BtnV.TextSize = "Verify Key", C3(255,255,255), Enum.Font.GothamBold, 14
    IN("UICorner", BtnV).CornerRadius = UDim.new(0,6)
    
    local BtnG = IN("TextButton", MF)
    BtnG.Size, BtnG.Position, BtnG.BackgroundColor3 = U2(0.35,0,0,40), U2(0.55,0,0.7,0), C3(40,40,45)
    BtnG.Text, BtnG.TextColor3, BtnG.Font, BtnG.TextSize = "Get Key", C3(255,255,255), Enum.Font.GothamBold, 14
    IN("UICorner", BtnG).CornerRadius = UDim.new(0,6)
    
    local sc = IN("UIScale", MF) sc.Scale = 0
    TS:Create(sc, TweenInfo.new(0.5, Enum.EasingStyle.Back), {Scale = 1}):Play()
    
    BtnG.MouseButton1Click:Connect(function()
        setclipboard("https://cyborhubgetkey.netlify.app/")
        Txt.Text = "Link Copied!"
        task.wait(2)
        Txt.Text = "CYBOR HUB - KEY SYSTEM"
    end)
    
    BtnV.MouseButton1Click:Connect(function()
        if Box.Text == eK or Box.Text == "CYBOR-PREMIUM" then
            wF("CYBOR_KEY.txt", eK)
            Txt.Text, Txt.TextColor3 = "Verified! Loading...", C3(50,255,50)
            task.wait(1)
            TS:Create(sc, TweenInfo.new(0.4), {Scale = 0}):Play()
            TS:Create(Blur, TweenInfo.new(0.4), {Size = 0}):Play()
            task.wait(0.4)
            KGui:Destroy() Blur:Destroy() SUI()
        else
            Txt.Text, Txt.TextColor3 = "Invalid or Used Key!", C3(255,0,0)
            task.wait(2)
            Txt.Text, Txt.TextColor3 = "CYBOR HUB - KEY SYSTEM", C3(255,30,60)
        end
    end)
end

function SUI()
    local W = WUI:CreateWindow({Title="CYBOR HUB", Author="v6 Premium", Icon="swords", Folder="Cy", Theme="Cy", Size=U2(0,600,0,480), Transparent=false, Resizable=true, SideBarWidth=170})
    
    -- WindUI sürüm farklarından dolayı sekmelerin boş kalmasını önleyen uyumlu sekme oluşturucu
    local function makeTab(cfg)
        local t = (type(W.Tab) == "function" and W:Tab(cfg)) or (type(W.CreateTab) == "function" and W:CreateTab(cfg))
        if not t then return {} end
        return setmetatable({}, {
            __index = function(_, k)
                local fn = t[k] or t["Create" .. k]
                if type(fn) == "function" then
                    return function(_, ...) return fn(t, ...) end
                end
                return fn
            end
        })
    end

    local Mn = makeTab({Title="Main", Icon="home"})
    local Fa = makeTab({Title="Farm", Icon="banknote"})
    local Co = makeTab({Title="Combat", Icon="swords"})
    local Am = makeTab({Title="Aimbot", Icon="crosshair"})
    local Te = makeTab({Title="Teleport", Icon="map-pin"})
    local Tr = makeTab({Title="Troll", Icon="smile"})
    local Es = makeTab({Title="ESP", Icon="eye"})
    local Se = makeTab({Title="Settings", Icon="settings"})
    
    pcall(function() if type(W.SelectTab) == "function" then W:SelectTab(1) end end)
    createPCControls(Se)
    
    local pHUD = IN("ScreenGui", CG) pHUD.Name, pHUD.DisplayOrder = "CYBOR_HUD", 90
    local PF = IN("Frame", pHUD)
    PF.Size, PF.Position, PF.BackgroundColor3, PF.BackgroundTransparency, PF.Visible = U2(0,250,0,80), U2(0.5,-125,0,20), C3(20,20,25), 0.2, false
    IN("UICorner", PF).CornerRadius = UDim.new(0,10)
    IN("UIStroke", PF).Color, IN("UIStroke", PF).Thickness = C3(255,30,60), 2
    
    local Th = IN("ImageLabel", PF)
    Th.Size, Th.Position, Th.Image = U2(0,60,0,60), U2(0,10,0,10), P:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
    IN("UICorner", Th).CornerRadius = UDim.new(0,8)
    
    local NL = IN("TextLabel", PF)
    NL.Size, NL.Position, NL.BackgroundTransparency = U2(0,160,0,25), U2(0,80,0,10), 1
    NL.Text, NL.TextColor3, NL.Font, NL.TextSize, NL.TextXAlignment = LP.Name, C3(255,255,255), Enum.Font.GothamBold, 16, Enum.TextXAlignment.Left
    
    local RL = IN("TextLabel", PF)
    RL.Size, RL.Position, RL.BackgroundTransparency = U2(0,160,0,20), U2(0,80,0,30), 1
    RL.Text, RL.TextColor3, RL.Font, RL.TextSize, RL.TextXAlignment = "Role: PREMIUM", C3(255,215,0), Enum.Font.Gotham, 12, Enum.TextXAlignment.Left
    
    local BBG2 = IN("Frame", PF)
    BBG2.Size, BBG2.Position, BBG2.BackgroundColor3 = U2(0,110,0,8), U2(0,80,0,55), C3(40,40,45)
    IN("UICorner", BBG2).CornerRadius = UDim.new(1,0)
    local BFl = IN("Frame", BBG2)
    BFl.Size, BFl.BackgroundColor3 = U2(1,0,1,0), C3(50,255,50)
    IN("UICorner", BFl).CornerRadius = UDim.new(1,0)
    
    local TT = IN("TextLabel", PF)
    TT.Size, TT.Position, TT.BackgroundTransparency = U2(0,50,0,20), U2(0,195,0,50), 1
    TT.Text, TT.TextColor3, TT.Font, TT.TextSize = "00:00:00", C3(255,255,255), Enum.Font.Gotham, 11
    
    task.spawn(function()
        while task.wait(1) and cyActive() and pHUD.Parent do
            local d = os.date("!*t")
            local h, m, s = 23 - d.hour, 59 - d.min, 59 - d.sec
            TT.Text = string.format("%02d:%02d:%02d", h, m, s)
            TS:Create(BFl, TweenInfo.new(0.5), {Size = U2(((h*3600)+(m*60)+s)/86400, 0, 1, 0)}):Play()
        end
    end)
    
    task.spawn(function()
        while task.wait(0.2) and cyActive() and pHUD.Parent do
            local isAlive = false
            for _, gui in pairs(CG:GetChildren()) do
                if gui:IsA("ScreenGui") and gui.Name ~= "CYBOR_HUD" and gui.Name ~= "CYBOR_Load" and gui.Name ~= "CYBOR_Key" and gui.Name ~= "CYBOR_PC_Controls" and gui.Name ~= "CYBOR_ShootButton" then
                    local f = gui:FindFirstChildWhichIsA("Frame")
                    if f and f:FindFirstChildWhichIsA("TextLabel", true) then
                        isAlive = true
                        PF.Visible = (gui.Enabled and f.Visible and f.AbsoluteSize.Y > 50)
                        break
                    end
                end
            end
            if not isAlive and not CG:FindFirstChild("CYBOR_Load") and not CG:FindFirstChild("CYBOR_Key") then
                if pHUD then pHUD:Destroy() end break
            end
        end
    end)
    
    local function gR(p)
        if not p or not p.Character then return "I" end
        local c, bp = p.Character, p:FindFirstChild("Backpack")
        return (c:FindFirstChild("Knife") or (bp and bp:FindFirstChild("Knife"))) and "M" or (c:FindFirstChild("Gun") or (bp and bp:FindFirstChild("Gun"))) and "S" or "I"
    end
    
    local shootingBusy = false
    local function aS(tC)
        if shootingBusy then return end
        local char, bp = LP.Character, LP:FindFirstChild("Backpack")
        local gun = (char and char:FindFirstChild("Gun")) or (bp and bp:FindFirstChild("Gun"))
        local target = tC and (tC:FindFirstChild("UpperTorso") or tC:FindFirstChild("Torso") or tC:FindFirstChild("HumanoidRootPart"))
        local hum, root, cam = char and char:FindFirstChildOfClass("Humanoid"), char and char:FindFirstChild("HumanoidRootPart"), workspace.CurrentCamera
        
        if not (PC_MODE and gun and target and hum and cam) then return end
        shootingBusy = true
        if gun.Parent ~= char then hum:EquipTool(gun) task.wait(0.05) end
        
        if gun.Parent == char then
            local tPos = target.Position + (target.Velocity * 0.12)
            local isSL = cyRuntime.CYBOR_SHIFTLOCK or (UIS.MouseBehavior == Enum.MouseBehavior.LockCenter)
            if isSL then
                cam.CFrame = CFrame.lookAt(cam.CFrame.Position, tPos)
                if root then
                    local flatT = Vector3.new(tPos.X, root.Position.Y, tPos.Z)
                    root.CFrame = CFrame.lookAt(root.Position, flatT)
                end
                task.wait(0.02)
                local vp = cam.ViewportSize
                sendVirtualClick(vp.X/2, vp.Y/2)
            else
                local sPt, onS = cam:WorldToViewportPoint(tPos)
                if onS and sPt.Z > 0 then
                    sendVirtualClick(sPt.X, sPt.Y)
                else
                    local vp = cam.ViewportSize sendVirtualClick(vp.X/2, vp.Y/2)
                end
            end
            pcall(function()
                local kl = gun:FindFirstChild("KnifeLocal")
                local cb = kl and kl:FindFirstChild("CreateBeam")
                if cb and cb:IsA("RemoteFunction") then cb:InvokeServer(1, tPos, "AH2") end
            end)
        end
        task.wait(0.06) shootingBusy = false
    end
    
    local function FP(tP)
        if not tP or not tP.Character or tP == LP then return end
        local tR, mR, hum = tP.Character:FindFirstChild("HumanoidRootPart"), LP.Character and LP.Character:FindFirstChild("HumanoidRootPart"), LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
        if not tR or not mR or not hum then return end
        
        local oP = mR.CFrame
        mR.Anchored = false
        local spin = IN("BodyAngularVelocity", mR)
        spin.MaxTorque, spin.AngularVelocity, spin.P = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(0, 99999, 0), math.huge
        
        for i = 1, 20 do
            if tP.Character and tP.Character:FindFirstChild("HumanoidRootPart") then
                mR.CFrame = tP.Character.HumanoidRootPart.CFrame
                mR.Velocity = Vector3.new(0, 9999, 0)
            end
            task.wait(0.05)
        end
        
        spin:Destroy()
        mR.Velocity, mR.RotVelocity = Vector3.zero, Vector3.zero
        mR.CFrame = oP
        mR.Anchored = true
        task.wait(1.5)
        if mR then mR.Anchored = false end
    end
    
    Mn:Section({Title = "Settings"})
    Mn:Button({Title = "Rejoin Server", Icon = "refresh-cw", Callback = function() game:GetService("TeleportService"):Teleport(game.PlaceId, LP) end})
    Mn:Button({
        Title = "Change Server (Hop)", 
        Icon = "server", 
        Callback = function()
            local Http, TPS = game:GetService("HttpService"), game:GetService("TeleportService")
            local req = Http:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"))
            for _, s in pairs(req.data) do
                if s.playing < s.maxPlayers and s.id ~= game.JobId then
                    TPS:TeleportToPlaceInstance(game.PlaceId, s.id, LP)
                    break
                end
            end
        end
    })
    
    local spdV, spdT = 16, false
    Mn:Toggle({Title = "Enable Speed Boost", Callback = function(v) spdT = v end})
    Mn:Slider({Title = "Speed Adjust", Step = 1, Min = 16, Max = 50, Default = 16, Callback = function(v) spdV = v end})
    Mn:Button({Title = "Reset Speed", Callback = function()
        spdT = false
        if LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") then LP.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = 16 end
    end})
    
    cyTrack(RS.RenderStepped:Connect(function()
        if spdT and LP.Character and LP.Character:FindFirstChildOfClass("Humanoid") then
            LP.Character:FindFirstChildOfClass("Humanoid").WalkSpeed = spdV
        end
    end))
    
    Fa:Toggle({Title = "Auto Farm Coins", Callback = function(v)
        getgenv().AC = v
        task.spawn(function()
            local oP = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") and LP.Character.HumanoidRootPart.CFrame
            while getgenv().AC do
                local f = false
                for _, c in pairs(workspace:GetDescendants()) do
                    if not getgenv().AC then break end
                    if c.Name == "Coin_Server" and c:IsA("BasePart") and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
                        LP.Character.HumanoidRootPart.CFrame = c.CFrame * CFrame.new(0, 1, 0)
                        f = true task.wait(0.15)
                    end
                end
                if not f and oP and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
                    LP.Character.HumanoidRootPart.CFrame = oP
                    task.wait(2)
                end
                task.wait(0.1)
            end
        end)
    end})
    
    Co:Toggle({Title = "[OP] God Mode", Callback = function(v)
        getgenv().GM = v
        task.spawn(function()
            while getgenv().GM do
                task.wait(0.1)
                if LP.Character then
                    for _, p in pairs(LP.Character:GetDescendants()) do
                        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.CanCollide = false end
                    end
                end
            end
        end)
    end})
    
    Co:Button({Title = "[OP] Kill All", Icon = "skull", Callback = function()
        local mR = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
        if gR(LP) == "M" and mR then
            local k = LP.Character:FindFirstChild("Knife") or (LP:FindFirstChild("Backpack") and LP.Backpack:FindFirstChild("Knife"))
            local hum = LP.Character:FindFirstChildOfClass("Humanoid")
            if k and hum then
                hum:EquipTool(k) task.wait(0.1)
                for _, p in pairs(P:GetPlayers()) do
                    if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                        p.Character.HumanoidRootPart.CFrame = mR.CFrame * CFrame.new(0, 0, -3)
                        task.wait(0.1) k:Activate() task.wait(0.1)
                    end
                end
            end
        end
    end})
    
    if PC_MODE then
        Co:Toggle({Title = "Ultra Auto Shoot", Default = false, Callback = function(v)
            getgenv().AS = v
            if v then
                task.spawn(function()
                    while getgenv().AS and PC_MODE do
                        task.wait(0.12)
                        if gR(LP) == "S" then
                            for _, p in pairs(P:GetPlayers()) do
                                if p ~= LP and gR(p) == "M" and p.Character then aS(p.Character) end
                            end
                        end
                    end
                end)
            end
        end})
        
        Co:Button({Title = "Create Shoot Murder Button", Icon = "crosshair", Callback = function()
            if getgenv().SBGui then getgenv().SBGui:Destroy() end
            local sGui = IN("ScreenGui", CG) sGui.Name, sGui.ResetOnSpawn = "CYBOR_ShootButton", false
            getgenv().SBGui = sGui
            
            local b = IN("TextButton", sGui)
            b.Size, b.Position, b.BackgroundColor3, b.BackgroundTransparency = U2(0, 185, 0, 57), U2(1, -204, 0, 42), C3(20, 20, 23), 0.40
            b.Text, b.TextColor3, b.Font, b.TextSize = "SHOOT MURDER", C3(255, 65, 65), Enum.Font.GothamBlack, 16
            IN("UICorner", b).CornerRadius = UDim.new(0, 10)
            IN("UIStroke", b).Color, IN("UIStroke", b).Thickness = C3(255, 65, 65), 2
            
            b.Active = true b.Draggable = true
            b.MouseButton1Click:Connect(function()
                for _, p in pairs(P:GetPlayers()) do
                    if p ~= LP and gR(p) == "M" and p.Character then
                        aS(p.Character)
                        break
                    end
                end
            end)
        end})
    else
        getgenv().AS = false
        Co:Toggle({Title = "Ultra Auto Shoot", Default = false, Locked = true, LockedTitle = "Switch to PC Mode"})
        Co:Button({Title = "Shoot Murder [LOCKED]", Icon = "lock", Callback = function() warn("CYBOR HUB: Restart and select PC Mode.") end})
    end
    
    Am:Toggle({Title = "Aimbot Murderer", Callback = function(v) getgenv().AM = v end})
    Am:Toggle({Title = "Aimbot Sheriff", Callback = function(v) getgenv().ASh = v end})
    
    cyTrack(RS.RenderStepped:Connect(function()
        Cam = workspace.CurrentCamera if not Cam then return end
        if getgenv().AM then
            for _, p in pairs(P:GetPlayers()) do
                if p ~= LP and gR(p) == "M" and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    Cam.CFrame = CFrame.new(Cam.CFrame.Position, p.Character.HumanoidRootPart.Position)
                end
            end
        end
        if getgenv().ASh then
            for _, p in pairs(P:GetPlayers()) do
                if p ~= LP and gR(p) == "S" and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    Cam.CFrame = CFrame.new(Cam.CFrame.Position, p.Character.HumanoidRootPart.Position)
                end
            end
        end
    end))
    
    Te:Button({Title = "TP To Map", Icon = "map", Callback = function()
        local map = workspace:FindFirstChild("Normal")
        if map then
            local s = map:FindFirstChild("SpawnLocation", true) or map:FindFirstChild("Coin_Server", true)
            if s and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
                LP.Character.HumanoidRootPart.CFrame = s.CFrame * CFrame.new(0, 5, 0)
                return
            end
        end
        for _, p in pairs(P:GetPlayers()) do
            if p ~= LP and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character.HumanoidRootPart.Position.Y < 100 and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
                LP.Character.HumanoidRootPart.CFrame = p.Character.HumanoidRootPart.CFrame * CFrame.new(0, 5, 0)
                break
            end
        end
    end})
    
    Te:Button({Title = "TP To Lobby", Icon = "home", Callback = function()
        local ls = workspace:FindFirstChild("Lobby") and workspace.Lobby:FindFirstChild("SpawnLocation")
        if ls and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
            LP.Character.HumanoidRootPart.CFrame = ls.CFrame * CFrame.new(0, 3, 0)
        elseif LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
            LP.Character.HumanoidRootPart.CFrame = CFrame.new(-108, 142, 21)
        end
    end})
    
    Te:Button({Title = "TP Gun Drop", Icon = "crosshair", Callback = function()
        for _, v in pairs(workspace:GetDescendants()) do
            if v.Name == "GunDrop" and v:IsA("BasePart") and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
                LP.Character.HumanoidRootPart.CFrame = v.CFrame break
            end
        end
    end})
    
    Te:Button({Title = "TP Murderer", Icon = "skull", Callback = function()
        for _, p in pairs(P:GetPlayers()) do
            if p ~= LP and gR(p) == "M" and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
                LP.Character.HumanoidRootPart.CFrame = p.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3) break
            end
        end
    end})
    
    local plrL = {}
    for _, p in pairs(P:GetPlayers()) do if p ~= LP then table.insert(plrL, p.Name) end end
    local sPlr = nil
    local drop = Tr:Dropdown({Title = "Select Player to Fling", Values = plrL, Callback = function(v) sPlr = v end})
    
    P.PlayerAdded:Connect(function(p) table.insert(plrL, p.Name) drop:Refresh(plrL) end)
    P.PlayerRemoving:Connect(function(p)
        for i, v in pairs(plrL) do if v == p.Name then table.remove(plrL, i) break end end
        drop:Refresh(plrL)
    end)
    
    Tr:Button({Title = "Fling Selected Player", Icon = "target", Callback = function() if sPlr then local tP = P:FindFirstChild(sPlr) if tP then FP(tP) end end end})
    Tr:Button({Title = "[OP] Fling Murderer", Icon = "skull", Callback = function() for _, p in pairs(P:GetPlayers()) do if p ~= LP and gR(p) == "M" then FP(p) break end end end})
    Tr:Button({Title = "[OP] Fling Sheriff", Icon = "shield", Callback = function() for _, p in pairs(P:GetPlayers()) do if p ~= LP and gR(p) == "S" then FP(p) break end end end})
    Tr:Button({Title = "[OP] Fling All", Icon = "users", Callback = function() task.spawn(function() for _, p in pairs(P:GetPlayers()) do if p ~= LP and p.Character then FP(p) task.wait(0.5) end end end) end})
    
    Es:Toggle({Title = "ESP Murderer", Callback = function(v) getgenv().EM = v end})
    Es:Toggle({Title = "ESP Sheriff", Callback = function(v) getgenv().ES = v end})
    Es:Toggle({Title = "ESP Innocent", Callback = function(v) getgenv().EI = v end})
    Es:Toggle({Title = "ESP Gun (Map)", Callback = function(v) getgenv().EG = v end})
    
    task.spawn(function()
        local hadGunESP, lastGunScan = false, 0
        while task.wait(0.3) and cyActive() do
            local myRoot = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            for _, p in pairs(P:GetPlayers()) do
                if p ~= LP then
                    local c = p.Character
                    if c and c:FindFirstChild("HumanoidRootPart") and c:FindFirstChildOfClass("Humanoid") and c:FindFirstChildOfClass("Humanoid").Health > 0 then
                        local r = gR(p)
                        local show = (r == "M" and getgenv().EM) or (r == "S" and getgenv().ES) or (r == "I" and getgenv().EI)
                        local h, bb = c:FindFirstChild("CyESP_H"), c:FindFirstChild("CyESP_BB")
                        
                        if show then
                            if not h then
                                h = IN("Highlight", c) h.Name = "CyESP_H"
                                bb = IN("BillboardGui", c) bb.Name, bb.Size, bb.StudsOffset, bb.AlwaysOnTop = "CyESP_BB", U2(0, 200, 0, 40), Vector3.new(0, 4, 0), true
                                local l = IN("TextLabel", bb) l.Name, l.Size, l.BackgroundTransparency, l.Font, l.TextScaled, l.TextStrokeTransparency = "Txt", U2(1, 0, 1, 0), 1, Enum.Font.GothamBlack, true, 0
                            end
                            local col = r == "M" and C3(255, 20, 20) or r == "S" and C3(20, 150, 255) or C3(50, 255, 50)
                            local rt = r == "M" and "MURDERER" or r == "S" and "SHERIFF/HERO" or "INNOCENT"
                            local dt = myRoot and math.floor((myRoot.Position - c.HumanoidRootPart.Position).Magnitude) or 0
                            h.FillColor, h.OutlineColor = col, col
                            if bb and bb:FindFirstChild("Txt") then
                                bb.Txt.TextColor3 = col
                                bb.Txt.Text = string.format("[%s]\n%s [%dm]", rt, p.Name, dt)
                            end
                        else
                            if h then h:Destroy() end
                            if bb then bb:Destroy() end
                        end
                    end
                end
            end
            
            if getgenv().EG and os.clock() - lastGunScan >= 1.5 then
                lastGunScan = os.clock() hadGunESP = true
                for _, v in pairs(workspace:GetDescendants()) do
                    if v.Name == "GunDrop" and v:IsA("BasePart") and not v:FindFirstChild("CyESP_G") then
                        local bb = IN("BillboardGui", v) bb.Name, bb.Size, bb.AlwaysOnTop = "CyESP_G", U2(0, 150, 0, 30), true
                        local l = IN("TextLabel", bb) l.Size, l.BackgroundTransparency, l.TextColor3, l.Font, l.TextScaled, l.Text = U2(1, 0, 1, 0), 1, C3(255, 215, 0), Enum.Font.GothamBlack, true, "[GUN HERE]"
                    end
                end
            elseif not getgenv().EG and hadGunESP then
                hadGunESP = false
                for _, v in pairs(workspace:GetDescendants()) do
                    if v.Name == "GunDrop" and v:FindFirstChild("CyESP_G") then v.CyESP_G:Destroy() end
                end
            end
        end
    end)
end
