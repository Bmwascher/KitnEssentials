-- ╔══════════════════════════════════════════════════════════╗
-- ║  Defaults.lua                                            ║
-- ║  Purpose: Default configuration templates for all        ║
-- ║           modules, positions, fonts, and backdrops.      ║
-- ╚══════════════════════════════════════════════════════════╝

---@class KE
local KE = select(2, ...)

---------------------------------------------------------------------------------
-- Default Templates
---------------------------------------------------------------------------------

local function DefaultPosition(xOff, yOff)
    return {
        AnchorFrom = "CENTER",
        AnchorTo = "CENTER",
        XOffset = xOff or 0,
        YOffset = yOff or 0,
    }
end

local function DefaultFontShadow()
    return {
        Enabled = false,
        OffsetX = 0,
        OffsetY = 0,
        Color = { 0, 0, 0, 0 },
    }
end

local function DefaultBackdrop()
    return {
        Enabled = false,
        Color = { 0, 0, 0, 0.6 },
        BorderColor = { 0, 0, 0, 1 },
        BorderSize = 1,
        bgWidth = 5,
        bgHeight = 5,
    }
end

---------------------------------------------------------------------------------
-- Saved Variables Schema
---------------------------------------------------------------------------------

local Defaults = {
    global = {
        UseGlobalProfile = false,
        GlobalProfile = "Default",

        -- Blizzard's Group Finder advanced filter is ONE account-wide store
        -- (probed in game), so the record of whether the Group Finder Panel
        -- put the current filter there has to be account-wide too. A
        -- profile-scoped flag misses every restore: the profile manager
        -- rebinds each module's db before the enable/disable loop, so the
        -- disable would read the incoming profile's flag and skip the
        -- restore, leaving a restrictive filter behind with the module off.
        GroupFinderPanelOwnsFilter = false,

        -- Blizzard's swing bar setting is not per profile, so the record that
        -- the Swing Timer page turned it off cannot be either: after a profile
        -- switch a profile-scoped flag would read from the wrong profile.
        SwingTimerHidBlizzard = false,

        -- Keyed by EllesmereUI profile name. Its profiles are account-level,
        -- and the reasoning above applies unchanged.
        EUITickMarkersHiddenIn = {},

        -- Teammates' announced focus markers for the Interrupt Tracker,
        -- keyed by character GUID with the party instance they were learned
        -- in, so a reload inside it keeps them. No profile switch touches it.
        KickMarkers = {},

        -- What World Highlights wrote to account-wide CVars, so any character can
        -- restore them. No profile switch touches it.
        WorldHighlights = {
            records = {},
            interactSet = false,
        },

        -- Tool preferences, not module settings: they describe how edit mode
        -- behaves, so they sit beside the other account-wide entries here
        -- rather than in a profile. A per-profile grid would mean switching
        -- profiles silently changed how the tool behaves.
        EditModeGuides = {
            ShowGrid = false,
            Snapping = true,
            Spacing = 32,
        },

        GUIState = {
            frame = {
                point = nil,
                relativePoint = nil,
                xOffset = nil,
                yOffset = nil,
                width = nil,
                height = nil,
            },
            selectedGroupId = nil,
            selectedTab = nil,
            minimized = false,
        },

        Theme = {
            Mode = "preset",
            Preset = "KitnUI",
            Custom = {},
            TintSkins = true,
        },

        -- Account-wide: the notice describes the install, not a profile.
        VersionCheck = {
            ShowNotice = true,
        },

        -- Set when the Copy from Retail popup opens or its Sharing card is
        -- used: one offer per account.
        CopyFromRetailSeen = false,
    },
    profile = {
        -- Global
        ShowChatMessage = true,
        -- Off keeps only the sections marked defaultExpanded open.
        ExpandSidebarOnOpen = false,
        -- Slug is Blizzard's GPU glyph renderer. On by default because the
        -- shipped configuration already rendered slugged before the setting
        -- existed; defaulting off would be a silent downgrade on upgrade.
        UseSlugFonts = true,
        -- Resolved by KE:GetFontPath whenever a module has no font of its own.
        GlobalFont = "Expressway",
        -- Minimap Icon
        Minimap = {
            hide = false,
        },

        -- ElvUI Integration
        UseElvUI = {
            Enabled = true,
        },

        -----------------------------------------------------------------
        -- Combat Modules
        -----------------------------------------------------------------

        CombatTimer = {
            Enabled = false,
            ShowChatMessage = true,
            Format = "MM:SS",
            BracketStyle = "square",
            FontSize = 28,
            FontOutline = "OUTLINE",
            FontShadow = DefaultFontShadow(),
            ColorInCombat = { 1, 1, 1, 1 },
            ColorOutOfCombat = { 1, 1, 1, 0.7 },
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Strata = "HIGH",
            Position = DefaultPosition(0, -100),
            Backdrop = DefaultBackdrop(),
        },

        CombatCross = {
            Enabled = false,
            Strata = "HIGH",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -10),
            ColorMode = "custom",
            Color = { 0, 1, 0.169, 1 },
            Shape = "cross",                  -- "cross" or "circle"
            Visibility = "in_combat",         -- key from CC.VISIBILITY_MODES
            Thickness = 22,
            Outline = true,
            RangeColorMeleeEnabled = false,
            RangeColorRangedEnabled = false,
            HideWhenInRange = false,          -- Only show the crosshair when the target is out of range
            OutOfRangeColor = { 1, 0, 0, 1 },
        },

        CombatRes = {
            Enabled = false,
            Strata = "HIGH",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -60),
            FontSize = 16,
            FontOutline = "OUTLINE",
            TextSpacing = 4,
            GrowthDirection = "RIGHT",
            SeparatorColor = { 1, 1, 1, 1 },
            TimerColor = { 1, 1, 1, 1 },
            ChargeAvailableColor = { 0.3, 1, 0.3, 1 },
            ChargeUnavailableColor = { 1, 0.3, 0.3, 1 },
            Separator = "|",
            SeparatorCharges = "CR:",
            BracketStyle = "square",
            Backdrop = DefaultBackdrop(),
        },

        CombatTexts = {
            Enabled = false,
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            FontSize = 16,
            FontOutline = "OUTLINE",
            Position = DefaultPosition(0, 125),
            Spacing = 0,
            EnterEnabled = true,
            EnterCombatText = "+Combat",
            EnterColor = { 0.902, 0.902, 0.902, 1 },
            ExitEnabled = true,
            ExitCombatText = "-Combat",
            ExitColor = { 0.486, 0.486, 0.486, 1 },
            CombatDuration = 1.5,
            NoTargetEnabled = true,
            NoTargetText = "NO TARGET",
            NoTargetColor = { 1, 0.8, 0, 1 },
            DurabilityEnabled = true,
            DurabilityText = "LOW DURABILITY",
            DurabilityColor = { 1, 0.302, 0.302, 1 },
            DurabilityThreshold = 25,
            InterruptEnabled = true,
            InterruptText = "Interrupted",
            InterruptColor = { 0.624, 0.749, 1, 1 },
            InterruptDuration = 3.0,
            AggroEnabled = true,
            AggroText = "AGGRO",
            AggroColor = { 1, 0.15, 0.15, 1 },
            AggroInstanceOnly = true,
            AggroPulse = false,
            AggroSoundEnabled = true,
            AggroSoundFile = "Aggro",
            AggroSoundChannel = "Master",
            AggroHoldTime = 0.5,
            Backdrop = DefaultBackdrop(),
        },

        Cursor = {
            SchemaVersion = 0,
            Enabled    = false,
            Size       = 67,
            Texture    = "circle_normal",
            ColorMode  = "theme",
            Color      = { 1, 1, 1, 1 },
            Visibility = "always",
            Border     = false,
            BorderSize = 1,

            GCD = {
                Enabled            = true,
                Mode               = "integrated",
                Attached           = true,
                Size               = 50,
                Texture            = "circle_light",
                RingColorMode      = "theme",  RingColor  = { 1, 1, 1, 1 },
                SwipeColorMode     = "custom", SwipeColor = { 1, 1, 1, 0.8 },
                Reverse            = false,
                VisibilityOverride = nil,
                InstanceOnly       = false,
            },

            Cast = {
                Enabled            = false,
                Attached           = true,
                Size               = 72,
                Texture            = "circle_normal",
                RingColorMode      = "class",  RingColor  = { 1, 1, 1, 1 },
                SwipeColorMode     = "theme",  SwipeColor = { 1, 1, 1, 0.7 },
                SparkEnabled       = true,
                SparkColorMode     = "ring",
                SparkColor         = { 1, 1, 1, 1 },
                VisibilityOverride = nil,
                InstanceOnly       = false,
            },

            Trail = {
                Enabled            = true,
                DotDuration        = 0.5,
                DotBaseSize        = 40,
                Density            = 0.016,
                ColorInherit       = true,
                Color              = { 1, 1, 1, 1 },
                VisibilityOverride = nil,
                InstanceOnly       = false,
            },

            Dispel = {
                Enabled            = true,
                Attached           = true,
                AnchorPoint        = "CENTER",
                XOffset            = 0,
                YOffset            = 10,
                FontSize           = 18,
                TextColor          = { 1, 1, 1, 1 },
                VisibilityOverride = nil,
                InstanceOnly       = false,
            },

            -- Taunt cooldown countdown at the cursor. Gated on the spellbook --
            -- C:_TauntEvaluateGate activates it on any spec that knows one of
            -- the tracked spells and tears it down otherwise, so Enabled=true
            -- still shows nothing on a spec that knows none. Ships OFF.
            Taunt = {
                Enabled            = false,
                Attached           = true,
                AnchorPoint        = "CENTER",
                XOffset            = 10,
                YOffset            = 10,
                FontSize           = 18,
                TextColor          = { 1, 1, 1, 1 },
                VisibilityOverride = nil,
                InstanceOnly       = false,
            },
        },

        PetStatusText = {
            Enabled = false,
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, 100),
            FontSize = 26,
            FontOutline = "OUTLINE",
            PetMissing = "PET MISSING",
            PetDead = "PET DEAD",
            PetPassive = "PET PASSIVE",
            PetWrong = "WRONG PET",
            MissingColor = { 1, 0.82, 0, 1 },       -- #FFD100
            DeadColor = { 1, 0.2, 0.2, 1 },          -- #FF3333
            PassiveColor = { 1, 0, 0.549, 1 },        -- #FF008C
            WrongColor = { 1, 0.4, 0, 1 },            -- #FF6600
            AttachToCombatTexts = false,
            AttachOwnFontSize = false,
        },

        RaidNotifications = {
            Enabled = false,
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, 350),
            FontSize = 37,
            FontOutline = "OUTLINE",
            ColorMode = "custom",
            Color = { 1, 0, 0.549, 1 },  -- #FF008C
            ShowIcons = true,
            RowSpacing = 4,
            AlertDuration = 40,
            GatewayEnabled = true,
            ResetBossEnabled = true,
            LootBossEnabled = true,
            BenchEnabled = true,
            VoidcoreEnabled = true,
            AutoReadyBenched = true,
        },

        NoMovementAlert = {
            Enabled = false,
            Position = DefaultPosition(0, -61),
            FontSize = 16,
            FontOutline = "OUTLINE",

            GrowDirection = "DOWN",
            ShowWhenReady = false,
            HideOutOfCombat = false,
            MaxRemainingEnabled = true,
            MaxRemaining = 30,
            Spacing = 2,
            Scale = 1,
            AttachToCombatTexts = false,
            AttachOwnFontSize = false,

            -- THEME paints all three parts with the addon accent instead.
            ColorMode = "CUSTOM",
            TextColor = { 1, 1, 1, 1 },
            TimerColor = { 1, 0.82, 0, 1 },
            SeparatorColor = { 0.5, 0.5, 0.5, 1 },
            Separator = "-",

            SoundEnabled = false,
            Sound = "None",

            -- Per-spell overrides, keyed "specID:spellID". Absence means the
            -- preset's own default, so an untouched profile stores nothing.
            Spells = {},
            PreviewCount = 2,
        },

        CustomCooldowns = {
            Enabled = false,
            Position = DefaultPosition(0, -190),
            FontSize = 16,
            FontOutline = "OUTLINE",

            GrowDirection = "DOWN",
            ShowWhenReady = false,
            HideOutOfCombat = false,
            Spacing = 2,
            Scale = 1,
            AttachToCombatTexts = true,
            AttachOwnFontSize = false,

            -- THEME paints all three parts with the addon accent instead.
            ColorMode = "CUSTOM",
            TextColor = { 1, 1, 1, 1 },
            TimerColor = { 1, 0.82, 0, 1 },
            SeparatorColor = { 0.5, 0.5, 0.5, 1 },
            Separator = "-",

            SoundEnabled = false,
            Sound = "None",

            -- "CLASS:spellID" for every spec of the class, "specID:spellID" for
            -- one spec. Empty until the player adds a spell.
            Spells = {},
            PreviewCount = 2,
        },

        FocusCastbar = {
            Enabled = false,
            Width = 350,
            Height = 30,
            Strata = "HIGH",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, 220),
            FontSize = 14,
            FontOutline = "OUTLINE",
            StatusBarTexture = "KitnUI",
            CastingColor = { 0.624, 0.749, 1, 1 },
            ChannelingColor = { 0.624, 0.749, 0.976, 1 },
            EmpoweringColor = { 0.8, 0.4, 1, 1 },
            NotInterruptibleColor = { 0.780, 0.251, 0.251, 1 },
            HideNotInterruptible = true,
            SoundEnabled = true,
            SoundFile = "Interrupt",
            SoundChannel = "Master",
            MuteSoundOnKickCD = true,
            TextColor = { 1, 1, 1, 1 },
            BackdropColor = { 0, 0, 0, 0.8 },
            BorderColor = { 0, 0, 0, 1 },
            -- Focus-castbar-only features (opt-in):
            OutOfRangeOpacity = 1,        -- 1 = disabled; < 1 dims bar when interrupt out of range
            IgnoreFriendlies = false,     -- hide bar when focus is not attackable
            ImportantGlow = {
                Enabled = false,
                GlowType = "pixel",           -- "pixel" or "autocast" (LibCustomGlow)
                Color = { 1, 0.85, 0.1, 1 },  -- glow color when C_Spell.IsSpellImportant is true
                GlowLines = 8,                -- pixel: line count / autocast: particle count
                GlowFrequency = 0.25,         -- animation speed (lower = faster)
                GlowLength = 8,               -- pixel only: line length
                GlowThickness = 2,            -- pixel only: line thickness
                GlowScale = 1,                -- autocast only: particle scale
                GlowBorder = true,            -- pixel only: draw the connecting border
            },
            HoldTimer = {
                Enabled = true,
                Duration = 0.5,
                InterruptedColor = { 0.102, 0.8, 0.102, 1 },
            },
            KickIndicator = {
                Enabled = true,
                ReadyColor = { 0.624, 0.749, 0.976, 1 },
                NotReadyColor = { 0.502, 0.502, 0.502, 1 },
                TickColor = { 0.102, 0.8, 0.102, 1 },
            },
            TargetNames = {
                Enabled = true,
                Anchor = "RIGHT",
                XOffset = 0,
                YOffset = 14,
                FontSize = 13,
            },
            TargetMarker = {
                Enabled = true,
                Size = 26,
                XOffset = -30,
                YOffset = 0,
                Anchor = "LEFT",
            },
        },

        SwingTimer = {
            Enabled = false,
            Width = 240,
            Height = 16,
            Spacing = 2,
            FontSize = 12,
            FontOutline = "OUTLINE",
            StatusBarTexture = "KitnUI",
            Strata = "HIGH",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            -- A top anchor keeps the first row still when the slot count changes.
            Position = { AnchorFrom = "TOP", AnchorTo = "CENTER", XOffset = 0, YOffset = -180 },
            Visibility = "combat",
            Deplete = false,
            ShowTime = true,
            RangeCheck = true,
            ShowWhenSwings = true,
            EndWindow = true,
            EndWindowSeconds = 0.4,
            AddLatency = false,
            CastTickMelee = true,
            CastTickRanged = true,
            RangedGuide = true,
            HunterStyle = "zones",
            QueueColors = true,
            SealColors = true,
            TargetEstimate = false,
            TextColor = { 1, 1, 1, 1 },
            BackdropColor = { 0, 0, 0, 0.8 },
            BorderColor = { 0, 0, 0, 1 },
            ColorMH = { 0.624, 0.749, 1, 1 },
            ColorOH = { 0.475, 0.586, 0.812, 1 },
            ColorR = { 0.624, 0.749, 1, 1 },
            ColorWindow = { 1, 1, 1, 0.34 },
            ColorStill = { 1, 0.82, 0.25, 1 },
            ColorStop = { 0.95, 0.20, 0.20, 1 },
            ColorQueue = { 1, 0.70, 0.20, 1 },
            ColorCleave = { 0.95, 0.35, 0.25, 1 },
            ColorTarget = { 0.76, 0.33, 0.33, 1 },
            ColorSealRighteousness = { 0.95, 0.85, 0.40, 1 },
            ColorSealCrusader = { 0.95, 0.55, 0.20, 1 },
            ColorSealCommand = { 0.75, 0.35, 0.95, 1 },
            ColorSealJustice = { 0.60, 0.65, 0.75, 1 },
            ColorSealLight = { 1, 0.95, 0.70, 1 },
            ColorSealWisdom = { 0.35, 0.65, 1, 1 },
            ColorSealFury = { 0.95, 0.25, 0.20, 1 },
            ColorSealMartyrdom = { 0.90, 0.40, 0.70, 1 },
        },

        RangeChecker = {
            Enabled = false,
            CombatOnly = false,
            UpdateThrottle = 0.1,
            MaxRange = 40,
            ColorOne = { 1, 0, 0 },
            ColorTwo = { 1, 0.42, 0 },
            ColorThree = { 1, 0.82, 0 },
            ColorFour = { 0, 1, 0 },
            FontSize = 24,
            FontOutline = "OUTLINE",
            Strata = "HIGH",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -140),
        },

        TimeSpiral = {
            Enabled = false,
            SoundEnabled = true,
            SoundName = "Time Spiral",
            IconSize = 40,
            ShowText = true,
            TextLabel = "FREE",
            TextColor = { 0, 1, 0, 1 },
            ShowTimer = true,
            TimerFontSize = 16,
            TimerFontOutline = "OUTLINE",
            TimerTextColor = { 1, 1, 1, 1 },
            GlowEnabled = true,
            GlowType = "proc",
            GlowColor = { 0, 1, 0, 1 },
            -- The engine's own values when these are unset, so the glow is unchanged.
            GlowLines = 8,
            GlowThickness = 1,
            FontSize = 14,
            FontOutline = "OUTLINE",
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -160),
            IconSpacing = 0,
            IconsPerRow = 1,
            MaxRows = 1,
            Swipe = true,
            Reverse = true,
            DecimalThreshold = 10, -- tenths for the whole of a buff of 10 s or less
            ShowTooltips = false,
            GlowDuration = 1, -- loop period a stored "proc" glow type reads
        },

        DivineArbiter = {
            Enabled = false,
            SoundEnabled = false,
            SoundName = "AoE",
            IconSize = 40,
            ShowTimer = true,
            TimerFontSize = 16,
            TimerFontOutline = "OUTLINE",
            TimerTextColor = { 1, 1, 1, 1 },
            GlowEnabled = true,
            GlowType = "proc",
            GlowColor = { 0, 1, 0, 1 },
            GlowLines = 8,
            GlowThickness = 1,
            FontSize = 14,
            FontOutline = "OUTLINE",
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -200),
            IconSpacing = 4,
            -- One-icon box; a second buff wraps below it.
            IconsPerRow = 1,
            MaxRows = 1,
            Swipe = true,
            Reverse = true,
            DecimalThreshold = 10,
            ShowTooltips = false,
            GlowDuration = 1,
        },

        PlayerAbsorbs = {
            Enabled = false,
            Strata = "MEDIUM",
            anchorFrameType = "PLAYERFRAME",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -10), -- above the player frame; tune in-game
            IconSize = 18,
            ShowIcon = false,
            IconSide = "LEFT", -- LEFT/RIGHT side of the number (stacked Down/Up modes only)
            IconSpacing = 4, -- px between an icon and its number
            RowSpacing = 4,  -- px between the shield and heal-absorb readouts (stacked/adjacent)
            Separation = 140, -- px between the two sides in SPLIT (flank) growth
            SplitIconLead = true, -- SPLIT only: false = flank mirror (icons bracket the gap); true = both lead with the icon
            GrowthDirection = "UP", -- DOWN/UP = stacked, RIGHT/LEFT = side-by-side, SPLIT = flank; heal grows off the shield

            -- true = abbreviated (1.2M): number+icon fade FadeTime sec after a
            -- change (a secret 0 can't instant-hide while abbreviating).
            -- false = full numbers that persist while a shield is up and blank
            -- instantly at 0 (TruncateWhenZero); only the icon fades. See
            -- Modules/Combat/StatusTexts/PlayerAbsorbs.lua Display header.
            AbbreviateNumber = true,
            HideWhenZero = true,
            FadeTime = 10, -- seconds the icon (and, when abbreviating, the number) lingers after a change

            FontSize = 16,
            FontOutline = "OUTLINE",
            ShieldColor = { 0.37, 0.82, 1, 1 },    -- cyan
            HealAbsorbColor = { 1, 0.48, 0.48, 1 }, -- red
        },

        TotemTracker = {
            Enabled = false,
            IconSize = 44,
            IconSpacing = 1,
            GrowDirection = "RIGHT", -- RIGHT | LEFT | UP | DOWN
            ShowTimer = true,
            DecimalThreshold = 5, -- seconds; below this the timer shows one decimal (0 = off)
            Swipe = false,
            Reverse = false,

            FontOutline = "OUTLINE",
            TimerFontSize = 18,

            Strata = "MEDIUM",
            anchorFrameType = "PLAYERFRAME",
            ParentFrame = "UIParent",
            Position = { AnchorFrom = "LEFT", AnchorTo = "BOTTOMLEFT", XOffset = 0, YOffset = -61 },
        },

        DisintegrateTicks = {
            Enabled = false,
            HideEUITickMarkers = true,
            TickColor = { 1, 1, 1, 0.8 },
            TickWidth = 2,
            LastTickEnabled = false,
            LastTickColor = { 1, 0.82, 0, 0.95 },
            ClipWarning = {
                Enabled = true,
                Text = "DON'T CLIP",
                FontSize = 16,
                FontOutline = "OUTLINE",
                Color = { 1, 0, 0, 1 },
            },
            Strata = "HIGH",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -50),
        },

        StasisTracker = {
            Enabled = false,
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -60),
            GrowthDirection = "Horizontal",
            BarSide = "start",
            IconSize = 40,
            IconSpacing = 2,
            BarHeight = 15,
            BarTexture = "KitnUI",
            ColorMode = "custom",
            Color = { 0.2, 0.5, 0.4, 1 },
            BarBackgroundColor = { 0, 0, 0, 0.8 },
            FontSize = 14,
            FontOutline = "OUTLINE",
        },

        -----------------------------------------------------------------
        -- QoL Modules
        -----------------------------------------------------------------

        Automation = {
            Enabled = false,
            SkipCinematics = true,
            HideTalkingHead = true,
            HideEventToasts = false,
            HideZoneNote = false,
            HideZoneText = false,
            AutoSellJunk = true,
            AutoRepair = true,
            UseGuildFunds = true,
            RepairReport = true,
            RepairReportStyle = "gold",     -- "gold", "silver" or "exact": smallest unit printed
            AutoRoleCheck = true,
            AutoQueueConfirm = true,
            QuickSignupDoubleClick = false, -- Second trigger under Quick Signup
            PersistSignupNote = false,      -- Keep the note across activities
            SignupModifier = "SHIFT",       -- Held to reach the note box
            AutoSlotKeystone = true,
            AutoFillDelete = true,
            DeleteConfirmStyle = "click",   -- "click" = a button; "auto" = pre-type the word
            AutoLoot = true,
            FastLoot = false,               -- Take loot the instant it is available
            AutoConfirmLootRoll = true,
            AutoPassHousing = true,
            AutoPassHousingMode = "NEED",  -- "PASS" or "NEED"
            AutoAcceptQuests = false,
            AutoTurnInQuests = false,
            AutoVoidcoresGold = true,
            AutoVoidcoresQuest = "Gold",   -- "Gold", "Mistcrest" or "Marl"
            AutoUnwatchHidden = true,
            QuestModifier = "SHIFT",
            AutoDeclineDuels = false,
            AutoDeclinePetBattles = false,
            AutoAcceptRes = false,
            HideBossBannerLoot = false,
            HideHelptips = true,
            OmniumCharButton = false,
            VaultCharButton = false,
            WindowButtonSize = 26,
            AutoUnwrapCollections = false,
            TrainAllButton = false,
            HideScreenshotStatus = false,
            HideErrorMessages = false,
            HideTransforms = false,
            HideTransformItems = {},
            DruidLeaveTravelForm = false,       -- Leave Travel Form on a pacified error
            DruidLeaveGroundTravelForm = false, -- Leave ground Travel Form where flying is allowed
            DruidStayInForm = "NEVER",          -- "NEVER", "ALWAYS", "COMBAT" or "COMBAT_GUARDIAN"
            -- CVars (merged) - boolean
            CVarsEnabled = true,
            enableFloatingCombatText = nil,
            floatingCombatTextCombatDamage_v2 = nil,
            floatingCombatTextCombatHealing_v2 = nil,
            floatingCombatTextReactives_v2 = nil,
            findYourselfModeOutline = nil,
            occludedSilhouettePlayer = nil,
            alwaysCompareItems = false,
            nameplateShowOnlyNameForFriendlyPlayerUnits = nil,
            nameplateUseClassColorForFriendlyPlayerUnitNames = nil,
            -- CVars (merged) - sliders
            SpellQueueWindow = nil,
            RAIDweatherDensity = nil,
            WorldTextScale_v2 = nil,
            -- CVars (merged) - dev
            addonPvPMatchRestrictionsForced = nil,
            addonMapRestrictionsForced = nil,
            addonEncounterRestrictionsForced = nil,
            addonCombatRestrictionsForced = nil,
            addonChatRestrictionsForced = nil,
            addonChallengeModeRestrictionsForced = nil,
        },

        Campfire = {
            Enabled = false,
            Shape = "ROUND", -- ROUND | SIMPLE

            GrayInRestAreas = false,
            GrayWhileMounted = true,
            TimerInRestAreas = true,
            TimerWhileMounted = true,
            TimerInCombat = true,
            ListInCombat = true,

            ShowAlways = true,
            ShowUnderMinutes = 5,
            ShowMissing = true,
            ClickToSit = true,
            DimCovered = true,

            AlertEnabled = true,
            AlertUnderMinutes = 15,

            Checklist = true,
            BagButton = true,
            KitButton = true,

            RoundSize = 84,
            ListSide = "RIGHT", -- RIGHT | LEFT
            SimpleWidth = 360,
            SimpleHeight = 26,
            SimpleTextSize = 12,
            AlertTextSize = 22,

            FontFace = nil, -- nil: the global font
            FontOutline = "OUTLINE",
            ListTextSize = 15,

            LapseSoundEnabled = false,
            LapseSound = "None",
            LandSoundEnabled = false,
            LandSound = "None",

            Strata = "MEDIUM",
            RoundPosition = { AnchorFrom = "CENTER", AnchorTo = "BOTTOM", XOffset = 544, YOffset = 78 },
            SimplePosition = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = 0, YOffset = -375 },
            AlertPosition = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = 0, YOffset = 150 },
        },

        BonusRoll = {
            Enabled = true,
            Confirm = true,
            ConfirmPass = false,
            AutoPass = {
                OpenWorld = false,
                Delves = false,
                Scenarios = false,
                DungeonNormalHeroic = false,
                DungeonMythic = false,
                DungeonTimewalking = false,
                RaidLFR = false,
                RaidNormal = false,
                RaidHeroic = false,
                RaidMythic = false,
                RaidTimewalking = false,
            },
        },

        AuctionHouseFilter = {
            Enabled = false,
            AuctionHouse = {
                CurrentExpansion = true,
                FocusSearchBar = true,
            },
            CraftOrders = {
                CurrentExpansion = true,
                FocusSearchBar = false,
            },
        },

        CombatLogger = {
            Enabled = false,
            DelayStop = true,
            PromptAdvanced = true,
            QuietMode = false,
            -- Dungeons
            DungeonNormal = false,
            DungeonHeroic = false,
            DungeonMythic = false,
            DungeonMythicPlus = true,
            DungeonTimewalking = false,
            -- Raids
            RaidLFR = false,
            RaidNormal = true,
            RaidHeroic = true,
            RaidMythic = true,
            RaidMythicFlex = true,
            RaidTimewalking = false,
            -- PvP
            PvPRegularBG = false,
            PvPRatedBG = false,
            PvPArenaSkirmish = false,
            PvPRatedArena = false,
            PvPSoloShuffle = false,
            PvPWarGame = false,
            -- Scenarios
            Scenario = false,
        },

        DragonRiding = {
            Enabled = false,
            HideWhenGrounded = false,
            HideWhenFull = false,
            ShowSecondWind = true,
            ShowSpeedText = true,
            FlipBars = false,
            EnableThrillColor = false,
            Width = 252,
            BarHeight = 16,
            Spacing = 1,
            SpeedFontSize = 14,
            ShowSurgeIcon = true,
            SurgeIconOnLeft = false,
            SurgeIconAutoSize = true,
            SurgeIconGap = 1,
            SurgeIconSize = 26,
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Strata = "MEDIUM",
            Position = DefaultPosition(0, -375),
            Colors = {
                Vigor = { 1, 0, 0.549, 1 },
                VigorThrill = { 0.2, 0.8, 0.2, 1 },
                SecondWind = { 0.565, 0.953, 0.953, 1 },
            },
        },

        KickTracker = {
            Enabled = false,
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(-650, 105),
            -- Healer position override
            UseHealerPosition = true,
            HealerPosition = DefaultPosition(-650, 65),
            HealerAnchorFrameType = "UIPARENT",
            HealerParentFrame = "UIParent",
            HealerStrata = "MEDIUM",
            -- Bar appearance
            BarWidth = 209,
            BarHeight = 27,
            BarSpacing = 1,
            StatusBarTexture = "KitnUI",
            GrowthDirection = "UP",
            IconSide = "LEFT",
            IconSize = 20,
            ShowIcon = true,
            -- Bar colors
            ColorMode = "dark",             -- "class" = class-colored bars + white names, "dark" = dark bars + class-colored names
            CoolingColor = { 0.8, 0.2, 0.2, 1 },
            ReadyColor = { 0.2, 0.8, 0.2, 1 },
            BackgroundColor = { 0.031, 0.031, 0.031, 0.80 },  -- #080808 A:80
            ClassColorCooling = true,       -- true = keep class color while on CD (ExWind style)
            -- Text
            ShowName = true,
            ShowTimer = true,
            FontSize = 14,
            FontOutline = "OUTLINE",
            -- Ready state
            ShowReadyText = true,
            ReadyText = "Ready",
            -- Sort priorities (1=first, 3=last)
            SortTankPriority = 1,
            SortHealerPriority = 2,
            SortDPSPriority = 3,
            -- Bars and names
            ShowBars = true,
            UseNicknames = true,
            -- Nameplate icons
            PlateIcons = true,
            PlatePremark = true,            -- icons on the mobs teammates' announced markers sit on
            PlateIconStyle = "kick",        -- "kick" | "spec" | "class"
            PlateClassBorder = true,
            PlateSide = "LEFT",             -- "LEFT" | "RIGHT" | "TOP" | "BOTTOM"
            PlateIconSize = 30,
            PlateBarGap = 4,                -- pixels from the nameplate to the first icon
            PlateSpacing = 1,               -- pixels between icons
            PlateAboveOverlap = true,
            PlateOffsetX = 0,
            PlateOffsetY = 0,
            PlateShowTimer = true,
            PlateTimerSize = 13,
            PlateFontFace = nil,            -- nil: the global font
            PlateFontOutline = "OUTLINE",
            PlateSwipe = true,
            -- Show In
            OnlyInDungeons = true,
        },

        CCTracker = {
            Enabled = false,
            Source = "ANYONE",
            EveryCC = false,
            -- Overrides and added ids only: the shipped list lives in code, so
            -- an untouched profile stores nothing here.
            Groups = {},
            CustomIDs = {},
            IconSize = 40,
            RowSpacing = 2,
            ShownRows = 5,
            GrowDirection = "DOWN",
            Strata = "MEDIUM",
            TimerFontFace = nil,
            TimerFontSize = 20,
            TimerFontOutline = "OUTLINE",
            TimerTextColor = { 1, 1, 1, 1 },
            DecimalThreshold = 0,
            ShowTimer = true,
            NameEnabled = true,
            NameColor = { 1, 1, 1, 1 },
            NameFontSize = 14,
            NameWidth = 150,
            FontFace = nil,
            FontSize = 12,
            FontOutline = "OUTLINE",
            Swipe = false,
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = { AnchorFrom = "TOPLEFT", AnchorTo = "LEFT", XOffset = 0, YOffset = 59 },
        },

        PartyStops = {
            Enabled = false,
            IncludeSelf = true,
            OnlyInParty = true,
            OnlyInDungeons = false,
            -- Switched-off stops only. The tracked order is saved once the
            -- Spells card moves a stop: an array here would refill on load.
            SpellOff = {},
            IconSize = 38,
            Spacing = 1,
            Grow = "RIGHT",
            ShowText = true,
            TextSize = 14,
            IconsPerRow = 8,
            ShowNames = true,
            NameSize = 10,
            NameLength = 4,
            FontFace = nil,
            FontOutline = "OUTLINE",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Strata = "MEDIUM",
            Position = { AnchorFrom = "TOPLEFT", AnchorTo = "CENTER", XOffset = -179, YOffset = -131 },
        },

        StanceText = {
            Enabled = false,
            IconSize = 44,
            Alpha = 1,
            BorderColor = { 0, 0, 0, 1 },

            -- Caption above the icon. TextWrong replaces it for specs using
            -- Show Current Form, where the icon is the form being held.
            ShowText = true,
            Text = "MISSING",
            TextWrong = "WRONG",
            TextColor = { 1, 0.3, 0.3, 1 },
            FontSize = 14,
            FontOutline = "OUTLINE",

            -- Warrior defaults to Reverse Icon (show the stance you ARE in)
            -- because "wrong stance" is the useful signal there; the others
            -- show what you are missing. Paladin auras are off by default --
            -- plenty of people run whichever they like.
            ["71Enabled"] = true,  ["71ReverseIcon"] = true,
            ["72Enabled"] = true,  ["72ReverseIcon"] = true,
            ["73Enabled"] = false, ["73ReverseIcon"] = false,
            ["65Enabled"] = false, ["66Enabled"] = false, ["70Enabled"] = false,
            ["102Enabled"] = true, ["103Enabled"] = true, ["104Enabled"] = true,
            ["258Enabled"] = true,
            ["1473Enabled"] = true,

            AttachToCombatTexts = false,

            Strata = "HIGH",
            anchorFrameType = "PLAYERFRAME",
            ParentFrame = "UIParent",
            Position = { AnchorFrom = "LEFT", AnchorTo = "LEFT", XOffset = 3, YOffset = 0 },
        },

        HuntersMark = {
            Enabled = false,
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, 120),
            FontSize = 16,
            FontOutline = "OUTLINE",
            Color = { 1, 0.82, 0, 1 },
            AttachToCombatTexts = false,
            AttachOwnFontSize = false,
        },

        HavocTracker = {
            Enabled = false,
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            FontFace = nil,
            FontOutline = "OUTLINE",
            WarningText = "Havoc Target",
            WarningColor = { 1, 0.1, 0.1, 1 },
            WarningFontSize = 24,
            AttachToCombatTexts = false,
            AttachOwnFontSize = false,
            -- The keys here are AnchorFrom/AnchorTo/XOffset/YOffset. Any other
            -- spelling falls back to CENTER/CENTER/0/0 without an error.
            WarningPosition = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = 0, YOffset = 180 },
        },

        ShamanProcCooldowns = {
            Enabled = false,
            TrackNaturesGuardian = true,
            TrackThunderousPaws = true,
            DisplayMode = "TEXT", -- TEXT | ICONS
            ShowWhenReady = false,
            HideOutOfCombat = false,
            SoundEnabled = false,
            Sound = "None",
            AttachToCombatTexts = false,
            AttachOwnFontSize = false,

            IconSize = 44,
            IconSpacing = 2,
            IconGrowDirection = "RIGHT",
            DecimalThreshold = 5, -- seconds; below this the icon countdown shows one decimal
            TimerFontSize = 18,

            FontSize = 16,
            FontOutline = "OUTLINE",
            Spacing = 2,
            GrowDirection = "DOWN",
            TextColor = { 1, 1, 1, 1 },
            TimerColor = { 1, 0.82, 0, 1 },
            SeparatorColor = { 0.5, 0.5, 0.5, 1 },
            ReadyColor = { 0.25, 0.82, 0.42, 1 },
            Separator = "-",

            -- UIPARENT resolves to UIParent, where profiles without these keys
            -- already sit.
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -220),
        },

        SpellReflect = {
            Enabled = false,
            DisplayMode = "TEXT", -- ICON | TEXT
            Lead = 5, -- seconds before the cast start the cue appears
            IconSize = 56,
            FontSize = 26, -- icon mode count
            TextSize = 30, -- text mode big line
            FontOutline = "OUTLINE",
            ShowSpellName = true,
            NameFontSize = 16,
            ShowNameIcons = true,
            TextColor = { 1, 1, 1, 1 },
            GoColor = { 0.25, 1, 0.35, 1 },
            Glow = true,
            GlowColor = { 0.25, 1, 0.35, 1 },
            ReadySound = "Spell Reflect",
            NotReadySound = "No Reflect",
            PressSoundEnabled = true,
            -- A BigWigs sound, not one this addon ships: without BigWigs it
            -- never plays.
            PressSoundName = "BigWigs: Info",
            Modes = {}, -- spell id -> ALWAYS | READY | OFF, only where it differs
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, 275),
        },

        Executioner = {
            Enabled = false,
            DisplayMode = "PIPS", -- BARS | PIPS | ICON | CUE_ONLY
            -- Shared by every mode.
            ShowHidden = true,
            ShowSeconds = true,

            ShowLabels = true,
            GrowDirection = "DOWN",
            Spacing = 2,
            BarWidth = 180,
            BarHeight = 14,

            ShowStackCount = true,
            PipWidth = 35,
            PipHeight = 18,
            PipSpacing = 1,
            HiddenMarkWidth = 33,
            HiddenMarkHeight = 15,
            StackCountSize = 26,
            ShowHiddenLabel = true,

            IconSize = 46,
            IconSwipe = true,
            IconReverse = false,

            FontSize = 14,
            FontOutline = "OUTLINE",
            StackColor = { 0.94, 0.62, 0.15, 1 },
            HiddenColor = { 0.89, 0.29, 0.29, 1 },

            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = { AnchorFrom = "TOP", AnchorTo = "CENTER", XOffset = 40, YOffset = -385 },

            Cue = {
                Enabled = true,
                WaitSuddenDeath = true,
                Size = 44,
                ShowText = true,
                TextColor = { 1, 0.82, 0.2, 1 },
                GlowEnabled = true,
                GlowColor = { 1, 0.82, 0.2, 1 },
                GlowLines = 8,
                GlowLength = 8,
                GlowFrequency = 0.25,
                GlowThickness = 2,
                Sound = "Cancel",
                anchorFrameType = "UIPARENT",
                ParentFrame = "UIParent",
                Position = DefaultPosition(-184, -13),
            },
        },

        ImminentDemise = {
            Enabled = false,
            DisplayMode = "TEXT", -- ICON | PIPS | TEXT
            HideAtZero = false,

            IconSize = 40,
            CountPosition = "CENTER",
            CountX = 0,
            CountY = 0,

            PipWidth = 34,
            PipHeight = 18,
            PipSpacing = 3,
            ShowCount = true,

            AttachToCDM = true,
            IconPosition = "CENTER",
            IconX = 0,
            IconY = 0,

            FontSize = 20,
            FontOutline = "OUTLINE",
            Color0 = { 0.6, 0.6, 0.6, 1 },
            Color1 = { 1, 1, 1, 1 },
            Color2 = { 1, 0.82, 0.2, 1 },

            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -100),
        },

        DoTTracker = {
            Enabled = false,
            OnlyInCombat = true,
            OnlyEnemiesInCombat = true,
            ShowInDungeons = true,
            ShowInDelves = true,
            ShowInRaids = true,
            ShowInOpenWorld = true,
            ShowInPvP = true,
            OnlyEnemiesFightingGroup = true,
            MaxEnemies = 20,
            IconSize = 40,
            Spacing = 1,
            ShowIcon = true,
            GrowDirection = "DOWN",
            CountPosition = "RIGHT",
            CountX = 0,
            CountY = 0,
            CountFormat = "FRACTION",
            FontFace = nil,
            FontSize = 18,
            FontOutline = "OUTLINE",
            SomeColor = { 1, 1, 1, 1 },
            AllColor = { 0.35, 1, 0.35, 1 },
            DoTColors = true,
            FullCoverageColor = true,
            TimerEnabled = false,
            TimerFontSize = 18,
            TimerColor = { 1, 1, 1, 1 },
            TimerX = 0,
            TimerY = 0,
            AttachToCDM = false,
            IconPosition = "ABOVE",
            IconX = 0,
            IconY = 2,
            GlowEnabled = false,
            GlowType = "ants",
            GlowColor = { 1, 0.76, 0.1, 1 },
            GlowLines = 8,
            GlowFrequency = 0.25,
            GlowThickness = 2,
            GlowPulse = true,
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(-217, -4),
            -- On/off and color overrides and added DoTs, keyed "specID:spellID".
            -- The shipped list lives in code, so an untouched profile stores
            -- nothing here.
            Spells = {},
        },

        AlterTime = {
            Enabled = false,
            AttachTo = "ICON",
            IconPosition = "ABOVE",
            IconX = 0,
            IconY = 2,
            FontFace = nil,
            FontSize = 16,
            FontOutline = "OUTLINE",
            ColorMode = "class",
            Color = { 0.25, 0.78, 0.92, 1 },
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, -180),
        },

        PotionReady = {
            Enabled = false,
            InstanceOnly = true,
            CombatOnly = false,
            DisableOnHealer = false,
            Text = "Potion Ready",
            FontSize = 20,
            AttachToCombatTexts = false,
            AttachOwnFontSize = false,
            FontOutline = "OUTLINE",
            ColorMode = "theme",
            Color = { 0, 1, 0, 1 },
            Strata = "MEDIUM",
            anchorFrameType = "SELECTFRAME",
            ParentFrame = "UtilityCooldownViewer",
            Position = { AnchorFrom = "TOP", AnchorTo = "BOTTOM", XOffset = 0, YOffset = 5 },
            DisplayMode = "text",
            IconWidth = 40,
            IconHeight = 40,
            ShowCount = true,
            CountSize = 12,
            ShowCooldown = true,
            OnlyWhileReady = false,
            ReckStat = {
                Enabled = false,
                ShowPrefix = true,
                Prefix = "Reck:",
                PrefixColor = { 1, 1, 1, 1 },
                Colors = {},  -- nil per stat = the Secondary Stats hue
                Position = "ABOVE",
                FontSize = 14,
                EnabledSpecs = {},  -- nil/missing = ON, false = OFF (per global spec ID)
            },
        },

        WorldMarkerCycler = {
            Enabled = false,
            PlaceKey = "",
            PlaceModifier = "",
            ClearKey = "",
            ClearModifier = "",
            OrderList = { 1, 2, 3, 4, 5, 6, 7, 8 },
        },

        FocusMarker = {
            Enabled = false,
            SelectedMarker = "Star",
            MacroName = "!FocusMarker",
            MacroIcon = 1033497,
            MacroConditionals = "",
            MarkOnly = false,
            NoRaid = false,
            NoToggle = true,
            NoOverwrite = true,
            AnnounceReadyCheck = true,

            MarkerFromClass = true,
            -- Keyed by the class token UnitClass returns. A saved entry that
            -- differs from its default here is the player's override.
            ClassMarkers = {
                DEATHKNIGHT = "Cross",
                DEMONHUNTER = "Diamond",
                DRUID = "Circle",
                EVOKER = "Triangle",
                HUNTER = "Triangle",
                MAGE = "Moon",
                MONK = "Triangle",
                PALADIN = "Diamond",
                PRIEST = "Skull",
                ROGUE = "Star",
                SHAMAN = "Square",
                WARLOCK = "Diamond",
                WARRIOR = "Cross",
            },

            KickMacroEnabled = false,
            KickMouseover = false,
            KickTargetFallback = true,
            KickStopCasting = false,
            KickMarkFocus = false,
        },

        KeystoneHelper = {
            -- No GUI control, deliberately: the page is a container and each
            -- feature tab owns its own switch. The container therefore stays
            -- enabled so those switches remain reachable -- the module is
            -- silent while all three features are off, which is how it ships.
            Enabled = true,

            -- Feature toggles. These are the module's real off switches.
            ResetEnabled = false,
            ResetMessage = "Instance reset!",
            RerollEnabled = false,
            YourKeyEnabled = false,

            -- One look, one position and one glow for both reminders: they
            -- never show at the same time.
            Size = 64,
            FontOutline = "OUTLINE",
            FontSize = 36,
            FontColor = { 1, 1, 1, 1 },
            FontColorKey = { 1, 1, 1, 1 },
            Strata = "MEDIUM",
            AnchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, 165),

            GlowEnabled = true,
            GlowColor = { 0, 1, 0, 1 },
            GlowLines = 5,
            GlowFrequency = 0.25,
            GlowLength = 10,
            GlowThickness = 2,
        },

        -- Mythic+ filter pane docked to the right of the Group Finder,
        -- with this week's affixes and a weekly-runs footer. On screen only
        -- while the Mythic+ search is.
        -- Ships DISABLED: it takes over Blizzard's own Group Finder filter
        -- while enabled, so it is opt-in.
        --
        -- The live filter keys below are SESSION state, not preferences: the
        -- module overwrites each of them on every OnEnable (login, reload and
        -- toggle) by design -- filters are meant to start clean each session.
        -- Do not "fix" the values here by deleting the reset; the reset is
        -- the behavior.
        --
        -- SortBy and SortDescending are DEAD -- nothing reads them. They stay
        -- so a saved profile carrying them is still a valid shape.
        GroupFinderPanel = {
            Enabled        = false,
            DungeonFilter  = {},        -- [activityGroupID] = true
            PartyFit       = false,     -- shown as "Role Opening"
            HasTank        = false,
            HasHealer      = false,
            MinScore       = 0,         -- floor on the leader's overall M+ rating
            SortBy         = "DEFAULT",
            SortDescending = true,
        },

        -- Quick Create: a row of season-dungeon buttons on the Group Finder
        -- Entry Creation form. One click lists a group for that dungeon.
        -- Ships DISABLED: it modifies a Blizzard form's layout, so it is opt-in.
        LFGQuickCreate = {
            Enabled          = false,
            QuickCreate      = true,
            DefaultPlaystyle = 1,
            DoubleClickStart = true,
        },

        -- Popup with a one-click dungeon teleport when you join a Group
        -- Finder group or a party member teleports. Hides on entering the
        -- dungeon, leaving the group, or entering combat.
        LFGReminder = {
            Enabled        = false,
            Scale          = 1.05,
            ShowDisable    = true,
            ShowRole       = true,
            PartyTeleports = true,
        },

        PIMacroBuilder = {
            Enabled = false,
            MacroName = "PI",
            MacroIcon = 135939,
            Trinket1 = true,
            Trinket2 = false,
            VampiricEmbrace = true,
            Racial = "Ancestral Call",
            Potion = "item:241309",
            FleetingPotion = "",
            Custom = "",
            Target = "",
        },

        PIAssist = {
            Enabled = false,
            HealersOnly = true,
            OnlyWhenPIReady = true,
            Grace = 0,
            GlowEnabled = true,
            GlowType = "border",
            GlowColor = { 1, 0.85, 0.25, 1 },
            GlowThickness = 2,
            GlowLines = 8,
            GlowFrequency = 0.25,
            GlowPulse = true,
            SoundEnabled = false,
            SoundName = "None",
            -- Burst buffs, one per major damage cooldown. Seeded rows carry
            -- default = true so the card lets them be switched off but not
            -- deleted.
            Allowlist = {
                -- Death Knight
                [1249658] = { enabled = true, default = true },
                [152279]  = { enabled = true, default = true },
                [42650]   = { enabled = true, default = true },
                -- Demon Hunter
                [191427]  = { enabled = true, default = true },
                [187827]  = { enabled = true, default = true },
                [321067]  = { enabled = true, default = true },
                [321068]  = { enabled = true, default = true },
                [162264]  = { enabled = true, default = true },
                [471306]  = { enabled = true, default = true },
                [1217605] = { enabled = true, default = true },
                [473671]  = { enabled = true, default = true },
                [1217607] = { enabled = true, default = true },
                -- Druid
                [194223]  = { enabled = true, default = true },
                [106951]  = { enabled = true, default = true },
                [50334]   = { enabled = true, default = true },
                [102560]  = { enabled = true, default = true },
                -- Evoker
                [403631]  = { enabled = true, default = true },
                [375087]  = { enabled = true, default = true },
                -- Hunter
                [186254]  = { enabled = true, default = true },
                [1235388] = { enabled = true, default = true },
                [1285912] = { enabled = true, default = true },
                [19574]   = { enabled = true, default = true },
                [288613]  = { enabled = true, default = true },
                -- Mage
                [190319]  = { enabled = true, default = true },
                [365350]  = { enabled = true, default = true },
                [365362]  = { enabled = true, default = true },
                -- Monk
                [1249625] = { enabled = true, default = true },
                -- Paladin
                [31884]   = { enabled = true, default = true },
                -- Rogue
                [13750]   = { enabled = true, default = true },
                [121471]  = { enabled = true, default = true },
                -- Shaman
                [114050]  = { enabled = true, default = true },
                [114051]  = { enabled = true, default = true },
                [114052]  = { enabled = true, default = true },
                [1219480] = { enabled = true, default = true },
                -- Warlock
                [265273]  = { enabled = true, default = true },
                -- Warrior
                [107574]  = { enabled = true, default = true },
                [1719]    = { enabled = true, default = true },
            },
        },

        SlashCommands = {
            CDMEnabled = true,
            RLEnabled = true,
            WAEnabled = true,
        },

        Recuperate = {
            Enabled = false,
            LoadInRaid = true,
            LoadInParty = false,
            Size = 40,
            anchorFrameType = "PLAYERFRAME",
            ParentFrame = "UIParent",
            Strata = "MEDIUM",
            Position = { AnchorFrom = "RIGHT", AnchorTo = "RIGHT", XOffset = -36, YOffset = 0 },
        },

        GreatVaultAlert = {
            Enabled = false,
            PlaySound = true,
            SoundFile = "None",
            SoundChannel = "Master",
            ShowChatMessage = true,
            FontSize = 32,
            FontOutline = "OUTLINE",
            AlertDuration = 4,
            Strata = "HIGH",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, 200),
            CoverEnabled = true,
            CoverBadLoot = true,
            CoverFlavor = true,
            CoverChatRecap = false,
            CoverSound = "Blizzard - Epic Loot",
        },

        WaypointPin = {
            Enabled = false,
            ShowInInstances = false,
            InCombat = "fade",
            FollowQuests = true,
            FollowMapPins = true,
            FollowCorpse = true,
            FollowOther = true,
            FollowRestedXP = true,
            FollowTomTom = true,
            TrackOnMapClose = true,
            HideGameMarker = true,
            NavBar = true,
            BoxStyle = "ribbon",
            Objectives = "near",
            Shape = "hex",
            PinSize = 1,
            ShowCard = true,
            ShowTime = true,
            GroundLine = true,
            TripLine = true,
            DownArrows = false,
            FadeNear = 40,
            ArrivalDistance = 5,
            FontOutline = "OUTLINE",
            ColorMode = "theme",
            Color = { 1, 0, 0.549, 1 },
            CardAlpha = 0.85,
            ArrivalSound = "None",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Strata = "MEDIUM",
            Position = {
                AnchorFrom = "TOP",
                AnchorTo = "TOP",
                XOffset = 0,
                YOffset = -70,
            },
        },

        -- Sized from its own text, so this center anchor moves both edges by
        -- half of every width change. Accepted in exchange for the placement.
        SecondaryStats = {
            Enabled = false,
            EnabledSpecs = {},  -- nil/missing = ON, false = OFF (per global spec ID)
            Stats = {
                crit      = { Shown = true,  ValueMode = "percent" },
                haste     = { Shown = true,  ValueMode = "percent" },
                mastery   = { Shown = true,  ValueMode = "percent" },
                vers      = { Shown = true,  ValueMode = "percent" },
                leech     = { Shown = false, ValueMode = "percent" },
                avoidance = { Shown = false, ValueMode = "percent" },
                speed     = { Shown = false, ValueMode = "percent" },
            },
            Order = { "crit", "haste", "mastery", "vers", "leech", "avoidance", "speed" },
            Decimals = 2,
            Separator = ":",
            TextDirection = "LEFT",
            LabelStyle = "full",
            CustomLabels = {},
            ColorMode = "palette",
            CustomColor = { 1, 1, 1 },
            TertiaryColorMode = "class",
            TertiaryColor = { 1, 1, 1 },
            ColoredValues = false,
            Scale = 1.0,
            RowGap = 3,
            FontFace = KE.FONT,
            FontSize = 18,
            FontOutline = "OUTLINE",
            FontShadow = DefaultFontShadow(),
            Strata = "LOW",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = {
                AnchorFrom = "CENTER",
                AnchorTo = "BOTTOM",
                XOffset = -608,
                YOffset = 45,
            },
        },

        -- OFF by default: with it off the vehicle exit button's position is
        -- never touched, and whichever owner claims it keeps it.
        VehicleExit = {
            Enabled = false,
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, 150),
        },

        VantusRune = {
            Enabled = false,
            ShowChatMessages = true,
            ConfirmationTimeout = 15,
        },

        CharacterPanel = {
            -- Master
            Enabled                  = false,

            -- Warning text (KE-original, preserved)
            ShowEnchants             = true,
            ShowMissingGems          = true,
            HideCharacterBackground  = false,

            -- Widen the character window so slot text clears the model
            WiderFrame               = false,

            -- Decimal item level (ElvUI-gated)
            DecimalItemLevel         = true,

            -- Character text features (ElvUI-gated)
            ShowRaceText             = true,
            ShowFactionOnLevel       = true,

            -- Slot borders tinted by item rarity (KE skinning only; ElvUI paints its own)
            SlotQualityBorders       = true,

            -- Item track indicators (no ElvUI conflict)
            TrackIndicatorsEnabled   = true,
            ShowUpgradeProgress      = true,
            TrackLetterSize          = 14,

            -- Gem socket helper (no ElvUI conflict)
            SocketHelperEnabled      = true,
            SocketButtonSize         = 24,
            SocketButtonSpacing      = 1,
            ShowOnlyEmptySockets     = false,
            -- Enchant helper shares the socket bar, so it needs both flags on
            EnchantHelperEnabled     = true,

            -- Per-slot detail overlays (no ElvUI conflict)
            -- Inspect-side overlays (own toggle; the module is a separate AceModule)
            InspectPanelEnabled  = true,
            -- Talent panel beside the inspect window (retail, own module)
            InspectTalentsEnabled    = true,
            InspectTalentsAutoOpen   = true,
            InspectTalentsShowStats  = true,
            InspectTalentsCompare    = true,
            InspectTalentsNodeSize   = 26,
            ShowSlotItemLevel    = true,
            ShowEnchantNames     = true,
            -- short = abbreviated stats, verbose = stats spelled out, full = the tooltip's own text
            EnchantNameStyle     = "short",
            -- Crafted enchants carry a tier the tooltip shows only as an icon
            ShowEnchantRank      = false,
            ShowSlotGems         = true,
            SlotInfoFontSize     = 15,

            -- Shared font outline (warnings + character panel text)
            FontOutline              = "OUTLINE",

            -- Warning text size (independent)
            FontSize                 = 14,

            -- Character panel text sizes (ElvUI-gated)
            LevelTextSize            = 13,
            NameTextSize             = 14,
            StatsFontSize            = 13,
            CategoryFontSize         = 13,
            IlvlValueSize            = 18,
        },

        -- Map scale. Extracted from the removed WorldMap module. Not a CVar:
        -- this is WorldMapFrame:SetScale(). Its own module (not a lodger in
        -- Automation) so it keeps an independent enable state.
        MapScale = {
            Enabled = false,
            Scale = 1.2,
            -- 1 is Blizzard's true fullscreen. Below it the map keeps the
            -- maximized layout but draws smaller, which needs the blackout
            -- frame cleared or the result is letterboxing.
            MaximizedScale = 1,
        },

        -- Blizzard panel scaling. The category keys matter only while Enabled
        -- is on.
        PanelScale = {
            Enabled = false,
            Scale = 1,
            CoreEnabled = true,
            CoreOverride = false,
            CoreScale = 1,
            ServicesEnabled = true,
            ServicesOverride = false,
            ServicesScale = 1,
            HousingEnabled = true,
            HousingOverride = false,
            HousingScale = 1,
            LegacyEnabled = true,
            LegacyOverride = false,
            LegacyScale = 1,
        },

        SpellAlerts = {
            Enabled = false,
            EnabledSpecs = {},  -- nil/missing = ON, false = OFF (per global spec ID)
        },

        WorldHighlights = {
            Enabled = false,
            Show = {
                herb = true, ore = true, quest = true, chest = true,
                corpse = true, giver = true, bobber = true,
            },
            Effect = {
                herb = "sparkles", ore = "sparkles", quest = "sparkles", chest = "sparkles",
                corpse = "sparkles", giver = "sparkles", bobber = "sparkles",
            },
            HideGiverBar = false,
            KeepQuestSparkle = true,
            Size = 100,
            Brightness = 100,
            ShowLine = true,
            HideLocked = false,
            LookFor = "2",  -- SoftTargetInteractArc: 0 straight ahead, 1 in front, 2 all around
            EffectHeight = 0,
            PlaySound = false,
            SoundFile = "None",
        },

        ReadyCheckConsumables = {
            Enabled = false,
            -- Position override (default is auto-anchor to ReadyCheckListenerFrame)
            PositionMode = "auto",  -- "auto" or "custom"
            SelfPoint = "BOTTOM",
            AnchorFrame = "UIParent",
            AnchorPoint = "CENTER",
            XOffset = 0,
            YOffset = 100,

            -- Per-category toggles
            ShowFood = true,
            ShowFlask = true,
            ShowWeaponOil = true,    -- main-hand weapon enhancement (slot 16: oil/stone/ammo)
            ShowOffHandOil = true,   -- off-hand weapon enhancement (slot 17)
            ShowAugmentRune = true,
            ShowElixir = true,       -- Forever: the Elixir icon in the rune's place
            ShowHealthstone = true,
            ShowClassItem = true,    -- Warlock: Soulstone; hidden for other classes

            -- Runtime memory (persisted): the last enhancement item seen active
            -- on each hand, so the click keeps offering it. One key per hand.
            LastWeaponEnchantItemMH = nil,
            LastWeaponEnchantItemOH = nil,

            -- Runtime memory (persisted): the stat of the last flask buff seen
            -- ("mastery" / "haste" / "crit" / "vers"). UpdateFlask records it; the
            -- click prefers that stat when the bag holds flasks of several.
            LastFlaskStat = nil,

            -- Forever memory (persisted): the last flask and elixir buff seen,
            -- the Shaman main hand's last imbue (its first rank's spell id) and
            -- each Rogue hand's last poison item. Retail never reads them.
            LastFlaskBuff = nil,
            LastElixirBuff = nil,
            LastImbueMH = nil,
            LastPoisonMH = nil,
            LastPoisonOH = nil,

            -- Behavior
            HideForStarter      = false,  -- suppress if you initiated the ready check
            HidePreviewMock     = true,  -- hide the fake Ready Check popup in the GUI preview
            CauldronFlasksOnly  = false,  -- click button only offers Fleeting (raid cauldron) flasks
            UnlimitedRunesOnly  = false,  -- click button only offers unlimited runes (DF/TWW)
            LowDurationWarning  = true,   -- tint the timer and glow the slot when a buff runs low
            LowDurationMinutes  = 10,     -- the warning threshold, strictly under
            ClassChecks         = true,   -- Shaman imbues and shield, Paladin Lightsmith rite; replaces the oil on the hands they own
            ShowTooltips        = true,   -- item or spell tooltip on hover over a click-enabled slot
            ShowTimerBar        = true,   -- countdown bar under the ready check popup

            -- Visuals
            IconSize = 46,
            IconSpacing = 1,

            -- Font settings (for duration text above icons)
            FontSize = 13,
            FontOutline = "OUTLINE",

            -- Colors
            -- HeartyFoodColor: tints the food slot's duration text when the active
            -- food buff persists through death (a raid-group convention indicator).
            -- DurationColor: base color for duration + count text on all slots.
            -- LowDurationColor: the timer text and glow under the warning threshold.
            HeartyFoodColor = { 0.2, 1.0, 0.2, 1.0 },
            DurationColor  = { 1.0, 1.0, 1.0, 1.0 },
            LowDurationColor = { 1.0, 0.3, 0.3, 1.0 },
        },

        AuraExternals = {
            Enabled           = false,
            ShowCasterName    = true,
            -- No CasterFontSize default: unset follows FontSize, so a changed
            -- Count Size still sizes the name until the player sets one.
            HideOwnCasterName = true,
            CasterClassColor  = true,
            CasterNameColor   = { 1, 1, 1, 1 },
            CasterShowRealm   = false,
            CasterWidth       = 0, -- 0 follows IconSize
            CasterPosition    = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = 0, YOffset = -16 },
            ShowBigDefensives = false,
            HideSelfCast      = false,
            Strata            = "MEDIUM",
            anchorFrameType   = "PLAYERFRAME",
            ParentFrame       = "UIParent",
            Position          = { AnchorFrom = "BOTTOMRIGHT", AnchorTo = "TOPRIGHT", XOffset = 0, YOffset = 79 },
            IconSize          = 52,
            IconSpacing       = 1,
            IconsPerRow       = 3,
            MaxRows           = 2,
            Swipe             = false,
            Reverse           = true,
            -- Seeded rows carry default = true, which makes them undeletable
            -- in the GUI and lets the restore buttons tell a shipped row from
            -- one the user typed in. Any row may still be switched off.
            Allowlist = {
                [33206]  = { enabled = true, default = true },
                [47788]  = { enabled = true, default = true },
                [255312] = { enabled = true, default = true },
                [197268] = { enabled = true, default = true },
                [1022]   = { enabled = true, default = true },
                [6940]   = { enabled = true, default = true },
                [204018] = { enabled = true, default = true },
                [102342] = { enabled = true, default = true },
                [116849] = { enabled = true, default = true },
                [357170] = { enabled = true, default = true },
                [3411]   = { enabled = true, default = true },
                [147833] = { enabled = true, default = true },
                [223658] = { enabled = true, default = true },
                [53480]  = { enabled = true, default = true },

                -- Raid-wide cooldowns. The game flags none of these as an external
                -- defensive, so Blizzard Flagged switches every one of them off.
                [145629] = { enabled = true, default = true },
                [51052]  = { enabled = true, default = true },
                [209426] = { enabled = true, default = true },
                [196718] = { enabled = true, default = true },
                [740]    = { enabled = true, default = true },
                [157982] = { enabled = true, default = true },
                [1264623]= { enabled = true, default = true },
                [359816] = { enabled = true, default = true },
                [362361] = { enabled = true, default = true },
                [363534] = { enabled = true, default = true },
                [374227] = { enabled = true, default = true },
                [31821]  = { enabled = true, default = true },
                [317929] = { enabled = true, default = true },
                [64843]  = { enabled = true, default = true },
                [64844]  = { enabled = true, default = true },
                [81782]  = { enabled = true, default = true },
                [62618]  = { enabled = true, default = true },
                [325174] = { enabled = true, default = true },
                [98008]  = { enabled = true, default = true },
                [97463]  = { enabled = true, default = true },
                [97462]  = { enabled = true, default = true },

                -- Support buffs someone else casts on you rather than
                -- defensives, so the game flags none of them.
                [29166]  = { enabled = true, default = true },
                [10060]  = { enabled = true, default = true },
                [406732] = { enabled = true, default = true },
            },
            GrowHorizontal    = "LEFT",
            GrowVertical      = "UP",
            GlowEnabled       = true,
            GlowType          = "pixel",
            GlowColor         = { 0, 1, 0, 1 },
            -- Four of the keys below are retained but unread -- GlowLength,
            -- GlowBorder, GlowScale and GlowStartAnim -- so a profile saved by
            -- an older version still loads cleanly. GlowLines and GlowThickness
            -- became live again with the pixel style; GlowFrequency and
            -- GlowDuration were never dead.
            GlowLines         = 5,
            GlowFrequency     = 0.35,
            GlowLength        = 10,
            GlowThickness     = 2,
            GlowBorder        = false,
            GlowScale         = 1.0,
            GlowStartAnim     = true,
            GlowDuration      = 1.0,
            SoundEnabled      = true,
            -- A BigWigs sound, not one this addon ships. LibSharedMedia returns
            -- nothing for it without BigWigs installed, which reads as a sound
            -- switched on that never plays.
            SoundName         = "BigWigs: Info",
            FontSize          = 14,
            FontOutline       = "OUTLINE",
            TimerFontSize     = 18,
            DecimalThreshold  = 1, -- seconds; below this the timer shows one decimal (0 = off)
            TimerPosition     = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = 0, YOffset = 0 },
            StackPosition     = { AnchorFrom = "BOTTOMRIGHT", AnchorTo = "BOTTOMRIGHT", XOffset = -1, YOffset = 2 },
        },

        PartyBuffs = {
            Enabled           = false,
            -- The Party Frame Icons switch: off, nothing is built beside party
            -- frames; Potion bars, Raid Cooldowns and Skip bars still work.
            FrameIcons        = true,
            TrackExternal     = false,
            TrackBurst        = true,
            TrackPotion       = true,
            TrackTrinket      = true,
            ShowInKeys        = true,
            ShowInDungeons    = true,
            ShowInDelves      = true,
            ShowInWorld       = true,
            ShowInArenas      = true,
            IconSize          = 36,
            IconSpacing       = 1,
            MaxPerMember      = 4,
            MaxCooldownIcons  = 6,
            IncludeSelf       = false,
            ShowRacials       = true,
            Side              = "LEFT",
            XOffset           = 0,
            YOffset           = 0,
            IconsPerRow       = 14,
            -- No Grow default: each side keeps its first layout
            -- (PartyBuffsRules.LAYOUTS), and an unset HealerGrow reads Grow.
            -- Side and offsets have no Healer* default: turning this
            -- on copies them from above, so they do not move until edited.
            -- Icons per row and icon size have healer defaults of their own.
            HealerIconsPerRow = 3,
            HealerIconSize    = 32,
            UseHealerPlacement = false,
            Swipe             = false,
            CategoryColors    = false,
            ColorExternal     = { 0.949, 0.757, 0.306, 1 },
            ColorBigDefensive = { 0.310, 0.639, 1, 1 },
            ColorBurst        = { 1, 0.353, 0.353, 1 },
            ColorPotion       = { 0.333, 0.820, 0.478, 1 },
            ColorTrinket      = { 0.718, 0.482, 1, 1 },
            FontSize          = 10,
            FontOutline       = "OUTLINE",
            ShowTimer         = true,
            TimerFontSize     = 14,
            DecimalThreshold  = 1, -- seconds; below this the timer shows one decimal (0 = off)
            ShowCooldownText  = true,
            -- Glow While Active: a cooldown icon glows while its buff is up,
            -- and the external, potion and trinket buff icons glow while shown.
            GlowEnabled       = true,
            GlowType          = "border",
            GlowColor         = { 1, 0.976, 0.122, 1 }, -- #FFF91F
            GlowLines         = 8,
            GlowFrequency     = 0.5,
            GlowThickness     = 2,
            GlowPulse         = true,
            -- Keyed "<specID>:<castID>"; a racial "race:<castID>", a
            -- healer's external "healer:<specID>:<castID>" and a Raid
            -- Cooldowns box row "box:<castID>". CooldownOrder holds a cast
            -- list per spec. The Raid Cooldowns icon order, HealerExtOrder,
            -- is saved once its Spells card moves an icon: an array here
            -- would refill on load.
            CooldownOff       = {},
            CooldownOrder     = {},
            -- Potion bars (Potions tab). They read ListPotions, which the
            -- while-active potion icons read too. The position card writes
            -- PotionParentFrame, which has no default.
            PotionBars        = true,
            PotionIncludeSelf = true,
            PotionShowReady   = true,
            PotionGrowth      = "DOWN",
            PotionWidth       = 225,
            PotionHeight      = 23,
            PotionSpacing     = 0,
            PotionShowTimer   = true,
            PotionTextSize    = 14,
            PotionClassBars   = false,
            PotionClassNames  = true,
            PotionDarkMode    = false,
            PotionBarColor    = { 0.431, 0.682, 0.812, 1 }, -- #6EAECF
            -- #080808 at 80%, the Chat and Damage Meter backdrop color.
            PotionBgColor     = { 0.031, 0.031, 0.031, 0.80 },
            PotionPosition    = { AnchorFrom = "LEFT", AnchorTo = "LEFT", XOffset = 1, YOffset = 127 },
            PotionAnchorFrameType = "UIPARENT",
            PotionStrata      = "MEDIUM",
            -- Skip bars (Skips tab): Shroud of Concealment from the party's
            -- rogue, Mass Invisibility and the Invisibility Potion on the
            -- player. The position card writes SkipParentFrame, which has no
            -- default.
            SkipBars          = false,
            SkipShroud        = true,
            SkipMassInvis     = true,
            SkipPotion        = true,
            SkipShroudColor   = { 0.58, 0.36, 0.86, 1 },
            SkipMassInvisColor = { 0.25, 0.78, 0.92, 1 },
            SkipPotionColor   = { 0.42, 0.14, 0.66, 1 },
            SkipWidth         = 250,
            SkipHeight        = 27,
            SkipSpacing       = 0,
            SkipGrowth        = "UP",
            SkipTextSize      = 14,
            SkipShowIcon      = true,
            SkipShowName      = true,
            SkipShowTimer     = true,
            SkipPosition      = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = 0, YOffset = 100 },
            SkipAnchorFrameType = "UIPARENT",
            SkipStrata        = "MEDIUM",
            -- Raid Cooldowns box (Raid Cooldowns tab), attached to the top of
            -- Healer Mana. While Healer Mana's frame does not exist (off
            -- since login) the box takes HX.DEFAULT_POSITION on the screen.
            -- While this attachment is unchanged and HealerExtHealerManaBelow
            -- is on, a Default-position box stands at Healer Mana's Party
            -- position instead, with Healer Mana on and hanging under it.
            HealerExternals   = true,
            HealerExtIconSize = 38,
            HealerExtSpacing  = 1,
            HealerExtGrowth   = "RIGHT",
            HealerExtIconsPerRow = 4,
            HealerExtShowText = true,
            HealerExtTextSize = 14,
            HealerExtPosition = { AnchorFrom = "BOTTOMLEFT", AnchorTo = "TOPLEFT", XOffset = 0, YOffset = 1 },
            HealerExtAnchorFrameType = "SELECTFRAME",
            HealerExtParentFrame = "KitnEssentialsHealerMana",
            HealerExtStrata   = "MEDIUM",
            HealerExtAttachSide = "TOP",
            HealerExtHealerManaBelow = false,
            -- The position used in a healer spec while UseHealerExtPosition is
            -- on. It starts on the screen at HX.DEFAULT_POSITION, clear of the
            -- Healer Mana display a healer often has off.
            UseHealerExtPosition = false,
            HealerExtHealerPosition = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = -420, YOffset = 150 },
            HealerExtHealerAnchorFrameType = "UIPARENT",
            HealerExtHealerStrata = "MEDIUM",
            -- ListExternals is a row copy of the External Tracker list, made
            -- below this table.
            ListPotions = {
                [1236616] = { enabled = true, default = true }, -- Light's Potential
                [1236994] = { enabled = true, default = true }, -- Potion of Recklessness
                [1236998] = { enabled = true, default = true }, -- Draught of Rampant Abandon
                [1239479] = { enabled = true, default = true }, -- Potion of Devoured Dreams
                [1236551] = { enabled = true, default = true }, -- Void-Shrouded Tincture
                [1295132] = { enabled = true, default = true }, -- Liquid Luster
                [1295015] = { enabled = true, default = true }, -- Alluring Nostrum
            },
            -- One list for the current season. Kitn Defaults writes these rows
            -- back; a past season's row the player kept stays as their own.
            ListTrinkets = {
                [1295328] = { enabled = true, default = true, label = "S2: First Mate's Shellward" },
                [1295885] = { enabled = true, default = true, label = "S2: Hex Lord's Dooming Idol" },
                [1297761] = { enabled = true, default = true, label = "S2: Voracious Heart of Ula'tek" },
                [1293316] = { enabled = true, default = true, label = "S2: Vile Vial of Volatile Venom" },
                [1293326] = { enabled = true, default = true, label = "S2: Tattered Amani War Banner" },
                [1250587] = { enabled = true, default = true, label = "S2: Manaheart's Binding Flame" },
                [1250533] = { enabled = true, default = true, label = "S2: Freightrunner's Flask" },
                [1250557] = { enabled = true, default = true, label = "S2: Void Execution Mandate" },
                [383926]  = { enabled = true, default = true, label = "S2: Blazebinder's Hoof" },
                [271107]  = { enabled = true, default = true, label = "S2: Lustrous Golden Plumage" },
                [265946]  = { enabled = true, default = true, label = "S2: Mchimba's Ritual Bandages" },
                [1295275] = { enabled = true, default = true, label = "S2: Stormbound Emblem of Dazar" },
                [1250580] = { enabled = true, default = true, label = "S2: Seed of the Devouring Wild" },
                [1291894] = { enabled = true, default = true, label = "S2: Soulcoiler Ritual Vessel" },
                [1254339] = { enabled = true, default = true, label = "S2: Unstable Felheart Crystal" },
            },
        },

        AuraMovement = {
            Enabled = false,
            ShowCasterName = true,
            -- No CasterFontSize default: unset follows FontSize.
            HideOwnCasterName = true,
            CasterClassColor = true,
            CasterNameColor = { 1, 1, 1, 1 },
            CasterShowRealm = false,
            CasterWidth = 0, -- 0 follows IconSize
            CasterPosition = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = 0, YOffset = -14 },
            Strata = "MEDIUM",
            anchorFrameType = "PLAYERFRAME",
            ParentFrame = "UIParent",
            Position = { AnchorFrom = "RIGHT", AnchorTo = "LEFT", XOffset = -1, YOffset = 0 },
            IconSize = 45,
            IconSpacing = 1,
            IconsPerRow = 3,
            MaxRows = 1,
            Swipe = false,
            Reverse = true,
            Allowlist = {
                [130] = { enabled = true, default = true },
                [1044] = { enabled = true, default = true },
                [1784] = { enabled = false, default = true },
                [1850] = { enabled = true, default = true },
                [2645] = { enabled = true, default = true },
                [2983] = { enabled = true, default = true },
                [5215] = { enabled = true, default = true },
                [5384] = { enabled = true, default = true },
                [31230] = { enabled = false, default = true },
                [36554] = { enabled = true, default = true },
                [48265] = { enabled = true, default = true },
                [55342] = { enabled = false, default = true },
                [58875] = { enabled = true, default = true },
                [61684] = { enabled = true, default = true },
                [65081] = { enabled = true, default = true },
                [77761] = { enabled = true, default = true },
                [77764] = { enabled = true, default = true },
                [79206] = { enabled = false, default = true },
                [90328] = { enabled = true, default = true },
                [101545] = { enabled = false, default = true },
                [106898] = { enabled = true, default = true },
                [108843] = { enabled = true, default = true },
                [110960] = { enabled = false, default = true },
                [111400] = { enabled = true, default = true },
                [111759] = { enabled = true, default = true },
                [114018] = { enabled = true, default = true },
                [116841] = { enabled = true, default = true },
                [118922] = { enabled = true, default = true },
                [119085] = { enabled = true, default = true },
                [121557] = { enabled = true, default = true },
                [186257] = { enabled = true, default = true },
                [186258] = { enabled = true, default = true },
                [192082] = { enabled = true, default = true },
                [199483] = { enabled = true, default = true },
                [202164] = { enabled = true, default = true },
                [212552] = { enabled = true, default = true },
                [221883] = { enabled = true, default = true },
                [221885] = { enabled = true, default = true },
                [221886] = { enabled = true, default = true },
                [221887] = { enabled = true, default = true },
                [252216] = { enabled = true, default = true },
                [254471] = { enabled = true, default = true },
                [254472] = { enabled = true, default = true },
                [254473] = { enabled = true, default = true },
                [254474] = { enabled = true, default = true },
                [276111] = { enabled = true, default = true },
                [276112] = { enabled = true, default = true },
                [294133] = { enabled = true, default = true },
                [333889] = { enabled = false, default = true },
                [340546] = { enabled = true, default = true },
                [358267] = { enabled = false, default = true },
                [358733] = { enabled = false, default = true },
                [363608] = { enabled = true, default = true },
                [370889] = { enabled = true, default = true },
                [375226] = { enabled = false, default = true },
                [375229] = { enabled = false, default = true },
                [375230] = { enabled = false, default = true },
                [375234] = { enabled = false, default = true },
                [375238] = { enabled = false, default = true },
                [375240] = { enabled = false, default = true },
                [375252] = { enabled = false, default = true },
                [375253] = { enabled = false, default = true },
                [375254] = { enabled = false, default = true },
                [375255] = { enabled = false, default = true },
                [375256] = { enabled = false, default = true },
                [375257] = { enabled = false, default = true },
                [375258] = { enabled = false, default = true },
                [382294] = { enabled = true, default = true },
                [387626] = { enabled = false, default = true },
                [387633] = { enabled = true, default = true },
                [394112] = { enabled = true, default = true },
                [400126] = { enabled = true, default = true },
                [406732] = { enabled = false, default = true },
                [432180] = { enabled = false, default = true },
                [443569] = { enabled = true, default = true },
                [444347] = { enabled = true, default = true },
                [444754] = { enabled = true, default = true },
                [449609] = { enabled = true, default = true },
                [453804] = { enabled = true, default = true },
                [1244157] = { enabled = true, default = true },
                [1253723] = { enabled = true, default = true },
                [1253874] = { enabled = true, default = true },
                [1253881] = { enabled = true, default = true },
                [1267208] = { enabled = true, default = true },
                [1272854] = { enabled = true, default = true },
            },
            GrowHorizontal = "LEFT",
            GrowVertical = "UP",
            GlowEnabled = false,
            GlowType = "pixel",
            GlowColor = { 0, 1, 0, 1 },
            GlowLines = 5,
            GlowFrequency = 0.35,
            GlowLength = 10,
            GlowThickness = 2,
            GlowBorder = false,
            GlowScale = 1.0,
            GlowStartAnim = true,
            GlowDuration = 1.0,
            SoundEnabled = false,
            SoundName = "None",
            FontSize = 14,
            FontOutline = "OUTLINE",
            TimerFontSize = 18,
            DecimalThreshold = 1, -- seconds; below this the timer shows one decimal (0 = off)
            TimerPosition = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = 0, YOffset = 0 },
            StackPosition = { AnchorFrom = "BOTTOMRIGHT", AnchorTo = "BOTTOMRIGHT", XOffset = -1, YOffset = 2 },
        },

        AuraDebuffs = {
            Enabled            = false,
            Strata             = "MEDIUM",
            anchorFrameType    = "PLAYERFRAME",
            ParentFrame        = "UIParent",
            Position           = { AnchorFrom = "BOTTOMLEFT", AnchorTo = "TOPLEFT", XOffset = 0, YOffset = 1 },
            IconSize           = 52,
            IconSpacing        = 1,
            IconsPerRow        = 3,
            MaxRows            = 2,
            Swipe              = true,
            Reverse            = true,
            GrowHorizontal     = "RIGHT",
            GrowVertical       = "UP",
            BorderColor        = { 0.8, 0, 0, 1 },
            BorderColorMode    = "dispel",
            -- DispelColors are user overrides; the GUI's DISPEL_DEFAULTS
            -- table provides the fallback colors when nil.
            -- All 7 types Blizzard surfaces (incl. None/Enrage) are valid keys.
            DispelColors = {
                None    = nil,
                Magic   = nil,
                Curse   = nil,
                Disease = nil,
                Poison  = nil,
                Bleed   = nil,
                Enrage  = nil,
            },
            -- Optional exclusions: each enabled filter removes additional
            -- matching auras. Player/player-pet source filtering is mandatory.
            -- RAID_IN_COMBAT is HELPFUL-only per AuraUtil.AuraFilters, so it
            -- isn't surfaced here.
            Filters = {
                RAID                    = false,
                CROWD_CONTROL           = false,
                IMPORTANT               = false,
                RAID_PLAYER_DISPELLABLE = false,
                -- ON by default, unlike every other filter here. This one
                -- INVERTS: enabled means the token is absent, which is what
                -- excludes nameplate-only auras. Defaulting it off would put
                -- the token in the filter string and start showing auras this
                -- display has never shown.
                INCLUDE_NAME_PLATE_ONLY = true,
            },
            Blocklist     = {},
            FontSize      = 14,
            FontOutline   = "OUTLINE",
            TimerFontSize = 16,
            DecimalThreshold = 1, -- seconds; below this the timer shows one decimal (0 = off)
            TimerPosition  = { AnchorFrom = "CENTER",      AnchorTo = "CENTER",      XOffset = 0, YOffset = 0 },
            StackPosition  = { AnchorFrom = "BOTTOMRIGHT", AnchorTo = "BOTTOMRIGHT", XOffset = 0, YOffset = 2 },
            DispelPosition = { AnchorFrom = "TOPRIGHT",    AnchorTo = "TOPRIGHT",    XOffset = 0, YOffset = 0 },
        },

        BuffTracking = {
            Enabled = false,
            ShowTooltips = true,

            IconSize = 32,
            IconSpacing = 4,
            -- Counted along the axis that fills first, so a vertical display
            -- reads this as icons per column.
            IconsPerRow = 12,
            MaxRows = 3,
            GrowHorizontal = "LEFT",
            GrowVertical = "DOWN",
            GrowAxis = "HORIZONTAL",

            -- Sorting is deliberately NOT configurable: this is skinning, and
            -- Blizzard's own order is what people expect.

            Swipe = true,
            Reverse = false,
            ShowTimer = true,

            BorderColor = { 0, 0, 0, 1 },
            EnchantBorderColor = { 0.6, 0.2, 0.9, 1 },
            StackColor = { 1, 1, 1, 1 },

            FontOutline = "OUTLINE",
            TimerFontSize = 12,
            DecimalThreshold = 0, -- seconds; below this the timer shows one decimal (0 = off)
            FontSize = 12,

            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = {
                AnchorFrom = "TOPRIGHT",
                AnchorTo = "TOPRIGHT",
                XOffset = -200,
                YOffset = -20,
            },
        },

        PlayerDebuffTracking = {
            Enabled = false,
            ShowTooltips = true,

            IconSize = 32,
            IconSpacing = 4,
            IconsPerRow = 12,
            MaxRows = 2,
            GrowHorizontal = "LEFT",
            GrowVertical = "DOWN",
            GrowAxis = "HORIZONTAL",

            Swipe = true,
            Reverse = false,
            ShowTimer = true,

            -- "dispel" colors the icon ring by school; anything else paints
            -- the flat BorderColor. This is the switch the settings page shows
            -- as Color By Type.
            BorderColorMode = "dispel",
            BorderColor = { 0, 0, 0, 1 },
            EnchantBorderColor = { 0.6, 0.2, 0.9, 1 },
            StackColor = { 1, 1, 1, 1 },

            FontOutline = "OUTLINE",
            TimerFontSize = 12,
            DecimalThreshold = 0, -- seconds; below this the timer shows one decimal (0 = off)
            FontSize = 12,

            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = {
                AnchorFrom = "TOPRIGHT",
                AnchorTo = "TOPRIGHT",
                XOffset = -200,
                YOffset = -160,
            },
        },

        TargetedSpells = {
            Enabled = false,
            IconSize = 36,
            Gap = 3,
            TextSpacing = 45,           -- middle countdown slot width (px)
            Grow = "UP",                -- "DOWN" | "UP" only (no horizontal in v1)
            MaxIcons = 10,              -- entry cap; invisible entries count (secret targeting)
            FontSize = 32,
            FontOutline = "OUTLINE",
            FontColor = { 1, 0.976, 0.153, 1 }, -- countdown text #FFF927 (plain values into SetTextColor)
            Decimals = 1,               -- countdown digits below 60s (0-2)
            GlowImportant = true,
            IndicateInterrupts = true,
            ShowInDungeons = true,
            ShowInDelves = true,
            ShowInRaids = false,
            ShowInOpenWorld = false,
            ShowInPvP = false,
            Strata = "MEDIUM",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = DefaultPosition(0, 0),
            CVarDeclined = false,       -- internal: nameplateShowOffscreen prompt
        },

        CopyAnything = {
            Enabled = false,
            Key = "C",
            Modifier = "ctrl",
        },

        AlertFrames = {
            Enabled = false,
            Position = {
                AnchorFrom = "TOP",
                AnchorTo = "TOP",
                XOffset = 0,
                YOffset = -60,
            },
            MoveEventToasts = true,
            EventToastPosition = {
                AnchorFrom = "TOP",
                AnchorTo = "TOP",
                XOffset = 0,
                YOffset = -190,
            },
        },

        MerchantPages = {
            Enabled = false,
            Pages = 2,
        },

        ColorPicker = {
            Enabled = false,
        },

        MoveFrames = {
            Enabled = false,
            Modifier = "NONE",
            RememberPositions = false,
            Positions = {},
        },

        RareAlert = {
            Enabled = false,
            FireVignette = true,
            FirePlate = true,
            FireTarget = true,
            LoudGray = false,
            LoudTapped = false,
            LoudFound = false,
            ShowQuiet = true,
            SkullOnClick = false,
            AnnounceParty = false,
            StaysFor = 20,
            Size = 100,
            ShowDirection = true,
            ShowHealth = true,
            ShowDrop = true,
            Position = { AnchorFrom = "TOP", AnchorTo = "TOP", XOffset = 0, YOffset = -262 },
            Strata = "HIGH",
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            FontSize = 18,
            FontOutline = "OUTLINE",
            Backdrop = {
                Enabled = true,
                Color = { 0.031, 0.031, 0.031, 0.8 },
                BorderColor = { 0, 0, 0, 1 },
            },
            PlaySound = true,
            FlashTaskbar = true,
            SoundName = "Gruntling Horn",
        },
        RaidControl = {
            Enabled = false,
            Position = {               -- Show-button position, saved on right-drag
                bottom = false,        -- Snapped to the bottom edge instead of the top
                x = -400,              -- Horizontal offset from screen center
            },
        },

        CompareHeader = {
            Enabled = false,
        },

        -----------------------------------------------------------------
        -- Dungeons Modules
        -----------------------------------------------------------------

        Dungeons = {
            EnemyCounter = {
                Enabled = false,
                EnabledSpecs = {},  -- nil/missing = ON, false = OFF (per global spec ID)
                CombatOnly = false,
                ShowPrefix = true,
                Prefix = "Enemies:",
                FontSize = 20,
                FontOutline = "OUTLINE",
                ColorMode = "theme",
                Color = { 1, 1, 1, 1 },
                Strata = "MEDIUM",
                anchorFrameType = "UIPARENT",
                ParentFrame = "UIParent",
                Position = DefaultPosition(0, 215),
            },
            HealerMana = {
                Enabled = false,
                DisableOnHealer = true,
                Strata = "MEDIUM",
                -- Without this frame the display takes the same points on the
                -- screen (KE:ResolveAnchorFrame).
                anchorFrameType = "SELECTFRAME",
                ParentFrame = "ERFPartyHeader",
                Position = { AnchorFrom = "TOP", AnchorTo = "TOP", XOffset = -50, YOffset = -251 },
                -- Raid/Dungeon mode
                EnableInRaid = true,        -- master toggle: Raid Mode active at all
                MaxHealers = 6,             -- cap on raid healers shown
                ExcludeBenchGroups = true,  -- hide healers in raid subgroups 7-8 (bench convention)
                ExcludeSelfHealer = false,  -- Raid: leave the player's own row out when their spec heals
                GrowDirection = "DOWN",     -- "DOWN" | "UP"
                FrameSpacing = 4,           -- px gap between stacked frames
                SplitPositioning = false,   -- off = both modes share Position
                RaidPosition = DefaultPosition(-400, 200),
                RaidAnchorFrameType = "UIPARENT",  -- Raid's own Anchored To (Dungeon uses anchorFrameType)
                RaidParentFrame = "UIParent",
                FrameWidth = 120,
                IconSize = 38,
                IconType = "spec",

                NameFontSize = 17,
                NameXOffset = 4,
                NameYOffset = 6,
                ManaFontSize = 16,
                ManaXOffset = 4,
                ManaYOffset = -9,
                FontOutline = "OUTLINE",
                HighManaColor = { 1, 1, 1, 1 },
                -- No Raid* keys here on purpose: AceDB rawsets every declared default into
                -- the profile, so a declared twin could never be nil, and nil is what marks
                -- a mode as following Dungeon. SeedRaidLook is their only writer.
            },
            DeathNotifications = {
                Enabled = false,
                EnableInDungeons = true,
                EnableInRaids = false,

                FontSize = 34,
                FontOutline = "OUTLINE",

                Duration = 3,
                Spacing = 4,
                Grow = "DOWN",
                ShowClassIcon = true,

                PartyDeath = {
                    Enabled = true,
                    UseClassColor = true,
                    TextFormat = "%name DIED",
                    TextColor = { 1, 1, 1, 1 },
                },
                FocusDeath = {
                    Enabled = true,
                    Text = "FOCUS DIED",
                    Color = { 1, 0.3, 0.3, 1 },
                    -- TTS reminder: spoken when focus dies while you're in combat.
                    TTSReminder = false,
                    TTSText = "Focus Dead",
                },

                anchorFrameType = "UIPARENT",
                ParentFrame = "UIParent",
                Strata = "MEDIUM",
                Position = DefaultPosition(0, 312),
            },
            RunSummary = {
                Enabled = false,

                LeaveLine = true,
                LeaveTime = true,
                LeaveBest = true,
                LeaveBosses = true,
                LeaveWipes = true,
                LeaveDeaths = true,
                LeaveXP = true,
                LeaveLevel = true,
                LeaveCoins = true,
                LeaveItem = true,
                LeaveRep = false,
                LeaveRunsToLevel = false,
                LeaveRaids = false,
                AutoPost = false,

                EnterLine = true,
                FirstKillLine = true,
                RecordLine = true,
                EveryKillLine = false,
                HourWarning = true,

                TimerEnabled = false,
                TimerCollapsed = false,

                ShareBoard = false,
                SharePace = false,
                BoardNearLevel = true,

                anchorFrameType = "UIPARENT",
                ParentFrame = "UIParent",
                Strata = "MEDIUM",
                Position = { AnchorFrom = "TOPRIGHT", AnchorTo = "TOPRIGHT", XOffset = -10, YOffset = -590 },
            },
            DungeonCasts = {
                Enabled = false,

                -- Frame settings
                Frame = {
                    MaxBars = 5,
                    Width = 279,
                    Height = 27,
                    Spacing = 1,
                    GrowthDirection = "DOWN",
                    Strata = "MEDIUM",
                    anchorFrameType = "UIPARENT",
                    ParentFrame = "UIParent",
                    Position = {
                        AnchorFrom = "CENTER",
                        AnchorTo = "CENTER",
                        XOffset = -316,
                        YOffset = 190,
                    },
                    CombatOnly = true,
                },

                -- Bar appearance
                BarDisplay = {
                    StatusBarTexture = "KitnUI",
                    FontSize = 14,
                    FontOutline = "OUTLINE",
                    SparkEnabled = true,
                },

                -- Interrupt attribution / hold
                Interrupt = {
                    Enabled = true,
                    ShowInterrupter = true,
                    HoldDuration = 1.5,
                    Color = { 0.35, 1, 0.35, 1 },
                },

                -- Your own kick. Tint, mark and fade ride color curves and
                -- bar values; nothing branches on the cooldown in Lua.
                Kick = {
                    ReadyTint = true,
                    ReadyColor = { 0.920, 0.350, 0.200, 1 },
                    RangeFade = true,
                    RangeAlpha = 0.45,
                    Tick = true,
                    TickColor = { 1, 1, 1, 1 },
                    Window = false,
                    WindowColor = { 0.318, 0.820, 0.357, 1 },
                },

                -- Casts aimed at the player: glow engine settings
                TargetGlow = {
                    GlowEnabled = true,
                    GlowType = "border",
                    GlowColor = { 1, 0.85, 0.25, 1 },
                    GlowThickness = 2,
                    GlowLines = 8,
                    GlowFrequency = 0.25,
                    GlowPulse = true,
                },

                -- Icon settings
                Icon = {
                    Enabled = true,
                    Zoom = 0.3,
                },

                -- Colors
                CastingColor = { 1.0, 0.0, 0.784, 1 },
                ChannelingColor = { 0.0, 0.7, 1.0, 1 },
                NotInterruptibleColor = { 0.6, 0.6, 0.6, 1 },
                BackgroundColor = { 0.031, 0.031, 0.031, 0.80 },
                BorderColor = { 0, 0, 0, 1 },

                -- Raid target icon
                RaidIcon = {
                    Enabled = true,
                    Size = 20,
                },

                -- Text settings
                Text = {
                    NameAlign = "LEFT",
                    TimeAlign = "RIGHT",
                    ShowTime = true,
                    TextColor = { 1, 1, 1, 1 },
                },

                -- Target display settings
                Target = {
                    Enabled = true,
                    ShowClassColor = true,
                    Position = "RIGHT",
                    Separator = "»",
                },
            },
        },

        -----------------------------------------------------------------
        -- Dungeon Timers Module
        -----------------------------------------------------------------

        DungeonTimers = {
            Enabled = false,
            RoleFilterEnabled = true,
            MutePresetSounds = false,
            SoundChannel = "Master",
            -- Last season + dungeon viewed on the Dungeons tab (GUI
            -- navigation state; the dungeon key is what selection trusts,
            -- the season is re-derived from the registry at read time).
            LastViewed = {},
            SpellRoleOverrides = {},
            SpellDisabled = {},
            SpellShowAtOverrides = {},
            SpellTimeOffsets = {},
            SpellDisplayOverrides = {},
            SpellDisplayTextOverrides = {},
            SpellDecimalThresholds = {},
            SpellColorOverrides = {},
            SpellSoundsOnShow = {},
            SpellSoundsOnHide = {},

            BarDisplay = {
                barWidth = 279,
                barHeight = 27,
                fontSize = 14,
                fontOutline = "OUTLINE",
                barTexture = "KitnUI",
                iconEnabled = true,
            },

            BarGroup = {
                AnchorFrom = "CENTER",
                AnchorTo = "CENTER",
                XOffset = 317,
                YOffset = 190,
                GrowthDirection = "DOWN",
                Spacing = 1,
                ShowAtSeconds = 10,
                Strata = "MEDIUM",
                anchorFrameType = "UIPARENT",
                ParentFrame = "UIParent",
            },

            TextDisplay = {
                fontSize = 26,
                fontOutline = "OUTLINE",
                textAlign = "CENTER",
                -- Spell-icon prefix on text-mode timers (KE-standard zoom +
                -- border, anchored to the static label so timer width changes
                -- don't shift icon/label). Layout is "[icon] [name] [timer]".
                ShowSpellIcon = true,
                -- Multiplier on the text-line height to size the icon; lets
                -- users tune the icon relative to the font without changing
                -- the font itself. Clamped 0.25-2.0 at apply time.
                IconScale = 0.7,
            },

            TextGroup = {
                AnchorFrom = "CENTER",
                AnchorTo = "CENTER",
                XOffset = 0,
                YOffset = 100,
                GrowthDirection = "DOWN",
                Spacing = 0,
                ShowAtSeconds = 5,
                Strata = "MEDIUM",
                anchorFrameType = "UIPARENT",
                ParentFrame = "UIParent",
            },

            WindMap = {
                Enabled = true,
                Scale = 0.9,
                Opacity = 0.9,
                Strata = "MEDIUM",
                AnchorFrameType = "UIPARENT",
                ParentFrame = "UIParent",
                Position = DefaultPosition(-447, 370),
            },

            ShieldWarning = {
                Enabled = true,
            },
        },

        -----------------------------------------------------------------
        -- Dungeon Trash Tracker (nameplate-driven trash-cast inference)
        --
        -- A sibling of DungeonTimers that shares its GUI section but runs
        -- off nameplate cast inference rather than BigWigs. Central alerts
        -- reuse the DungeonTimers bar/text renderer + groups; only the
        -- on-plate icons are configured here. Per-ability overrides are
        -- keyed "mapID:npcID:spellID" (parallel to the DungeonTimers
        -- per-spell override tables above).
        -----------------------------------------------------------------

        DungeonTrash = {
            Enabled = false,

            -- Central bar/text alerts fully reuse DungeonTimers' Bar/Text groups:
            -- visuals (BarDisplay/TextDisplay) AND position/growth/reveal window
            -- (BarGroup/TextGroup, incl. ShowAtSeconds). A trash alert in "bar"
            -- mode lands on the boss BAR stack, "text" on the boss TEXT stack, at
            -- the exact same placement + reveal timing — there is no separate
            -- trash position to configure. Only the
            -- on-nameplate icons below are trash-owned config.

            -- On-nameplate cooldown icons.
            Nameplate = {
                ShowIcons = true,
                IconSize = 30,
                AnchorSide = "RIGHT",
                Gap = 1,
                OffsetX = 0,
                OffsetY = 0,
                BorderOverride = false,
                BorderColor = { 0.2, 0.85, 0.2, 1 },
                CountFontSize = 14,
                Strata = "MEDIUM",
            },

            -- Per-ability overrides (keyed "mapID:npcID:spellID"). Keep this
            -- list in lockstep with TrashConfig.lua's OVERRIDE_TABLES — an
            -- undeclared table still works (ovTable lazy-creates) but AceDB's
            -- logout defaults-stripping then leaves empty `{}` clutter in the
            -- SavedVariables forever.
            SpellDisabled = {},
            SpellColorOverrides = {},
            SpellDisplayOverrides = {},
            SpellNameplateOverrides = {},
            SpellRoleOverrides = {},
            SpellSoundOverrides = {},
            SpellLabelOverrides = {},
            SpellRevealOverrides = {},
            SpellDecimalThresholds = {},
        },

        -----------------------------------------------------------------
        -- Damage Meter Module
        --
        -- Module-owned defaults (MPT pattern): the canonical table is
        -- DM_DEFAULTS in Modules/Skinning/DamageMeter/Core.lua, seeded + bound
        -- by DM:UpdateDB. No section here on purpose -- don't re-add one.
        -----------------------------------------------------------------

        -----------------------------------------------------------------
        -- Skinning Modules
        -----------------------------------------------------------------

        -- Flat, so a retail import drops it with its feature. A block under
        -- Skinning would count as SkinAPI's.
        SkinRestedXP = {
            Enabled = false,
            SetUpNewCharacters = true,
            ArrowEnabled = true,
            ArrowSize = 100,
            ArrowGap = 4,
            ArrowWords = true,
            ArrowTextSize = 14,
            ArrowAddonFont = true,
            ArrowDistance = true,
            ShowOpenWorld = true,
            ShowDungeons = true,
            ShowRaids = false,
            ShowPvP = false,
            CombatFade = 50,
            ListedSteps = 6,
            Scale = 100,
            Width = 380,
            UnderTitle = "bar",
            Skip = "shift",
            ShowMark = true,
            StepYards = true,
            StepFlash = true,
            FoldObjective = true,
            Tips = true,
            LineSkip = true,
            ScrollBar = false,
            Lock = false,
            Folded = false,
            FontOutline = "OUTLINE",
            TitleSize = 16,
            StepSize = 13,
            ListSize = 12,
            FollowAccent = false,
            WindowColors = "accent",
            ColorTitle = { 1, 1, 1, 1 },
            ColorText = { 1, 1, 1, 1 },
            ColorLine = { 1, 1, 1, 0.28 },
            ColorBox = { 0.031, 0.031, 0.031, 1 },
            ColorBorder = { 0, 0, 0, 1 },
            ColorBarFill = { 1, 0, 0.549, 1 },
            ColorBarBack = { 1, 1, 1, 0.28 },
            Panel = true,
            Border = true,
            PanelColor = { 0.031, 0.031, 0.031, 0.8 },
            BoxOpacity = 55,
        },

        Skinning = {
            Tooltips = {
                Enabled = false,
                BackdropColor = { 0.031, 0.031, 0.031, 0.86 },
                BorderColor = { 0, 0, 0, 1 },
                FontOutline = "OUTLINE",
                FontSize = 12,
                HeaderFontSize = 14,
                SmallFontSize = 11,
                HealthBarHidden = false,
                HealthBarHeight = 7,
                HealthBarTexture = "Blizzard",
                -- Inert. Both controls and the handler were removed -- 12.0's
                -- tooltip health bar carries a secret 0..1 fraction, so no
                -- readout is possible. Kept only so existing
                -- profiles need no migration; do not build a control on them.
                HealthBarText = true,
                HealthTextSize = 10,
                ClassColorNames = true,
                GuildColorEnabled = true,
                -- ElvUI's guild green (|cff00ff10), which the rank shares.
                GuildColor = { r = 0, g = 1, b = 0.0627 },
                TargetLine = true,
                GuildRankLine = false,
                HideGuildRealm = false,
                HideFactionLine = true,
                LevelColors = true,
                AlwaysShowRealm = false,
                MythicPlusLine = false,
                HideInCombat = false,
                CursorAnchor = false,
                CursorOffsetX = 10,
                CursorOffsetY = -10,
                ShowIDs = "MODIFIER",
                ShowIconIDs = false,
                Position = {
                    AnchorFrom = "BOTTOMRIGHT",
                    AnchorTo = "BOTTOMRIGHT",
                    XOffset = -120,
                    YOffset = 220,
                    AnchorFrameType = "SCREEN",
                    ParentFrame = "UIParent",
                    Strata = "TOOLTIP",
                },
            },
            Chat = {
                Enabled = false,
                Width = 448,
                Height = 245,
                MatchDamageMeterSize = false,
                FontOutline = "OUTLINE",
                FontSize = 14,
                TabFontSize = 12,
                EditBoxFontSize = 14,
                ShortChannels = true,
                FadeEnabled = true,
                FadeTime = 30,
                MaxLines = 500,
                TimestampFormat = "[%H:%M] ",
                UseLocalTime = true,
                TimestampColorEnabled = true,
                TimestampColor = { r = 0.6, g = 0.6, b = 0.6 },
                Backdrop = {
                    Enabled = true,
                    -- #080808 @ 80% -- matches the Damage Meter backdrop so the
                    -- two panels read as one family on screen.
                    Color = { 0.031, 0.031, 0.031, 0.8 },
                    BorderColor = { 0, 0, 0, 1 },
                },
                EditBox = {
                    -- Opaque on purpose: at 0.8 the tab strip behind the edit
                    -- box bleeds through its text (ABOVE_CHAT_INSIDE overlaps
                    -- the tab bar).
                    BackdropColor = { 0.031, 0.031, 0.031, 1 },
                    BorderColor = { 0, 0, 0, 1 },
                },
                TabBackdrop = {
                    -- Off by default so the tab strip blends into the panel.
                    -- When on, this frame draws its own solid 1px border over
                    -- the panel backdrop, which reads as a seam across the
                    -- top of the chat window.
                    Enabled = false,
                    Color = { 0, 0, 0, 0.2 },
                    BorderColor = { 0, 0, 0, 1 },
                },
                FadeTabs = true,
                EditBoxPosition = "ABOVE_CHAT_INSIDE",
                NumScrollMessages = 3,
                TabSelector = "NONE",
                TabSelectorColor = { r = 1, g = 1, b = 1 },
                TabSelectedTextEnabled = true,
                TabSelectedTextColor = { r = 1, g = 0, b = 0.549 },  -- #FF008C
                TabTextColor = { r = 0.57, g = 0.57, b = 0.57 },
                TabFontOutline = "OUTLINE",
                anchorFrameType = "UIPARENT",
                ParentFrame = "UIParent",
                Position = {
                    AnchorFrom = "BOTTOMLEFT",
                    AnchorTo = "BOTTOMLEFT",
                    XOffset = 1,
                    YOffset = 1,
                },
                WhisperSounds = {
                    Enabled = false,
                    WhisperSound = "Whisper",
                    BNetWhisperSound = "Whisper",
                },
                ClassColorWhispers = true,
                GuildMemberStatus = true,
                GuildMemberStatusInviteLink = true,
                RoleIcons = true,
                AFKDNDTags = true,
                MergeAchievements = false,
                HighlightKeywords = "%MYNAME%",
                HighlightColor = { 0.267, 1, 0.773 },
                HighlightSound = "None",
                HighlightNoSoundInCombat = false,
                ClassColorMentions = false,
                ExcludedMentions = "",
            },
            ChatHistory = {
                -- Off by default: the marker that keeps a replayed line's
                -- original timestamp is installed by the chat skin, so with
                -- the skin off this would replay every line stamped with the
                -- login time. It also writes chat to disk, which no existing
                -- profile opted into.
                Enabled = false,
                -- Rows kept per character.
                Size = 100,
                -- Per chat type. Keys are the module's HISTORY_TYPES values.
                ShowTypes = {
                    WHISPER  = true,
                    GUILD    = true,
                    OFFICER  = true,
                    PARTY    = true,
                    RAID     = true,
                    INSTANCE = true,
                    CHANNEL  = true,
                    SAY      = true,
                    YELL     = true,
                    EMOTE    = true,
                },
            },
            ChatLinks = {
                Enabled = false,
                Icon = true,
                IconHeight = 14,
                IconWidth = 14,
                KeepRatio = true,
                NumericalQualityTier = true,
                WebAddresses = true,
                WebAddressColor = { 0.31, 0.71, 1 },
            },
            Messages = {
                Enabled = false,
                FontOutline = "OUTLINE",
                UIErrorsFrame = {
                    Hide = false,
                    Size = 14,
                    Position = {
                        Anchor = "TOP",
                        X = 0,
                        Y = -281,
                    },
                },
                ActionStatusText = {
                    Hide = false,
                    Size = 14,
                    Position = {
                        Anchor = "TOP",
                        X = 0,
                        Y = -251,
                    },
                },
                ChatBubbles = {
                    Enabled = true,
                    Size = 8,
                },
                ObjectiveTracker = {
                    Enabled = true,
                    QuestTextSize = 12,
                    QuestTitleSize = 13,
                },
                ZoneText = {
                    SubZone = {
                        Size = 20,
                    },
                    MainZone = {
                        Size = 40,
                        Anchor = "TOP",
                        X = 0,
                        Y = -200,
                    },
                },
            },
            BlizzardFrames = {
                Enabled    = false,
                FontOffset = 0,
                FontSize = 12,
                -- Three-state outline switch for skinned Blizzard text: NONE,
                -- OUTLINE, or THICK. The skin asks for OUTLINE at over a
                -- hundred call sites; at 12px that dilate closes the counters
                -- of tight glyphs, and dense lists like the guild roster read
                -- as blobby, so NONE is the default. A legacy boolean is also
                -- accepted and resolved to NONE/OUTLINE.
                FontOutline = "NONE",
                BackdropColor = { 0.031, 0.031, 0.031, 0.80 },
                BorderColor = { 0, 0, 0, 1 },
                -- Base point size the global Blizzard font override scales
                -- from. Every font object keeps its own relative size; this
                -- moves them together. 12 is Blizzard's own baseline.
                FontBaseSize = 12,
                -- Which role icon SET the Group Finder and group chat both
                -- draw. Any key of KE.ROLE_ICON_ART selects that bundled art;
                -- "blizzard" is the stock role icons; "circle" is the class
                -- circle with a borderless role glyph.
                --
                -- Those descriptions are the GROUP FINDER, which also adds a
                -- class-colored bar under every art set. Chat reads no class
                -- at all, so it draws the art alone and falls back to the
                -- Blizzard badge for "circle" -- an icon string cannot
                -- compose a glyph over a ring. One setting, two surfaces.
                RoleIconSet = "modern",
                -- Per-frame opt-out. A missing key means ON; only an
                -- explicit false disables a skin. The registry's gate reads
                -- Skins[key] ~= false, so the polarity matters.
                Skins      = {},
            },
            -- Blizzard's UI widget frames: the top-center status bars and text
            -- widgets used by M+ timers, event progress, power bars and zone
            -- objectives. Standalone module, not a skin key -- it restyles the
            -- widgets in four Blizzard containers rather than a named window.
            UIWidgets = {
                Enabled = false,
                FontOutline = "OUTLINE",
                SkinIcons = true,     -- Crop and border spell display icons
                -- Status bar widgets (M+ timer, power bars)
                StatusBar = {
                    Enabled = true,
                    Width = 0,            -- Custom width (0 = use default)
                    StyleLabel = true,    -- Style the label above bars
                    StyleBarText = true,  -- Style text on the bar
                    LabelSize = 14,       -- Font size for labels
                    BarTextSize = 12,     -- Font size for bar text
                    StripTextures = true, -- Remove Blizzard textures and add backdrop
                    BarTexture = "KitnUI", -- Fill drawn over plain bars while StripTextures is on
                    BackdropColor = { 0, 0, 0, 0.8 },
                    BorderColor = { 0, 0, 0, 1 },
                },
                -- Text widgets
                TextWidget = {
                    Enabled = true,
                    StyleText = true,
                    Size = 17,
                    CenterText = true,    -- Center the fixed-width text Blizzard left-aligns
                },
                -- Blizzard's top-center widget container (M+ objective line,
                -- delve and event bars). Off = Blizzard's own placement.
                TopCenter = {
                    Enabled = false,
                    Hide = false,
                    Scale = 1.0,
                    -- Seeded: the position card shows HIGH for an unset
                    -- strata, and the container sits at MEDIUM.
                    Strata = "MEDIUM",
                    Position = {
                        AnchorFrom = "TOP",
                        AnchorTo = "TOP",
                        XOffset = 0,
                        YOffset = -15,
                    },
                },
            },
            -- Game-wide replacement of Blizzard's shared font OBJECTS (quest
            -- text, objective tracker, number fonts, mail...). Off by
            -- default: it changes text everywhere, not just inside skinned
            -- windows, so it is opt-in. Tooltip fonts are NOT in its reach --
            -- the Tooltips module owns those alone.
            BlizzardFonts = {
                Enabled = false,
                -- Per-category size overrides (GUI sliders). Unlisted objects
                -- keep their stock size scaled by BlizzardFrames.FontBaseSize.
                Sizes = {
                    Objective = 13,  -- objective tracker lines (stock 12)
                    QuestText = 13,  -- quest body text (stock 13)
                    QuestTitle = 14, -- quest titles (stock 18)
                    QuestSmall = 12, -- small quest text (stock 12)
                    MailBody = 13,   -- mail body (stock 15)
                },
            },
            -- Group loot rolls. Two mutually exclusive modes: Replace = true
            -- swaps Blizzard's chunky GroupLootFrames for a slim bar stack of
            -- our own; Replace = false skins and repositions Blizzard's own
            -- windows instead.
            LootRoll = {
                Enabled = false,
                Replace = true,
                Width = 340,
                Height = 22,
                ButtonSize = 22,
                Spacing = 1,
                NameFontSize = 13,
                BarTexture = "KitnUI", -- LSM statusbar name
                Skin = true,          -- (legacy mode) flatten + border the roll windows
                QualityBorder = true, -- quality color: bar/icon border (both modes)
                Reposition = true,    -- (legacy mode) re-anchor the container
                Position = {
                    -- BOTTOM: the container grows upward as rolls stack,
                    -- so anchoring the bottom keeps the first roll still.
                    Point = "BOTTOM",
                    RelPoint = "CENTER",
                    X = 0,
                    Y = 205,       -- lift the stack up out of dead center
                },
            },
            -- Compact replacement loot window: a slim one-row-per-item list at
            -- a fixed position, replacing Blizzard's LootFrame entirely while
            -- enabled. Opt-in, because the Loot skin key already styles
            -- Blizzard's own window and that is the default look.
            Loot = {
                Enabled = false,
                QualityBorder = true, -- tint the window border to the best drop
                MinWidth = 150,
                -- Code-side fallback only, used when _G.LootFrame is missing
                -- (Modules/Skinning/DarkTheme/LootFrame.lua's
                -- AnchorToBlizzardLoot). The window normally follows Blizzard's
                -- own Edit Mode loot frame position instead -- this has no
                -- control on the page.
                Position = {
                    Point = "TOPRIGHT",
                    RelPoint = "TOPRIGHT",
                    X = -618,
                    Y = -564,
                },
            },
            ContextMenus = {
                Enabled = true,
            },
        },

    },
}

