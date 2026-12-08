--!nonstrict
-- Tuning data. Big sections live in child ModuleScripts (script.Pets, script.Eggs, ...); helpers below.
local Config = {
    ["Version"] = 2,
    ["GameName"] = "Steal The XMas",
    ["WorldName"] = "Jinglewild Run",
    ["ResearchDate"] = "2026-12-02",
    ["Starting"] = {
        ["Cash"] = 50,
        ["Uncollected"] = 0,
        ["Speed"] = 0,
        ["Rebirths"] = 0,
        ["TreadmillTier"] = 1,
        ["Slots"] = 6,
        ["Hatchers"] = 2,
        ["HouseTier"] = 1,
        ["LauncherTier"] = 1,
        ["TutorialStep"] = 1,
        ["BoostSeconds"] = 0,
    },
    ["Palette"] = {
        ["Snow"] = { 238, 247, 255 },
        ["Ice"] = { 100, 207, 239 },
        ["Night"] = { 15, 29, 47 },
        ["Panel"] = { 24, 43, 62 },
        ["Pine"] = { 36, 127, 95 },
        ["Red"] = { 211, 64, 82 },
        ["Gold"] = { 255, 202, 91 },
        ["Cream"] = { 255, 235, 201 },
        ["Cocoa"] = { 133, 80, 54 },
        ["Mint"] = { 133, 235, 191 },
        ["Lilac"] = { 180, 155, 242 },
        ["Ink"] = { 23, 31, 45 },
    },
    ["Server"] = {
        ["MaxPlayers"] = 8,
        ["IncomeTickSeconds"] = 1,
        ["AITickSeconds"] = 0.1,
        ["StateTickSeconds"] = 0.25,
        ["RemoteBurst"] = 12,
        ["RemoteRefillPerSecond"] = 6,
        ["MaxStringLength"] = 64,
        ["MaxPayloadFields"] = 6,
        ["InteractionDistance"] = 8,
        ["ChannelCheckSeconds"] = 0.1,
        ["MovementSampleSeconds"] = 0.1,
        ["MovementWindowSeconds"] = 2,
        ["MovementToleranceStuds"] = 6,
        ["MaxCash"] = 1000000000000,
        ["MaxUncollected"] = 1000000000000,
        ["MaxRewardQueue"] = 32,
        ["MaxActiveTutorialGuardians"] = 8,
    },
    ["Speed"] = {
        ["Start"] = 0,
        ["Cap"] = 200000, -- 2026-12-07: 200k (B15 165k Speedet kér)
        ["BaseWalkSpeed"] = 22,
        ["SqrtFactor"] = 1.3,
        ["MaxWalkBonus"] = 130,
        ["CarryMultiplier"] = 0.92,
        -- 10000 Speed felett (ahol a MaxWalkBonus betelik) a futás tovább gyorsul, lassabban: + ExtraSqrtFactor * sqrt(S - 10000)
        ["ExtraSqrtFactor"] = 0.4,
        ["TrainingTickSeconds"] = 0.25,
        -- Economy V3: csökkenő hozamú Speed-munka (design/ECONOMY_V3.md 2.2)
        ["SoftCapScale"] = 2000,
        ["OnlineWorkPerSecond"] = 0.08,
        ["RunTrainingFactor"] = 0.35,
        ["LoopTrainingFactor"] = 1.10,
        ["MaxWorkPerSecondByBiome"] = { 0.50, 0.85, 1.60, 2.00, 2.40, 3.20, 4.27, 5.33, 6.40, 7.47, 8.53, 9.60, 10.67, 11.73, 12.80 },
        ["RebirthWorkAdd"] = 0.10,
        ["RunTrainingPerSecond"] = 0.2,
        ["MinRunDisplacementPerSecond"] = 8,
        ["MaxRunTrainingPerSessionSecond"] = 0.2,
        ["ArenaWalkSpeed"] = 32,
        ["JumpHeight"] = 5,
        ["PaidMultiplierCap"] = 3,
        ["GateEjectZOffset"] = -8,
        ["GateCheckSeconds"] = 0.1,
        ["PrecisionMaxWalkSpeed"] = 32,
        ["TrainingTickMaxElapsedSeconds"] = 2,
    },
    ["Treadmills"] = {
        {
            ["Id"] = "T1",
            ["Name"] = "Wool Runner",
            ["Price"] = 0,
            ["SpeedPerSecond"] = 0.40,
            ["RequiredBiome"] = 1,
            ["Model"] = "Treadmill1",
            ["PreservedOnRebirth"] = true,
        },
        {
            ["Id"] = "T2",
            ["Name"] = "Ribbon Runner",
            ["Price"] = 300,
            ["SpeedPerSecond"] = 0.50,
            ["RequiredBiome"] = 1,
            ["Model"] = "Treadmill2",
            ["PreservedOnRebirth"] = true,
        },
        {
            ["Id"] = "T3",
            ["Name"] = "Peppermint Drive",
            ["Price"] = 6000,
            ["SpeedPerSecond"] = 0.90,
            ["RequiredBiome"] = 2,
            ["Model"] = "Treadmill3",
            ["PreservedOnRebirth"] = true,
        },
        {
            ["Id"] = "T4",
            ["Name"] = "Glacier Belt",
            ["Price"] = 150000,
            ["SpeedPerSecond"] = 1.80,
            ["RequiredBiome"] = 3,
            ["Model"] = "Treadmill4",
            ["PreservedOnRebirth"] = true,
        },
        {
            ["Id"] = "T5",
            ["Name"] = "Aurora Motor",
            ["Price"] = 3000000,
            ["SpeedPerSecond"] = 2.40,
            ["RequiredBiome"] = 4,
            ["Model"] = "Treadmill5",
            ["PreservedOnRebirth"] = true,
        },
        {
            ["Id"] = "T6",
            ["Name"] = "Northstar Engine",
            ["Price"] = 40000000,
            ["SpeedPerSecond"] = 3.00,
            ["RequiredBiome"] = 5,
            ["Model"] = "Treadmill6",
            ["PreservedOnRebirth"] = true,
        },
    },
    ["Map"] = require(script.Map),
    ["Biomes"] = {
        {
            ["Id"] = "B1",
            ["Name"] = "Tinsel Meadow",
            ["Index"] = 1,
            ["ZMin"] = 200,
            ["ZMax"] = 800,
            ["Position"] = { 0, -1, 500.0 },
            ["Size"] = { 480, 2, 600 },
            ["RequiredSpeed"] = 0,
            ["RequiredRebirth"] = 0,
            ["GatePosition"] = { 0, 10, 200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -128, 0, 410.0 },
                { 128, 0, 410.0 },
                { -176, 0, 620.0 },
                { 176, 0, 620.0 },
                { -100, 0, 512 },
                { 100, 0, 512 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B1-N1",
                    ["Position"] = { -128, 0, 410 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G1",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B1-N2",
                    ["Position"] = { 128, 0, 410 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G1",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B1-N3",
                    ["Position"] = { -176, 0, 620 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G1",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B1-N4",
                    ["Position"] = { 176, 0, 620 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G1",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B1-N5",
                    ["Position"] = { -100, 0, 512 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G1",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B1-N6",
                    ["Position"] = { 100, 0, 512 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G1",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G1",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 12,
            ["Guardian"] = "G1",
            ["AmbientRGB"] = { 36, 127, 95 },
            ["GroundMaterial"] = "Snow",
            ["RecoveryNestsPerPlayer"] = 1,
        },
        {
            ["Id"] = "B2",
            ["Name"] = "Peppermint Pass",
            ["Index"] = 2,
            ["ZMin"] = 800,
            ["ZMax"] = 1600,
            ["Position"] = { 0, -1, 1200.0 },
            ["Size"] = { 480, 2, 800 },
            ["RequiredSpeed"] = 500,
            ["RequiredRebirth"] = 0,
            ["GatePosition"] = { 0, 10, 800 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -128, 0, 1080.0 },
                { 128, 0, 1080.0 },
                { -176, 0, 1360.0 },
                { 176, 0, 1360.0 },
                { -100, 0, 1216 },
                { 100, 0, 1216 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B2-N1",
                    ["Position"] = { -128, 0, 1080 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G2",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B2-N2",
                    ["Position"] = { 128, 0, 1080 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G2",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B2-N3",
                    ["Position"] = { -176, 0, 1360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G2",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B2-N4",
                    ["Position"] = { 176, 0, 1360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G2",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B2-N5",
                    ["Position"] = { -100, 0, 1216 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G2",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B2-N6",
                    ["Position"] = { 100, 0, 1216 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G2",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G2",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 18,
            ["Guardian"] = "G2",
            ["AmbientRGB"] = { 211, 64, 82 },
            ["GroundMaterial"] = "Snow",
            ["RecoveryNestsPerPlayer"] = 1,
        },
        {
            ["Id"] = "B3",
            ["Name"] = "Glacier Lanterns",
            ["Index"] = 3,
            ["ZMin"] = 1600,
            ["ZMax"] = 2600,
            ["Position"] = { 0, -1, 2100.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 2500,
            ["RequiredRebirth"] = 0,
            ["GatePosition"] = { 0, 10, 1600 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -128, 0, 1950.0 },
                { 128, 0, 1950.0 },
                { -176, 0, 2300.0 },
                { 176, 0, 2300.0 },
                { -100, 0, 2120 },
                { 100, 0, 2120 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B3-N1",
                    ["Position"] = { -128, 0, 1950 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G3",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B3-N2",
                    ["Position"] = { 128, 0, 1950 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G3",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B3-N3",
                    ["Position"] = { -176, 0, 2300 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G3",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B3-N4",
                    ["Position"] = { 176, 0, 2300 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G3",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B3-N5",
                    ["Position"] = { -100, 0, 2120 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G3",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B3-N6",
                    ["Position"] = { 100, 0, 2120 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G3",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G3",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 25,
            ["Guardian"] = "G3",
            ["AmbientRGB"] = { 100, 207, 239 },
            ["GroundMaterial"] = "Ice",
            ["RecoveryNestsPerPlayer"] = 1,
        },
        {
            ["Id"] = "B4",
            ["Name"] = "Gingerclock Ridge",
            ["Index"] = 4,
            ["ZMin"] = 2600,
            ["ZMax"] = 3800,
            ["Position"] = { 0, -1, 3200.0 },
            ["Size"] = { 480, 2, 1200 },
            ["RequiredSpeed"] = 8000,
            ["RequiredRebirth"] = 0,
            ["GatePosition"] = { 0, 10, 2600 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -128, 0, 3020.0 },
                { 128, 0, 3020.0 },
                { -176, 0, 3440.0 },
                { 176, 0, 3440.0 },
                { -100, 0, 3224 },
                { 100, 0, 3224 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B4-N1",
                    ["Position"] = { -128, 0, 3020 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G4",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B4-N2",
                    ["Position"] = { 128, 0, 3020 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G4",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B4-N3",
                    ["Position"] = { -176, 0, 3440 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G4",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B4-N4",
                    ["Position"] = { 176, 0, 3440 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G4",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B4-N5",
                    ["Position"] = { -100, 0, 3224 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G4",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B4-N6",
                    ["Position"] = { 100, 0, 3224 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G4",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G4",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 35,
            ["Guardian"] = "G4",
            ["AmbientRGB"] = { 133, 80, 54 },
            ["GroundMaterial"] = "Snow",
            ["RecoveryNestsPerPlayer"] = 1,
        },
        {
            ["Id"] = "B5",
            ["Name"] = "Aurora Crown",
            ["Index"] = 5,
            ["ZMin"] = 3800,
            ["ZMax"] = 5200,
            ["Position"] = { 0, -1, 4500.0 },
            ["Size"] = { 480, 2, 1400 },
            ["RequiredSpeed"] = 18000,
            ["RequiredRebirth"] = 0,
            ["GatePosition"] = { 0, 10, 3800 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -128, 0, 4290.0 },
                { 128, 0, 4290.0 },
                { -176, 0, 4780.0 },
                { 176, 0, 4780.0 },
                { -100, 0, 4528 },
                { 100, 0, 4528 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B5-N1",
                    ["Position"] = { -128, 0, 4290 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G5",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B5-N2",
                    ["Position"] = { 128, 0, 4290 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G5",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B5-N3",
                    ["Position"] = { -176, 0, 4780 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G5",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B5-N4",
                    ["Position"] = { 176, 0, 4780 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G5",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B5-N5",
                    ["Position"] = { -100, 0, 4528 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G5",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B5-N6",
                    ["Position"] = { 100, 0, 4528 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G5",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G5",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G5",
            ["AmbientRGB"] = { 180, 155, 242 },
            ["GroundMaterial"] = "Snow",
            ["RecoveryNestsPerPlayer"] = 1,
        },
        {
            ["Id"] = "B6",
            ["Name"] = "Moonlit Timberyard",
            ["Index"] = 6,
            ["ZMin"] = 5200,
            ["ZMax"] = 6200,
            ["Position"] = { 0, -1, 5700.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 26000,
            ["RequiredRebirth"] = 5,
            ["GatePosition"] = { 0, 10, 5200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -110, 0, 5360 },
                { 110, 0, 5420 },
                { -180, 0, 5560 },
                { 180, 0, 5630 },
                { -110, 0, 5770 },
                { 110, 0, 5850 },
                { -180, 0, 5990 },
                { 180, 0, 6050 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B6-N1",
                    ["Position"] = { -110, 0, 5360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B6-N2",
                    ["Position"] = { 110, 0, 5420 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B6-N3",
                    ["Position"] = { -180, 0, 5560 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B6-N4",
                    ["Position"] = { 180, 0, 5630 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B6-N5",
                    ["Position"] = { -110, 0, 5770 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B6-N6",
                    ["Position"] = { 110, 0, 5850 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B6-N7",
                    ["Position"] = { -180, 0, 5990 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B6-N8",
                    ["Position"] = { 180, 0, 6050 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G6",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G6",
            ["AmbientRGB"] = { 45, 70, 91 },
            ["GroundMaterial"] = "Snow",
            ["RecoveryNestsPerPlayer"] = 1,
            ["Palette"] = {
                { 45, 70, 91 },
                { 179, 211, 222 },
                { 220, 159, 83 },
            },
            ["Lighting"] = {
                ["ClockTime"] = 21,
                ["Brightness"] = 2,
                ["Ambient"] = { 90, 118, 148 },
                ["FogColor"] = { 125, 157, 181 },
                ["FogStart"] = 220,
                ["FogEnd"] = 780,
            },
            ["Landmark"] = "Crescent Sawmill",
        },
        {
            ["Id"] = "B7",
            ["Name"] = "Frostbell Harbor",
            ["Index"] = 7,
            ["ZMin"] = 6200,
            ["ZMax"] = 7200,
            ["Position"] = { 0, -1, 6700.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 35000,
            ["RequiredRebirth"] = 6,
            ["GatePosition"] = { 0, 10, 6200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -110, 0, 6360 },
                { 110, 0, 6420 },
                { -180, 0, 6560 },
                { 180, 0, 6630 },
                { -110, 0, 6770 },
                { 110, 0, 6850 },
                { -180, 0, 6990 },
                { 180, 0, 7050 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B7-N1",
                    ["Position"] = { -110, 0, 6360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B7-N2",
                    ["Position"] = { 110, 0, 6420 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B7-N3",
                    ["Position"] = { -180, 0, 6560 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B7-N4",
                    ["Position"] = { 180, 0, 6630 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B7-N5",
                    ["Position"] = { -110, 0, 6770 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B7-N6",
                    ["Position"] = { 110, 0, 6850 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B7-N7",
                    ["Position"] = { -180, 0, 6990 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B7-N8",
                    ["Position"] = { 180, 0, 7050 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G7",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G7",
            ["AmbientRGB"] = { 30, 78, 106 },
            ["GroundMaterial"] = "Ice",
            ["RecoveryNestsPerPlayer"] = 1,
            ["Palette"] = {
                { 30, 78, 106 },
                { 143, 222, 237 },
                { 244, 208, 122 },
            },
            ["Lighting"] = {
                ["ClockTime"] = 18,
                ["Brightness"] = 2,
                ["Ambient"] = { 89, 134, 165 },
                ["FogColor"] = { 148, 196, 218 },
                ["FogStart"] = 250,
                ["FogEnd"] = 850,
            },
            ["Landmark"] = "Bell Lighthouse",
        },
        {
            ["Id"] = "B8",
            ["Name"] = "Velvet Toyworks",
            ["Index"] = 8,
            ["ZMin"] = 7200,
            ["ZMax"] = 8200,
            ["Position"] = { 0, -1, 7700.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 45000,
            ["RequiredRebirth"] = 7,
            ["GatePosition"] = { 0, 10, 7200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -110, 0, 7360 },
                { 110, 0, 7420 },
                { -180, 0, 7560 },
                { 180, 0, 7630 },
                { -110, 0, 7770 },
                { 110, 0, 7850 },
                { -180, 0, 7990 },
                { 180, 0, 8050 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B8-N1",
                    ["Position"] = { -110, 0, 7360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B8-N2",
                    ["Position"] = { 110, 0, 7420 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B8-N3",
                    ["Position"] = { -180, 0, 7560 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B8-N4",
                    ["Position"] = { 180, 0, 7630 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B8-N5",
                    ["Position"] = { -110, 0, 7770 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B8-N6",
                    ["Position"] = { 110, 0, 7850 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B8-N7",
                    ["Position"] = { -180, 0, 7990 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B8-N8",
                    ["Position"] = { 180, 0, 8050 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G8",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G8",
            ["AmbientRGB"] = { 116, 35, 66 },
            ["GroundMaterial"] = "Fabric",
            ["RecoveryNestsPerPlayer"] = 1,
            ["Palette"] = {
                { 116, 35, 66 },
                { 232, 183, 166 },
                { 88, 169, 144 },
            },
            ["Lighting"] = {
                ["ClockTime"] = 16,
                ["Brightness"] = 2,
                ["Ambient"] = { 155, 112, 121 },
                ["FogColor"] = { 210, 170, 179 },
                ["FogStart"] = 300,
                ["FogEnd"] = 900,
            },
            ["Landmark"] = "Windup Carousel",
        },
        {
            ["Id"] = "B9",
            ["Name"] = "Carolglass Conservatory",
            ["Index"] = 9,
            ["ZMin"] = 8200,
            ["ZMax"] = 9200,
            ["Position"] = { 0, -1, 8700.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 56000,
            ["RequiredRebirth"] = 8,
            ["GatePosition"] = { 0, 10, 8200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -110, 0, 8360 },
                { 110, 0, 8420 },
                { -180, 0, 8560 },
                { 180, 0, 8630 },
                { -110, 0, 8770 },
                { 110, 0, 8850 },
                { -180, 0, 8990 },
                { 180, 0, 9050 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B9-N1",
                    ["Position"] = { -110, 0, 8360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B9-N2",
                    ["Position"] = { 110, 0, 8420 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B9-N3",
                    ["Position"] = { -180, 0, 8560 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B9-N4",
                    ["Position"] = { 180, 0, 8630 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B9-N5",
                    ["Position"] = { -110, 0, 8770 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B9-N6",
                    ["Position"] = { 110, 0, 8850 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B9-N7",
                    ["Position"] = { -180, 0, 8990 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B9-N8",
                    ["Position"] = { 180, 0, 9050 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G9",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G9",
            ["AmbientRGB"] = { 42, 116, 99 },
            ["GroundMaterial"] = "Glass",
            ["RecoveryNestsPerPlayer"] = 1,
            ["Palette"] = {
                { 42, 116, 99 },
                { 170, 230, 205 },
                { 244, 229, 171 },
            },
            ["Lighting"] = {
                ["ClockTime"] = 10,
                ["Brightness"] = 2,
                ["Ambient"] = { 141, 181, 167 },
                ["FogColor"] = { 187, 222, 207 },
                ["FogStart"] = 320,
                ["FogEnd"] = 950,
            },
            ["Landmark"] = "Glasspipe Organ",
        },
        {
            ["Id"] = "B10",
            ["Name"] = "Prismcoal Caverns",
            ["Index"] = 10,
            ["ZMin"] = 9200,
            ["ZMax"] = 10200,
            ["Position"] = { 0, -1, 9700.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 68000,
            ["RequiredRebirth"] = 9,
            ["GatePosition"] = { 0, 10, 9200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -110, 0, 9360 },
                { 110, 0, 9420 },
                { -180, 0, 9560 },
                { 180, 0, 9630 },
                { -110, 0, 9770 },
                { 110, 0, 9850 },
                { -180, 0, 9990 },
                { 180, 0, 10050 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B10-N1",
                    ["Position"] = { -110, 0, 9360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B10-N2",
                    ["Position"] = { 110, 0, 9420 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B10-N3",
                    ["Position"] = { -180, 0, 9560 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B10-N4",
                    ["Position"] = { 180, 0, 9630 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B10-N5",
                    ["Position"] = { -110, 0, 9770 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B10-N6",
                    ["Position"] = { 110, 0, 9850 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B10-N7",
                    ["Position"] = { -180, 0, 9990 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B10-N8",
                    ["Position"] = { 180, 0, 10050 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G10",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G10",
            ["AmbientRGB"] = { 39, 38, 63 },
            ["GroundMaterial"] = "Rock",
            ["RecoveryNestsPerPlayer"] = 1,
            ["Palette"] = {
                { 39, 38, 63 },
                { 125, 104, 210 },
                { 111, 226, 245 },
            },
            ["Lighting"] = {
                ["ClockTime"] = 0,
                ["Brightness"] = 2,
                ["Ambient"] = { 73, 71, 108 },
                ["FogColor"] = { 91, 87, 136 },
                ["FogStart"] = 180,
                ["FogEnd"] = 650,
            },
            ["Landmark"] = "Prism Drill",
        },
        {
            ["Id"] = "B11",
            ["Name"] = "Cloudsleigh Causeway",
            ["Index"] = 11,
            ["ZMin"] = 10200,
            ["ZMax"] = 11200,
            ["Position"] = { 0, -1, 10700.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 82000,
            ["RequiredRebirth"] = 10,
            ["GatePosition"] = { 0, 10, 10200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -110, 0, 10360 },
                { 110, 0, 10420 },
                { -180, 0, 10560 },
                { 180, 0, 10630 },
                { -110, 0, 10770 },
                { 110, 0, 10850 },
                { -180, 0, 10990 },
                { 180, 0, 11050 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B11-N1",
                    ["Position"] = { -110, 0, 10360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B11-N2",
                    ["Position"] = { 110, 0, 10420 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B11-N3",
                    ["Position"] = { -180, 0, 10560 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B11-N4",
                    ["Position"] = { 180, 0, 10630 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B11-N5",
                    ["Position"] = { -110, 0, 10770 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B11-N6",
                    ["Position"] = { 110, 0, 10850 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B11-N7",
                    ["Position"] = { -180, 0, 10990 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B11-N8",
                    ["Position"] = { 180, 0, 11050 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G11",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G11",
            ["AmbientRGB"] = { 128, 174, 218 },
            ["GroundMaterial"] = "Snow",
            ["RecoveryNestsPerPlayer"] = 1,
            ["Palette"] = {
                { 128, 174, 218 },
                { 235, 239, 255 },
                { 238, 185, 225 },
            },
            ["Lighting"] = {
                ["ClockTime"] = 8,
                ["Brightness"] = 2,
                ["Ambient"] = { 177, 193, 221 },
                ["FogColor"] = { 208, 220, 245 },
                ["FogStart"] = 300,
                ["FogEnd"] = 1000,
            },
            ["Landmark"] = "Cloudsleigh Dock",
        },
        {
            ["Id"] = "B12",
            ["Name"] = "Northmail Citadel",
            ["Index"] = 12,
            ["ZMin"] = 11200,
            ["ZMax"] = 12200,
            ["Position"] = { 0, -1, 11700.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 98000,
            ["RequiredRebirth"] = 11,
            ["GatePosition"] = { 0, 10, 11200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -110, 0, 11360 },
                { 110, 0, 11420 },
                { -180, 0, 11560 },
                { 180, 0, 11630 },
                { -110, 0, 11770 },
                { 110, 0, 11850 },
                { -180, 0, 11990 },
                { 180, 0, 12050 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B12-N1",
                    ["Position"] = { -110, 0, 11360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B12-N2",
                    ["Position"] = { 110, 0, 11420 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B12-N3",
                    ["Position"] = { -180, 0, 11560 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B12-N4",
                    ["Position"] = { 180, 0, 11630 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B12-N5",
                    ["Position"] = { -110, 0, 11770 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B12-N6",
                    ["Position"] = { 110, 0, 11850 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B12-N7",
                    ["Position"] = { -180, 0, 11990 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B12-N8",
                    ["Position"] = { 180, 0, 12050 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G12",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G12",
            ["AmbientRGB"] = { 151, 43, 53 },
            ["GroundMaterial"] = "Brick",
            ["RecoveryNestsPerPlayer"] = 1,
            ["Palette"] = {
                { 151, 43, 53 },
                { 239, 221, 185 },
                { 69, 103, 140 },
            },
            ["Lighting"] = {
                ["ClockTime"] = 15,
                ["Brightness"] = 2,
                ["Ambient"] = { 168, 139, 128 },
                ["FogColor"] = { 204, 183, 167 },
                ["FogStart"] = 260,
                ["FogEnd"] = 850,
            },
            ["Landmark"] = "Wish Sorting Tower",
        },
        {
            ["Id"] = "B13",
            ["Name"] = "Solstice Observatory",
            ["Index"] = 13,
            ["ZMin"] = 12200,
            ["ZMax"] = 13200,
            ["Position"] = { 0, -1, 12700.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 118000,
            ["RequiredRebirth"] = 12,
            ["GatePosition"] = { 0, 10, 12200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -110, 0, 12360 },
                { 110, 0, 12420 },
                { -180, 0, 12560 },
                { 180, 0, 12630 },
                { -110, 0, 12770 },
                { 110, 0, 12850 },
                { -180, 0, 12990 },
                { 180, 0, 13050 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B13-N1",
                    ["Position"] = { -110, 0, 12360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B13-N2",
                    ["Position"] = { 110, 0, 12420 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B13-N3",
                    ["Position"] = { -180, 0, 12560 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B13-N4",
                    ["Position"] = { 180, 0, 12630 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B13-N5",
                    ["Position"] = { -110, 0, 12770 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B13-N6",
                    ["Position"] = { 110, 0, 12850 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B13-N7",
                    ["Position"] = { -180, 0, 12990 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B13-N8",
                    ["Position"] = { 180, 0, 13050 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G13",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G13",
            ["AmbientRGB"] = { 28, 35, 83 },
            ["GroundMaterial"] = "Slate",
            ["RecoveryNestsPerPlayer"] = 1,
            ["Palette"] = {
                { 28, 35, 83 },
                { 158, 149, 230 },
                { 255, 215, 136 },
            },
            ["Lighting"] = {
                ["ClockTime"] = 23,
                ["Brightness"] = 2,
                ["Ambient"] = { 89, 91, 147 },
                ["FogColor"] = { 105, 107, 161 },
                ["FogStart"] = 280,
                ["FogEnd"] = 950,
            },
            ["Landmark"] = "Solstice Orrery",
        },
        {
            ["Id"] = "B14",
            ["Name"] = "Winterrose Sanctuary",
            ["Index"] = 14,
            ["ZMin"] = 13200,
            ["ZMax"] = 14200,
            ["Position"] = { 0, -1, 13700.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 140000,
            ["RequiredRebirth"] = 13,
            ["GatePosition"] = { 0, 10, 13200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -110, 0, 13360 },
                { 110, 0, 13420 },
                { -180, 0, 13560 },
                { 180, 0, 13630 },
                { -110, 0, 13770 },
                { 110, 0, 13850 },
                { -180, 0, 13990 },
                { 180, 0, 14050 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B14-N1",
                    ["Position"] = { -110, 0, 13360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B14-N2",
                    ["Position"] = { 110, 0, 13420 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B14-N3",
                    ["Position"] = { -180, 0, 13560 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B14-N4",
                    ["Position"] = { 180, 0, 13630 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B14-N5",
                    ["Position"] = { -110, 0, 13770 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B14-N6",
                    ["Position"] = { 110, 0, 13850 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B14-N7",
                    ["Position"] = { -180, 0, 13990 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B14-N8",
                    ["Position"] = { 180, 0, 14050 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G14",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G14",
            ["AmbientRGB"] = { 95, 44, 99 },
            ["GroundMaterial"] = "Grass",
            ["RecoveryNestsPerPlayer"] = 1,
            ["Palette"] = {
                { 95, 44, 99 },
                { 231, 153, 183 },
                { 198, 231, 217 },
            },
            ["Lighting"] = {
                ["ClockTime"] = 7,
                ["Brightness"] = 2,
                ["Ambient"] = { 171, 130, 167 },
                ["FogColor"] = { 212, 178, 204 },
                ["FogStart"] = 240,
                ["FogEnd"] = 800,
            },
            ["Landmark"] = "Roseglass Pavilion",
        },
        {
            ["Id"] = "B15",
            ["Name"] = "Everlight Frontier",
            ["Index"] = 15,
            ["ZMin"] = 14200,
            ["ZMax"] = 15200,
            ["Position"] = { 0, -1, 14700.0 },
            ["Size"] = { 480, 2, 1000 },
            ["RequiredSpeed"] = 165000,
            ["RequiredRebirth"] = 14,
            ["GatePosition"] = { 0, 10, 14200 },
            ["GateSize"] = { 480, 20, 2 },
            ["Nests"] = {
                { -110, 0, 14360 },
                { 110, 0, 14420 },
                { -180, 0, 14560 },
                { 180, 0, 14630 },
                { -110, 0, 14770 },
                { 110, 0, 14850 },
                { -180, 0, 14990 },
                { 180, 0, 15050 },
            },
            ["NestDefs"] = {
                {
                    ["Id"] = "B15-N1",
                    ["Position"] = { -110, 0, 14360 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B15-N2",
                    ["Position"] = { 110, 0, 14420 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B15-N3",
                    ["Position"] = { -180, 0, 14560 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B15-N4",
                    ["Position"] = { 180, 0, 14630 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B15-N5",
                    ["Position"] = { -110, 0, 14770 },
                    ["EggTable"] = "Standard",
                    ["Guards"] = {
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                    },
                },
                {
                    ["Id"] = "B15-N6",
                    ["Position"] = { 110, 0, 14850 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B15-N7",
                    ["Position"] = { -180, 0, 14990 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
                {
                    ["Id"] = "B15-N8",
                    ["Position"] = { 180, 0, 15050 },
                    ["EggTable"] = "Multi",
                    ["Guards"] = {
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Pursuer",
                            ["Offset"] = { 0, 0 },
                            ["SpeedAdjust"] = 0,
                            ["Delay"] = 0,
                        },
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Flanker",
                            ["Offset"] = { -14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                        {
                            ["Type"] = "G15",
                            ["Role"] = "Flanker",
                            ["Offset"] = { 14, 12 },
                            ["SpeedAdjust"] = -2,
                            ["Delay"] = 0.2,
                        },
                    },
                },
            },
            ["NestRespawnSeconds"] = 45,
            ["Guardian"] = "G15",
            ["AmbientRGB"] = { 22, 57, 78 },
            ["GroundMaterial"] = "Marble",
            ["RecoveryNestsPerPlayer"] = 1,
            ["Palette"] = {
                { 22, 57, 78 },
                { 110, 228, 213 },
                { 255, 225, 148 },
            },
            ["Lighting"] = {
                ["ClockTime"] = 5,
                ["Brightness"] = 2,
                ["Ambient"] = { 117, 172, 181 },
                ["FogColor"] = { 158, 209, 214 },
                ["FogStart"] = 350,
                ["FogEnd"] = 1100,
            },
            ["Landmark"] = "Everlight Beacon",
        },
    },
    ["Pets"] = require(script.Pets),
    ["Rarities"] = {
        {
            ["Id"] = "Common",
            ["RGB"] = { 238, 247, 255 },
        },
        {
            ["Id"] = "Uncommon",
            ["RGB"] = { 133, 235, 191 },
        },
        {
            ["Id"] = "Rare",
            ["RGB"] = { 100, 207, 239 },
        },
        {
            ["Id"] = "Epic",
            ["RGB"] = { 180, 155, 242 },
        },
        {
            ["Id"] = "Legendary",
            ["RGB"] = { 255, 202, 91 },
        },
        {
            ["Id"] = "Mythic",
            ["RGB"] = { 255, 133, 156 },
        },
        {
            ["Id"] = "Secret",
            ["RGB"] = { 225, 230, 255 },
        },
    },
    ["Eggs"] = require(script.Eggs),
    ["EggRules"] = {
        ["PoolWeightPerBiome"] = 1000,
        ["PickupChannelSeconds"] = 0.65,
        ["OneCarriedEgg"] = true,
        ["CarryOffset"] = { 0, 2, -3.8 },
        ["DropLifetimeSeconds"] = 30,
        ["DropFormerOwnerPrioritySeconds"] = 1,
        ["DropGraceSeconds"] = 1,
        ["AutoDepositDistance"] = 7,
        ["SpawnRevealPet"] = true,
        ["ReserveSlotOnPickup"] = true,
        ["NestCapacity"] = 1,
        ["NestClaimCooldownSeconds"] = 1,
        ["UnclaimedNestRerollSeconds"] = 90,
        ["DisplayChanceDecimals"] = 4,
        ["RewardQueueHatches"] = false,
        ["HatchRequiresOnlineOwner"] = true,
        ["EggCollision"] = false,
        ["HomePickupOnlyWhenUnlocked"] = true,
        ["PlacedHatchRate"] = 1,
        ["BaseEggStealHoldSeconds"] = 2.5,
        ["PlacedEggProtectedSeconds"] = 10,
        ["RequireBiomeEligibilityOnAnyPickup"] = true,
        ["BossRewardEligibilityExempt"] = true,
        ["MaxGuardianChasesPerNest"] = 1,
        ["HatchSpawnOffset"] = { 0, 1.2, 0 },
    },
    ["Mutations"] = {
        {
            ["Id"] = "Plain",
            ["Name"] = "Plain",
            ["Weight"] = 900,
            ["IncomeMultiplier"] = 1,
            ["RGB"] = { 238, 247, 255 },
            ["Material"] = "SmoothPlastic",
        },
        {
            ["Id"] = "Frosted",
            ["Name"] = "Frosted",
            ["Weight"] = 70,
            ["IncomeMultiplier"] = 1.5,
            ["RGB"] = { 100, 207, 239 },
            ["Material"] = "Ice",
        },
        {
            ["Id"] = "Gilded",
            ["Name"] = "Gilded",
            ["Weight"] = 25,
            ["IncomeMultiplier"] = 2.5,
            ["RGB"] = { 255, 202, 91 },
            ["Material"] = "Metal",
        },
        {
            ["Id"] = "Aurora",
            ["Name"] = "Aurora",
            ["Weight"] = 5,
            ["IncomeMultiplier"] = 4,
            ["RGB"] = { 180, 155, 242 },
            ["Material"] = "Neon",
        },
    },
    ["Sizes"] = {
        -- CarryMultiplier: hordási tempó ezzel a mérettel (a Speed.CarryMultiplier után); a nagyobb dísz lassít, de többet ér
        {
            ["Id"] = "Tiny",
            ["Weight"] = 180,
            ["ModelScale"] = 0.7,
            ["OrnamentScale"] = 0.6, -- a dísz mérete a világban (2026-12-07: nagyobb különbség)
            ["IncomeMultiplier"] = 0.75,
            ["CarryMultiplier"] = 1,
        },
        {
            ["Id"] = "Regular",
            ["Weight"] = 740,
            ["ModelScale"] = 1,
            ["OrnamentScale"] = 1, -- a dísz mérete a világban (2026-12-07: nagyobb különbség)
            ["IncomeMultiplier"] = 1,
            ["CarryMultiplier"] = 0.92,
        },
        {
            ["Id"] = "Large",
            ["Weight"] = 75,
            ["ModelScale"] = 1.3,
            ["OrnamentScale"] = 1.5, -- a dísz mérete a világban (2026-12-07: nagyobb különbség)
            ["IncomeMultiplier"] = 1.5,
            ["CarryMultiplier"] = 0.82,
        },
        {
            ["Id"] = "Giant",
            ["Weight"] = 5,
            ["ModelScale"] = 1.6,
            ["OrnamentScale"] = 2.2, -- a dísz mérete a világban (2026-12-07: nagyobb különbség)
            ["IncomeMultiplier"] = 2.2,
            ["CarryMultiplier"] = 0.72,
        },
    },
    -- Biom-zónák (Config.BiomeZones): minden fészek-sor (Z szerint, RowGap-nél közelebbi fészkek egy sor) külön zóna saját
    -- Speed-kapuval. A k. zóna küszöbe: belépés + (k-1)/R * SpanShare * (következő biom küszöbe - belépés).
    -- SizeRows[R][k] = { bal oldali (X<0), jobb oldali } fészek díszmérete; "Big" = Large, BigGiantChance eséllyel Giant.
    ["Zones"] = {
        ["RowGap"] = 90,
        ["SpanShare"] = 0.75,
        ["SizeRows"] = {
            [3] = { { "Tiny", "Regular" }, { "Regular", "Large" }, { "Large", "Big" } },
            [4] = { { "Tiny", "Regular" }, { "Tiny", "Large" }, { "Regular", "Large" }, { "Large", "Big" } },
        },
    },
    ["BigGiantChance"] = 0.25,
    -- fészek-őrök tempója biomonként (Config.NestGuardParams): a küszöb = Margin * a belépési Speeden Regular díszt cipelő
    -- játékos tempója; aki ennél gyorsabban fut, a menekülési vonalig (ward) megszökik. Az őr SpeedRatio-szor gyorsabb a
    -- küszöbnél, a késleltetése ebből adódik. RecBuffer: az ajánlott Speed ennyivel a küszöb fölött van (tartalék).
    ["NestGuard"] = {
        ["Margins"] = { 0.75, 0.85, 0.95 }, -- 2026-12-07: harder (tester outran everything at 18.5k)
        ["DefaultMargin"] = 1.05,
        ["SpeedRatio"] = 1.15,
        ["ChaseRatio"] = 1, -- az őr tempója a zóna-küszöbhöz képest (a betonplaccig üldöz)
        ["RecBuffer"] = 0.97,
        ["ReactionSeconds"] = 0.4, -- a felvétel után ennyi idő, mire a játékos elindul
        ["MinDelay"] = 0.8, -- az őr legalább ennyit vár (riadó-animáció), mielőtt üldözni kezd
        -- 2026-12-07: ettől a biomtól az őr nagyobbat sprintel, és üldözésenként CatchChance eséllyel feldühödik:
        -- ilyenkor a tempója a következő zóna küszöbén Regular díszt vivő játékosé × EnragedOverNext, vagyis
        -- mindenkit utolér, aki a következő zóna küszöbe alatt van (a betonplaccig).
        ["VariableFromBiome"] = 4,
        ["CatchChance"] = 0.3,
        ["EnragedOverNext"] = 1.05,
        ["VariableBurstMult"] = 2.2,
        -- a riadó-animáció miatti késést az őr induláskor behozza: ennyivel kerül közelebb, mintha azonnal indult volna
        ["CatchUpTeleport"] = true,
        ["CatchUpMinGap"] = 10, -- a teleport után legalább ennyi stud marad a játékosig
    },
    ["Guardians"] = require(script.Guardians),
    ["GuardianAI"] = {
        ["States"] = { "Idle", "Warn", "Chase", "Return" },
        -- üldözés közbeni rövid sprint: BurstEvery mp-enként (véletlen) BurstSeconds ideig BurstMult-szoros tempó
        ["BurstEvery"] = { 4, 8 },
        ["BurstSeconds"] = 1,
        ["BurstMult"] = 1.6,
        ["TickSeconds"] = 0.1,
        ["Target"] = "EggGUIDCarrier",
        ["AbandonAtZ"] = 200,
        ["MaxChaseSeconds"] = 300, -- biztonsági korlát: az őr a betonplaccig üldöz
        ["ChaseOnPickupEvenOutsideAggro"] = true,
        ["AggroWithoutEgg"] = false,
        ["CaughtRagdollSeconds"] = 1.2,
        ["CaughtInvulnerabilitySeconds"] = 4,
        ["CaughtSpeedLoss"] = 0,
        ["CaughtCashLoss"] = 0,
        ["KnockbackStuds"] = 8,
        ["RetargetOnTheft"] = true,
        ["CatchVerticalTolerance"] = 6,
        ["MinProgressStuds"] = 2,
        ["StuckSeconds"] = 2,
        ["StuckAction"] = "ReturnHomeNoTeleportCatch",
    },
    ["PvP"] = {
        ["BonkRange"] = 7,
        ["BonkArcDegrees"] = 90,
        ["BonkCooldownSeconds"] = 4,
        ["WindupSeconds"] = 0.3,
        ["StunSeconds"] = 0.8,
        ["VictimImmunitySeconds"] = 4,
        ["LosRequired"] = true,
        ["Damage"] = 0,
        ["CarrierSpeedFactor"] = 0.85,
        ["PlayerCollision"] = false,
        ["NoPvPZones"] = { "Training", "BossArena" },
        ["TutorialProtectionSeconds"] = 300,
        ["TutorialProtectionEndsAfterFirstDelivery"] = true,
        ["ProtectedPlayersCanAttack"] = false,
        ["SpawnImmunitySeconds"] = 8,
        ["PetStealingEnabled"] = true,
        -- 2026-12-07: lejáró pet-pajzs (cash vagy Robux); egyszerre legfeljebb Slots - UnshieldedSlots pet lehet védett
        ["PetShield"] = { ["CashSeconds"] = 1800, ["MaxSeconds"] = 14400, ["CashIncomeSeconds"] = 900, ["MinCash"] = 500, ["UnshieldedSlots"] = 3 },
        ["RaidTarget"] = "UnhatchedPlacedEggs",
        ["RaidHoldSeconds"] = 2.5,
        ["RaidCancellationDistance"] = 8,
        ["RaidIncomingLockCancels"] = true,
        ["AttackingRequiresEmptyHands"] = true,
        ["QuitCarriedWildEgg"] = "ReturnToNest",
        ["QuitRaidedEgg"] = "ReturnToSourceSlot",
        ["HomeZoneSafeWhenUnlocked"] = false,
        ["RivalSamePairCooldownSeconds"] = 1200,
        ["RaidCancelDisplacementStuds"] = 2,
        ["LoanEggThirdPartyTheftEnabled"] = false,
        ["LoanEggDropAction"] = "ReturnToOriginalOwner",
        ["BaseRaidTransferProtocol"] = "PreparedIncomingCommittedOutgoingAppliedIncoming",
        ["QuitBeforeTransferCommit"] = "ReturnToOriginalOwner",
        ["QuitAfterTransferCommit"] = "RecipientRecoveryFromJournal",
    },
    ["Base"] = {
        ["StartingSlots"] = 6,
        ["MaxSlots"] = 40,
        ["PurchasableSlots"] = 14,
        ["SlotBonusPerRebirth"] = 1,
        ["StartingHatchers"] = 2,
        ["MaxHatchers"] = 6,
        ["ProtectedSlots"] = { 1 },
        -- 2026-12-07: nincs újrazárási várakozás; idő = 30 mp + 5 mp/rebirth + 5 mp/megvett bővítés
        ["LockBaseSeconds"] = 30,
        ["LockPerRebirthSeconds"] = 5,
        ["LockBuySeconds"] = 5, -- rebirthönként egy vehető; ára = az adott rebirth pénzköltsége
        ["LockActivationHoldSeconds"] = 0.5,
        ["LockActivationRequiresInside"] = true,
        ["LockHasRobuxUpgrade"] = false,
        -- V4: a "Purchase" a megvett helyek sorszáma (nem a fizikai slot indexe), a rebirth-bónusz nem ugrik át árlépcsőt
        ["SlotUpgrades"] = {
            { ["Purchase"] = 1, ["Price"] = 300, ["RequiredBiome"] = 1 },
            { ["Purchase"] = 2, ["Price"] = 2200, ["RequiredBiome"] = 1 },
            { ["Purchase"] = 3, ["Price"] = 12000, ["RequiredBiome"] = 2 },
            { ["Purchase"] = 4, ["Price"] = 60000, ["RequiredBiome"] = 2 },
            { ["Purchase"] = 5, ["Price"] = 300000, ["RequiredBiome"] = 3 },
            { ["Purchase"] = 6, ["Price"] = 1500000, ["RequiredBiome"] = 3 },
            { ["Purchase"] = 7, ["Price"] = 7500000, ["RequiredBiome"] = 4 },
            { ["Purchase"] = 8, ["Price"] = 38000000, ["RequiredBiome"] = 4 },
            { ["Purchase"] = 9, ["Price"] = 110000000, ["RequiredBiome"] = 5 },
            { ["Purchase"] = 10, ["Price"] = 220000000, ["RequiredBiome"] = 6 },
            { ["Purchase"] = 11, ["Price"] = 450000000, ["RequiredBiome"] = 8 },
            { ["Purchase"] = 12, ["Price"] = 900000000, ["RequiredBiome"] = 10 },
            { ["Purchase"] = 13, ["Price"] = 1800000000, ["RequiredBiome"] = 12 },
            { ["Purchase"] = 14, ["Price"] = 3600000000, ["RequiredBiome"] = 15 },
        },
        ["HatcherUpgrades"] = {
            { ["Hatchers"] = 3, ["Price"] = 45000, ["RequiredBiome"] = 2 },
            { ["Hatchers"] = 4, ["Price"] = 4500000, ["RequiredBiome"] = 4 },
            { ["Hatchers"] = 5, ["Price"] = 45000000, ["RequiredBiome"] = 6 },
            { ["Hatchers"] = 6, ["Price"] = 450000000, ["RequiredBiome"] = 10 },
        },
        ["HouseUpgrades"] = {
            {
                ["Tier"] = 1,
                ["Name"] = "Snow Pen",
                ["Price"] = 0,
                ["IncomeMultiplier"] = 1,
            },
            {
                ["Tier"] = 2,
                ["Name"] = "Holly Lodge",
                ["Price"] = 3000000,
                ["RequiredBiome"] = 3,
                ["IncomeMultiplier"] = 1.1,
            },
            {
                ["Tier"] = 3,
                ["Name"] = "Aurora Lodge",
                ["Price"] = 120000000,
                ["RequiredBiome"] = 5,
                ["IncomeMultiplier"] = 1.25,
            },
        },
        ["SlotPositions"] = { -- V4: 8x5 rács, sorfolytonos index
            { -40, 0, -20 },
            { -29, 0, -20 },
            { -18, 0, -20 },
            { -7, 0, -20 },
            { 7, 0, -20 },
            { 18, 0, -20 },
            { 29, 0, -20 },
            { 40, 0, -20 },
            { -40, 0, -9 },
            { -29, 0, -9 },
            { -18, 0, -9 },
            { -7, 0, -9 },
            { 7, 0, -9 },
            { 18, 0, -9 },
            { 29, 0, -9 },
            { 40, 0, -9 },
            { -40, 0, 2 },
            { -29, 0, 2 },
            { -18, 0, 2 },
            { -7, 0, 2 },
            { 7, 0, 2 },
            { 18, 0, 2 },
            { 29, 0, 2 },
            { 40, 0, 2 },
            { -40, 0, 13 },
            { -29, 0, 13 },
            { -18, 0, 13 },
            { -7, 0, 13 },
            { 7, 0, 13 },
            { 18, 0, 13 },
            { 29, 0, 13 },
            { 40, 0, 13 },
            { -40, 0, 24 },
            { -29, 0, 24 },
            { -18, 0, 24 },
            { -7, 0, 24 },
            { 7, 0, 24 },
            { 18, 0, 24 },
            { 29, 0, 24 },
            { 40, 0, 24 },
        },
        ["DeliveryOffset"] = { 0, 0, -28 },
        ["LockButtonOffset"] = { -20, 0, -33 },
        ["CollectPadOffset"] = { 20, 0, -33 },
        -- saját futópadok a pajtakapu két oldalán, kívül (helyi koordináta; a kapu a -Z falon, 26 széles)
        ["PlotTreadmills"] = { { -20, 0, -58 }, { 20, 0, -58 } },
        ["SlotSize"] = { 8, 1, 8 },
        ["QueueLimit"] = 32,
        ["SellIncomeSeconds"] = 30,
        ["SellConfirmSeconds"] = 2,
        ["EarnOnlyPlacedPets"] = true,
        ["OfflineIncomeEnabled"] = true,
        ["OfflineIncomeRate"] = 0.3,
        ["OfflineIncomeMaxHours"] = 8,
        ["HatchSelection"] = "OldestDepositFirst",
        ["PetDisplayScale"] = 0.8,
        ["LockVolumeHeight"] = 40,
    },
    ["Launchers"] = require(script.Launchers), -- régi (migrációhoz); az új rendszer: Weapons
    ["Weapons"] = require(script.Weapons),
    ["Combat"] = {
        ["PlayerHP"] = 100,
        ["BossOnlyLaunchers"] = true,
        ["ProjectileRadius"] = 0.6,
        ["SimStepSeconds"] = 0.03333333333333333,
        ["MaxProjectilesPerPlayer"] = 8,
        ["HitRegistration"] = "ServerSweptSphere",
        ["AimOriginTolerance"] = 5,
        ["ArenaEntrySeconds"] = 1,
        ["ArenaReturnSeconds"] = 2,
        ["DefeatRespawnSeconds"] = 3,
        ["RespawnInvulnerabilitySeconds"] = 4,
        ["BossResetDamageOnRespawn"] = false,
        ["BonkAllowedOnNPC"] = false,
        ["FireRequiresArenaOrMiniBossZone"] = true,
        ["MiniBossCombatRadius"] = 90,
        ["PlayerRegenDelaySeconds"] = 8,
        ["PlayerRegenPerSecond"] = 10,
        ["MobileAimAssistRange"] = 120,
        ["MobileAimAssistConeDegrees"] = 20,
    },
    ["Boss"] = require(script.Boss),
    ["MiniBosses"] = require(script.MiniBosses),
    ["EventScheduler"] = {
        ["IntervalSeconds"] = 360,
        ["FirstRollSeconds"] = 180,
        ["AnnouncementSeconds"] = 15,
        ["NoRepeatCount"] = 2,
        ["MaxConcurrentRandomEvents"] = 1,
        ["BossExclusionBeforeSeconds"] = 60,
        ["BossExclusionAfterSeconds"] = 300,
        ["DeferSeconds"] = 30,
        ["Clock"] = "ServerMonotonic",
        ["HourlyEventUsesUnix"] = true,
        ["SuspendRandomDuringHourlyCash"] = true,
        ["PreventEventsOverlappingBossWindow"] = true,
        ["RerollIfNoEligiblePair"] = true,
    },
    ["Events"] = {
        {
            ["Id"] = "Rivalry",
            ["Name"] = "Neighbor Rivalry",
            ["Weight"] = 25,
            ["DurationSeconds"] = 120,
            ["MinPlayers"] = 2,
            ["OptInSeconds"] = 10,
            ["Pairing"] = "AdjacentOccupiedPlotRing",
            ["ScoreWildDelivery"] = 1,
            ["ScorePvPDelivery"] = 2,
            ["UniqueGUIDScoreOnce"] = true,
            ["RepeatSourceOwnerScoreOnce"] = true,
            ["WinnerEgg"] = "E01",
            ["WinnerPet"] = "P03",
            -- jutalom = a játékos pet-bevételének ennyi másodperce, legalább a *Cash összeg
            ["WinnerCash"] = 300,
            ["WinnerIncomeSeconds"] = 120,
            ["ParticipationCash"] = 75,
            ["ParticipationIncomeSeconds"] = 30,
            ["ParticipationMinScore"] = 1,
            ["TieCash"] = 150,
            ["TieIncomeSeconds"] = 60,
            ["TitleText"] = "Neighbor Rivalry",
            ["BodyText"] = "Deliver ornaments! Nest +1 | Steal +2",
            ["EndText"] = "Rivalry complete!",
            ["PairingCooldownSeconds"] = 1200,
        },
        {
            ["Id"] = "Snowstorm",
            ["Name"] = "Aurora Snowstorm",
            ["Weight"] = 25,
            ["DurationSeconds"] = 120,
            ["MinPlayers"] = 1,
            ["NewEggMutationWeights"] = { 650, 250, 90, 10 },
            ["ExistingEggsChange"] = false,
            ["CompletionMinDeliveries"] = 1,
            ["CompletionCash"] = 150,
            ["CompletionIncomeSeconds"] = 60,
            ["TitleText"] = "Aurora Snowstorm",
            ["BodyText"] = "New nests have more Frosted ornaments!",
            ["EndText"] = "The sky is clear.",
            ["CompletionRequiresSpawnedDuringEvent"] = true,
        },
        {
            ["Id"] = "GoldRain",
            ["Name"] = "Golden Bauble Rain",
            ["Weight"] = 20,
            ["DurationSeconds"] = 90,
            ["MinPlayers"] = 1,
            ["DropEverySeconds"] = 15,
            ["DropsPerWave"] = 2,
            ["DropTTLSeconds"] = 25,
            ["MaxLiveDrops"] = 4,
            ["ZMin"] = 240,
            ["ZMax"] = 680,
            ["XChoices"] = { -32, 32 },
            ["Egg"] = "E01",
            ["Mutation"] = "Gilded",
            ["Pet"] = "P02",
            ["Size"] = "Regular",
            ["NoGuardian"] = true,
            ["PvPEnabled"] = true,
            ["TitleText"] = "Golden Bauble Rain",
            ["BodyText"] = "Golden baubles land in Tinsel Meadow!",
            ["EndText"] = "All baubles have landed.",
            ["FallSeconds"] = 2,
            ["WaveTimesSeconds"] = { 0, 15, 30, 45, 60, 75 },
        },
        {
            ["Id"] = "Stampede",
            ["Name"] = "Jinglehoof Dash",
            ["Weight"] = 20,
            ["DurationSeconds"] = 90,
            ["MinPlayers"] = 1,
            ["WaveEverySeconds"] = 15,
            ["ReindeerPerWave"] = 3,
            ["StartZ"] = 740,
            ["EndZ"] = 220,
            ["LaneX"] = { -24, 0, 24 },
            ["Speed"] = 48,
            ["TelegraphSeconds"] = 2,
            ["HitRadius"] = 4,
            ["HitStunSeconds"] = 0.6,
            ["DropsEgg"] = false,
            ["SurvivalCrossingFromZ"] = 700,
            ["SurvivalCrossingToZ"] = 220,
            ["RewardOncePerPlayer"] = true,
            ["RewardCash"] = 250,
            ["RewardIncomeSeconds"] = 60,
            ["Model"] = "StampedeDeer",
            ["TitleText"] = "Jinglehoof Dash",
            ["BodyText"] = "Dodge the glowing lanes and finish a return run!",
            ["EndText"] = "The herd has passed.",
            ["WaveTimesSeconds"] = { 0, 15, 30, 45, 60, 75 },
            ["LaneTelegraphSize"] = { 8, 0.15, 520 },
        },
        {
            ["Id"] = "TrainParty",
            ["Name"] = "Carol Training Party",
            ["Weight"] = 10,
            ["DurationSeconds"] = 120,
            ["MinPlayers"] = 1,
            ["TrainingMultiplier"] = 1.25,
            ["MaxTrainingMultiplierWithPaid"] = 2.5,
            ["ParticipationTrainingSeconds"] = 30,
            ["RewardIncomeSeconds"] = 30, -- Party trainer reward: 30 s of the player's pet income
            ["TitleText"] = "Carol Training Party",
            ["BodyText"] = "All treadmills train 25% faster!",
            ["EndText"] = "Great training!",
        },
        {
            ["Id"] = "DoubleCash",
            ["NoRunner"] = true, -- óránkénti ablak (Server flags kapcsoló), nem indítható eseményként
            ["Name"] = "Double Cash Hour",
            ["Weight"] = 0,
            ["DurationSeconds"] = 300,
            ["MinPlayers"] = 1,
            ["UnixPeriodSeconds"] = 3600,
            ["UnixOffsetSeconds"] = 0,
            ["IncomeMultiplier"] = 2,
            ["MultiplierAtEarnTime"] = true,
            ["TitleText"] = "Double Cash Hour",
            ["BodyText"] = "2x pet income for 5 minutes!",
            ["EndText"] = "Pet income is back to normal.",
        },
        -- ==== Admin abuse (csak az admin panelről indul: Weight 0) ====
        { ["Id"] = "MoonGravity", ["Admin"] = true, ["Name"] = "Moon Gravity", ["Weight"] = 0, ["MinPlayers"] = 1, ["DurationSeconds"] = 60, ["Gravity"] = 30,
          ["TitleText"] = "Moon Gravity", ["BodyText"] = "Gravity is broken! Jump to the sky!", ["EndText"] = "Gravity is back." },
        { ["Id"] = "GiantMode", ["Admin"] = true, ["Name"] = "Giant Invasion", ["Weight"] = 0, ["MinPlayers"] = 1, ["DurationSeconds"] = 60, ["Scale"] = 2.5,
          ["TitleText"] = "Giant Invasion", ["BodyText"] = "Everyone is a GIANT!", ["EndText"] = "Everyone shrank back." },
        { ["Id"] = "TurboFrenzy", ["Admin"] = true, ["Name"] = "Turbo Frenzy", ["Weight"] = 0, ["MinPlayers"] = 1, ["DurationSeconds"] = 60, ["RunMultiplier"] = 2,
          ["TitleText"] = "Turbo Frenzy", ["BodyText"] = "Everyone runs at double speed!", ["EndText"] = "Turbo is over." },
        { ["Id"] = "SleepyGuards", ["Admin"] = true, ["Name"] = "Sleepy Guards", ["Weight"] = 0, ["MinPlayers"] = 1, ["DurationSeconds"] = 60,
          ["TitleText"] = "Sleepy Guards", ["BodyText"] = "All guards fell asleep! Steal everything!", ["EndText"] = "The guards woke up!" },
        { ["Id"] = "HatchFrenzy", ["Admin"] = true, ["Name"] = "Hatch Frenzy", ["Weight"] = 0, ["MinPlayers"] = 1, ["DurationSeconds"] = 60, ["HatchMultiplier"] = 10,
          ["TitleText"] = "Hatch Frenzy", ["BodyText"] = "Ornaments hatch super fast!", ["EndText"] = "Hatching is back to normal." },
        { ["Id"] = "CashTsunami", ["Admin"] = true, ["Name"] = "Cash Tsunami", ["Weight"] = 0, ["MinPlayers"] = 1, ["DurationSeconds"] = 60, ["IncomeMultiplier"] = 5, ["WaveIncomeSeconds"] = 20, ["WaveEverySeconds"] = 15,
          ["TitleText"] = "Cash Tsunami", ["BodyText"] = "Mega pet income and cash waves for everyone!", ["EndText"] = "The cash wave is over." },
        { ["Id"] = "OrnamentMeteor", ["Admin"] = true, ["Name"] = "Ornament Meteor Shower", ["Weight"] = 0, ["MinPlayers"] = 1, ["DurationSeconds"] = 60,
          ["DropEverySeconds"] = 10, ["DropsPerWave"] = 4, ["DropTTLSeconds"] = 30, ["MaxLiveDrops"] = 12, ["ZMin"] = 240, ["ZMax"] = 680, ["XChoices"] = { -32, 0, 32 },
          ["EggPool"] = { "E05", "E07", "E09", "E10", "E12", "E14" }, ["FallSeconds"] = 2, ["WaveTimesSeconds"] = { 0, 10, 20, 30, 40, 50 },
          ["TitleText"] = "Ornament Meteor Shower", ["BodyText"] = "Rare ornaments are falling from the sky!", ["EndText"] = "The meteor shower is over." },
    },
    ["Economy"] = {
        ["StartingCash"] = 50,
        ["CashName"] = "Cash",
        ["IncomeRounding"] = "FloorAtCollectKeepFraction",
        ["CashCap"] = 1000000000000,
        ["NestEggPrice"] = 0,
        ["DeliveryCash"] = 0,
        ["TutorialCashRewards"] = { 0, 0, 0, 100, 150 },
        ["TutorialSpeedGift"] = 0,
        ["TutorialForcedEgg"] = "E01",
        ["TutorialForcedPet"] = "P01",
        ["StarterPetUnstealable"] = true,
        ["CollectRequiresOwner"] = true,
        ["RewardCashAffectedByDoubleCash"] = false,
        ["Sinks"] = { "Treadmills", "Slots", "Hatchers", "House", "Launchers", "Rebirth" },
        ["IncomeFormula"] = "PetBase * Mutation * Size * House * (1 + 0.10 * Rebirths) * Event * Friend",
        ["RewardQueueOverflow"] = "CashFallback",
        ["RewardOverflowCash"] = 500,
        ["RewardGrantIdempotent"] = true,
        ["TutorialLastUpgrade"] = "FirstPurchasedSlot",
        -- Economy V3 ------------------------------------------------------------
        ["ReferenceIncomeByBiome"] = { 3, 36, 480, 5200, 55000, 72000, 108000, 162000, 243000, 364500, 546750, 820128, 1230186, 1845282, 2767920 },
        ["PetSell"] = {
            ["SecondsByRarity"] = { Common = 8, Uncommon = 10, Rare = 12, Epic = 15, Legendary = 18, Mythic = 22, Secret = 25 },
            ["HatchFraction"] = 0.25,
            ["CapByOriginBiome"] = { 20, 150, 1200, 9000, 75000, 108000, 162000, 243000, 364500, 546750, 820125, 1230192, 1845279, 2767923, 4151880 },
            ["QuoteSeconds"] = 15,
            ["ConfirmDelaySeconds"] = 2,
            ["StandRange"] = 16,
        },
        ["DeliveryJob"] = {
            ["CooldownSeconds"] = 600,
            ["MinRouteSeconds"] = 60,
            ["TimeoutSeconds"] = 360,
            ["RewardIncomeSeconds"] = 30,
            ["MinimumCash"] = 20,
            ["Stops"] = { { -70, 0, 266 }, { 70, 0, 309 }, { -70, 0, 354 } }, -- a vásári bódék közötti résekben
            ["Range"] = 14,
            ["CarryMultiplier"] = 0.85,
        },
    },
    ["Rebirth"] = {
        -- 2026-12-07: 20 rebirths; each needs Cash + one pet of RequiredPetRarity (or rarer), which the rebirth consumes
        ["Max"] = 20,
        ["Steps"] = {
            { ["Number"] = 1, ["RequiredCash"] = 40000, ["RequiredPetRarity"] = "Rare", ["IncomeMultiplier"] = 1.1, ["TrainingMultiplier"] = 1.25, ["SlotBonusTotal"] = 1, ["Unlocks"] = { "Nutcracker" } },
            { ["Number"] = 2, ["RequiredCash"] = 500000, ["RequiredPetRarity"] = "Rare", ["IncomeMultiplier"] = 1.2, ["TrainingMultiplier"] = 1.5, ["SlotBonusTotal"] = 2, ["Unlocks"] = { "Golem" } },
            { ["Number"] = 3, ["RequiredCash"] = 4000000, ["RequiredPetRarity"] = "Epic", ["IncomeMultiplier"] = 1.3, ["TrainingMultiplier"] = 1.75, ["SlotBonusTotal"] = 3, ["Unlocks"] = { "Yeti" } },
            { ["Number"] = 4, ["RequiredCash"] = 16000000, ["RequiredPetRarity"] = "Epic", ["IncomeMultiplier"] = 1.4, ["TrainingMultiplier"] = 2.0, ["SlotBonusTotal"] = 4, ["Unlocks"] = { "Krampus", "GreatTree" } },
            { ["Number"] = 5, ["RequiredCash"] = 60000000, ["RequiredPetRarity"] = "Epic", ["IncomeMultiplier"] = 1.5, ["TrainingMultiplier"] = 2.25, ["SlotBonusTotal"] = 5, ["Unlocks"] = { "B6", "Brute" } },
            { ["Number"] = 6, ["RequiredCash"] = 172800000, ["RequiredPetRarity"] = "Legendary", ["IncomeMultiplier"] = 1.6, ["TrainingMultiplier"] = 2.5, ["SlotBonusTotal"] = 6, ["Unlocks"] = { "B7" } },
            { ["Number"] = 7, ["RequiredCash"] = 259200000, ["RequiredPetRarity"] = "Legendary", ["IncomeMultiplier"] = 1.7, ["TrainingMultiplier"] = 2.75, ["SlotBonusTotal"] = 7, ["Unlocks"] = { "B8" } },
            { ["Number"] = 8, ["RequiredCash"] = 388800000, ["RequiredPetRarity"] = "Legendary", ["IncomeMultiplier"] = 1.8, ["TrainingMultiplier"] = 3.0, ["SlotBonusTotal"] = 8, ["Unlocks"] = { "B9" } },
            { ["Number"] = 9, ["RequiredCash"] = 583200000, ["RequiredPetRarity"] = "Legendary", ["IncomeMultiplier"] = 1.9, ["TrainingMultiplier"] = 3.25, ["SlotBonusTotal"] = 9, ["Unlocks"] = { "B10" } },
            { ["Number"] = 10, ["RequiredCash"] = 874800000, ["RequiredPetRarity"] = "Legendary", ["IncomeMultiplier"] = 2.0, ["TrainingMultiplier"] = 3.5, ["SlotBonusTotal"] = 10, ["Unlocks"] = { "B11" } },
            { ["Number"] = 11, ["RequiredCash"] = 1312200000, ["RequiredPetRarity"] = "Mythic", ["IncomeMultiplier"] = 2.1, ["TrainingMultiplier"] = 3.75, ["SlotBonusTotal"] = 11, ["Unlocks"] = { "B12" } },
            { ["Number"] = 12, ["RequiredCash"] = 1968307200, ["RequiredPetRarity"] = "Mythic", ["IncomeMultiplier"] = 2.2, ["TrainingMultiplier"] = 4.0, ["SlotBonusTotal"] = 12, ["Unlocks"] = { "B13" } },
            { ["Number"] = 13, ["RequiredCash"] = 2952446400, ["RequiredPetRarity"] = "Mythic", ["IncomeMultiplier"] = 2.3, ["TrainingMultiplier"] = 4.25, ["SlotBonusTotal"] = 13, ["Unlocks"] = { "B14" } },
            { ["Number"] = 14, ["RequiredCash"] = 4428676800, ["RequiredPetRarity"] = "Mythic", ["IncomeMultiplier"] = 2.4, ["TrainingMultiplier"] = 4.5, ["SlotBonusTotal"] = 14, ["Unlocks"] = { "B15" } },
            { ["Number"] = 15, ["RequiredCash"] = 6643008000, ["RequiredPetRarity"] = "Mythic", ["IncomeMultiplier"] = 2.5, ["TrainingMultiplier"] = 4.75, ["SlotBonusTotal"] = 15, ["Unlocks"] = {  } },
            { ["Number"] = 16, ["RequiredCash"] = 8303760000, ["RequiredPetRarity"] = "Mythic", ["IncomeMultiplier"] = 2.6, ["TrainingMultiplier"] = 5.0, ["SlotBonusTotal"] = 16, ["Unlocks"] = {  }, ["Title"] = "Dawn Runner" },
            { ["Number"] = 17, ["RequiredCash"] = 9964512000, ["RequiredPetRarity"] = "Mythic", ["IncomeMultiplier"] = 2.7, ["TrainingMultiplier"] = 5.25, ["SlotBonusTotal"] = 17, ["Unlocks"] = {  }, ["Title"] = "Wish Guardian" },
            { ["Number"] = 18, ["RequiredCash"] = 11625264000, ["RequiredPetRarity"] = "Secret", ["IncomeMultiplier"] = 2.8, ["TrainingMultiplier"] = 5.5, ["SlotBonusTotal"] = 18, ["Unlocks"] = {  }, ["Title"] = "Festival Captain" },
            { ["Number"] = 19, ["RequiredCash"] = 13286016000, ["RequiredPetRarity"] = "Secret", ["IncomeMultiplier"] = 2.9, ["TrainingMultiplier"] = 5.75, ["SlotBonusTotal"] = 19, ["Unlocks"] = {  }, ["Title"] = "Horizon Herald" },
            { ["Number"] = 20, ["RequiredCash"] = 14946768000, ["RequiredPetRarity"] = "Secret", ["IncomeMultiplier"] = 3.0, ["TrainingMultiplier"] = 6.0, ["SlotBonusTotal"] = 20, ["Unlocks"] = {  }, ["Title"] = "Everlight Keeper" },
        },
        ["IncomeAddPerRebirth"] = 0.10,
        ["TrainingAddPerRebirth"] = 0.25,
        ["ResetCashTo"] = 50,
        ["ResetSpeedTo"] = 0,
        ["RequireEmptyHands"] = true,
        ["RequireNoOutgoingRaid"] = true,
        ["RequireNoActiveBossCombat"] = true,
    },
    ["Monetization"] = {
        ["LivePurchasesEnabled"] = true,
        ["RequireRealIdBeforeEnable"] = true,
        ["UnknownProductReject"] = true,
        ["PaidEggsEnabled"] = false,
        ["CashProductsEnabled"] = true,
        ["PaidProtectionEnabled"] = true,
        ["TrainingMultiplierMode"] = "MaxOfPassAndActiveBoost",
        ["PaidRandomRewardsEnabled"] = false,
        -- Robux-katalógus (design: mozis "kicsi/közepes/nagy" menü). Category: a bolt fejlécei.
        -- Badge: kiemelő felirat. OneTime: profil-jelzővel egyszer vehető csomag.
        ["Entries"] = {
            -- Apró termékek (3–9 R$)
            { ["Id"] = "CocoaTip", ["Type"] = "DeveloperProduct", ["Category"] = "Micro", ["Name"] = "Cocoa Cheer", ["SuggestedRobux"] = 3, ["MarketplaceId"] = 3739570705, ["Cosmetic"] = "ThankYouMessage", ["Description"] = "A thank-you message. No gameplay bonus." },
            { ["Id"] = "InstantHatch", ["Type"] = "DeveloperProduct", ["Category"] = "Micro", ["Name"] = "Instant Hatch", ["SuggestedRobux"] = 5, ["MarketplaceId"] = 3739570725, ["Description"] = "The ornament with the longest timer hatches right now." },
            { ["Id"] = "ShieldSmall", ["Type"] = "DeveloperProduct", ["Category"] = "Micro", ["Name"] = "Snow Shield - 15 minutes", ["SuggestedRobux"] = 5, ["MarketplaceId"] = 3739570748, ["ShieldSeconds"] = 900, ["Description"] = "No one can steal from your pen for 15 minutes." },
            { ["Id"] = "TrainBoostMini", ["Type"] = "DeveloperProduct", ["Category"] = "Micro", ["Name"] = "Carol Boost - 5 minutes", ["SuggestedRobux"] = 5, ["MarketplaceId"] = 3739570767, ["TrainingMultiplier"] = 2, ["DurationSeconds"] = 300, ["Description"] = "2x training for 5 online training minutes." },
            { ["Id"] = "RunBoost3", ["Type"] = "DeveloperProduct", ["Category"] = "Micro", ["Name"] = "Speed Boost - 3 minutes", ["SuggestedRobux"] = 5, ["MarketplaceId"] = 3739890836, ["RunBoostSeconds"] = 180, ["RunBoostMult"] = 1.25, ["Description"] = "+25% run speed for 3 minutes." },
            { ["Id"] = "SecondChance", ["Type"] = "DeveloperProduct", ["Category"] = "Micro", ["Name"] = "Second Chance", ["SuggestedRobux"] = 7, ["MarketplaceId"] = 3739570779, ["MaxStored"] = 10, ["Description"] = "The next time a guard catches you, you keep the ornament." },
            { ["Id"] = "HatchAll", ["Type"] = "DeveloperProduct", ["Category"] = "Micro", ["Name"] = "Hatch Everything", ["SuggestedRobux"] = 9, ["MarketplaceId"] = 3739570797, ["Description"] = "Every ornament in your pen hatches right now." },
            { ["Id"] = "MiniSpeed", ["Type"] = "DeveloperProduct", ["Category"] = "Micro", ["Name"] = "Speed Snack", ["SuggestedRobux"] = 9, ["MarketplaceId"] = 3739570820, ["SpeedPercent"] = 0.05, ["MinSpeed"] = 150, ["Description"] = "Instantly gain +5% Speed (at least +150)." },
            { ["Id"] = "PocketCash", ["Type"] = "DeveloperProduct", ["Category"] = "Micro", ["Name"] = "Pocket Money", ["SuggestedRobux"] = 9, ["MarketplaceId"] = 3739570837, ["IncomeMinutes"] = 5, ["MinCash"] = 500, ["Description"] = "5 minutes of your income right now." },
            -- Közepes termékek
            { ["Id"] = "CashS", ["Type"] = "DeveloperProduct", ["Category"] = "Cash", ["Name"] = "Gift Sack", ["SuggestedRobux"] = 19, ["MarketplaceId"] = 3739570858, ["IncomeMinutes"] = 20, ["MinCash"] = 2000, ["Description"] = "20 minutes of your income right now." },
            { ["Id"] = "CashM", ["Type"] = "DeveloperProduct", ["Category"] = "Cash", ["Name"] = "Gift Sleigh", ["SuggestedRobux"] = 49, ["MarketplaceId"] = 3739570881, ["IncomeMinutes"] = 60, ["MinCash"] = 6000, ["Description"] = "1 hour of your income right now." },
            { ["Id"] = "CashL", ["Type"] = "DeveloperProduct", ["Category"] = "Cash", ["Name"] = "Santa's Vault", ["SuggestedRobux"] = 99, ["MarketplaceId"] = 3739570900, ["IncomeMinutes"] = 180, ["MinCash"] = 20000, ["Badge"] = "BEST VALUE", ["Description"] = "3 hours of your income right now." },
            { ["Id"] = "CarolBoost10", ["Type"] = "DeveloperProduct", ["Category"] = "Boost", ["Name"] = "Carol Boost - 30 minutes", ["SuggestedRobux"] = 25, ["MarketplaceId"] = 3739570928, ["TrainingMultiplier"] = 2, ["DurationSeconds"] = 1800, ["MaxBankedSeconds"] = 14400, ["Description"] = "2x training for 30 online training minutes. Does not stack with Holly Motor." },
            { ["Id"] = "ShieldLarge", ["Type"] = "DeveloperProduct", ["Category"] = "Boost", ["Name"] = "Snow Shield - 2 hours", ["SuggestedRobux"] = 25, ["MarketplaceId"] = 3739570950, ["ShieldSeconds"] = 7200, ["Description"] = "No one can steal from your pen for 2 hours." },
            {
                ["Id"] = "SpeedRush",
                ["Type"] = "DeveloperProduct",
                ["Category"] = "Boost",
                ["Name"] = "Speed Rush",
                ["SuggestedRobux"] = 39,
                ["MarketplaceId"] = 3739570970,
                ["SpeedPercent"] = 0.2,
                ["MinSpeed"] = 500,
                ["Description"] = "Instantly gain +20% Speed (at least +500). Faster running, faster carrying.",
            },
            { ["Id"] = "PenSlot", ["Type"] = "DeveloperProduct", ["Category"] = "Boost", ["Name"] = "Extra Pen Slot", ["SuggestedRobux"] = 49, ["MarketplaceId"] = 3739570993, ["MaxBuys"] = 3, ["Description"] = "+1 permanent pen slot (up to 3)." },
            -- Csomagok (egyszer vehetők)
            {
                ["Id"] = "StarterPack", ["Type"] = "DeveloperProduct", ["Category"] = "Bundle", ["OneTime"] = "StarterPackBought",
                -- RandomItems: véletlen díszt ad → esély-kijelzés kötelező, és ahol tilos (PolicyService), ott a FixedAlt látszik helyette
                ["RandomItems"] = true, ["FixedAlt"] = "StarterPackFixed",
                ["Name"] = "Starter Pack", ["SuggestedRobux"] = 99, ["MarketplaceId"] = 3739571012, ["Badge"] = "WORTH ~450 R$",
                ["BoostSeconds"] = 1800, ["SpeedPercent"] = 0.5, ["MinSpeed"] = 750, ["IncomeMinutes"] = 60, ["MinCash"] = 6000,
                ["Eggs"] = { { ["Size"] = "Large", ["MinRarity"] = "Rare", ["Count"] = 1 } },
                ["Cosmetic"] = "StarterTrail", ["Title"] = "Early Elf",
                ["Description"] = "30 min 2x training, +50% Speed, 1 hour of income, a Large Rare+ ornament, Starter trail and title.",
            },
            {
                ["Id"] = "MegaPack", ["Type"] = "DeveloperProduct", ["Category"] = "Bundle", ["OneTime"] = "MegaPackBought",
                ["RandomItems"] = true, ["FixedAlt"] = "MegaPackFixed",
                ["Name"] = "North Pole Mega Pack", ["SuggestedRobux"] = 799, ["MarketplaceId"] = 3739571031,
                ["BoostSeconds"] = 10800, ["ExtraSlots"] = 3, ["ShieldSeconds"] = 43200,
                ["Eggs"] = { { ["Size"] = "Giant", ["MinRarity"] = "Rare", ["Count"] = 3 } },
                ["Cosmetic"] = "MegaTrail", ["Title"] = "North Pole Tycoon",
                ["Description"] = "3 hours 2x training, +3 pen slots, 3 Giant ornaments, 12 hour shield and an exclusive trail.",
            },
            -- Fix (véletlen nélküli) változatok azoknak az országoknak, ahol fizetős véletlen tárgy tilos.
            -- Ugyanaz a OneTime jelző: a kettő közül csak egyet lehet megvenni. Olcsóbb, kevesebb benne.
            {
                ["Id"] = "StarterPackFixed", ["Type"] = "DeveloperProduct", ["Category"] = "Bundle", ["OneTime"] = "StarterPackBought",
                ["FixedFor"] = "StarterPack",
                ["Name"] = "Starter Pack", ["SuggestedRobux"] = 69, ["MarketplaceId"] = 3739869352,
                ["BoostSeconds"] = 1800, ["SpeedPercent"] = 0.3, ["MinSpeed"] = 500, ["IncomeMinutes"] = 45, ["MinCash"] = 4000,
                ["Cosmetic"] = "StarterTrail", ["Title"] = "Early Elf",
                ["Description"] = "30 min 2x training, +30% Speed, 45 minutes of income, Starter trail and title.",
            },
            {
                ["Id"] = "MegaPackFixed", ["Type"] = "DeveloperProduct", ["Category"] = "Bundle", ["OneTime"] = "MegaPackBought",
                ["FixedFor"] = "MegaPack",
                ["Name"] = "North Pole Mega Pack", ["SuggestedRobux"] = 549, ["MarketplaceId"] = 3739869434,
                ["BoostSeconds"] = 7200, ["ExtraSlots"] = 2, ["ShieldSeconds"] = 43200,
                ["Cosmetic"] = "MegaTrail", ["Title"] = "North Pole Tycoon",
                ["Description"] = "2 hours 2x training, +2 pen slots, 12 hour shield and an exclusive trail.",
            },
            -- Edzés-bérletek: kicsi / közepes / nagy menü
            {
                ["Id"] = "HollyMotorPass",
                ["Type"] = "GamePass",
                ["Category"] = "Training",
                ["Name"] = "Holly Motor",
                ["SuggestedRobux"] = 249,
                ["MarketplaceId"] = 2107789030,
                ["TrainingMultiplier"] = 1.5,
                ["Model"] = "PaidTreadmill",
                ["Tier"] = 1,
                ["Color"] = { 255, 200, 60 },
                ["Description"] = "Train 50% faster. Same speed cap and gates.",
            },
            {
                ["Id"] = "RubyMotorPass",
                ["Type"] = "GamePass",
                ["Category"] = "Training",
                ["Name"] = "Ruby Motor",
                ["SuggestedRobux"] = 449,
                ["MarketplaceId"] = 2111484904,
                ["TrainingMultiplier"] = 2,
                ["Model"] = "PaidTreadmill",
                ["Tier"] = 2,
                ["Color"] = { 230, 50, 70 },
                ["Description"] = "Train 2x faster. Same speed cap and gates.",
            },
            {
                ["Id"] = "AuroraMotorPass",
                ["Type"] = "GamePass",
                ["Category"] = "Training",
                ["Name"] = "Aurora Motor",
                ["SuggestedRobux"] = 649,
                ["MarketplaceId"] = 2108526911,
                ["TrainingMultiplier"] = 3,
                ["Model"] = "PaidTreadmill",
                ["Tier"] = 3,
                ["Color"] = { 120, 90, 255 },
                ["Badge"] = "BEST VALUE",
                ["Description"] = "Train 3x faster. Same speed cap and gates.",
            },
            -- Örök bérletek
            { ["Id"] = "FastHatchPass", ["Type"] = "GamePass", ["Category"] = "Pass", ["Name"] = "Fast Hatch", ["SuggestedRobux"] = 149, ["MarketplaceId"] = 2111538889, ["HatchSpeed"] = 2, ["Description"] = "Ornaments hatch twice as fast. Forever." },
            { ["Id"] = "ExtraHatchersPass", ["Type"] = "GamePass", ["Category"] = "Pass", ["Name"] = "Twin Hatchers", ["SuggestedRobux"] = 199, ["MarketplaceId"] = 2110485039, ["ExtraHatchers"] = 2, ["Description"] = "+2 hatchers: hatch 2 more ornaments at once. Forever." },
            { ["Id"] = "VIPPass", ["Type"] = "GamePass", ["Category"] = "Pass", ["Name"] = "VIP", ["SuggestedRobux"] = 299, ["MarketplaceId"] = 2109348027, ["CashBonus"] = 0.1, ["Title"] = "VIP", ["Description"] = "+10% Cash, golden VIP tag above your head and a VIP title." },
            { ["Id"] = "DoubleCashPass", ["Type"] = "GamePass", ["Category"] = "Pass", ["Name"] = "Double Cash", ["SuggestedRobux"] = 399, ["MarketplaceId"] = 2111088911, ["CashMultiplier"] = 2, ["Description"] = "All pet income x2. During Double Cash events: x3." },
            {
                ["Id"] = "GoldRunnerStyle",
                ["Type"] = "GamePass",
                ["Category"] = "Style",
                ["Name"] = "Gilded Runner Style",
                ["SuggestedRobux"] = 79,
                ["MarketplaceId"] = 2107669095,
                ["Cosmetic"] = "GoldTrail",
                ["Description"] = "Golden trail: +10% run speed.",
            },
            {
                ["Id"] = "LanternLodgeStyle",
                ["Type"] = "GamePass",
                ["Category"] = "Style",
                ["Name"] = "Lantern Lodge Style",
                ["SuggestedRobux"] = 99,
                ["MarketplaceId"] = 2107483081,
                ["Cosmetic"] = "LanternLodge",
                ["Description"] = "Extra lanterns and gold fence colors. No stat bonus.",
            },
        },
        -- a bolt fejléc-sorrendje
        ["Categories"] = {
            { ["Id"] = "Bundle", ["Name"] = "Bundles" },
            { ["Id"] = "Micro", ["Name"] = "Quick Picks" },
            { ["Id"] = "Cash", ["Name"] = "Cash" },
            { ["Id"] = "Boost", ["Name"] = "Boosts" },
            { ["Id"] = "Training", ["Name"] = "Training Motors (forever)" },
            { ["Id"] = "Pass", ["Name"] = "Forever Passes" },
            { ["Id"] = "Style", ["Name"] = "Styles" },
        },
        ["PaidSlotsMax"] = 3,
        ["ShieldMaxSeconds"] = 86400,
        -- kezdőcsomag-ajánlat: rebirth nélkül, az első belépés utáni napokban, ülésenként egyszer
        ["StarterOffer"] = { ["Enabled"] = true, ["Product"] = "StarterPack", ["Days"] = 3, ["DelaySeconds"] = 90 },
        -- raid-riasztásnál pajzs-ajánlat (ennyi időnként legfeljebb egyszer)
        ["RaidOffer"] = { ["Enabled"] = true, ["Products"] = { "ShieldSmall", "ShieldLarge" }, ["CooldownSeconds"] = 600 },
        ["BoostOverflowAsCredit"] = true,
        -- elkapás után felajánlott Speed Rush: türelmi idő a belépés után, ismétlési szünet, minimum elkapásszám
        ["CaughtOffer"] = {
            ["Enabled"] = true,
            ["Product"] = "SpeedRush",
            ["GraceSeconds"] = 240,
            ["CooldownSeconds"] = 180,
            ["MinCatches"] = 2,
        },
    },
    ["Persistence"] = {
        ["StoreName"] = "STX_Profile_v2_beta",
        ["KeyPrefix"] = "u:",
        ["SchemaVersion"] = 2,
        ["AutosaveSeconds"] = 60,
        ["SessionLeaseSeconds"] = 180,
        ["LoadTimeoutSeconds"] = 20,
        ["MaxSaveRetries"] = 5,
        ["RetrySeconds"] = { 1, 2, 4, 8, 16 },
        ["BindToCloseBudgetSeconds"] = 25,
        ["ReceiptIdsMax"] = 4096,
    },
    ["UI"] = require(script.UI),
    ["Tutorial"] = {
        ["Steps"] = {
            {
                ["Id"] = 1,
                ["StringKey"] = "Tutorial1",
                ["Action"] = "Train",
                ["Target"] = 10,
            },
            {
                ["Id"] = 2,
                ["StringKey"] = "Tutorial2",
                ["Action"] = "ReachNest",
                ["Target"] = 1,
            },
            {
                ["Id"] = 3,
                ["StringKey"] = "Tutorial3",
                ["Action"] = "Pickup",
                ["Target"] = 1,
            },
            {
                ["Id"] = 4,
                ["StringKey"] = "Tutorial4",
                ["Action"] = "Deposit",
                ["Target"] = 1,
            },
            {
                ["Id"] = 5,
                ["StringKey"] = "Tutorial5",
                ["Action"] = "HatchCollectBuySlot4",
                ["Target"] = 1,
            },
        },
        ["Nest"] = { -128, 0, 410 },
        ["ForcedEgg"] = "E01",
        ["ForcedPet"] = "P01",
        ["ForcedMutation"] = "Plain",
        ["ForcedSize"] = "Regular",
        ["TargetFirstEggSeconds"] = 50,
        ["TargetFirstHatchSeconds"] = 105,
        ["ProtectedUntilStep"] = 5,
        ["PrivatePrompt"] = true,
        ["CashRewardStep4"] = 100,
        ["CashRewardStep5"] = 150,
        ["MaximumPrivateEggsPerServer"] = 8,
        ["PrivateGuardianTargetRecords"] = true,
    },
    ["Remotes"] = {
        {
            ["Name"] = "TrainRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 2,
            ["Fields"] = { "RequestId", "PadId", "Start" },
        },
        {
            ["Name"] = "TakeEggRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 3,
            ["Fields"] = { "RequestId", "EggGUID" },
        },
        {
            ["Name"] = "DropRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 2,
            ["Fields"] = { "RequestId" },
        },
        {
            ["Name"] = "RaidRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 2,
            ["Fields"] = { "RequestId", "PlotId", "EggGUID", "Start" },
        },
        {
            ["Name"] = "BonkRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 2,
            ["Fields"] = { "RequestId", "TargetUserId" },
        },
        {
            ["Name"] = "DepositRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 2,
            ["Fields"] = { "RequestId", "Slot" },
        },
        {
            ["Name"] = "CollectRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 2,
            ["Fields"] = { "RequestId" },
        },
        {
            ["Name"] = "UpgradeRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 2,
            ["Fields"] = { "RequestId", "Category", "Tier" },
        },
        {
            ["Name"] = "SellRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 1,
            ["Fields"] = { "RequestId", "PetGUID" },
        },
        {
            ["Name"] = "LockRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 2,
            ["Fields"] = { "RequestId" },
        },
        {
            ["Name"] = "FireRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 4,
            ["Fields"] = { "RequestId", "AimDirection" },
        },
        {
            ["Name"] = "ArenaRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 1,
            ["Fields"] = { "RequestId", "Enter" },
        },
        {
            ["Name"] = "RebirthRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 1,
            ["Fields"] = { "RequestId" },
        },
        {
            ["Name"] = "RivalReplyRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 1,
            ["Fields"] = { "RequestId", "Accept" },
        },
        {
            ["Name"] = "InboxClaimRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 1,
            ["Fields"] = { "RequestId", "RewardId" },
        },
        {
            ["Name"] = "StyleRequest",
            ["Direction"] = "ClientToServer",
            ["MaxPerSecond"] = 2,
            ["Fields"] = { "RequestId", "StyleId" },
        },
        {
            ["Name"] = "StateSnapshot",
            ["Direction"] = "ServerToClient",
            ["MaxPerSecond"] = 4,
            ["Fields"] = { "Sequence", "ServerTime", "PublicState", "PrivateState" },
        },
        {
            ["Name"] = "ActionResult",
            ["Direction"] = "ServerToClient",
            ["MaxPerSecond"] = 12,
            ["Fields"] = { "RequestId", "Ok", "StringKey", "Args" },
        },
        {
            ["Name"] = "EffectCue",
            ["Direction"] = "ServerToClient",
            ["MaxPerSecond"] = 20,
            ["Fields"] = { "EffectId", "WorldPosition", "ServerTime" },
        },
    },
    ["Architecture"] = {
        ["Root"] = "STXv2",
        ["Shared"] = { "GameConfig_v2", "RecipeBuilder", "Format" },
        ["Server"] = { "Bootstrap", "ProfileService", "MapService", "SpeedService", "EggService", "BaseService", "GuardianService", "PvPService", "CombatService", "BossService", "EventService", "EconomyService", "PurchaseService", "RemoteRouter" },
        ["Client"] = { "HUDController", "InputController", "EffectsController", "TutorialController" },
        ["PrivateFields"] = { "Cash", "Uncollected", "Receipts", "RewardQueue" },
        ["RequestCacheSeconds"] = 60,
        ["RequestCacheCount"] = 64,
        ["ServerNPCOwnership"] = true,
        ["ServerEggOwnership"] = true,
    },
    ["Models"] = require(script.Models),
    ["VFX"] = {
        ["NoExternalTextures"] = true,
        ["ParticlesTexture"] = "",
        ["ParticlesDefaultEnabled"] = false,
        ["LanternPointLight"] = {
            ["Color"] = { 255, 202, 91 },
            ["Brightness"] = 1.5,
            ["Range"] = 16,
            ["Shadows"] = false,
        },
        ["NeonPulseSeconds"] = 0.8,
        ["PickupHighlightSeconds"] = 0.5,
        ["PickupHighlightRGB"] = { 255, 202, 91 },
        ["HatchBurst"] = {
            ["Primitive"] = "Ball",
            ["Count"] = 8,
            ["Size"] = { 0.25, 0.25, 0.25 },
            ["RGB"] = { 255, 202, 91 },
            ["Material"] = "Neon",
            ["Radius"] = 4,
            ["LifetimeSeconds"] = 0.6,
            ["SeedAnglesDegrees"] = { 0, 45, 90, 135, 180, 225, 270, 315 },
        },
        ["GoldTrail"] = {
            ["Type"] = "Beam",
            ["Width"] = 0.3,
            ["Color"] = { 255, 202, 91 },
            ["Texture"] = "",
            ["LifetimeSeconds"] = 0.3,
            ["AttachmentOffsets"] = {
                { 0, 0.2, 0 },
                { 0, 0.2, 2 },
            },
        },
        ["Lighting"] = {
            ["ClockTime"] = 17.5,
            ["Brightness"] = 2,
            ["Ambient"] = { 110, 130, 155 },
            ["OutdoorAmbient"] = { 110, 130, 155 },
            ["FogStart"] = 5500,
            ["FogEnd"] = 7000,
        },
        ["CameraShakeMaxStuds"] = 0.15,
        ["CameraShakeSeconds"] = 0.2,
        ["FOVBase"] = 70,
        ["FOVRun"] = 76,
        ["FOVTweenSeconds"] = 0.3,
        ["GUIBillboardSize"] = { 200, 64 },
        ["GUIBillboardMaxDistance"] = 100,
        ["SurfaceTextSize"] = 28,
        ["FloatingIncomeIntervalSeconds"] = 3,
        ["AudioEnabled"] = false,
        ["MaxLocalBurstParts"] = 32,
        ["MaxLocalPointLights"] = 12,
        ["MaxHighlights"] = 8,
        ["IncomeToastString"] = "IncomeToast",
    },
    ["Scope"] = {
        ["Beta"] = { "8 players", "5 biomes", "26 ornaments", "30 pets", "5 guardians", "6 treadmill tiers", "2 paid training options", "4 launchers", "Krampus", "4 mini-bosses", "6 events", "12 slots", "3 hatchers", "50 levels", "5 rebirths", "Server-authoritative stealing", "Single-profile saves", "Primitive art" },
        ["Later"] = { "Trading", "Global leaderboard", "Cross-server events", "Offline income", "More biomes", "Quest chapters" },
        ["BetaPurchases"] = "Studio mock by default; live only after real marketplace IDs and receipt QA",
    },
}
-- Pure helpers: arrays are 1-based; all time values are seconds.
-- No Roblox globals or external require; directly usable by server and preview tools.
function Config.WalkSpeed(speed, carrying, sizeId, precision)
    local s = math.max(0, math.min(Config.Speed.Cap, speed))
    local SP = Config.Speed
    local result = SP.BaseWalkSpeed + math.min(SP.MaxWalkBonus, SP.SqrtFactor * math.sqrt(s))
    local knee = (SP.MaxWalkBonus / SP.SqrtFactor) ^ 2
    if s > knee and SP.ExtraSqrtFactor then
        result += SP.ExtraSqrtFactor * math.sqrt(s - knee)
    end
    if precision then
        result = math.min(result, 32)
    end
    if carrying then
        result = result * Config.Speed.CarryMultiplier
        for _, size in ipairs(Config.Sizes) do
            if size.Id == sizeId then
                result = result * size.CarryMultiplier
            end
        end
    end
    return result
end

-- Menekülési vonal (ward) számításához használt hordási tempó: a biom belépési Speedjéből, a régi (V4) képlettel
function Config.WardCarrySpeed(biome)
    local S = math.min(60000, biome.RequiredSpeed or 0)
    return (22 + math.min(130, 1.3 * math.sqrt(S))) * 0.85
end

-- a fészek zónájának (sorának) belépési Speedje: a mélyebb, gyorsabb zónákban gyorsabbak az őrök is
local function zoneEntrySpeed(biome, pos)
    local zone = pos and Config.ZoneAtZ(pos.Z)
    return math.max(biome.RequiredSpeed or 0, zone and zone.RequiredSpeed or 0)
end

local function nestGuardThreshold(biome, pos)
    local NG = Config.NestGuard
    local margin = NG.Margins[biome.Index or 0] or NG.DefaultMargin
    return margin * Config.WalkSpeed(zoneEntrySpeed(biome, pos), true, "Regular", false)
end

-- A fészek-őrök tempója és indulási késése. Az őr a betonplaccig (GuardianAI.AbandonAtZ) üldöz, ezért csak az szökik meg,
-- aki a díszt cipelve gyorsabb nála. Az őr tempója a zóna küszöbe (Margin × a zóna belépési Speedjén Regular díszt
-- cipelő játékos tempója) × ChaseRatio: a belépési Speeddel egy Regular dísz épp elvihető, a nagyobbakhoz több Speed kell.
function Config.NestGuardParams(biome, pos)
    local NG = Config.NestGuard
    return nestGuardThreshold(biome, pos) * (NG.ChaseRatio or 1), NG.MinDelay
end

-- Ajánlott Speed ennek a méretnek a biztonságos elviteléhez ebben a biomban (50-re felkerekítve); nil: a Speed-plafonnal sem
function Config.NestRecSpeed(biome, sizeId, pos)
    local entry = zoneEntrySpeed(biome, pos)
    local target = Config.NestGuardTopSpeed(biome, pos) / Config.NestGuard.RecBuffer
    if Config.WalkSpeed(entry, true, sizeId, false) >= target then
        return entry
    end
    local cap = Config.Speed.Cap
    if Config.WalkSpeed(cap, true, sizeId, false) < target then
        return nil
    end
    local lo, hi = entry, cap
    for _ = 1, 40 do
        local mid = (lo + hi) / 2
        if Config.WalkSpeed(mid, true, sizeId, false) >= target then
            hi = mid
        else
            lo = mid
        end
    end
    return math.ceil(hi / 50) * 50
end

-- Biom-zónák ------------------------------------------------------------------------------------------------
local function nextBiomeReq(biome)
    local entry = biome.RequiredSpeed or 0
    local nextReq
    for _, b in ipairs(Config.Biomes) do
        if b.Index == (biome.Index or 0) + 1 then
            nextReq = b.RequiredSpeed
        end
    end
    return math.min(Config.Speed.Cap, nextReq or entry * 1.12)
end

local zoneCache = {}
-- { {Biome, Index, Count, ZMin, ZMax, RowMin, RowMax, RequiredSpeed, RequiredRebirth}, ... } a biom elejétől
function Config.BiomeZones(biome)
    local hit = zoneCache[biome.Id]
    if hit then
        return hit
    end
    local zs = {}
    for _, p in ipairs(biome.Nests or {}) do
        table.insert(zs, p[3])
    end
    table.sort(zs)
    local rows = {}
    for _, z in ipairs(zs) do
        local r = rows[#rows]
        if r and z - r.Max <= Config.Zones.RowGap then
            r.Max = z
        else
            table.insert(rows, { Min = z, Max = z })
        end
    end
    if #rows == 0 then
        rows = { { Min = biome.ZMin, Max = biome.ZMax } }
    end
    local entry = biome.RequiredSpeed or 0
    local span = math.max(0, nextBiomeReq(biome) - entry) * Config.Zones.SpanShare
    local out = {}
    for k, r in ipairs(rows) do
        local req = entry + (k - 1) / #rows * span
        table.insert(out, {
            Biome = biome,
            Index = k,
            Count = #rows,
            ZMin = k == 1 and biome.ZMin or math.floor((rows[k - 1].Max + r.Min) / 2),
            RowMin = r.Min,
            RowMax = r.Max,
            RequiredSpeed = k == 1 and entry or math.floor(req / 50 + 0.5) * 50,
            RequiredRebirth = biome.RequiredRebirth or 0,
        })
    end
    for k, z in ipairs(out) do
        z.ZMax = out[k + 1] and out[k + 1].ZMin or biome.ZMax
    end
    zoneCache[biome.Id] = out
    return out
end

function Config.ZoneAtZ(z)
    for _, b in ipairs(Config.Biomes) do
        if z >= b.ZMin and z < b.ZMax then
            for _, zone in ipairs(Config.BiomeZones(b)) do
                if z >= zone.ZMin and z < zone.ZMax then
                    return zone
                end
            end
        end
    end
    return nil
end

function Config.ZoneOpen(zone, speed, rebirths)
    return (speed or 0) >= zone.RequiredSpeed and (rebirths or 0) >= zone.RequiredRebirth
end

-- Sorsolt őr-tempó (NestGuard.VariableFromBiome-tól) ----------------------------------------------------------
-- A fészek zónájának Speed-sávja: (a zóna küszöbe, a következő zóna / biom küszöbe)
function Config.NestSpeedBand(biome, pos)
    local entry = zoneEntrySpeed(biome, pos)
    local nextReq
    local zone = pos and Config.ZoneAtZ(pos.Z)
    if zone and zone.Biome == biome then
        local zs = Config.BiomeZones(biome)
        nextReq = zs[zone.Index + 1] and zs[zone.Index + 1].RequiredSpeed or nil
    end
    nextReq = nextReq or nextBiomeReq(biome)
    return entry, math.max(entry, nextReq)
end

function Config.NestGuardVariable(biome)
    return (biome.Index or 0) >= (Config.NestGuard.VariableFromBiome or math.huge)
end

-- A feldühödött őr tempója: a következő zóna küszöbén Regular díszt vivő játékosé × EnragedOverNext
function Config.NestGuardEnragedSpeed(biome, pos)
    local _, hi = Config.NestSpeedBand(biome, pos)
    return Config.WalkSpeed(hi, true, "Regular", false) * (Config.NestGuard.EnragedOverNext or 1.05)
end

-- roll01 (0..1) → (tempó stud/s, feldühödött-e). CatchChance alatt feldühödött, különben a fix fészek-tempó.
function Config.NestGuardRolledSpeed(biome, pos, roll01)
    if (roll01 or 1) < (Config.NestGuard.CatchChance or 0) then
        return Config.NestGuardEnragedSpeed(biome, pos), true
    end
    return (Config.NestGuardParams(biome, pos)), false
end

-- Sprint-szorzó ezen a biomon (a VariableFromBiome-tól nagyobb)
function Config.NestGuardBurstMult(biome)
    if Config.NestGuardVariable(biome) then
        return Config.NestGuard.VariableBurstMult or 2.2
    end
    return Config.GuardianAI.BurstMult or 1.6
end

-- Az ajánlott Speed alapja: a feldühödött őrrel is meglépő tempó (B4-től), különben a fix tempó
function Config.NestGuardTopSpeed(biome, pos)
    if Config.NestGuardVariable(biome) then
        return Config.NestGuardEnragedSpeed(biome, pos)
    end
    return (Config.NestGuardParams(biome, pos))
end

-- Fészek-dísz mérete a zónája (sora) és oldala szerint; rnd: 0..1 a "Big" sorsolásához.
-- Giant csak ott, ahol a Speed-plafonnal elvihető.
function Config.NestSize(biome, pos, rnd)
    local zone = Config.ZoneAtZ(pos.Z) or { Index = 1, Count = 3 }
    local rows = Config.Zones.SizeRows[zone.Count] or Config.Zones.SizeRows[3]
    local row = rows[math.clamp(math.floor((zone.Index - 1) / math.max(1, zone.Count - 1) * (#rows - 1) + 0.5) + 1, 1, #rows)]
    local id = pos.X < 0 and row[1] or row[2]
    if id == "Big" then
        id = ((rnd or 1) < Config.BigGiantChance and Config.NestRecSpeed(biome, "Giant", pos)) and "Giant" or "Large"
    end
    return id
end

function Config.ProductEntry(id)
    for _, x in ipairs(Config.Monetization.Entries) do
        if x.Id == id then
            return x
        end
    end
    return nil
end

-- Speed-termékek (Speed Rush, Speed Snack, Starter Pack): a jelenlegi Speed %-a, legalább MinSpeed, 50-re kerekítve
function Config.SpeedProductAmount(id, speed)
    local e = Config.ProductEntry(id)
    if not e or not e.SpeedPercent then
        return 0
    end
    local raw = math.max(e.MinSpeed or 0, (speed or 0) * e.SpeedPercent)
    return math.floor(raw / 50 + 0.5) * 50
end

function Config.SpeedRushAmount(speed)
    return Config.SpeedProductAmount("SpeedRush", speed)
end

-- Pénz-termékek: IncomeMinutes perc jövedelem (alapnak legalább a biom referencia-jövedelmének fele), min. MinCash, 100-ra kerekítve
function Config.CashProductAmount(id, incomePerSecond, biome)
    local e = Config.ProductEntry(id)
    if not e or not e.IncomeMinutes then
        return 0
    end
    local inc = math.max(incomePerSecond or 0, Config.ReferenceIncome(biome or 1) * 0.5)
    local raw = math.max(e.MinCash or 0, inc * 60 * e.IncomeMinutes)
    return math.floor(raw / 100 + 0.5) * 100
end

-- Nyitva van-e a biome: Speed ÉS rebirth-szám (V4: B6-tól rebirth is kell)
-- Nyitott világ (tesztelői kérés, 2026-12-04): a biomok és zónák nincsenek lezárva, bárki bemehet és lophat.
-- A RequiredSpeed csak ajánlás (táblák), a bolt-fejlesztések továbbra is a BiomeOpen szerint nyílnak.
Config.OpenWorld = true

function Config.BiomeOpen(biome, speed, rebirths)
    return (speed or 0) >= (biome.RequiredSpeed or 0) and (rebirths or 0) >= (biome.RequiredRebirth or 0)
end

-- A jelenlegi Speed (+ rebirth) alapján elérhető legmagasabb biome indexe (1..15)
function Config.HighestBiome(speed, rebirths)
    local b = 1
    for i, biome in ipairs(Config.Biomes) do
        if Config.BiomeOpen(biome, speed, rebirths) then
            b = math.max(b, i)
        end
    end
    return b
end

-- A megvett futópad-fokozatból ténylegesen használható: min(owned, b+1, 6). Legacy profilnál nincs korlát.
function Config.EffectiveTrainingTier(ownedTier, speed, legacy, rebirths)
    local owned = math.max(1, math.min(#Config.Treadmills, math.floor(ownedTier or 1)))
    if legacy then
        return owned
    end
    return math.min(owned, Config.HighestBiome(speed, rebirths) + 1)
end

-- Aktív alapmunka/s egy tevékenységhez ("Pad" | "Loop" | "Run" | nil)
-- V4 edzési licencek (biomonként végleges; B1 ingyenes). A régi T1–T6 futópad csak modell/tulajdon, szorzót nem ad.
Config.TrainingLicenses = {
    { ["Biome"] = 1, ["WorkPerSecond"] = 1.2, ["Price"] = 0 },
    { ["Biome"] = 2, ["WorkPerSecond"] = 3, ["Price"] = 6500 },
    { ["Biome"] = 3, ["WorkPerSecond"] = 15, ["Price"] = 86000 },
    { ["Biome"] = 4, ["WorkPerSecond"] = 60, ["Price"] = 940000 },
    { ["Biome"] = 5, ["WorkPerSecond"] = 135, ["Price"] = 9900000 },
    { ["Biome"] = 6, ["WorkPerSecond"] = 180, ["Price"] = 13000000 },
    { ["Biome"] = 7, ["WorkPerSecond"] = 240, ["Price"] = 19000000 },
    { ["Biome"] = 8, ["WorkPerSecond"] = 300, ["Price"] = 29000000 },
    { ["Biome"] = 9, ["WorkPerSecond"] = 360, ["Price"] = 44000000 },
    { ["Biome"] = 10, ["WorkPerSecond"] = 420, ["Price"] = 66000000 },
    { ["Biome"] = 11, ["WorkPerSecond"] = 480, ["Price"] = 98000000 },
    { ["Biome"] = 12, ["WorkPerSecond"] = 540, ["Price"] = 150000000 },
    { ["Biome"] = 13, ["WorkPerSecond"] = 600, ["Price"] = 220000000 },
    { ["Biome"] = 14, ["WorkPerSecond"] = 660, ["Price"] = 330000000 },
    { ["Biome"] = 15, ["WorkPerSecond"] = 720, ["Price"] = 500000000 },
}
Config.TrainingActivity = { Pad = 1, Loop = 1.1, Run = 0.7, Idle = 0.08 }
Config.TrainingCapMultiplier = 4.125

-- A most használható futópad-szint: a legmagasabb megvett (nincs biomhoz kötve; sorban vehetők meg)
function Config.ActiveLicense(owned, speed, rebirths)
    local best = 1
    for i = 1, #Config.TrainingLicenses do
        if i == 1 or (owned and owned["B" .. i]) then
            best = i
        end
    end
    return best, Config.TrainingLicenses[best].WorkPerSecond
end

-- Aktív alapmunka/s: licenc-ráta × aktivitás (Pad 1, Loop 1.1×tömeg, futás .7, tétlen .08)
function Config.ActivityWork(rate, activity, crowd)
    local A = Config.TrainingActivity
    if activity == "Pad" then
        return rate * A.Pad
    elseif activity == "Loop" then
        return rate * A.Loop * (crowd or 1)
    elseif activity == "Run" then
        return rate * A.Run
    end
    return rate * A.Idle
end

-- Teljes munka/s: W = min(ráta × 4.125, aktív × max(pass, boost, 1) × party)
function Config.TrainingWork(activeWork, speed, passMultiplier, boostActive, partyActive, rebirths, rate)
    local SP = Config.Speed
    local P = math.min(SP.PaidMultiplierCap, math.max(1, passMultiplier or 1, boostActive and 2 or 1))
    local E = partyActive and 1.25 or 1
    local cap = (rate or Config.TrainingLicenses[1].WorkPerSecond) * Config.TrainingCapMultiplier
    return math.min(cap, (activeWork or 0) * P * E)
end

-- Munka hozzáadása a Speedhez csökkenő hozammal: F(S) = S + S²/(2·scale), dS/dt = W·R / (1 + S/scale)
function Config.AddSpeedWork(speed, work, rebirths)
    local SP = Config.Speed
    local k = SP.SoftCapScale
    local R = Config.RebirthTrainingMult(rebirths)
    local S = math.max(0, speed)
    local F = S + S * S / (2 * k) + math.max(0, work) * R
    -- S = k·(sqrt(1 + 2F/k) − 1)
    return math.min(SP.Cap, k * (math.sqrt(1 + 2 * F / k) - 1))
end

-- Pillanatnyi tényleges Speed/s (kijelzéshez)
function Config.EffectiveSpeedGain(speed, work, rebirths)
    local R = Config.RebirthTrainingMult(rebirths)
    return work * R / (1 + math.max(0, speed) / Config.Speed.SoftCapScale)
end

function Config.CanEnterBiome(speed, biomeId, rebirths)
    for _, biome in ipairs(Config.Biomes) do
        if biome.Id == biomeId then
            return Config.BiomeOpen(biome, speed, rebirths)
        end
    end
    return false
end

-- Régi API: a tier alap munkája/s (V3-ban már nem tartalmaz rebirth/pass szorzót)
function Config.TrainingRate(tier)
    local treadmill = Config.Treadmills[math.max(1, math.min(#Config.Treadmills, math.floor(tier or 1)))]
    return treadmill.SpeedPerSecond
end

function Config.PetIncome(petId, mutationId, sizeId, houseTier, rebirths, doubleCash, grandfather)
    local base, mutation, size = 0, 1, 1
    for _, pet in ipairs(Config.Pets) do
        if pet.Id == petId then base = pet.IncomePerSecond end
    end
    for _, item in ipairs(Config.Mutations) do
        if item.Id == mutationId then mutation = item.IncomeMultiplier end
    end
    for _, item in ipairs(Config.Sizes) do
        if item.Id == sizeId then size = item.IncomeMultiplier end
    end
    local house = Config.Base.HouseUpgrades[math.max(1, math.min(3, math.floor(houseTier)))].IncomeMultiplier
    -- doubleCash: true = x2 (esemény), vagy szám = teljes pénz-szorzó (esemény + Double Cash bérlet + VIP)
    local cashMult = type(doubleCash) == "number" and doubleCash or (doubleCash and 2 or 1)
    return base * mutation * size * house * Config.RebirthIncomeMult(rebirths, grandfather) * cashMult
end

-- Elhelyezett petek alapjövedelme globális szorzók nélkül (jutalom-képletekhez)
function Config.BaseIncomeSum(pets)
    local total = 0
    for _, pet in pairs(pets or {}) do
        total += Config.PetIncome(pet.PetId, pet.MutationId, pet.SizeId, 1, 0, false)
    end
    return total
end

function Config.KrampusHP(players)
    return 30000 + 15000 * (math.max(1, math.min(8, math.floor(players))) - 1)
end

function Config.KrampusCash(damage)
    -- a HP 10x lett (fegyverek), a kifizetés ugyanannyi marad: 0.2 Cash / sebzés
    return math.min(50000, 500 + math.floor(0.2 * math.max(0, damage)))
end

function Config.ContributionGoal(maxHP, fraction, minimum)
    return math.max(minimum, math.ceil(maxHP * fraction))
end

function Config.RebirthCost(completed)
    local st = Config.Rebirth.Steps[math.floor(completed or 0) + 1]
    return st and st.RequiredCash or nil
end

-- V4 szorzók: jövedelem 1+.10r, edzés 1+.25r (r ≤ 20); régi profil: a migráláskori 1+.15·régi r megmarad, ha nagyobb
function Config.RebirthIncomeMult(rebirths, grandfather)
    local r = math.max(0, math.min(Config.Rebirth.Max, math.floor(rebirths or 0)))
    return math.max(1 + Config.Rebirth.IncomeAddPerRebirth * r, grandfather or 1)
end
function Config.RebirthTrainingMult(rebirths)
    local r = math.max(0, math.min(Config.Rebirth.Max, math.floor(rebirths or 0)))
    return 1 + Config.Rebirth.TrainingAddPerRebirth * r
end

-- Pet eredet-biome és leggyorsabb hatch-idő (cache-elve, egg poolokból)
local petOrigin, petHmin = nil, nil
local function buildPetOrigin()
    petOrigin, petHmin = {}, {}
    for _, egg in ipairs(Config.Eggs) do
        local bi = tonumber(tostring(egg.Biome):match("^B(%d+)$")) or 5 -- boss pool = B5
        for _, row in ipairs(egg.PetPool or {}) do
            local id = row.Pet
            petOrigin[id] = math.min(petOrigin[id] or 99, bi)
            petHmin[id] = math.min(petHmin[id] or math.huge, egg.HatchSeconds or 60)
        end
    end
end

function Config.PetOriginBiome(petId)
    if not petOrigin then buildPetOrigin() end
    return petOrigin[petId]
end

-- V4 szunnyadó pet: ha az eredet-biome magasabb a most elérhetőnél (Speed ÉS rebirth), nem termel és nem adható el.
-- LegacyActive: a migráláskor már termelő pet a következő önkéntes rebirth-ig aktív marad.
-- V4 pajta: 6 kezdő + megvett (max 14) + rebirthenként 1 + régi extra + Robux-hely (max 3), összesen legfeljebb 40
function Config.LockSeconds(profile): number
    local B = Config.Base
    return B.LockBaseSeconds + B.LockPerRebirthSeconds * (profile.Rebirths or 0) + B.LockBuySeconds * (profile.LockBuys or 0)
end

function Config.BarnCapacity(profile): number
	local B = Config.Base
	local bought = math.clamp(math.floor(tonumber(profile.PurchasedSlots) or 0), 0, B.PurchasableSlots)
	local reb = math.max(0, math.floor(tonumber(profile.Rebirths) or 0)) * B.SlotBonusPerRebirth
	local legacy = math.max(0, math.floor(tonumber(profile.LegacyExtraSlots) or 0))
	local paid = math.clamp(math.floor(tonumber(profile.PaidSlots) or 0), 0, Config.Monetization.PaidSlotsMax or 3)
	return math.min(B.MaxSlots, B.StartingSlots + bought + reb + legacy + paid)
end

function Config.PetActive(pet, profile)
    if pet.LegacyActive then
        return true
    end
    local origin = Config.PetOriginBiome(pet.PetId) or 1
    return origin <= Config.HighestBiome(profile.Speed, profile.Rebirths)
end

-- 2026-12-07: nincs alvó pet. A még el nem ért biomból származó pet is termel és eladható, de az alapjövedelme
-- legfeljebb a legmagasabb nyitott biomod legjobb petjéé; a biom elérésekor felszabadul a teljes jövedelem.
local bestBaseUpTo = nil
local function bestBaseIncome(biomeIndex)
    if not bestBaseUpTo then
        if not petOrigin then buildPetOrigin() end
        local byBiome = {}
        for _, def in ipairs(Config.Pets) do
            local o = petOrigin[def.Id]
            if o and not def.NoIndex then -- a heist-fa petek nem emelik a plafont
                byBiome[o] = math.max(byBiome[o] or 0, def.IncomePerSecond or 0)
            end
        end
        bestBaseUpTo = {}
        local best = 0
        for b = 1, #Config.Biomes do
            best = math.max(best, byBiome[b] or 0)
            bestBaseUpTo[b] = best
        end
    end
    return bestBaseUpTo[math.clamp(biomeIndex, 1, #Config.Biomes)] or 0
end

-- A pet jövedelem-szorzója (0..1]: 1, ha az eredet-biomja elérhető (vagy LegacyActive)
function Config.PetIncomeScale(pet, profile)
    if Config.PetActive(pet, profile) then
        return 1
    end
    local base = 0
    for _, def in ipairs(Config.Pets) do
        if def.Id == pet.PetId then base = def.IncomePerSecond or 0 end
    end
    local cap = bestBaseIncome(Config.HighestBiome(profile.Speed, profile.Rebirths))
    if base <= 0 or cap <= 0 then
        return 1
    end
    return math.min(1, cap / base)
end

-- A pet tényleges jövedelme (csökkentett, ha az eredet-biomja még nincs meg)
function Config.PetIncomeFor(pet, profile, cashMult)
    local inc = Config.PetIncome(pet.PetId, pet.MutationId, pet.SizeId, profile.HouseTier, profile.Rebirths, cashMult or false, profile.IncomeGrandfather)
    return inc * Config.PetIncomeScale(pet, profile)
end

-- Eladási ár ugyanazzal a csökkentéssel
function Config.PetSellValueFor(pet, profile)
    local v = Config.PetSellValue(pet.PetId, pet.MutationId, pet.SizeId)
    if v <= 0 then
        return 0
    end
    return math.max(1, math.floor(v * Config.PetIncomeScale(pet, profile)))
end

-- V4 rebirth-kapus bossok (design/PROGRESSION_V4.md 8.): a rebirth a tartós jogosultság
Config.BossGates = {
    Nutcracker = { Rebirth = 1, Weapon = "W03", Level = 5 },
    Golem = { Rebirth = 2, Weapon = "W05", Level = 10 },
    Yeti = { Rebirth = 3, Weapon = "W07", Level = 15 },
    Krampus = { Rebirth = 4, Weapon = "W07", Level = 15 },
    Brute = { Rebirth = 5, Weapon = "W09", Level = 25 },
}
Config.BossFail = { ActiveSeconds = 45, DamageFraction = 0.01, MinDamage = 30, IncomeSeconds = 10 }
function Config.BossOpen(id, rebirths): boolean
    local g = Config.BossGates[id]
    return g == nil or (rebirths or 0) >= g.Rebirth
end

-- Ref. pet-jövedelem a biome-hoz (jutalom-plafonokhoz)
function Config.ReferenceIncome(biomeIndex)
    local t = Config.Economy.ReferenceIncomeByBiome
    return t[math.max(1, math.min(#t, biomeIndex or 1))]
end

-- Eladási ár (V3): min(I * min(sec[rarity], .25*Hmin), cap[originBiome])
function Config.PetSellValue(petId, mutationId, sizeId)
    if not petOrigin then buildPetOrigin() end
    local def
    for _, pet in ipairs(Config.Pets) do
        if pet.Id == petId then def = pet end
    end
    local origin, hmin = petOrigin[petId], petHmin[petId]
    if not def or not origin or not hmin then
        return 0
    end
    local PS = Config.Economy.PetSell
    local I = Config.PetIncome(petId, mutationId, sizeId, 1, 0, false)
    local secs = math.min(PS.SecondsByRarity[def.Rarity] or 8, PS.HatchFraction * hmin)
    return math.max(1, math.floor(math.min(I * secs, PS.CapByOriginBiome[origin])))
end

function Config.NextKrampusUnix(now)
    return (math.floor((now - 900) / 1800) + 1) * 1800 + 900
end

function Config.IsDoubleCashUnix(now)
    return now % 3600 < 300
end

-- roll01 is supplied by a server Random instance, in [0, 1).
function Config.WeightedPick(rows, roll01)
    local total = 0
    for _, row in ipairs(rows) do total = total + row.Weight end
    if total <= 0 or roll01 < 0 or roll01 >= 1 then return nil end
    local threshold = roll01 * total
    local sum = 0
    for _, row in ipairs(rows) do
        sum = sum + row.Weight
        if threshold < sum then return row end
    end
    return nil
end

function Config.EggsForBiome(biomeId)
    local rows = {}
    for _, egg in ipairs(Config.Eggs) do
        if egg.Biome == biomeId and egg.SpawnWeight > 0 then
            table.insert(rows, {Id = egg.Id, Weight = egg.SpawnWeight})
        end
    end
    return rows
end

-- V4: a Map részei a biome-listából bővülnek (B6–B15 talaj + futósáv-szegély; futósáv, határfalak a pálya végéig)
do
    local M = Config.Map
    local have = {}
    for _, part in ipairs(M.Parts) do
        have[part.Name] = part
    end
    local last = Config.Biomes[#Config.Biomes]
    local zEnd = last.ZMax
    for i, b in ipairs(Config.Biomes) do
        local name = b.Id .. "Ground"
        if not have[name] then
            local len = b.ZMax - b.ZMin
            local mid = (b.ZMin + b.ZMax) / 2
            local rgb = (b.Palette and b.Palette[1]) or b.AmbientRGB or { 220, 230, 240 }
            table.insert(M.Parts, { ["Name"] = name, ["Shape"] = "Block", ["Size"] = { b.Size[1] or 480, 2, len }, ["RGB"] = rgb, ["Material"] = b.GroundMaterial or "Snow", ["Offset"] = { 0, -1, mid }, ["Rotation"] = { 0, 0, 0 }, ["Transparency"] = 0, ["CanCollide"] = true })
            for _, x in ipairs({ -46, 46 }) do
                table.insert(M.Parts, { ["Name"] = b.Id .. "TrackEdge" .. x, ["Shape"] = "Block", ["Size"] = { 0.5, 0.25, len }, ["RGB"] = { 255, 202, 91 }, ["Material"] = "Neon", ["Offset"] = { x, 0.25, mid }, ["Rotation"] = { 0, 0, 0 }, ["Transparency"] = 0, ["CanCollide"] = false })
            end
        end
    end
    -- kapu-tábla (útjelző) minden új biome elejére
    local signed = {}
    for _, d in ipairs(M.Decorations) do
        if d.Model == "Gate" then
            signed[d.Position[3]] = true
        end
    end
    for _, b in ipairs(Config.Biomes) do
        if not signed[b.ZMin] then
            table.insert(M.Decorations, { ["Model"] = "Gate", ["Position"] = { 0, 0, b.ZMin }, ["Yaw"] = 0, ["Label"] = b.Name })
        end
    end
    local track = have.RunTrack
    if track then
        local z1 = track.Offset[3] - track.Size[3] / 2
        track.Size = { track.Size[1], track.Size[2], zEnd - z1 }
        track.Offset = { track.Offset[1], track.Offset[2], (z1 + zEnd) / 2 }
    end
    local zMax = M.BoundsMax[3]
    for _, w in ipairs(M.WorldBarrierParts) do
        if w.Name == "West" or w.Name == "East" then
            local z1 = w.Offset[3] - w.Size[3] / 2
            w.Size = { w.Size[1], w.Size[2], zMax - z1 }
            w.Offset = { w.Offset[1], w.Offset[2], (z1 + zMax) / 2 }
        elseif w.Name == "North" then
            w.Offset = { w.Offset[1], w.Offset[2], zMax + 2 }
        end
    end
end

-- 2026-12-08: heist-fa díszek. A jutalom maga a fa: fa alakú dísz, amiből a fa kel ki (P121 / P122).
-- SpawnWeight 0: fészekben, titkos díszként és Index-jutalomként nem jelenik meg, csak a heist adja.
do
    local TreeLook = require(script.Parent.TreeLook)
    for _, t in ipairs({
        { Id = "E67", Name = "Great Tree Ornament", Biome = "B5", Pet = "P121", Style = "Great" },
        { Id = "E68", Name = "Colossal Tree Ornament", Biome = "B15", Pet = "P122", Style = "Colossal" },
    }) do
        table.insert(Config.Eggs, {
            Id = t.Id,
            Name = t.Name,
            Rarity = "Secret",
            Biome = t.Biome,
            SpawnWeight = 0,
            MultiWeight = 0,
            HatchSeconds = 300,
            TreeStyle = t.Style,
            PetPool = { { Pet = t.Pet, Weight = 100 } },
            Recipe = TreeLook.Recipe(t.Style),
        })
    end
end

-- 2026-12-07 (playtest): a keltetés marad, de a leghosszabb is legfeljebb 5 perc
Config.MaxHatchSeconds = 300
for _, egg in ipairs(Config.Eggs) do
    egg.HatchSeconds = math.min(egg.HatchSeconds, Config.MaxHatchSeconds)
end

-- 2026-12-07: Secret Ornament (10 percenként, xx:30-kor MEGA) és Index biom-jutalom
Config.SecretOrnament = {
    EverySeconds = 600,
    FirstSeconds = 180,
    TTLSeconds = 300,
    MegaMinuteOfHour = 30,
    MegaTTLSeconds = 480,
    BiomeDecay = 0.8, -- a k. biom súlya 0.8^(k-1): a pálya vége felé ritkább, de ott a legritkább dísz esik
    MutationWeights = { 0, 50, 35, 15 }, -- Plain soha
    Size = "Large",
    MegaSize = "Giant",
    MegaMutation = "Aurora",
    OffsetStuds = { 6, 14 },
}
Config.IndexReward = { IncomeBonus = 0.05, EggSize = "Giant", EggMutation = "Aurora" }

-- 2026-12-07 economy pass (playtest): pets earn 2x. Scaled once here so every reader
-- (income, sell price, Index, popups, cash products) stays consistent with the per-pet files.
do
    local k = 2
    for _, pet in ipairs(Config.Pets) do
        pet.IncomePerSecond *= k
    end
    for _, t in ipairs({ Config.Economy.ReferenceIncomeByBiome, Config.Economy.PetSell.CapByOriginBiome }) do
        for i, v in ipairs(t) do
            t[i] = v * k
        end
    end
end

return Config
