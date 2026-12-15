-- 最小 JSON 编解码（cjson 替身，测试用）
local M = {}

local function isArray(t)
    local n = 0
    for k in pairs(t) do
        if type(k) ~= "number" or k < 1 or k % 1 ~= 0 then return false end
        n = n + 1
    end
    for i = 1, n do if t[i] == nil then return false end end
    return n > 0
end

local function esc(s)
    return (s:gsub('[%c"\\]', function(c)
        if c == '"' then return '\\"' elseif c == "\\" then return "\\\\" elseif c == "\n" then return "\\n" end
        return string.format("\\u%04x", c:byte())
    end))
end

local function enc(v, out, seen)
    local t = type(v)
    if t == "nil" then out[#out + 1] = "null"
    elseif t == "boolean" then out[#out + 1] = tostring(v)
    elseif t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then error("json: cannot encode " .. tostring(v)) end
        if math.type(v) == "integer" then out[#out + 1] = tostring(v) else out[#out + 1] = string.format("%.14g", v) end
    elseif t == "string" then out[#out + 1] = '"' .. esc(v) .. '"'
    elseif t == "table" then
        if seen[v] then error("json: cycle") end
        seen[v] = true
        if isArray(v) then
            out[#out + 1] = "["
            for i = 1, #v do if i > 1 then out[#out + 1] = "," end enc(v[i], out, seen) end
            out[#out + 1] = "]"
        else
            out[#out + 1] = "{"
            local first = true
            for k, x in pairs(v) do
                if type(k) ~= "string" and type(k) ~= "number" then error("json: bad key type " .. type(k)) end
                if type(k) == "number" then error("json: sparse/mixed array key " .. tostring(k) .. " (cjson would reject or mangle)") end
                if not first then out[#out + 1] = "," end
                first = false
                out[#out + 1] = '"' .. esc(k) .. '":'
                enc(x, out, seen)
            end
            out[#out + 1] = "}"
        end
        seen[v] = nil
    else error("json: cannot encode " .. t) end
end

function M.encode(v) local out = {}; enc(v, out, {}); return table.concat(out) end

function M.decode(s)
    local i = 1
    local function ws() i = s:find("[^ \t\r\n]", i) or (#s + 1) end
    local val
    local function str()
        local out = {}
        i = i + 1
        while true do
            local c = s:sub(i, i)
            if c == "" then error("json: unterminated string") end
            if c == '"' then i = i + 1; break end
            if c == "\\" then
                local n = s:sub(i + 1, i + 1)
                if n == "u" then out[#out + 1] = utf8.char(tonumber(s:sub(i + 2, i + 5), 16)); i = i + 6
                else out[#out + 1] = ({ n = "\n", t = "\t", r = "\r", b = "\b", f = "\f" })[n] or n; i = i + 2 end
            else out[#out + 1] = c; i = i + 1 end
        end
        return table.concat(out)
    end
    function val()
        ws()
        local c = s:sub(i, i)
        if c == "{" then
            local t = {}
            i = i + 1; ws()
            if s:sub(i, i) == "}" then i = i + 1; return t end
            while true do
                ws(); local k = str(); ws()
                if s:sub(i, i) ~= ":" then error("json: ':' expected at " .. i) end
                i = i + 1
                t[k] = val(); ws()
                local d = s:sub(i, i); i = i + 1
                if d == "}" then return t end
                if d ~= "," then error("json: ',' expected at " .. i) end
            end
        elseif c == "[" then
            local t = {}
            i = i + 1; ws()
            if s:sub(i, i) == "]" then i = i + 1; return t end
            while true do
                t[#t + 1] = val(); ws()
                local d = s:sub(i, i); i = i + 1
                if d == "]" then return t end
                if d ~= "," then error("json: ',' expected") end
            end
        elseif c == '"' then return str()
        elseif s:sub(i, i + 3) == "true" then i = i + 4; return true
        elseif s:sub(i, i + 4) == "false" then i = i + 5; return false
        elseif s:sub(i, i + 3) == "null" then i = i + 4; return nil
        else
            local n = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", i)
            if not n or n == "" then error("json: unexpected '" .. c .. "' at " .. i) end
            i = i + #n
            return tonumber(n)
        end
    end
    local v = val()
    return v
end

return M
