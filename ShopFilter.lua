local MOD = SMODS.current_mod

local CATS = { 'normal', 'packs', 'Joker', 'Tarot', 'Planet', 'Spectral', 'playing' }
local CAT_LABELS = { 'shopf_normal', 'shopf_packs', 'shopf_jokers', 'shopf_tarots', 'shopf_planets', 'shopf_spectrals', 'shopf_playing' }
local KINDS = { 'any', 'Buffoon', 'Arcana', 'Celestial', 'Spectral', 'Standard' }
local KIND_LABELS = { 'shopf_normal', 'shopf_buffoon', 'shopf_arcana', 'shopf_celestial', 'shopf_spectral', 'shopf_standard' }

local JOKER_TAGS = { 'tag_uncommon', 'tag_rare', 'tag_foil', 'tag_holo', 'tag_polychrome', 'tag_negative' }

local function cfg()
    return MOD.config
end

local function log(msg)
    sendInfoMessage(msg, 'ShopFilter')
end

local function state()
    local s = G.GAME and G.GAME.shopfilter
    return s and s.v == 3 and s
end

local function snapshot()
    local cat = CATS[cfg().category or 1] or 'normal'
    if cat == 'normal' then return nil end
    return { v = 3, cat = cat, kind = cat == 'packs' and (KINDS[cfg().pack_kind or 1] or 'any') or nil }
end

