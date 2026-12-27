-- COPY from VuloForeverUI (tools/sync.py). Change it there, not here.
local _, ns = ...

local SHIPPED = {
    modules = {
        nameplates = {
            absorbColor = {
                b = 0.53725490196078,
                g = 0.64313725490196,
                r = 0.69411764705882,
            },
            bgColor = {
                b = 0.031372549019608,
                g = 0.031372549019608,
                r = 0.031372549019608,
            },
            boss = {
                g = 0.50588235294118,
                r = 0.45098039215686,
            },
            castBar = {
                g = 0.74901960784314,
                r = 0.62352941176471,
            },
            castBarUninterruptible = {
                b = 0.48627450980392,
                g = 0.48627450980392,
                r = 0.48627450980392,
            },
            castBgColor = {
                b = 0.031372549019608,
                g = 0.031372549019608,
                r = 0.031372549019608,
            },
            castTargetFirstName = true,
            castTargetOffsetX = 2,
            castTargetOffsetY = -24,
            caster = {
                b = 0.78039215686275,
                g = 0.78039215686275,
                r = 0.78039215686275,
            },
            dpsHasAggro = {
                g = 0.65490196078431,
            },
            dpsNearAggro = {
                b = 0.42745098039216,
                g = 0.77254901960784,
            },
            enemyInCombat = {
                b = 0.21960784313725,
                g = 0.21960784313725,
                r = 0.63529411764706,
            },
            focusOverlayAlpha = 0.8,
            focusOverlayColor = {
                b = 0,
                g = 0,
                r = 0,
            },
            interruptReady = {
                b = 0.78039215686275,
                g = 0.78039215686275,
                r = 0.78039215686275,
            },
            interruptedFlashColor = {
                b = 0.10196078431373,
                r = 0.10196078431373,
            },
            miniboss = {
                b = 0.76470588235294,
                g = 0.44313725490196,
                r = 0.45490196078431,
            },
            neutral = {
                b = 0.58823529411765,
                g = 0.8156862745098,
                r = 0.85098039215686,
            },
            offTankAggro = {
                b = 0.63529411764706,
                g = 0.51372549019608,
                r = 0.3921568627451,
            },
            questMobColor = {
                g = 0.50588235294118,
                r = 0.45098039215686,
            },
            showFriendlyPlayers = false,
            tankLosingAggro = {
                b = 0.42745098039216,
                g = 0.77254901960784,
            },
            tankNoAggro = {
                g = 0.65490196078431,
            },
            targetGlowColor = {
                g = 0.50588235294118,
                r = 0.45098039215686,
            },
        },
    },
}

local function overlay(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            overlay(dst[k], v)
        else
            dst[k] = v
        end
    end
    return dst
end

overlay(ns.defaults.global, SHIPPED.global or {})
overlay(ns.defaults.profile, SHIPPED.profile or {})

-- Called by ns:RegisterModule with the module's own defaults.
function ns.ApplyShipped(key, defaults)
    local m = SHIPPED.modules and SHIPPED.modules[key]
    if m then overlay(defaults, m) end
    defaults.enabled = not (SHIPPED.modulesOff and SHIPPED.modulesOff[key])
end
