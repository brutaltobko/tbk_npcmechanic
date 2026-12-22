Locales = {
    en = {
        title = 'Mechanic',
        target = 'Talk to mechanic',
        condition = 'Engine %s%% | Body %s%%',
        price = '$%s',
        duration = 'Takes about %s s',
        nothing = 'Nothing to do here',
        service_full = 'Full repair',
        service_engine = 'Engine',
        service_body = 'Body & tyres',
        service_wash = 'Wash',
        desc_full = 'Engine, body, windows and tyres',
        desc_engine = 'Engine and fuel tank only',
        desc_body = 'Dents, windows and tyres, engine stays as it is',
        desc_wash = 'Dirt and stains',
        on_the_way = 'Mechanic is coming to your vehicle',
        blocked = 'The mechanic can not get to your vehicle, park it somewhere with more room',
        progress_full = 'Mechanic is repairing your vehicle',
        progress_engine = 'Mechanic is working on the engine',
        progress_body = 'Mechanic is fixing the body',
        progress_wash = 'Mechanic is washing your vehicle',
        done_full = 'Vehicle repaired for $%s',
        done_engine = 'Engine repaired for $%s',
        done_body = 'Body repaired for $%s',
        done_wash = 'Vehicle washed for $%s',
        no_vehicle = 'No vehicle near the workshop',
        no_control = 'Someone else is using this vehicle',
        no_money = 'You need $%s',
        too_far = 'Stay near the workshop',
        busy = 'The mechanic is busy',
        cooldown = 'Come back in %s s',
        mechanics_online = 'Mechanics are in town, call one instead',
        cancelled = 'Repair cancelled',
        failed = 'Something went wrong, try again',
        pick_title = 'Which vehicle?',
        pick_desc = '%s | %s m away'
    },

    cz = {
        title = 'Mechanik',
        target = 'Promluvit s mechanikem',
        condition = 'Motor %s%% | Karoserie %s%%',
        price = '$%s',
        duration = 'Trvá asi %s s',
        nothing = 'Tady není co dělat',
        service_full = 'Kompletní oprava',
        service_engine = 'Motor',
        service_body = 'Karoserie a pneumatiky',
        service_wash = 'Mytí',
        desc_full = 'Motor, karoserie, okna a pneumatiky',
        desc_engine = 'Jen motor a nádrž',
        desc_body = 'Promáčkliny, okna a pneumatiky, motor zůstane jak je',
        desc_wash = 'Špína a skvrny',
        on_the_way = 'Mechanik jde k vozidlu',
        blocked = 'Mechanik se k vozidlu nedostane, zaparkuj ho tam, kde je víc místa',
        progress_full = 'Mechanik opravuje vozidlo',
        progress_engine = 'Mechanik pracuje na motoru',
        progress_body = 'Mechanik opravuje karoserii',
        progress_wash = 'Mechanik myje vozidlo',
        done_full = 'Vozidlo opraveno za $%s',
        done_engine = 'Motor opraven za $%s',
        done_body = 'Karoserie opravena za $%s',
        done_wash = 'Vozidlo umyto za $%s',
        no_vehicle = 'U dílny není žádné vozidlo',
        no_control = 'Vozidlo právě používá někdo jiný',
        no_money = 'Potřebuješ $%s',
        too_far = 'Zůstaň u dílny',
        busy = 'Mechanik je zaneprázdněný',
        cooldown = 'Vrať se za %s s',
        mechanics_online = 'Ve městě jsou mechanici, zavolej si je',
        cancelled = 'Oprava zrušena',
        failed = 'Něco se pokazilo, zkus to znovu',
        pick_title = 'Které vozidlo?',
        pick_desc = '%s | %s m od tebe'
    }
}

local lang = ({ cs = 'cz', sk = 'cz' })[Config.Locale] or Config.Locale
local en = Locales.en
local t = Locales[lang] or en

function Txt(key, ...)
    local str = t[key] or en[key] or key
    if select('#', ...) > 0 then return str:format(...) end
    return str
end

function Money(n)
    local s = tostring(math.floor(tonumber(n) or 0)):reverse():gsub('(%d%d%d)', '%1,'):reverse()
    return (s:gsub('^,', ''))
end
