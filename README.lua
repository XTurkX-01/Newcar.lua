--!nocheck
--[[
    RIP X | ULTIMATE v4.1  (düzeltme sürümü)
    - Menüyü kaplayan görsel hatası giderildi (X butonu artık küçük, dönen yin-yang)
    - Fling: Click / Loop / Multi — oyuncu + NPC hedefler, araçta olsan da olmasan da çalışır
    - "Karşı fling" kaldırıldı (anlamsızdı). Koruma artık sadece Anti sekmesinde:
      Anti-Fling, Anti-Dev Çekme, Anti-Araç Fling
    - Her toggle / önemli olay artık bildirim (toast) üretir
    - Ayarlar: Arama, Mini Menü, Menü Kilidi, Performans Modu, Düşük FPS Uyarısı, Bağlantı durumu
    - Sistem: Durum Raporu, Hata Raporu Kopyala, Bildirim Geçmişi
    - Geliştirici sekmesi: mobil tasarım + görsel linkleri + döndürme (gizli, Ayarlar'dan açılır)
]]

local Players    = game:GetService("Players")
local UIS        = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Tween      = game:GetService("TweenService")
local Lighting   = game:GetService("Lighting")
local Stats      = game:GetService("Stats")
local Http       = game:GetService("HttpService")

local LP = Players.LocalPlayer
local PG = LP:WaitForChild("PlayerGui")
local VERSION = "v4.1"

if type(_G.RIPX_CLEANUP) == "function" then pcall(_G.RIPX_CLEANUP) end

---------------------------------------------------------------- İLERİ BİLDİRİMLER
local SHELL
local consolePush, notifyPush
local abortRoute, setVehNoCollide, bindAction, resetConfig
local applyTheme, applyScale
local BINDS, KB_HANDLERS, W_KB_RENDER = {}, {}, {}
local TOGGLE_RENDER = {}
local vehicle, mainPart = nil, nil
local routeJob = nil
local UI = {}

---------------------------------------------------------------- 0. SABİTLER
local LIMITS = {
    flySpeed = {20, 600}, vehSpeed = {20, 600}, spinPower = {100, 2000},
    flingPower = {200, 3000}, flingDur = {0.2, 6}, flingOffset = {0, 25},
    clickDur = {0.2, 6}, dwell = {0.1, 5}, fov = {40, 120},
    alarmVol = {0, 10}, fireRadius = {5, 200},
    uiScale = {0.7, 1.3}, uiAnim = {0, 0.6}, uiTransp = {0, 0.7},
    menuW = {280, 460}, menuH = {360, 640}, corner = {0, 24},
    btnH = {30, 60}, fontSize = {10, 20}, pad = {4, 24},
    antiThresh = {60, 500}, giantSize = {6, 30},
}
local THEMES = {
    varsayilan = {BG=Color3.fromRGB(15,15,18), PANEL=Color3.fromRGB(24,24,29),
                  ACC=Color3.fromRGB(210,35,45), ORG=Color3.fromRGB(255,120,30),
                  W=Color3.fromRGB(240,240,240), G=Color3.fromRGB(150,150,160),
                  OK=Color3.fromRGB(60,210,120), INFO=Color3.fromRGB(90,160,255),
                  WARN=Color3.fromRGB(240,190,60)},
    gece       = {BG=Color3.fromRGB(8,10,16), PANEL=Color3.fromRGB(16,20,32),
                  ACC=Color3.fromRGB(80,120,255), ORG=Color3.fromRGB(120,180,255),
                  W=Color3.fromRGB(220,230,255), G=Color3.fromRGB(120,140,175),
                  OK=Color3.fromRGB(70,200,170), INFO=Color3.fromRGB(120,170,255),
                  WARN=Color3.fromRGB(230,190,90)},
    kontrast   = {BG=Color3.fromRGB(0,0,0), PANEL=Color3.fromRGB(28,28,28),
                  ACC=Color3.fromRGB(255,225,0), ORG=Color3.fromRGB(255,255,255),
                  W=Color3.fromRGB(255,255,255), G=Color3.fromRGB(200,200,200),
                  OK=Color3.fromRGB(0,255,120), INFO=Color3.fromRGB(0,200,255),
                  WARN=Color3.fromRGB(255,180,0)},
}
local COL = {}
for k, v in pairs(THEMES.varsayilan) do COL[k] = v end

local CONFIG_FILE = "RIPX_v41_config.json"
local CONFIG_VER  = 7
local MAX_TOASTS  = 5
local TRANSIENT   = { loopFling = true, miniMenu = true }

local IS_TOUCH = UIS.TouchEnabled and not UIS.KeyboardEnabled
local SAFE_TOP = 0

---------------------------------------------------------------- 1. DURUM
local S = {
    fly=false, flySpeed=110, noclip=false, spin=false, spinPower=800,
    infZoom=false, fullbright=false, fov=70, crosshair=false,
    esp=false, espHl=true, espTag=false, espDist=false,
    fpsShow=false, pingShow=false, antiAfk=true,
    -- fling
    loopFling=false, clickFling=false, multiFling=false,
    flingMode="vehicle", flingPower=900,
    flingDur=1.5, flingOffset=3, flingReturn=true, clickDur=1.5,
    -- anti
    antiFling=false, antiLift=false, antiVeh=false, antiThresh=150, giantSize=9,
    alarmOn=false, alarmVol=5, fireRadius=10,
    vehSpeed=110, vehStab=false,
    -- arayüz
    uiTransp=0, uiAnim=0.22, theme="varsayilan", soundOn=true, dwell=0.6,
    miniMenu=false, menuLock=false, perfMode=false, lowFpsWarn=false,
    -- geliştirici (mobil tasarım)
    devMode=false, menuW=340, menuH=480, uiScale=0.90, corner=12,
    btnH=42, fontSize=14, pad=12, anim=true, scroll=true,
    -- görseller
    yinLink="https://ibb.co/nqf3D1wy",
    bgLink="https://ibb.co/3mRrYBkZ",
    yinRotStr="0",
}
local DEFAULTS = {}
for k, v in pairs(S) do DEFAULTS[k] = v end

local DEV_KEYS = { "menuW", "menuH", "uiScale", "corner", "btnH", "fontSize", "pad", "anim", "scroll" }
local FEATURE_KEY = { fly="fly", noclip="noclip", spin="spin", antiafk="antiAfk", esp="esp", alarm="alarmOn" }
local FEATURE_LABELS = { fly="Fly", noclip="Noclip", spin="Spin", antiafk="Anti-AFK", esp="ESP", alarm="Alarm" }

local DIRS = {f=false, b=false, l=false, r=false, u=false, d=false}
local JOY = Vector2.zero
local JOY_ACTIVE = false
local JOY_ID = nil
local CONNS = {}
local FEATURES = {}
local STATE_WATCHERS = {}
local CONTROL_RENDER = {}
local ERRORS = {}
local NOTIFY_LOG = {}
local SCALED = {}
local THEMED = {}
local espCache = {}
local burstUntil = 0
local flingTarget = nil   -- {kind="player"|"npc", obj=...}
local flingHome = nil
local origPlat = {}
local savedVel = {}
local modeOverride, profile = nil, nil
local multiIdx = 0
local npcList = {}
local antiHits = 0
local lastAntiNotify = 0
local ORIG_LIGHT = {
    Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness,
}

---------------------------------------------------------------- 2. YARDIMCILAR
local RNG = { inst = Random.new() }
local function rf(a, b) return RNG.inst:NextNumber(a, b) end

local function clampNum(v, lo, hi)
    v = tonumber(v)
    if not v then return nil end
    if v ~= v then return lo end
    return math.clamp(v, lo, hi)
end

local function stamp()
    local ok, d = pcall(os.date, "%H:%M:%S")
    return ok and d or "--:--:--"
end

local function flatDir(v)
    local f = Vector3.new(v.X, 0, v.Z)
    return f.Magnitude > 1e-3 and f.Unit or Vector3.zero
end

local function isVec3(v) return typeof(v) == "Vector3" end
local function cam() return workspace.CurrentCamera end

local function hum()
    local c = LP.Character
    if not c or not c.Parent then return nil end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return nil end
    return h
end

local function hrp()
    local h = hum()
    if not h then return nil end
    return LP.Character:FindFirstChild("HumanoidRootPart")
end

local function alive() return hum() ~= nil and hrp() ~= nil end

local function conn(fn)
    local ok, c = pcall(fn)
    if ok and c then table.insert(CONNS, c) end
    return ok and c or nil
end

local function disconnectAll()
    for _, c in ipairs(CONNS) do pcall(function() c:Disconnect() end) end
    table.clear(CONNS)
end

local function camForward(cf)
    local look = cf.LookVector
    local f = flatDir(look)
    if f.Magnitude > 0.2 then return f end
    local up = flatDir(cf.UpVector)
    if up.Magnitude == 0 then return Vector3.zero end
    return look.Y < 0 and up or -up
end

local function animT() return S.anim and S.uiAnim or 0 end

---------------------------------------------------------------- 3. HATA / LOG
local lastErr = { key = "", t = 0 }
local function logErr(src, err)
    local key = tostring(src) .. tostring(err)
    if key == lastErr.key and os.clock() - lastErr.t < 2 then return end
    lastErr.key, lastErr.t = key, os.clock()
    local rec = { t = stamp(), src = tostring(src), msg = tostring(err) }
    table.insert(ERRORS, 1, rec)
    if #ERRORS > 100 then table.remove(ERRORS) end
    if type(consolePush) == "function" then pcall(consolePush, rec) end
end

local function safe(src, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then logErr(src, err) end
    return ok, err
end

---------------------------------------------------------------- 4. DURUM DOĞRULAMA
local function setState(key, value)
    local lim = LIMITS[key]
    if lim then
        local n = clampNum(value, lim[1], lim[2])
        if not n then return false end
        value = n
    elseif type(DEFAULTS[key]) == "boolean" then
        value = value and true or false
    elseif key == "theme" then
        if not THEMES[value] then value = "varsayilan" end
    elseif key == "flingMode" then
        if value ~= "vehicle" and value ~= "char" then value = "vehicle" end
    elseif type(DEFAULTS[key]) == "string" then
        value = tostring(value or "")
    end
    S[key] = value
    local w = STATE_WATCHERS[key]
    if w then safe("watch:" .. key, w, value) end
    return true
end

local function refreshControls()
    for _, r in pairs(TOGGLE_RENDER) do pcall(r) end
    for _, r in pairs(CONTROL_RENDER) do pcall(r) end
end

---------------------------------------------------------------- 5. ÖLÇEK / TEMA
local function pruneList(list)
    local j = 0
    for i = 1, #list do
        local e = list[i]
        if e.o and e.o.Parent then j = j + 1; list[j] = e end
    end
    for i = #list, j + 1, -1 do list[i] = nil end
end

applyScale = function()
    pruneList(SCALED)
    for _, e in ipairs(SCALED) do
        local k = e.kind
        if k == "text" then
            e.o.TextSize = math.max(9, math.floor(S.fontSize * e.base / 12 + 0.5))
        elseif k == "corner" then
            e.o.CornerRadius = UDim.new(0, e.base)
        elseif k == "ccorner" then
            e.o.CornerRadius = UDim.new(0, S.corner)
        elseif k == "btnh" then
            local s = e.o.Size
            e.o.Size = UDim2.new(s.X.Scale, s.X.Offset, 0, S.btnH)
        elseif k == "pad" then
            e.o.PaddingLeft = UDim.new(0, S.pad)
            e.o.PaddingRight = UDim.new(0, S.pad)
            e.o.PaddingTop = UDim.new(0, math.floor(S.pad * 0.5))
            e.o.PaddingBottom = UDim.new(0, math.floor(S.pad * 0.5))
        elseif k == "gap" then
            e.o.Padding = UDim.new(0, math.floor(S.pad * 0.6))
        end
    end
    if UI.scale and not UI.animating then UI.scale.Scale = S.uiScale end
    if UI.main and not S.miniMenu then UI.main.Size = UDim2.fromOffset(S.menuW, S.menuH) end
    if UI.content then UI.content.ScrollingEnabled = S.scroll end
    if UI.tabs then UI.tabs.ScrollingEnabled = S.scroll end
end

local function regScale(o, base, kind)
    table.insert(SCALED, { o = o, base = base, kind = kind })
    return o
end

local function refreshEnv()
    IS_TOUCH = UIS.TouchEnabled and not UIS.KeyboardEnabled
    SAFE_TOP = IS_TOUCH and 26 or 0
end

applyTheme = function(name)
    local t = THEMES[name or S.theme] or THEMES.varsayilan
    for k, v in pairs(t) do COL[k] = v end
    pruneList(THEMED)
    for _, e in ipairs(THEMED) do
        pcall(function() e.o[e.prop] = COL[e.key] end)
    end
    if SHELL and SHELL.refreshTab then pcall(SHELL.refreshTab) end
end

local function bindTheme(o, prop, key)
    table.insert(THEMED, { o = o, prop = prop, key = key })
    pcall(function() o[prop] = COL[key] end)
    return o
end

---------------------------------------------------------------- 6. GUI
local GUI = Instance.new("ScreenGui")
GUI.Name = "RIPX_ULTIMATE"
GUI.ResetOnSpawn = false
GUI.IgnoreGuiInset = false
GUI.DisplayOrder = 1000
GUI.Parent = PG
local GUI_OK = true

---------------------------------------------------------------- 6b. GÖRSEL YÜKLEYİCİ
-- NOT: görseller sadece X butonunda ve üst başlık şeridinde, DÜŞÜK opaklıkla kullanılır.
-- Hiçbir görsel menü içeriğinin (buton/slider/toggle) üstünü KAPATMAZ.
local IMG_ASSET = {}
local IMG_USERS = { yin = {}, bg = {} }
local IMG_STATUS = { yin = "bekliyor", bg = "bekliyor" }
local IMG_LBL = {}

local function setImgStatus(name, txt)
    IMG_STATUS[name] = txt
    local l = IMG_LBL[name]
    if l and l.Parent then l.Text = name .. ": " .. txt end
end

local function applyImages(name)
    local a = IMG_ASSET[name]
    if not a then return end
    for _, im in ipairs(IMG_USERS[name]) do
        if im.Parent then
            im.Image = a
            im.Visible = true
        end
    end
    if name == "yin" and UI.art then UI.art.Visible = false end
end

local function regImg(parent, name, transp, z, size)
    local im = Instance.new("ImageLabel")
    im.BackgroundTransparency = 1
    im.Size = size or UDim2.new(1, 0, 1, 0)
    im.ScaleType = Enum.ScaleType.Crop
    im.ImageTransparency = transp
    im.ZIndex = z or 1
    im.Visible = false
    im.Parent = parent
    table.insert(IMG_USERS[name], im)
    if IMG_ASSET[name] then im.Image = IMG_ASSET[name]; im.Visible = true end
    return im
end

local function httpGet(url)
    local reqFn = (syn and syn.request) or (http and http.request) or http_request or request
    if type(reqFn) == "function" then
        local ok, res = pcall(reqFn, { Url = url, Method = "GET" })
        if ok and type(res) == "table" and (res.StatusCode == 200 or res.Success) and res.Body then
            return res.Body
        end
    end
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and #body > 0 then return body end
    return nil
end

local function fetchImage(name)
    local link = S[name .. "Link"]
    if type(link) ~= "string" or link == "" then setImgStatus(name, "link yok") return false end
    local gca = getcustomasset or getsynasset
    if type(gca) ~= "function" or type(writefile) ~= "function" then
        setImgStatus(name, "executor desteklemiyor")
        return false
    end
    setImgStatus(name, "indiriliyor...")
    local lower = link:lower()
    local direct = link
    local isDirect = lower:find("i%.ibb%.co") or lower:match("%.png$") or lower:match("%.jpe?g$")
    if not isDirect then
        local html = httpGet(link)
        if not html then setImgStatus(name, "sayfa açılamadı") return false end
        direct = html:match('property="og:image"%s+content="([^"]+)"')
            or html:match('content="([^"]+)"%s+property="og:image"')
            or html:match('<link rel="image_src" href="([^"]+)"')
        if not direct then setImgStatus(name, "görsel bulunamadı, i.ibb.co linki dene") return false end
        direct = (direct:gsub("&amp;", "&"))
    end
    local ext = direct:lower():match("%.(%a+)$")
    if ext == "jpeg" then ext = "jpg" end
    if ext ~= "png" and ext ~= "jpg" then ext = "png" end
    local file = "RIPX_" .. name .. "." .. ext
    local body = httpGet(direct)
    if body then
        local ok = pcall(writefile, file, body)
        if not ok then setImgStatus(name, "dosya yazılamadı") return false end
    else
        local okI, exists = pcall(function() return isfile and isfile(file) end)
        if not (okI and exists) then setImgStatus(name, "indirilemedi") return false end
    end
    local ok, asset = pcall(gca, file)
    if not ok or not asset then setImgStatus(name, "asset oluşturulamadı") return false end
    IMG_ASSET[name] = asset
    applyImages(name)
    setImgStatus(name, "yüklendi")
    return true
end

local function loadAllImages()
    task.spawn(function() pcall(fetchImage, "yin") end)
    task.spawn(function() pcall(fetchImage, "bg") end)
end

---------------------------------------------------------------- 7. TOAST
local toastHolder
local liveToasts = {}

local function ensureToastHolder()
    if toastHolder and toastHolder.Parent then return toastHolder end
    if not GUI or not GUI.Parent then return nil end
    toastHolder = Instance.new("Frame", GUI)
    toastHolder.Name = "Toasts"
    toastHolder.Size = UDim2.new(0, 250, 0, 0)
    toastHolder.Position = UDim2.new(1, -12, 0, 10 + SAFE_TOP)
    toastHolder.AnchorPoint = Vector2.new(1, 0)
    toastHolder.BackgroundTransparency = 1
    toastHolder.AutomaticSize = Enum.AutomaticSize.Y
    toastHolder.ZIndex = 900
    local l = Instance.new("UIListLayout", toastHolder)
    l.Padding = UDim.new(0, 5)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    return toastHolder
end

local toastN = 0
local function notify(msg, kind)
    kind = kind or "info"
    msg = tostring(msg)

    local rec = { t = stamp(), msg = msg, kind = kind }
    table.insert(NOTIFY_LOG, 1, rec)
    if #NOTIFY_LOG > 100 then table.remove(NOTIFY_LOG) end
    if type(notifyPush) == "function" then pcall(notifyPush, rec) end

    local holder = ensureToastHolder()
    if not holder then return end

    while #liveToasts >= MAX_TOASTS do
        local oldCard = table.remove(liveToasts, 1)
        if oldCard and oldCard.Parent then oldCard:Destroy() end
    end

    toastN = toastN + 1
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundTransparency = S.uiTransp
    card.ZIndex = 901
    card.LayoutOrder = toastN
    card.Parent = holder
    bindTheme(card, "BackgroundColor3", "PANEL")
    regScale(Instance.new("UICorner", card), 0, "ccorner")
    local pad = Instance.new("UIPadding", card)
    pad.PaddingTop = UDim.new(0, 8); pad.PaddingBottom = UDim.new(0, 8)
    pad.PaddingLeft = UDim.new(0, 12); pad.PaddingRight = UDim.new(0, 10)

    local colorKey = (kind == "err" and "ACC") or (kind == "ok" and "OK") or (kind == "warn" and "WARN") or "INFO"
    local bar = Instance.new("Frame", card)
    bar.Size = UDim2.new(0, 4, 1, 0)
    bar.ZIndex = 902
    bar.BorderSizePixel = 0
    bindTheme(bar, "BackgroundColor3", colorKey)

    local lb = Instance.new("TextLabel", card)
    lb.Size = UDim2.new(1, -6, 0, 0)
    lb.AutomaticSize = Enum.AutomaticSize.Y
    lb.Position = UDim2.new(0, 6, 0, 0)
    lb.BackgroundTransparency = 1
    lb.Text = msg
    bindTheme(lb, "TextColor3", "W")
    lb.Font = Enum.Font.GothamMedium
    lb.TextWrapped = true
    lb.TextXAlignment = Enum.TextXAlignment.Left
    lb.ZIndex = 902
    lb.TextSize = math.max(9, math.floor(S.fontSize * 12 / 12 + 0.5))

    table.insert(liveToasts, card)
    if S.soundOn and not S.perfMode then
        local snd = Instance.new("Sound", GUI)
        snd.SoundId = "rbxasset://sounds/electronicpingshort.wav"
        snd.Volume = kind == "err" and 0.4 or 0.15
        snd:Play()
        task.delay(1, function() if snd then snd:Destroy() end end)
    end
    task.delay(2.8, function()
        for i, x in ipairs(liveToasts) do
            if x == card then table.remove(liveToasts, i) break end
        end
        if card and card.Parent then card:Destroy() end
    end)
end

---------------------------------------------------------------- 8. SÜRÜKLEME
local function makeDraggable(frame, handle)
    handle = handle or frame
    local dragging, startPos, startInput, moved = false, nil, nil, false
    conn(function() return handle.InputBegan:Connect(function(i)
        if S.menuLock then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; moved = false
            startPos = frame.Position
            startInput = i.Position
        end
    end) end)
    conn(function() return UIS.InputChanged:Connect(function(i)
        if not dragging then return end
        if i.UserInputType ~= Enum.UserInputType.MouseMovement
        and i.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = i.Position - startInput
        if d.Magnitude > 6 then moved = true end
        if moved then
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + d.X,
                startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end) end)
    conn(function() return UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end) end)
    return function() return moved end
end

---------------------------------------------------------------- 9. WIDGET ALTYAPISI
local W = {}
local currentPage
local ORDER = setmetatable({}, { __mode = "k" })

local function mk(cls, props, parent)
    local o = Instance.new(cls)
    for k, v in pairs(props or {}) do pcall(function() o[k] = v end) end
    parent = parent or currentPage
    if parent and parent == currentPage then
        ORDER[parent] = (ORDER[parent] or 0) + 1
        o.LayoutOrder = ORDER[parent]
    end
    o.Parent = parent
    return o
end

local function row()
    return mk("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 })
end

function W.header(text)
    local l = mk("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1,
        Text = "── " .. text .. " ──", Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    bindTheme(l, "TextColor3", "G")
    regScale(l, 11, "text")
    return l
end

function W.label(text, colorKey)
    local l = mk("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, Text = tostring(text), Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true,
    })
    bindTheme(l, "TextColor3", colorKey or "G")
    regScale(l, 11, "text")
    return l
end

function W.button(text, onClick)
    local b = mk("TextButton", {
        Size = UDim2.new(1, 0, 0, S.btnH), AutoButtonColor = false,
        Text = "", ClipsDescendants = true,
    })
    bindTheme(b, "BackgroundColor3", "PANEL")
    regScale(b, 0, "btnh")
    regScale(Instance.new("UICorner", b), 0, "ccorner")
    local st = Instance.new("UIStroke", b)
    st.Thickness = 1; st.Transparency = 0.55
    bindTheme(st, "Color", "ACC")
    local lb = Instance.new("TextLabel", b)
    lb.Size = UDim2.new(1, 0, 1, 0)
    lb.BackgroundTransparency = 1
    lb.Text = tostring(text)
    lb.Font = Enum.Font.GothamMedium
    lb.ZIndex = 3
    bindTheme(lb, "TextColor3", "W")
    regScale(lb, 12, "text")
    b.Activated:Connect(function() safe("btn:" .. tostring(text), onClick) end)
    return b
end

-- silent=true ise otomatik bildirim üretmez (bu durumda onChange kendi bildirimini kendi yapar)
function W.toggle(key, label, onChange, silent)
    local r = row()
    local lbl = mk("TextLabel", {
        Size = UDim2.new(1, -60, 1, 0), BackgroundTransparency = 1,
        Text = tostring(label), Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, r)
    bindTheme(lbl, "TextColor3", "W")
    regScale(lbl, 12, "text")

    local track = mk("TextButton", {
        Size = UDim2.fromOffset(46, 24), AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0), AutoButtonColor = false, Text = "",
    }, r)
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
    local knob = mk("Frame", {
        Size = UDim2.new(0.4, 0, 0.75, 0), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.24, 0, 0.5, 0),
    }, track)
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
    bindTheme(knob, "BackgroundColor3", "W")

    local first = true
    local function render()
        local on = S[key] and true or false
        track.BackgroundColor3 = on and COL.OK or COL.PANEL
        Tween:Create(knob, TweenInfo.new(animT(), Enum.EasingStyle.Quad), {
            Position = UDim2.new(on and 0.76 or 0.24, 0, 0.5, 0),
        }):Play()
    end
    TOGGLE_RENDER[key] = render
    track.Activated:Connect(function()
        setState(key, not S[key])
        if onChange then safe("toggle:" .. key, onChange, S[key]) end
        render()
        if not silent then
            notify(tostring(label) .. (S[key] and ": AÇIK" or ": KAPALI"), S[key] and "ok" or "info")
        end
    end)
    render()
    return r
end

function W.slider(key, label, step, onChange)
    local lim = LIMITS[key] or { 0, 100 }
    local box = mk("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1 })
    local lbl = mk("TextLabel", {
        Size = UDim2.new(1, -64, 0, 20), BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
    }, box)
    bindTheme(lbl, "TextColor3", "W")
    regScale(lbl, 11, "text")

    local bar = mk("Frame", { Size = UDim2.new(1, 0, 0, 8), Position = UDim2.new(0, 0, 0, 30) }, box)
    bindTheme(bar, "BackgroundColor3", "PANEL")
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
    local fill = mk("Frame", { Size = UDim2.new(0, 0, 1, 0) }, bar)
    bindTheme(fill, "BackgroundColor3", "ACC")
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local function paint()
        local a = (S[key] - lim[1]) / math.max(1e-6, lim[2] - lim[1])
        fill.Size = UDim2.new(math.clamp(a, 0, 1), 0, 1, 0)
        lbl.Text = string.format("%s: %s", tostring(label), tostring(S[key]))
    end
    CONTROL_RENDER[key] = paint

    local function apply(v)
        if step then v = math.floor(v / step + 0.5) * step end
        v = math.floor(v * 1000 + 0.5) / 1000
        setState(key, v)
        paint()
        if onChange then safe("slider:" .. key, onChange, S[key]) end
    end

    local drag = false
    local function fromX(x)
        local w = math.max(1, bar.AbsoluteSize.X)
        local a = math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1)
        apply(lim[1] + (lim[2] - lim[1]) * a)
    end

    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true; fromX(i.Position.X)
        end
    end)
    conn(function() return UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            fromX(i.Position.X)
        end
    end) end)
    conn(function() return UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then drag = false end
    end) end)

    local function small(txt, x)
        local b = mk("TextButton", {
            Size = UDim2.fromOffset(28, 22), AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, x, 0, 0), AutoButtonColor = false,
            Text = txt, Font = Enum.Font.GothamBold, TextSize = 14,
        }, box)
        bindTheme(b, "BackgroundColor3", "PANEL"); bindTheme(b, "TextColor3", "W")
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
        return b
    end
    small("-", -32).Activated:Connect(function() apply(S[key] - (step or 1)) end)
    small("+", 0).Activated:Connect(function() apply(S[key] + (step or 1)) end)

    paint()
    return box
