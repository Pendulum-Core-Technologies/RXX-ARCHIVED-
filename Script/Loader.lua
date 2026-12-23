local httpsv = game:GetService("HttpService")
local storage = game:GetService("ReplicatedStorage")
local rs = storage:WaitForChild("_RetroStudio")
local remotes = rs.Remotes
local hash = require(rs.HashLib)

-- this loader is forked off of another script called RwtroShey, so you may see similar functions!!!
local blacklistedclasses = {
    ["TouchTransmitter"] = true,
    ["WeldConstraint"] = true,
    ["RotateP"] = true,
    ["Snap"] = true,
    ["UICorner"] = true -- idk if i spelled this right
}

local maxworkers = 200
local limit = 64

local createremote = remotes.CreateObject
local propremote = remotes.ChangeObjectPropertyAndReturn
local attrremote = remotes:FindFirstChild("ChangeObjectAttribute") or remotes:FindFirstChild("SetAttribute") or remotes:FindFirstChild("ChangeAttribute")

local hint = Instance.new("Hint")
hint.Parent = workspace
hint.Text = "© Pendulum Core 2026" -- funny copyright icon,,,,,

local raw = readfile("game.raw")
local data = httpsv:JSONDecode(raw)

-- functions wow
local function hashgod999()
    local clk = os.clock()
    return hash.md5(("\224\182\158%*\224\182\158"):format(clk)), clk
end

local function sanitize(str)
    if type(str) ~= "string" then return str end
    str = string.gsub(str, "\r\n", "\n")
    str = string.gsub(str, "\r", "\n")
    str = string.gsub(str, "[\0-\8\11\12\14-\31]", "")
    return str
end

local function encodestr(str)
    local result = {}
    for i = 1, #str do
        local b = string.byte(str, i)
        table.insert(result, string.format("\\u%04x", b))
    end
    return table.concat(result)
end

local function encodetable(val)
    if type(val) == "string" then
        return encodestr(val)
    elseif type(val) == "table" then
        local newtab = {}
        for k, v in pairs(val) do
            local newK = (type(k) == "string") and encodestr(k) or k
            newtab[newK] = encodetable(v)
        end
        return newtab
    else
        return val
    end
end

-- leaving this comment here incase i need to find this
local function encodevs(vs)
    if type(vs) ~= "string" or #vs == 0 then
        return '{"\\u0042\\u006c\\u006f\\u0063\\u006b\\u0073":[]}'
    end
    
    local ok, decoded = pcall(function()
        return httpsv:JSONDecode(vs)
    end)
    
    if not ok or type(decoded) ~= "table" then
        return '{"\\u0042\\u006c\\u006f\\u0063\\u006b\\u0073":[]}'
    end
    
    if not decoded.Blocks then
        decoded.Blocks = {}
    end
    -- vs shit ends here
    
    local escapedTable = encodetable(decoded)
    return httpsv:JSONEncode(escapedTable)
end

local function dcval(val)
    if type(val) == "table" then
        local tag = val[1]
        if tag == "V3" then
            return Vector3.new(val[2], val[3], val[4])
        elseif tag == "C3" then
            return Color3.new(val[2], val[3], val[4])
        elseif tag == "BC" then
            return BrickColor.new(val[2])
        elseif tag == "CF" then
            return CFrame.new(table.unpack(val[2]))
        elseif tag == "Enum" then
            local parts = string.split(val[2], ".")
            if #parts == 3 and Enum[parts[2]] then
                return Enum[parts[2]][parts[3]]
            end
        end
    elseif type(val) == "string" then
        return sanitize(val)
    end
    return val
end

local function call(timeout, tries, remote, ...)
    local args = table.pack(...)
    for attempt = 1, tries do
        local result
        task.spawn(function()
            result = table.pack(pcall(remote.InvokeServer, remote, table.unpack(args, 1, args.n)))
        end)

        local start = os.clock()
        while not result and os.clock() - start < timeout do
            task.wait()
        end

        if result and result[1] then
            limit = math.min(maxworkers, limit + 0.25)
            return true, result[2]
        end

        if not result then
            limit = math.max(8, limit / 2)
        end

        if attempt < tries then
            task.wait(0.25 * attempt)
        end
    end
    return false
end

local queue = {}
local pending = 0
local total = 0
local count = 0
local failed = 0

local function push(job)
    pending += 1
    table.insert(queue, job)
end

local function setproperty(inst, name, val)
    if not call(8, 4, propremote, { inst }, name, val) then
        failed += 1
    end
end

local function setattribute(inst, name, val)
    local decoded = dcval(val)
    if name == "VisualSource" then
        decoded = encodevs(decoded)
    end

    pcall(function()
        inst:SetAttribute(name, decoded)
    end)

    if attrremote then
        if attrremote:IsA("RemoteFunction") then
            call(8, 4, attrremote, inst, name, decoded)
        else
            pcall(attrremote.FireServer, attrremote, inst, name, decoded)
        end
    end

    setproperty(inst, name, decoded)
end

local function countnode(nodes)
    for _, node in ipairs(nodes) do
        if not blacklistedclasses[node.Class] then
            -- epic error below (its probably there because the file is .lua and my editor thinks its an error lol)
            total += 1
        end
        if node.Children then
            countnode(node.Children)
        end
    end
end

countnode(data)

local function bnode(node, parentInst)
    if blacklistedclasses[node.Class] then
        for _, childNode in ipairs(node.Children or {}) do
            push(function()
                bnode(childNode, parentInst)
            end)
        end
        return
    end

    local id, clk = hashgod999()
    local ok, inst = call(60, 1, createremote, node.Class, parentInst, id, clk)

    count += 1

    if not ok or not inst then
        failed += 1
        return
    end

    for _, childNode in ipairs(node.Children or {}) do
        push(function()
            bnode(childNode, inst)
        end)
    end

    for attr, val in pairs(node.Attrs or {}) do
        push(function()
            setattribute(inst, attr, val)
        end)
    end

    for prop, val in pairs(node.Props or {}) do
        push(function()
            setproperty(inst, prop, dcval(val))
        end)
    end

    if node.Name then
        push(function()
            setproperty(inst, "Name", node.Name)
        end)
    end
end

for _, itemData in ipairs(data) do
    push(function()
        bnode(itemData, workspace)
    end)
end

for i = 1, maxworkers do
    task.spawn(function()
        while pending > 0 do
            local job = i <= limit and table.remove(queue)
            if job then
                local ok, err = pcall(job)
                if not ok then
                    failed += 1
                    warn(err)
                end
                pending -= 1
            else
                task.wait()
            end
        end
    end)
end
-- the great wall of rxx

while pending > 0 do
    hint.Text = string.format("Creating objects... (%d/%d)", count, total)
    task.wait(0.1)
end

remotes.ChangeHistoryInteractionRequested:FireServer("AddCheckpoint")
hint.Text = failed == 0 and "finished loading?!?!" or string.format("finished loading?!?! (%d failed)", failed)
task.wait(3)
hint:Destroy()
print("i <3 RBXTest")
