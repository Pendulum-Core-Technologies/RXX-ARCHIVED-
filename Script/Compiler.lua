--[[ hi my name is nexus
i hate big letters so i removed the big S on httpService
also honorable mention i added comments 4 funcs ]] --

local httpservice = game:GetService("HttpService")
local players = game:GetService("Players")

local properties = {
    "Position", "Size", "CFrame", "Color", "Transparency", 
    "Reflectance", "Anchored", "CanCollide", "Material",
    "CastShadow", "MeshId", "TextureID", "Text", "TextColor3",
    "MaxActivationDistance", "HoldDuration", "ActionText", "ObjectText", 
    "Enabled", "VisualSource", "Disabled", "Face", "Texture", "ZIndex", "Color3", 
    "BrickColor", "Neutral", "TeamColor", "FormFactor", 
    "Shape", "BackSurface", "BottomSurface", "FrontSurface", 
    "TopSurface", "LeftSurface", "RightSurface", "Part0", "Part1", 
    "Archivable", "Value", "OffsetStudsU", "OffsetStudsV", 
    "StudsPerTileU", "StudsPerTileV", "MeshType", 
    "Offset", "Scale", "Visible", "TextureId", "VertexColor", 
    "OverlayTextureId", "BodyPart", "BaseTextureId", 
    "AnimationId", "Active", "Adornee", "AlwaysOnTop", 
    "HeadColor", "TorsoColor", "RightLegColor", "RightArmColor", 
    "LeftLegColor", "LeftArmColor", "ConversationDistance", "GoodbyeDialog", 
    "InUse", "InitialPrompt", "Purpose", "Tone", "ResponseDialog", 
    "UserDialog", "Heat", "SecondaryColor", "Font", 
    "PantsTemplate", "ShirtTemplate", "LightEmission", "ZOffset", 
    "Lifetime", "Rate", "RotSpeed", "Rotation", "Orientation", 
    "Speed", "SpreadAngle", "Range", "Brightness", "Shadows", 
    "CartoonFactor", "Target", "TargetOffset", "TargetRadius", 
    "MaxSpeed", "MaxThrust", "ThrustD", "ThrustP", "TurnD", 
    "TurnP", "Opacity", "RiseVelocity", "SoundId", 
    "Playing", "Looped", "Volume", "Pitch", "PlayOnRemove", 
    "Locked", "Fog", "Health", "MaxHealth", 
    "WalkSpeed", "Sit", "PlatformStand", "FallenPartsDestroyHeight", 
    "FogColor", "FogEnd", "FogStart", "Image", "ImageTransparency", 
}
-- huge ass table ^^

local total = #workspace:GetDescendants()
local proc = 0
local yield = os.clock()
local pcount = 0

local names = {}
local plrs = players:GetPlayers()

-- sigma opsec hashing algorithm you cant crack....
for i = 1, #plrs do
    local p = plrs[i]
    local tag = string.sub((string.gsub(httpservice:GenerateGUID(false), "-", "")), 1, 12)
    table.insert(names, {p.Name, tag})
    if p.DisplayName ~= p.Name then
        table.insert(names, {p.DisplayName, tag})
    end
end

table.sort(names, function(a, b)
    return #a[1] > #b[1]
end)

local wordchars = "%w_\128-\255"
local patterns = {}
local tags = {}

for i = 1, #names do
    local safe = string.gsub(names[i][1], "%p", "%%%0")
    patterns[i] = "%f[" .. wordchars .. "]" .. safe .. "%f[^" .. wordchars .. "]"
    tags[i] = names[i][2]
end

local function scrub(str)
    for i = 1, #patterns do
        str = string.gsub(str, patterns[i], tags[i])
    end
    return str
end

-- plr / char check
local function isplr(inst)
    if inst:IsA("Player") then
        return true
    end
    return inst:IsA("Model") and players:GetPlayerFromCharacter(inst) ~= nil
end

-- turn values into stuff json can parse lol
local function parsev(v)
    local t = typeof(v)
    if t == "Vector3" then
        return {"V3", v.X, v.Y, v.Z}
    elseif t == "Color3" then
        return {"C3", v.R, v.G, v.B}
    elseif t == "BrickColor" then
        return {"BC", v.Name}
    elseif t == "CFrame" then
        return {"CF", {v:GetComponents()}}
    elseif t == "EnumItem" then
        return {"Enum", tostring(v)}
    elseif t == "string" then
        return scrub(v)
    elseif t == "boolean" or t == "number" then
        return v
    end
    return nil
end

-- get a property and shove thru pcall
local function read(inst, prop)
    return inst[prop]
end

-- same thing but for attributes^^^
local function readattributes(inst)
    return inst:GetAttributes()
end

-- spooky function that turns evil descendants into a table or something
local function serialize(obj)
    proc = proc + 1

    if proc - pcount >= 5 or proc == total then
        print(proc .. "/" .. total)
        pcount = proc
    end

    if os.clock() - yield > 0.09 then
        task.wait()
        yield = os.clock()
    end

    local data = {
        Class = obj.ClassName,
        Name = scrub(obj.Name),
        Props = {},
        Attrs = {},
        Children = {}
    }

    for i = 1, #properties do
        local prop = properties[i]
        local ok, val = pcall(read, obj, prop)
        if ok and val ~= nil then
            data.Props[prop] = parsev(val)
        end
    end

    local okattrs, attrs = pcall(readattributes, obj)
    if okattrs and attrs then
        for name, val in pairs(attrs) do
            data.Attrs[name] = parsev(val)
        end
    end

    local children = obj:GetChildren()
    for i = 1, #children do
        local child = children[i]
        if not isplr(child) and not child:IsA("Camera") then
            table.insert(data.Children, serialize(child))
        end
    end

    return data
end

local dump = {}
local wc = workspace:GetChildren()

for i = 1, #wc do
    local item = wc[i]
    if not item:IsA("Camera") and not item:IsA("Terrain") and not isplr(item) then
        table.insert(dump, serialize(item))
    end
end

print("encoding")
local raw = httpService:JSONEncode(dump)

if writefile then
    writefile("game.raw", raw)
    print("saved game, check your exploit's Workspace folder")
-- i think it compiles the retrostudio ui too but idgaf
end