-- Forever rows, as printed by dev/scripts/derive-forever-auras.lua.
local FOREVER_EXTERNALS_ALLOWLIST = {
    [1022] = { enabled = true, default = true },  -- Blessing of Protection
    [5599] = { enabled = true, default = true },  -- Blessing of Protection
    [10278] = { enabled = true, default = true },  -- Blessing of Protection
    [6940] = { enabled = true, default = true },  -- Blessing of Sacrifice
    [20729] = { enabled = true, default = true },  -- Blessing of Sacrifice
    [19753] = { enabled = true, default = true },  -- Divine Intervention
    [740] = { enabled = true, default = true },  -- Tranquility
    [8918] = { enabled = true, default = true },  -- Tranquility
    [9862] = { enabled = true, default = true },  -- Tranquility
    [9863] = { enabled = true, default = true },  -- Tranquility
    [29166] = { enabled = true, default = true },  -- Innervate
    [10060] = { enabled = true, default = true },  -- Power Infusion
}
local FOREVER_MOVEMENT_ALLOWLIST = {
    [130] = { enabled = true, default = true },  -- Slow Fall
    [12438] = { enabled = true, default = true },  -- Slow Fall (Parachute Cloak)
    [1044] = { enabled = true, default = true },  -- Blessing of Freedom
    [1784] = { enabled = false, default = true },  -- Stealth
    [1785] = { enabled = false, default = true },  -- Stealth
    [1786] = { enabled = false, default = true },  -- Stealth
    [1787] = { enabled = false, default = true },  -- Stealth
    [1850] = { enabled = true, default = true },  -- Dash
    [9821] = { enabled = true, default = true },  -- Dash
    [2645] = { enabled = true, default = true },  -- Ghost Wolf
    [2983] = { enabled = true, default = true },  -- Sprint
    [8696] = { enabled = true, default = true },  -- Sprint
    [11305] = { enabled = true, default = true },  -- Sprint
    [5215] = { enabled = true, default = true },  -- Prowl
    [6783] = { enabled = true, default = true },  -- Prowl
    [9913] = { enabled = true, default = true },  -- Prowl
    [5384] = { enabled = true, default = true },  -- Feign Death
    [1706] = { enabled = true, default = true },  -- Levitate
    [5118] = { enabled = true, default = true },  -- Aspect of the Cheetah
    [13159] = { enabled = true, default = true },  -- Aspect of the Pack
    [18708] = { enabled = false, default = true },  -- Fel Domination
    [2379] = { enabled = true, default = true },  -- Speed (Swiftness Potion)
    [14530] = { enabled = true, default = true },  -- Speed (Nifty Stopwatch)
    [8892] = { enabled = true, default = true },  -- Goblin Rocket Boots (Goblin Rocket Boots)
    [13141] = { enabled = true, default = true },  -- Gnomish Rocket Boots (Gnomish Rocket Boots)
    [5024] = { enabled = true, default = true },  -- Flee (Skull of Impending Doom)
    [6615] = { enabled = true, default = true },  -- Free Action (Free Action Potion)
    [24364] = { enabled = true, default = true },  -- Living Free Action (Living Action Potion)
}