end

function W.input(key, label, onChange)
    local box = mk("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1 })
    local lbl = mk("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = tostring(label),
        Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
    }, box)
    bindTheme(lbl, "TextColor3", "W"); regScale(lbl, 11, "text")
    local tb = mk("TextBox", {
        Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0, 22),
        Text = tostring(S[key]), PlaceholderText = "https://ibb.co/...",
        Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false, ClipsDescendants = true,
    }, box)
    bindTheme(tb, "BackgroundColor3", "PANEL"); bindTheme(tb, "TextColor3", "INFO")
    regScale(Instance.new("UICorner", tb), 0, "ccorner")
    Instance.new("UIPadding", tb).PaddingLeft = UDim.new(0, 8)
    CONTROL_RENDER[key] = function() tb.Text = tostring(S[key]) end
    tb.FocusLost:Connect(function()
        setState(key, tb.Text)
        if onChange then safe("input:" .. key, onChange, S[key]) end
    end)
    return box
end

function W.keybind(action, label)
    local r = row()
    local lbl = mk("TextLabel", {
        Size = UDim2.new(1, -140, 1, 0), BackgroundTransparency = 1,
        Text = tostring(label), Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
    }, r)
    bindTheme(lbl, "TextColor3", "W"); regScale(lbl, 12, "text")
    local btn = mk("TextButton", {
        Size = UDim2.fromOffset(100, 26), AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0), AutoButtonColor = false, Font = Enum.Font.GothamMedium, Text = "",
    }, r)
    bindTheme(btn, "BackgroundColor3", "PANEL"); bindTheme(btn, "TextColor3", "INFO")
    regScale(btn, 11, "text")
    regScale(Instance.new("UICorner", btn), 6, "corner")

    local function render()
        btn.Text = BINDS[action] and BINDS[action].Name or "YOK"
    end
    W_KB_RENDER[action] = render
    btn.Activated:Connect(function()
        btn.Text = "TUŞA BAS..."
        W.capturing = true
        local capture
        capture = UIS.InputBegan:Connect(function(i)
            if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
            capture:Disconnect()
            task.defer(function() W.capturing = false end)
            if i.KeyCode ~= Enum.KeyCode.Escape then bindAction(action, i.KeyCode) end
            render()
        end)
    end)
    render()
    return r
