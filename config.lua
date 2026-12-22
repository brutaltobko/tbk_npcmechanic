Config = {}

Config.Locale = 'en'
Config.Debug = false

Config.Ped = `s_m_m_autoshop_01`
Config.Hold = {
    dict = 'move_weapon@jerrycan@generic',
    clip = 'idle',
    prop = `prop_tool_box_04`,
    bone = 28422,
    pos = vec3(0.396, 0.041, -0.003),
    rot = vec3(-90.0, 0.0, 90.0)
}

Config.SpawnRadius = 30.0
Config.TargetDistance = 2.5
Config.VehicleRadius = 8.0
Config.StayDistance = 15.0
Config.Cooldown = 30

Config.Blip = {
    enabled = true,
    sprite = 446,
    colour = 76,
    scale = 0.75,
    label = 'Mechanic'
}

Config.Payment = 'both'
Config.MoneyItem = 'money'

Config.Society = {
    enabled = true,
    account = 'society_mechanic',
    share = 0.5
}

Config.MechanicJobs = { mechanic = true }
Config.MaxMechanicsOnline = 2

Config.Services = {
    {
        id = 'full', icon = 'screwdriver-wrench', price = 2500, min = 500, time = 27, scale = true,
        steps = { { 'hood', 'fix' }, { 'wheel_l', 'kneel' }, { 'left', 'weld' } }
    },
    {
        id = 'engine', icon = 'gears', price = 1500, min = 300, time = 15, scale = true,
        steps = { { 'hood', 'fix' } }
    },
    {
        id = 'body', icon = 'car-burst', price = 1200, min = 250, time = 16, scale = true,
        steps = { { 'wheel_l', 'kneel' }, { 'left', 'weld' } }
    },
    {
        id = 'wash', icon = 'soap', price = 150, time = 14,
        steps = { { 'left', 'clean' }, { 'hood', 'clean' }, { 'right', 'clean' } }
    },
}

Config.Shops = {
    { label = 'RedLine',      ped = `s_m_m_autoshop_01`,    coords = vec4(-559.5543, -929.9802, 23.8716, 270.1222) },
    { label = 'Exotic',       ped = `s_m_m_autoshop_02`,    coords = vec4(530.0723, -166.7951, 55.0919, 183.2801) },
    { label = 'Lsc',          ped = `ig_benny`,             coords = vec4(-369.7079, -105.2346, 38.6807, 157.7405) },
    { label = 'Hayes',        ped = `s_m_y_xmech_01`,       coords = vec4(-1421.5573, -439.8449, 35.9596, 28.3965) },
    { label = 'Auto Repairs', ped = `s_m_y_xmech_02`,       coords = vec4(479.9264, -1285.9432, 29.5665, 359.9843) },
}

Config.ServiceById = {}

for _, service in ipairs(Config.Services) do
    Config.ServiceById[service.id] = service
end