-- Replaced, not merged: AceDB copies every default row into the saved list.
if KE.IS_FOREVER then
    Defaults.profile.AuraExternals.Allowlist = FOREVER_EXTERNALS_ALLOWLIST
    Defaults.profile.AuraMovement.Allowlist = FOREVER_MOVEMENT_ALLOWLIST
end

-- A Forever-only feature: a retail profile gains no key.
if KE.BASELINE_LOAD then
    Defaults.profile.Scout = {
        Enabled = false,
        ShowInWorld = true,
        ShowInCombat = true,
        Abilities = true,
        ControlWords = true,
        Armor = true,
        Immunities = true,
        PetFamily = true,
        Divider = true,
        KeyHint = true,
        DetailsKey = "ctrl",
        DetailsPosition = "above",
    }
    Defaults.profile.WhatsTraining = {
        Enabled = false,
        OpenWithBook = true,
        Toast = true,
        ChatLine = true,
        RankSwap = true,
        Position = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = -300, YOffset = 0 },
        ToastPosition = { AnchorFrom = "TOP", AnchorTo = "TOP", XOffset = 0, YOffset = -140 },
        RecipesTab = true,
        ShowUnconfirmed = false,
    }
end

-- Copies, never aliases: each module saves its own list, and one shipped
-- source keeps each ID in one place.
local function CopyAllowlistRows(source)
    local copy = {}
    for spellID, row in pairs(source) do
        local out = {}
        for key, value in pairs(row) do out[key] = value end
        copy[spellID] = out
    end
    return copy
