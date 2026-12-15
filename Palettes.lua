-- Color presets, copied from Cooldown Skin so the bar offers the same choices.
local _, QF = ...

local PALETTES = {
    neon   = { { 0.00, 1.00, 1.00 }, { 1.00, 0.00, 1.00 } },   -- cyan to magenta
    toxic  = { { 0.60, 1.00, 0.00 }, { 0.00, 1.00, 0.60 } },   -- lime to mint
    sunset = { { 1.00, 0.45, 0.00 }, { 1.00, 0.00, 0.55 } },   -- orange to hot pink
    void   = { { 0.65, 0.00, 1.00 }, { 0.00, 0.55, 1.00 } },   -- violet to electric blue
    fel    = { { 0.15, 1.00, 0.10 }, { 0.85, 1.00, 0.00 } },   -- fel green to yellow
    ice    = { { 0.70, 0.95, 1.00 }, { 0.15, 0.40, 1.00 } },   -- frost to deep blue

    -- Catppuccin Mocha pastels.
    ctp_mauve = { { 0.80, 0.65, 0.97 }, { 0.96, 0.76, 0.91 } }, -- mauve to pink
    ctp_peach = { { 0.98, 0.70, 0.53 }, { 0.95, 0.55, 0.66 } }, -- peach to red
    ctp_teal  = { { 0.58, 0.89, 0.84 }, { 0.54, 0.86, 0.92 } }, -- teal to sky
    ctp_blue  = { { 0.54, 0.71, 0.98 }, { 0.71, 0.75, 1.00 } }, -- blue to lavender
    ctp_green = { { 0.65, 0.89, 0.63 }, { 0.98, 0.89, 0.69 } }, -- green to yellow
    ctp_rose  = { { 0.95, 0.80, 0.80 }, { 0.92, 0.63, 0.67 } }, -- flamingo to maroon

    -- Cyberpunk neons.
    cyber_yellow = { { 0.99, 0.93, 0.04 }, { 0.02, 0.85, 0.91 } }, -- yellow to cyan
    cyber_pink   = { { 1.00, 0.16, 0.43 }, { 0.48, 0.02, 0.92 } }, -- hot pink to violet
    cyber_cyan   = { { 0.02, 0.85, 0.91 }, { 0.18, 0.42, 1.00 } }, -- cyan to electric blue
    cyber_red    = { { 1.00, 0.00, 0.24 }, { 1.00, 0.00, 0.63 } }, -- red to magenta
    cyber_acid   = { { 0.22, 1.00, 0.08 }, { 0.00, 0.94, 1.00 } }, -- acid green to cyan
    cyber_purple = { { 0.69, 0.15, 1.00 }, { 1.00, 0.16, 0.43 } }, -- purple to hot pink

    -- Dracula theme.
    drac_purple = { { 0.74, 0.58, 0.98 }, { 1.00, 0.47, 0.78 } }, -- purple to pink
    drac_cyan   = { { 0.55, 0.91, 0.99 }, { 0.74, 0.58, 0.98 } }, -- cyan to purple
    drac_green  = { { 0.31, 0.98, 0.48 }, { 0.55, 0.91, 0.99 } }, -- green to cyan
    drac_orange = { { 1.00, 0.72, 0.42 }, { 1.00, 0.33, 0.33 } }, -- orange to red
    drac_pink   = { { 1.00, 0.47, 0.78 }, { 1.00, 0.33, 0.33 } }, -- pink to red
    drac_yellow = { { 0.95, 0.98, 0.55 }, { 0.31, 0.98, 0.48 } }, -- yellow to green

    -- Gruvbox (bright colors, around the color wheel).
    gruv_red    = { { 0.98, 0.29, 0.20 }, { 1.00, 0.50, 0.10 } }, -- red to orange
    gruv_orange = { { 1.00, 0.50, 0.10 }, { 0.98, 0.74, 0.18 } }, -- orange to yellow
    gruv_yellow = { { 0.98, 0.74, 0.18 }, { 0.72, 0.73, 0.15 } }, -- yellow to green
    gruv_green  = { { 0.72, 0.73, 0.15 }, { 0.56, 0.75, 0.49 } }, -- green to aqua
    gruv_aqua   = { { 0.56, 0.75, 0.49 }, { 0.51, 0.65, 0.60 } }, -- aqua to blue
    gruv_blue   = { { 0.51, 0.65, 0.60 }, { 0.83, 0.53, 0.61 } }, -- blue to purple

    -- Rosé Pine (Main).
    rose_love = { { 0.92, 0.44, 0.57 }, { 0.92, 0.74, 0.73 } }, -- love to rose
    rose_gold = { { 0.96, 0.76, 0.47 }, { 0.92, 0.44, 0.57 } }, -- gold to love
    rose_rose = { { 0.92, 0.74, 0.73 }, { 0.77, 0.65, 0.91 } }, -- rose to iris
    rose_iris = { { 0.77, 0.65, 0.91 }, { 0.61, 0.81, 0.85 } }, -- iris to foam
    rose_foam = { { 0.61, 0.81, 0.85 }, { 0.19, 0.45, 0.56 } }, -- foam to pine
    rose_pine = { { 0.19, 0.45, 0.56 }, { 0.77, 0.65, 0.91 } }, -- pine to iris

    -- Kanagawa (Wave).
    kana_violet = { { 0.58, 0.50, 0.72 }, { 0.82, 0.49, 0.60 } }, -- oniViolet to sakuraPink
    kana_blue   = { { 0.49, 0.61, 0.85 }, { 0.50, 0.71, 0.79 } }, -- crystalBlue to springBlue
    kana_green  = { { 0.60, 0.73, 0.42 }, { 0.48, 0.66, 0.62 } }, -- springGreen to waveAqua
    kana_yellow = { { 0.90, 0.76, 0.52 }, { 1.00, 0.63, 0.40 } }, -- carpYellow to surimiOrange
    kana_red    = { { 0.89, 0.41, 0.46 }, { 1.00, 0.63, 0.40 } }, -- waveRed to surimiOrange
    kana_spring = { { 0.50, 0.71, 0.79 }, { 0.58, 0.50, 0.72 } }, -- springBlue to oniViolet

    -- OneDark (Dark), around the color wheel.
    one_purple = { { 0.78, 0.47, 0.87 }, { 0.38, 0.69, 0.94 } }, -- purple to blue
    one_blue   = { { 0.38, 0.69, 0.94 }, { 0.34, 0.71, 0.76 } }, -- blue to cyan
    one_cyan   = { { 0.34, 0.71, 0.76 }, { 0.60, 0.76, 0.47 } }, -- cyan to green
    one_green  = { { 0.60, 0.76, 0.47 }, { 0.90, 0.75, 0.48 } }, -- green to yellow
    one_yellow = { { 0.90, 0.75, 0.48 }, { 0.82, 0.60, 0.40 } }, -- yellow to orange
    one_orange = { { 0.82, 0.60, 0.40 }, { 0.91, 0.40, 0.44 } }, -- orange to red

    -- Tokyo Night (Night).
    tokyo_blue   = { { 0.48, 0.64, 0.97 }, { 0.73, 0.60, 0.97 } }, -- blue to magenta
    tokyo_cyan   = { { 0.49, 0.81, 1.00 }, { 0.48, 0.64, 0.97 } }, -- cyan to blue
    tokyo_green  = { { 0.62, 0.81, 0.42 }, { 0.10, 0.74, 0.61 } }, -- green to teal
    tokyo_yellow = { { 0.88, 0.69, 0.41 }, { 1.00, 0.62, 0.39 } }, -- yellow to orange
    tokyo_orange = { { 1.00, 0.62, 0.39 }, { 0.97, 0.46, 0.56 } }, -- orange to red
    tokyo_purple = { { 0.62, 0.49, 0.85 }, { 0.97, 0.46, 0.56 } }, -- purple to red

    -- Classic: the default UI's own bar colors, a little darker at the start
    -- (same values as XP Rail). Mana is lighter than the game's pure blue,
    -- which looks almost black on a thin bar.
    cl_health = { { 0.00, 0.60, 0.00 }, { 0.00, 1.00, 0.00 } },
    cl_mana   = { { 0.00, 0.18, 0.70 }, { 0.10, 0.40, 1.00 } },
    cl_rage   = { { 0.60, 0.00, 0.00 }, { 1.00, 0.00, 0.00 } },
    cl_energy = { { 0.75, 0.65, 0.00 }, { 1.00, 1.00, 0.00 } },
    cl_cast   = { { 0.80, 0.55, 0.00 }, { 1.00, 0.70, 0.00 } },
    cl_rested = { { 0.00, 0.25, 0.60 }, { 0.00, 0.39, 0.88 } },

    -- Item quality colors (same values as XP Rail).
    q_uncommon  = { { 0.08, 0.65, 0.00 }, { 0.12, 1.00, 0.00 } },
    q_rare      = { { 0.00, 0.29, 0.58 }, { 0.00, 0.44, 0.87 } },
    q_epic      = { { 0.42, 0.14, 0.62 }, { 0.64, 0.21, 0.93 } },
    q_legendary = { { 0.70, 0.33, 0.00 }, { 1.00, 0.50, 0.00 } },
    q_artifact  = { { 0.58, 0.52, 0.33 }, { 0.90, 0.80, 0.50 } },
    q_heirloom  = { { 0.00, 0.52, 0.65 }, { 0.00, 0.80, 1.00 } },
}
-- Sets where each spell gets its own pair (picked by the spell's id).
local MIXES = {
    mix        = { "neon", "toxic", "sunset", "void", "fel", "ice" },
    catppuccin = { "ctp_mauve", "ctp_peach", "ctp_teal", "ctp_blue", "ctp_green", "ctp_rose" },
    cyberpunk  = { "cyber_yellow", "cyber_pink", "cyber_cyan", "cyber_red", "cyber_acid", "cyber_purple" },
    dracula    = { "drac_purple", "drac_cyan", "drac_green", "drac_orange", "drac_pink", "drac_yellow" },
    gruvbox    = { "gruv_red", "gruv_orange", "gruv_yellow", "gruv_green", "gruv_aqua", "gruv_blue" },
    rosepine   = { "rose_love", "rose_gold", "rose_rose", "rose_iris", "rose_foam", "rose_pine" },
    kanagawa   = { "kana_violet", "kana_blue", "kana_green", "kana_yellow", "kana_red", "kana_spring" },
    onedark    = { "one_purple", "one_blue", "one_cyan", "one_green", "one_yellow", "one_orange" },
    tokyonight = { "tokyo_blue", "tokyo_cyan", "tokyo_green", "tokyo_yellow", "tokyo_orange", "tokyo_purple" },
    classic    = { "cl_health", "cl_mana", "cl_rage", "cl_energy", "cl_cast", "cl_rested" },
    quality    = { "q_uncommon", "q_rare", "q_epic", "q_legendary", "q_artifact", "q_heirloom" },
}

local FAMILY_NAMES = { mix = "Neon", catppuccin = "Catppuccin", cyberpunk = "Cyberpunk", dracula = "Dracula",
    gruvbox = "Gruvbox", rosepine = "Ros\195\169 Pine", kanagawa = "Kanagawa", onedark = "OneDark",
    tokyonight = "Tokyo Night", classic = "Classic", quality = "Quality" }
local ORDER = { "classic", "quality", "mix", "cyberpunk", "dracula", "gruvbox",
    "catppuccin", "rosepine", "kanagawa", "onedark", "tokyonight" }
local NAMES = {
    status = "WoW threat colors (gray, yellow, orange, red)", class = "Class color",
    neon = "Neon", toxic = "Toxic", sunset = "Sunset", void = "Void", fel = "Fel", ice = "Ice",
    cl_health = HEALTH or "Health", cl_mana = MANA or "Mana", cl_rage = RAGE or "Rage",
    cl_energy = ENERGY or "Energy", cl_cast = "Cast bar", cl_rested = "Rested",
    q_uncommon = ITEM_QUALITY2_DESC or "Uncommon", q_rare = ITEM_QUALITY3_DESC or "Rare",
    q_epic = ITEM_QUALITY4_DESC or "Epic", q_legendary = ITEM_QUALITY5_DESC or "Legendary",
    q_artifact = ITEM_QUALITY6_DESC or "Artifact", q_heirloom = ITEM_QUALITY7_DESC or "Heirloom",
}
local PAIR_SET = {}
for set, list in pairs(MIXES) do
    for _, key in ipairs(list) do PAIR_SET[key] = set end
end

-- Every choice, in menu order: status, class, the neon pairs, then each scheme.
local CHOICES = { "status", "class" }
for _, key in ipairs({ "neon", "toxic", "sunset", "void", "fel", "ice" }) do CHOICES[#CHOICES + 1] = key end
for _, set in ipairs(ORDER) do
    if set ~= "mix" then
        for _, key in ipairs(MIXES[set]) do CHOICES[#CHOICES + 1] = key end
    end
end

function QF.colorName(key)
    if MIXES[key] then return (FAMILY_NAMES[key] or key) .. " (each target)" end
    if NAMES[key] and not PAIR_SET[key] then return NAMES[key] end
    local set, word = PAIR_SET[key], key:match("_(%a+)$")
    if set and word then
        return (FAMILY_NAMES[set] or set) .. " " .. (NAMES[key] or (word:sub(1, 1):upper() .. word:sub(2)))
    end
    return NAMES[key] or tostring(key)
end

QF.PALETTES, QF.CHOICES, QF.MIXES, QF.ORDER, QF.FAMILY_NAMES = PALETTES, CHOICES, MIXES, ORDER, FAMILY_NAMES