end

function W.select(key, label, options, onChange)
    local r = row()
    local lbl = mk("TextLabel", {
        Size = UDim2.new(1, -140, 1, 0), BackgroundTransparency = 1,
        Text = tostring(label), Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
    }, r)
    bindTheme(lbl, "TextColor3", "W"); regScale(lbl, 12, "text")
    local btn = mk("TextButton", {
        Size = UDim2.fromOffset(100, 26), AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 0, 0.5, 0), AutoButtonColor = false,
        Text = tostring(S[key]), Font = Enum.Font.GothamMedium,
    }, r)
    bindTheme(btn, "BackgroundColor3", "PANEL"); bindTheme(btn, "TextColor3", "INFO")
    regScale(btn, 11, "text")
    regScale(Instance.new("UICorner", btn), 6, "corner")
    CONTROL_RENDER[key] = function() btn.Text = tostring(S[key]) end
    btn.Activated:Connect(function()
        local idx = 1
        for i, o in ipairs(options) do if o == S[key] then idx = i break end end
        local nxt = options[idx % #options + 1]
        setState(key, nxt)
        btn.Text = tostring(S[key])
        if onChange then safe("select:" .. key, onChange, S[key]) end
    end)
    return r
end

---------------------------------------------------------------- 10. KABUK / SEKMELER
local PAGES = {}
local TAB_BTN = {}
local TAB_INFO = {
    { key = "Ana",     label = "Ana" },
    { key = "Hareket", label = "Hareket" },
    { key = "Fling",   label = "Fling" },
    { key = "Anti",    label = "Anti" },
    { key = "Rota",    label = "Rota" },
    { key = "Arac",    label = "Araç" },
    { key = "Gorsel",  label = "Görsel" },
    { key = "Sistem",  label = "Sistem" },
    { key = "Ayarlar", label = "Ayarlar" },
    { key = "Dev",     label = "Geliştirici" },
}

local function buildShell()
    -- DÖNEN YİN-YANG X BUTONU (küçük, yalnızca bu buton üzerinde görsel)
    local BUBBLE = mk("TextButton", {
        Size = UDim2.fromOffset(56, 56), Position = UDim2.new(0, 12, 0.42, 0),
        AutoButtonColor = false, Text = "", BackgroundTransparency = 1, ZIndex = 800,
    }, GUI)
    local spinner = mk("Frame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 801,
    }, BUBBLE)
    local yinWrap = mk("Frame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
        Rotation = tonumber(S.yinRotStr) or 0,
    }, spinner)
    UI.yinWrap = yinWrap

    local art = mk("Frame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0, ZIndex = 801, ClipsDescendants = true,
    }, yinWrap)
    Instance.new("UICorner", art).CornerRadius = UDim.new(1, 0)
    local function ball(size, px, py, color)
        local f = mk("Frame", {
            Size = UDim2.new(size, 0, size, 0), Position = UDim2.new(px, 0, py, 0),
            BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 802,
        }, art)
        Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
        return f
    end
    ball(0.5, 0.25, 0, Color3.new(1, 1, 1))
    ball(0.5, 0.25, 0.5, Color3.new(0, 0, 0))
    ball(0.16, 0.42, 0.17, Color3.new(0, 0, 0))
    ball(0.16, 0.42, 0.67, Color3.new(1, 1, 1))
    local ring = Instance.new("UIStroke", art)
    ring.Thickness = 2
    bindTheme(ring, "Color", "ACC")
    UI.art = art

    local yinImg = regImg(yinWrap, "yin", 0, 803)
    Instance.new("UICorner", yinImg).CornerRadius = UDim.new(1, 0)
    yinImg.ClipsDescendants = true
    local yst = Instance.new("UIStroke", yinImg)
    yst.Thickness = 2
    bindTheme(yst, "Color", "ACC")
    UI.spinner = spinner

    -- ANA MENÜ
    local MAIN = mk("Frame", {
        Size = UDim2.fromOffset(S.menuW, S.menuH), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Visible = false, ZIndex = 500, ClipsDescendants = true,
        BackgroundTransparency = S.uiTransp,
    }, GUI)
    bindTheme(MAIN, "BackgroundColor3", "BG")
    regScale(Instance.new("UICorner", MAIN), 0, "ccorner")
    local us = Instance.new("UIScale", MAIN)
    us.Scale = S.uiScale
    UI.main, UI.scale = MAIN, us

    local TOP = mk("Frame", { Size = UDim2.new(1, 0, 0, 44), ZIndex = 501, BackgroundTransparency = 0.1 }, MAIN)
    bindTheme(TOP, "BackgroundColor3", "PANEL")
    regScale(Instance.new("UICorner", TOP), 0, "ccorner")
    -- başlık şeridinde çok düşük opaklıkta ikinci görsel (küçük alan, menüyü asla kapatmaz)
    regImg(TOP, "bg", 0.82, 500)

    local title = mk("TextLabel", {
        Size = UDim2.new(1, -110, 1, 0), Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1, Text = "RIP X  " .. VERSION,
        Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 502,
    }, TOP)
    bindTheme(title, "TextColor3", "W"); regScale(title, 13, "text")

    local fpsLbl = mk("TextLabel", {
        Size = UDim2.fromOffset(110, 20), Position = UDim2.new(1, -150, 0, 12),
        BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 502, Visible = false,
    }, TOP)
    bindTheme(fpsLbl, "TextColor3", "G"); regScale(fpsLbl, 10, "text")

    local close = mk("TextButton", {
        Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -38, 0, 7),
        AutoButtonColor = false, Text = "×", Font = Enum.Font.GothamBold, ZIndex = 502, TextSize = 18,
    }, TOP)
    bindTheme(close, "BackgroundColor3", "ACC"); bindTheme(close, "TextColor3", "W")
    Instance.new("UICorner", close).CornerRadius = UDim.new(1, 0)

    local TABS = mk("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 0, 46),
        BackgroundColor3 = Color3.fromRGB(18, 18, 22), BackgroundTransparency = 0.3,
        ScrollBarThickness = 2,
        ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = 501,
        AutomaticCanvasSize = Enum.AutomaticSize.X, CanvasSize = UDim2.new(0, 0, 0, 0),
        BorderSizePixel = 0,
    }, MAIN)
    local tl = Instance.new("UIListLayout", TABS)
    tl.FillDirection = Enum.FillDirection.Horizontal
    tl.Padding = UDim.new(0, 4)
    tl.SortOrder = Enum.SortOrder.LayoutOrder
    tl.VerticalAlignment = Enum.VerticalAlignment.Center
    Instance.new("UIPadding", TABS).PaddingLeft = UDim.new(0, 6)
    UI.tabs = TABS

    local CONTENT = mk("ScrollingFrame", {
        Size = UDim2.new(1, -12, 1, -96), Position = UDim2.new(0, 6, 0, 86),
        BackgroundColor3 = Color3.fromRGB(19, 19, 23), BackgroundTransparency = 0.4,
        ScrollBarThickness = 3,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0),
        BorderSizePixel = 0, ZIndex = 501,
    }, MAIN)
    local cl = Instance.new("UIListLayout", CONTENT)
    cl.SortOrder = Enum.SortOrder.LayoutOrder
    regScale(cl, 0, "gap")
    regScale(Instance.new("UIPadding", CONTENT), 0, "pad")
    regScale(Instance.new("UICorner", CONTENT), 0, "ccorner")
    UI.content = CONTENT
    UI.contentPos, UI.contentSize = CONTENT.Position, CONTENT.Size

    local activeTab, curName
    local tabN = 0
    local function refreshTab()
        for n, b in pairs(TAB_BTN) do
            b.BackgroundColor3 = (n == curName) and COL.ACC or COL.PANEL
        end
    end
    local function openPage(name)
        if not PAGES[name] then return end
        for n, p in pairs(PAGES) do p.Visible = (n == name) end
        curName = name
        currentPage = PAGES[name]
        refreshTab()
        activeTab = name
        CONTENT.CanvasPosition = Vector2.zero
    end

    local function addTab(name, label, hidden)
        local page = mk("Frame", {
            Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1,
            AutomaticSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 501,
        }, CONTENT)
        local pl = Instance.new("UIListLayout", page)
        pl.SortOrder = Enum.SortOrder.LayoutOrder
        regScale(pl, 0, "gap")
        PAGES[name] = page

        tabN = tabN + 1
        local tab = mk("TextButton", {
            Size = UDim2.fromOffset(0, 28), AutomaticSize = Enum.AutomaticSize.X,
            Name = name, AutoButtonColor = false, Text = label,
            Font = Enum.Font.GothamMedium, ZIndex = 502, LayoutOrder = tabN,
            Visible = not hidden,
        }, TABS)
        bindTheme(tab, "TextColor3", "W")
        regScale(tab, 11, "text")
        local pad = Instance.new("UIPadding", tab)
        pad.PaddingLeft = UDim.new(0, 10); pad.PaddingRight = UDim.new(0, 10)
        regScale(Instance.new("UICorner", tab), 0, "ccorner")
        tab.BackgroundColor3 = COL.PANEL
        tab.Activated:Connect(function() openPage(name) end)
        TAB_BTN[name] = tab
        return page
    end

    local busy = false
    local function toggleMenu()
        if busy then return end
        if MAIN.Visible then
            if S.anim and S.uiAnim > 0 then
                busy = true; UI.animating = true
                local tw = Tween:Create(us, TweenInfo.new(S.uiAnim, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                    { Scale = S.uiScale * 0.85 })
                tw.Completed:Connect(function()
                    MAIN.Visible = false
                    UI.animating = false; busy = false
                    us.Scale = S.uiScale
                end)
                tw:Play()
            else
                MAIN.Visible = false
            end
        else
            if S.anim and S.uiAnim > 0 then
                busy = true; UI.animating = true
                us.Scale = S.uiScale * 0.85
                MAIN.Visible = true
                local tw = Tween:Create(us, TweenInfo.new(S.uiAnim, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                    { Scale = S.uiScale })
                tw.Completed:Connect(function() UI.animating = false; busy = false end)
                tw:Play()
            else
                us.Scale = S.uiScale
                MAIN.Visible = true
            end
            if not activeTab then openPage("Ana") end
        end
    end

    local bubbleMoved = makeDraggable(BUBBLE)
    BUBBLE.Activated:Connect(function() if not bubbleMoved() then toggleMenu() end end)
    close.Activated:Connect(toggleMenu)
    makeDraggable(MAIN, TOP)

    local frames, last = 0, os.clock()
    conn(function() return RunService.RenderStepped:Connect(function(dt)
        spinner.Rotation = (spinner.Rotation + 70 * dt) % 360
        frames = frames + 1
        local now = os.clock()
        if now - last >= 0.5 then
            local fpsVal = math.floor(frames / (now - last))
            local pingVal = 0
            pcall(function() pingVal = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
            UI.ping = pingVal
            if S.fpsShow or S.pingShow then
                fpsLbl.Visible = true
                fpsLbl.Text = (S.fpsShow and ("FPS " .. fpsVal) or "")
                    .. ((S.fpsShow and S.pingShow) and "  " or "")
                    .. (S.pingShow and ("PING " .. pingVal) or "")
            else
                fpsLbl.Visible = false
            end
            if S.lowFpsWarn and fpsVal > 0 and fpsVal < 20 then
                if os.clock() - (UI.lastFpsWarn or 0) > 5 then
                    UI.lastFpsWarn = os.clock()
                    notify("Düşük FPS: " .. fpsVal, "warn")
                end
            end
            frames, last = 0, now
        end
    end) end)

    return { MAIN = MAIN, BUBBLE = BUBBLE, addTab = addTab, openPage = openPage,
             toggleMenu = toggleMenu, refreshTab = refreshTab,
             getCur = function() return curName end }
end

---------------------------------------------------------------- 11. KONSOL / BİLDİRİM GEÇMİŞİ
local consoleList
local consoleN = 0
local function pushConsole(rec)
    if not consoleList or not consoleList.Parent then return end
    consoleN = consoleN + 1
    local line = Instance.new("TextLabel")
    line.Size = UDim2.new(1, -8, 0, 0)
    line.AutomaticSize = Enum.AutomaticSize.Y
    line.BackgroundTransparency = 1
    line.Font = Enum.Font.Code
    line.TextWrapped = true
    line.TextSize = 10
    line.TextXAlignment = Enum.TextXAlignment.Left
    line.LayoutOrder = -consoleN
    line.Text = string.format("[%s] %s — %s", rec.t, rec.src, rec.msg)
    line.Parent = consoleList
    bindTheme(line, "TextColor3", "ACC")
    local kids = consoleList:GetChildren()
    if #kids > 120 then
        for _, k in ipairs(kids) do
            if k:IsA("TextLabel") then k:Destroy() break end
        end
    end
end
consolePush = pushConsole

local notifyList
local notifyN = 0
local function pushNotifyLog(rec)
    if not notifyList or not notifyList.Parent then return end
    notifyN = notifyN + 1
    local line = Instance.new("TextLabel")
    line.Size = UDim2.new(1, -8, 0, 0)
    line.AutomaticSize = Enum.AutomaticSize.Y
    line.BackgroundTransparency = 1
    line.Font = Enum.Font.Code
    line.TextWrapped = true
    line.TextSize = 10
    line.TextXAlignment = Enum.TextXAlignment.Left
    line.LayoutOrder = -notifyN
    line.Text = string.format("[%s] %s", rec.t, rec.msg)
    line.Parent = notifyList
    local ck = (rec.kind == "err" and "ACC") or (rec.kind == "ok" and "OK") or (rec.kind == "warn" and "WARN") or "INFO"
    bindTheme(line, "TextColor3", ck)
    local kids = notifyList:GetChildren()
    if #kids > 150 then
        for _, k in ipairs(kids) do
            if k:IsA("TextLabel") then k:Destroy() break end
        end
    end
end
notifyPush = pushNotifyLog

---------------------------------------------------------------- 12. KEYBIND
local ACTION_LABELS = {
    fly = "Fly", noclip = "Noclip", spin = "Spin", emergency = "Acil Durdur",
    menu = "Menü", fling = "Fling", route = "Rotayı Başlat", target = "Hedef Seç",
}

bindAction = function(action, key)
    for other, k in pairs(BINDS) do
        if k == key and other ~= action then
            BINDS[other] = nil
            local r = W_KB_RENDER[other]
            if r then pcall(r) end
            notify((ACTION_LABELS[other] or other) .. " tuşu " .. key.Name .. "'e taşındı", "warn")
        end
    end
    BINDS[action] = key
end

local function defaultBinds()
    table.clear(BINDS)
    BINDS.fly = Enum.KeyCode.F
    BINDS.noclip = Enum.KeyCode.G
    BINDS.spin = Enum.KeyCode.R
    BINDS.fling = Enum.KeyCode.Q
    BINDS.emergency = Enum.KeyCode.X
    BINDS.menu = Enum.KeyCode.RightShift
    BINDS.target = Enum.KeyCode.T
    BINDS.route = Enum.KeyCode.V
end

conn(function() return UIS.InputBegan:Connect(function(i, gp)
    if gp or W.capturing then return end
    if i.UserInputType == Enum.UserInputType.Keyboard then
        for action, key in pairs(BINDS) do
            if key == i.KeyCode then
                local h = KB_HANDLERS[action]
                if h then safe("key:" .. action, h) end
                return
            end
        end
    end
end) end)

---------------------------------------------------------------- 13. ARAÇ SİSTEMİ
local vehParts, vehRoots = {}, {}
local origCollide = {}
local noCollideSet = false
local vehWatchers = {}
local refreshQueued = false

local function isSeat(s)
    return s and (s:IsA("VehicleSeat") or s:IsA("Seat"))
end

local function rootModel(seat)
    local fallback = seat:FindFirstAncestorOfClass("Model")
    local m, best = fallback, nil
    while m do
        local hasSeat = m:FindFirstChildWhichIsA("VehicleSeat", true)
                     or m:FindFirstChildWhichIsA("Seat", true)
        if m.PrimaryPart and hasSeat then best = m break end
        local p = m.Parent
        if not (p and p:IsA("Model")) then break end
        m = p
    end
    return best or fallback
end

local function refreshVehParts()
    table.clear(vehParts); table.clear(vehRoots)
    mainPart = nil
    if not vehicle then return end
    local best, bestVol = nil, 0
    local set = {}
    for _, d in ipairs(vehicle:GetDescendants()) do
        if d:IsA("BasePart") then
            table.insert(vehParts, d)
            set[d] = true
            if d.AssemblyRootPart == d then table.insert(vehRoots, d) end
            local v = d.Size.X * d.Size.Y * d.Size.Z
            if v > bestVol and d.Transparency < 0.95 then best, bestVol = d, v end
        end
    end
    local pp = vehicle.PrimaryPart
    if pp and set[pp] and pp.Transparency < 0.95 then mainPart = pp else mainPart = best end
    for p in pairs(origCollide) do
        if not set[p] then origCollide[p] = nil end
    end
    if noCollideSet then
        for _, p in ipairs(vehParts) do
            if origCollide[p] == nil then
                origCollide[p] = p.CanCollide
                p.CanCollide = false
            end
        end
    end
end

local function queueRefresh()
    if refreshQueued then return end
    refreshQueued = true
    task.defer(function()
        refreshQueued = false
        refreshVehParts()
    end)
end

local function watchVehicle()
    for _, c in ipairs(vehWatchers) do pcall(function() c:Disconnect() end) end
    table.clear(vehWatchers)
    if not vehicle then return end
    table.insert(vehWatchers, vehicle.DescendantAdded:Connect(function(d)
        if d:IsA("BasePart") then queueRefresh() end
    end))
    table.insert(vehWatchers, vehicle.DescendantRemoving:Connect(function(d)
        if d:IsA("BasePart") then queueRefresh() end
    end))
end

setVehNoCollide = function(v)
    if v then
        if noCollideSet or not vehicle then return end
        for _, p in ipairs(vehParts) do
            origCollide[p] = p.CanCollide
            p.CanCollide = false
        end
        noCollideSet = true
    elseif noCollideSet then
        for p, orig in pairs(origCollide) do
            if p.Parent then p.CanCollide = orig end
        end
        table.clear(origCollide)
        noCollideSet = false
    end
end

local function clearVehicle(restore)
    if restore then setVehNoCollide(false) else table.clear(origCollide); noCollideSet = false end
    vehicle, mainPart = nil, nil
    table.clear(vehParts); table.clear(vehRoots)
    flingHome = nil
    watchVehicle()
    abortRoute("araç değişti")
end

local function detectVehicle()
    local h = hum()
    local seat = h and h.SeatPart
    if not (isSeat(seat) and seat.Parent and seat:IsDescendantOf(workspace)) then
        if vehicle then clearVehicle(true) end
        return
    end
    local m = rootModel(seat)
    if not m or not m:IsDescendantOf(workspace) then return end
    if m ~= vehicle then
        if vehicle then setVehNoCollide(false) end
        vehicle = m
        refreshVehParts()
        watchVehicle()
        flingHome = nil
        abortRoute("araç değişti")
        notify("Araç: " .. (m.Name or "?"), "info")
    end
end

local function zeroVel()
    for _, p in ipairs(vehRoots) do
        p.AssemblyLinearVelocity = Vector3.zero
        p.AssemblyAngularVelocity = Vector3.zero
    end
end

local function saveVel()
    table.clear(savedVel)
    local targets = vehicle and vehParts or { hrp() }
    for _, p in ipairs(targets) do
        if p then savedVel[p] = { p.AssemblyLinearVelocity, p.AssemblyAngularVelocity } end
    end
end

local function restoreVel()
    for p, v in pairs(savedVel) do
        if p.Parent then
            p.AssemblyLinearVelocity = v[1]
            p.AssemblyAngularVelocity = v[2]
        end
    end
    table.clear(savedVel)
end

---------------------------------------------------------------- 14. HEDEFLEME (OYUNCU + NPC)
local function refreshNpcList()
    table.clear(npcList)
    local charSet = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl.Character then charSet[pl.Character] = true end
    end
    local count = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        if count >= 300 then break end
        if d:IsA("Model") and not charSet[d] and d ~= LP.Character then
            local h = d:FindFirstChildOfClass("Humanoid")
            if h and h.Health > 0 then
                local r = d:FindFirstChild("HumanoidRootPart")
                if r then
                    table.insert(npcList, d)
                    count = count + 1
                end
            end
        end
    end
end

-- handle = {kind="player", obj=Player} | {kind="npc", obj=Model}
local function handleRoot(h)
    if not h then return nil end
    local ch = (h.kind == "player") and h.obj.Character or h.obj
    if not ch or not ch.Parent then return nil end
    return ch:FindFirstChild("HumanoidRootPart")
end

local function handlePos(h)
    local r = handleRoot(h)
    return r and r.Position or nil
end

local function handleAlive(h)
    if not h then return false end
    if h.kind == "player" then
        if not (h.obj.Parent and h.obj.Character) then return false end
    else
        if not h.obj.Parent then return false end
    end
    return handleRoot(h) ~= nil
end

local function handleName(h)
    if not h then return "—" end
    return h.kind == "npc" and (h.obj.Name .. " (NPC)") or h.obj.Name
end

local function isGiant(pl)
    local c = pl and pl.Character
    if not c then return false end
    local ok, sz = pcall(function() return c:GetExtentsSize() end)
    return ok and sz.Y >= S.giantSize
end

local function nearestTarget(maxDist)
    local r = hrp()
    if not r then return nil end
    local best, bd = nil, maxDist or 300
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and pl.Character then
            local rr = pl.Character:FindFirstChild("HumanoidRootPart")
            if rr then
                local d = (rr.Position - r.Position).Magnitude
                if d < bd then best, bd = { kind = "player", obj = pl }, d end
            end
        end
    end
    for _, m in ipairs(npcList) do
        if m.Parent then
            local rr = m:FindFirstChild("HumanoidRootPart")
            if rr then
                local d = (rr.Position - r.Position).Magnitude
                if d < bd then best, bd = { kind = "npc", obj = m }, d end
            end
        end
    end
    return best
end

local function nextMultiPos()
    local r = hrp()
    if not r then return nil end
    local list = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and pl.Character then
            local rr = pl.Character:FindFirstChild("HumanoidRootPart")
            if rr and (rr.Position - r.Position).Magnitude <= 500 then
                table.insert(list, { kind = "player", obj = pl, pos = rr.Position })
            end
        end
    end
    for _, m in ipairs(npcList) do
        if m.Parent then
            local rr = m:FindFirstChild("HumanoidRootPart")
            if rr and (rr.Position - r.Position).Magnitude <= 500 then
                table.insert(list, { kind = "npc", obj = m, pos = rr.Position })
            end
        end
    end
    if #list == 0 then return nil end
    multiIdx = multiIdx % #list + 1
    local chosen = list[multiIdx]
    flingTarget = { kind = chosen.kind, obj = chosen.obj }
    return chosen.pos
end

local function pickTarget()
    local h = nearestTarget(400)
    if h then
        flingTarget = h
        notify("Hedef: " .. handleName(h), "ok")
    else
        notify("Hedef bulunamadı", "warn")
    end
end

---------------------------------------------------------------- 14b. FLING (Click / Loop / Multi)
local function saveHome(mode)
    if mode == "vehicle" and vehicle and mainPart then
        flingHome = { kind = "vehicle", model = vehicle, cf = vehicle:GetPivot() }
    else
        local r = hrp()
        if r then flingHome = { kind = "char", hrp = r, cf = r.CFrame } end
    end
end

local function returnHome()
    local h = flingHome
    flingHome = nil
    if not h then return end
    if h.kind == "vehicle" then
        if h.model and h.model.Parent then
            h.model:PivotTo(h.cf)
            if h.model == vehicle then zeroVel() end
        end
    elseif h.hrp and h.hrp.Parent then
        h.hrp.CFrame = h.cf
    end
end

local function restorePlat()
    local h = origPlat.h
    if h and h.Parent then
        h.PlatformStand = origPlat.p
        h.AutoRotate = origPlat.a
    end
    origPlat = {}
end

local function flingTick()
    if not alive() then return end
    local mode = modeOverride or S.flingMode
    local prof = profile or { mul = 1, off = S.flingOffset }
    local o, pw = prof.off, S.flingPower * prof.mul
    local tp = (S.multiFling and nextMultiPos()) or handlePos(flingTarget)
    if mode == "vehicle" then
        if not (vehicle and mainPart) then
            if not vehicle then notify("Fling: araç yok", "warn") end
            return
        end
        setVehNoCollide(true)
        local base = tp or mainPart.Position
        local pos = base + Vector3.new(rf(-o, o), 0, rf(-o, o))
        vehicle:PivotTo(CFrame.new(pos) * CFrame.Angles(rf(-3, 3), rf(-3, 3), rf(-3, 3)))
        for _, p in ipairs(vehParts) do
            p.AssemblyLinearVelocity = Vector3.new(rf(-pw, pw), rf(pw * 0.2, pw * 0.8), rf(-pw, pw))
            p.AssemblyAngularVelocity = Vector3.new(rf(-pw, pw), rf(-pw, pw), rf(-pw, pw))
        end
    else
        local r, h = hrp(), hum()
        if not (r and h) then return end
        if not origPlat.h then
            origPlat = { h = h, p = h.PlatformStand, a = h.AutoRotate }
        end
        h.PlatformStand = true
        h.AutoRotate = false
        local base = tp or r.Position
        r.CFrame = CFrame.new(base + Vector3.new(rf(-o, o), 0, rf(-o, o)))
            * CFrame.Angles(rf(-3, 3), rf(-3, 3), rf(-3, 3))
        r.AssemblyLinearVelocity = Vector3.new(rf(-pw * 1.5, pw * 1.5), pw * 0.5, rf(-pw * 1.5, pw * 1.5))
        r.AssemblyAngularVelocity = Vector3.new(rf(-pw, pw), rf(-pw, pw), rf(-pw, pw))
    end
end

local function startFling(dur)
    if not alive() then notify("Karakter hazır değil", "warn") return end
    if S.flingMode == "vehicle" and not vehicle then
        notify("Fling: araç gerekli", "warn") return
    end
    modeOverride, profile = nil, nil
    if S.flingReturn and not flingHome then saveHome(S.flingMode) end
    saveVel()
    burstUntil = os.clock() + (dur or S.flingDur)
    if not flingTarget and not S.multiFling then flingTarget = nearestTarget(400) end
    if S.multiFling then notify("Multi Fling başladı", "ok")
    elseif flingTarget then notify("Fling -> " .. handleName(flingTarget), "ok")
    else notify("Fling (hedefsiz)", "info") end
end

local function stopFling(restore)
    burstUntil = 0
    modeOverride, profile = nil, nil
    if S.loopFling then return end
    restorePlat()
    setVehNoCollide(S.noclip)
    if restore ~= false then
        if S.flingReturn then returnHome() else restoreVel() end
    end
end

---------------------------------------------------------------- 14c. ANTİ SİSTEMİ (korumaları ayrı grup)
local antiTouched = setmetatable({}, { __mode = "k" })
local scan = { giants = {}, veh = {}, nGiant = 0, nVeh = 0 }
local giantNear = false
local lastSafe = nil

local function antiRestore()
    for p in pairs(antiTouched) do
        if p.Parent then p.CanCollide = true end
    end
    table.clear(antiTouched)
end

local function ncPart(p)
    if p:IsA("BasePart") and p.CanCollide then
        antiTouched[p] = true
        p.CanCollide = false
    end
end

local function antiScan()
    table.clear(scan.giants); table.clear(scan.veh)
    scan.nGiant, scan.nVeh = 0, 0
    giantNear = false
    local r = hrp()
    if not r then return end
    for _, pl in ipairs(Players:GetPlayers()) do
        local ch = pl ~= LP and pl.Character
        local rr = ch and ch:FindFirstChild("HumanoidRootPart")
        if rr then
            local d = (rr.Position - r.Position).Magnitude
            if d <= 150 then
                if isGiant(pl) then
                    scan.giants[pl] = true
                    scan.nGiant = scan.nGiant + 1
                    if d <= 45 then giantNear = true end
                end
                local h = ch:FindFirstChildOfClass("Humanoid")
                local seat = h and h.SeatPart
                if seat and seat:IsA("VehicleSeat") then
                    local m = rootModel(seat)
                    if m and m ~= vehicle then
                        scan.veh[pl] = m
                        scan.nVeh = scan.nVeh + 1
                    end
                end
            end
        end
    end
end

local function antiCollide()
    if not (S.antiFling or S.antiLift or S.antiVeh) then return end
    local r = hrp()
    if not r then return end
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP then
            local ch = pl.Character
            local rr = ch and ch:FindFirstChild("HumanoidRootPart")
            if rr and (rr.Position - r.Position).Magnitude <= 100 then
                if S.antiFling or (S.antiLift and scan.giants[pl]) then
                    for _, p in ipairs(ch:GetDescendants()) do ncPart(p) end
                end
                local vm = S.antiVeh and scan.veh[pl]
                if vm and vm.Parent then
                    for _, p in ipairs(vm:GetDescendants()) do ncPart(p) end
                end
            end
        end
    end
end

local function antiNotify()
    if os.clock() - lastAntiNotify > 1.5 then
        lastAntiNotify = os.clock()
        notify("Anti: saldırı engellendi", "warn")
    end
end

local function antiTick()
    if not (S.antiFling or S.antiLift) then lastSafe = nil return end
    local r, h = hrp(), hum()
    if not (r and h) then return end
    if h.SeatPart then lastSafe = nil return end
    if S.fly or routeJob or S.loopFling or os.clock() < burstUntil then
        lastSafe = r.CFrame
        return
    end
    local v = r.AssemblyLinearVelocity
    local m = Vector3.new(v.X, math.max(v.Y, 0), v.Z).Magnitude
    local w = r.AssemblyAngularVelocity.Magnitude

    if S.antiFling and (m > S.antiThresh or w > 60) then
        r.AssemblyLinearVelocity = Vector3.zero
        r.AssemblyAngularVelocity = Vector3.zero
        if lastSafe and (r.Position - lastSafe.Position).Magnitude > 12 then r.CFrame = lastSafe end
        antiHits = antiHits + 1
        antiNotify()
        return
    end

    local grounded = h.FloorMaterial ~= Enum.Material.Air
    if S.antiLift and giantNear and lastSafe then
        local rise = r.Position.Y - lastSafe.Position.Y
        if rise > 14 then
            r.AssemblyLinearVelocity = Vector3.zero
            r.AssemblyAngularVelocity = Vector3.zero
            r.CFrame = lastSafe
            antiHits = antiHits + 1
            antiNotify()
            return
        end
    end
    if grounded and m < S.antiThresh * 0.5 then lastSafe = r.CFrame end
end

---------------------------------------------------------------- 15. HAREKET / ROTA
local points = {}

abortRoute = function(reason)
    if not routeJob then return end
    routeJob = nil
    if reason then notify("Rota iptal: " .. reason, "warn") end
end

local function validPoints()
    if #points == 0 then return false, "nokta yok" end
    for i, p in ipairs(points) do
        if not isVec3(p) then return false, "nokta " .. i .. " Vector3 değil" end
    end
    return true
end

local function startRoute(loop)
    local ok, why = validPoints()
    if not ok then notify("Rota: " .. why, "err") return false end
    if not alive() then notify("Karakter hazır değil", "err") return false end
    local list = {}
    for i = 1, #points do list[i] = i end
    routeJob = { list = list, i = 1, wait = os.clock() + S.dwell, loop = loop and true or false }
    notify("Rota başladı (" .. #list .. " nokta)", "ok")
    return true
end

local function validRoute()
    if not routeJob then return false end
    if type(routeJob.list) ~= "table" or #routeJob.list == 0 then return false end
    if type(routeJob.i) ~= "number" or routeJob.i ~= routeJob.i then return false end
    if routeJob.i < 1 or routeJob.i > #routeJob.list then return false end
    if type(routeJob.wait) ~= "number" then return false end
    return true
end

local function moveVehicle(pos)
    vehicle:PivotTo(CFrame.new(pos) * vehicle:GetPivot().Rotation)
    zeroVel()
end

local function moveTick(dt)
    if vehicle and not vehicle.Parent then clearVehicle(false) end

    if routeJob then
        if not validRoute() then abortRoute("geçersiz durum") return end
        if os.clock() < routeJob.wait then return end
        local tp = points[routeJob.list[routeJob.i]]
        if not isVec3(tp) then abortRoute("nokta silindi") return end
        local r = hrp()
        local base = vehicle and vehicle:GetPivot().Position or (r and r.Position)
        if not base then return end
        local diff = tp - base
        local step = (vehicle and S.vehSpeed or S.flySpeed) * dt
        if diff.Magnitude <= step then
            if vehicle then moveVehicle(tp) elseif r then r.CFrame = CFrame.new(tp) end
            if routeJob.i < #routeJob.list then
                routeJob.i = routeJob.i + 1
                routeJob.wait = os.clock() + S.dwell
            elseif routeJob.loop then
                routeJob.i = 1
                routeJob.wait = os.clock() + S.dwell
            else
                abortRoute(nil)
                notify("Rota tamamlandı", "ok")
            end
        else
            local d = diff.Unit * step
            if vehicle then moveVehicle(base + d) elseif r then r.CFrame = r.CFrame + d end
        end
        return
    end

    -- FLY: karakterdeysen karakteri, araçtaysan aracı hareket ettirir (her iki durumda da kontrol sende)
    if S.fly and alive() then
        local c = cam()
        if c then
            local cf = c.CFrame
            local fwd = camForward(cf)
            local rgt = flatDir(cf.RightVector)
            local v = Vector3.zero
            if DIRS.f then v = v + fwd end
            if DIRS.b then v = v - fwd end
            if DIRS.r then v = v + rgt end
            if DIRS.l then v = v - rgt end
            if DIRS.u then v = v + Vector3.yAxis end
            if DIRS.d then v = v - Vector3.yAxis end
            if JOY_ACTIVE then v = v + fwd * (-JOY.Y) + rgt * JOY.X end
            if v.Magnitude > 0 then
                local speed = vehicle and S.vehSpeed or S.flySpeed
                local step = v.Unit * speed * dt
                if vehicle then
                    moveVehicle(vehicle:GetPivot().Position + step)
                    if S.vehStab then
                        for _, p in ipairs(vehRoots) do p.AssemblyAngularVelocity = Vector3.zero end
                    end
                else
                    local r = hrp()
                    if r then
                        r.CFrame = r.CFrame + step
                        r.AssemblyLinearVelocity = Vector3.zero
                    end
                end
            end
        end
    end

    if S.spin and vehicle then
        vehicle:PivotTo(vehicle:GetPivot() * CFrame.Angles(0, (S.spinPower / 100) * dt, 0))
        zeroVel()
    end
end

---------------------------------------------------------------- 16. GÖRSEL
local crosshair

local function applyFullbright(on)
    if on then
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        Lighting.Brightness = 2
    else
        Lighting.Ambient = ORIG_LIGHT.Ambient
        Lighting.OutdoorAmbient = ORIG_LIGHT.OutdoorAmbient
        Lighting.Brightness = ORIG_LIGHT.Brightness
    end
end

local function applyFov()
    local c = cam()
    if not c then return end
    c.FieldOfView = S.infZoom and 25 or S.fov
end

local function espFor(pl)
    local e = espCache[pl]
    local ch = pl.Character
    local head = ch and (ch:FindFirstChild("Head") or ch:FindFirstChild("HumanoidRootPart"))
    if not head then return end
    if not e then e = {}; espCache[pl] = e end
    if S.espHl and not e.hl then
        local hl = Instance.new("Highlight")
        hl.Name = "RIPX_HL"
        hl.FillColor = COL.ACC
        hl.FillTransparency = 0.6
        hl.OutlineColor = COL.W
        hl.Adornee = ch
        hl.Parent = GUI
        e.hl = hl
    end
    if (S.espTag or S.espDist) and not e.tag then
        local bb = Instance.new("BillboardGui")
        bb.Name = "RIPX_TAG"
        bb.Size = UDim2.fromOffset(160, 34)
        bb.StudsOffset = Vector3.new(0, 2.6, 0)
        bb.AlwaysOnTop = true
        bb.Adornee = head
        bb.Parent = GUI
        local tl = Instance.new("TextLabel", bb)
        tl.Size = UDim2.new(1, 0, 1, 0)
        tl.BackgroundTransparency = 1
        tl.Font = Enum.Font.GothamBold
        tl.TextColor3 = COL.W
        tl.TextSize = 12
        tl.TextStrokeTransparency = 0.4
        e.tag, e.tagLbl, e.tagAdornee = bb, tl, head
    end
    if e.hl then e.hl.Adornee = ch end
    if e.tag then
        if e.tagAdornee ~= head then e.tagAdornee = head; e.tag.Adornee = head end
        local parts = {}
        if S.espTag then table.insert(parts, pl.Name) end
        if S.espDist then
            local r = hrp()
            if r then table.insert(parts, math.floor((head.Position - r.Position).Magnitude) .. "m") end
        end
        e.tagLbl.Text = table.concat(parts, "  ")
    end
end

local function espClean(pl)
    local e = espCache[pl]
    if not e then return end
    if e.hl then e.hl:Destroy() end
    if e.tag then e.tag:Destroy() end
    espCache[pl] = nil
end

local function applyEsp(on)
    if not on then
        for pl in pairs(espCache) do espClean(pl) end
        table.clear(espCache)
    end
end

local function refreshCrosshair()
    if crosshair then crosshair.Visible = S.crosshair end
end

---------------------------------------------------------------- 17. ALARM
local alarmSound
local function alarmTick()
    if not S.alarmOn or not vehicle or not mainPart then
        if alarmSound then alarmSound:Stop() end
        return
    end
    local near = nil
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and pl.Character then
            local rr = pl.Character:FindFirstChild("HumanoidRootPart")
            if rr and (rr.Position - mainPart.Position).Magnitude <= S.fireRadius then near = pl break end
        end
    end
    if near then
        if not alarmSound or not alarmSound.Parent then
            alarmSound = Instance.new("Sound", GUI)
            alarmSound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
            alarmSound.Looped = true
        end
        alarmSound.Volume = S.alarmVol / 10
        if not alarmSound.IsPlaying and S.soundOn then alarmSound:Play() end
    elseif alarmSound then
        alarmSound:Stop()
    end
end

---------------------------------------------------------------- 18. FEATURE MANAGER
local function regFeature(id, startFn, stopFn, requires)
    FEATURES[id] = { isRunning = false, start = startFn, stop = stopFn, requires = requires }
end

local function depsOk(f)
    for _, r in ipairs(f.requires or {}) do
        if r == "vehicle" and not vehicle then return false, "araç gerekli" end
        if r == "char" and not alive() then return false, "karakter gerekli" end
    end
    return true
end

-- quiet=true: config yüklerken bildirim spamını önler
local function setFeature(id, on, quiet)
    on = on and true or false
    local f = FEATURES[id]
    if not f then
        logErr("setFeature", "bilinmeyen özellik: " .. tostring(id))
        notify("Bilinmeyen özellik: " .. tostring(id), "err")
        return false
    end
    local key = FEATURE_KEY[id]
    local function sync(v)
        if key then
            setState(key, v)
            local r = TOGGLE_RENDER[key]
            if r then pcall(r) end
        end
    end
    if on == f.isRunning then sync(on) return true end
    if on then
        local ok, why = depsOk(f)
        if not ok then notify(id .. ": " .. why, "warn"); sync(false) return false end
    end
    local ok, err = pcall(on and f.start or f.stop)
    if not ok then
        logErr(id, err)
        pcall(on and f.stop or f.start)
        sync(f.isRunning)
        notify((FEATURE_LABELS[id] or id) .. " başlatılamadı", "err")
        return false
    end
    f.isRunning = on
    sync(on)
    if not quiet then
        notify((FEATURE_LABELS[id] or id) .. (on and ": AÇIK" or ": KAPALI"), on and "ok" or "info")
    end
    return true
end

local function killAllFeatures(except)
    local ids = {}
    for id in pairs(FEATURES) do
        if id ~= except then table.insert(ids, id) end
    end
    for _, id in ipairs(ids) do setFeature(id, false, true) end
end

---------------------------------------------------------------- 19. ACİL DURDURMA
local function emergency()
    killAllFeatures("antiafk")
    for _, k in ipairs({ "fly", "noclip", "spin", "esp", "alarmOn", "loopFling", "multiFling", "clickFling" }) do
        S[k] = false
    end
    burstUntil = 0
    modeOverride, profile = nil, nil
    flingTarget = nil
    abortRoute(nil)
    table.clear(DIRS)
    JOY = Vector2.zero
    JOY_ACTIVE = false
    restorePlat()
    setVehNoCollide(false)
    restoreVel()
    antiRestore()
    flingHome = nil
    if alarmSound then alarmSound:Stop() end
    applyFullbright(false)
    S.fullbright = false
    refreshControls()
    notify("ACİL DURDURMA — tüm sistemler sıfırlandı", "err")
end

---------------------------------------------------------------- 20. RESPAWN
local function onCharacter(char)
    task.wait(0.4)
    burstUntil = 0
    flingHome = nil
    origPlat = {}
    lastSafe = nil
    table.clear(savedVel)
    table.clear(DIRS)
    abortRoute(nil)
    local r = char and char:FindFirstChild("HumanoidRootPart")
    if r and vehicle and vehicle.Parent then
        pcall(function() r.CFrame = CFrame.new(vehicle:GetPivot().Position + Vector3.new(0, 4, 0)) end)
    end
end

---------------------------------------------------------------- 21. JOYSTICK
local function buildJoystick()
    local pad = mk("Frame", {
        Size = UDim2.fromOffset(110, 110), Position = UDim2.new(0, 18, 1, -140 - SAFE_TOP),
        BackgroundTransparency = 0.6, Visible = false, ZIndex = 700,
    }, GUI)
    bindTheme(pad, "BackgroundColor3", "PANEL")
    Instance.new("UICorner", pad).CornerRadius = UDim.new(1, 0)
    local knob = mk("Frame", {
        Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0.5, -23, 0.5, -23),
        BackgroundTransparency = 0.2, ZIndex = 701,
    }, pad)
    bindTheme(knob, "BackgroundColor3", "ACC")
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function reset()
        JOY = Vector2.zero
        JOY_ACTIVE = false
        JOY_ID = nil
        knob.Position = UDim2.new(0.5, -23, 0.5, -23)
    end

    pad.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.Touch then JOY_ID = i; JOY_ACTIVE = true end
    end)
    conn(function() return UIS.InputChanged:Connect(function(i)
        if not JOY_ACTIVE or i ~= JOY_ID then return end
        local center = pad.AbsolutePosition + pad.AbsoluteSize / 2
        local d = Vector2.new(i.Position.X, i.Position.Y) - center
        local m = math.min(d.Magnitude, pad.AbsoluteSize.X / 2)
        local n = d.Magnitude > 0 and d.Unit or Vector2.zero
        JOY = n * (m / (pad.AbsoluteSize.X / 2))
        knob.Position = UDim2.new(0.5, -23 + n.X * m, 0.5, -23 + n.Y * m)
    end) end)
    conn(function() return UIS.InputEnded:Connect(function(i)
        if i == JOY_ID then reset() end
    end) end)

    STATE_WATCHERS.fly = function(v)
        pad.Visible = (v and UIS.TouchEnabled) and true or false
        if not v then reset() end
    end
    return pad
end

---------------------------------------------------------------- 22. SELF TEST
local function selfTest()
    local results = {}
    local function check(name, cond)
        table.insert(results, (cond and "OK   " or "FAIL ") .. name)
        if not cond then logErr("selftest", name) end
    end
    check("clampNum üst sınır", clampNum(9999, 0, 100) == 100)
    check("clampNum nan", clampNum(0 / 0, 5, 100) == 5)
    check("clampNum nil", clampNum(nil, 5, 100) == nil)
    check("flatDir dik", flatDir(Vector3.new(0, -1, 0)).Magnitude == 0)
    check("isVec3", isVec3(Vector3.one) and not isVec3(CFrame.new()))
    local saved = points
    points = { Vector3.zero, "x" }
    check("validPoints tip hatası", select(1, validPoints()) == false)
    points = saved
    local oldS = S.flySpeed
    setState("flySpeed", 1e9)
    check("setState sınır", S.flySpeed == LIMITS.flySpeed[2])
    setState("flySpeed", oldS)
    check("tema tablosu", THEMES[S.theme] ~= nil)
    check("getcustomasset", type(getcustomasset or getsynasset) == "function")
    check("writefile", type(writefile) == "function")
    check("request", type((syn and syn.request) or (http and http.request) or http_request or request) == "function")
    local ok = 0
    for _, r in ipairs(results) do if r:sub(1, 2) == "OK" then ok = ok + 1 end end
    return ok, #results, results
end

---------------------------------------------------------------- 23. CONFIG
local function configSnapshot()
    local t = { _ver = CONFIG_VER }
    for k, v in pairs(S) do
        if not TRANSIENT[k] then t[k] = v end
    end
    local b = {}
    for a, key in pairs(BINDS) do b[a] = key.Name end
    t._binds = b
    return t
end

local function syncAll()
    applyTheme(S.theme)
    applyScale()
    applyFov()
    applyFullbright(S.fullbright)
    refreshCrosshair()
    applyEsp(false)
    for id, key in pairs(FEATURE_KEY) do setFeature(id, S[key], true) end
    for _, r in pairs(W_KB_RENDER) do pcall(r) end
    if STATE_WATCHERS.devMode then pcall(STATE_WATCHERS.devMode, S.devMode) end
    if STATE_WATCHERS.uiTransp then pcall(STATE_WATCHERS.uiTransp, S.uiTransp) end
    refreshControls()
end

local function mergeConfig(data)
    if type(data) ~= "table" then return false, "kök tablo değil" end
    if data._ver and tonumber(data._ver) ~= CONFIG_VER then
        notify("Config sürümü " .. tostring(data._ver) .. " -> " .. CONFIG_VER, "warn")
    end
    local applied = 0
    for k, def in pairs(DEFAULTS) do
        local v = data[k]
        if not TRANSIENT[k] and v ~= nil and type(v) == type(def) then
            setState(k, v)
            applied = applied + 1
        end
    end
    if type(data._binds) == "table" then
        for a, name in pairs(data._binds) do
            if type(name) == "string" then
                local ok, kc = pcall(function() return Enum.KeyCode:FromName(name) end)
                if ok and kc then BINDS[a] = kc end
            end
        end
    end
    return true, applied
end

local function saveConfig()
    if type(writefile) ~= "function" then notify("writefile yok", "err") return end
    local ok, err = pcall(function() writefile(CONFIG_FILE, Http:JSONEncode(configSnapshot())) end)
    if ok then notify("Config kaydedildi", "ok") else logErr("saveConfig", err) notify("Kayıt hatası", "err") end
end

local function loadConfig()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return false end
    local okF, exists = pcall(isfile, CONFIG_FILE)
    if not okF or not exists then return false end
    local ok, raw = pcall(readfile, CONFIG_FILE)
    if not ok or not raw then notify("Config okunamadı", "err") return false end
    local dok, data = pcall(function() return Http:JSONDecode(raw) end)
    if not dok then
        notify("Config bozuk, varsayılana dönülüyor", "err")
        resetConfig()
        return false
    end
    local mok, res = mergeConfig(data)
    if not mok then resetConfig() return false end
    syncAll()
    notify("Config yüklendi (" .. tostring(res) .. " alan)", "ok")
    return true
end

resetConfig = function()
    for k, v in pairs(DEFAULTS) do setState(k, v) end
    defaultBinds()
    syncAll()
    notify("Varsayılanlara dönüldü", "info")
end

---------------------------------------------------------------- 24. UI DERLEME
local VEH_LBL, TGT_LBL, ANTI_LBL, CONN_LBL

local function doSearch()
    return function(txt)
        txt = (txt or ""):lower()
        if txt == "" then return end
        for _, t in ipairs(TAB_INFO) do
            if t.label:lower():find(txt, 1, true) or t.key:lower():find(txt, 1, true) then
                if t.key == "Dev" and not S.devMode then
                    notify("Geliştirici modu kapalı", "warn")
                    return
                end
                SHELL.openPage(t.key)
                notify("Sekmeye gidildi: " .. t.label, "info")
                return
            end
        end
        notify("Eşleşme bulunamadı: " .. txt, "warn")
    end
end

local function buildUI()
    SHELL = buildShell()

    local ana     = SHELL.addTab("Ana", "Ana")
    local hareket = SHELL.addTab("Hareket", "Hareket")
    local fling   = SHELL.addTab("Fling", "Fling")
    local anti    = SHELL.addTab("Anti", "Anti")
    local rota    = SHELL.addTab("Rota", "Rota")
    local arac    = SHELL.addTab("Arac", "Araç")
    local gorsel  = SHELL.addTab("Gorsel", "Görsel")
    local sistem  = SHELL.addTab("Sistem", "Sistem")
    local ayar    = SHELL.addTab("Ayarlar", "Ayarlar")
    local dev     = SHELL.addTab("Dev", "Geliştirici", not S.devMode)

    -- ANA
    currentPage = ana
    W.header("DURUM")
    VEH_LBL = W.label("Araç: —", "G")
    TGT_LBL = W.label("Hedef: —", "G")
    W.button("Hedef Seç (en yakın oyuncu/NPC)", pickTarget)
    W.button("ACİL DURDURMA", emergency)
    W.header("HIZLI")
    W.toggle("fly", "Fly (araçlı/araçsız)", function(v) setFeature("fly", v) end, true)
    W.toggle("noclip", "Noclip", function(v) setFeature("noclip", v) end, true)
    W.toggle("spin", "Spin", function(v) setFeature("spin", v) end, true)
    W.toggle("antiAfk", "Anti-AFK", function(v) setFeature("antiafk", v) end, true)

    -- HAREKET
    currentPage = hareket
    W.header("HIZ")
    W.slider("flySpeed", "Karakter hızı", 5)
    W.slider("vehSpeed", "Araç hızı", 5)
    W.toggle("vehStab", "Araç stabilizasyonu")
    W.slider("spinPower", "Spin gücü", 25)
    W.header("ROTA")
    W.slider("dwell", "Nokta bekleme", 0.1)
    W.label("Rota aktifken manuel hareket devre dışı kalır.", "WARN")

    -- FLING (sadece hedefleme + fling türleri; koruma yok, o Anti'de)
    currentPage = fling
    W.header("AYAR")
    W.select("flingMode", "Fling modu (araç/karakter)", { "vehicle", "char" })
    W.slider("flingPower", "Güç", 25)
    W.slider("flingDur", "Süre", 0.1)
    W.slider("flingOffset", "Sapma", 0.5)
    W.slider("clickDur", "Click fling süresi", 0.1)
    W.toggle("flingReturn", "Bitince geri dön")
    W.header("FLİNG TÜRLERİ")
    W.toggle("clickFling", "Click Fling (oyuncu/NPC'ye tıkla)")
    W.toggle("loopFling", "Loop Fling (seçilen hedefi sürekli flingler)", nil, true)
    W.toggle("multiFling", "Multi Fling (yakındaki herkesi sırayla, çok hızlı)", function()
        multiIdx = 0
    end)
    W.button("Fling Başlat", function() startFling() end)
    W.button("Fling Durdur", function()
        S.loopFling = false
        stopFling()
        refreshControls()
        notify("Fling durduruldu", "info")
    end)
    W.label("Fling, araçtayken veya araçsızken; oyuncu ve NPC hedefleyebilir. Saldırılardan korunmak için ayrı 'Anti' sekmesini kullan.", "WARN")

    -- ANTI (koruma — fling'den tamamen ayrı grup)
    currentPage = anti
    W.header("KORUMA")
    W.toggle("antiFling", "Anti-Fling (ani hız/dönüşü sıfırla)")
    W.toggle("antiLift", "Anti-Dev Çekme (yukarı çekmeyi geri al)")
    W.toggle("antiVeh", "Anti-Araç Fling (yakın araçların çarpışmasını kapat)")
    W.slider("antiThresh", "Hız limiti", 10)
    W.slider("giantSize", "Dev algılama boyutu (stud)", 0.5)
    ANTI_LBL = W.label("Yakında: dev 0 | araçlı 0 | engellenen 0", "G")
    W.label("Bu sekme saldırı başlatmaz, sadece seni korur. Fling atmak için Fling sekmesini kullan.", "WARN")

    -- ROTA
    currentPage = rota
    W.header("NOKTALAR")
    local listLbl = W.label("Kayıtlı nokta: 0", "W")
    W.button("Mevcut Konumu Ekle", function()
        local r = hrp()
        local base = (vehicle and vehicle.Parent and vehicle:GetPivot().Position) or (r and r.Position)
        if not base then notify("Konum yok", "warn") return end
        table.insert(points, base)
        listLbl.Text = "Kayıtlı nokta: " .. #points
        notify("Nokta eklendi (" .. #points .. ")", "ok")
    end)
    W.button("Son Noktayı Sil", function()
        if #points == 0 then return end
        table.remove(points)
        listLbl.Text = "Kayıtlı nokta: " .. #points
    end)
    W.button("Listeyi Temizle", function()
        table.clear(points)
        listLbl.Text = "Kayıtlı nokta: 0"
        abortRoute(nil)
    end)
    W.button("Rotayı Başlat", function() startRoute(false) end)
    W.button("Döngülü Başlat", function() startRoute(true) end)
    W.button("Rotayı Durdur", function() abortRoute("manuel") end)

    -- ARAÇ
    currentPage = arac
    W.header("ARAÇ")
    W.button("Aracı Buraya Getir", function()
        if not vehicle then notify("Araç yok", "warn") return end
        local r = hrp()
        if r then vehicle:PivotTo(CFrame.new(r.Position + Vector3.new(0, 3, 0))); zeroVel() end
    end)
    W.button("Parça Listesini Yenile", function()
        refreshVehParts()
        notify("Parça listesi yenilendi (" .. #vehParts .. ")", "info")
    end)
    W.header("ALARM")
    W.toggle("alarmOn", "Yakınlık alarmı", function(v) setFeature("alarm", v) end, true)
    W.slider("alarmVol", "Ses", 0.5)
    W.slider("fireRadius", "Yarıçap", 5)

    -- GÖRSEL
    currentPage = gorsel
    W.header("GÖRÜŞ")
    W.toggle("fullbright", "Fullbright", applyFullbright)
    W.toggle("crosshair", "Crosshair", refreshCrosshair)
    W.toggle("infZoom", "InfZoom", applyFov)
    W.slider("fov", "FOV", 1, applyFov)
    W.header("ESP")
    W.toggle("esp", "ESP", function(v) setFeature("esp", v) end, true)
    W.toggle("espHl", "Highlight")
    W.toggle("espTag", "İsim")
    W.toggle("espDist", "Mesafe")
    W.header("TELEMETRİ")
    W.toggle("fpsShow", "FPS")
    W.toggle("pingShow", "Ping")

    -- SİSTEM
    currentPage = sistem
    W.header("KONSOL (hatalar)")
    local cWrap = mk("Frame", { Size = UDim2.new(1, 0, 0, 160), BackgroundTransparency = 1 })
    consoleList = mk("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(12, 12, 15),
        ScrollBarThickness = 2, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0), BorderSizePixel = 0,
    }, cWrap)
    local cl2 = Instance.new("UIListLayout", consoleList)
    cl2.Padding = UDim.new(0, 2); cl2.SortOrder = Enum.SortOrder.LayoutOrder
    for i = #ERRORS, 1, -1 do pushConsole(ERRORS[i]) end
    W.button("Konsolu Temizle", function()
        table.clear(ERRORS)
        for _, c in ipairs(consoleList:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
    end)
    W.button("Hata Raporu Kopyala", function()
        local lines = {}
        for i = 1, math.min(#ERRORS, 25) do
            local e = ERRORS[i]
            table.insert(lines, string.format("[%s] %s — %s", e.t, e.src, e.msg))
        end
        local text = #lines > 0 and table.concat(lines, "\n") or "Hata yok"
        if type(setclipboard) == "function" then
            local ok = pcall(setclipboard, text)
            notify(ok and "Hata raporu kopyalandı" or "Kopyalama başarısız", ok and "ok" or "err")
        else
            notify("setclipboard desteklenmiyor", "warn")
        end
    end)
    W.button("Self-Test Çalıştır", function()
        local ok, total, res = selfTest()
        for _, r in ipairs(res) do pushConsole({ t = stamp(), src = "test", msg = r }) end
        notify(string.format("Test: %d/%d geçti", ok, total), ok == total and "ok" or "err")
    end)
    W.button("Durum Raporu", function()
        local lines = {}
        for id, f in pairs(FEATURES) do
            table.insert(lines, id .. ": " .. (f.isRunning and "AÇIK" or "KAPALI"))
        end
        table.insert(lines, "Araç: " .. (vehicle and vehicle.Name or "yok"))
        table.insert(lines, "Hedef: " .. handleName(flingTarget))
        table.insert(lines, "Rota: " .. (routeJob and "aktif" or "pasif"))
        table.insert(lines, "Anti engellenen: " .. antiHits)
        for _, l in ipairs(lines) do pushConsole({ t = stamp(), src = "durum", msg = l }) end
        notify("Durum raporu konsola yazıldı", "info")
    end)

    W.header("BİLDİRİM GEÇMİŞİ")
    local nWrap = mk("Frame", { Size = UDim2.new(1, 0, 0, 140), BackgroundTransparency = 1 })
    notifyList = mk("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(12, 12, 15),
        ScrollBarThickness = 2, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0), BorderSizePixel = 0,
    }, nWrap)
    local nl2 = Instance.new("UIListLayout", notifyList)
    nl2.Padding = UDim.new(0, 2); nl2.SortOrder = Enum.SortOrder.LayoutOrder
    for i = #NOTIFY_LOG, 1, -1 do pushNotifyLog(NOTIFY_LOG[i]) end
    W.button("Geçmişi Temizle", function()
        table.clear(NOTIFY_LOG)
        for _, c in ipairs(notifyList:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
    end)

    -- AYARLAR
    currentPage = ayar
    W.header("ARAMA")
    local sBox = mk("TextBox", {
        Size = UDim2.new(1, 0, 0, 32), Text = "", PlaceholderText = "Sekme ara (ör. fling, anti, araç)",
        Font = Enum.Font.Code, TextSize = 12, ClearTextOnFocus = false,
    })
    bindTheme(sBox, "BackgroundColor3", "PANEL"); bindTheme(sBox, "TextColor3", "INFO")
    regScale(Instance.new("UICorner", sBox), 0, "ccorner")
    Instance.new("UIPadding", sBox).PaddingLeft = UDim.new(0, 8)
    local searchFn = doSearch()
    sBox.FocusLost:Connect(function(enter) if enter then searchFn(sBox.Text) end end)

    W.header("ARAYÜZ")
    W.slider("uiTransp", "Saydamlık", 0.05)
    W.slider("uiAnim", "Animasyon süresi", 0.02)
    W.select("theme", "Tema", { "varsayilan", "gece", "kontrast" })
    W.toggle("soundOn", "Ses")
    W.toggle("miniMenu", "Mini Menü (kompakt)")
    W.toggle("menuLock", "Menü Kilidi (sürüklemeyi engelle)")
    W.toggle("devMode", "Geliştirici modu")
    W.header("PERFORMANS")
    W.toggle("perfMode", "Performans Modu (daha az efekt/ses)")
    W.toggle("lowFpsWarn", "Düşük FPS Uyarısı")
    CONN_LBL = W.label("Bağlantı: —", "G")
    W.header("TUŞLAR")
    for _, a in ipairs({ "fly", "noclip", "spin", "fling", "emergency", "menu", "target", "route" }) do
        W.keybind(a, ACTION_LABELS[a])
    end
    W.header("CONFIG")
    W.button("Kaydet", saveConfig)
    W.button("Yükle", function() if not loadConfig() then notify("Yüklenecek config yok", "warn") end end)
    W.button("Varsayılanlara Dön", function() resetConfig() end)
    W.label("Config: " .. CONFIG_FILE .. " (v" .. CONFIG_VER .. ")", "G")

    -- GELİŞTİRİCİ (sadece "Geliştirici modu" açıkken görünür)
    currentPage = dev
    W.header("MOBİL TASARIM")
    W.slider("menuW", "Mobil tasarım genişliği (px)", 10)
    W.slider("menuH", "Menü yüksekliği (px)", 10)
    W.slider("uiScale", "UI Scale", 0.05)
    W.slider("corner", "Köşe yuvarlaklığı (px)", 1)
    W.slider("btnH", "Buton yüksekliği (px)", 1)
    W.slider("fontSize", "Yazı boyutu (px)", 1)
    W.slider("pad", "Kenar boşluğu (px)", 1)
    W.toggle("anim", "Animasyon")
    W.toggle("scroll", "Kaydırma")
    W.button("Tasarımı Varsayılana Döndür (340/480/0.90/12/42/14/12)", function()
        for _, k in ipairs(DEV_KEYS) do setState(k, DEFAULTS[k]) end
        applyScale()
        refreshControls()
        notify("Tasarım ayarları sıfırlandı", "info")
    end)
    W.header("GÖRSELLER (X butonu ve üst şerit)")
    W.input("yinLink", "Yin-Yang (X butonu) linki")
    W.input("bgLink", "Üst şerit görseli linki")
    W.select("yinRotStr", "X butonu döndürme (derece)", { "0", "90", "180", "270" }, function(v)
        if UI.yinWrap then UI.yinWrap.Rotation = tonumber(v) or 0 end
    end)
    IMG_LBL.yin = W.label("yin: " .. IMG_STATUS.yin, "INFO")
    IMG_LBL.bg = W.label("bg: " .. IMG_STATUS.bg, "INFO")
    W.button("Görselleri Yeniden Yükle", function() loadAllImages() end)
    W.label("Görseller yalnızca X butonunda ve üst başlık şeridinde (düşük opaklık) kullanılır; içerikteki buton/slider/toggle'ları asla kapatmaz.", "WARN")

    SHELL.openPage("Ana")
    currentPage = nil
    applyScale()
end

---------------------------------------------------------------- 25. ÖZELLİKLER
local afkConn

regFeature("fly", function()
    if not alive() then error("karakter yok") end
end, function()
end, { "char" })

regFeature("noclip", function() end, function() end)
regFeature("spin", function() end, function() end, { "vehicle" })

regFeature("antiafk", function()
    if afkConn then afkConn:Disconnect() end
    afkConn = LP.Idled:Connect(function()
        pcall(function()
            local VU = game:GetService("VirtualUser")
            VU:CaptureController()
            VU:ClickButton2(Vector2.zero)
        end)
    end)
end, function()
    if afkConn then afkConn:Disconnect(); afkConn = nil end
end)

regFeature("esp", function() end, function() applyEsp(false) end)
regFeature("alarm", function() end, function()
    if alarmSound then alarmSound:Stop() end
end, { "vehicle" })

---------------------------------------------------------------- 26. ANA DÖNGÜ
local alarmAcc, espAcc, vehAcc, scanAcc, npcAcc = 0, 0, 0, 0, 0
local wasFling = false
local pickAcc = 0

local function mainStep(dt)
    dt = math.min(dt or 0, 1 / 20)

    vehAcc = vehAcc + dt
    if vehAcc >= 0.1 then
        vehAcc = 0
        detectVehicle()
        if VEH_LBL and VEH_LBL.Parent then VEH_LBL.Text = "Araç: " .. (vehicle and vehicle.Name or "—") end
        if TGT_LBL and TGT_LBL.Parent then TGT_LBL.Text = "Hedef: " .. handleName(flingTarget) end
        if ANTI_LBL and ANTI_LBL.Parent then
            ANTI_LBL.Text = string.format("Yakında: dev %d | araçlı %d | engellenen %d",
                scan.nGiant, scan.nVeh, antiHits)
        end
        if CONN_LBL and CONN_LBL.Parent then
            local p = UI.ping or 0
            local txt
            if p <= 0 then txt = "Bağlantı: —"
            elseif p < 150 then txt = "Bağlantı: İyi (" .. p .. "ms)"
            elseif p < 300 then txt = "Bağlantı: Orta (" .. p .. "ms)"
            else txt = "Bağlantı: Zayıf (" .. p .. "ms)" end
            CONN_LBL.Text = txt
        end
    end

    npcAcc = npcAcc + dt
    if npcAcc >= 2 then
        npcAcc = 0
        safe("npcScan", refreshNpcList)
    end

    scanAcc = scanAcc + dt
    if scanAcc >= 0.5 then
        scanAcc = 0
        antiScan()
    end

    if flingTarget and not handleAlive(flingTarget) then flingTarget = nil end

    if S.loopFling and not flingTarget and not S.multiFling then
        pickAcc = pickAcc + dt
        if pickAcc >= 0.5 then pickAcc = 0; flingTarget = nearestTarget(400) end
    end

    local activeFling = S.loopFling or os.clock() < burstUntil
    if activeFling then
        wasFling = true
        if S.flingReturn and not flingHome then saveHome(S.flingMode) end
        flingTick()
    else
        if burstUntil ~= 0 and os.clock() >= burstUntil then
            burstUntil = 0
            stopFling()
        end
        if wasFling then
            wasFling = false
            local r = hrp()
            if r and not vehicle then
                r.AssemblyLinearVelocity = Vector3.zero
                r.AssemblyAngularVelocity = Vector3.zero
            end
        end
        moveTick(dt)
    end

    safe("antiTick", antiTick)

    if vehicle then
        setVehNoCollide(S.noclip or S.fly or activeFling)
    end

    if S.esp then
        espAcc = espAcc + dt
        if espAcc >= (S.perfMode and 0.6 or 0.25) then
            espAcc = 0
            for _, pl in ipairs(Players:GetPlayers()) do
                if pl ~= LP then espFor(pl) end
            end
        end
    end

    if S.alarmOn then
        alarmAcc = alarmAcc + dt
        if alarmAcc >= 0.5 then alarmAcc = 0; alarmTick() end
    end
end

conn(function() return RunService.Heartbeat:Connect(function(dt)
    safe("loop", mainStep, dt)
end) end)

conn(function() return RunService.Stepped:Connect(function()
    if (S.noclip or S.fly) and not vehicle then
        local c = LP.Character
        if c then
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = false end
            end
        end
    end
    safe("antiCollide", antiCollide)
end) end)

---------------------------------------------------------------- 27. GİRDİ / KAMERA
local function clickFlingAt(pos2)
    local c = cam()
    if not c then return end
    local ray = c:ViewportPointToRay(pos2.X, pos2.Y)
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    local ex = { GUI }
    if LP.Character then table.insert(ex, LP.Character) end
    rp.FilterDescendantsInstances = ex
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, rp)
    if hit and hit.Instance then
        local mdl = hit.Instance:FindFirstAncestorOfClass("Model")
        if mdl and mdl ~= LP.Character then
            local pl = Players:GetPlayerFromCharacter(mdl)
            local h
            if pl then
                h = { kind = "player", obj = pl }
            elseif mdl:FindFirstChildOfClass("Humanoid") then
                h = { kind = "npc", obj = mdl }
            end
            if h then
                flingTarget = h
                notify("Click Fling: " .. handleName(h), "ok")
                startFling(S.clickDur)
            end
        end
    end
end

conn(function() return UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    local k = i.KeyCode
    if k == Enum.KeyCode.W then DIRS.f = true
    elseif k == Enum.KeyCode.S then DIRS.b = true
    elseif k == Enum.KeyCode.A then DIRS.l = true
    elseif k == Enum.KeyCode.D then DIRS.r = true
    elseif k == Enum.KeyCode.Space then DIRS.u = true
    elseif k == Enum.KeyCode.LeftControl then DIRS.d = true
    elseif k == Enum.KeyCode.Escape then
        if SHELL and SHELL.MAIN.Visible then SHELL.toggleMenu() end
    end
    if S.clickFling then
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            local m = UIS:GetMouseLocation()
            safe("clickFling", clickFlingAt, m)
        elseif i.UserInputType == Enum.UserInputType.Touch then
            safe("clickFling", clickFlingAt, Vector2.new(i.Position.X, i.Position.Y))
        end
    end
end) end)

conn(function() return UIS.InputEnded:Connect(function(i)
    local k = i.KeyCode
    if k == Enum.KeyCode.W then DIRS.f = false
    elseif k == Enum.KeyCode.S then DIRS.b = false
    elseif k == Enum.KeyCode.A then DIRS.l = false
    elseif k == Enum.KeyCode.D then DIRS.r = false
    elseif k == Enum.KeyCode.Space then DIRS.u = false
    elseif k == Enum.KeyCode.LeftControl then DIRS.d = false
    end
end) end)

conn(function() return workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(applyFov) end)
conn(function() return UIS:GetPropertyChangedSignal("KeyboardEnabled"):Connect(function()
    refreshEnv(); applyScale()
end) end)
conn(function() return LP.CharacterAdded:Connect(onCharacter) end)
conn(function() return Players.PlayerRemoving:Connect(espClean) end)
conn(function() return game:GetService("GuiService").MenuOpened:Connect(function() table.clear(DIRS) end) end)

conn(function() return RunService.RenderStepped:Connect(function()
    local c = cam()
    if c then
        local want = S.infZoom and 25 or S.fov
        if c.FieldOfView ~= want then c.FieldOfView = want end
    end
end) end)

---------------------------------------------------------------- 28. BAŞLATMA
defaultBinds()
refreshEnv()
applyTheme(S.theme)
safe("npcScan0", refreshNpcList)

local uiOk, uiErr = pcall(buildUI)
if not uiOk then
    GUI_OK = false
    logErr("buildUI", uiErr)
end

local joystickOk, joystickErr = pcall(buildJoystick)
if not joystickOk then logErr("joystick", joystickErr) end

local xh = Instance.new("Frame", GUI)
xh.Name = "Crosshair"
xh.Size = UDim2.fromOffset(6, 6)
xh.Position = UDim2.new(0.5, -3, 0.5, -3)
xh.BackgroundColor3 = Color3.new(1, 1, 1)
xh.BorderSizePixel = 0
xh.Visible = false
xh.ZIndex = 600
Instance.new("UICorner", xh).CornerRadius = UDim.new(1, 0)
crosshair = xh

STATE_WATCHERS.crosshair = refreshCrosshair
STATE_WATCHERS.uiTransp = function(v)
    if SHELL and SHELL.MAIN then SHELL.MAIN.BackgroundTransparency = v end
end
STATE_WATCHERS.theme = applyTheme
for _, k in ipairs({ "menuW", "menuH", "uiScale", "corner", "btnH", "fontSize", "pad", "scroll" }) do
    STATE_WATCHERS[k] = applyScale
end
STATE_WATCHERS.devMode = function(v)
    local b = TAB_BTN.Dev
    if b then b.Visible = v and true or false end
    if not v and SHELL and SHELL.getCur and SHELL.getCur() == "Dev" then SHELL.openPage("Ayarlar") end
end
STATE_WATCHERS.miniMenu = function(v)
    if not SHELL or not UI.main then return end
    if v then
        if UI.tabs then UI.tabs.Visible = false end
        if UI.content then
            UI.content.Position = UDim2.new(0, 6, 0, 50)
            UI.content.Size = UDim2.new(1, -12, 1, -60)
        end
        UI.main.Size = UDim2.fromOffset(S.menuW, 230)
        SHELL.openPage("Ana")
    else
        if UI.tabs then UI.tabs.Visible = true end
        if UI.content and UI.contentPos then
            UI.content.Position = UI.contentPos
            UI.content.Size = UI.contentSize
        end
        UI.main.Size = UDim2.fromOffset(S.menuW, S.menuH)
    end
end
STATE_WATCHERS.fov = applyFov
STATE_WATCHERS.infZoom = applyFov
STATE_WATCHERS.fullbright = applyFullbright
STATE_WATCHERS.espHl = function() if S.esp then applyEsp(false) end end
STATE_WATCHERS.espTag = STATE_WATCHERS.espHl
STATE_WATCHERS.espDist = STATE_WATCHERS.espHl
local function antiWatch() antiRestore(); lastSafe = nil end
STATE_WATCHERS.antiFling = antiWatch
STATE_WATCHERS.antiLift = antiWatch
STATE_WATCHERS.antiVeh = antiWatch
STATE_WATCHERS.loopFling = function(v)
    if v then
        if not alive() then
            notify("Karakter hazır değil", "warn"); S.loopFling = false return
        end
        if S.flingMode == "vehicle" and not vehicle then
            notify("Fling: araç gerekli", "warn"); S.loopFling = false return
        end
        if S.flingReturn and not flingHome then saveHome(S.flingMode) end
        saveVel()
        if not flingTarget and not S.multiFling then flingTarget = nearestTarget(400) end
        notify("Loop Fling açık -> " .. handleName(flingTarget), "ok")
    else
        stopFling()
        notify("Loop Fling kapalı", "info")
    end
end

KB_HANDLERS.fly = function() setFeature("fly", not FEATURES.fly.isRunning) end
KB_HANDLERS.noclip = function() setFeature("noclip", not FEATURES.noclip.isRunning) end
KB_HANDLERS.spin = function() setFeature("spin", not FEATURES.spin.isRunning) end
KB_HANDLERS.fling = function() startFling() end
KB_HANDLERS.emergency = emergency
KB_HANDLERS.target = pickTarget
KB_HANDLERS.route = function()
    if routeJob then abortRoute("manuel") else startRoute(false) end
end

STATE_WATCHERS.perfMode = function(v)
    notify(v and "Performans modu: efektler azaltıldı" or "Performans modu kapalı", "info")
end
STATE_WATCHERS.soundOn = function(v)
    if not v and alarmSound then alarmSound:Stop() end
end

---------------------------------------------------------------- 29. TEMİZLİK
_G.RIPX_CLEANUP = function()
    pcall(emergency)
    pcall(disconnectAll)
    pcall(applyEsp, false)
    pcall(applyFullbright, false)
    pcall(antiRestore)
    pcall(function()
        if afkConn then afkConn:Disconnect(); afkConn = nil end
    end)
    pcall(function()
        for _, c in ipairs(vehWatchers) do c:Disconnect() end
        table.clear(vehWatchers)
    end)
    pcall(function()
        if alarmSound then alarmSound:Destroy() end
    end)
    pcall(function()
        if GUI then GUI:Destroy() end
    end)
    _G.RIPX_CLEANUP = nil
end

---------------------------------------------------------------- 30. AÇILIŞ
if not GUI_OK then
    notify("Arayüz kurulamadı, Sistem > Hata Raporu'na bak", "err")
else
    task.defer(function()
        safe("loadConfig", loadConfig)
        safe("images", loadAllImages)
        if SHELL and SHELL.refreshTab then pcall(SHELL.refreshTab) end
        notify("RIP X " .. VERSION .. " hazır — X butonuna dokun", "ok")
    end)
end

-- Karakter zaten yüklüyse araç durumunu baştan tara
safe("initialDetect", detectVehicle)
