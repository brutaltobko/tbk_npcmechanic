local shops = Config.Shops
local peds, props, blips = {}, {}, {}
local busy, job = false, 0
local openMenu

local acts = {
    fix = { dict = 'mini@repair', clip = 'fixing_a_player', hood = true },
    kneel = { dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@', clip = 'machinic_loop_mechandplayer' },
    weld = { scenario = 'WORLD_HUMAN_WELDING' },
    clean = { scenario = 'WORLD_HUMAN_MAID_CLEAN' }
}

local sides = {
    hood = { 'hood', 'left', 'right' },
    rear = { 'rear', 'right', 'left' },
    left = { 'left', 'right', 'hood', 'rear' },
    right = { 'right', 'left', 'hood', 'rear' },
    wheel_l = { 'wheel_l', 'wheel_r', 'left', 'right' },
    wheel_r = { 'wheel_r', 'wheel_l', 'right', 'left' }
}

local function notify(text, kind)
    lib.notify({ id = 'tbk_mechanic', title = Txt('title'), description = text, type = kind or 'inform' })
end

local function shopPos(i)
    local c = shops[i].coords
    return vec3(c.x, c.y, c.z)
end

local function speak(ped, line)
    if ped and DoesEntityExist(ped) then
        PlayPedAmbientSpeechNative(ped, line, 'SPEECH_PARAMS_FORCE_NORMAL')
    end
end

local function dropProp(ped)
    local obj = props[ped]
    props[ped] = nil
    if obj and DoesEntityExist(obj) then DeleteEntity(obj) end
end

local function idle(ped)
    local hold = Config.Hold
    if not hold or not IsModelInCdimage(hold.prop) then
        return TaskStartScenarioInPlace(ped, 'WORLD_HUMAN_CLIPBOARD', 0, true)
    end

    dropProp(ped)

    local model = lib.requestModel(hold.prop)
    local obj = CreateObject(model, GetEntityCoords(ped), false, false, false)
    SetModelAsNoLongerNeeded(model)
    SetEntityCollision(obj, false, false)
    AttachEntityToEntity(obj, ped, GetPedBoneIndex(ped, hold.bone), hold.pos.x, hold.pos.y, hold.pos.z, hold.rot.x, hold.rot.y, hold.rot.z, true, true, false, true, 1, true)
    props[ped] = obj

    lib.requestAnimDict(hold.dict)
    TaskPlayAnim(ped, hold.dict, hold.clip, 2.0, 2.0, -1, 49, 0.0, false, false, false)
    RemoveAnimDict(hold.dict)
end

local function spawnPed(i)
    if peds[i] then return end

    local shop = shops[i]
    local c = shop.coords
    local model = shop.ped or Config.Ped
    if not IsModelInCdimage(model) then model = Config.Ped end
    model = lib.requestModel(model)

    local ped = CreatePed(4, model, c.x, c.y, c.z - 1.0, c.w, false, true)
    SetModelAsNoLongerNeeded(model)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedFleeAttributes(ped, 0, false)
    SetPedCanRagdoll(ped, false)
    SetPedCanPlayAmbientAnims(ped, true)
    idle(ped)

    exports.ox_target:addLocalEntity(ped, {{
        name = 'tbk_mechanic',
        label = Txt('target'),
        icon = 'fa-solid fa-wrench',
        distance = Config.TargetDistance,
        canInteract = function() return not busy end,
        onSelect = function() openMenu(i) end
    }})

    peds[i] = ped
end

local function removePed(i)
    local ped = peds[i]
    if not ped then return end
    exports.ox_target:removeLocalEntity(ped, 'tbk_mechanic')
    dropProp(ped)
    if DoesEntityExist(ped) then DeleteEntity(ped) end
    peds[i] = nil
end

local function isDamaged(veh)
    if IsVehicleDamaged(veh) or not AreAllVehicleWindowsIntact(veh) then return true end
    for i = 0, 7 do
        if IsVehicleTyreBurst(veh, i, false) then return true end
    end
    return false
end

local function takeControl(veh)
    local timeout = GetGameTimer() + 1500
    while not NetworkHasControlOfEntity(veh) and GetGameTimer() < timeout do
        NetworkRequestControlOfEntity(veh)
        Wait(50)
    end
    return NetworkHasControlOfEntity(veh)
end

local function repair(veh, kind)
    if kind == 'wash' then
        SetVehicleDirtLevel(veh, 0.0)
        WashDecalsFromVehicle(veh, 1.0)
        return
    end

    if kind == 'engine' then
        SetVehicleEngineHealth(veh, 1000.0)
        SetVehiclePetrolTankHealth(veh, 1000.0)
        SetVehicleUndriveable(veh, false)
        return
    end

    local engine, tank, dirt = GetVehicleEngineHealth(veh), GetVehiclePetrolTankHealth(veh), GetVehicleDirtLevel(veh)

    SetVehicleFixed(veh)
    SetVehicleDeformationFixed(veh)
    for i = 0, 7 do SetVehicleTyreFixed(veh, i) end
    SetVehicleBodyHealth(veh, 1000.0)
    SetVehicleDirtLevel(veh, dirt)

    if kind == 'body' then
        SetVehicleEngineHealth(veh, engine)
        SetVehiclePetrolTankHealth(veh, tank)
    else
        SetVehicleEngineHealth(veh, 1000.0)
        SetVehiclePetrolTankHealth(veh, 1000.0)
    end
end

local function ground(pos)
    local found, z = GetGroundZFor_3dCoord(pos.x, pos.y, pos.z + 1.0, false)
    return vec3(pos.x, pos.y, found and z or pos.z)
end

local function getSpot(veh, at)
    local min, max = GetModelDimensions(GetEntityModel(veh))
    local stand, look

    if at == 'wheel_l' or at == 'wheel_r' then
        local bone = GetEntityBoneIndexByName(veh, at == 'wheel_l' and 'wheel_lf' or 'wheel_rf')
        if bone ~= -1 then
            local w = GetOffsetFromEntityGivenWorldCoords(veh, GetWorldPositionOfEntityBone(veh, bone))
            stand = vec2(w.x + (w.x < 0 and -0.8 or 0.8), w.y)
            look = vec2(w.x, w.y)
        else
            at = at == 'wheel_l' and 'left' or 'right'
        end
    end

    if not stand then
        if at == 'hood' then
            stand, look = vec2(0.0, max.y + 0.55), vec2(0.0, max.y - 0.6)
        elseif at == 'rear' then
            stand, look = vec2(0.0, min.y - 0.55), vec2(0.0, min.y + 0.6)
        elseif at == 'right' then
            stand, look = vec2(max.x + 0.6, 0.0), vec2(0.0, 0.0)
        else
            stand, look = vec2(min.x - 0.6, 0.0), vec2(0.0, 0.0)
        end
    end

    local pos = ground(GetOffsetFromEntityInWorldCoords(veh, stand.x, stand.y, 0.0))
    local target = GetOffsetFromEntityInWorldCoords(veh, look.x, look.y, 0.0)
    return pos, GetHeadingFromVector_2d(target.x - pos.x, target.y - pos.y)
end

local function canStand(veh, pos)
    local c = GetEntityCoords(veh)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(c.x, c.y, c.z + 0.2, pos.x, pos.y, pos.z + 0.7, 17, veh, 4)
    local _, hit = GetShapeTestResult(ray)
    if hit and hit ~= 0 then return false end

    local found, z = GetGroundZFor_3dCoord(pos.x, pos.y, pos.z + 1.0, false)
    return found and math.abs(z - pos.z) < 0.8
end

local function walkTo(ped, pos, heading, token, limit)
    if not DoesEntityExist(ped) then return end

    FreezeEntityPosition(ped, false)
    TaskFollowNavMeshToCoord(ped, pos.x, pos.y, pos.z, 1.0, -1, 0.25, 0, heading)

    local start = GetGameTimer()
    local best, lastMove = math.huge, start

    while true do
        Wait(150)
        if job ~= token or not DoesEntityExist(ped) then return end

        local now = GetGameTimer()
        local dist = #(GetEntityCoords(ped).xy - pos.xy)
        if dist <= 0.5 then break end

        if dist < best - 0.2 then best, lastMove = dist, now end

        if now - lastMove > 2500 or now - start > (limit or 15000) then
            ClearPedTasks(ped)
            return false
        end
    end

    TaskAchieveHeading(ped, heading, 700)
    Wait(700)
    if job ~= token then return end
    return true
end

local function faceVehicle(ped, veh)
    local a, b = GetEntityCoords(ped), GetEntityCoords(veh)
    TaskAchieveHeading(ped, GetHeadingFromVector_2d(b.x - a.x, b.y - a.y), 700)
    Wait(700)
end

local function goTo(ped, veh, at, token)
    for _, side in ipairs(sides[at] or { at }) do
        local pos, heading = getSpot(veh, side)
        if canStand(veh, pos) then
            local ok = walkTo(ped, pos, heading, token)
            if ok == nil then return end
            if ok then return side end
        end
    end

    if job ~= token or not DoesEntityExist(ped) then return end

    if #(GetEntityCoords(ped) - GetEntityCoords(veh)) < 4.0 then
        faceVehicle(ped, veh)
        return job == token and 'here' or nil
    end

    return false
end

local function startAct(ped, veh, name, side)
    local act = acts[name]
    if not act then return end

    if act.hood and side == 'hood' then
        SetVehicleDoorOpen(veh, 4, false, false)
        Wait(400)
    end

    if act.scenario then
        return TaskStartScenarioInPlace(ped, act.scenario, 0, true)
    end

    lib.requestAnimDict(act.dict)
    TaskPlayAnim(ped, act.dict, act.clip, 2.0, 2.0, -1, 1, 0.0, false, false, false)
end

local function stopAct(ped, veh, name)
    local act = acts[name]
    if not act or not DoesEntityExist(ped) then return end

    ClearPedTasks(ped)
    if act.dict then RemoveAnimDict(act.dict) end
    if act.hood and DoesEntityExist(veh) then SetVehicleDoorShut(veh, 4, false) end
    Wait(act.scenario and 1500 or 600)
end

local function work(ped, veh, steps, duration, token, side)
    CreateThread(function()
        local slice = duration / #steps

        for n, step in ipairs(steps) do
            if job ~= token then return end
            local start = GetGameTimer()

            if n > 1 then
                local reached = goTo(ped, veh, step[1], token)
                if reached == nil then return end
                side = reached or 'here'
                if not reached then faceVehicle(ped, veh) end
            end

            startAct(ped, veh, step[2], side)

            while job == token and GetGameTimer() - start < slice do Wait(100) end

            if n < #steps or job ~= token then stopAct(ped, veh, step[2]) end
        end
    end)
end

local function goHome(i, veh, token)
    local ped = peds[i]
    if veh and DoesEntityExist(veh) then SetVehicleDoorShut(veh, 4, false) end
    if not ped or not DoesEntityExist(ped) then return end

    CreateThread(function()
        local c = shops[i].coords
        local home = ground(vec3(c.x, c.y, c.z))

        ClearPedTasks(ped)
        Wait(1200)
        if job ~= token then return end

        local ok = walkTo(ped, home, c.w, token, 20000)

        while ok == false do
            if job ~= token or not DoesEntityExist(ped) then return end

            if not IsEntityOnScreen(ped) then
                ClearPedTasksImmediately(ped)
                SetEntityCoords(ped, c.x, c.y, c.z - 1.0, false, false, false, false)
                SetEntityHeading(ped, c.w)
                ok = true
                break
            end

            TaskStandStill(ped, 2500)
            Wait(2500)
            if job ~= token then return end
            ok = walkTo(ped, home, c.w, token, 8000)
        end

        if not ok or job ~= token or not DoesEntityExist(ped) then return end

        FreezeEntityPosition(ped, true)
        idle(ped)
    end)
end

local function stillHere(veh, origin, shop)
    if not DoesEntityExist(veh) or #(GetEntityCoords(veh) - origin) > 2.5 then return false end
    return #(GetEntityCoords(cache.ped) - shop) <= Config.StayDistance
end

local function finish(i, veh, service, success)
    job = job + 1
    local ped = peds[i]

    if success then
        local res = lib.callback.await('tbk_mechanic:finish', false)
        if res and res.success and DoesEntityExist(veh) and takeControl(veh) then
            repair(veh, service.id)
            speak(ped, 'GENERIC_THANKS')
            notify(Txt('done_' .. service.id, res.price), 'success')
        else
            notify(Txt(res and res.error or 'failed', res and res.arg), 'error')
        end
    else
        lib.callback.await('tbk_mechanic:cancel', false)
        notify(Txt('cancelled'), 'error')
    end

    busy = false
    goHome(i, veh, job)
end

local function startService(i, veh, netId, service)
    if busy then return end
    if not takeControl(veh) then return notify(Txt('no_control'), 'error') end

    local res = lib.callback.await('tbk_mechanic:begin', false, i, netId, service.id, isDamaged(veh))
    if not res or res.error then
        return notify(Txt(res and res.error or 'failed', res and res.arg), 'error')
    end

    busy = true
    job = job + 1

    local token = job
    local ped = peds[i]
    local origin = GetEntityCoords(veh)
    local shop = shopPos(i)
    local steps = service.steps or { { 'hood', 'fix' } }

    if ped and DoesEntityExist(ped) then
        notify(Txt('on_the_way'))
        dropProp(ped)
        ClearPedTasks(ped)
        Wait(1200)

        local side = goTo(ped, veh, steps[1][1], token)
        if not side then
            if side == false then notify(Txt('blocked'), 'error') end
            return finish(i, veh, service, false)
        end

        if not stillHere(veh, origin, shop) then return finish(i, veh, service, false) end

        work(ped, veh, steps, res.time * 1000, token, side)
    end

    local watching = true

    CreateThread(function()
        while watching do
            Wait(250)
            if not stillHere(veh, origin, shop) and lib.progressActive() then
                lib.cancelProgress()
                break
            end
        end
    end)

    local done = lib.progressBar({
        duration = res.time * 1000,
        label = Txt('progress_' .. service.id),
        canCancel = true,
        disable = { car = true }
    })

    watching = false
    finish(i, veh, service, done)
end

local function vehName(veh)
    local model = GetDisplayNameFromVehicleModel(GetEntityModel(veh))
    local label = GetLabelText(model)
    return label ~= 'NULL' and label or model
end

local function plateOf(veh)
    return (GetVehicleNumberPlateText(veh) or ''):match('^%s*(.-)%s*$')
end

local function hpColor(v)
    if v >= 70 then return 'teal' end
    if v >= 35 then return 'yellow' end
    return 'red'
end

local menu = { vehicles = {}, outlined = {} }

local function outline(list)
    for veh in pairs(menu.outlined) do
        if DoesEntityExist(veh) then SetEntityDrawOutline(veh, false) end
    end

    menu.outlined = {}

    for _, veh in ipairs(list) do
        if DoesEntityExist(veh) then
            SetEntityDrawOutline(veh, true)
            menu.outlined[veh] = true
        end
    end
end

local function drawNumber(veh, n)
    local _, max = GetModelDimensions(GetEntityModel(veh))
    local pos = GetOffsetFromEntityInWorldCoords(veh, 0.0, 0.0, max.z + 0.45)

    SetDrawOrigin(pos.x, pos.y, pos.z, 0)
    SetTextScale(0.0, 0.5)
    SetTextFont(4)
    SetTextCentre(true)
    SetTextColour(255, 255, 255, 240)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(tostring(n))
    EndTextCommandDisplayText(0.0, 0.0)
    ClearDrawOrigin()
end

local function watchMenu()
    if menu.watching then return end
    menu.watching = true

    CreateThread(function()
        SetEntityDrawOutlineColor(200, 90, 118, 255)
        SetEntityDrawOutlineShader(1)

        local mode, closedAt

        while true do
            local open = lib.getOpenContextMenu()
            local loading = menu.state == 'loading'

            if open or loading then
                closedAt = nil
            elseif not closedAt then
                closedAt = GetGameTimer()
            end

            if closedAt and GetGameTimer() - closedAt > 300 then break end

            if open == 'tbk_mechanic_pick' then
                if mode ~= 'pick' then
                    outline(menu.vehicles)
                    mode = 'pick'
                end
                for n, veh in ipairs(menu.vehicles) do
                    if DoesEntityExist(veh) then drawNumber(veh, n) end
                end
            elseif (open == 'tbk_mechanic' or loading) and mode ~= 'one' and menu.selected then
                outline({ menu.selected })
                mode = 'one'
            end

            Wait(0)
        end

        outline({})
        menu.state = nil
        menu.watching = false
    end)
end

local function openServices(i, veh, fromList)
    menu.state = 'loading'
    menu.selected = veh
    watchMenu()

    local netId = VehToNet(veh)
    local quote = lib.callback.await('tbk_mechanic:quote', false, i, netId, isDamaged(veh))

    if not quote or quote.error then
        menu.state = nil
        return notify(Txt(quote and quote.error or 'failed', quote and quote.arg), 'error')
    end

    local worst = math.min(quote.engine, quote.body)
    local name = vehName(veh)
    local options = {{
        title = quote.plate ~= '' and ('%s - %s'):format(name, quote.plate) or name,
        description = Txt('condition', quote.engine, quote.body),
        icon = 'car',
        readOnly = true,
        progress = worst,
        colorScheme = hpColor(worst)
    }}

    for _, entry in ipairs(quote.services) do
        local service = Config.ServiceById[entry.id]
        if service then
            options[#options + 1] = {
                title = Txt('service_' .. entry.id),
                description = entry.needed and Txt('price', Money(entry.price)) or Txt('nothing'),
                icon = service.icon,
                disabled = not entry.needed,
                metadata = { Txt('desc_' .. entry.id), Txt('duration', service.time) },
                onSelect = function()
                    menu.state = nil
                    outline({})
                    startService(i, veh, netId, service)
                end
            }
        end
    end

    lib.registerContext({
        id = 'tbk_mechanic',
        title = ('%s - %s'):format(Txt('title'), shops[i].label),
        menu = fromList and 'tbk_mechanic_pick' or nil,
        options = options
    })

    lib.showContext('tbk_mechanic')
    menu.state = 'services'
end

openMenu = function(i)
    if busy then return end

    local ped = peds[i]
    if ped then
        TaskLookAtEntity(ped, cache.ped, 4000, 2048, 3)
        speak(ped, 'GENERIC_HI')
    end

    local shop = shopPos(i)
    local list = {}

    for _, v in ipairs(lib.getNearbyVehicles(shop, Config.VehicleRadius, true)) do
        if NetworkGetEntityIsNetworked(v.vehicle) then list[#list + 1] = v.vehicle end
    end

    if #list == 0 then return notify(Txt('no_vehicle'), 'error') end

    table.sort(list, function(a, b)
        return #(GetEntityCoords(a) - shop) < #(GetEntityCoords(b) - shop)
    end)

    if #list == 1 then return openServices(i, list[1], false) end

    local options = {}
    local me = GetEntityCoords(cache.ped)

    for n, veh in ipairs(list) do
        local plate = plateOf(veh)
        options[n] = {
            title = ('[%s]  %s'):format(n, vehName(veh)),
            description = Txt('pick_desc', plate ~= '' and plate or '-', math.floor(#(GetEntityCoords(veh) - me) + 0.5)),
            icon = GetVehicleClass(veh) == 8 and 'motorcycle' or 'car',
            arrow = true,
            onSelect = function() openServices(i, veh, true) end
        }
    end

    menu.vehicles = list
    menu.state = 'pick'

    lib.registerContext({ id = 'tbk_mechanic_pick', title = Txt('pick_title'), options = options })
    lib.showContext('tbk_mechanic_pick')
    watchMenu()
end

for i, shop in ipairs(shops) do
    local c = shop.coords

    lib.zones.sphere({
        coords = vec3(c.x, c.y, c.z),
        radius = Config.SpawnRadius,
        debug = Config.Debug,
        onEnter = function() spawnPed(i) end,
        onExit = function() removePed(i) end
    })

    if Config.Blip.enabled then
        local blip = AddBlipForCoord(c.x, c.y, c.z)
        SetBlipSprite(blip, Config.Blip.sprite)
        SetBlipColour(blip, Config.Blip.colour)
        SetBlipScale(blip, Config.Blip.scale)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(Config.Blip.label)
        EndTextCommandSetBlipName(blip)
        blips[#blips + 1] = blip
    end
end

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for i in pairs(peds) do removePed(i) end
    for _, blip in ipairs(blips) do RemoveBlip(blip) end
end)
