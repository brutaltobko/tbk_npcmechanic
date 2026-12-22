local ESX
local sessions, lastUse = {}, {}

CreateThread(function()
    if GetResourceState('es_extended') == 'missing' then return end
    while GetResourceState('es_extended') ~= 'started' do Wait(500) end
    ESX = exports.es_extended:getSharedObject()
end)

local function plateOf(veh)
    return (GetVehicleNumberPlateText(veh) or ''):match('^%s*(.-)%s*$')
end

local function shopPos(i)
    local c = Config.Shops[i].coords
    return vec3(c.x, c.y, c.z)
end

local function near(src, i, range)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    return #(GetEntityCoords(ped) - shopPos(i)) <= range
end

local function getVehicle(netId, i)
    if type(netId) ~= 'number' then return end
    local veh = NetworkGetEntityFromNetworkId(netId)
    if not veh or veh == 0 or not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 then return end
    if #(GetEntityCoords(veh) - shopPos(i)) > Config.VehicleRadius + 3.0 then return end
    return veh
end

local function clamp(v)
    return math.max(0.0, math.min(1000.0, v + 0.0))
end

local function getPrice(service, engine, body, dirt, deformed)
    local needed, wear
    local id = service.id

    if id == 'engine' then
        needed, wear = engine < 999.0, (1000.0 - engine) / 1000.0
    elseif id == 'body' then
        needed, wear = body < 999.0 or deformed, (1000.0 - body) / 1000.0
    elseif id == 'wash' then
        needed, wear = dirt > 1.0, 1.0
    else
        needed = engine < 999.0 or body < 999.0 or deformed
        wear = (2000.0 - engine - body) / 2000.0
    end

    local price = service.price
    if service.scale then price = math.max(service.min or 0, price * wear) end
    return needed, math.floor(price / 10 + 0.5) * 10
end

local function mechanicsOnline()
    if not ESX then return 0 end
    local count = 0
    for _, xPlayer in pairs(ESX.GetExtendedPlayers()) do
        local job = xPlayer.getJob and xPlayer.getJob() or xPlayer.job
        if job and Config.MechanicJobs[job.name] then count = count + 1 end
    end
    return count
end

local function getMoney(src)
    if not ESX then
        return exports.ox_inventory:GetItemCount(src, Config.MoneyItem) or 0, 0
    end
    local xPlayer = ESX.GetPlayerFromId(src)
    if not xPlayer then return 0, 0 end
    local bank = xPlayer.getAccount('bank')
    return xPlayer.getMoney() or 0, bank and bank.money or 0
end

local function canPay(src, amount)
    local cash, bank = getMoney(src)
    if Config.Payment ~= 'bank' and cash >= amount then return true end
    return Config.Payment ~= 'cash' and ESX ~= nil and bank >= amount
end

local function pay(src, amount)
    local cash, bank = getMoney(src)

    if Config.Payment ~= 'bank' and cash >= amount then
        if ESX then
            ESX.GetPlayerFromId(src).removeMoney(amount, 'Mechanic')
        elseif not exports.ox_inventory:RemoveItem(src, Config.MoneyItem, amount) then
            return
        end
        return 'cash'
    end

    if Config.Payment ~= 'cash' and ESX and bank >= amount then
        ESX.GetPlayerFromId(src).removeAccountMoney('bank', amount, 'Mechanic')
        return 'bank'
    end
end

local function paySociety(amount)
    local soc = Config.Society
    if not soc.enabled or GetResourceState('esx_addonaccount') ~= 'started' then return end
    local cut = math.floor(amount * soc.share)
    if cut <= 0 then return end
    TriggerEvent('esx_addonaccount:getSharedAccount', soc.account, function(acc)
        if acc then acc.addMoney(cut) end
    end)
end

