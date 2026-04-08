--// UI Setup
local ScreenGui = Instance.new("ScreenGui", game.CoreGui)

local Frame = Instance.new("Frame", ScreenGui)
local UICorner = Instance.new("UICorner", Frame)

local Title = Instance.new("TextLabel", Frame)
local MainBtn = Instance.new("TextButton", Frame)
local CloseBtn = Instance.new("TextButton", Frame)

Frame.Size = UDim2.new(0, 240, 0, 140)
Frame.Position = UDim2.new(0.5, -120, 0.5, -70)
Frame.BackgroundColor3 = Color3.fromRGB(20,20,20)
Frame.Active = true
UICorner.CornerRadius = UDim.new(0, 10)

Title.Size = UDim2.new(1, 0, 0, 30)
Title.BackgroundTransparency = 1
Title.Text = "ATM PRO HUB"
Title.TextColor3 = Color3.fromRGB(255,255,255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 16

local function styleBtn(btn, y)
    local c = Instance.new("UICorner", btn)
    c.CornerRadius = UDim.new(0, 8)

    btn.Size = UDim2.new(1, -20, 0, 40)
    btn.Position = UDim2.new(0, 10, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(40,40,40)
    btn.TextColor3 = Color3.fromRGB(255,255,255)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 14
end

styleBtn(MainBtn, 40)
styleBtn(CloseBtn, 90)

MainBtn.Text = "AUTO ATM: OFF"
CloseBtn.Text = "CLOSE"

-- Variables
local enabled = false
local running = true
local player = game.Players.LocalPlayer
local robbedATMs = {}

-- Toggle
MainBtn.MouseButton1Click:Connect(function()
    enabled = not enabled
    MainBtn.Text = "AUTO ATM: " .. (enabled and "ON" or "OFF")
end)

-- Close (หยุดจริง)
CloseBtn.MouseButton1Click:Connect(function()
    enabled = false
    running = false
    ScreenGui:Destroy()
end)

-- Keybind K ซ่อน UI
local UIS = game:GetService("UserInputService")
UIS.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.K then
        Frame.Visible = not Frame.Visible
    end
end)

-- Drag
local dragging, dragInput, dragStart, startPos

local function update(input)
    local delta = input.Position - dragStart
    Frame.Position = UDim2.new(
        startPos.X.Scale,
        startPos.X.Offset + delta.X,
        startPos.Y.Scale,
        startPos.Y.Offset + delta.Y
    )
end

Frame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = Frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

Frame.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement then
        dragInput = input
    end
end)

UIS.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        update(input)
    end
end)

-- 🔥 หา ATM ใกล้สุด (ไม่เอาที่โดนปล้นแล้ว)
local function getNearestATM()
    local char = player.Character
    if not char then return nil end
    
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end

    local nearest = nil
    local shortest = math.huge

    for _, v in pairs(workspace:GetDescendants()) do
        if v:IsA("Model") and v.Name == "ATM" and not robbedATMs[v] then
            
            local part = v:FindFirstChildWhichIsA("BasePart")
            if part and part.Color ~= Color3.fromRGB(255,0,0) then
                
                local dist = (hrp.Position - part.Position).Magnitude
                if dist < shortest then
                    shortest = dist
                    nearest = v
                end
            end
        end
    end

    return nearest
end

-- 🔥 MAIN SYSTEM
task.spawn(function()
    while running do
        task.wait(0.5)

        if enabled then
            local atm = getNearestATM()
            
            if atm and player.Character then
                local part = atm:FindFirstChildWhichIsA("BasePart")
                if not part then continue end

                -- วาป
                player.Character.HumanoidRootPart.CFrame = part.CFrame + Vector3.new(0,3,0)
                task.wait(0.3)

                -- หา prompt
                local prompt
                for _, obj in pairs(atm:GetDescendants()) do
                    if obj:IsA("ProximityPrompt") then
                        prompt = obj
                        break
                    end
                end

                if prompt then
                    pcall(function()
                        prompt:InputHoldBegin()
                    end)

                    local start = tick()
                    local holdTime = prompt.HoldDuration or 4

                    while true do
                        task.wait()

                        -- ถ้าแดง = หยุดทันที
                        if part.Color == Color3.fromRGB(255,0,0) then
                            break
                        end

                        -- ถ้า prompt หาย
                        if not prompt.Parent then
                            break
                        end

                        -- ครบเวลา
                        if tick() - start >= holdTime then
                            break
                        end
                    end

                    pcall(function()
                        prompt:InputHoldEnd()
                    end)

                    -- ✅ ใส่ blacklist
                    robbedATMs[atm] = true

                    -- 🔁 รีเซ็ตหลัง 30 วิ
                    task.delay(30, function()
                        robbedATMs[atm] = nil
                    end)

                    -- กันค้าง animation
                    task.wait(0.2)
                    player.Character.Humanoid:Move(Vector3.new(1,0,0))
                end
            end
        end
    end
end)