end
Defaults.profile.PartyBuffs.ListExternals = CopyAllowlistRows(Defaults.profile.AuraExternals.Allowlist)

---------------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------------

function KE:GetDefaultDB()
    return Defaults
end

---------------------------------------------------------------------------------
-- Module Enable-Default Migration
---------------------------------------------------------------------------------
-- Every module now ships disabled so a fresh install is opt-in. AceDB strips
-- default-equal leaves at logout, so a profile that left one of these switches
-- ON carries no saved key at all -- once the default is false that is
-- indistinguishable from the user having switched it off. This walks the RAW
-- saved variables BEFORE AceDB:New and writes an explicit true wherever the key
-- is absent, so existing setups survive the flip and later profiles inherit the
-- new default. It cannot run after AceDB:New: by then the new default has been
-- copied in and the distinction is gone.
--
-- Each entry is a path whose LAST element is the key that flipped; everything
-- before it is the table path under the profile.
local FLIPPED_TO_OFF = {
    { "AlertFrames", "Enabled" },
    { "AuctionHouseFilter", "Enabled" },
    { "AuraDebuffs", "Enabled" },
    { "AuraExternals", "Enabled" },
    { "CharacterPanel", "Enabled" },
    { "CombatLogger", "Enabled" },
    { "CombatTexts", "Enabled" },
    { "CompareHeader", "Enabled" },
    { "Cursor", "Enabled" },
    { "DamageMeter", "Enabled" },
    { "Dungeons", "DeathNotifications", "Enabled" },
    { "Dungeons", "DungeonCasts", "Enabled" },
    { "DungeonTimers", "Enabled" },
    { "DungeonTrash", "Enabled" },
    { "FocusCastbar", "Enabled" },
    { "FocusMarker", "Enabled" },
    { "GreatVaultAlert", "Enabled" },
    { "KickTracker", "Enabled" },
    { "LFGReminder", "Enabled" },
    { "MapScale", "Enabled" },
    { "MythicPlusTimer", "Enabled" },
    { "NoMovementAlert", "Enabled" },
    { "PetStatusText", "Enabled" },
    { "PIMacroBuilder", "Enabled" },
    { "PotionReady", "Enabled" },
    { "RaidNotifications", "Enabled" },
    { "ReadyCheckConsumables", "Enabled" },
    { "Skinning", "LootRoll", "Enabled" },
    { "Skinning", "UIWidgets", "Enabled" },
    { "TargetedSpells", "Enabled" },
    { "TotemTracker", "Enabled" },
    { "VantusRune", "Enabled" },

    -- KeystoneHelper's container stays enabled (its page has no master
    -- switch); its three feature toggles are the keys that flipped.
    { "KeystoneHelper", "ResetEnabled" },
    { "KeystoneHelper", "RerollEnabled" },
    { "KeystoneHelper", "YourKeyEnabled" },
}