local function log(src, s, method)
    local hook = SvConfig and SvConfig.Webhook
    if not hook or hook == '' then return end

    local name = GetPlayerName(src) or '?'
    local char = name
    local xPlayer = ESX and ESX.GetPlayerFromId(src)
    if xPlayer then char = xPlayer.getName() end

    local fields = {
        { name = 'Player', value = ('%s (%s)'):format(name, src), inline = true },
        { name = 'Character', value = char, inline = true },
        { name = 'Workshop', value = Config.Shops[s.shop].label, inline = true },
        { name = 'Service', value = s.service.id, inline = true },
        { name = 'Price', value = ('$%s (%s)'):format(Money(s.price), method), inline = true },
        { name = 'Plate', value = s.plate ~= '' and s.plate or '-', inline = true },
        { name = 'License', value = GetPlayerIdentifierByType(src, 'license') or '-' }
    }

    local discord = GetPlayerIdentifierByType(src, 'discord')
    if discord then
        fields[#fields + 1] = { name = 'Discord', value = '<@' .. discord:gsub('discord:', '') .. '>' }
    end

    PerformHttpRequest(hook, function() end, 'POST', json.encode({
        username = 'tbk_mechanic',
        embeds = {{ title = 'Vehicle repaired', color = 0x8C2A45, fields = fields, timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ') }}
    }), { ['Content-Type'] = 'application/json' })
end

local function check(src, i)
    if type(i) ~= 'number' or not Config.Shops[i] then return 'failed' end
    if not near(src, i, Config.TargetDistance + 4.0) then return 'too_far' end
    if sessions[src] then return 'busy' end

    local last = lastUse[src]
    if last and os.time() - last < Config.Cooldown then
        return 'cooldown', Config.Cooldown - (os.time() - last)
    end

    if Config.MaxMechanicsOnline > 0 and mechanicsOnline() >= Config.MaxMechanicsOnline then
        return 'mechanics_online'
    end
end

lib.callback.register('tbk_mechanic:quote', function(src, i, netId, deformed)
    local err, arg = check(src, i)
    if err then return { error = err, arg = arg } end

    local veh = getVehicle(netId, i)
    if not veh then return { error = 'no_vehicle' } end

    local engine, body = clamp(GetVehicleEngineHealth(veh)), clamp(GetVehicleBodyHealth(veh))
    local dirt = GetVehicleDirtLevel(veh) + 0.0
    local list = {}

    for _, service in ipairs(Config.Services) do
        local needed, price = getPrice(service, engine, body, dirt, deformed == true)
        list[#list + 1] = { id = service.id, needed = needed, price = price }
    end

    return { plate = plateOf(veh), engine = math.floor(engine / 10), body = math.floor(body / 10), services = list }
end)

lib.callback.register('tbk_mechanic:begin', function(src, i, netId, id, deformed)
    local err, arg = check(src, i)
    if err then return { error = err, arg = arg } end

    local service = Config.ServiceById[id]
    if not service then return { error = 'failed' } end

    local veh = getVehicle(netId, i)
    if not veh then return { error = 'no_vehicle' } end

    for _, s in pairs(sessions) do
        if s.netId == netId then return { error = 'busy' } end
    end

    local engine, body = clamp(GetVehicleEngineHealth(veh)), clamp(GetVehicleBodyHealth(veh))
    local needed, price = getPrice(service, engine, body, GetVehicleDirtLevel(veh) + 0.0, deformed == true)

    if not needed then return { error = 'nothing' } end
    if not canPay(src, price) then return { error = 'no_money', arg = Money(price) } end

    sessions[src] = { shop = i, netId = netId, service = service, price = price, plate = plateOf(veh), started = os.time() }
    return { time = service.time }
end)

lib.callback.register('tbk_mechanic:finish', function(src)
    local s = sessions[src]
    if not s then return { error = 'failed' } end
    sessions[src] = nil

    if os.time() - s.started < s.service.time - 2 then return { error = 'failed' } end
    if not near(src, s.shop, Config.StayDistance + 3.0) or not getVehicle(s.netId, s.shop) then
        return { error = 'too_far' }
    end

    local method = pay(src, s.price)
    if not method then return { error = 'no_money', arg = Money(s.price) } end

    lastUse[src] = os.time()
    paySociety(s.price)
    log(src, s, method)

    return { success = true, price = Money(s.price) }
end)

lib.callback.register('tbk_mechanic:cancel', function(src)
    sessions[src] = nil
    return true
end)

AddEventHandler('playerDropped', function()
    sessions[source] = nil
    lastUse[source] = nil
end)
