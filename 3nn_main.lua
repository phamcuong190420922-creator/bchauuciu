-- ═══════════════════════════════════════════════════════════════════════════
-- ✿ CuongDzHub | Auto Farm Blox Fruits (Sea 3) ✿
-- Luồng tự động:
--   1. Tự chọn phe + chờ nhân vật sẵn sàng + chia đều chỉ số (Máu / Năng lượng / Kiếm / Súng)
--   2. Đổi Melee sang Godhuman
--   3. Săn Cake Queen lấy Buddy Sword (chưa spawn hoặc đánh xong không rớt -> Hop Server)
--   4. Săn Hydra Leader / Island Empress lấy Venom Bow (chưa spawn hoặc không rớt -> Hop Server)
--   5. Farm Mastery Buddy Sword tại đảo Tiki (gom 2 quái 1 lần + Kill Aura Melee nâng cao)
--   6. Farm Mastery Venom Bow tại đảo Tiki (gom 2 quái 1 lần + Aim chuẩn + chỉ đánh thường M1)
-- Cách chỉnh cấu hình (tuỳ chọn trước khi chạy):
--   getgenv().CuongConfig = { BuddyMastery = 600, BowMastery = 600, AutoHopBoss = true }
-- ═══════════════════════════════════════════════════════════════════════════

local env = type(getgenv) == "function" and getgenv() or _G
env.CuongConfig = type(env.CuongConfig) == "table" and env.CuongConfig or {}
local Cfg = env.CuongConfig

local function def(k, v)
    if Cfg[k] == nil then Cfg[k] = v end
end

-- Tự nâng cấp mốc 600 cũ và hạ tốc bay cũ (260/275 gây anti-cheat giật về Castle) xuống 220 chuẩn
if Cfg._MasteryModeV2 ~= true then
    if Cfg.BuddyMastery == 600 then Cfg.BuddyMastery = nil end
    if Cfg.BowMastery == 600 then Cfg.BowMastery = nil end
    Cfg._MasteryModeV2 = true
end
if Cfg._SafeFlightV3 ~= true then
    if type(Cfg.TweenSpeed) == "number" and Cfg.TweenSpeed > 230 then
        Cfg.TweenSpeed = 220
    end
    if Cfg.BossWaitSeconds == 7 then
        Cfg.BossWaitSeconds = 4
    end
    Cfg._SafeFlightV3 = true
end

def("SelectTeam", "Pirates")      -- "Pirates" hoặc "Marines"
def("AutoTravelSea3", true)       -- Tự chuyển sang Sea 3 nếu đang ở Sea 1/2
def("AutoSetSpawn", true)         -- Tự động lưu điểm hồi sinh tại đảo đang đánh (Đảo Kem / Hydra / Tiki)
def("TweenSpeed", 220)            -- Tốc độ bay chuẩn 220 (KHÔNG bị anti-cheat Blox Fruits giật ngược về Castle)
def("AllSkillsOnly", true)        -- Tự động lấy đúng mốc Mastery mở khoá toàn bộ chiêu của vũ khí
def("BuddyMastery", 300)          -- Buddy Sword mở đủ all chiêu (Z=150, X=300)
def("BowMastery", 250)            -- Venom Bow mở đủ all chiêu (tự dò chuẩn từ MovesetModules nếu khác)
def("BossUseSkills", false)       -- Mặc định FALSE: đánh Boss chỉ dùng đòn đánh thường (M1), không tung chiêu
def("BossSkillKeys", {"Z", "X", "C"}) -- Chỉ dùng nếu tự bật BossUseSkills = true
def("BuddyUseSkills", false)      -- Mặc định TẮT để skill Z không lao nhân vật xuống giữa đám quái
def("BuddySkillKeys", {"Z"})      -- Chỉ dùng nếu tự bật BuddyUseSkills = true
def("BowUseSkills", false)        -- Mặc định FALSE: Venom Bow chỉ dùng đòn đánh thường
def("BowSkillKeys", {"Z", "X"})   -- Chỉ dùng nếu bật BowUseSkills = true
def("AutoStats", true)            -- Tự động chia đều điểm vào Máu, Năng lượng, Kiếm, Súng
def("StatMaxCap", 2800)           -- Giới hạn điểm tối đa mỗi dòng (tự phát hiện nếu chạm trần sớm hơn)
def("AutoRefundStats", true)      -- Sau khi đủ Buddy + Venom: reset chỉ số (2500 Fragments) rồi chia đều lại Melee/Defense/Sword/Gun
def("AutoRandomFruit", true)      -- Tự động random trái ác quỷ từ NPC Zioles (Blox Fruit Gacha)
def("AutoVisitGachaNPC", true)    -- Tự qua cổng Mansion / bay tới đứng cạnh NPC Zioles để random trái khi hết hồi chiêu
def("RandomFruitInterval", 60)    -- Giây giữa 2 lần kiểm tra random trái
def("AutoStoreFruit", true)       -- Tự động cất trái ác quỷ vào kho từ xa
def("AutoHopBoss", true)          -- Tự động Hop Server khi boss chưa ra hoặc đánh xong không rớt đồ
def("BossWaitSeconds", 4)         -- Thời gian chờ stream boss tại đúng 1 điểm spawn duy nhất (nhanh, không bay lặp)
def("HopRegion", "")              -- Lọc vùng hop (vd: "Singapore"), để "" là mọi vùng
def("HopMinPlayers", 3)          -- Chỉ hop vào server có ít nhất N người
def("HopCombatWait", 8)          -- Chờ tối đa N giây cho hết combat trước khi hop
def("ScriptFile", nil)            -- Tên file script trong workspace executor (để tự chạy lại sau hop)
def("HoverMelee", 19.5)           -- Kill Aura TRÊN CAO: đứng cao 19.5 studs thẳng trên đầu quái (quái không thể đánh tới)
def("HorizMelee", 1.5)            -- Lệch ngang nhỏ (1.5 studs) để đứng ngay trên đầu quái mà không lỗi góc nhìn NaN
def("HoverMeleeSafeMin", 14.5)    -- Độ cao tối thiểu dự phòng (TUYỆT ĐỐI không hạ xuống thấp gần mặt quái)
def("FarNoDamageTimeout", 4.0)    -- Sau N giây nếu 19.5 studs chưa ăn dame thì hạ nhẹ xuống 14.5 studs (vẫn ngoài tầm quái)
def("HoverBoss", 16.5)            -- Đứng cao an toàn trên đầu Boss (kết hợp mở hitbox client)
def("HorizBoss", 2.0)
def("HoverBow", 24)               -- Độ cao an toàn trên quái khi bắn Venom Bow
def("HorizBow", 10)               -- Độ lệch ngang khi bắn cung để có góc bắn thoáng
def("MobHitboxSize", 36)          -- Kích thước mở rộng hitbox quái phía client (Massless) để đứng cao 19.5 studs vẫn chém trúng
def("LowHpEscapePct", 0.35)       -- Máu dưới 35% -> lập tức bay vọt lên trời +95 studs hồi máu
def("SafeHpResumePct", 0.75)      -- Hồi máu lên lại 75% mới quay lại đánh tiếp
def("KillAuraRange", 60)          -- Bán kính quét quái của Kill Aura Melee
def("BringPairRadius", 240)       -- Khoảng cách tối đa gom con quái thứ 2 lại gần con thứ 1
def("TikiSearchRadius", 1600)     -- Bán kính nhận diện quái thuộc khu vực đảo Tiki
def("CameraAim", true)            -- Xoay camera hỗ trợ ngắm mục tiêu khi bắn cung / dùng skill (KHÔNG áp dụng cho Võ)
def("MeleeAim", false)            -- Mặc định FALSE: tắt hoàn toàn Aim khi dùng Võ (Melee / Godhuman)
def("FixLag", true)               -- Tự bật Fix Lag mức độ Trung Bình - Cao (mượt FPS, giữ nguyên UI & nhân vật)
def("FixLagStripTextures", true)  -- Xoá texture/decal nặng của Map & Quái sang SmoothPlastic
def("AnimeImage", nil)            -- URL ảnh png/jpg hoặc "rbxassetid://..."
def("ScriptURL", nil)             -- Link raw script (tuỳ chọn) để tự chạy lại sau khi Hop Server

-- ═══════════════════════════════════════════════════════════════════════════
-- DỊCH VỤ & KHỞI TẠO AN TOÀN
-- ═══════════════════════════════════════════════════════════════════════════
repeat task.wait() until game:IsLoaded()
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local TS = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local CollectionService = game:GetService("CollectionService")
local VIM = pcall(game.GetService, game, "VirtualInputManager") and game:GetService("VirtualInputManager") or nil
local VU = pcall(game.GetService, game, "VirtualUser") and game:GetService("VirtualUser") or nil

local lp = Players.LocalPlayer
repeat task.wait() until lp and lp:FindFirstChild("PlayerGui")

if type(env.CuongDzHub) == "table" and type(env.CuongDzHub.Destroy) == "function" then
    pcall(env.CuongDzHub.Destroy)
end
if type(_G.CuongDzHubInstance) == "table" and type(_G.CuongDzHubInstance.Destroy) == "function" then
    pcall(_G.CuongDzHubInstance.Destroy)
end

local Remotes = RS:WaitForChild("Remotes", 15)
local CommF = Remotes and Remotes:WaitForChild("CommF_", 15)
assert(CommF, "CuongDzHub: Không tìm thấy Remotes.CommF_")

-- ═══════════════════════════════════════════════════════════════════════════
-- DỮ LIỆU TOẠ ĐỘ & MỤC TIÊU SEA 3
-- ═══════════════════════════════════════════════════════════════════════════
local SEA3_PLACES = { [7449423635] = true, [100117331123089] = true }
local TIKI_CENTER = Vector3.new(-16480, 110, 380)
local TIKI_FALLBACK_PATROL = {
    CFrame.new(-16218, 35, 145),
    CFrame.new(-16465, 58, 285),
    CFrame.new(-16740, 58, 220),
    CFrame.new(-16625, 115, 540),
    CFrame.new(-16310, 115, 590),
}
local TIKI_MOBS = {
    "Isle Outlaw", "Island Boy", "Sun-kissed Warrior", "Isle Champion",
    "Serpent Hunter", "Skull Slayer",
}
local GODHUMAN_NPC_CF = CFrame.new(5379, 1105, -6150)
local PLOKSTER_CASTLE_CF = CFrame.new(-5084, 316, -3156) -- Castle on the Sea (nơi NPC Plokster reset chỉ số đứng)
local CAKE_QUEEN_FALLBACKS = {
    CFrame.new(-710, 382, -11150),
    CFrame.new(-918, 65, -10859),
}
local HYDRA_FALLBACKS = {
    CFrame.new(5021, 178, -2011),
    CFrame.new(5730, 605, 200),
    CFrame.new(5289, 1012, 392),
}

-- ═══════════════════════════════════════════════════════════════════════════
-- TRẠNG THÁI CHUNG & QUẢN LÝ KẾT NỐI
-- ═══════════════════════════════════════════════════════════════════════════
local S = {
    Destroyed = false,
    Running = true,
    Hopping = false,
    Stage = "Khởi động",
    Status = "Đang chuẩn bị...",
    Buddy = "0",
    Bow = "0",
    BuddyTarget = 300,
    BowTarget = 250,
    StatsText = "Melee: ? | Defense: ? | Sword: ? | Gun: ?",
    FruitText = "🍎 Trái: sẵn sàng | Random: chờ",
    FruitStored = 0,
    FruitRolled = 0,
    FruitRandomInfo = "chờ",
    RefundTried = false,
    Rebalancing = false,
    HoldCFrame = nil,     -- Khóa vị trí lơ lửng trên không mượt mà qua AlignPosition
    IsFlying = false,
    FlightGoalPos = nil,
    FlightLookCF = nil,
    FlightSpeed = 220,
    SpawnConfirmedZone = nil,
    ConfirmedSpawnValues = {},
    AimTarget = nil,      -- BasePart mục tiêu đang ngắm cho Bow / Skill
    AimActive = false,
}