-- Root-level table, outside every AceDB namespace so AceDB never strips it.
-- It records each path this has already handled, NOT a single done flag: a flag
-- would silently skip any entry appended to the list in a later version, and
-- once that version's default has been saved a re-run cannot tell "left on"
-- from "switched off" any more. Per path, the record is exact and self-
-- maintaining -- adding an entry migrates it, on the one condition that the
-- entry lands in the same COMMIT that flips its default. Not the same release:
-- every commit here is live in game over the symlink, so a one-commit gap is
-- long enough for a reload to save the new default and destroy the signal.
local OPT_IN_RECORD = "ModuleDefaultsOptIn"

-- Returns the table holding the flipped key, creating empty parents on the way
-- down. Bails on a saved value that is not a table rather than clobbering it.
local function ResolveParentTable(profile, path)
    local tbl = profile
    for depth = 1, #path - 1 do
        local key = path[depth]
        local node = tbl[key]
        if node == nil then
            node = {}
            tbl[key] = node
        elseif type(node) ~= "table" then
            return nil
        end
        tbl = node
    end
    return tbl
end

function KE:MigrateModuleEnableDefaults()
    local sv = _G.KitnEssentialsDB
    if type(sv) ~= "table" then
        -- Fresh install. Nothing to preserve, but the record still has to land
        -- or the next login would read the brand-new profile as a legacy one
        -- and switch every module back on.
        sv = {}
        _G.KitnEssentialsDB = sv
    end
    local record = sv[OPT_IN_RECORD]
    if type(record) ~= "table" then
        record = {}
        sv[OPT_IN_RECORD] = record
    end

    local profiles = sv.profiles
    for i = 1, #FLIPPED_TO_OFF do
        local path = FLIPPED_TO_OFF[i]
        local id = table.concat(path, ".")
        if not record[id] then
            record[id] = true
            if type(profiles) == "table" then
                local key = path[#path]
                for _, profile in pairs(profiles) do
                    if type(profile) == "table" then
                        local parent = ResolveParentTable(profile, path)
                        if parent and parent[key] == nil then
                            parent[key] = true
                        end
                    end
                end
            end
        end
    end
end

-- Saved-value migrations inside blocks AceDB already registers. Three entry
-- shapes: a `block`/`old`/`new` rename, a `path` array whose last element is
-- converted in place, and a `merge` function that reads the whole profile,
-- for a setting folded together from two blocks. Same once-only, per-entry
-- marker as the enable-default migration above, but its own record table: an
-- id here names a migration, an id there is a dotted profile path, and one
-- table would leave a later reader unable to tell them apart.
local KEY_RENAME_RECORD = "KeyRenames"

-- `convert` turns the old saved value into the new one and is called with nil
-- for an absent key, because absent means the key sat at its OLD default and
-- AceDB stripped it at logout. What nil produces is the converter's decision,
-- not the loop's: a rename maps it to the new default, an in-place retirement
-- passes it through untouched.

-- Everything except the two retired modes passes straight through, nil
-- included: absent means the key sat at its default, and the default was never
-- one of these two.
local function RetireGroupModes(value)
    if value == "in_party" or value == "in_raid" then return "in_instance" end
    return value
end

local function DeleteKey() return nil end

local function SubTable(parent, key)
    local value = type(parent) == "table" and parent[key] or nil
    if type(value) == "table" then return value end
    return nil
end

-- For defaults changed after release. A profile that already holds the block
-- keeps the old value of every changed key it never set; a profile without the
-- block, and every profile made later, takes the new default. An import keeps
-- what it carries. `old` mirrors the block: a table value is filled leaf by
-- leaf, so a moved display keeps its saved offsets and pins only the rest.
local function PinOldDefaults(path, old)
    return function(profile, fromImport)
        if fromImport then return end
        local block = profile
        for i = 1, #path do
            block = SubTable(block, path[i])
            if not block then return end
        end
        for key, value in pairs(old) do
            if type(value) == "table" then
                if block[key] == nil then block[key] = {} end
                local saved = SubTable(block, key)
                if saved then
                    for leaf, leafValue in pairs(value) do
                        if saved[leaf] == nil then saved[leaf] = leafValue end
                    end
                end
            elseif block[key] == nil then
                block[key] = value
            end
        end
    end
end

-- Hide Zone Text was two settings. Automation's hid zone text only while
-- Automation was on; On-Screen Messages' only while that module was on and not
-- standing down for ElvUI. The merged setting is ticked exactly where one of
-- them was in effect. An import is converted only when it still carries the
-- old key: an export without it may tick Hide Zone Text with Automation off.
---@param profile table
---@param elvuiLoaded boolean
---@param fromImport boolean
---@return boolean|nil
function KE.ZoneTextCarryOver(profile, elvuiLoaded, fromImport)
    local messages = SubTable(SubTable(profile, "Skinning"), "Messages")
    local zone = SubTable(messages, "ZoneText")
    local oldHide = zone and zone.Hide
    if fromImport and oldHide == nil then return nil end

    local automation = SubTable(profile, "Automation")
    if automation and automation.Enabled == true and automation.HideZoneText == true then
        return true
    end
    if not (messages and messages.Enabled == true and oldHide == true) then return false end
    local useElvUI = SubTable(profile, "UseElvUI")
    local deferring = elvuiLoaded and not (useElvUI and useElvUI.Enabled == false)
    return not deferring
end

-- The migration specs run the appliers without C_AddOns.
local function ElvUILoaded()
    local addons = _G.C_AddOns
    return addons and addons.IsAddOnLoaded and addons.IsAddOnLoaded("ElvUI") == true or false
end

local function MergeZoneTextHide(profile, fromImport)
    local hidden = KE.ZoneTextCarryOver(profile, ElvUILoaded(), fromImport)
    if hidden == nil then return end
    if hidden and profile.Automation == nil then profile.Automation = {} end
    local automation = SubTable(profile, "Automation")
    if automation then automation.HideZoneText = hidden or nil end
    local zone = SubTable(SubTable(SubTable(profile, "Skinning"), "Messages"), "ZoneText")
    if zone then zone.Hide = nil end
end

local KEY_RENAMES = {
    {
        id = "CombatLogger.ScenarioTorghast->Scenario",
        block = "CombatLogger",
        old = "ScenarioTorghast",
        new = "Scenario",
        convert = function(value) return value == true end,
    },
    {
        id = "CombatLogger.DisableACLPrompt->PromptAdvanced",
        block = "CombatLogger",
        old = "DisableACLPrompt",
        new = "PromptAdvanced",
        -- The polarity flips: the old key stored "do not ask".
        convert = function(value) return value ~= true end,
    },
    {
        id = "CombatCross.AlwaysShow->Visibility",
        block = "CombatCross",
        old = "AlwaysShow",
        new = "Visibility",
        -- The boolean asked "show out of combat too", so its two states are
        -- exactly the two modes that replaced it.
        convert = function(value) return value == true and "always" or "in_combat" end,
    },
    -- in_party and in_raid retired in favour of in_instance, which answers the
    -- question both were reached for.
    --
    -- The master mode is not the only place a retired value hides: every cursor
    -- satellite carries its own VisibilityOverride through the same predicate,
    -- and one left unconverted falls through to the predicate's `return true`
    -- and shows always.
    {
        id = "Cursor.Visibility.RetireGroupModes",
        block = "Cursor",
        old = "Visibility",
        new = "Visibility",
        convert = RetireGroupModes,
    },
    {
        id = "Cursor.GCD.VisibilityOverride.RetireGroupModes",
        path = { "Cursor", "GCD", "VisibilityOverride" },
        convert = RetireGroupModes,
    },
    {
        id = "Cursor.Cast.VisibilityOverride.RetireGroupModes",
        path = { "Cursor", "Cast", "VisibilityOverride" },
        convert = RetireGroupModes,
    },
    {
        id = "Cursor.Trail.VisibilityOverride.RetireGroupModes",
        path = { "Cursor", "Trail", "VisibilityOverride" },
        convert = RetireGroupModes,
    },
    {
        id = "Cursor.Dispel.VisibilityOverride.RetireGroupModes",
        path = { "Cursor", "Dispel", "VisibilityOverride" },
        convert = RetireGroupModes,
    },
    {
        id = "Cursor.Taunt.VisibilityOverride.RetireGroupModes",
        path = { "Cursor", "Taunt", "VisibilityOverride" },
        convert = RetireGroupModes,
    },
    -- No reader: the class picker keeps its choice for the session only.
    -- Returning nil deletes the key: the loop stores whatever convert returns.
    {
        id = "NoMovementAlert.SpellEditorClass.Delete",
        block = "NoMovementAlert",
        old = "SpellEditorClass",
        new = "SpellEditorClass",
        convert = DeleteKey,
    },
    -- Saved blocks of removed modules. A one-element path resolves to the
    -- profile itself, so these delete a top-level block and create nothing.
    { id = "MissingBuffs.Delete",        path = { "MissingBuffs" },        convert = DeleteKey },
    { id = "BuffBars.Delete",            path = { "BuffBars" },            convert = DeleteKey },
    { id = "BuffIcons.Delete",           path = { "BuffIcons" },           convert = DeleteKey },
    { id = "ExternalsDefensives.Delete", path = { "ExternalsDefensives" }, convert = DeleteKey },
    { id = "MovementBuffs.Delete",       path = { "MovementBuffs" },       convert = DeleteKey },
    { id = "RacialsAnchor.Delete",       path = { "RacialsAnchor" },       convert = DeleteKey },
    { id = "HideBars.Delete",            path = { "HideBars" },            convert = DeleteKey },
    { id = "BloodlustTracker.Delete",    path = { "BloodlustTracker" },    convert = DeleteKey },
    { id = "PositionController.Delete",  path = { "PositionController" },  convert = DeleteKey },
    { id = "WorldMap.Delete",            path = { "WorldMap" },            convert = DeleteKey },
    { id = "TargetCastbar.Delete",       path = { "TargetCastbar" },       convert = DeleteKey },
    { id = "WindToolsGameBar.Delete",    path = { "WindToolsGameBar" },    convert = DeleteKey },
    { id = "DispelGlow.Delete",          path = { "DispelGlow" },          convert = DeleteKey },
    { id = "InnervateTracker.Delete",    path = { "InnervateTracker" },    convert = DeleteKey },
    { id = "MaintenanceTracker.Delete",  path = { "MaintenanceTracker" },  convert = DeleteKey },
    { id = "EbonMightHelper.Delete",     path = { "EbonMightHelper" },     convert = DeleteKey },
    { id = "BurningRush.Delete",         path = { "BurningRush" },         convert = DeleteKey },
    { id = "EbonMightTracker.Delete",    path = { "EbonMightTracker" },    convert = DeleteKey },
    { id = "PrescienceTracker.Delete",   path = { "PrescienceTracker" },   convert = DeleteKey },
    { id = "AugBuffsTracker.Delete",     path = { "AugBuffsTracker" },     convert = DeleteKey },
    { id = "MissingEnchants.Delete",     path = { "MissingEnchants" },     convert = DeleteKey },
    { id = "CursorCircle.Delete",        path = { "CursorCircle" },        convert = DeleteKey },
    { id = "DispelCursor.Delete",        path = { "DispelCursor" },        convert = DeleteKey },
    -- Keys of removed modules inside blocks that are still live.
    { id = "Skinning.Battlenet.Delete",   block = "Skinning", old = "Battlenet",   new = "Battlenet",   convert = DeleteKey },
    { id = "Skinning.ActionBars.Delete",  block = "Skinning", old = "ActionBars",  new = "ActionBars",  convert = DeleteKey },
    { id = "Skinning.Auras.Delete",       block = "Skinning", old = "Auras",       new = "Auras",       convert = DeleteKey },
    { id = "Skinning.UICleanup.Delete",   block = "Skinning", old = "UICleanup",   new = "UICleanup",   convert = DeleteKey },
    { id = "Skinning.MicroMenu.Delete",   block = "Skinning", old = "MicroMenu",   new = "MicroMenu",   convert = DeleteKey },
    { id = "Skinning.Mouseover.Delete",   block = "Skinning", old = "Mouseover",   new = "Mouseover",   convert = DeleteKey },
    { id = "Skinning.RaidManager.Delete", block = "Skinning", old = "RaidManager", new = "RaidManager", convert = DeleteKey },
    { id = "Skinning.Details.Delete",     block = "Skinning", old = "Details",     new = "Details",     convert = DeleteKey },
    { id = "Dungeons.InstanceReset.Delete", block = "Dungeons", old = "InstanceReset", new = "InstanceReset", convert = DeleteKey },
    { id = "Dungeons.DungeonTimers.Delete", block = "Dungeons", old = "DungeonTimers", new = "DungeonTimers", convert = DeleteKey },
    -- Typed cooldown lengths: lengths follow talents, and no box sets one.
    { id = "PartyBuffs.CooldownSeconds.Delete", block = "PartyBuffs", old = "CooldownSeconds", new = "CooldownSeconds", convert = DeleteKey },
    -- Blocks of modules folded into a replacement. These run before the
    -- replacement's own copy, so a block it never copied is lost with them.
    { id = "BossDebuffs.Delete", path = { "BossDebuffs" }, convert = DeleteKey },
    { id = "GatewayAlert.Delete", path = { "GatewayAlert" }, convert = DeleteKey },
    { id = "Dungeons.WarpDepleteForces.Delete", block = "Dungeons", old = "WarpDepleteForces", new = "WarpDepleteForces", convert = DeleteKey },
    { id = "ZoneText.HideMerge", merge = MergeZoneTextHide },
    {
        id = "Dungeons.HealerMana.PinPartyDefaults",
        merge = PinOldDefaults({ "Dungeons", "HealerMana" }, {
            DisableOnHealer = false,
            anchorFrameType = "UIPARENT",
            ParentFrame = "UIParent",
            Position = { AnchorFrom = "CENTER", AnchorTo = "CENTER", XOffset = -400, YOffset = 200 },
            IconSize = 24,
            NameFontSize = 14,
            NameYOffset = 2,
            ManaFontSize = 14,
            ManaYOffset = -2,
        }),
    },
    {
        id = "CCTracker.PinDefaults",
        merge = PinOldDefaults({ "CCTracker" }, { Position = { YOffset = 69 } }),
    },
    -- No reader: up to 15 enemies are always tracked.
    { id = "CCTracker.MaxEnemies.Delete", block = "CCTracker", old = "MaxEnemies", new = "MaxEnemies", convert = DeleteKey },
}

-- Resolves one entry against one profile: the table holding the key, the old
-- key and the new key. `block` names a top-level table and renames a key
-- inside it. `path` is the full path to a nested key and converts it where it
-- sits, which is the only way to reach something like
-- Cursor.GCD.VisibilityOverride -- `block` resolves one level and cannot see it.
local function ResolveRename(profile, entry)
    if entry.path then
        local key = entry.path[#entry.path]
        return ResolveParentTable(profile, entry.path), key, key
    end
    return profile[entry.block], entry.old, entry.new
end

-- The old key is cleared only when the two differ: an in-place conversion
-- would otherwise delete the value it just wrote.
local function ApplyRename(block, oldKey, newKey, convert)
    block[newKey] = convert(block[oldKey])
    if oldKey ~= newKey then block[oldKey] = nil end
end

--- Runs every rename on one profile table, ignoring the once-per-install
--- record. For an imported profile, which may already carry the new keys. An
--- absent old key is skipped, not converted: the new key may hold the user's
--- value, and absence resolves to the new default either way (a rename's
--- convert(nil) is the new default, an in-place or delete converter's is nil,
--- and FillProfileDefaults supplies the rest). A `merge` entry is told the
--- profile is an import and applies its own rule.
---@param profile table
function KE:MigrateProfileKeys(profile)
    if type(profile) ~= "table" then return end
    for i = 1, #KEY_RENAMES do
        local entry = KEY_RENAMES[i]
        if entry.merge then
            entry.merge(profile, true)
        else
            local block, oldKey, newKey = ResolveRename(profile, entry)
            if type(block) == "table" and block[oldKey] ~= nil then
                ApplyRename(block, oldKey, newKey, entry.convert)
            end
        end
    end
end

function KE:MigrateCombatLoggerKeys()
    local sv = _G.KitnEssentialsDB
    if type(sv) ~= "table" then
        -- Fresh install. Nothing to carry, but the stamp still has to land or
        -- the next login would convert the brand-new profile's absent old keys
        -- and overwrite what the user had just chosen.
        sv = {}
        _G.KitnEssentialsDB = sv
    end

    local record = sv[KEY_RENAME_RECORD]
    if type(record) ~= "table" then
        record = {}
        sv[KEY_RENAME_RECORD] = record
    end

    local profiles = sv.profiles
    for i = 1, #KEY_RENAMES do
        local entry = KEY_RENAMES[i]
        if not record[entry.id] then
            record[entry.id] = true
            if type(profiles) == "table" then
                for _, profile in pairs(profiles) do
                    if type(profile) == "table" and entry.merge then
                        entry.merge(profile, false)
                    elseif type(profile) == "table" then
                        local block, oldKey, newKey = ResolveRename(profile, entry)
                        -- Written whether or not the old key is present. Where
                        -- the converter maps an absent key to a default, AceDB
                        -- strips it again at logout; where it passes nil
                        -- through, nothing changes. Either way cheaper than a
                        -- second test.
                        if type(block) == "table" then
                            ApplyRename(block, oldKey, newKey, entry.convert)
                        end
                    end
                end
            end
        end
    end
end

---------------------------------------------------------------------------------
-- Per-Character Store
---------------------------------------------------------------------------------
-- Per-character data lives in KitnEssentialsCharDB, so a login loads one
-- character's data instead of every character's. CHAR_STORE_KEYS are the chat
-- keys moved out of AceDB's char section; other keys are written there directly.

local CHAR_STORE_KEYS = { "ChatHistory", "ChatTypingHistory" }

---@param create boolean?
---@return table|nil
function KE:GetCharStore(create)
    local store = _G.KitnEssentialsCharDB
    if type(store) == "table" then return store end
    if not create then return nil end
    store = {}
    _G.KitnEssentialsCharDB = store
    return store
end

local function IsFilled(value)
    return type(value) == "table" and next(value) ~= nil
end

-- AceDB's raw account table and the current character's key, or nil. Indexing
-- AceDB's char section would create an entry; without the key every entry
-- would count as another character's.
local function AccountChars(db)
    local sv = db and db.sv
    local charKey = db and db.keys and db.keys.char
    if type(sv) ~= "table" or type(sv.char) ~= "table" or not charKey then return nil end
    return sv, charKey
end

-- Absence means done, so no record stamp is needed.
function KE:MigrateChatHistoryToCharStore()
    local sv, charKey = AccountChars(self.db)
    if not sv then return end
    local account = sv.char[charKey]
    if type(account) ~= "table" then return end

    for i = 1, #CHAR_STORE_KEYS do
        local key = CHAR_STORE_KEYS[i]
        local rows = account[key]
        if IsFilled(rows) then
            local store = self:GetCharStore(true)
            -- A filled store means an older version wrote the account copy
            -- after the move; the store is kept.
            if store and not IsFilled(store[key]) then store[key] = rows end
        end
        account[key] = nil
    end

    if next(account) == nil then sv.char[charKey] = nil end
    if next(sv.char) == nil then sv.char = nil end
end

---@return number characters
---@return number lines
function KE:ClearOtherCharsChatHistory()
    local sv = AccountChars(self.db)
    local identity = self:GetPlayerIdentityParts()
    if not (sv and identity) then return 0, 0 end

    local characters, lines = 0, 0
    for key, entry in pairs(sv.char) do
        if self:ClassifyLegacyCharacterRecord(key, entry, identity) == "other" then
            local removed = false
            for i = 1, #CHAR_STORE_KEYS do
                local storeKey = CHAR_STORE_KEYS[i]
                local rows = entry[storeKey]
                if rows ~= nil then
                    -- Every entry, not #rows: a saved list can hold non-array keys.
                    if type(rows) == "table" then
                        for _ in pairs(rows) do lines = lines + 1 end
                    end
                    entry[storeKey] = nil
                    removed = true
                end
            end
            if removed then characters = characters + 1 end
            if next(entry) == nil then sv.char[key] = nil end
        end
    end
    if next(sv.char) == nil then sv.char = nil end
    return characters, lines
end

---------------------------------------------------------------------------------
-- Stale Chat Cleanup
---------------------------------------------------------------------------------

local STALE_CHAT_SECONDS = 90 * 24 * 60 * 60

-- Stale only when every saved row, under any key, carries a readable numeric
-- time and the newest is older than maxAge. A row that cannot be dated keeps
-- the character: a secret, missing or non-numeric time is not a date.
local function IsStale(rows, now, maxAge)
    if KE:IsSecretValue(rows) or type(rows) ~= "table" then return false end
    local newest
    for _, row in pairs(rows) do
        if KE:IsSecretValue(row) or type(row) ~= "table" then return false end
        local stamp = row.time
        if KE:IsSecretValue(stamp) or type(stamp) ~= "number" or stamp ~= stamp then
            return false
        end
        if newest == nil or stamp > newest then newest = stamp end
    end
    return newest ~= nil and now - newest > maxAge
end

-- Other characters only; per-character files are out of reach here. AceDB's
-- logout pass drops the entries this leaves empty.
function KE:ClearStaleChatHistory()
    local sv = AccountChars(self.db)
    local identity = self:GetPlayerIdentityParts()
    if not (sv and identity) then return end

    local now
    if GetServerTime then now = GetServerTime() end
    if KE:IsSecretValue(now) or type(now) ~= "number" then
        if not time then return end
        now = time()
        if KE:IsSecretValue(now) or type(now) ~= "number" then return end
    end

    local cleared = 0
    for key, entry in pairs(sv.char) do
        if self:ClassifyLegacyCharacterRecord(key, entry, identity) == "other"
            and IsStale(entry.ChatHistory, now, STALE_CHAT_SECONDS) then
            entry.ChatHistory, entry.ChatTypingHistory = nil, nil
            cleared = cleared + 1
        end
    end
    if cleared > 0 then
        self:Print(string.format("Removed saved chat older than 90 days for %d characters.", cleared))
    end
end