local function ban_list(s)
    local b = { 'v_tarot_merchant', 'v_tarot_tycoon', 'v_planet_merchant', 'v_planet_tycoon' }
    local cat = s.cat
    if cat ~= 'playing' then
        b[#b + 1] = 'v_magic_trick'
        b[#b + 1] = 'v_illusion'
    end
    local editions_matter = cat == 'Joker' or (cat == 'packs' and (s.kind == 'any' or s.kind == 'Buffoon' or s.kind == 'Standard'))
    if not editions_matter then
        b[#b + 1] = 'v_hone'
        b[#b + 1] = 'v_glow_up'
    end
    if cat ~= 'Joker' then
        for _, t in ipairs(JOKER_TAGS) do b[#b + 1] = t end
    end
    if cat == 'packs' and s.kind ~= 'any' then
        for _, v in ipairs(G.P_CENTER_POOLS.Booster or {}) do
            if v.kind ~= s.kind then b[#b + 1] = v.key end
        end
    end
    return b
end

local pending

local init_game = Game.init_game_object
function Game:init_game_object(...)
    local g = init_game(self, ...)
    if pending then
        g.shopfilter = pending
        g.banned_keys = g.banned_keys or {}
        for _, k in ipairs(ban_list(pending)) do g.banned_keys[k] = true end
    end
    return g
end

local start_run = Game.start_run
function Game:start_run(args)
    pending = nil
    if not (args and args.savetext) then pending = snapshot() end
    local s = pending
    start_run(self, args)
    pending = nil
    if s and G.GAME.shopfilter == s then
        if s.cat ~= 'packs' then
            s.pack_slots = G.GAME.starting_params.boosters_in_shop or 2
            G.GAME.starting_params.boosters_in_shop = 0
        end
        log(('Run start: category=%s%s'):format(s.cat, s.kind and (', pack kind=' .. s.kind) or ''))
    end
end

local function rate_keys()
    local keys = { joker_rate = 'Joker', tarot_rate = 'Tarot', planet_rate = 'Planet', spectral_rate = 'Spectral', playing_card_rate = 'playing' }
    for _, v in ipairs(SMODS.ConsumableType.obj_buffer or {}) do
        keys[v:lower() .. '_rate'] = keys[v:lower() .. '_rate'] or v
    end
    return keys
end

local function row_pack(area)
    local first = G.GAME.first_shop_buffoon
    G.GAME.first_shop_buffoon = true
    local key = get_pack('shopf_row').key
    G.GAME.first_shop_buffoon = first
    local card = Card(area.T.x + area.T.w / 2, area.T.y, G.CARD_W, G.CARD_H, G.P_CARDS.empty, G.P_CENTERS[key],
        { bypass_discovery_center = true, bypass_discovery_ui = true })
    create_shop_card_ui(card, 'Booster', area)
    card:start_materialize()
    return card
end

local shop_card = create_card_for_shop
function create_card_for_shop(area)
    local s = state()
    if not (s and area == G.shop_jokers) then
        return shop_card(area)
    end
    if s.cat == 'packs' then
        local card = row_pack(area)
        log(('Ante %d shop row pack: %s'):format(G.GAME.round_resets.ante or 0, card.config.center.key))
        return card
    end
    local saved = {}
    for k, kind in pairs(rate_keys()) do
        saved[k] = G.GAME[k]
        if kind == s.cat then
            G.GAME[k] = math.max(G.GAME[k] or 0, 1)
        else
            G.GAME[k] = 0
        end
    end
    local card = shop_card(area)
    for k, v in pairs(saved) do G.GAME[k] = v end
    if card and card.config and card.config.center then
        log(('Ante %d shop card: %s'):format(G.GAME.round_resets.ante or 0, card.config.center.key))
    end
    return card
end

local pack_pick = get_pack
function get_pack(_key, _type)
    local p = pack_pick(_key, _type)
    if state() and _key == 'shop_pack' and p then
        log(('Ante %d shop pack: %s'):format(G.GAME.round_resets.ante or 0, p.key))
    end
    return p
end

MOD.calculate = function(self, context)
    if not context.starting_shop then return end
    local s = state()
    if not (s and s.cat ~= 'packs' and G.shop_booster and G.shop_jokers) then return end
    if s.filled == G.GAME.round then return end
    s.filled = G.GAME.round
    local n = (s.pack_slots or 2) + (G.GAME.modifiers.extra_boosters or 0)
    for _ = 1, n - #G.shop_booster.cards do
        local card = create_card_for_shop(G.shop_jokers)
        if card then
            card:hard_set_T(G.shop_booster.T.x + G.shop_booster.T.w / 2, G.shop_booster.T.y, card.T.w, card.T.h)
            G.shop_booster:emplace(card)
        end
    end
end

local focus_ui = G.UIDEF.card_focus_ui
function G.UIDEF.card_focus_ui(card)
    local area = card and card.area
    if state() and area and (area == G.shop_booster or area == G.shop_jokers) then
        local booster = card.ability and card.ability.set == 'Booster'
        if area == G.shop_booster and not booster then
            card.area = G.shop_jokers
        elseif area == G.shop_jokers and booster then
            card.area = G.shop_booster
        end
    end
    local ret = focus_ui(card)
    if card then card.area = area end
    return ret
end

local function kind_def()
    local packs = CATS[cfg().category or 1] == 'packs'
    if packs then
        local opts = {}
        for i, l in ipairs(KIND_LABELS) do opts[i] = localize(l) end
        return { n = G.UIT.ROOT, config = { align = 'cm', colour = G.C.CLEAR }, nodes = {
            create_option_cycle({
                label = localize('shopf_cfg_kind'),
                options = opts,
                current_option = cfg().pack_kind or 1,
                opt_callback = 'shopf_set_kind',
                w = 4.5,
                scale = 0.8,
            }),
        } }
    end
    return { n = G.UIT.ROOT, config = { align = 'cm', colour = G.C.CLEAR, padding = 0.05 }, nodes = {
        { n = G.UIT.R, config = { align = 'cm' }, nodes = {
            { n = G.UIT.T, config = { text = localize('shopf_cfg_kind'), scale = 0.4, colour = G.C.UI.TEXT_INACTIVE } },
        } },
        { n = G.UIT.R, config = { align = 'cm', minw = 4.5 * 0.8 + 1.2, minh = 0.65, r = 0.1, colour = G.C.UI.BACKGROUND_INACTIVE }, nodes = {
            { n = G.UIT.T, config = { text = localize('shopf_normal'), scale = 0.4, colour = G.C.UI.TEXT_INACTIVE } },
        } },
    } }
end

local function refresh_kind()
    local e = G.OVERLAY_MENU and G.OVERLAY_MENU:get_UIE_by_ID('shopf_kind')
    if not e then return end
    if e.config.object then e.config.object:remove() end
    e.config.object = UIBox { definition = kind_def(), config = { parent = e, align = 'cm' } }
    e.UIBox:recalculate()
end

G.FUNCS.shopf_set_category = function(args)
    cfg().category = args.to_key
    if CATS[args.to_key] ~= 'packs' then cfg().pack_kind = 1 end
    refresh_kind()
end
G.FUNCS.shopf_set_kind = function(args) cfg().pack_kind = args.to_key end

MOD.config_tab = function()
    local opts = {}
    for i, l in ipairs(CAT_LABELS) do opts[i] = localize(l) end
    if CATS[cfg().category or 1] ~= 'packs' then cfg().pack_kind = 1 end
    return {
        n = G.UIT.ROOT,
        config = { align = 'cm', padding = 0.1, colour = G.C.CLEAR },
        nodes = {
            { n = G.UIT.R, config = { align = 'cm' }, nodes = {
                create_option_cycle({
                    label = localize('shopf_cfg_category'),
                    options = opts,
                    current_option = cfg().category or 1,
                    opt_callback = 'shopf_set_category',
                    w = 4.5,
                    scale = 0.8,
                }),
            } },
            { n = G.UIT.R, config = { align = 'cm', minh = 1.2 }, nodes = {
                { n = G.UIT.O, config = { id = 'shopf_kind', object = UIBox { definition = kind_def(), config = { align = 'cm' } } } },
            } },
            { n = G.UIT.R, config = { align = 'cm', padding = 0.05 }, nodes = {
                { n = G.UIT.T, config = { text = localize('shopf_cfg_note'), scale = 0.3, colour = G.C.UI.TEXT_LIGHT } },
            } },
        },
    }
end