local conns = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    conns[#conns + 1] = c
    return c
end

local function say(stage, status)
    if stage then S.Stage = stage end
    if status then S.Status = status end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- TIỆN ÍCH NHÂN VẬT, VẬT LÝ, NOCLIP & GIỮ LƠ LỬNG
-- ═══════════════════════════════════════════════════════════════════════════
local activeTween = nil
local heldKey = nil

local function char() return lp.Character end
local function root()
    local c = char()
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function humanoid()
    local c = char()
    return c and c:FindFirstChildOfClass("Humanoid")
end
local function alive()
    local c = char()
    local h = c and c:FindFirstChildOfClass("Humanoid")
    local r = c and c:FindFirstChild("HumanoidRootPart")
    return c ~= nil and c.Parent ~= nil and h ~= nil and h.Health > 0 and r ~= nil
end

local function releaseHeldInput()
    if heldKey and VIM then
        pcall(function() VIM:SendKeyEvent(false, heldKey, false, game) end)
    end
    heldKey = nil
end

local function cancelTween()
    if activeTween then
        pcall(function() activeTween:Cancel() end)
        activeTween = nil
    end
    S.IsFlying = false
end

local function clearHoldPosition()
    S.HoldCFrame = nil
    if not S.IsFlying then
        S.FlightGoalPos = nil
        S.FlightLookCF = nil
    end
end

-- Bộ điều khiển bay & lơ lửng bằng AlignPosition + AlignOrientation (mượt 100%, không giật camera hay quẫy tay chân)
local moverRoot, moverHum, moverAtt, moverAlign, moverOrient = nil, nil, nil, nil, nil
local savedStand, savedAutoRotate = false, true

local function releaseFlightMover()
    if moverAlign then pcall(function() moverAlign:Destroy() end); moverAlign = nil end
    if moverOrient then pcall(function() moverOrient:Destroy() end); moverOrient = nil end
    if moverAtt then pcall(function() moverAtt:Destroy() end); moverAtt = nil end
    if moverHum and moverHum.Parent then
        pcall(function()
            moverHum.PlatformStand = savedStand
            moverHum.AutoRotate = savedAutoRotate
            moverHum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
            moverHum:SetStateEnabled(Enum.HumanoidStateType.Swimming, true)
            moverHum:SetStateEnabled(Enum.HumanoidStateType.Climbing, true)
            moverHum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
            moverHum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
        end)
    end
    if moverRoot and moverRoot.Parent then
        local oldBv = moverRoot:FindFirstChild("CuongDzStabilizer")
        if oldBv then oldBv:Destroy() end
        moverRoot.AssemblyLinearVelocity = Vector3.zero
        moverRoot.AssemblyAngularVelocity = Vector3.zero
    end
    moverRoot, moverHum = nil, nil
end

local function ensureFlightMover()
    local r, h = root(), humanoid()
    if not (r and h and alive()) then return false end

    if moverRoot ~= r or moverHum ~= h or not moverAlign or moverAlign.Parent ~= r
        or not moverOrient or moverOrient.Parent ~= r or not moverAtt or moverAtt.Parent ~= r then
        releaseFlightMover()
        moverRoot, moverHum = r, h
        savedStand, savedAutoRotate = h.PlatformStand, h.AutoRotate

        pcall(function()
            h:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
            h:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
            h:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
            h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
            h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
            if h.Sit then h.Sit = false end
            h.PlatformStand = true
            h.AutoRotate = false
        end)

        moverAtt = Instance.new("Attachment")
        moverAtt.Name = "CuongDzFlightAtt"
        moverAtt.Parent = r

        moverAlign = Instance.new("AlignPosition")
        moverAlign.Name = "CuongDzAlignPos"
        moverAlign.Mode = Enum.PositionAlignmentMode.OneAttachment
        moverAlign.Attachment0 = moverAtt
        moverAlign.MaxForce = 1e9
        moverAlign.Responsiveness = 200
        moverAlign.ApplyAtCenterOfMass = true
        moverAlign.Position = r.Position
        moverAlign.MaxVelocity = S.FlightSpeed or 275
        moverAlign.Parent = r

        moverOrient = Instance.new("AlignOrientation")
        moverOrient.Name = "CuongDzAlignRot"
        moverOrient.Mode = Enum.OrientationAlignmentMode.OneAttachment
        moverOrient.Attachment0 = moverAtt
        moverOrient.MaxTorque = 1e9
        moverOrient.Responsiveness = 200
        moverOrient.CFrame = r.CFrame.Rotation
        moverOrient.Parent = r
    end

    if h.Sit then h.Sit = false end
    h.PlatformStand = true
    h.AutoRotate = false

    -- Dừng animation rơi tự do / bơi / chạy quẫy tay chân khi đang bay đường dài
    if S.IsFlying then
        local animator = h:FindFirstChildOfClass("Animator")
        if animator then
            for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
                if tr.IsPlaying and (tr.Priority == Enum.AnimationPriority.Movement or tr.Priority == Enum.AnimationPriority.Core) then
                    pcall(function() tr:Stop(0.1) end)
                end
            end
        end
    end
    return true
end

local function setStabilizer(enable)
    if not (enable and S.Running and not S.Destroyed and alive()) then
        releaseFlightMover()
    else
        ensureFlightMover()
    end
end

local savedCollide = setmetatable({}, { __mode = "k" })
local function restoreCollisions()
    for part, orig in pairs(savedCollide) do
        if part and part.Parent then
            pcall(function() part.CanCollide = orig end)
        end
    end
    table.clear(savedCollide)
end

-- Neo LoDPosition giúp Roblox stream NPC "Set Home Point" và Boss từ xa ngay khi bay tới
local lodAnchorPart = nil
local function setLodAnchor(pos)
    if typeof(pos) ~= "Vector3" then return end
    if lodAnchorPart and lodAnchorPart.Parent then
        lodAnchorPart.Position = pos
        return
    end
    local p = Instance.new("Part")
    p.Name = "CuongDzStreamLOD"
    p.Anchored = true
    p.Transparency = 1
    p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
    p.Size = Vector3.new(1, 1, 1)
    p.Position = pos
    p.Parent = Workspace.CurrentCamera or Workspace
    pcall(function() CollectionService:AddTag(p, "LoDPosition") end)
    lodAnchorPart = p
end

local function clearLodAnchor()
    if lodAnchorPart then
        pcall(function() lodAnchorPart:Destroy() end)
        lodAnchorPart = nil
    end
end

connect(RunService.PreSimulation, function()
    if S.Destroyed or not S.Running then return end
    local c = char()
    if not c or not alive() then return end

    for _, p in ipairs(c:GetDescendants()) do
        if p:IsA("BasePart") then
            if savedCollide[p] == nil then savedCollide[p] = p.CanCollide end
            if p.CanCollide then p.CanCollide = false end
        end
    end

    local goalPos = S.FlightGoalPos or (S.HoldCFrame and S.HoldCFrame.Position)
    local lookCF = S.FlightLookCF or (S.HoldCFrame and S.HoldCFrame.Rotation)
    if goalPos and ensureFlightMover() then
        local r = moverRoot
        local dist = r and (r.Position - goalPos).Magnitude or 0
        moverAlign.Enabled = true
        -- TUYỆT ĐỐI KHÔNG gán thẳng r.CFrame vượt khoảng cách và luôn giới hạn vận tốc <= 230 khi cách xa > 18 studs
        -- để server Blox Fruits không bao giờ kích hoạt anti-cheat giật ngược về Castle on the Sea!
        if S.IsFlying or S.Hopping or dist > 18 then
            moverAlign.MaxVelocity = math.min(230, S.FlightSpeed or 220)
        else
            moverAlign.MaxVelocity = 300
        end
        moverAlign.Position = goalPos
        if lookCF then
            moverOrient.Enabled = true
            moverOrient.CFrame = lookCF
        end
    elseif moverAlign then
        local r = moverRoot
        if r then
            moverAlign.MaxVelocity = 220
            moverAlign.Position = r.Position
        end
    end
end)

-- Làm mới SimulationRadius định kỳ để gom quái mượt hơn
local nextSimAt = 0
local function refreshSimRadius()
    if os.clock() < nextSimAt then return end
    nextSimAt = os.clock() + 3
    pcall(function()
        if type(sethiddenproperty) == "function" then
            sethiddenproperty(lp, "SimulationRadius", math.huge)
            sethiddenproperty(lp, "MaxSimulationRadius", math.huge)
        end
    end)
end

-- Đặt vị trí nhân vật nhìn về mục tiêu mà KHÔNG BAO GIỜ bị suy biến NaN CFrame
local function safeLookCFrame(standPos, lookPos)
    local delta = lookPos - standPos
    if math.abs(delta.X) < 0.05 and math.abs(delta.Z) < 0.05 then
        standPos = standPos + Vector3.new(0, 0, 2.5)
    end
    return CFrame.lookAt(standPos, lookPos)
end

-- Khai báo trước hàm travel để positionNearTarget gọi được khi ở xa mục tiêu
local travel

local function positionNearTarget(targetPos, height, horizOffset, pitchToTarget)
    local r = root()
    if not r then return end
    local myPos = r.Position
    local flat = Vector3.new(myPos.X - targetPos.X, 0, myPos.Z - targetPos.Z)
    local dir = flat.Magnitude > 0.2 and flat.Unit or Vector3.new(0, 0, 1)
    local standPos = targetPos + Vector3.new(0, height, 0) + dir * math.max(1.2, horizOffset)
    if (myPos - standPos).Magnitude > 45 then
        travel(CFrame.new(standPos))
        r = root()
        if not r then return end
    end
    S.IsFlying = false
    -- Khi dùng Võ / Melee hover trên đầu: giữ nhân vật đứng thẳng tự nhiên, chỉ chúi góc nhìn 3D khi bắn Cung (pitchToTarget = true)
    local lookPos = pitchToTarget and targetPos or Vector3.new(targetPos.X, standPos.Y, targetPos.Z)
    local cf = safeLookCFrame(standPos, lookPos)
    S.HoldCFrame = cf
    S.FlightGoalPos = cf.Position
    S.FlightLookCF = cf.Rotation
    if ensureFlightMover() then
        moverAlign.Position = cf.Position
        moverOrient.CFrame = cf.Rotation
    end
end

-- Tự động bay lên trời +90 studs bằng vận tốc vật lý hợp lệ (KHÔNG teleport CFrame tức thời tránh giật về Castle)
local function checkLowHpRetreat(stageTitle, refPos)
    local h = humanoid()
    local r = root()
    if not (h and r and alive()) then return false end
    local maxHp = math.max(1, h.MaxHealth)
    local lowPct = tonumber(Cfg.LowHpEscapePct) or 0.35
    if (h.Health / maxHp) >= lowPct then return false end

    cancelTween()
    AimEngine:Clear()
    local safeOrigin = refPos or r.Position
    local skyPos = Vector3.new(safeOrigin.X, math.max(safeOrigin.Y, r.Position.Y) + 90, safeOrigin.Z)
    local skyCF = safeLookCFrame(skyPos, skyPos + Vector3.new(0, 0, -5))
    S.IsFlying = false
    S.HoldCFrame = skyCF
    S.FlightGoalPos = skyCF.Position
    S.FlightLookCF = skyCF.Rotation

    local resumePct = tonumber(Cfg.SafeHpResumePct) or 0.75
    while S.Running and not S.Destroyed and not S.Hopping and alive() do
        h = humanoid()
        r = root()
        if not (h and r) then break end
        local pct = h.Health / math.max(1, h.MaxHealth)
        if pct >= resumePct then break end
        S.HoldCFrame = skyCF
        S.FlightGoalPos = skyCF.Position
        S.FlightLookCF = skyCF.Rotation
        say(stageTitle, string.format("Máu thấp (%d%%) -> Đang bay lên cao hồi máu (%d%%)...",
            math.floor(pct * 100), math.floor(resumePct * 100)))
        task.wait(0.25)
    end
    return true
end

-- Bay vật lý siêu mượt ở tốc độ an toàn 220 (chống anti-cheat giật ngược về Castle on the Sea)
travel = function(targetCF)
    local r = root()
    if not (r and alive() and S.Running and not S.Hopping) then return false end
    cancelTween()
    local dest = targetCF.Position
    local startDist = (r.Position - dest).Magnitude
    if startDist <= 10 then
        local arriveCF = safeLookCFrame(dest, dest + Vector3.new(0, 0, -5))
        S.IsFlying = false
        S.HoldCFrame = arriveCF
        S.FlightGoalPos = dest
        S.FlightLookCF = arriveCF.Rotation
        return true
    end

    -- Khi bay đường dài xuyên đảo (> 800 studs), khóa cứng tốc độ <= 225 để server không bao giờ rollback vị trí
    local cfgSpeed = math.clamp(tonumber(Cfg.TweenSpeed) or 220, 90, 300)
    local speed = startDist > 800 and math.min(cfgSpeed, 225) or math.min(cfgSpeed, 250)
    S.FlightSpeed = speed
    S.HoldCFrame = nil
    S.IsFlying = true
    setLodAnchor(dest)
    ensureFlightMover()

    local prevPos = r.Position
    while S.Running and not S.Destroyed and not S.Hopping and alive() do
        r = root()
        if not r then break end
        local cur = r.Position

        -- Nếu bị server giật lùi đột ngột > 400 studs, dừng tại chỗ 0.5s để đồng bộ lại mốc vị trí với server
        if (cur - prevPos).Magnitude > 400 and (cur - dest).Magnitude > (prevPos - dest).Magnitude + 250 then
            S.FlightGoalPos = cur
            if moverAlign then moverAlign.Position = cur end
            r.AssemblyLinearVelocity = Vector3.zero
            task.wait(0.5)
            r = root()
            if not (r and S.Running and not S.Hopping and alive()) then break end
            cur = r.Position
            S.FlightSpeed = 210
        end
        prevPos = cur

        local delta = dest - cur
        local dist = delta.Magnitude
        if dist <= 10 then
            break
        end

        local flat = Vector3.new(delta.X, 0, delta.Z)
        local flatDist = flat.Magnitude
        local lookDir = flatDist > 0.5 and flat.Unit or Vector3.new(0, 0, -1)
        S.FlightLookCF = CFrame.lookAt(Vector3.zero, lookDir)

        -- Khi bay đường dài qua biển/đảo (> 140 studs), giữ độ cao hành trình >= 175 để không chạm mặt nước
        if flatDist > 140 and cur.Y < 165 and dest.Y < 165 then
            S.FlightGoalPos = Vector3.new(dest.X, 175, dest.Z)
        else
            S.FlightGoalPos = dest
        end

        task.wait(0.05)
    end

    S.IsFlying = false
    if alive() and S.Running and not S.Hopping then
        local finalCF = safeLookCFrame(dest, dest + Vector3.new(0, 0, -5))
        S.HoldCFrame = finalCF
        S.FlightGoalPos = dest
        S.FlightLookCF = finalCF.Rotation
        return true
    end
    return false
end

-- ═══════════════════════════════════════════════════════════════════════════
-- CHỌN PHE, SẴN SÀNG NHÂN VẬT & AUTO HAKI (BUSO + V3)
-- ═══════════════════════════════════════════════════════════════════════════
local nextTeamTry = 0
local function ensureTeamAndReady()
    local wanted = Cfg.SelectTeam == "Marines" and "Marines" or "Pirates"
    while S.Running and not S.Destroyed do
        if lp.Team and (lp.Team.Name == "Pirates" or lp.Team.Name == "Marines") then
            if alive() and lp:GetAttribute("LoadComplete") ~= false and lp:FindFirstChild("Data") then
                return true
            end
            say(nil, "Đang chờ nhân vật hồi sinh / tải dữ liệu...")
        else
            say("Chọn phe", "Đang vào phe " .. wanted .. "...")
            if os.clock() >= nextTeamTry then
                nextTeamTry = os.clock() + 1.2
                pcall(function() CommF:InvokeServer("SetTeam", wanted) end)
            end
        end
        task.wait(0.4)
    end
    return false
end

local nextBusoAt, nextV3At = 0, 0
local function maintainBuffs(inFight)
    local c = char()
    if not (c and alive()) then return end
    local now = os.clock()
    if not c:FindFirstChild("HasBuso") and now >= nextBusoAt then
        nextBusoAt = now + 1.5
        task.defer(function()
            pcall(function() CommF:InvokeServer("Buso") end)
        end)
    end
    if inFight and now >= nextV3At then
        nextV3At = now + 5
        local commE = Remotes and Remotes:FindFirstChild("CommE")
        if commE and commE:IsA("RemoteEvent") then
            pcall(function() commE:FireServer("ActivateAbility") end)
        end
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- HỆ THỐNG CHIA ĐỀU CHỈ SỐ (MÁU / NĂNG LƯỢNG / KIẾM / SÚNG)
-- ═══════════════════════════════════════════════════════════════════════════
-- Trong Blox Fruits:
--   Defense = Máu, Melee = Năng lượng (+Cận chiến), Sword = Kiếm, Gun = Súng
local STAT_ORDER = { "Defense", "Melee", "Sword", "Gun" }
local TARGET_STAT_SET = { Defense = true, Melee = true, Sword = true, Gun = true }
local cappedStats = {}
local lastLevelSeen = 0

local function readStatLevels()
    local data = lp:FindFirstChild("Data")
    local statsFolder = data and data:FindFirstChild("Stats")
    local ptsObj = data and data:FindFirstChild("Points")
    local lvObj = data and data:FindFirstChild("Level")
    local pts = ptsObj and tonumber(ptsObj.Value) or 0
    local playerLv = lvObj and tonumber(lvObj.Value) or 0
    if playerLv ~= lastLevelSeen then
        lastLevelSeen = playerLv
        table.clear(cappedStats)
    end
    local levels = {}
    local allFound = statsFolder ~= nil
    for _, name in ipairs(STAT_ORDER) do
        local node = statsFolder and statsFolder:FindFirstChild(name)
        local lv = node and node:FindFirstChild("Level")
        if lv and tonumber(lv.Value) then
            levels[name] = tonumber(lv.Value)
        else
            allFound = false
            levels[name] = 1
        end
    end
    -- Đọc thêm điểm nằm ngoài 4 dòng mục tiêu (vd: Demon Fruit / Trái Ác Quỷ)
    local extraFruitPts = 0
    if statsFolder then
        for _, child in ipairs(statsFolder:GetChildren()) do
            if not TARGET_STAT_SET[child.Name] then
                local lv = child:FindFirstChild("Level")
                local val = lv and tonumber(lv.Value) or 1
                if val > 1 then
                    extraFruitPts += (val - 1)
                end
            end
        end
    end
    if extraFruitPts > 0 then
        S.StatsText = string.format(
            "Melee %d | Def %d | Sword %d | Gun %d | Fruit %d (dư %d)",
            levels.Melee or 0, levels.Defense or 0, levels.Sword or 0, levels.Gun or 0, extraFruitPts + 1, pts
        )
    else
        S.StatsText = string.format(
            "Melee %d | Defense %d | Sword %d | Gun %d (dư %d)",
            levels.Melee or 0, levels.Defense or 0, levels.Sword or 0, levels.Gun or 0, pts
        )
    end
    return pts, levels, allFound, extraFruitPts
end

-- Thuật toán Water-Filling: bù các dòng thấp lên bằng nhau rồi chia đều phần dư 1:1:1:1
local function distributeStatsEvenly(allowDuringRebalance)
    if S.Rebalancing and not allowDuringRebalance then return end
    local pts, levels, allFound = readStatLevels()
    if not Cfg.AutoStats or pts <= 0 or not allFound then return end

    local cap = tonumber(Cfg.StatMaxCap) or 2800
    local active = {}
    for _, name in ipairs(STAT_ORDER) do
        if not cappedStats[name] and levels[name] < cap then
            active[#active + 1] = { Name = name, Val = levels[name], Add = 0 }
        end
    end
    if #active == 0 then return end

    table.sort(active, function(a, b) return a.Val < b.Val end)
    local rem = pts

    -- Bước 1: nâng các chỉ số đang thấp hơn lên ngang bằng chỉ số tiếp theo
    for i = 1, #active - 1 do
        local gap = math.min(cap, active[i + 1].Val) - active[i].Val
        if gap > 0 then
            local cost = gap * i
            if rem >= cost then
                for j = 1, i do
                    active[j].Val += gap
                    active[j].Add += gap
                end
                rem -= cost
            else
                local each = math.floor(rem / i)
                local extra = rem % i
                for j = 1, i do
                    local gain = each + (j <= extra and 1 or 0)
                    active[j].Val += gain
                    active[j].Add += gain
                end
                rem = 0
                break
            end
        end
    end

    -- Bước 2: khi tất cả đã bằng nhau, chia đều toàn bộ điểm còn lại cho 4 dòng
    if rem > 0 then
        local n = #active
        local each = math.floor(rem / n)
        local extra = rem % n
        for j = 1, n do
            local room = math.max(0, cap - active[j].Val)
            local gain = math.min(room, each + (j <= extra and 1 or 0))
            active[j].Val += gain
            active[j].Add += gain
        end
    end

    -- Bước 3: gửi lệnh cộng điểm và kiểm tra chạm trần thực tế của game
    for _, item in ipairs(active) do
        if item.Add > 0 and S.Running and not S.Destroyed then
            local before = levels[item.Name]
            pcall(function() CommF:InvokeServer("AddPoint", item.Name, item.Add) end)
            task.wait(0.08)
            local _, afterLevels = readStatLevels()
            if (afterLevels[item.Name] or before) <= before then
                cappedStats[item.Name] = true
            end
        end
    end
    readStatLevels()
end

-- ═══════════════════════════════════════════════════════════════════════════
-- QUẢN LÝ TÚI ĐỒ, LOAD ITEM TỪ KHO & ĐỌC MASTERY CHÍNH XÁC
-- ═══════════════════════════════════════════════════════════════════════════
local invCache, invMastery, invAt = {}, {}, 0

local function findTool(name)
    local c = char()
    if c then
        local t = c:FindFirstChild(name)
        if t and t:IsA("Tool") then return t end
    end
    local bp = lp:FindFirstChildOfClass("Backpack")
    if bp then
        local t = bp:FindFirstChild(name)
        if t and t:IsA("Tool") then return t end
    end
    return nil
end

local function findToolByTip(tipName)
    for _, container in ipairs({ char(), lp:FindFirstChildOfClass("Backpack") }) do
        if container then
            for _, t in ipairs(container:GetChildren()) do
                if t:IsA("Tool") and (t.ToolTip == tipName or t:GetAttribute("WeaponType") == tipName) then
                    return t
                end
            end
        end
    end
    return nil
end

local function refreshInventory(force)
    if not force and os.clock() - invAt < 3.5 then return end
    local ok, list = pcall(function() return CommF:InvokeServer("getInventory") end)
    if ok and type(list) == "table" then
        invAt = os.clock()
        table.clear(invCache)
        table.clear(invMastery)
        for _, it in pairs(list) do
            if type(it) == "table" and type(it.Name) == "string" then
                invCache[it.Name] = true
                if tonumber(it.Mastery) then invMastery[it.Name] = tonumber(it.Mastery) end
            end
        end
    end
end

local function hasItem(name, forceRefresh)
    if findTool(name) then return true end
    refreshInventory(forceRefresh)
    return invCache[name] == true
end

local function getMastery(name)
    local t = findTool(name)
    if t then
        local lv = t:FindFirstChild("Level")
        local val = (lv and tonumber(lv.Value)) or tonumber(t:GetAttribute("Level"))
        if val then return val end
    end
    refreshInventory(false)
    return invMastery[name] or 0
end

local function updateMasteryDisplay()
    S.Buddy = tostring(getMastery("Buddy Sword"))
    local bowName = hasItem("Venom Bow", false) and "Venom Bow" or (hasItem("Serpent Bow", false) and "Serpent Bow" or "Venom Bow")
    S.Bow = tostring(getMastery(bowName))
end

-- Lấy vũ khí từ kho (Inventory) ra thanh công cụ (Backpack) rồi cầm lên tay
local lastLoadAt = {}
local function ensureEquipped(name)
    local c, h = char(), humanoid()
    if not (c and h and h.Health > 0) then return nil end
    local inHand = c:FindFirstChild(name)
    if inHand and inHand:IsA("Tool") then return inHand end

    local inBag = lp:FindFirstChildOfClass("Backpack") and lp.Backpack:FindFirstChild(name)
    if not inBag and hasItem(name, false) and os.clock() - (lastLoadAt[name] or 0) > 2.5 then
        lastLoadAt[name] = os.clock()
        pcall(function() CommF:InvokeServer("LoadItem", name) end)
        local waitUntil = os.clock() + 1.2
        repeat
            task.wait(0.08)
            inBag = lp:FindFirstChildOfClass("Backpack") and lp.Backpack:FindFirstChild(name)
        until inBag or os.clock() >= waitUntil
    end

    if inBag and inBag:IsA("Tool") then
        pcall(function() h:EquipTool(inBag) end)
        local deadline = os.clock() + 0.5
        repeat
            task.wait(0.04)
            inHand = c:FindFirstChild(name)
        until inHand or os.clock() >= deadline
        return inHand
    end
    return c:FindFirstChild(name)
end

-- ═══════════════════════════════════════════════════════════════════════════
-- HỆ THỐNG AIM CHUẨN (MOUSE HOOK + HITSCAN SHOOTTYPES + CAMERA AIM)
-- Dùng cho Venom Bow (M1) & Skill vũ khí — TỰ ĐỘNG TẮT HOÀN TOÀN KHI DÙNG VÕ (MELEE)
-- ═══════════════════════════════════════════════════════════════════════════
local function isMeleeTool(tool)
    if not (tool and tool:IsA("Tool")) then return false end
    local tip = tostring(tool.ToolTip or "")
    local wt = tostring(tool:GetAttribute("WeaponType") or "")
    return tip == "Melee" or tip == "Combat" or wt == "Melee"
end

local AimEngine = { InstalledMouse = false, InstalledShoot = false }

local function getAimPart()
    local c = lp.Character
    local held = c and c:FindFirstChildOfClass("Tool")
    if held and isMeleeTool(held) and Cfg.MeleeAim ~= true then
        return nil
    end
    local p = S.AimTarget
    if S.AimActive and typeof(p) == "Instance" and p:IsA("BasePart") and p.Parent then
        local m = p.Parent
        local h = m:FindFirstChildOfClass("Humanoid")
        if h and h.Health > 0 then return p end
    end
    return nil
end

function AimEngine:Install()
    -- 1. Hook ReplicatedStorage.Mouse để mọi skill & súng đọc Mouse.Hit / Mouse.Target đều hướng thẳng vào quái
    if not self.InstalledMouse and type(getrawmetatable) == "function" then
        task.spawn(function()
            local mouseMod = RS:FindFirstChild("Mouse") or RS:WaitForChild("Mouse", 12)
            local okMouse, realMouse = pcall(function() return lp:GetMouse() end)
            if not (mouseMod and okMouse and realMouse) then return end
            local okReq, mouseTbl = pcall(require, mouseMod)
            if not okReq or type(mouseTbl) ~= "table" then return end
            local mt = getrawmetatable(mouseTbl)
            if type(mt) ~= "table" then return end
            local locked = type(isreadonly) == "function" and isreadonly(mt)
            if locked and type(setreadonly) ~= "function" then return end

            local oldIdx = mt.__index
            local saved = {
                Hit = rawget(mouseTbl, "Hit"),
                Target = rawget(mouseTbl, "Target"),
                X = rawget(mouseTbl, "X"),
                Y = rawget(mouseTbl, "Y"),
            }
            local function newIdx(tbl, key)
                if not S.Destroyed and S.Running and tbl == mouseTbl
                    and (key == "Hit" or key == "Target" or key == "X" or key == "Y") then
                    local part = getAimPart()
                    if part then
                        if key == "Target" then return part end
                        local cam = Workspace.CurrentCamera
                        local pt = part.Position + Vector3.new(0, 0.15, 0)
                        if key == "Hit" then
                            return cam and CFrame.new(pt, cam.CFrame.Position) * CFrame.Angles(0, math.pi, 0) or CFrame.new(pt)
                        end
                        if cam then
                            local v = cam:WorldToViewportPoint(pt)
                            return key == "X" and v.X or v.Y
                        end
                    end
                    if saved[key] ~= nil then return saved[key] end
                    return realMouse[key]
                end
                if type(oldIdx) == "function" then return oldIdx(tbl, key) end
                if type(oldIdx) == "table" then return oldIdx[key] end
            end

            if locked then setreadonly(mt, false) end
            local okSet = pcall(function()
                mt.__index = newIdx
                rawset(mouseTbl, "Hit", nil)
                rawset(mouseTbl, "Target", nil)
                rawset(mouseTbl, "X", nil)
                rawset(mouseTbl, "Y", nil)
            end)
            if locked then setreadonly(mt, true) end
            if okSet then
                self.InstalledMouse = true
                self.CleanupMouse = function()
                    if locked then setreadonly(mt, false) end
                    pcall(function()
                        if mt.__index == newIdx then mt.__index = oldIdx end
                        for k, v in pairs(saved) do rawset(mouseTbl, k, v) end
                    end)
                    if locked then setreadonly(mt, true) end
                end
            end
        end)
    end

    -- 2. Hook ShootTypes (HitscanSingleShot & Custom) cho đòn bắn thường M1 của cung / súng
    local hookFn = env.hookfunction or hookfunction or env.replaceclosure or replaceclosure
    if not self.InstalledShoot and type(hookFn) == "function" then
        self.InstalledShoot = true
        task.spawn(function()
            local mods = RS:FindFirstChild("Modules") or RS:WaitForChild("Modules", 12)
            local cu = mods and (mods:FindFirstChild("CombatUtil") or mods:WaitForChild("CombatUtil", 12))
            local st = cu and (cu:FindFirstChild("ShootTypes") or cu:WaitForChild("ShootTypes", 12))
            if not st then return end

            for _, shootName in ipairs({ "HitscanSingleShot", "Custom" }) do
                local sm = st:FindFirstChild(shootName) or st:WaitForChild(shootName, 5)
                local okReq, handler = pcall(function() return sm and require(sm) end)
                if okReq and type(handler) == "function" then
                    local regKey = "_CuongDzShootHook_" .. shootName
                    local entry = env[regKey]
                    if not (type(entry) == "table" and entry.Source == handler and type(entry.Original) == "function") then
                        entry = { Source = handler, Active = nil, Original = nil }
                        local okH, orig = pcall(hookFn, handler, function(payload, weaponData, ...)
                            local act = entry.Active
                            local part = act and act()
                            if part and type(payload) == "table" and not payload.AttackerIsMob then
                                local myChar = lp.Character
                                if not payload.AttackerCharacter or payload.AttackerCharacter == myChar then
                                    payload.TargetPosition = part.Position
                                    payload.Angles = nil
                                end
                            end
                            return entry.Original(payload, weaponData, ...)
                        end)
                        if okH and type(orig) == "function" then
                            entry.Original = orig
                            env[regKey] = entry
                        end
                    end
                    if entry and entry.Original then
                        entry.Active = function()
                            if not S.Destroyed and S.Running then return getAimPart() end
                        end
                    end
                end
            end
        end)
    end
end

function AimEngine:Lock(part)
    local c = lp.Character
    local held = c and c:FindFirstChildOfClass("Tool")
    if held and isMeleeTool(held) and Cfg.MeleeAim ~= true then
        self:Clear()
        return
    end
    S.AimTarget = part
    S.AimActive = part ~= nil
    if part and Cfg.CameraAim then
        local cam = Workspace.CurrentCamera
        if cam and (part.Position - cam.CFrame.Position).Magnitude > 0.5 then
            cam.CFrame = CFrame.lookAt(cam.CFrame.Position, part.Position)
        end
    end
end

function AimEngine:Clear()
    S.AimTarget = nil
    S.AimActive = false
end

function AimEngine:Destroy()
    self:Clear()
    if self.CleanupMouse then pcall(self.CleanupMouse) end
    for _, shootName in ipairs({ "HitscanSingleShot", "Custom" }) do
        local entry = env["_CuongDzShootHook_" .. shootName]
        if type(entry) == "table" then entry.Active = nil end
    end
end

AimEngine:Install()

-- ═══════════════════════════════════════════════════════════════════════════
-- HỆ THỐNG CHIẾN ĐẤU: KILL AURA MELEE NÂNG CAO + AIM BẮN CUNG + DÙNG SKILL
-- ═══════════════════════════════════════════════════════════════════════════
local CombatController = nil
local nextControllerCheck = 0
local RegAttack, RegHit = nil, nil
local nextNetCheck = 0

local function getCombatController()
    if CombatController then return CombatController end
    if os.clock() < nextControllerCheck then return nil end
    nextControllerCheck = os.clock() + 2
    local folder = RS:FindFirstChild("Controllers")
    local mod = folder and folder:FindFirstChild("CombatController")
    if mod and mod:IsA("ModuleScript") then
        local ok, val = pcall(require, mod)
        if ok and type(val) == "table" and type(val.Attack) == "function" then
            CombatController = val
        end
    end
    return CombatController
end

local function resolveNetRemotes()
    if RegAttack and RegHit then return RegAttack, RegHit end
    if os.clock() < nextNetCheck then return RegAttack, RegHit end
    nextNetCheck = os.clock() + 3
    local mods = RS:FindFirstChild("Modules")
    local netContainer = mods and mods:FindFirstChild("Net")
    if netContainer then
        RegAttack = RegAttack or netContainer:FindFirstChild("RE/RegisterAttack")
        RegHit = RegHit or netContainer:FindFirstChild("RE/RegisterHit")
        if (not RegAttack or not RegHit) and netContainer:IsA("ModuleScript") then
            pcall(function()
                local netMod = require(netContainer)
                if type(netMod) == "table" and type(netMod.RemoteEvent) == "function" then
                    RegAttack = RegAttack or netMod:RemoteEvent("RegisterAttack")
                    RegHit = RegHit or netMod:RemoteEvent("RegisterHit")
                end
            end)
        end
    end
    return RegAttack, RegHit
end

-- Gọi CombatController:Attack ở Thread Identity 2 (chuẩn cơ chế client Blox Fruits hiện tại)
local function callNativeAttack(tool)
    local ctrl = getCombatController()
    if not (ctrl and tool and tool.Parent == char()) then return false end
    local getId = getthreadidentity or getidentity
    local setId = setthreadidentity or setidentity
    local prev, changed = nil, false
    if type(getId) == "function" and type(setId) == "function" then
        local ok, cur = pcall(getId)
        if ok and type(cur) == "number" and cur ~= 2 then
            if pcall(setId, 2) then
                prev = cur
                changed = true
            end
        end
    end
    local ok, res = pcall(ctrl.Attack, ctrl, tool, { UserInputType = Enum.UserInputType.MouseButton1 })
    if changed then pcall(setId, prev) end
    return ok and res ~= false
end

local function isValidMob(m)
    if not (m and m.Parent) then return false end
    local h = m:FindFirstChildOfClass("Humanoid")
    local r = m:FindFirstChild("HumanoidRootPart")
    return h ~= nil and h.Health > 0 and r ~= nil
end

-- Mở rộng hitbox quái phía Client (Massless + không va chạm) để đứng cao 19.5 studs vẫn chém trúng 100%
local mobGroundY = setmetatable({}, { __mode = "k" })

local function getMobGroundPos(m)
    local mr = m and m:FindFirstChild("HumanoidRootPart")
    if not mr then return Vector3.zero end
    if mobGroundY[m] == nil and mr.Size.Y < 10 then
        mobGroundY[m] = mr.Position.Y
    end
    local gy = mobGroundY[m] or mr.Position.Y
    return Vector3.new(mr.Position.X, gy, mr.Position.Z)
end

local function expandMobHitbox(m, isBoss)
    if not isValidMob(m) then return end
    local mr = m.HumanoidRootPart
    local mh = m:FindFirstChildOfClass("Humanoid")
    if mobGroundY[m] == nil and mr.Size.Y < 10 then
        mobGroundY[m] = mr.Position.Y
    end
    pcall(function()
        local sz = tonumber(Cfg.MobHitboxSize) or 36
        mr.CanCollide = false
        mr.Massless = true
        mr.Transparency = 1
        if mr.Size.X < sz then
            mr.Size = Vector3.new(sz, sz, sz)
        end
        if mh and not isBoss then
            mh.WalkSpeed = 0
            mh.JumpPower = 0
            mh.AutoRotate = false
            mh.PlatformStand = true
        end
    end)
end

-- KILL AURA MELEE / SWORD NÂNG CAO (ĐỨNG CAO AN TOÀN VẪN GÂY SÁT THƯƠNG ĐẦY ĐỦ):
local lastAuraSwing = 0
local function performMeleeKillAura(tool, priorityMobs, isBossFight)
    local r = root()
    if not (r and tool and tool.Parent == char()) then return end

    -- Thu thập toàn bộ quái sống trong bán kính KillAuraRange
    local range = tonumber(Cfg.KillAuraRange) or 60
    local seen, hitList = {}, {}
    local function addMob(m)
        if m and not seen[m] and isValidMob(m) then
            local mr = m.HumanoidRootPart
            if (mr.Position - r.Position).Magnitude <= range then
                seen[m] = true
                expandMobHitbox(m, isBossFight or m.Name:find("Boss", 1, true) ~= nil)
                local hitPart = mr or m:FindFirstChild("Head")
                hitList[#hitList + 1] = { m, hitPart }
            end
        end
    end

    if type(priorityMobs) == "table" then
        for _, m in ipairs(priorityMobs) do addMob(m) end
    end
    local enemies = Workspace:FindFirstChild("Enemies")
    if enemies then
        for _, m in ipairs(enemies:GetChildren()) do addMob(m) end
    end
    if #hitList == 0 then return end

    -- Tắt Aim khi đánh thường Võ / Kiếm (Kill Aura M1 dùng hitbox + RegisterHit trực tiếp, không khoá camera người chơi)
    AimEngine:Clear()

    -- Lớp 1: Native CombatController:Attack (chuẩn Blox Fruits bản mới)
    local now = os.clock()
    local nativeOk = false
    if now - lastAuraSwing >= 0.11 then
        lastAuraSwing = now
        nativeOk = callNativeAttack(tool)
    end

    -- Lớp 2: Net RegisterAttack + Multi-target RegisterHit (đánh trúng toàn bộ quái gom cùng lúc)
    local regAtk, regHit = resolveNetRemotes()
    if regAtk and regHit then
        pcall(function()
            local extraTargets = {}
            for i = 2, #hitList do extraTargets[#extraTargets + 1] = hitList[i] end
            regAtk:FireServer(0)
            regHit:FireServer(hitList[1][2], #extraTargets > 0 and extraTargets or hitList)
        end)
    end

    -- Lớp 3: Hỗ trợ CombatFramework cũ (nếu bản game còn dùng activeController) + Tool:Activate()
    pcall(function()
        local ps = lp:FindFirstChild("PlayerScripts")
        local cfScript = ps and ps:FindFirstChild("CombatFramework")
        if cfScript and type(getsenv) == "function" then
            local senv = getsenv(cfScript)
            local upv = type(debug) == "table" and debug.getupvalues or getupvalues
            if senv and senv._G and upv and type(senv._G.SendHitsToServer) == "function" then
                local parts = {}
                for _, item in ipairs(hitList) do parts[#parts + 1] = item[2] end
                senv._G.SendHitsToServer(parts[1], { table.unpack(parts, 2) })
            end
        end
    end)
    pcall(function() tool:Activate() end)
    if not nativeOk and VU then
        local cam = Workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        -- Click ở vùng thấp màn hình để không bao giờ chạm vào HUD
        pcall(function() VU:ClickButton1(Vector2.new(vp.X * 0.5, vp.Y * 0.85)) end)
    end
end

-- AIM & ĐÒN ĐÁNH THƯỜNG CỦA CUNG / SÚNG (Venom Bow M1)
local lastBowShot = 0
local function performBowNormalAttack(tool, mob)
    if not (tool and tool.Parent == char() and isValidMob(mob)) then return end
    local targetPart = mob:FindFirstChild("HumanoidRootPart") or mob:FindFirstChild("Head")
    if not targetPart then return end

    -- Khoá mục tiêu qua Mouse Hook + ShootTypes Hitscan Hook + Camera
    AimEngine:Lock(targetPart)

    if tool:GetAttribute("IsReloading_Client") == true then return end
    local now = os.clock()
    if now - lastBowShot < 0.14 then return end
    lastBowShot = now

    -- Ưu tiên 1: Native CombatController:Attack (tự nạp đạn & đi qua ShootTypes hook không chạm vào UI)
    local beforeShots = tonumber(tool:GetAttribute("LocalTotalShots"))
    local fired = callNativeAttack(tool)
    local afterShots = tonumber(tool:GetAttribute("LocalTotalShots"))
    if fired and beforeShots and afterShots and afterShots > beforeShots then
        return
    end

    -- Ưu tiên 2: Remote trực tiếp của cung/súng + Tool:Activate() nếu bản game dùng remote cũ
    pcall(function() tool:Activate() end)
    local lcr = tool:FindFirstChild("LeftClickRemote")
    local myR = root()
    if lcr and lcr:IsA("RemoteEvent") and myR then
        local dir = (targetPart.Position - myR.Position).Unit
        pcall(function() lcr:FireServer(dir, 1) end)
    else
        local re = tool:FindFirstChild("RemoteEvent")
        if re and re:IsA("RemoteEvent") then
            pcall(function() re:FireServer(targetPart.Position) end)
        end
    end
    if not fired and VU then
        local cam = Workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
        pcall(function() VU:ClickButton1(Vector2.new(vp.X * 0.5, vp.Y * 0.85)) end)
    end
end

-- KIỂM TRA COOLDOWN UI & DÙNG SKILL CÓ AIM (không spam mù làm kẹt đòn đánh thường)
local skillNextTry = {}
local function isSkillReadyOnHUD(tool, key)
    local pg = lp:FindFirstChildOfClass("PlayerGui")
    local main = pg and pg:FindFirstChild("Main")
    local skills = main and main:FindFirstChild("Skills")
    local frame = skills and skills:FindFirstChild(tool.Name)
    if not frame then return true end
    local slot = frame:FindFirstChild(key)
    if not slot then return false end
    local cd = slot:FindFirstChild("Cooldown")
    if cd and cd:IsA("GuiObject") and cd.Size.X.Scale > 0.05 then
        return false
    end
    return true
end

local function tryCastAimedSkills(tool, targetPart, keys)
    if not (VIM and tool and tool.Parent == char() and targetPart and type(keys) == "table") then return end
    local c = char()
    if c and (c:GetAttribute("Busy") == true or c:GetAttribute("Stun") == true) then return end

    for _, k in ipairs(keys) do
        local id = tool.Name .. "_" .. k
        if os.clock() >= (skillNextTry[id] or 0) and isSkillReadyOnHUD(tool, k) then
            skillNextTry[id] = os.clock() + 1.4
            if not isMeleeTool(tool) or Cfg.MeleeAim == true then
                AimEngine:Lock(targetPart)
            else
                AimEngine:Clear()
            end
            heldKey = Enum.KeyCode[k]
            pcall(function() VIM:SendKeyEvent(true, heldKey, false, game) end)
            task.wait(0.06)
            releaseHeldInput()
            break -- Mỗi nhịp chỉ tung 1 skill để không chặn đòn M1
        end
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- GOM QUÁI 2 CON 1 LẦN TẠI ĐẢO TIKI & TUẦN TRA BÃI QUÁI
-- ═══════════════════════════════════════════════════════════════════════════
local mobBlacklist = setmetatable({}, { __mode = "k" })

local function isMobBlacklisted(m)
    local exp = mobBlacklist[m]
    if not exp then return false end
    if os.clock() >= exp then
        mobBlacklist[m] = nil
        return false
    end
    return true
end

local function matchesNameList(name, list)
    for _, pat in ipairs(list) do
        if name == pat or name:find(pat, 1, true) then return true end
    end
    return false
end

-- Tự động quét workspace._WorldOrigin.EnemySpawns để lấy toạ độ bãi quái Tiki chính xác 100%
local cachedTikiPatrol = nil
local function getTikiPatrolPoints()
    if cachedTikiPatrol and #cachedTikiPatrol > 0 then return cachedTikiPatrol end
    local points = {}
    local origin = Workspace:FindFirstChild("_WorldOrigin")
    local spawns = origin and origin:FindFirstChild("EnemySpawns")
    if spawns then
        for _, sp in ipairs(spawns:GetChildren()) do
            if sp:IsA("BasePart") then
                if matchesNameList(sp.Name, TIKI_MOBS) or (sp.Position - TIKI_CENTER).Magnitude <= Cfg.TikiSearchRadius then
                    local tooClose = false
                    for _, existing in ipairs(points) do
                        if (existing.Position - sp.Position).Magnitude < 55 then
                            tooClose = true
                            break
                        end
                    end
                    if not tooClose then
                        points[#points + 1] = CFrame.new(sp.Position + Vector3.new(0, 25, 0))
                    end
                end
            end
        end
    end
    if #points > 0 then
        cachedTikiPatrol = points
        return points
    end
    return TIKI_FALLBACK_PATROL
end

local function getAliveTikiMobs()
    local list = {}
    local r = root()
    local enemies = Workspace:FindFirstChild("Enemies")
    if not (r and enemies) then return list end
    for _, m in ipairs(enemies:GetChildren()) do
        if isValidMob(m) and not isMobBlacklisted(m) and not m.Name:find("Boss", 1, true) then
            local pos = m.HumanoidRootPart.Position
            if matchesNameList(m.Name, TIKI_MOBS) or (pos - TIKI_CENTER).Magnitude <= Cfg.TikiSearchRadius then
                list[#list + 1] = m
            end
        end
    end
    table.sort(list, function(a, b)
        return (a.HumanoidRootPart.Position - r.Position).Magnitude < (b.HumanoidRootPart.Position - r.Position).Magnitude
    end)
    return list
end

-- Chọn đúng 2 con quái 1 lần: con gần người chơi nhất + con thứ 2 gần con thứ 1 nhất
local function pickMobPair(mobs, fixedFirst)
    local a = (fixedFirst and isValidMob(fixedFirst) and not isMobBlacklisted(fixedFirst)) and fixedFirst or mobs[1]
    if not a then return nil, nil end
    local pa = a.HumanoidRootPart.Position
    local bestB, bestDist = nil, tonumber(Cfg.BringPairRadius) or 240
    for _, m in ipairs(mobs) do
        if m ~= a and isValidMob(m) and not isMobBlacklisted(m) then
            local d = (m.HumanoidRootPart.Position - pa).Magnitude
            if d <= bestDist then
                bestB, bestDist = m, d
            end
        end
    end
    return a, bestB
end

-- Gom 2 con quái sát vào điểm neo chung dưới mặt đất (khóa PlatformStand để quái không bị đẩy lên cao)
local function bringMobPair(a, b, anchorPos)
    refreshSimRadius()
    local function lockMob(m, offset)
        if not isValidMob(m) then return end
        expandMobHitbox(m, false)
        local mr = m.HumanoidRootPart
        local mh = m:FindFirstChildOfClass("Humanoid")
        local targetGround = Vector3.new(anchorPos.X + offset.X, mobGroundY[m] or anchorPos.Y, anchorPos.Z + offset.Z)
        pcall(function()
            mr.CanCollide = false
            mr.AssemblyLinearVelocity = Vector3.zero
            mr.AssemblyAngularVelocity = Vector3.zero
            if (Vector3.new(mr.Position.X, targetGround.Y, mr.Position.Z) - targetGround).Magnitude <= (tonumber(Cfg.BringPairRadius) or 240) then
                mr.CFrame = CFrame.new(targetGround)
            end
            if mh then
                mh.WalkSpeed = 0
                mh.JumpPower = 0
                mh.AutoRotate = false
                mh.PlatformStand = true
                if mh.Sit then mh.Sit = false end
            end
        end)
    end
    if a and b and isValidMob(a) and isValidMob(b) then
        lockMob(a, Vector3.new(-1.1, 0, 0))
        lockMob(b, Vector3.new(1.1, 0, 0))
    elseif a and isValidMob(a) then
        lockMob(a, Vector3.zero)
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- HỆ THỐNG HOP SERVER (KHI BOSS KHÔNG RA HOẶC ĐÁNH XONG KHÔNG RỚT ĐỒ)
-- Luồng: lên trời -> quét __ServerBrowser (song song) -> teleport 1 server -> chờ xác nhận
--        -> chỉ thử lại khi THẬT SỰ thất bại (không spam teleport) -> tự chạy lại script ở server mới
-- ═══════════════════════════════════════════════════════════════════════════
local hopServer = (function()
local hopScope = tostring(lp.UserId) .. "_" .. tostring(game.PlaceId)
local hopFile = "CuongDzHub_HopHistory_" .. hopScope .. ".json"
local visitedJobs = {}
local hopAttempt = nil

local function validJobId(id)
    return type(id) == "string" and #id > 20 and #id <= 128 and not id:find("[^%w%-]")
end

local function pruneVisited()
    local now = os.time()
    for id, exp in pairs(visitedJobs) do
        if not validJobId(id) or type(exp) ~= "number" or exp ~= exp or exp <= now or exp > now + 86400 then
            visitedJobs[id] = nil
        end
    end
end

if type(readfile) == "function" then
    pcall(function()
        local raw = readfile(hopFile)
        if type(raw) == "string" and #raw > 2 and #raw < 400000 then
            local data = HttpService:JSONDecode(raw)
            if type(data) == "table" then visitedJobs = data end
        end
    end)
end

local function rememberServer(jobId, ttl)
    if not validJobId(jobId) then return end
    visitedJobs[jobId] = os.time() + (ttl or 900)
    pruneVisited()
    if type(writefile) == "function" then
        pcall(function() writefile(hopFile, HttpService:JSONEncode(visitedJobs)) end)
    end
end
rememberServer(game.JobId, 3600)

local function isVisited(id)
    local exp = visitedJobs[id]
    return exp ~= nil and exp > os.time()
end

local function shuffleList(list)
    for i = #list, 2, -1 do
        local j = math.random(1, i)
        list[i], list[j] = list[j], list[i]
    end
end

-- Đọc trạng thái combat từ HUD ("RISK" = đang có bounty nguy hiểm, "COMBAT" = đang combat)
local function readCombatStatus()
    local pg = lp:FindFirstChildOfClass("PlayerGui")
    local main = pg and pg:FindFirstChild("Main")
    local bottom = main and main:FindFirstChild("BottomHUDList")
    local widget = bottom and bottom:FindFirstChild("InCombat")
    if not (widget and widget:IsA("GuiObject")) then return "NONE" end
    if not widget.Visible then return "SAFE" end
    for _, d in ipairs(widget:GetDescendants()) do
        if d:IsA("TextLabel") and d.Visible and tostring(d.Text):lower():find("at risk", 1, true) then
            return "RISK"
        end
    end
    return "COMBAT"
end

-- Tìm file script trong workspace của executor để queue_on_teleport chạy lại sau khi hop
local RESUME_MARKER = "CuongDzHub | Auto Farm"
local function readScriptIfOurs(path)
    local ok, src = pcall(readfile, path)
    if ok and type(src) == "string" and #src > 1000 and src:find(RESUME_MARKER, 1, true) then
        return path
    end
end

local function findOwnScriptFile()
    if type(readfile) ~= "function" then return nil end
    if type(Cfg.ScriptFile) == "string" and Cfg.ScriptFile ~= "" then
        local p = readScriptIfOurs(Cfg.ScriptFile)
        if p then return p end
    end
    if type(env.CuongScriptFile) == "string" then
        local p = readScriptIfOurs(env.CuongScriptFile)
        if p then return p end
    end
    for _, fname in ipairs({ "CuongDzHub_Farm.lua", "CuongDzHub.lua", "CuongDzHub_Farm.txt", "CuongDzHub.txt" }) do
        local p = readScriptIfOurs(fname)
        if p then env.CuongScriptFile = p return p end
    end
    if type(listfiles) == "function" then
        local okList, files = pcall(listfiles, "")
        if okList and type(files) == "table" then
            local checked = 0
            for _, path in ipairs(files) do
                if type(path) == "string" and (path:lower():match("%.lua$") or path:lower():match("%.txt$")) then
                    checked += 1
                    if checked > 120 then break end
                    local p = readScriptIfOurs(path)
                    if p then env.CuongScriptFile = p return p end
                end
            end
        end
    end
    return nil
end

-- Trả về true nếu đã đăng ký chạy lại script ở server mới
local function queueAutoResume()
    local qFn = (type(queue_on_teleport) == "function" and queue_on_teleport)
        or (type(queueonteleport) == "function" and queueonteleport)
        or (type(syn) == "table" and type(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
        or (type(fluxus) == "table" and type(fluxus.queue_on_teleport) == "function" and fluxus.queue_on_teleport)
        or (type(env.queue_on_teleport) == "function" and env.queue_on_teleport)
    if not qFn then
        S.ResumeInfo = "Resume: executor không hỗ trợ queue_on_teleport"
        return false
    end

    local okJson, cfgJson = pcall(function() return HttpService:JSONEncode(Cfg) end)
    if not okJson then cfgJson = "{}" end
    local guard = "local e=getgenv();if e.CuongResumedJob==game.JobId then return end;e.CuongResumedJob=game.JobId;"
    local head = "repeat task.wait() until game:IsLoaded();task.wait(2);"

    local code
    if type(Cfg.ScriptURL) == "string" and Cfg.ScriptURL:match("^https?://") then
        code = string.format(
            "%s%sgetgenv().CuongConfig=game:GetService('HttpService'):JSONDecode(%q);local fn,err=loadstring(game:HttpGet(%q));if fn then fn() else warn('[CuongDzHub Resume]',err) end",
            head, guard, cfgJson, Cfg.ScriptURL)
    else
        local file = findOwnScriptFile()
        if file then
            code = string.format(
                "%s%sgetgenv().CuongConfig=game:GetService('HttpService'):JSONDecode(%q);local s=readfile(%q);if s and s~='' then local fn,err=loadstring(s);if fn then fn() else warn('[CuongDzHub Resume]',err) end end",
                head, guard, cfgJson, file)
        end
    end

    if not code then
        S.ResumeInfo = "Resume: KHÔNG tìm thấy file script (đặt CuongDzHub_Farm.lua vào workspace hoặc set ScriptURL)"
        return false
    end
    local ok = pcall(qFn, code)
    S.ResumeInfo = ok and "Resume: đã đăng ký chạy lại sau hop" or "Resume: queue_on_teleport lỗi"
    return ok
end

-- Theo dõi tiến trình teleport thật sự từ Roblox
connect(TeleportService.TeleportInitFailed, function(who, result, message)
    local a = hopAttempt
    if who ~= lp or not a or not a.Sent then return end
    a.Failed, a.Error = true, tostring(message or result)
end)
connect(lp.OnTeleport, function(tpState)
    local a = hopAttempt
    if not a or not a.Sent then return end
    if tpState == Enum.TeleportState.Failed then
        a.Failed, a.Error = true, "TeleportState.Failed"
    elseif tpState == Enum.TeleportState.Started or tpState == Enum.TeleportState.WaitingForServer
        or tpState == Enum.TeleportState.InProgress then
        a.StartedAt = a.StartedAt or os.clock()
    end
end)

local function hopFilter()
    return (tostring(Cfg.HopRegion or ""):lower():gsub("[%s_%-]+", ""))
end

-- Quét song song ServerBrowser của Blox Fruits (4 request cùng lúc)
local function scanServerBrowser(browser)
    local pool, seen = {}, {}
    local filter = hopFilter()
    local minPlayers = tonumber(Cfg.HopMinPlayers) or 3
    local pages = {}
    for p = 1, 100 do pages[p] = p end
    shuffleList(pages)

    local launched, inFlight = 0, 0
    local deadline = os.clock() + 11
    local function worker(page)
        local ok, res = pcall(function() return browser:InvokeServer(page) end)
        inFlight -= 1
        if ok and type(res) == "table" then
            for id, info in pairs(res) do
                if validJobId(id) and not seen[id] and type(info) == "table" then
                    seen[id] = true
                    local cnt = tonumber(info.Count) or 0
                    local maxP = tonumber(info.MaxPlayers) or 12
                    local reg = tostring(info.Region or ""):lower():gsub("[%s_%-]+", "")
                    if id ~= game.JobId and not isVisited(id) and cnt >= minPlayers and cnt < maxP - 1
                        and (filter == "" or reg:find(filter, 1, true)) then
                        pool[#pool + 1] = { Id = id, Via = "Browser" }
                    end
                end
            end
        end
    end
    while S.Running and not S.Destroyed and os.clock() < deadline do
        while inFlight < 4 and launched < 20 do
            launched += 1
            inFlight += 1
            task.spawn(worker, pages[launched])
        end
        if #pool >= 6 or (launched >= 16 and inFlight <= 0) then break end
        task.wait(0.1)
    end
    shuffleList(pool)
    return pool
end

-- Dự phòng: Public Servers API của Roblox
local function scanPublicApi()
    local pool = {}
    local minPlayers = tonumber(Cfg.HopMinPlayers) or 3
    pcall(function()
        local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
        local res = HttpService:JSONDecode(game:HttpGet(url))
        for _, sv in ipairs(res and res.data or {}) do
            local id = sv.id
            local playing = tonumber(sv.playing) or 0
            local maxP = tonumber(sv.maxPlayers) or 12
            if validJobId(id) and id ~= game.JobId and not isVisited(id) and playing >= minPlayers and playing < maxP - 1 then
                pool[#pool + 1] = { Id = id, Via = "Teleport" }
            end
        end
    end)
    shuffleList(pool)
    return pool
end

-- Gửi 1 lệnh teleport rồi CHỜ kết quả thật (không spam); trả về true nếu bị lỗi để thử server khác
local function attemptJoin(pick, browser, reason)
    local a = { Id = pick.Id, At = os.clock(), Sent = true }
    hopAttempt = a
    if pick.Id then rememberServer(pick.Id, 600) end

    a.Thread = task.spawn(function()
        local ok, res = pcall(function()
            if pick.Via == "Browser" and browser and pick.Id then
                return browser:InvokeServer("teleport", pick.Id)
            elseif pick.Id then
                return TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.Id, lp)
            else
                return TeleportService:Teleport(game.PlaceId, lp)
            end
        end)
        a.Done = true
        if ok then
            if type(res) == "string" then a.Result = res end
        else
            a.Failed, a.Error = true, tostring(res)
        end
    end)

    while S.Running and not S.Destroyed and not a.Failed do
        local now = os.clock()
        local label = pick.Id and pick.Id:sub(1, 8) or "ngẫu nhiên"
        if a.StartedAt then
            if now - a.StartedAt >= 30 then a.Failed, a.Error = true, "HANDOFF TIMEOUT" end
            say("Hop Server", string.format("Đang dịch chuyển sang %s (%ds)...", label, math.floor(now - a.StartedAt)))
        else
            if now - a.At >= 18 then a.Failed, a.Error = true, "KHÔNG NHẬN ĐƯỢC PHẢN HỒI TELEPORT" end
            say("Hop Server", string.format("Chờ server %s phản hồi (%ds)%s", label, math.floor(now - a.At),
                a.Result and (" | " .. a.Result:sub(1, 40)) or ""))
        end
        task.wait(0.2)
    end

    if a.Thread then pcall(task.cancel, a.Thread) end
    hopAttempt = nil
    if a.Failed then
        say("Hop Server", "Thất bại: " .. tostring(a.Error or "?"):sub(1, 60) .. " -> thử server khác")
        task.wait(1.5)
        return true
    end
    return false
end

local function hopServer(reason)
    if S.Hopping or S.Destroyed then return end
    S.Hopping = true
    reason = reason or "Đổi server"
    clearLodAnchor()
    cancelTween()
    releaseHeldInput()
    AimEngine:Clear()

    -- Giữ nhân vật đứng yên hợp lệ (TUYỆT ĐỐI KHÔNG gán r.CFrame + 250 tức thời vì sẽ bị anti-cheat giật về Castle!)
    local r = root()
    local curStatus = readCombatStatus()
    if r and alive() then
        if curStatus == "COMBAT" or curStatus == "RISK" then
            -- Chỉ khi đang dính Combat mới bay mượt lên cao +110 studs bằng vận tốc vật lý 215
            S.FlightSpeed = 215
            S.FlightGoalPos = r.Position + Vector3.new(0, 110, 0)
        else
            -- Không dính Combat (vd: check không có boss) -> đứng yên tại chỗ và Hop ngay lập tức!
            S.HoldCFrame = r.CFrame
            S.FlightGoalPos = r.Position
            S.FlightLookCF = r.CFrame.Rotation
        end
    end

    -- Chỉ chờ nếu thực sự đang dính trạng thái InCombat
    if curStatus == "COMBAT" or curStatus == "RISK" then
        local combatDeadline = os.clock() + (tonumber(Cfg.HopCombatWait) or 8)
        while S.Running and not S.Destroyed and os.clock() < combatDeadline do
            local st = readCombatStatus()
            if st == "SAFE" or st == "NONE" then break end
            say("Hop Server", reason .. " (chờ hết combat: " .. st .. ")")
            task.wait(0.35)
        end
    end

    local browser = RS:FindFirstChild("__ServerBrowser")
    local queued = false
    local failStreak, emptyStreak = 0, 0

    while S.Running and not S.Destroyed do
        if not alive() then
            say("Hop Server", reason .. " (chờ hồi sinh...)")
            task.wait(1)
        else
            if not queued then queued = queueAutoResume() end

            say("Hop Server", reason .. " - đang quét server... " .. (S.ResumeInfo or ""))
            local pool = {}
            if browser and browser:IsA("RemoteFunction") then
                pool = scanServerBrowser(browser)
            end
            if #pool == 0 and S.Running then pool = scanPublicApi() end

            if #pool > 0 then
                emptyStreak = 0
                local pick = pool[math.random(1, #pool)]
                -- Sau 2 lần thất bại liên tiếp bằng Browser thì đổi sang TeleportService
                if failStreak >= 2 and pick.Via == "Browser" then pick.Via = "Teleport" end
                local failed = attemptJoin(pick, browser, reason)
                if failed then
                    failStreak += 1
                    queued = false -- đăng ký lại resume cho lần thử mới
                else
                    failStreak = 0
                end
            else
                emptyStreak += 1
                say("Hop Server", string.format("Không có server phù hợp (%d), thử lại... %s", emptyStreak, S.ResumeInfo or ""))
                if emptyStreak >= 3 then
                    -- Cuối cùng: teleport ngẫu nhiên về cùng PlaceId
                    local failed = attemptJoin({ Via = "Teleport" }, browser, reason)
                    emptyStreak = failed and 0 or emptyStreak
                    queued = false
                else
                    task.wait(2.5)
                end
            end
        end
    end
    S.Hopping = false
end
return hopServer
end)()

-- ═══════════════════════════════════════════════════════════════════════════
-- CÁC GIAI ĐOẠN FARM CHÍNH (1 -> 5)
-- ═══════════════════════════════════════════════════════════════════════════

-- Giai đoạn 0: Kiểm tra Sea 3
local function ensureSea3()
    if SEA3_PLACES[game.PlaceId] then return true end
    if Cfg.AutoTravelSea3 then
        say("Chuyển Sea 3", "Đang gọi lệnh chuyển sang Sea 3...")
        pcall(function() CommF:InvokeServer("TravelZou") end)
        task.wait(8)
    else
        say("Sai Sea", "Script này dành cho Sea 3! Hãy qua Sea 3.")
        while S.Running and not SEA3_PLACES[game.PlaceId] do task.wait(2) end
    end
    return SEA3_PLACES[game.PlaceId] == true
end

-- Giai đoạn 1: Đổi Melee sang Godhuman
local function stageGodhuman()
    say("1/6 Đổi Godhuman", "Đang kiểm tra Godhuman...")
    ensureTeamAndReady()
    distributeStatsEvenly()
    if findTool("Godhuman") then
        say("1/6 Đổi Godhuman", "Đã có Godhuman trên người!")
        return
    end

    -- Thử đổi trực tiếp bằng Remote trước
    for attempt = 1, 2 do
        if not S.Running then return end
        say("1/6 Đổi Godhuman", "Đang đổi sang Godhuman (lần " .. attempt .. ")...")
        pcall(function() CommF:InvokeServer("BuyGodhuman", true) end)
        pcall(function() CommF:InvokeServer("BuyGodhuman") end)
        task.wait(1.2)
        if findTool("Godhuman") then
            say("1/6 Đổi Godhuman", "Đã đổi sang Godhuman thành công!")
            return
        end
    end

    -- Bay tới NPC Ancient Monk (Great Tree) để đổi nếu server yêu cầu khoảng cách
    say("1/6 Đổi Godhuman", "Bay tới NPC Ancient Monk để nhận Godhuman...")
    if travel(GODHUMAN_NPC_CF) then
        for _ = 1, 3 do
            if not S.Running then return end
            pcall(function() CommF:InvokeServer("BuyGodhuman", true) end)
            pcall(function() CommF:InvokeServer("BuyGodhuman") end)
            task.wait(1.2)
            if findTool("Godhuman") then
                say("1/6 Đổi Godhuman", "Đã đổi sang Godhuman thành công!")
                return
            end
        end
    end
    say("1/6 Đổi Godhuman", "Chưa đủ điều kiện mở Godhuman, dùng tạm Melee hiện có!")
    task.wait(1.5)
end

-- Tìm Boss đang sống trong workspace.Enemies hoặc lấy ĐÚNG 1 toạ độ kiểm tra duy nhất (tránh bay lặp 1/3 -> 2/3 -> 3/3)
local function findLiveBossInWorkspace(bossNames)
    local enemies = Workspace:FindFirstChild("Enemies")
    if enemies then
        for _, m in ipairs(enemies:GetChildren()) do
            if matchesNameList(m.Name, bossNames) and isValidMob(m) then
                return m
            end
        end
    end
    return nil
end

local function locateBossSingleSpot(bossNames, fallbackCFs)
    local live = findLiveBossInWorkspace(bossNames)
    if live then
        return live, nil, true
    end

    -- Nếu Boss còn sống trong server nhưng chưa stream vào Workspace, model sẽ nằm sẵn trong ReplicatedStorage
    for _, obj in ipairs(RS:GetChildren()) do
        if obj:IsA("Model") and matchesNameList(obj.Name, bossNames) then
            local h = obj:FindFirstChildOfClass("Humanoid")
            local r = obj:FindFirstChild("HumanoidRootPart")
            if r and h and h.Health > 0 then
                return nil, CFrame.new(r.Position + Vector3.new(0, 18, 0)), true
            end
        end
    end

    -- Lấy đúng 1 điểm spawn chuẩn duy nhất từ _WorldOrigin.EnemySpawns (hoặc fallbackCFs[1])
    local origin = Workspace:FindFirstChild("_WorldOrigin")
    local es = origin and origin:FindFirstChild("EnemySpawns")
    if es then
        for _, sp in ipairs(es:GetChildren()) do
            if sp:IsA("BasePart") and matchesNameList(sp.Name, bossNames) then
                return nil, CFrame.new(sp.Position + Vector3.new(0, 18, 0)), false
            end
        end
    end
    return nil, fallbackCFs[1], false
end

-- Chọn vũ khí mạnh nhất để săn Boss (ưu tiên Godhuman -> Melee bất kỳ -> Kiếm bất kỳ)
local function equipBestBossWeapon()
    local gh = ensureEquipped("Godhuman")
    if gh then return gh end
    local melee = findToolByTip("Melee") or findToolByTip("Combat")
    if melee then return ensureEquipped(melee.Name) end
    local sword = findToolByTip("Sword")
    if sword then return ensureEquipped(sword.Name) end
    return nil
end

-- ═══════════════════════════════════════════════════════════════════════════
-- HỆ THỐNG TỰ ĐỘNG LƯU ĐIỂM HỒI SINH (SET SPAWN POINT) TẠI ĐẢO ĐANG FARM
--   Hỗ trợ: Đảo Kem (Ice Cream), Đảo Hydra, Đảo Tiki
--   Giúp khi chết hoặc sau khi Hop Server sẽ hồi sinh ngay tại đảo đang đánh!
-- ═══════════════════════════════════════════════════════════════════════════
local ensureIslandSpawnPoint = (function()
local SPAWN_ZONES = {
    IceCream = {
        Label    = "Đảo Kem (Ice Cream)",
        DockPos  = Vector3.new(-918, 65, -10859),
        Center   = Vector3.new(-820, 180, -10980),
        Radius   = 1800,
        Keywords = { "icecream", "ice cream", "cake", "loafer", "sweet" },
    },
    Hydra = {
        Label    = "Đảo Hydra",
        DockPos  = Vector3.new(5289, 1012, 392),
        Center   = Vector3.new(5400, 600, 200),
        Radius   = 2600,
        Keywords = { "hydra", "amazon", "waterfall", "women" },
    },
    Tiki = {
        Label    = "Đảo Tiki",
        DockPos  = Vector3.new(-16218, 25, 436),
        Center   = Vector3.new(-16480, 110, 380),
        Radius   = 2000,
        Keywords = { "tiki", "outpost" },
    },
}

local nextSpawnAttemptAt = {}

local function readSavedSpawnString()
    local d = lp:FindFirstChild("Data")
    local sp = d and d:FindFirstChild("SpawnPoint")
    return sp and tostring(sp.Value or ""):lower() or ""
end

local function isSpawnAlreadyAtZone(zoneKey, zone)
    local cur = readSavedSpawnString()
    if cur ~= "" then
        if S.ConfirmedSpawnValues[zoneKey] and cur == S.ConfirmedSpawnValues[zoneKey] then
            S.SpawnConfirmedZone = zoneKey
            return true
        end
        for _, kw in ipairs(zone.Keywords) do
            if cur:find(kw, 1, true) then
                S.SpawnConfirmedZone = zoneKey
                S.ConfirmedSpawnValues[zoneKey] = cur
                return true
            end
        end
    end
    return S.SpawnConfirmedZone == zoneKey and cur == ""
end

-- CHỈ tìm đúng Model NPC "Set Home Point" thật trên đảo (không dùng PlayerSpawns từ xa tránh gọi hụt!)
local function findActualHomePointNPC(zone)
    local bestPos, bestDist = nil, zone.Radius or 2000

    for _, container in ipairs({ Workspace:FindFirstChild("NPCs"), RS:FindFirstChild("NPCs") }) do
        if container then
            for _, npc in ipairs(container:GetChildren()) do
                if npc:IsA("Model") then
                    local low = npc.Name:lower()
                    if low == "set home point" or low:find("home point", 1, true) then
                        local part = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart or npc:FindFirstChildWhichIsA("BasePart", true)
                        local pos = part and part.Position
                        if not pos then
                            local ok, piv = pcall(function() return npc:GetPivot() end)
                            if ok and typeof(piv) == "CFrame" then pos = piv.Position end
                        end
                        if pos then
                            local d = (pos - zone.Center).Magnitude
                            if d <= bestDist then
                                bestPos, bestDist = pos, d
                            end
                        end
                    end
                end
            end
        end
    end
    return bestPos
end

local function ensureIslandSpawnPoint(zoneKey, stageTitle)
    if Cfg.AutoSetSpawn == false or not zoneKey then return end
    local zone = SPAWN_ZONES[zoneKey]
    if not zone then return end
    if isSpawnAlreadyAtZone(zoneKey, zone) then return end

    local now = os.clock()
    if now < (nextSpawnAttemptAt[zoneKey] or 0) then return end
    nextSpawnAttemptAt[zoneKey] = now + 25

    if not alive() or not S.Running or S.Hopping then return end

    local beforeSpawn = readSavedSpawnString()
    setLodAnchor(zone.DockPos)

    -- Nếu chưa thấy NPC "Set Home Point" do đứng ở đảo xa (vd: Castle on the Sea), bay mượt 220 tới đảo trước để stream NPC
    local homePos = findActualHomePointNPC(zone)
    if not homePos then
        say(stageTitle, "Bay tới " .. zone.Label .. " để stream NPC lưu hồi sinh...")
        if not travel(CFrame.new(zone.DockPos + Vector3.new(0, 8, 0))) then return end
        local streamDeadline = os.clock() + 3.5
        while S.Running and not S.Hopping and os.clock() < streamDeadline do
            homePos = findActualHomePointNPC(zone)
            if homePos then break end
            task.wait(0.25)
        end
    end

    if not homePos or not S.Running or S.Hopping then
        return
    end

    say(stageTitle, "Đang đứng cạnh NPC lưu hồi sinh tại " .. zone.Label .. "...")
    if travel(CFrame.new(homePos + Vector3.new(0, 3, 2))) then
        task.wait(0.4)
        local confirmed = false
        for _ = 1, 3 do
            if not S.Running or S.Hopping then break end
            local ok, res = false, nil
            pcall(function()
                ok, res = true, CommF:InvokeServer("SetSpawnPoint")
            end)
            task.wait(0.4)
            local afterSpawn = readSavedSpawnString()
            if (afterSpawn ~= "" and afterSpawn ~= beforeSpawn) or res == true or isSpawnAlreadyAtZone(zoneKey, zone) then
                confirmed = true
                S.SpawnConfirmedZone = zoneKey
                if afterSpawn ~= "" then S.ConfirmedSpawnValues[zoneKey] = afterSpawn end
                break
            end
        end
        if confirmed then
            say(stageTitle, "Đã lưu điểm hồi sinh tại " .. zone.Label .. "!")
            nextSpawnAttemptAt[zoneKey] = os.clock() + 300
        end
    end
end
return ensureIslandSpawnPoint
end)()

local FruitAuto

-- Giai đoạn 2 & 3: Săn Boss lấy vật phẩm + Set Spawn tại đảo + Hop Server nếu boss không có hoặc đánh xong không rớt
local function stageBossHunt(stageTitle, bossNames, fallbackCFs, dropNames, spawnZoneKey)
    local primaryDrop = dropNames[1]
    local function ownsAnyDrop(force)
        for _, dName in ipairs(dropNames) do
            if hasItem(dName, force) then return dName end
        end
        return nil
    end

    say(stageTitle, "Kiểm tra " .. primaryDrop .. " trong kho...")
    if ownsAnyDrop(true) then
        updateMasteryDisplay()
        return
    end

    while S.Running and not S.Destroyed do
        ensureTeamAndReady()
        distributeStatsEvenly()
        if FruitAuto then FruitAuto.VisitNpcIfDue(stageTitle) end
        if ownsAnyDrop(false) then
            updateMasteryDisplay()
            return
        end

        ensureIslandSpawnPoint(spawnZoneKey, stageTitle)
        if not S.Running or S.Hopping then break end

        local boss, singleSpotCF, seenInRS = locateBossSingleSpot(bossNames, fallbackCFs)

        -- Chỉ bay tới ĐÚNG 1 điểm spawn duy nhất (kèm LoDPosition) để kiểm tra, KHÔNG bay lặp 1/3 -> 2/3 -> 3/3
        if not boss and singleSpotCF and S.Running and not S.Hopping then
            setLodAnchor(singleSpotCF.Position)
            say(stageTitle, string.format("Bay tới kiểm tra %s%s...", bossNames[1], seenInRS and " (đã phát hiện trong server)" or ""))
            if travel(singleSpotCF) then
                local waitSec = seenInRS and 6 or (tonumber(Cfg.BossWaitSeconds) or 4)
                local waitEnd = os.clock() + waitSec
                while S.Running and not S.Hopping and os.clock() < waitEnd do
                    boss = findLiveBossInWorkspace(bossNames)
                    if boss then break end
                    say(stageTitle, string.format("Đang quét %s (%.1fs)...", bossNames[1], math.max(0, waitEnd - os.clock())))
                    task.wait(0.3)
                end
            end
        end
        clearLodAnchor()

        if boss and isValidMob(boss) then
            local killedOrGone = false
            while S.Running and not S.Hopping and alive() and isValidMob(boss) do
                maintainBuffs(true)
                local bHum = boss:FindFirstChildOfClass("Humanoid")
                local bRoot = boss.HumanoidRootPart
                if checkLowHpRetreat(stageTitle, bRoot.Position) then
                    continue
                end
                local weapon = equipBestBossWeapon()
                say(stageTitle, string.format("Đang đánh %s (HP: %d / %d)", boss.Name, math.floor(bHum.Health), math.floor(bHum.MaxHealth)))

                positionNearTarget(bRoot.Position, Cfg.HoverBoss, Cfg.HorizBoss)
                if weapon then
                    performMeleeKillAura(weapon, { boss }, true)
                    if Cfg.BossUseSkills == true then
                        tryCastAimedSkills(weapon, bRoot, Cfg.BossSkillKeys)
                    end
                end
                task.wait(0.1)
                if not isValidMob(boss) then
                    killedOrGone = true
                end
            end
            clearHoldPosition()
            AimEngine:Clear()

            -- Nếu vừa hạ xong boss: chờ 4 giây kiểm tra túi đồ & kho xem có rớt vật phẩm không
            if killedOrGone and S.Running then
                say(stageTitle, "Đã hạ " .. bossNames[1] .. "! Đang kiểm tra rớt " .. primaryDrop .. "...")
                for _ = 1, 4 do
                    task.wait(1)
                    if ownsAnyDrop(true) then
                        updateMasteryDisplay()
                        say(stageTitle, "Đã nhận được " .. primaryDrop .. "!")
                        return
                    end
                end

                -- Đánh xong nhưng KHÔNG rớt đồ -> Hop Server!
                if Cfg.AutoHopBoss then
                    hopServer("Đánh " .. bossNames[1] .. " không rớt " .. primaryDrop)
                    return
                else
                    say(stageTitle, "Không rớt " .. primaryDrop .. " (AutoHopBoss tắt, chờ hồi sinh...)")
                    task.wait(5)
                end
            end
        else
            -- Đã bay kiểm tra hết điểm spawn nhưng server không có boss -> Hop Server!
            if ownsAnyDrop(true) then
                updateMasteryDisplay()
                return
            end
            if Cfg.AutoHopBoss then
                hopServer(bossNames[1] .. " chưa ra ở server này")
                return
            else
                say(stageTitle, bossNames[1] .. " chưa spawn, đang chờ...")
                task.wait(4)
            end
        end
        task.wait(0.3)
    end
end

-- Tự động đọc mốc Mastery cao nhất để mở FULL CHIÊU trực tiếp từ dữ liệu vũ khí trong game
local detectedSkillCap = {}
local function getAllSkillsMasteryCap(toolName, fallbackCap)
    if Cfg.AllSkillsOnly == false then
        return fallbackCap
    end
    if detectedSkillCap[toolName] then
        return detectedSkillCap[toolName]
    end
    local pg = lp:FindFirstChildOfClass("PlayerGui")
    -- Nguồn 1: PlayerGui.MovesetModules[toolName].LegacyDataAggregate.Lvl
    local movesets = pg and pg:FindFirstChild("MovesetModules")
    local folder = movesets and movesets:FindFirstChild(toolName)
    local agg = folder and folder:FindFirstChild("LegacyDataAggregate")
    if agg and agg:IsA("ModuleScript") then
        local ok, data = pcall(require, agg)
        if ok and type(data) == "table" and type(data.Lvl) == "table" then
            local maxReq = 0
            for _, k in ipairs({ "Z", "X", "C", "V", "F" }) do
                local req = tonumber(data.Lvl[k])
                if req and req > maxReq and req <= 600 then
                    maxReq = req
                end
            end
            if maxReq > 0 then
                detectedSkillCap[toolName] = maxReq
                return maxReq
            end
        end
    end
    -- Nguồn 2: Đọc chữ "Mas. Lvl XXX" trên khung PlayerGui.Main.Skills[toolName] nếu đang cầm
    local mainGui = pg and pg:FindFirstChild("Main")
    local skillsGui = mainGui and mainGui:FindFirstChild("Skills")
    local frame = skillsGui and skillsGui:FindFirstChild(toolName)
    if frame then
        local maxUiReq = 0
        for _, slot in ipairs(frame:GetChildren()) do
            if slot:IsA("GuiObject") and #slot.Name == 1 then
                for _, d in ipairs(slot:GetDescendants()) do
                    if d:IsA("TextLabel") then
                        local num = tonumber(tostring(d.Text):match("(%d+)"))
                        if num and num >= 50 and num <= 600 and num > maxUiReq then
                            maxUiReq = num
                        end
                    end
                end
            end
        end
        if maxUiReq > 0 then
            detectedSkillCap[toolName] = math.max(fallbackCap, maxUiReq)
            return detectedSkillCap[toolName]
        end
    end
    return fallbackCap
end

-- Giai đoạn 5 & 6: Farm Mastery đủ mở ALL CHIÊU tại đảo Tiki (Gom 2 quái 1 lần + Kill Aura trên cao hoặc Aim Cung M1)
local function stageFarmMastery(stageTitle, toolCandidates, fallbackMastery, mode)
    local toolName = nil
    for _, cand in ipairs(toolCandidates) do
        if hasItem(cand, true) then
            toolName = cand
            break
        end
    end
    toolName = toolName or toolCandidates[1]

    local function currentTargetCap()
        local cap = getAllSkillsMasteryCap(toolName, fallbackMastery)
        if mode == "melee" then S.BuddyTarget = cap else S.BowTarget = cap end
        return cap
    end

    updateMasteryDisplay()
    local targetMastery = currentTargetCap()
    if getMastery(toolName) >= targetMastery then
        say(stageTitle, string.format("%s đã đủ Mastery mở full chiêu (%d/%d)!", toolName, getMastery(toolName), targetMastery))
        return
    end

    local patrolIdx = 1
    while S.Running and not S.Destroyed and getMastery(toolName) < currentTargetCap() do
        ensureTeamAndReady()
        distributeStatsEvenly()
        if FruitAuto then FruitAuto.VisitNpcIfDue(stageTitle) end
        ensureIslandSpawnPoint("Tiki", stageTitle)
        maintainBuffs(true)

        if not hasItem(toolName, false) then
            say(stageTitle, "Không tìm thấy " .. toolName .. " trong kho!")
            task.wait(2)
            continue
        end

        local tool = ensureEquipped(toolName)
        if not tool then
            say(stageTitle, "Đang lấy " .. toolName .. " từ kho ra tay...")
            task.wait(0.8)
            continue
        end

        local mobs = getAliveTikiMobs()
        local a, b = pickMobPair(mobs, nil)

        if not a then
            clearHoldPosition()
            AimEngine:Clear()
            local patrol = getTikiPatrolPoints()
            if patrolIdx > #patrol then patrolIdx = 1 end
            say(stageTitle, string.format("Tuần tra bãi quái đảo Tiki (%d/%d)...", patrolIdx, #patrol))
            travel(patrol[patrolIdx])
            patrolIdx = (patrolIdx % #patrol) + 1
            task.wait(0.35)
        else
            -- Lấy toạ độ mặt đất gốc của quái trước khi mở hitbox để quái luôn bị ghim dưới đất
            local anchorPos = getMobGroundPos(a)
            local r = root()
            if r and (r.Position - anchorPos).Magnitude > 65 then
                say(stageTitle, "Đang bay tới bãi quái " .. a.Name .. "...")
                travel(CFrame.new(anchorPos + Vector3.new(0, 24, 0)))
            end

            local lastHp = a.Humanoid.Health
            local lastDmgAt = os.clock()
            local useSafeLower = false

            while S.Running and not S.Destroyed and alive() and isValidMob(a) and getMastery(toolName) < currentTargetCap() do
                if checkLowHpRetreat(stageTitle, anchorPos) then
                    lastDmgAt = os.clock()
                    continue
                end
                if FruitAuto and FruitAuto.IsNpcVisitDue() then
                    clearHoldPosition()
                    AimEngine:Clear()
                    FruitAuto.VisitNpcIfDue(stageTitle)
                    break
                end

                -- Nếu con thứ 2 chết trước, tự động nhặt thêm 1 con gần đó để luôn giữ cặp 2 quái
                if not (b and isValidMob(b)) then
                    local _, newB = pickMobPair(getAliveTikiMobs(), a)
                    b = newB
                end

                tool = ensureEquipped(toolName) or tool
                maintainBuffs(true)
                bringMobPair(a, b, anchorPos)

                local countNow = (b and isValidMob(b)) and 2 or 1
                local curHp = a.Humanoid.Health
                if curHp < lastHp - 0.5 then
                    lastHp = curHp
                    lastDmgAt = os.clock()
                elseif os.clock() - lastDmgAt > 9 then
                    -- Chống kẹt quái lỗi / lag không nhận sát thương
                    mobBlacklist[a] = os.clock() + 18
                    say(stageTitle, "Bỏ qua quái bị lag sát thương, chuyển mục tiêu...")
                    break
                end

                local posA = getMobGroundPos(a)
                local midPos = posA
                if b and isValidMob(b) then
                    local posB = getMobGroundPos(b)
                    if (posB - posA).Magnitude <= 14 then
                        midPos = (posA + posB) * 0.5
                    end
                end

                if mode == "melee" then
                    -- Luôn lơ lửng TRÊN CAO (19.5 studs, hoặc tối thiểu 14.5 studs - KHÔNG BAO GIỜ hạ thấp vào tầm đánh của quái)
                    if not useSafeLower and (os.clock() - lastDmgAt) > (tonumber(Cfg.FarNoDamageTimeout) or 4.0) then
                        useSafeLower = true
                    end
                    local standH = useSafeLower
                        and math.max(13.5, tonumber(Cfg.HoverMeleeSafeMin) or 14.5)
                        or math.max(14.5, tonumber(Cfg.HoverMelee) or 19.5)
                    local standHz = tonumber(Cfg.HorizMelee) or 1.5

                    say(stageTitle, string.format("Kill Aura TRÊN CAO %.1fm [%d quái] %s (%d HP)",
                        standH, countNow, a.Name, math.floor(curHp)))
                    positionNearTarget(midPos, standH, standHz)
                    if tool then
                        performMeleeKillAura(tool, b and { a, b } or { a }, false)
                        if Cfg.BuddyUseSkills == true then
                            tryCastAimedSkills(tool, a.HumanoidRootPart, Cfg.BuddySkillKeys)
                        end
                    end
                    task.wait(0.09)
                else
                    local bowH = math.max(18, tonumber(Cfg.HoverBow) or 24)
                    local bowHz = tonumber(Cfg.HorizBow) or 10
                    say(stageTitle, string.format("Aim Cung M1 [%d quái] %s (%d HP)", countNow, a.Name, math.floor(curHp)))
                    positionNearTarget(midPos, bowH, bowHz, true)
                    if tool then
                        performBowNormalAttack(tool, a)
                        if Cfg.BowUseSkills == true then
                            tryCastAimedSkills(tool, a.HumanoidRootPart, Cfg.BowSkillKeys)
                        end
                    end
                    task.wait(0.11)
                end

                updateMasteryDisplay()
            end
            clearHoldPosition()
            AimEngine:Clear()
        end
        updateMasteryDisplay()
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
-- RESET & CHIA ĐỀU CHỈ SỐ (MELEE / DEFENSE / SWORD / GUN) NGAY KHI ĐỦ BUDDY + VENOM
-- ═══════════════════════════════════════════════════════════════════════════
local stageRebalanceStats = (function()
local FREE_RESET_CODES = {
    "KITT_RESET",
    "Sub2UncleKizaru",
    "SUB2GAMERROBOT_RESET1",
    "SUB2GAMERROBOT_RESET",
}

local function readFragments()
    local d = lp:FindFirstChild("Data")
    local f = d and d:FindFirstChild("Fragments")
    return f and tonumber(f.Value) or 0
end

local function findPloksterCF()
    for _, container in ipairs({ Workspace:FindFirstChild("NPCs"), RS:FindFirstChild("NPCs"), Workspace }) do
        if container then
            local npc = container:FindFirstChild("Plokster")
            if npc and npc:IsA("Model") then
                local nr = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart
                if nr then return nr.CFrame end
                local ok, piv = pcall(function() return npc:GetPivot() end)
                if ok and typeof(piv) == "CFrame" then return piv end
            end
        end
    end
    return nil
end

-- Kiểm tra xem chỉ số hiện tại có bị lệch hoặc còn nằm ở Trái Ác Quỷ cần phải Reset không
local function checkNeedsStatRefund()
    local waitUntil = os.clock() + 6
    local pts, levels, allFound, extraFruitPts = readStatLevels()
    while not allFound and S.Running and not S.Destroyed and os.clock() < waitUntil do
        task.wait(0.4)
        pts, levels, allFound, extraFruitPts = readStatLevels()
    end
    if not allFound then return false, "Chưa tải được bảng Stats" end

    if extraFruitPts > 5 then
        return true, string.format("Có %d điểm đang nằm ở Trái Ác Quỷ", extraFruitPts)
    end

    local cap = tonumber(Cfg.StatMaxCap) or 2800
    local total = pts + extraFruitPts
    local maxV = 0
    for _, name in ipairs(STAT_ORDER) do
        total += levels[name]
        if levels[name] > maxV then maxV = levels[name] end
    end
    local idealShare = math.min(cap, math.floor(total / 4))
    local tolerance = math.max(20, math.floor(total * 0.02))

    -- Nếu bất kỳ dòng nào trong 4 dòng đã lỡ cộng vượt quá mức chia đều (idealShare + tolerance) -> bắt buộc phải Reset
    for _, name in ipairs(STAT_ORDER) do
        if levels[name] > idealShare + tolerance then
            return true, string.format("%s (%d) vượt mức chia đều (%d)", name, levels[name], idealShare)
        end
    end
    return false, "Không cần reset, có thể chia đều trực tiếp"
end

-- Thực hiện Reset chỉ số (tự khoá statsWorker, thử từ xa -> bay tới NPC Plokster ở Castle on the Sea -> thử Code Reset miễn phí)
local function refundStatPoints(stageTitle)
    local beforePts, beforeLevels, _, beforeFruit = readStatLevels()
    local beforeMax = 0
    for _, name in ipairs(STAT_ORDER) do
        if (beforeLevels[name] or 0) > beforeMax then beforeMax = beforeLevels[name] end
    end

    local function isResetDone()
        local nowPts, nowLevels, _, nowFruit = readStatLevels()
        local nowMax = 0
        for _, name in ipairs(STAT_ORDER) do
            if (nowLevels[name] or 0) > nowMax then nowMax = nowLevels[name] end
        end
        if nowPts > beforePts + 10 or nowMax < beforeMax - 10 or (beforeFruit > 5 and nowFruit <= 1) then
            table.clear(cappedStats)
            return true
        end
        return false
    end

    local function invokePloksterRemote()
        pcall(function() CommF:InvokeServer("BlackbeardReward", "Refund", "1") end)
        task.wait(0.45)
        pcall(function() CommF:InvokeServer("BlackbeardReward", "Refund", "2") end)
        task.wait(1.1)
        if isResetDone() then return true end
        pcall(function() CommF:InvokeServer("BlackbeardReward", "Refund", 1) end)
        task.wait(0.35)
        pcall(function() CommF:InvokeServer("BlackbeardReward", "Refund", 2) end)
        task.wait(0.9)
        return isResetDone()
    end

    local frags = readFragments()

    -- Bước 1: Thử gọi Plokster từ xa trước
    if frags >= 2500 then
        say(stageTitle, "Đang gọi Reset chỉ số từ xa (2500 Fragments)...")
        if invokePloksterRemote() then
            return true, "Đã Reset chỉ số từ xa thành công!"
        end

        -- Bước 2: Bay trực tiếp tới NPC Plokster tại Castle on the Sea để mở khóa kiểm tra khoảng cách của server
        clearHoldPosition()
        local npcCF = findPloksterCF()
        if not npcCF then
            say(stageTitle, "Bay tới Castle on the Sea tìm NPC Plokster để Reset chỉ số...")
            travel(PLOKSTER_CASTLE_CF)
            task.wait(1.2)
            npcCF = findPloksterCF()
        end
        if npcCF then
            say(stageTitle, "Đang đứng trước NPC Plokster để Reset chỉ số...")
            travel(CFrame.new(npcCF.Position + Vector3.new(0, 3, -3.5)))
        end
        for attempt = 1, 2 do
            if not S.Running then break end
            say(stageTitle, "Đang xác nhận Reset chỉ số với Plokster (lần " .. attempt .. ")...")
            if invokePloksterRemote() then
                return true, "Đã Reset chỉ số tại NPC Plokster thành công!"
            end
        end
    end

    -- Bước 3: Dự phòng bằng Code Reset chỉ số miễn phí (hữu ích khi thiếu 2500 Fragments)
    local redeemRemote = Remotes and Remotes:FindFirstChild("Redeem")
    if redeemRemote then
        say(stageTitle, "Thử nhập Code Reset chỉ số miễn phí...")
        for _, code in ipairs(FREE_RESET_CODES) do
            if not S.Running then break end
            pcall(function()
                if redeemRemote:IsA("RemoteFunction") then
                    redeemRemote:InvokeServer(code)
                elseif redeemRemote:IsA("RemoteEvent") then
                    redeemRemote:FireServer(code)
                end
            end)
            task.wait(0.6)
            if isResetDone() then
                return true, "Đã Reset chỉ số bằng Code (" .. code .. ")!"
            end
        end
    end

    if frags < 2500 then
        return false, string.format("Thiếu Fragments để Reset (%d / 2500 Frag)", frags)
    end
    return false, "Server chưa chấp nhận Reset chỉ số"
end

local function stageRebalanceStats(stageTitle)
    stageTitle = stageTitle or "4/6 Chia đều chỉ số"
    say(stageTitle, "Kiểm tra phân bổ Melee / Defense / Sword / Gun...")
    if Cfg.AutoStats == false then return end

    S.Rebalancing = true
    local ok, err = pcall(function()
        local needRefund, why = checkNeedsStatRefund()
        if needRefund and Cfg.AutoRefundStats ~= false and not S.RefundTried then
            S.RefundTried = true
            say(stageTitle, why .. " -> Tiến hành Reset chỉ số...")
            local resetOk, msg = refundStatPoints(stageTitle)
            say(stageTitle, msg)
            if not resetOk then
                if readFragments() < 2500 then S.RefundTried = false end
            end
            task.wait(0.8)
        end

        say(stageTitle, "Đang chia đều điểm vào Melee / Defense / Sword / Gun...")
        for _ = 1, 6 do
            if not S.Running or S.Destroyed then break end
            distributeStatsEvenly(true)
            local remPts = readStatLevels()
            if remPts <= 0 then break end
            task.wait(0.35)
        end
    end)
    S.Rebalancing = false
    if not ok then
        say(stageTitle, "Lỗi cân bằng chỉ số: " .. tostring(err):sub(1, 60))
    else
        say(stageTitle, "Hoàn tất: " .. S.StatsText)
    end
end
return stageRebalanceStats
end)()

-- ═══════════════════════════════════════════════════════════════════════════
-- AUTO RANDOM FRUIT TỪ NPC ZIOLES (BLOX FRUIT GACHA) + STORE FRUITS CHUẨN BLOX FRUITS
--   - Khắc phục lỗi gọi "Cousin","Buy" từ xa bị server chặn khoảng cách trả về nil/false rồi báo nhầm "đang hồi chiêu"
--   - Tự bắt thông báo thật từ CommE / PlayerGui.Main.Notification + đối chiếu số Trái trong Balo & số Beli giảm
--   - Khi remote từ xa bị chặn khoảng cách: tự qua cổng Mansion (requestEntrance) / bay thẳng tới đứng cạnh NPC Zioles để mua
--   - Lưu mốc hồi chiêu thực tế theo UserId (file + getgenv) để khi Hop Server săn Boss không phải bay về Mansion lặp lại
-- ═══════════════════════════════════════════════════════════════════════════
FruitAuto = (function()
local FRUIT_ALIASES = {
    buddha     = { "Human-Human: Buddha", "Buddha-Buddha" },
    humanbuddha= { "Human-Human: Buddha", "Buddha-Buddha" },
    phoenix    = { "Bird-Bird: Phoenix", "Phoenix-Phoenix" },
    birdphoenix= { "Bird-Bird: Phoenix", "Phoenix-Phoenix" },
    falcon     = { "Bird-Bird: Falcon", "Falcon-Falcon", "Eagle-Eagle" },
    birdfalcon = { "Bird-Bird: Falcon", "Falcon-Falcon" },
    eagle      = { "Eagle-Eagle", "Falcon-Falcon", "Bird-Bird: Falcon" },
    blade      = { "Blade-Blade", "Chop-Chop" },
    chop       = { "Blade-Blade", "Chop-Chop" },
    portal     = { "Portal-Portal", "Door-Door" },
    door       = { "Portal-Portal", "Door-Door" },
    pain       = { "Pain-Pain", "Paw-Paw" },
    paw        = { "Pain-Pain", "Paw-Paw" },
    spider     = { "Spider-Spider", "String-String" },
    string     = { "Spider-Spider", "String-String" },
    ghost      = { "Ghost-Ghost", "Revive-Revive" },
    revive     = { "Ghost-Ghost", "Revive-Revive" },
    spirit     = { "Spirit-Spirit", "Soul-Soul" },
    soul       = { "Spirit-Spirit", "Soul-Soul" },
    rocket     = { "Rocket-Rocket", "Kilo-Kilo" },
    kilo       = { "Rocket-Rocket", "Kilo-Kilo" },
    trex       = { "T-Rex-T-Rex" },
    dragon     = { "Dragon-Dragon", "Dragon (West)-Dragon (West)", "Dragon (East)-Dragon (East)" },
    dragonwest = { "Dragon (West)-Dragon (West)", "Dragon-Dragon" },
    dragoneast = { "Dragon (East)-Dragon (East)", "Dragon-Dragon" },
}

local MANSION_PORTAL_1 = Vector3.new(-12471.17, 374.94, -7551.68)
local MANSION_PORTAL_2 = Vector3.new(-12463.60, 374.94, -7551.68)
local ZIOLES_SEA3_CF   = CFrame.new(-12553.8, 332.4, -7621.9)
local ZIOLES_SEA2_CF   = CFrame.new(-390.1, 73.2, 297.5)
local ZIOLES_SEA1_CF   = CFrame.new(-1437.2, 61.9, 17.5)

local gachaFile = "CuongDzHub_Gacha_" .. tostring(lp.UserId) .. ".json"
local failedStoreUntil = setmetatable({}, { __mode = "k" })
local nextStoreAt, nextGachaProbeAt = 0, os.clock() + 3
local needNpcVisit = false
local visitingNpc = false
local lastRemoteProbed = false
local cooldownUntilUnix = tonumber(env._CuongGachaUntilUnix) or 0
local lastNotifyMsg, lastNotifyAt = "", 0
local watchedBag, watchedChar, bagFruitConn, charFruitConn, commEConn = nil, nil, nil, nil, nil

-- Đọc mốc hồi chiêu đã lưu từ phiên trước (tránh bay về Mansion vô ích mỗi lần Hop Server săn Boss)
if cooldownUntilUnix <= 0 and type(isfile) == "function" and type(readfile) == "function" then
    pcall(function()
        if isfile(gachaFile) then
            local data = HttpService:JSONDecode(readfile(gachaFile))
            if type(data) == "table" and type(data.Until) == "number" and data.Until > os.time() and data.Until <= os.time() + 7500 then
                cooldownUntilUnix = data.Until
                env._CuongGachaUntilUnix = cooldownUntilUnix
            end
        end
    end)
end
if Cfg.ForceCheckGacha == true then
    cooldownUntilUnix = 0
    env._CuongGachaUntilUnix = 0
    Cfg.ForceCheckGacha = nil
end

local function saveCooldownUntil(unixTs)
    cooldownUntilUnix = math.floor(tonumber(unixTs) or 0)
    env._CuongGachaUntilUnix = cooldownUntilUnix
    if type(writefile) == "function" then
        pcall(function()
            writefile(gachaFile, HttpService:JSONEncode({ Until = cooldownUntilUnix }))
        end)
    end
end

local function remainingCooldownSec()
    return math.max(0, cooldownUntilUnix - os.time())
end

local function formatWaitSec(sec)
    sec = math.max(0, math.floor(sec))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    if h > 0 then
        return string.format("hồi %dh%02dp", h, m)
    elseif m > 0 then
        return string.format("hồi %dp%02ds", m, s)
    end
    return string.format("hồi %ds", s)
end

-- Bắt thông báo server từ Remotes.CommE (Blox Fruits báo "You have to wait X hours, Y minutes..." qua CommE chứ không trả chuỗi về InvokeServer)
local CommE = Remotes and Remotes:FindFirstChild("CommE")
if CommE and CommE:IsA("RemoteEvent") then
    commEConn = CommE.OnClientEvent:Connect(function(...)
        local parts = {}
        for i = 1, select("#", ...) do
            local v = select(i, ...)
            if type(v) == "string" and v ~= "" then
                parts[#parts + 1] = v
            end
        end
        if #parts > 0 then
            lastNotifyMsg = table.concat(parts, " ")
            lastNotifyAt = os.clock()
        end
    end)
end

local function readRecentNotificationText(sinceClock)
    local chunks = {}
    if lastNotifyAt >= sinceClock and lastNotifyMsg ~= "" then
        chunks[#chunks + 1] = lastNotifyMsg
    end
    local pg = lp:FindFirstChildOfClass("PlayerGui")
    local main = pg and pg:FindFirstChild("Main")
    for _, folderName in ipairs({ "Notification", "Notifications" }) do
        local box = main and main:FindFirstChild(folderName)
        if box then
            for _, d in ipairs(box:GetDescendants()) do
                if d:IsA("TextLabel") and d.Visible and type(d.Text) == "string" and d.Text ~= "" then
                    chunks[#chunks + 1] = d.Text
                end
            end
        end
    end
    return table.concat(chunks, " | ")
end

local function readBeliAndLevel()
    local d = lp:FindFirstChild("Data")
    local beliObj = d and d:FindFirstChild("Beli")
    local lvObj = d and d:FindFirstChild("Level")
    local beli = beliObj and tonumber(beliObj.Value) or 0
    local lv = lvObj and tonumber(lvObj.Value) or 0
    return beli, lv
end

-- Bảo toàn ĐẦY ĐỦ tất cả giá trị trả về (r1, r2, r3) của CommF:InvokeServer
local function invokeCommTimeout(timeoutSec, ...)
    local done, packed = false, nil
    local args = table.pack(...)
    local th = task.spawn(function()
        packed = table.pack(pcall(function()
            return CommF:InvokeServer(table.unpack(args, 1, args.n))
        end))
        done = true
    end)
    local deadline = os.clock() + (timeoutSec or 4.0)
    while not done and not S.Destroyed and os.clock() < deadline do
        task.wait(0.05)
    end
    if not done then
        pcall(task.cancel, th)
        return false, "TIMEOUT"
    end
    return table.unpack(packed, 1, packed.n)
end

-- Chỉ nhận diện TRÁI ÁC QUỶ VẬT LÝ (chưa ăn), bỏ qua kỹ năng Trái đã ăn (ToolTip == "Blox Fruit")
local function isPhysicalFruit(tool)
    if not (tool and tool:IsA("Tool")) then return false end
    if tostring(tool.ToolTip or "") == "Blox Fruit" then return false end
    if tool:FindFirstChild("EatRemote") ~= nil then return true end
    if tool:GetAttribute("OriginalName") ~= nil then return true end
    if tool.Name:find("Fruit", 1, true) and tool:FindFirstChild("Fruit") ~= nil then return true end
    return tool.Name:match("%s+[Ff]ruit$") ~= nil
end

local function snapshotPhysicalFruits()
    local set, count = {}, 0
    for _, container in ipairs({ char(), lp:FindFirstChildOfClass("Backpack") }) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if isPhysicalFruit(item) then
                    set[item] = true
                    count += 1
                end
            end
        end
    end
    return set, count
end

local function findNewPhysicalFruit(beforeSet)
    for _, container in ipairs({ char(), lp:FindFirstChildOfClass("Backpack") }) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if isPhysicalFruit(item) and not beforeSet[item] then
                    return item
                end
            end
        end
    end
    return nil
end

local function buildFruitStoreCodes(item)
    local codes, seen = {}, {}
    local function push(c)
        if type(c) == "string" and c ~= "" and not seen[c] then
            seen[c] = true
            codes[#codes + 1] = c
        end
    end

    local orig = item:GetAttribute("OriginalName")
    if type(orig) == "string" and orig ~= "" then
        push(orig)
        if not orig:find("-", 1, true) then push(orig .. "-" .. orig) end
    end

    local base = item.Name:gsub("%s+[Ff]ruit$", ""):gsub("^[Tt]rái%s+", ""):match("^%s*(.-)%s*$") or ""
    if base ~= "" then
        if base:find("-", 1, true) then
            push(base)
        else
            push(base .. "-" .. base)
        end
        local key = base:lower():gsub("[^a-z0-9]", "")
        local aliases = FRUIT_ALIASES[key]
        if aliases then
            for _, al in ipairs(aliases) do push(al) end
        end
    end

    push(item.Name)
    return codes
end

local function hasUnstoredPhysicalFruit()
    local now = os.clock()
    for _, container in ipairs({ char(), lp:FindFirstChildOfClass("Backpack") }) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if isPhysicalFruit(item) and (not failedStoreUntil[item] or now >= failedStoreUntil[item]) then
                    return true
                end
            end
        end
    end
    return false
end

local function refreshFruitDisplay(extraNote)
    local note = extraNote and (" (" .. extraNote .. ")") or ""
    S.FruitText = string.format("🍎 Đã cất: %d%s | Random: %s", S.FruitStored, note, S.FruitRandomInfo)
end

local function bindFruitWatchers()
    local bp = lp:FindFirstChildOfClass("Backpack")
    if bp ~= watchedBag then
        if bagFruitConn then pcall(function() bagFruitConn:Disconnect() end); bagFruitConn = nil end
        watchedBag = bp
        if bp then
            bagFruitConn = bp.ChildAdded:Connect(function(ch)
                if not S.Destroyed and isPhysicalFruit(ch) then nextStoreAt = 0 end
            end)
        end
    end
    local c = char()
    if c ~= watchedChar then
        if charFruitConn then pcall(function() charFruitConn:Disconnect() end); charFruitConn = nil end
        watchedChar = c
        if c then
            charFruitConn = c.ChildAdded:Connect(function(ch)
                if not S.Destroyed and isPhysicalFruit(ch) then nextStoreAt = 0 end
            end)
        end
    end
end

local function storeAllFruits()
    if Cfg.AutoStoreFruit == false then return false end
    local storedAny = false
    local fullName = nil
    local now = os.clock()

    for _, container in ipairs({ char(), lp:FindFirstChildOfClass("Backpack") }) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if not (S.Running and not S.Destroyed) then break end
                if isPhysicalFruit(item) and item.Parent then
                    local skipUntil = failedStoreUntil[item]
                    if not skipUntil or now >= skipUntil then
                        local codes = buildFruitStoreCodes(item)
                        local stored = false
                        for _, code in ipairs(codes) do
                            local ok, res = invokeCommTimeout(3.5, "StoreFruit", code, item)
                            local stillInPlayer = item.Parent ~= nil
                                and (item.Parent == char() or item.Parent == lp:FindFirstChildOfClass("Backpack"))
                            if ok and (res == true or not stillInPlayer) then
                                stored = true
                                storedAny = true
                                S.FruitStored += 1
                                break
                            end
                            local msg = tostring(res or ""):lower()
                            if msg:find("full", 1, true) or msg:find("already", 1, true) or msg:find("max", 1, true) then
                                break
                            end
                        end
                        if not stored and item.Parent then
                            failedStoreUntil[item] = os.clock() + 45
                            fullName = item.Name:gsub("%s+[Ff]ruit$", "")
                        end
                    end
                end
            end
        end
    end

    refreshFruitDisplay(fullName and ("trùng " .. fullName) or nil)
    return storedAny
end

-- Phân tích thông báo / giá trị trả về từ server để lấy chính xác số giây hồi chiêu hoặc lỗi thiếu Beli
local function classifyGachaResponse(...)
    local texts = {}
    local exactCooldownSec = nil
    local priceBeli = nil

    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if type(v) == "number" then
            if v >= 20000 then
                priceBeli = v
            elseif v > 0 and v <= 7500 then
                exactCooldownSec = math.floor(v)
            end
        elseif type(v) == "string" and v ~= "" and v ~= "TIMEOUT" then
            texts[#texts + 1] = v
        end
    end

    local joined = table.concat(texts, " | ")
    local clean = joined:gsub("<[^>]+>", "") -- bỏ tag RichText màu của Notification Blox Fruits
    local low = clean:lower()

    if low:find("money", 1, true) or low:find("beli", 1, true) or low:find("afford", 1, true) or low:find("not enough", 1, true) then
        return "lack_beli", nil, priceBeli, clean
    end
    if low:find("level 50", 1, true) or low:find("lvl 50", 1, true) then
        return "low_level", nil, priceBeli, clean
    end

    local hh, mm, ss = clean:match("(%d+):(%d+):(%d+)")
    if hh and mm and ss then
        exactCooldownSec = tonumber(hh) * 3600 + tonumber(mm) * 60 + tonumber(ss)
    else
        local m2, s2 = clean:match("(%d+):(%d+)")
        if m2 and s2 then
            exactCooldownSec = tonumber(m2) * 60 + tonumber(s2)
        end
    end

    if not exactCooldownSec then
        local hWord = tonumber(low:match("(%d+)%s*hour")) or 0
        local mWord = tonumber(low:match("(%d+)%s*minute")) or 0
        local sWord = tonumber(low:match("(%d+)%s*second")) or 0
        if hWord > 0 or mWord > 0 or sWord > 0 then
            exactCooldownSec = hWord * 3600 + mWord * 60 + sWord
        end
    end

    if exactCooldownSec and exactCooldownSec > 0 then
        return "cooldown", exactCooldownSec, priceBeli, clean
    end
    if low:find("wait", 1, true) or low:find("cooldown", 1, true) or low:find("come back", 1, true)
        or low:find("hour", 1, true) or low:find("minute", 1, true) or low:find("time", 1, true) then
        return "cooldown", 600, priceBeli, clean
    end
    return "unknown", nil, priceBeli, clean
end

-- Nhận diện đúng NPC Zioles / Blox Fruit Gacha (KHÔNG nhầm với Blox Fruit Dealer bán trái thường)
local function isGachaNpcName(name)
    local low = tostring(name or ""):lower()
    return low == "blox fruit gacha"
        or low == "zioles"
        or low == "cousin"
        or low:find("gacha", 1, true) ~= nil
        or low:find("zioles", 1, true) ~= nil
        or low:find("dealer cousin", 1, true) ~= nil
end

local function findGachaNpc()
    for _, folder in ipairs({ Workspace:FindFirstChild("NPCs"), Workspace, RS:FindFirstChild("NPCs") }) do
        if folder then
            for _, obj in ipairs(folder:GetChildren()) do
                if obj:IsA("Model") and isGachaNpcName(obj.Name) then
                    local ok, piv = pcall(obj.GetPivot, obj)
                    if ok and typeof(piv) == "CFrame" then
                        return obj, piv
                    end
                    local hrp = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head")
                    if hrp and hrp:IsA("BasePart") then
                        return obj, hrp.CFrame
                    end
                end
            end
        end
    end
    return nil, nil
end

local function getFallbackZiolesCF()
    if SEA3_PLACES[game.PlaceId] then return ZIOLES_SEA3_CF end
    if game.PlaceId == 4442272183 then return ZIOLES_SEA2_CF end
    return ZIOLES_SEA1_CF
end

-- Hỗ trợ bấm nút mua trên Dialogue / GachaWindow nếu đứng cạnh NPC Zioles và game mở hộp thoại
local function clickOpenGachaDialogueIfAny()
    local pg = lp:FindFirstChildOfClass("PlayerGui")
    local main = pg and pg:FindFirstChild("Main")
    if not main then return end

    local fireSig = env.firesignal or firesignal
    local getConns = env.getconnections or getconnections
    local function activateBtn(btn)
        if not (btn and btn:IsA("GuiButton") and btn.Visible) then return false end
        if type(fireSig) == "function" then
            pcall(fireSig, btn.Activated)
            pcall(fireSig, btn.MouseButton1Click)
            return true
        elseif type(getConns) == "function" then
            for _, sig in ipairs({ btn.Activated, btn.MouseButton1Click }) do
                local ok, list = pcall(getConns, sig)
                if ok and type(list) == "table" then
                    for _, c in ipairs(list) do
                        pcall(function() c:Fire() end)
                    end
                end
            end
            return true
        end
        return false
    end

    local dlg = main:FindFirstChild("Dialogue")
    if dlg and dlg:IsA("GuiObject") and dlg.Visible then
        local opt1 = dlg:FindFirstChild("Option1", true)
        if opt1 and opt1:IsA("GuiButton") then
            activateBtn(opt1)
            task.wait(0.2)
        end
        local cancelBtn = dlg:FindFirstChild("Cancel", true)
        if cancelBtn and cancelBtn:IsA("GuiButton") then
            activateBtn(cancelBtn)
        end
    end

    local gw = main:FindFirstChild("GachaWindow", true)
    if gw and gw:IsA("GuiObject") and gw.Visible then
        for _, d in ipairs(gw:GetDescendants()) do
            if d:IsA("GuiButton") and d.Visible then
                local nm = (d.Name .. " " .. (d:IsA("TextButton") and d.Text or "")):lower()
                if nm:find("buy", 1, true) or nm:find("roll", 1, true) or nm:find("spin", 1, true) or nm:find("beli", 1, true) then
                    activateBtn(d)
                    task.wait(0.25)
                    break
                end
            end
        end
        for _, d in ipairs(gw:GetDescendants()) do
            if d:IsA("GuiButton") and d.Visible then
                local nm = d.Name:lower()
                if nm:find("close", 1, true) or nm:find("exit", 1, true) or nm:find("cancel", 1, true) then
                    activateBtn(d)
                    break
                end
            end
        end
    end
end

-- Thực hiện 1 lượt gọi Gacha chuẩn + kiểm chứng kết quả thật (Balo có trái mới / Beli giảm / thông báo server)
local function executeGachaRollAttempt(nearNpcModel)
    local beforeSet, _ = snapshotPhysicalFruits()
    local beliBefore, lv = readBeliAndLevel()
    if lv > 0 and lv < 50 then
        return "low_level", nil
    end
    if beliBefore > 0 and beliBefore < 20000 then
        return "lack_beli", nil
    end

    local sinceClock = os.clock()
    if nearNpcModel then
        local firePrompt = env.fireproximityprompt or fireproximityprompt
        local fireClick = env.fireclickdetector or fireclickdetector
        if type(firePrompt) == "function" then
            local pp = nearNpcModel:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pp then pcall(firePrompt, pp) end
        end
        if type(fireClick) == "function" then
            local cd = nearNpcModel:FindFirstChildWhichIsA("ClickDetector", true)
            if cd then pcall(fireClick, cd) end
        end
    end

    local function waitRollReplication(maxWait)
        local nf = nil
        local bNow = beliBefore
        local dl = os.clock() + (maxWait or 0.65)
        repeat
            nf = findNewPhysicalFruit(beforeSet)
            bNow = readBeliAndLevel()
            if nf or (beliBefore > 0 and bNow < beliBefore) then break end
            task.wait(0.12)
        until os.clock() >= dl
        return nf, bNow
    end

    -- Lượt 1: Gọi trực tiếp ("Cousin", "Buy") để KHÔNG bị vướng debounce 0.5s-0.8s của lệnh "Check" phía trước
    local okBuy, b1, b2, b3 = invokeCommTimeout(3.8, "Cousin", "Buy")
    local newFruit, beliAfter = waitRollReplication(0.6)
    local okChk, c1, c2, c3 = false, nil, nil, nil

    local rolledOk = (newFruit ~= nil)
        or (beliBefore > 0 and beliAfter < beliBefore)
        or (okBuy and b1 == true)

    -- Lượt 2 (dự phòng khi đứng cạnh NPC Zioles hoặc bản game bắt buộc mở phiên "Check" trước "Buy"): chờ đủ 0.9s qua debounce
    if not rolledOk then
        local preNotify = readRecentNotificationText(sinceClock)
        local preKind = classifyGachaResponse(b1, b2, b3, preNotify)
        if preKind ~= "cooldown" and preKind ~= "lack_beli" and preKind ~= "low_level" then
            task.wait(0.65)
            okChk, c1, c2, c3 = invokeCommTimeout(3.5, "Cousin", "Check")
            task.wait(0.9)
            okBuy, b1, b2, b3 = invokeCommTimeout(3.8, "Cousin", "Buy")
            if nearNpcModel then
                pcall(clickOpenGachaDialogueIfAny)
            end
            newFruit, beliAfter = waitRollReplication(0.75)
            rolledOk = (newFruit ~= nil)
                or (beliBefore > 0 and beliAfter < beliBefore)
                or (okBuy and b1 == true)
        end
    end

    if rolledOk then
        local fruitLabel = nil
        if newFruit then
            fruitLabel = newFruit.Name:gsub("%s+[Ff]ruit$", "")
        elseif type(b1) == "string" and b1 ~= "" and b1 ~= "TIMEOUT" then
            fruitLabel = b1:sub(1, 18)
        end
        S.FruitRolled += 1
        S.FruitRandomInfo = fruitLabel
            and string.format("đã quay #%d (%s)!", S.FruitRolled, fruitLabel)
            or string.format("đã quay #%d!", S.FruitRolled)
        saveCooldownUntil(os.time() + 7205)
        needNpcVisit = false
        refreshFruitDisplay()

        if Cfg.AutoStoreFruit ~= false then
            for _ = 1, 6 do
                if S.Destroyed or not S.Running then break end
                if storeAllFruits() and not hasUnstoredPhysicalFruit() then break end
                task.wait(0.25)
            end
        end
        return "rolled", nil
    end

    if b1 == "TIMEOUT" or (not okBuy and not okChk) then
        return "timeout", nil
    end

    local notifyText = readRecentNotificationText(sinceClock)
    local kind, cdSec, priceBeli = classifyGachaResponse(b1, b2, b3, c1, c2, c3, notifyText)
    if priceBeli and beliBefore > 0 and beliBefore < priceBeli then
        return "lack_beli", nil
    end
    return kind, cdSec
end

-- Bước 1 (chạy nền nhẹ): thử từ xa hoặc cập nhật đồng hồ đếm ngược; nếu bị chặn khoảng cách -> đặt cờ ghé NPC Zioles
local function probeRemoteGacha()
    if Cfg.AutoRandomFruit == false or S.Hopping or visitingNpc or not lp.Team then return end

    local rem = remainingCooldownSec()
    if rem > 0 then
        needNpcVisit = false
        S.FruitRandomInfo = formatWaitSec(rem)
        nextGachaProbeAt = os.clock() + 15
        refreshFruitDisplay()
        return
    end

    local beli, lv = readBeliAndLevel()
    if lv > 0 and lv < 50 then
        S.FruitRandomInfo = "cần Lv 50+"
        nextGachaProbeAt = os.clock() + 60
        refreshFruitDisplay()
        return
    end
    if beli > 0 and beli < 20000 then
        S.FruitRandomInfo = "thiếu Beli"
        nextGachaProbeAt = os.clock() + 45
        refreshFruitDisplay()
        return
    end

    lastRemoteProbed = true
    local outcome, cdSec = executeGachaRollAttempt(nil)
    if outcome == "rolled" then
        nextGachaProbeAt = os.clock() + 30
    elseif outcome == "lack_beli" then
        needNpcVisit = false
        S.FruitRandomInfo = "thiếu Beli"
        nextGachaProbeAt = os.clock() + 60
    elseif outcome == "low_level" then
        needNpcVisit = false
        S.FruitRandomInfo = "cần Lv 50+"
        nextGachaProbeAt = os.clock() + 60
    elseif outcome == "cooldown" then
        local waitS = math.max(60, tonumber(cdSec) or 600)
        saveCooldownUntil(os.time() + waitS)
        needNpcVisit = false
        S.FruitRandomInfo = formatWaitSec(waitS)
        nextGachaProbeAt = os.clock() + 20
    elseif outcome == "timeout" then
        S.FruitRandomInfo = "mạng trễ, thử lại..."
        nextGachaProbeAt = os.clock() + 15
    else
        -- Server trả nil/false mà KHÔNG có thông báo hồi chiêu -> bị chặn khoảng cách, cần đứng cạnh NPC Zioles!
        if Cfg.AutoVisitGachaNPC ~= false then
            needNpcVisit = true
            S.FruitRandomInfo = "sắp tới NPC Zioles..."
            nextGachaProbeAt = os.clock() + 25
        else
            S.FruitRandomInfo = "cần đứng gần NPC Zioles"
            nextGachaProbeAt = os.clock() + 45
        end
    end
    refreshFruitDisplay()
end

-- Bước 2 (chạy đồng bộ trên farmThread nên KHÔNG tranh chấp bay): qua cổng Mansion -> đứng cạnh NPC Zioles để random trái!
local function visitNpcAndRollIfDue(callerStage)
    if Cfg.AutoRandomFruit == false or Cfg.AutoVisitGachaNPC == false then return false end
    if S.Destroyed or not S.Running or S.Hopping or visitingNpc or not lp.Team then return false end

    local rem = remainingCooldownSec()
    if rem > 0 then
        needNpcVisit = false
        S.FruitRandomInfo = formatWaitSec(rem)
        refreshFruitDisplay()
        return false
    end

    local beli, lv = readBeliAndLevel()
    if (lv > 0 and lv < 50) or (beli > 0 and beli < 20000) then
        probeRemoteGacha()
        return false
    end

    -- Thử nhanh từ xa 1 lần đầu tiên nếu chưa thử
    if not lastRemoteProbed then
        probeRemoteGacha()
        if not needNpcVisit then
            return false
        end
    end
    if not needNpcVisit then return false end

    visitingNpc = true
    local prevStage = S.Stage
    local stageLabel = callerStage or "Random Trái (NPC Zioles)"

    local okVisit, _ = pcall(function()
        clearHoldPosition()
        AimEngine:Clear()
        cancelTween()

        local _, targetCF = findGachaNpc()
        targetCF = targetCF or getFallbackZiolesCF()
        setLodAnchor(targetCF.Position)

        local r = root()
        -- Ở Sea 3: dùng cổng dịch chuyển hợp lệ của game vào thẳng Mansion (nhanh 0.2s, không bị anti-cheat giật)
        if SEA3_PLACES[game.PlaceId] and r and (r.Position - targetCF.Position).Magnitude > 350 then
            say(stageLabel, "Qua cổng Mansion tới NPC Zioles random trái...")
            S.FruitRandomInfo = "đang tới NPC Zioles..."
            refreshFruitDisplay()
            pcall(function() CommF:InvokeServer("requestEntrance", MANSION_PORTAL_1) end)
            task.wait(0.35)
            r = root()
            if r and (r.Position - targetCF.Position).Magnitude > 450 then
                pcall(function() CommF:InvokeServer("requestEntrance", MANSION_PORTAL_2) end)
                task.wait(0.3)
            end
        end

        say(stageLabel, "Bay tới đứng cạnh NPC Zioles (Blox Fruit Gacha)...")
        S.FruitRandomInfo = "đang tới NPC Zioles..."
        refreshFruitDisplay()

        local standCF = CFrame.new(targetCF.Position + Vector3.new(0, 2.5, 4.0))
        travel(standCF)

        -- Chờ tối đa 2s cho model NPC "Blox Fruit Gacha" stream vào Workspace.NPCs rồi áp sát <= 7 studs
        local npcModel, liveCF = nil, nil
        local streamEnd = os.clock() + 2.0
        while S.Running and not S.Destroyed and not S.Hopping and os.clock() < streamEnd do
            npcModel, liveCF = findGachaNpc()
            if npcModel and liveCF then break end
            task.wait(0.2)
        end
        if liveCF then
            targetCF = liveCF
            local rNow = root()
            if rNow and (rNow.Position - liveCF.Position).Magnitude > 9 then
                travel(CFrame.new(liveCF.Position + Vector3.new(0, 2.5, 3.8)))
            end
        end

        local rCheck = root()
        local distToNpc = rCheck and (rCheck.Position - targetCF.Position).Magnitude or 999
        if distToNpc <= 22 and S.Running and not S.Destroyed and not S.Hopping then
            say(stageLabel, "Đang mua Random Fruit trực tiếp từ NPC Zioles...")
            local outcome, cdSec = executeGachaRollAttempt(npcModel)
            if outcome == "unknown" then
                task.wait(0.35)
                outcome, cdSec = executeGachaRollAttempt(npcModel)
            end

            if outcome == "rolled" then
                say(stageLabel, "Random trái thành công: " .. S.FruitRandomInfo)
                task.wait(0.4)
            elseif outcome == "lack_beli" then
                needNpcVisit = false
                S.FruitRandomInfo = "thiếu Beli"
                nextGachaProbeAt = os.clock() + 90
            elseif outcome == "cooldown" then
                local waitS = math.max(120, tonumber(cdSec) or 900)
                saveCooldownUntil(os.time() + waitS)
                needNpcVisit = false
                S.FruitRandomInfo = formatWaitSec(waitS)
                nextGachaProbeAt = os.clock() + 30
            else
                -- Đã đứng sát NPC Zioles (<= 22 studs) và đủ Beli mà server vẫn từ chối -> chắc chắn tài khoản đang trong 2h hồi chiêu
                saveCooldownUntil(os.time() + 600) -- lưu 10 phút để khi Hop Server không quay lại Mansion liên tục
                needNpcVisit = false
                S.FruitRandomInfo = "hồi chiêu (thử lại 10p)"
                nextGachaProbeAt = os.clock() + 30
            end
        else
            -- Chưa bay tới gần NPC (do đang chuyển trạng thái), giữ cờ để thử lại ở nhịp sau
            S.FruitRandomInfo = "chưa tới gần NPC Zioles"
            nextGachaProbeAt = os.clock() + 20
        end
    end)

    clearLodAnchor()
    clearHoldPosition()
    visitingNpc = false
    if prevStage and prevStage ~= "" then S.Stage = prevStage end
    refreshFruitDisplay()
    return okVisit
end

-- Vòng lặp nền: bắt sự kiện có trái mới -> cất trái ác quỷ từ xa + cập nhật đồng hồ / thăm dò gacha
local fruitWorker = task.spawn(function()
    while not S.Destroyed do
        if S.Running and lp.Team then
            pcall(bindFruitWatchers)
            local now = os.clock()
            if Cfg.AutoStoreFruit ~= false and (now >= nextStoreAt or hasUnstoredPhysicalFruit()) then
                pcall(storeAllFruits)
                nextStoreAt = os.clock() + 1.8
            end
            if Cfg.AutoRandomFruit ~= false and not S.Hopping and not visitingNpc and now >= nextGachaProbeAt then
                pcall(probeRemoteGacha)
            end
        end
        task.wait(0.8)
    end
end)

return {
    IsNpcVisitDue = function()
        return Cfg.AutoRandomFruit ~= false
            and Cfg.AutoVisitGachaNPC ~= false
            and needNpcVisit == true
            and not visitingNpc
            and remainingCooldownSec() <= 0
    end,
    VisitNpcIfDue = visitNpcAndRollIfDue,
    Stop = function()
        if fruitWorker then pcall(task.cancel, fruitWorker); fruitWorker = nil end
        if bagFruitConn then pcall(function() bagFruitConn:Disconnect() end); bagFruitConn = nil end
        if charFruitConn then pcall(function() charFruitConn:Disconnect() end); charFruitConn = nil end
        if commEConn then pcall(function() commEConn:Disconnect() end); commEConn = nil end
    end,
}
end)()

-- Luồng chạy tổng hợp (1 -> 6)
local function runPipeline()
    if not ensureTeamAndReady() then return end
    if not ensureSea3() then return end

    if FruitAuto then FruitAuto.VisitNpcIfDue("Random Trái (NPC Zioles)") end

    stageGodhuman()

    if not S.Running then return end
    stageBossHunt("2/6 Săn Cake Queen", { "Cake Queen" }, CAKE_QUEEN_FALLBACKS, { "Buddy Sword" }, "IceCream")

    if not S.Running or S.Hopping then return end
    stageBossHunt("3/6 Săn Boss Hydra", { "Hydra Leader", "Island Empress" }, HYDRA_FALLBACKS, { "Venom Bow", "Serpent Bow" }, "Hydra")

    -- NGAY SAU KHI LẤY ĐỦ BUDDY SWORD & VENOM BOW: Reset & chia đều Melee / Defense / Sword / Gun trước khi đi farm Mastery!
    if not S.Running or S.Hopping then return end
    stageRebalanceStats("4/6 Reset & Chia chỉ số")

    if not S.Running or S.Hopping then return end
    S.BuddyTarget = tonumber(Cfg.BuddyMastery) or 300
    S.BowTarget = tonumber(Cfg.BowMastery) or 250
    stageFarmMastery("5/6 Mastery Buddy Sword", { "Buddy Sword" }, S.BuddyTarget, "melee")

    if not S.Running or S.Hopping then return end
    stageFarmMastery("6/6 Mastery Venom Bow", { "Venom Bow", "Serpent Bow" }, S.BowTarget, "bow")

    if S.Running and not S.Hopping then
        clearHoldPosition()
        AimEngine:Clear()
        cancelTween()
        stageRebalanceStats("Hoàn tất cân bằng chỉ số")
        say("Hoàn thành!", "Đã mở đủ all chiêu Buddy Sword & Venom Bow + chia đều 4 chỉ số!")
        while S.Running and not S.Destroyed and not S.Hopping do
            if FruitAuto then FruitAuto.VisitNpcIfDue("AFK Random Trái (NPC Zioles)") end
            task.wait(8)
        end
    end
end

-- Vòng lặp nền tự động chia đều điểm chỉ số mỗi khi lên cấp
local statsWorker = task.spawn(function()
    while not S.Destroyed do
        if S.Running and alive() then
            pcall(distributeStatsEvenly)
            pcall(updateMasteryDisplay)
        end
        task.wait(2.5)
    end
end)

-- ═══════════════════════════════════════════════════════════════════════════
-- HỆ THỐNG FIX LAG MỨC ĐỘ TRUNG BÌNH - CAO (FPS BOOST)
--   - Hạ cấp Render, tắt đổ bóng, tắt cỏ 3D, làm phẳng mặt nước, tắt shader mờ/chói
--   - Đổi Map & Quái sang SmoothPlastic, ẩn Decal/Texture & tắt hoàn toàn Particle/Trail/Beam/Explosion
--   - KHÔNG xoá Instance bằng Destroy (tránh gây lỗi nil cho script gốc của game)
--   - Giữ nguyên ngoại hình nhân vật chính (LocalPlayer) và toàn bộ giao diện hồng Anime
-- ═══════════════════════════════════════════════════════════════════════════
local FixLag = (function()
local VFX_DISABLE_CLASSES = {
    ParticleEmitter = true,
    Trail = true,
    Beam = true,
    Fire = true,
    Smoke = true,
    Sparkles = true,
    PointLight = true,
    SpotLight = true,
    SurfaceLight = true,
}

local POST_DISABLE_CLASSES = {
    BlurEffect = true,
    BloomEffect = true,
    SunRaysEffect = true,
    DepthOfFieldEffect = true,
}

local lagQueue = {}
local lagScanThread, lagQueueThread = nil, nil
local lagWsConn, lagLightConn = nil, nil

local function isOwnCharacterDescendant(obj)
    local c = lp.Character
    return c ~= nil and obj:IsDescendantOf(c)
end

local function optimizeLightingObject(obj)
    if not (obj and obj.Parent) then return end
    local cls = obj.ClassName
    if POST_DISABLE_CLASSES[cls] then
        pcall(function() obj.Enabled = false end)
    elseif cls == "ColorCorrectionEffect" and obj.Name == "PortalZColorInvert" then
        pcall(function() obj.Enabled = false end)
    elseif cls == "Atmosphere" then
        pcall(function()
            obj.Density = 0
            obj.Glare = 0
            obj.Haze = 0
        end)
    elseif cls == "Clouds" then
        pcall(function() obj.Enabled = false end)
    end
end

local function optimizeWorldObject(obj)
    if not (obj and obj.Parent) then return end
    local cls = obj.ClassName

    -- Tắt toàn bộ hạt hiệu ứng chiêu thức, tia sáng, khói lửa, vụ nổ (nguyên nhân tụt FPS nặng nhất khi farm)
    if VFX_DISABLE_CLASSES[cls] then
        pcall(function() obj.Enabled = false end)
        return
    elseif cls == "Explosion" then
        pcall(function()
            obj.Visible = false
            obj.BlastPressure = 0
        end)
        return
    elseif cls == "Clouds" then
        pcall(function() obj.Enabled = false end)
        return
    end

    -- Giữ nguyên quần áo, tóc và vũ khí trên người nhân vật của bạn cho đẹp
    if isOwnCharacterDescendant(obj) then return end

    if obj:IsA("BasePart") then
        pcall(function()
            obj.Material = Enum.Material.SmoothPlastic
            obj.Reflectance = 0
            obj.CastShadow = false
        end)
        if cls == "MeshPart" and Cfg.FixLagStripTextures ~= false then
            pcall(function() obj.TextureID = "" end)
        end
    elseif cls == "SpecialMesh" and Cfg.FixLagStripTextures ~= false then
        pcall(function() obj.TextureId = "" end)
    elseif (cls == "Decal" or cls == "Texture") and Cfg.FixLagStripTextures ~= false then
        pcall(function() obj.Transparency = 1 end)
    elseif cls == "SurfaceAppearance" and Cfg.FixLagStripTextures ~= false then
        pcall(function() obj:Destroy() end)
    end
end

local function applyGlobalFixLagSettings()
    pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function() settings().Rendering.EditQualityLevel = Enum.QualityLevel.Level01 end)
    pcall(function() settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01 end)

    pcall(function()
        Lighting.GlobalShadows = false
        Lighting.ShadowSoftness = 0
        Lighting.FogEnd = 9e9
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
        if Lighting.Brightness < 1 then Lighting.Brightness = 2 end
    end)

    pcall(function() Workspace.GlobalWind = Vector3.zero end)

    local terrain = Workspace:FindFirstChildOfClass("Terrain")
    if terrain then
        pcall(function()
            terrain.WaterWaveSize = 0
            terrain.WaterWaveSpeed = 0
            terrain.WaterReflectance = 0
            terrain.WaterTransparency = 0
        end)
        pcall(function()
            if type(sethiddenproperty) == "function" then
                sethiddenproperty(terrain, "Decoration", false)
            end
        end)
    end

    for _, obj in ipairs(Lighting:GetDescendants()) do
        optimizeLightingObject(obj)
    end
end

local function stopFixLag()
    if lagWsConn then pcall(function() lagWsConn:Disconnect() end); lagWsConn = nil end
    if lagLightConn then pcall(function() lagLightConn:Disconnect() end); lagLightConn = nil end
    if lagScanThread then pcall(task.cancel, lagScanThread); lagScanThread = nil end
    if lagQueueThread then pcall(task.cancel, lagQueueThread); lagQueueThread = nil end
    table.clear(lagQueue)
end

local function startFixLag()
    stopFixLag()
    if Cfg.FixLag == false or S.Destroyed then return end

    applyGlobalFixLagSettings()

    -- Chặn ngay hiệu ứng mới sinh ra khi đánh quái / boss (gom theo lô mỗi 0.15s để không nghẽn Lua)
    lagWsConn = Workspace.DescendantAdded:Connect(function(obj)
        if not S.Destroyed and Cfg.FixLag ~= false and #lagQueue < 1000 then
            lagQueue[#lagQueue + 1] = obj
        end
    end)

    lagLightConn = Lighting.DescendantAdded:Connect(function(obj)
        if not S.Destroyed and Cfg.FixLag ~= false then
            task.defer(optimizeLightingObject, obj)
        end
    end)

    lagQueueThread = task.spawn(function()
        while not S.Destroyed and Cfg.FixLag ~= false do
            local n = #lagQueue
            if n > 0 then
                local batch = math.min(n, 260)
                for i = n, n - batch + 1, -1 do
                    local item = lagQueue[i]
                    lagQueue[i] = nil
                    optimizeWorldObject(item)
                end
            end
            task.wait(0.15)
        end
    end)

    -- Quét toàn bộ Map hiện có theo từng gói 350 đối tượng để không gây đơ khung hình lúc mới bật
    lagScanThread = task.spawn(function()
        local ok, list = pcall(Workspace.GetDescendants, Workspace)
        if not ok or type(list) ~= "table" then return end
        for idx, obj in ipairs(list) do
            if S.Destroyed or Cfg.FixLag == false then return end
            optimizeWorldObject(obj)
            if idx % 350 == 0 then
                task.wait(0.03)
            end
        end
    end)
end

if Cfg.FixLag ~= false then
    startFixLag()
end

return {
    Start = startFixLag,
    Stop = stopFixLag,
}
end)()

-- ═══════════════════════════════════════════════════════════════════════════
-- GIAO DIỆN HỒNG ANIME: ✿ CuongDzHub ✿ (TO, DỄ NHÌN, NÚT MỞ/TẮT, HIỆU ỨNG HOA ANH ĐÀO)
-- ═══════════════════════════════════════════════════════════════════════════
return (function()
local uiParent = nil
if type(gethui) == "function" then
    local ok, res = pcall(gethui)
    if ok and res then uiParent = res end
end
uiParent = uiParent or lp:FindFirstChildOfClass("PlayerGui")

for _, oldName in ipairs({ "CuongDzHubUI" }) do
    local oldGui = uiParent and uiParent:FindFirstChild(oldName)
    if oldGui then oldGui:Destroy() end
end

local function make(class, props, par)
    local o = Instance.new(class)
    if class == "TextLabel" or class == "TextButton" or class == "ScreenGui" then
        o.AutoLocalize = false
    end
    for k, v in pairs(props) do o[k] = v end
    o.Parent = par
    return o
end
local function corner(par, r) make("UICorner", { CornerRadius = UDim.new(0, r) }, par) end
local function stroke(par, col, th, tr)
    return make("UIStroke", { Color = col, Thickness = th or 1.5, Transparency = tr or 0 }, par)
end

local C = {
    BgDark   = Color3.fromRGB(68, 16, 50),
    BgMid    = Color3.fromRGB(115, 28, 84),
    BgBright = Color3.fromRGB(165, 52, 122),
    Card     = Color3.fromRGB(105, 26, 76),
    Pink     = Color3.fromRGB(255, 105, 180),
    SoftPink = Color3.fromRGB(255, 190, 226),
    Pastel   = Color3.fromRGB(255, 228, 242),
    White    = Color3.fromRGB(255, 245, 250),
    Muted    = Color3.fromRGB(240, 175, 212),
    Accent   = Color3.fromRGB(255, 72, 142),
}

local gui = make("ScreenGui", {
    Name = "CuongDzHubUI",
    ResetOnSpawn = false,
    DisplayOrder = 100,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, uiParent)

local hud = make("CanvasGroup", {
    Name = "HUD",
    Size = UDim2.fromOffset(660, 264),
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 16),
    BackgroundColor3 = C.BgDark,
    BackgroundTransparency = 0.06,
    BorderSizePixel = 0,
    Active = true,
}, gui)
corner(hud, 18)

local uiScale = make("UIScale", { Scale = 1.15 }, hud)
local function updateViewportScale()
    local cam = Workspace.CurrentCamera
    local vp = (gui.AbsoluteSize.X > 0 and gui.AbsoluteSize) or (cam and cam.ViewportSize)
    if vp then
        uiScale.Scale = math.min(math.clamp(vp.Y / 900, 0.85, 1.3), math.max(0.45, (vp.X - 32) / 660))
    end
end
updateViewportScale()
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), updateViewportScale)

local bgGrad = make("UIGradient", {
    Rotation = 20,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, C.BgMid),
        ColorSequenceKeypoint.new(0.5, C.BgDark),
        ColorSequenceKeypoint.new(1, C.BgBright),
    }),
}, hud)

local hudStroke = stroke(hud, Color3.new(1, 1, 1), 2.8, 0)
local strokeGrad = make("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, C.Pink),
        ColorSequenceKeypoint.new(0.5, C.Pastel),
        ColorSequenceKeypoint.new(1, C.Pink),
    }),
}, hudStroke)

-- Khung ảnh gái Anime bên trái
local artFrame = make("ImageLabel", {
    Name = "AnimeGirl",
    Size = UDim2.fromOffset(166, 240),
    Position = UDim2.fromOffset(12, 12),
    BackgroundColor3 = Color3.fromRGB(255, 160, 208),
    BackgroundTransparency = 0.25,
    BorderSizePixel = 0,
    Image = "",
    ScaleType = Enum.ScaleType.Crop,
}, hud)
corner(artFrame, 14)
stroke(artFrame, C.SoftPink, 2, 0.1)

local artFallback = make("TextLabel", {
    Text = "(◕‿◕✿)\n♡ CuongDz ♡",
    Font = Enum.Font.GothamBold,
    TextSize = 19,
    TextColor3 = C.White,
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
}, artFrame)

task.spawn(function()
    pcall(function()
        local custom = Cfg.AnimeImage
        if type(custom) == "string" and custom:find("^rbxasset") then
            artFrame.Image = custom
            artFallback.Visible = false
            return
        end
        assert(type(writefile) == "function" and type(getcustomasset) == "function")
        local url = type(custom) == "string" and custom:find("^https?://") and custom or nil
        for _ = 1, 5 do
            if url then break end
            local data = HttpService:JSONDecode(game:HttpGet("https://api.waifu.pics/sfw/waifu"))
            if data and type(data.url) == "string" and not data.url:lower():find("%.gif$") then
                url = data.url
            end
        end
        assert(url)
        local ext = (url:match("%.(%w+)$") or "png"):lower()
        if ext ~= "png" and ext ~= "jpg" and ext ~= "jpeg" then ext = "png" end
        local file = "CuongDzHub_waifu." .. ext
        writefile(file, game:HttpGet(url))
        artFrame.Image = getcustomasset(file)
        artFallback.Visible = false
    end)
end)

-- Khu vực thông tin bên phải
local infoX = 192
local infoW = -204

make("TextLabel", {
    Text = "✿ CuongDzHub ✿",
    Font = Enum.Font.GothamBold,
    TextSize = 23,
    TextColor3 = C.SoftPink,
    TextXAlignment = Enum.TextXAlignment.Left,
    Position = UDim2.fromOffset(infoX, 10),
    Size = UDim2.fromOffset(182, 30),
    BackgroundTransparency = 1,
}, hud)

local lagBtn = make("TextButton", {
    Name = "FixLagBtn",
    Text = Cfg.FixLag ~= false and "FIX LAG: ON" or "FIX LAG: OFF",
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = C.White,
    Size = UDim2.fromOffset(92, 28),
    Position = UDim2.new(1, -284, 0, 12),
    BackgroundColor3 = Cfg.FixLag ~= false and C.Pink or C.Card,
    BorderSizePixel = 0,
}, hud)
corner(lagBtn, 14)
stroke(lagBtn, C.SoftPink, 1.4, 0.25)

local hopBtn = make("TextButton", {
    Name = "HopBtn",
    Text = "HOP SERVER",
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = C.White,
    Size = UDim2.fromOffset(94, 28),
    Position = UDim2.new(1, -186, 0, 12),
    BackgroundColor3 = C.BgBright,
    BorderSizePixel = 0,
}, hud)
corner(hopBtn, 14)
stroke(hopBtn, C.SoftPink, 1.4, 0.25)

local runBtn = make("TextButton", {
    Name = "RunBtn",
    Text = "DỪNG",
    Font = Enum.Font.GothamBold,
    TextSize = 13,
    TextColor3 = C.White,
    Size = UDim2.fromOffset(78, 28),
    Position = UDim2.new(1, -86, 0, 12),
    BackgroundColor3 = C.Accent,
    BorderSizePixel = 0,
}, hud)
corner(runBtn, 14)
stroke(runBtn, C.Pastel, 1.4, 0.2)

-- Thanh hiển thị Tên Player & Level
local function formatPlayerTitle()
    local uname = tostring(lp.Name or "?")
    local dname = tostring(lp.DisplayName or uname)
    local namePart = (dname ~= "" and dname ~= uname) and (dname .. " (@" .. uname .. ")") or uname
    local d = lp:FindFirstChild("Data")
    local lv = d and d:FindFirstChild("Level")
    local lvStr = (lv and tonumber(lv.Value)) and ("  •  Lv. " .. tostring(lv.Value)) or ""
    return "👤 Player: " .. namePart .. lvStr
end

local playerCard = make("Frame", {
    Name = "PlayerCard",
    Position = UDim2.fromOffset(infoX, 44),
    Size = UDim2.new(1, infoW, 0, 28),
    BackgroundColor3 = C.Card,
    BackgroundTransparency = 0.25,
    BorderSizePixel = 0,
}, hud)
corner(playerCard, 10)
stroke(playerCard, C.Pink, 1.2, 0.4)

local lPlayer = make("TextLabel", {
    Name = "PlayerNameLabel",
    Text = formatPlayerTitle(),
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextColor3 = C.Pastel,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(12, 0),
    Size = UDim2.new(1, -24, 1, 0),
    BackgroundTransparency = 1,
}, playerCard)

local statusCard = make("Frame", {
    Position = UDim2.fromOffset(infoX, 78),
    Size = UDim2.new(1, infoW, 0, 62),
    BackgroundColor3 = C.Card,
    BackgroundTransparency = 0.3,
    BorderSizePixel = 0,
}, hud)
corner(statusCard, 12)
stroke(statusCard, C.SoftPink, 1.2, 0.55)

local lStage = make("TextLabel", {
    Text = "▶ Khởi động",
    Font = Enum.Font.GothamBold,
    TextSize = 17,
    TextColor3 = C.White,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(12, 6),
    Size = UDim2.new(1, -24, 0, 24),
    BackgroundTransparency = 1,
}, statusCard)

local lStatus = make("TextLabel", {
    Text = "...",
    Font = Enum.Font.GothamMedium,
    TextSize = 14,
    TextColor3 = C.Muted,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Position = UDim2.fromOffset(12, 32),
    Size = UDim2.new(1, -24, 0, 22),
    BackgroundTransparency = 1,
}, statusCard)

-- 2 Thẻ Mastery (Buddy Sword & Venom Bow)
local function makeMasteryCard(title, posScale, offsetLeft)
    local card = make("Frame", {
        Position = UDim2.new(0, infoX + offsetLeft, 0, 148),
        Size = UDim2.fromOffset(222, 54),
        BackgroundColor3 = C.Card,
        BackgroundTransparency = 0.3,
        BorderSizePixel = 0,
    }, hud)
    corner(card, 12)
    stroke(card, C.SoftPink, 1.2, 0.55)
    make("TextLabel", {
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextColor3 = C.Muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(12, 5),
        Size = UDim2.new(1, -24, 0, 16),
        BackgroundTransparency = 1,
    }, card)
    return make("TextLabel", {
        Text = "0 / 300",
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        TextColor3 = C.Pastel,
        TextXAlignment = Enum.TextXAlignment.Left,
        Position = UDim2.fromOffset(12, 24),
        Size = UDim2.new(1, -24, 0, 24),
        BackgroundTransparency = 1,
    }, card)
end

local lBuddy = makeMasteryCard("⚔ BUDDY SWORD MASTERY", 0, 0)
local lBow   = makeMasteryCard("🏹 VENOM BOW MASTERY", 0, 234)

-- Thanh hiển thị 4 chỉ số chia đều
local statCard = make("Frame", {
    Position = UDim2.fromOffset(infoX, 210),
    Size = UDim2.new(1, infoW, 0, 42),
    BackgroundColor3 = C.Card,
    BackgroundTransparency = 0.35,
    BorderSizePixel = 0,
}, hud)
corner(statCard, 10)
stroke(statCard, C.SoftPink, 1, 0.65)

local lStats = make("TextLabel", {
    Text = S.StatsText .. "\n" .. S.FruitText,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextColor3 = C.SoftPink,
    Size = UDim2.new(1, -16, 1, 0),
    Position = UDim2.fromOffset(8, 0),
    TextXAlignment = Enum.TextXAlignment.Center,
    TextWrapped = true,
    BackgroundTransparency = 1,
}, statCard)

-- Lớp hiệu ứng cánh hoa anh đào & ánh sao rơi
local petals = {}
local petalLayer = make("Frame", {
    Name = "AnimePetals",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 6,
    Active = false,
}, hud)

for i = 1, 16 do
    petals[i] = {
        o = make("TextLabel", {
            Text = (i % 3 == 0) and "✦" or "🌸",
            TextSize = 11 + (i % 4) * 3,
            TextColor3 = C.SoftPink,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(22, 22),
            ZIndex = 6,
        }, petalLayer),
        x = math.random() * 650,
        y = math.random() * 260,
        v = 15 + math.random() * 24,
        ph = math.random() * 6.28,
    }
end

-- Nút tròn mở / tắt UI (kéo thả được + phím tắt RightShift)
local toggleBtn = make("TextButton", {
    Name = "UIToggle",
    Text = "🌸",
    Font = Enum.Font.GothamBold,
    TextSize = 28,
    TextColor3 = C.White,
    Size = UDim2.fromOffset(58, 58),
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 16, 0.5, 0),
    BackgroundColor3 = C.Pink,
    BorderSizePixel = 0,
}, gui)
corner(toggleBtn, 29)
stroke(toggleBtn, Color3.new(1, 1, 1), 2.6, 0.08)

-- Kéo thả mượt qua UserInputService (thay cho thuộc tính Draggable cũ đã lỗi thời)
local function makeDraggable(handle, target)
    local dragging, dragInput, startMouse, startPos = false, nil, nil, nil
    local moved = false
    connect(handle.InputBegan, function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging, dragInput, startMouse, startPos, moved = true, inp, inp.Position, target.Position, false
        end
    end)
    connect(UIS.InputChanged, function(inp)
        if not dragging then return end
        if inp == dragInput or inp.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = inp.Position - startMouse
            if delta.Magnitude > 4 then moved = true end
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    connect(UIS.InputEnded, function(inp)
        if inp == dragInput then dragging, dragInput = false, nil end
    end)
    return function() return moved end
end

makeDraggable(hud, hud)
local toggleWasDragged = makeDraggable(toggleBtn, toggleBtn)

local uiVisible = true
local function setUIVisible(v)
    uiVisible = v
    hud.Visible = v
    toggleBtn.Text = v and "🌸" or "💗"
end

connect(toggleBtn.Activated, function()
    if not toggleWasDragged() then setUIVisible(not uiVisible) end
end)
connect(UIS.InputBegan, function(e, gp)
    if not gp and e.KeyCode == Enum.KeyCode.RightShift then
        setUIVisible(not uiVisible)
    end
end)

-- Quản lý bật / dừng luồng Farm & nút Hop thủ công
local farmThread = nil

local function stopRuntimeState()
    clearLodAnchor()
    clearHoldPosition()
    cancelTween()
    releaseHeldInput()
    AimEngine:Clear()
    setStabilizer(false)
    restoreCollisions()
end

local function startFarm()
    if farmThread then pcall(task.cancel, farmThread) end
    S.Running = true
    S.Hopping = false
    runBtn.Text = "DỪNG"
    runBtn.BackgroundColor3 = C.Accent
    farmThread = task.spawn(function()
        while S.Running and not S.Destroyed do
            local ok, err = pcall(runPipeline)
            if not ok and S.Running and not S.Destroyed then
                stopRuntimeState()
                say("Lỗi tự phục hồi", tostring(err):sub(1, 90))
                task.wait(2.5)
            else
                break
            end
        end
    end)
end

connect(runBtn.Activated, function()
    if S.Running then
        S.Running = false
        S.Hopping = false
        if farmThread then pcall(task.cancel, farmThread); farmThread = nil end
        stopRuntimeState()
        runBtn.Text = "CHẠY"
        runBtn.BackgroundColor3 = C.Pink
        say(nil, "Đã tạm dừng bởi người dùng")
    else
        startFarm()
    end
end)

connect(lagBtn.Activated, function()
    Cfg.FixLag = not (Cfg.FixLag ~= false)
    if Cfg.FixLag then
        lagBtn.Text = "FIX LAG: ON"
        lagBtn.BackgroundColor3 = C.Pink
        FixLag.Start()
    else
        lagBtn.Text = "FIX LAG: OFF"
        lagBtn.BackgroundColor3 = C.Card
        FixLag.Stop()
    end
end)

connect(hopBtn.Activated, function()
    if S.Hopping then return end
    -- Dừng luồng farm trước để không tranh chấp với hop
    if farmThread then pcall(task.cancel, farmThread); farmThread = nil end
    stopRuntimeState()
    S.Running = true
    runBtn.Text = "DỪNG"
    runBtn.BackgroundColor3 = C.Accent
    task.spawn(function()
        hopServer("Hop Server thủ công")
    end)
end)

-- Vòng lặp Render hiệu ứng Anime + cập nhật thông số UI
local animT = 0
connect(RunService.RenderStepped, function(dt)
    animT += dt
    if hud.Visible then
        bgGrad.Rotation = 20 + animT * 24
        strokeGrad.Rotation = animT * 85
        artFrame.Position = UDim2.fromOffset(12, 12 + math.sin(animT * 2.1) * 3)
        for _, p in ipairs(petals) do
            p.y += p.v * dt
            if p.y > 270 then
                p.y = -18
                p.x = math.random() * 650
            end
            p.o.Position = UDim2.fromOffset(p.x + math.sin(animT * 1.6 + p.ph) * 14, p.y)
            p.o.Rotation = math.sin(animT + p.ph) * 42
        end
        lPlayer.Text = formatPlayerTitle()
        lStage.Text = "▶ " .. S.Stage
        lStatus.Text = S.Status
        lBuddy.Text = S.Buddy .. " / " .. tostring(S.BuddyTarget or Cfg.BuddyMastery)
        lBow.Text   = S.Bow   .. " / " .. tostring(S.BowTarget or Cfg.BowMastery)
        lStats.Text = S.StatsText .. "\n" .. S.FruitText
    end
    local pulse = math.sin(animT * 3.2) * 3
    toggleBtn.Size = UDim2.fromOffset(58 + pulse, 58 + pulse)
end)

-- API Dọn dẹp sạch sẽ khi chạy lại script
local API = {}
function API.Destroy()
    if S.Destroyed then return end
    S.Destroyed = true
    S.Running = false
    S.Hopping = false
    if farmThread then pcall(task.cancel, farmThread); farmThread = nil end
    if statsWorker then pcall(task.cancel, statsWorker); statsWorker = nil end
    FruitAuto.Stop()
    FixLag.Stop()
    stopRuntimeState()
    AimEngine:Destroy()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    table.clear(conns)
    if gui and gui.Parent then gui:Destroy() end
    if env.CuongDzHub == API then env.CuongDzHub = nil end
    if _G.CuongDzHubInstance == API then _G.CuongDzHubInstance = nil end
end

env.CuongDzHub = API
_G.CuongDzHubInstance = API

startFarm()
return API
end)()
