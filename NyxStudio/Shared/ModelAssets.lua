-- NyxStudio/Shared/ModelAssets.lua
-- Last updated: December 3, 2026 8:19pm Pacific
--
-- The built-in list of 3D effect models (AV.ModelPresets) and the shared
-- functions that put a model on a ModelSceneActor. The model previews and
-- every tool use these same functions, so a model looks the same in a
-- preview as it does where a tool displays it. Also saves and removes the
-- player's model favorites, each with its own name, category and view.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

--------------------------------------------------------------------------
-- Asset kinds
-- A model is identified by a kind and a numeric ID:
--   "SPELLVISUAL"  ModelSceneActor:SetSpellVisualKit(id, oneShot)
--   "FILEID"       ModelSceneActor:SetModelByFileID(id), a raw model file
--   "NONE"         no model
-- "FILEID" always means a 3D model file. A 2D texture file uses the kind
-- "TEXTURE" (see Art.lua).
-- Safety: SetModelByFileID crashes the game client when given a file ID
-- that is not a model, and addon code cannot catch that crash. For that
-- reason AV.SetActorModelByKind is the only place in NyxStudio that calls
-- it, and only for an ID that AV.IsVettedModelFileID accepts. SPELLVISUAL
-- IDs do not carry this risk.
--------------------------------------------------------------------------

AV.ModelAssetKinds = { "NONE", "SPELLVISUAL", "FILEID" }

-- Display text for each kind, used by choices and status lines.
AV.ModelAssetKindLabels = {
    NONE = "No model (plain bar)",
    SPELLVISUAL = "Spell Visual",
    FILEID = "Model file",
}

--------------------------------------------------------------------------
-- Built-in model list
-- Effects only: spell, ability, shield, orb and portal effects, and
-- skyboxes. Each entry is { name, kind, id }, and its name is the game's
-- own file name for the model (from the community listfile, without the
-- folder and the ".m2" ending). The list is in name order. To add a
-- model, add a line with its file name, the kind "FILEID" and its file
-- ID; both can be looked up in the community listfile.
--------------------------------------------------------------------------

AV.ModelPresets = {
    { name = "11fx_manaforgeomega_forgeweaveraraz_astralharvest_impact", kind = "FILEID", id = 6728238 },
    { name = "6_0_flamesofragnaros_enchant", kind = "FILEID", id = 1087046 },
    { name = "7fx_antorus_stars_state", kind = "FILEID", id = 1777377 },
    { name = "7fx_jailer_soultear_impact", kind = "FILEID", id = 1266187 },
    { name = "7fx_mythicplus_volcanicorb_precast", kind = "FILEID", id = 1580573 },
    { name = "7fx_nightmare_emeralddream_camera", kind = "FILEID", id = 1453148 },
    { name = "8fx_azerite_generic_empower_statechest", kind = "FILEID", id = 1989690 },
    { name = "8fx_generic_lightning_shield", kind = "FILEID", id = 2491069 },
    { name = "8fx_islands_azerite_elitecreaturebuff_world", kind = "FILEID", id = 2175907 },
    { name = "8fx_jaina_prismaticimagine_statebase", kind = "FILEID", id = 2563788 },
    { name = "8fx_nzothmental_largetentacles", kind = "FILEID", id = 3197070 },
    { name = "9du_progenitorraid_astralceilingburst01", kind = "FILEID", id = 4252446 },
    { name = "astral_recall_impact_base", kind = "FILEID", id = 165622 },
    { name = "astromancer_legionskybox01", kind = "FILEID", id = 1332376 },
    { name = "astromancer_oldgodskybox01", kind = "FILEID", id = 1333743 },
    { name = "bladesedgeskybox", kind = "FILEID", id = 130476 },
    { name = "blood_rain_main_impact_base", kind = "FILEID", id = 344548 },
    { name = "bloodelf_powerorb_green", kind = "FILEID", id = 192134 },
    { name = "bloodelf_powerorb_red", kind = "FILEID", id = 192135 },
    { name = "cfx_demonhunter_darkness_state", kind = "FILEID", id = 1413826 },
    { name = "cfx_demonhunter_eyebeam_missile", kind = "FILEID", id = 1251748 },
    { name = "cfx_druid_starfall_missile", kind = "FILEID", id = 1510438 },
    { name = "cfx_evoker_disintegrate_channel", kind = "FILEID", id = 4334639 },
    { name = "cfx_evoker_dreambreath_aura", kind = "FILEID", id = 4397319 },
    { name = "cfx_evoker_dreambreath_cast", kind = "FILEID", id = 4395087 },
    { name = "cfx_evoker_emeraldblossom", kind = "FILEID", id = 4322413 },
    { name = "cfx_evoker_livingflame_impact01", kind = "FILEID", id = 4417912 },
    { name = "cfx_hunter_aimedshot_impactchest", kind = "FILEID", id = 1601818 },
    { name = "cfx_kyrian_deathknight_debuff", kind = "FILEID", id = 3180255 },
    { name = "cfx_kyrian_druid_buff", kind = "FILEID", id = 3700896 },
    { name = "cfx_kyrian_mage_generic_precast", kind = "FILEID", id = 3090065 },
    { name = "cfx_kyrian_monk_statechest", kind = "FILEID", id = 3159362 },
    { name = "cfx_kyrian_paladin_castchest", kind = "FILEID", id = 3163647 },
    { name = "cfx_kyrian_priest_statechest", kind = "FILEID", id = 3155217 },
    { name = "cfx_kyrian_rogue_striketrail", kind = "FILEID", id = 3155220 },
    { name = "cfx_kyrian_shaman_nova", kind = "FILEID", id = 3515262 },
    { name = "cfx_kyrian_warlock_impactchest", kind = "FILEID", id = 3180254 },
    { name = "cfx_kyrian_warrior_casthand", kind = "FILEID", id = 3174182 },
    { name = "cfx_mage_prismaticbarrier_statebase", kind = "FILEID", id = 1576743 },
    { name = "cfx_mage_pyroblast_missile", kind = "FILEID", id = 1327018 },
    { name = "cfx_monk_songofchiji_missile", kind = "FILEID", id = 1498857 },
    { name = "cfx_necrolord_demonhunter_statechest", kind = "FILEID", id = 3692301 },
    { name = "cfx_necrolord_druid_buff", kind = "FILEID", id = 3531930 },
    { name = "cfx_necrolord_mage_castbase", kind = "FILEID", id = 3582018 },
    { name = "cfx_necrolord_priest_healimpact", kind = "FILEID", id = 3669920 },
    { name = "cfx_necrolord_warlock_missile", kind = "FILEID", id = 3546664 },
    { name = "cfx_necrolord_warrior_castbase", kind = "FILEID", id = 3536044 },
    { name = "cfx_nightfae_deathknight_casthand", kind = "FILEID", id = 3511229 },
    { name = "cfx_nightfae_demonhunter_impact", kind = "FILEID", id = 3621067 },
    { name = "cfx_nightfae_druid_statechest", kind = "FILEID", id = 3522396 },
    { name = "cfx_nightfae_hunter_missile", kind = "FILEID", id = 3589670 },
    { name = "cfx_nightfae_mage_channelhand", kind = "FILEID", id = 3525403 },
    { name = "cfx_nightfae_monk_castbase", kind = "FILEID", id = 3571662 },
    { name = "cfx_nightfae_paladin_casthands", kind = "FILEID", id = 3604184 },
    { name = "cfx_nightfae_priest_castbase", kind = "FILEID", id = 3612501 },
    { name = "cfx_nightfae_rogue_castbase", kind = "FILEID", id = 3605026 },
    { name = "cfx_nightfae_shaman_statechest", kind = "FILEID", id = 3595320 },
    { name = "cfx_nightfae_warlock_impactchest", kind = "FILEID", id = 3566448 },
    { name = "cfx_nightfae_warrior_casthand", kind = "FILEID", id = 3578438 },
    { name = "cfx_paladin_flashoflight_impactbase", kind = "FILEID", id = 2431679 },
    { name = "cfx_paladin_holyprecastgeneric_precasthand", kind = "FILEID", id = 2451919 },
    { name = "cfx_paladin_shieldofvengeance_impact", kind = "FILEID", id = 1269562 },
    { name = "cfx_paladin_templarsverdict_impact01", kind = "FILEID", id = 2097944 },
    { name = "cfx_priest_holyprecast_precastarm", kind = "FILEID", id = 1630153 },
    { name = "cfx_priest_shadowwordpain_impact", kind = "FILEID", id = 1662204 },
    { name = "cfx_rogue_eviscerate_impact", kind = "FILEID", id = 1277068 },
    { name = "cfx_shaman_healingrain_areabase", kind = "FILEID", id = 1696545 },
    { name = "cfx_venthyr_deathknight_statebase", kind = "FILEID", id = 3287856 },
    { name = "cfx_venthyr_druid_state_chest", kind = "FILEID", id = 3492058 },
    { name = "cfx_venthyr_paladin_areastate", kind = "FILEID", id = 3306057 },
    { name = "cfx_venthyr_priest_casthands", kind = "FILEID", id = 3501644 },
    { name = "cfx_venthyr_rogue_impact_chest", kind = "FILEID", id = 3500238 },
    { name = "cfx_venthyr_shaman_buff", kind = "FILEID", id = 3447652 },
    { name = "cfx_warlock_shadowbolt_missile", kind = "FILEID", id = 1955423 },
    { name = "cfx_warrior_bladestorm_statebase", kind = "FILEID", id = 1380809 },
    { name = "cfx_warrior_whirlwind_castbase", kind = "FILEID", id = 1113658 },
    { name = "dalaranskybox", kind = "FILEID", id = 235302 },
    { name = "deathknight_deathcoil_missile", kind = "FILEID", id = 165897 },
    { name = "deathknightfireskybox", kind = "FILEID", id = 235304 },
    { name = "deathwing_body_fire", kind = "FILEID", id = 532805 },
    { name = "deathwing_lava_burst", kind = "FILEID", id = 536119 },
    { name = "deathwing_lava_burst_impact", kind = "FILEID", id = 536122 },
    { name = "dragonbreath_fire", kind = "FILEID", id = 240866 },
    { name = "druid_astral_storm", kind = "FILEID", id = 590396 },
    { name = "fill_fire_state_01", kind = "FILEID", id = 840411 },
    { name = "fx_astralbreath_precast", kind = "FILEID", id = 6211591 },
    { name = "fx_astralformation_aura03", kind = "FILEID", id = 5062222 },
    { name = "holy_precast_med_hand", kind = "FILEID", id = 166337 },
    { name = "holy_precast_uber_hand", kind = "FILEID", id = 166339 },
    { name = "hyjal_skybox", kind = "FILEID", id = 317347 },
    { name = "infinite_timebomb_missile", kind = "FILEID", id = 530072 },
    { name = "jadespirit_high", kind = "FILEID", id = 622696 },
    { name = "legion_invasionskybox01", kind = "FILEID", id = 1394287 },
    { name = "mage_altertime_impact", kind = "FILEID", id = 628731 },
    { name = "mage_firefrostbolt", kind = "FILEID", id = 240950 },
    { name = "mage_timewarp_impact_head", kind = "FILEID", id = 463982 },
    { name = "mardum_netherskybox01", kind = "FILEID", id = 1251276 },
    { name = "mirrorimage_impact", kind = "FILEID", id = 240959 },
    { name = "monk_chiblast_precast_jade", kind = "FILEID", id = 915803 },
    { name = "monk_mist_precast", kind = "FILEID", id = 605614 },
    { name = "monk_transcendenceteleport_impact_base", kind = "FILEID", id = 614014 },
    { name = "netherstormskybox", kind = "FILEID", id = 130593 },
    { name = "nexus_dragonorb_01", kind = "FILEID", id = 196155 },
    { name = "nexus_magicorb_blue_01", kind = "FILEID", id = 196196 },
    { name = "nexus_magicorb_orange_01", kind = "FILEID", id = 196197 },
    { name = "nova_arcane_yellow", kind = "FILEID", id = 982959 },
    { name = "outlandskybox", kind = "FILEID", id = 219309 },
    { name = "paladin_avengershield_impact", kind = "FILEID", id = 512191 },
    { name = "paladin_holyprism_impact_chest", kind = "FILEID", id = 850709 },
    { name = "priest_guardianspirit_wings", kind = "FILEID", id = 1032585 },
    { name = "proc_fire_impact_low_red", kind = "FILEID", id = 1042745 },
    { name = "ribbontrail_rainbow", kind = "FILEID", id = 1417024 },
    { name = "shaman_astralshift", kind = "FILEID", id = 241013 },
    { name = "shaman_healing_rain", kind = "FILEID", id = 405429 },
    { name = "shaman_lavaburst", kind = "FILEID", id = 241017 },
    { name = "skywallraidskybox", kind = "FILEID", id = 428743 },
    { name = "sparkle_a", kind = "FILEID", id = 166027 },
    { name = "sparkler_white", kind = "FILEID", id = 426041 },
    { name = "spellreflection_state_shield", kind = "FILEID", id = 166940 },
    { name = "stratholmeskybox", kind = "FILEID", id = 130636 },
    { name = "sunwell_fel_portal", kind = "FILEID", id = 166998 },
    { name = "warlock_handofguldan_bolt", kind = "FILEID", id = 464038 },
    { name = "warlock_soulshard_indicator", kind = "FILEID", id = 611427 },
    { name = "webdangle01", kind = "FILEID", id = 189595 },
}

-- Marks every entry above as built in, so the lists can tell them from
-- the player's favorites that join AV.ModelPresets at login.
for _, preset in ipairs(AV.ModelPresets) do preset.builtIn = true end

-- Model files that no list or browser offers but that stay vetted (see
-- AV.IsVettedModelFileID below), so a saved setting that uses one still
-- loads. They are creatures, characters, places and objects rather than
-- effects or skies. The names are for reading only.
local LOADABLE_UNLISTED_MODELS = {
    { name = "Blood Elf Female (base model)", id = 116921 },
    { name = "Blood Elf Male (base model)", id = 117170 },
    { name = "Human Female (base model)", id = 119563 },
    { name = "Human Male (base model)", id = 119940 },
    { name = "Night Elf Female (base model)", id = 120590 },
    { name = "Orc Female (base model)", id = 121087 },
    { name = "Orc Male (base model)", id = 121287 },
    { name = "Alexstrasza (Dragon Aspect)", id = 234497 },
    { name = "Al'Akir (Elemental Lord)", id = 465108 },
    { name = "Arthas", id = 122965 },
    { name = "Arthas, the Lich King", id = 122968 },
    { name = "Anubisath", id = 122906 },
    { name = "Banshee", id = 123014 },
    { name = "Air Elemental", id = 122875 },
    { name = "Basilisk", id = 123020 },
    { name = "Bat (Mount)", id = 804506 },
    { name = "Alliance Lion (Mount)", id = 462736 },
    { name = "Demon Hunter - Base Creature Model", id = 123372 },
    { name = "Evoker - Dracthyr (Dragon Form)", id = 4207724 },
    { name = "Evoker - Dracthyr (Visage, Female)", id = 4220448 },
    { name = "Evoker - Dracthyr (Visage, Male)", id = 4395382 },
    { name = "Covenant Hall - Night Fae Monument Stand", id = 3158887 },
    { name = "Covenant Hall - Night Fae Anima Centerpiece", id = 3450621 },
    { name = "Covenant Hall - Kyrian Centerpiece", id = 3492566 },
    { name = "Covenant Hall - Kyrian Centerpiece (Level 1)", id = 3528990 },
    { name = "Covenant Hall - Venthyr Centerpiece Base", id = 3509617 },
    { name = "Covenant Hall - Venthyr Centerpiece (Crown)", id = 3534290 },
    { name = "Covenant Hall - Necrolord Banner", id = 3515634 },
    { name = "Covenant Hall - Necrolord Banner Toy", id = 3514168 },
    { name = "Covenant Hall - Necrolord Door", id = 3526857 },
    { name = "Covenant Hall - Mission Table", id = 3504304 },
    { name = "Amani - Loa Akil'zon (Eagle)", id = 6225101 },
    { name = "Amani - Lynx", id = 6254408 },
    { name = "Amani - Mountain Giant", id = 6327728 },
    { name = "Tuskarr - Fisherman", id = 126286 },
    { name = "Tuskarr - Glider", id = 4500203 },
    { name = "Tortollan", id = 1660381 },
    { name = "Tortollan (Possessed)", id = 7531583 },
    { name = "Vrykul - Female", id = 126397 },
    { name = "Vrykul (Zombified)", id = 126577 },
    { name = "Naga - Siren", id = 125069 },
    { name = "Naga - Naga Lord", id = 125075 },
    { name = "Naga - Naga Male", id = 125078 },
    { name = "Mogu", id = 576676 },
    { name = "Mogu King", id = 613021 },
    { name = "Arakkoa", id = 122910 },
    { name = "Arakkoa Warrior", id = 122924 },
    { name = "Arakkoa Golem", id = 1000727 },
    { name = "Sethrak - Caster", id = 1722600 },
    { name = "Sethrak - Melee", id = 1722611 },
    { name = "Drogbar", id = 1135341 },
    { name = "Drogbar Chieftain", id = 1248110 },
    { name = "Silithid (Qiraji)", id = 125891 },
    { name = "Silithid Tank", id = 125902 },
    { name = "Silithid Tank Boss", id = 125912 },
    { name = "Hozen", id = 536927 },
    { name = "Hozen - Monkey King", id = 666921 },
    { name = "Jinyu", id = 579571 },
    { name = "Jinyu - Deep Caster", id = 2617507 },
    { name = "Saurok - Primordial", id = 797342 },
    { name = "Ogre", id = 125263 },
    { name = "Ogre Warlord", id = 125293 },
    { name = "Ogre King", id = 125313 },
    { name = "Faceless One", id = 234606 },
    { name = "Faceless General", id = 250582 },
    { name = "Faceless One (Nightmare)", id = 1362229 },
    { name = "Void God", id = 126350 },
    { name = "Void Lord", id = 126353 },
    { name = "Void Terror", id = 126363 },
    { name = "Voidwalker", id = 126369 },
    { name = "Sylvanas Windrunner", id = 1245874 },
    { name = "Sylvanas (Shadowlands)", id = 3221727 },
    { name = "Deathwing", id = 386839 },
    { name = "Ragnaros", id = 125519 },
    { name = "Garrosh Hellscream", id = 387859 },
    { name = "Garrosh (Hulked)", id = 892526 },
    { name = "Kil'jaeden", id = 124682 },
    { name = "Azshara", id = 535719 },
    { name = "Xal'atath", id = 5159886 },
    { name = "Gul'dan", id = 1046305 },
    { name = "Gul'dan (Hulked)", id = 1321518 },
    { name = "Onyxia", id = 123465 },
    { name = "Nefarian", id = 123461 },
    { name = "Kel'Thuzad", id = 124677 },
    { name = "Malygos", id = 234714 },
    { name = "Illidan Stormrage", id = 124612 },
    { name = "Illidan (Abyssal)", id = 122866 },
    { name = "Sargeras", id = 1677811 },
    { name = "Aggramar", id = 1599045 },
    { name = "The Jailer", id = 1108258 },
    { name = "Naaru (Base Creature Model)", id = 125059 },
    { name = "Shadowflame Proto-Dragon", id = 4891920 },
    { name = "Felguard (Warlock Demon)", id = 123870 },
    { name = "Sindragosa (Frost Wyrm, Icecrown Citadel)", id = 4569787 },
    { name = "Ysera (Dragon Aspect)", id = 437089 },
    { name = "Nozdormu (Dragon Aspect)", id = 526474 },
    { name = "Yogg-Saron (Old God, Ulduar)", id = 253209 },
    { name = "Archimonde (Burning Legion)", id = 123769 },
    { name = "Reanimated Mannoroth (Legion, Broken Shore)", id = 1088090 },
    { name = "Zandalari Troll (Generic NPC)", id = 667439 },
    { name = "Heart of Azeroth (Neck Item Model)", id = 1962885 },
    { name = "Heart Forge Altar (BfA Intro)", id = 2924091 },
}

-- Models that were Nyx's Picks once and have left the list. No list
-- offers them, but they stay vetted (see AV.IsVettedModelFileID below),
-- so a saved setting that uses one still loads.
local RETIRED_PICK_MODELS = {
    { name = "7du_tombofsargeras_kiljaedenskybox01", id = 1598213 },
    { name = "7fx_deathtitan_sargerasrage_state", id = 1778136 },
    { name = "7fx_felwisps_curve_state", id = 1710511 },
    { name = "7fx_helya_fog_door", id = 1542588 },
    { name = "7fx_helya_shadow_breath", id = 1519525 },
    { name = "7fx_jailer_soulvortex_state", id = 1266189 },
    { name = "7fx_monk_mistsofsheilun_castworld", id = 1361764 },
    { name = "7fx_orderhallportal_deadscarrift", id = 1386636 },
    { name = "7fx_orderhallportal_ebonhold", id = 1386638 },
    { name = "7fx_orderhallportal_hallsofvalor", id = 1387281 },
    { name = "7fx_orderhallportal_heartofazeroth", id = 1386694 },
    { name = "7fx_orderhallportal_mardum", id = 1386637 },
    { name = "7fx_orderhallportal_netherlighttemple", id = 1386770 },
    { name = "7fx_orderhallportal_sanctumoflight", id = 1387204 },
    { name = "7fx_orderhallportal_templeoffivedawns", id = 1387282 },
    { name = "7fx_tombofsargeras_cathedralbeam01", id = 1595376 },
    { name = "7fx_ysera_portal_state", id = 1269397 },
    { name = "8fx_azerite_absorbcurrency_large_impactbase", id = 2101307 },
    { name = "8fx_azerite_generic_impacthigh_chest", id = 1983536 },
    { name = "8fx_azerite_generic_projectile02_missilefast", id = 2006342 },
    { name = "8fx_bloodgod_energypillar_bar", id = 2179557 },
    { name = "8fx_generic_spark_precast_breath", id = 2318728 },
    { name = "8fx_generic_void_shield", id = 2387313 },
    { name = "8fx_generic_water_shield", id = 2387314 },
    { name = "8fx_mother_fire_vi", id = 2163757 },
    { name = "8fx_nzothmental_callnzoth_state", id = 3196151 },
    { name = "8fx_sandwaterfall_a01", id = 1834531 },
    { name = "8fx_sandwaterfall_a02", id = 1834538 },
    { name = "9fx_generic_earth_charactershield", id = 4191057 },
    { name = "cfx_demonhunter_eyebeam_castbase", id = 1260182 },
    { name = "cfx_demonhunter_immolationaura_castbase", id = 1506804 },
    { name = "cfx_demonhunter_immolationaura_stateelbow", id = 1342608 },
    { name = "cfx_demonhunter_metamorphosisdps_impactbase", id = 1308539 },
    { name = "cfx_demonhunter_sigilofchains_castworld", id = 1344280 },
    { name = "cfx_demonhunter_sigilofflame_castworld", id = 1344277 },
    { name = "cfx_demonhunter_sigilofmisery_castworld", id = 1344279 },
    { name = "cfx_demonhunter_sigilofsilence_castworld", id = 1344278 },
    { name = "cfx_demonhunter_wings", id = 1281773 },
    { name = "cfx_evoker_deepbreath_impact", id = 4393020 },
    { name = "cfx_evoker_eternitysurge_channel", id = 4329695 },
    { name = "cfx_evoker_livingflame_cast", id = 4417911 },
    { name = "cfx_evoker_shatteringstar_impact", id = 4492658 },
    { name = "cfx_kyrian_demonhunter_casthand", id = 3188653 },
    { name = "cfx_kyrian_hunter_missile", id = 3166252 },
    { name = "cfx_necrolord_deathknight_impact", id = 3641048 },
    { name = "cfx_necrolord_hunter_missile01", id = 3580399 },
    { name = "cfx_necrolord_monk_statechest", id = 3677423 },
    { name = "cfx_necrolord_paladin_statehands", id = 3642557 },
    { name = "cfx_necrolord_rogue_casthand", id = 3515058 },
    { name = "cfx_necrolord_shaman_impact", id = 3671304 },
    { name = "cfx_paladin_beaconoflight_impact", id = 2429940 },
    { name = "cfx_venthyr_demonhunter_casthand", id = 3306818 },
    { name = "cfx_venthyr_hunter_missile", id = 3502077 },
    { name = "cfx_venthyr_mage_castbase", id = 3387666 },
    { name = "cfx_venthyr_warlock_impact_chest", id = 3487818 },
    { name = "cfx_venthyr_warrior_casthand", id = 3307733 },
    { name = "fel_hellfire_area_base", id = 166087 },
    { name = "frostycircle_sand", id = 382339 },
    { name = "icecrownraid_arthas_precipice_phase1_quad2", id = 340713 },
    { name = "kezanskybox", id = 332833 },
    { name = "monk_risingsunkick_impact_base", id = 616271 },
    { name = "nefarianflamebreath_v2", id = 428162 },
    { name = "sholazar_rainbow", id = 243884 },
    { name = "spell_evoker_eternitysurge_cone", id = 4064234 },
    { name = "spell_evoker_firebreath_cone", id = 4064233 },
    { name = "target_sylvanasshadow_state_centeronly", id = 4056164 },
    { name = "uldum_sandstorm01", id = 392676 },
    { name = "warlock_handofguldan_state_01", id = 443041 },
    { name = "warlock_shadowflame", id = 167165 },
}

--------------------------------------------------------------------------
-- Vetted model file IDs
-- A model file ID is vetted when it belongs to a FILEID entry of the
-- built-in list above, is in LOADABLE_UNLISTED_MODELS or RETIRED_PICK_MODELS, was picked from the
-- game model list and applied (the approved models, kept account-wide in
-- NyxStudioDB.approvedModels, so they load at login without the index),
-- or is listed in the full game model index (FullIndex.lua). Only a vetted
-- ID is ever passed to SetModelByFileID.
--------------------------------------------------------------------------

-- File IDs of the built-in FILEID presets and of LOADABLE_UNLISTED_MODELS.
-- Built here, once, from the lists exactly as this file defines them.
-- AV.RegisterModelPreset and favorites change AV.ModelPresets later, but
-- never this set, so a saved favorite cannot make its own file ID vetted.
-- The model a spell visual kit is played on: the game's invisible
-- stalker (creature/invisiblestalker/invisiblestalker.m2), a model with
-- the usual attachment points that draws nothing itself.
AV.SPELL_VISUAL_BASE_MODEL = 124640

local curatedModelFileIDs = { [AV.SPELL_VISUAL_BASE_MODEL] = true }
for _, preset in ipairs(AV.ModelPresets) do
    if preset.kind == "FILEID" and type(preset.id) == "number" then
        curatedModelFileIDs[preset.id] = true
    end
end
for _, model in ipairs(LOADABLE_UNLISTED_MODELS) do
    curatedModelFileIDs[model.id] = true
end
for _, model in ipairs(RETIRED_PICK_MODELS) do
    curatedModelFileIDs[model.id] = true
end

-- Returns the account-wide set of approved model file IDs
-- (NyxStudioDB.approvedModels), creating it when missing.
local function ApprovedModels()
    local db = NS.GetDB and NS:GetDB() or nil
    if not db then return {} end
    if type(db.approvedModels) ~= "table" then db.approvedModels = {} end
    return db.approvedModels
end

-- Returns true when id is a whole number above 0.
local function IsWholeID(id)
    return type(id) == "number" and id == id and id > 0 and id < math.huge and id == math.floor(id)
end

-- Returns true only when id is a positive whole number that is a curated
-- FILEID preset, an unlisted loadable model, an approved model or a model
-- in the full game index. Anything else, including strings, nil, zero,
-- negative and fractional numbers, returns false.
function AV.IsVettedModelFileID(id)
    if not IsWholeID(id) then return false end
    if curatedModelFileIDs[id] or ApprovedModels()[id] == true then return true end
    return AV.IsIndexModelFileID ~= nil and AV.IsIndexModelFileID(id)
end

-- Records a model picked from the game model list as approved, so it
-- loads at the next login before the index is loaded. Only an ID the
-- index holds is recorded; the curated ones need no record.
function AV.ApproveModelFileID(id)
    if not IsWholeID(id) or curatedModelFileIDs[id] then return false end
    if ApprovedModels()[id] then return true end
    if not (AV.IsIndexModelFileID and AV.IsIndexModelFileID(id)) then return false end
    ApprovedModels()[id] = true
    return true
end

-- Model file IDs already named in chat as refused, so each is named once.
local refusalShown = {}
-- True once a refused model has made NyxStudio load the index.
local indexLoadRetried = false

-- Returns true while the player is in combat.
local function InCombat()
    return InCombatLockdown ~= nil and InCombatLockdown() and true or false
end

-- Runs when a model by file ID id is about to be refused as not vetted.
-- Outside combat, the index addon is loaded when it is not yet (tried
-- once, since it may not have loaded with the game) and, when it holds
-- id, the model is approved and true is returned, so the caller loads
-- it. In combat nothing is tried yet and false is returned
-- (AV.LoadSceneModel tries again after combat). Otherwise a chat line,
-- once per ID, says how to allow the model.
function AV.HandleRefusedModel(id)
    if not IsWholeID(id) then return false end
    if InCombat() then return false end
    -- Asked for every time a model is refused while the index is missing
    -- (out of combat), not just once: the first load can fail after a
    -- /reload.
    if type(NyxStudioIndex_Models) ~= "string" then
        indexLoadRetried = true
        if C_AddOns and C_AddOns.LoadAddOn then pcall(C_AddOns.LoadAddOn, "NyxStudio_Index") end
    end
    if type(NyxStudioIndex_Models) == "string" and AV.ApproveModelFileID(id) then return true end
    if not refusalShown[id] then
        refusalShown[id] = true
        NS.Print("model " .. tostring(id) .. " wasn't loaded because it isn't in the built-in list; pick it again from Browse models to allow it.")
    end
    return false
end

-- Functions waiting for combat to end (see AV.AfterCombat).
local afterCombat = {}
local combatWatcher

-- Runs fn once the player leaves combat.
function AV.AfterCombat(fn)
    afterCombat[#afterCombat + 1] = fn
    if not combatWatcher and CreateFrame then
        combatWatcher = CreateFrame("Frame")
        combatWatcher:SetScript("OnEvent", function(self)
            self:UnregisterEvent("PLAYER_REGEN_ENABLED")
            local waiting = afterCombat
            afterCombat = {}
            for _, f in ipairs(waiting) do pcall(f) end
        end)
    end
    if combatWatcher then combatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED") end
end

--------------------------------------------------------------------------
-- File ID model check
-- Every window passes a model loaded by its file ID through
-- AV.ConfirmFileIDModel before it saves or sends it. Models can only be
-- picked from the game's model list (never typed), so there is no
-- question to ask: a listed file is approved and used, anything else is
-- refused.
--------------------------------------------------------------------------

-- The model file ID whose acceptance is running, so a tool that checks
-- the same model again while it is being applied (the Viewer's "Use for"
-- sends to a tool that checks too) does not run the work twice.
local acceptingID = nil

-- Checks a model loaded by file ID id before it is applied. A file the
-- game's model list holds (AV.IsVettedModelFileID) is approved
-- (AV.ApproveModelFileID) and onAccept runs at once. Any other id is
-- refused: onCancel runs and a chat message says the model was not
-- applied. Either callback may be nil. The name is kept from when this
-- asked first (removed in 1.5.43).
function AV.ConfirmFileIDModel(id, onAccept, onCancel)
    -- The model list may not be loaded yet (or its first load failed);
    -- it is asked for once more before the model is refused.
    if not AV.IsVettedModelFileID(id) and AV.FullIndexAvailable then AV.FullIndexAvailable() end
    if not AV.IsVettedModelFileID(id) then
        NS.Print("model not applied, because " .. tostring(id) ..
            " is not in the game's model list.")
        if onCancel then onCancel() end
        return
    end
    AV.ApproveModelFileID(id)
    local outer = acceptingID
    acceptingID = id
    local ok, err = pcall(onAccept or function() end)
    acceptingID = outer
    if not ok then error(err, 0) end
end

--------------------------------------------------------------------------
-- The model save note
-- Shown after a bar's model (Cast Bar, Resource Bars) is changed and
-- saved, until "Don't show again" is clicked (NyxStudioDB
-- .hideModelSaveNote).
--------------------------------------------------------------------------

AV.MODEL_SAVE_NOTE = "Due to some weirdness I couldn't figure out, a new model on a bar sometimes doesn't show at first. Saving loads it again a few times by itself; if it still doesn't show, click Save again. Sorry!"

-- Seconds after a save at which the saved model is loaded again, on top
-- of the load at once: a model often shows only after a second or third
-- load, the way clicking Save Changes a few times used to.
AV.MODEL_SAVE_RETRIES = { 0.4, 1.2 }

-- Runs reload now and again at each AV.MODEL_SAVE_RETRIES time. Each run
-- is wrapped, so one failure does not stop the others.
function AV.ReloadModelAfterSave(reload)
    if type(reload) ~= "function" then return end
    pcall(reload)
    if type(C_Timer) ~= "table" or type(C_Timer.After) ~= "function" then return end
    for _, t in ipairs(AV.MODEL_SAVE_RETRIES) do
        C_Timer.After(t, function() pcall(reload) end)
    end
end

-- Returns true when a saved model (kind and id) differs from another.
function AV.ModelChanged(a, b)
    a, b = type(a) == "table" and a or {}, type(b) == "table" and b or {}
    return (a.kind or "NONE") ~= (b.kind or "NONE") or tostring(a.id or 0) ~= tostring(b.id or 0)
end

-- Shows the model save note unless it was turned off. Returns true when
-- it was shown.
function AV.ShowModelSaveNote()
    local db = NS.GetDB and NS:GetDB()
    if type(db) == "table" and db.hideModelSaveNote then return false end
    if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then return false end
    StaticPopupDialogs.NYXSTUDIO_MODEL_SAVE_NOTE = StaticPopupDialogs.NYXSTUDIO_MODEL_SAVE_NOTE or {
        text = AV.MODEL_SAVE_NOTE,
        button1 = "Got it",
        button2 = "Don't show again",
        OnCancel = function(_, _, reason)
            local saved = NS.GetDB and NS:GetDB()
            if reason == "clicked" and type(saved) == "table" then saved.hideModelSaveNote = true end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
    }
    StaticPopup_Show("NYXSTUDIO_MODEL_SAVE_NOTE")
    return true
end

--------------------------------------------------------------------------
-- Preset registration
--------------------------------------------------------------------------

-- Adds a preset to AV.ModelPresets, or updates the kind and ID of the
-- preset that already has this name. Any tool can call it to register its
-- own presets.
function AV.RegisterModelPreset(name, kind, id)
    for _, preset in ipairs(AV.ModelPresets) do
        if preset.name == name then
            preset.kind = kind
            preset.id = id
            return
        end
    end
    table.insert(AV.ModelPresets, { name = name, kind = kind, id = id })
end

--------------------------------------------------------------------------
-- Model favorites
-- The player's saved models, kept in this character's saved variables
-- (AV.db.customModelPresets, set up in Library.lua), one record each:
--   { name, kind, id, category, view }
-- category is the player's own group name ("Favorites" by default), and
-- view is the preview's view when it was saved: { yaw, pitch, scale,
-- dist, panX, panY } (see ModelView:GetViewState in ModelBrowser.lua).
-- One model can be saved several times, each with its own name and view.
-- Every favorite of a kind that can be shown also has an entry in
-- AV.ModelPresets ({ name, kind, id, category, favorite = record }), so
-- every tool's model list offers it.
--------------------------------------------------------------------------

-- The category a favorite gets when none is chosen.
AV.FAVORITES_CATEGORY = "Favorites"

-- Returns the saved model favorites (an empty list before the saved
-- variables are ready).
function AV.ModelFavorites()
    if not AV.db then return {} end
    AV.db.customModelPresets = AV.db.customModelPresets or {}
    return AV.db.customModelPresets
end

-- Returns a category name tidied: trimmed, and AV.FAVORITES_CATEGORY when
-- empty.
function AV.TidyFavoriteCategory(category)
    category = type(category) == "string" and category:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if category == "" then return AV.FAVORITES_CATEGORY end
    return category
end

local favoriteListeners = {}

-- Adds fn to the functions run whenever the model favorites change (the
-- lists redraw their stars).
function AV.OnFavoritesChanged(fn)
    if type(fn) == "function" then favoriteListeners[#favoriteListeners + 1] = fn end
end

-- Brings the favorite entries of AV.ModelPresets up to date with the
-- saved favorites, changing the list in place (tools hold it): the old
-- favorite entries go, and one entry per favorite whose kind can be shown
-- is added at the end, in save order. Then runs the AV.OnFavoritesChanged
-- functions.
function AV.SyncModelFavorites()
    local list = AV.ModelPresets
    for i = #list, 1, -1 do
        if list[i].favorite then table.remove(list, i) end
    end
    for _, p in ipairs(AV.ModelFavorites()) do
        if AV.IsModelKindShown(p.kind) then
            list[#list + 1] = { name = p.name, kind = p.kind, id = p.id, category = p.category, favorite = p }
        end
    end
    for _, fn in ipairs(favoriteListeners) do pcall(fn) end
end

-- Returns the saved favorites of this kind and ID, oldest first.
function AV.FindModelFavorites(kind, id)
    local out = {}
    id = tonumber(id)
    for _, p in ipairs(AV.ModelFavorites()) do
        if p.kind == kind and tonumber(p.id) == id then out[#out + 1] = p end
    end
    return out
end

-- Returns true when the model of this kind and ID is saved as a favorite.
function AV.IsFavoriteModel(kind, id)
    if not AV.db or not AV.IsModelKindShown(kind) then return false end
    return #AV.FindModelFavorites(kind, id) > 0
end

-- Saves a model favorite and returns its record. fields: name, kind, id,
-- category and view (both optional). With replace (a saved record), that
-- favorite takes the new fields; otherwise a new favorite is added.
function AV.SaveModelFavorite(fields, replace)
    local record = replace
    if not record then
        record = {}
        table.insert(AV.ModelFavorites(), record)
    end
    record.name, record.kind, record.id = fields.name, fields.kind, fields.id
    record.category = AV.TidyFavoriteCategory(fields.category)
    record.view = fields.view
    AV.SyncModelFavorites()
    return record
end

-- Saves a model favorite by name: the favorite with this name takes the
-- new kind and ID, or a new one is added in category (default
-- AV.FAVORITES_CATEGORY). Used by the WA Decoder's Add buttons. Returns
-- the record.
function AV.SaveCustomModelPreset(name, kind, id, category)
    for _, p in ipairs(AV.ModelFavorites()) do
        if p.name == name then
            p.kind, p.id = kind, id
            AV.SyncModelFavorites()
            return p
        end
    end
    return AV.SaveModelFavorite({ name = name, kind = kind, id = id, category = category })
end

-- Removes a model favorite: the saved record which, or every favorite
-- named which when it is a name. Returns true when one was removed.
function AV.RemoveCustomModelPreset(which)
    local removed = false
    local saved = AV.ModelFavorites()
    for i = #saved, 1, -1 do
        if saved[i] == which or saved[i].name == which then
            table.remove(saved, i)
            removed = true
        end
    end
    AV.SyncModelFavorites()
    return removed
end

--------------------------------------------------------------------------
-- Shared model helpers
-- Used by the model previews and by every tool, so all of them render a
-- model in the same way.
--------------------------------------------------------------------------

-- Actors whose idle animation has started since their model was last
-- loaded. Weak keys, so a discarded actor is forgotten.
local animationStarted = setmetatable({}, { __mode = "k" })
local NO_SETTINGS = {}

-- Returns true for the kinds a model can be shown as: "SPELLVISUAL" and
-- "FILEID". Any other kind, including "NONE" and kinds NyxStudio does not
-- offer, shows nothing.
function AV.IsModelKindShown(kind)
    return kind == "SPELLVISUAL" or kind == "FILEID"
end

-- Sets the actor's model from a kind and an ID. Returns true when the game
-- call ran without a Lua error, and false for any other kind (such as
-- "NONE"), without any game call. The game gives no signal for an ID that
-- does not exist. For SPELLVISUAL, the actor first gets the invisible
-- stalker model (AV.SPELL_VISUAL_BASE_MODEL), because a spell visual kit
-- plays on the model it is attached to; passing loop == false plays the
-- visual once.
-- For FILEID, SetModelByFileID is called only when AV.IsVettedModelFileID
-- accepts the ID, or AV.HandleRefusedModel finds it in the index; any
-- other ID returns false without calling it, because a file ID that is
-- not a model crashes the game client.
function AV.SetActorModelByKind(actor, kind, id, loop)
    -- A newly loaded model starts its idle animation on the next
    -- AV.ApplyActorTransform.
    if actor then animationStarted[actor] = nil end
    if kind == "FILEID" then
        if not AV.IsVettedModelFileID(id) and not AV.HandleRefusedModel(id) then return false end
        return pcall(actor.SetModelByFileID, actor, id)
    elseif kind == "SPELLVISUAL" then
        pcall(actor.SetModelByFileID, actor, AV.SPELL_VISUAL_BASE_MODEL)
        return pcall(actor.SetSpellVisualKit, actor, id or 0, loop == false)
    end
    return false
end

-- Applies cfg's pose to the actor: scale (times scaleMul, default 1),
-- yaw, pitch and roll (in degrees), desaturation and alpha. It never
-- touches the animation and creates no tables, so it is safe to call
-- every frame (for example to grow a model with a bar's fill).
function AV.ApplyActorPose(actor, cfg, scaleMul)
    cfg = cfg or NO_SETTINGS
    pcall(actor.SetScale, actor, (cfg.scale or 1) * (scaleMul or 1))
    pcall(actor.SetYaw, actor, math.rad(cfg.yaw or 0))
    pcall(actor.SetPitch, actor, math.rad(cfg.pitch or 0))
    pcall(actor.SetRoll, actor, math.rad(cfg.roll or 0))
    pcall(actor.SetDesaturation, actor, cfg.desaturate and 1 or 0)
    pcall(actor.SetAlpha, actor, cfg.alpha or 1)
end

-- Applies cfg's pose (see AV.ApplyActorPose; scaleMul is optional) and,
-- the first time after the model was loaded with AV.SetActorModelByKind,
-- starts its idle animation. Calling it again only reapplies the pose,
-- so a running animation is never restarted.
function AV.ApplyActorTransform(actor, cfg, scaleMul)
    AV.ApplyActorPose(actor, cfg, scaleMul)
    if not animationStarted[actor] and actor.SetAnimation then
        pcall(actor.SetAnimation, actor, 0) -- idle animation, where the model has one
        animationStarted[actor] = true
    end
end

-- The camera's turn (radians). A scene camera with turn 0 looks along +X;
-- turn pi looks along -X. The camera sits at +X (cfg.cameraDistance), so
-- turn pi points it back at the model at the origin, as the game's own
-- orbit camera does (Blizzard's OrbitCameraMixin: yaw pi, placed at the
-- target minus its forward direction times the distance).
AV.CAMERA_YAW = math.pi

-- Places the scene camera cfg.cameraDistance away (default 3), facing
-- the model at the origin, with a field of view of cfg.fov degrees
-- (default 60).
-- cfg.panX and cfg.panY (default 0) slide the camera right and up without
-- turning it, as a share of the distance. The camera looks along the X
-- axis, so Y moves it sideways and Z up or down.
function AV.ApplySceneCamera(modelScene, cfg)
    cfg = cfg or {}
    local dist = cfg.cameraDistance or 3
    -- orbitPitch (radians, optional) moves the camera up (+) or down (-)
    -- round the model, looking at it, so the model is seen from above or
    -- below; the slide follows the tilted camera's right and up.
    local p = cfg.orbitPitch or 0
    local px, py = (cfg.panX or 0) * dist, (cfg.panY or 0) * dist
    local cosP, sinP = math.cos(p), math.sin(p)
    pcall(modelScene.SetCameraPosition, modelScene, dist * cosP - py * sinP, px, dist * sinP + py * cosP)
    pcall(modelScene.SetCameraOrientationByYawPitchRoll, modelScene, AV.CAMERA_YAW, p, 0)
    pcall(modelScene.SetCameraFieldOfView, modelScene, math.rad(cfg.fov or 60))
end

--------------------------------------------------------------------------
-- Loading a model into a scene safely
-- Each model scene keeps ONE actor for its whole life: a new model clears
-- the actor's model and sets the new one on the same actor, so no actor
-- is ever released while the game may still be loading its model. A model
-- is set only while the scene is visible; a load asked for a hidden scene
-- waits and runs when the scene is shown. AV.LoadModelDebounced waits
-- until the choice has been still for AV.MODEL_LOAD_DELAY seconds, so
-- quick clicking or scrolling through a list loads only the last pick.
-- Every game call is wrapped in pcall.
--------------------------------------------------------------------------

-- Seconds a choice must stay unchanged before AV.LoadModelDebounced loads
-- it.
AV.MODEL_LOAD_DELAY = 0.25

-- Per scene: { actor, token, pending, hooked }. Weak keys, so a discarded
-- scene is forgotten. token counts load requests; a waiting load runs
-- only while its token is still the newest.
local sceneLoads = setmetatable({}, { __mode = "k" })

local function SceneState(scene)
    local st = sceneLoads[scene]
    if not st then
        st = { token = 0 }
        sceneLoads[scene] = st
    end
    return st
end

-- Returns the scene's one actor, creating it the first time. Returns nil
-- when the scene cannot make an actor.
function AV.GetSceneActor(scene)
    if not scene then return nil end
    local st = SceneState(scene)
    if st.actor then return st.actor end
    if type(scene.CreateActor) ~= "function" then return nil end
    local ok, actor = pcall(scene.CreateActor, scene)
    if ok and actor then st.actor = actor end
    return st.actor
end

-- Empties the scene: cancels any waiting load and clears and hides its
-- actor's model. The actor itself is kept for the next model.
function AV.ClearSceneModel(scene)
    if not scene then return end
    local st = SceneState(scene)
    st.token = st.token + 1
    st.pending = nil
    local actor = st.actor
    if actor then
        pcall(actor.ClearModel, actor)
        pcall(actor.Hide, actor)
    end
end

-- Puts a model on the scene's actor now. onLoaded(actor, ok), when given,
-- runs after the game call (actor is nil when no model was set). A kind
-- that cannot be shown, or an ID that is not a positive number, empties
-- the scene instead. While the scene is not visible nothing is set: the
-- request waits and runs when the scene is shown. Returns true when the
-- model was set now.
function AV.LoadSceneModel(scene, kind, id, loop, onLoaded)
    if not scene then return false end
    local st = SceneState(scene)
    if not AV.IsModelKindShown(kind) or (tonumber(id) or 0) <= 0 then
        AV.ClearSceneModel(scene)
        if onLoaded then onLoaded(nil, false) end
        return false
    end
    st.token = st.token + 1
    if not scene:IsVisible() then
        st.pending = { kind = kind, id = id, loop = loop, onLoaded = onLoaded }
        if not st.hooked then
            st.hooked = true
            scene:HookScript("OnShow", function(self)
                local p = SceneState(self).pending
                if p then
                    SceneState(self).pending = nil
                    AV.LoadSceneModel(self, p.kind, p.id, p.loop, p.onLoaded)
                end
            end)
        end
        return false
    end
    st.pending = nil
    local actor = AV.GetSceneActor(scene)
    if not actor then
        if onLoaded then onLoaded(nil, false) end
        return false
    end
    pcall(actor.ClearModel, actor)
    local ok = AV.SetActorModelByKind(actor, kind, id, loop)
    pcall(ok and actor.Show or actor.Hide, actor)
    if onLoaded then onLoaded(ok and actor or nil, ok) end
    -- A model file refused in combat is tried again after combat, unless
    -- the scene has been given another model by then.
    if not ok and kind == "FILEID" and InCombat() and not AV.IsVettedModelFileID(tonumber(id)) then
        local token = st.token
        AV.AfterCombat(function()
            if SceneState(scene).token == token then AV.LoadSceneModel(scene, kind, id, loop, onLoaded) end
        end)
    end
    return ok
end

-- Asks for a model on the scene and loads it (with AV.LoadSceneModel)
-- only once no newer request has come for opts.delay seconds (default
-- AV.MODEL_LOAD_DELAY). opts: delay, loop, onLoaded(actor, ok). Without
-- C_Timer, or with a delay of 0, it loads at once. Returns nothing.
function AV.LoadModelDebounced(scene, kind, id, opts)
    if not scene then return end
    opts = opts or {}
    local delay = opts.delay or AV.MODEL_LOAD_DELAY
    if delay <= 0 or not (C_Timer and type(C_Timer.After) == "function") then
        AV.LoadSceneModel(scene, kind, id, opts.loop, opts.onLoaded)
        return
    end
    local st = SceneState(scene)
    st.token = st.token + 1
    st.pending = nil
    local token = st.token
    C_Timer.After(delay, function()
        if st.token ~= token then return end
        AV.LoadSceneModel(scene, kind, id, opts.loop, opts.onLoaded)
    end)
end

--------------------------------------------------------------------------
-- Framing a model by its size (Fit)
-- Once a model has loaded, the game can report the box it fills
-- (ModelSceneActor:GetActiveBoundingBox). A preview reads that box and
-- picks the size and slide that show the whole model, centered, in the
-- view. Spell visuals and particle effects often report no box until
-- their effects appear, so the box is asked for again a few times before
-- the preview gives up and uses the plain starting view.
--------------------------------------------------------------------------

-- How often (seconds) and how many times the box is asked for.
AV.FIT_RETRY_DELAY = 0.2
AV.FIT_RETRIES = 6
-- Share of the view the fitted model fills.
AV.FIT_FILL = 0.8
-- The Size Fit uses on a bar when the game reports no box for the model
-- (many spell effects are only particles, such as the Flames of
-- Ragnaros enchant). Size 1 shows such an effect as a dot on a bar; 5 is
-- the size those effects were set to by hand on a cast bar.
AV.FIT_NO_BOX_BAR_SIZE = 5

-- Returns the actor's box as minX, minY, minZ, maxX, maxY, maxZ, or nil
-- when the game reports none or an empty one. The game returns either six
-- numbers or two points ({ x, y, z } or with GetXYZ); both are read.
function AV.GetActorBounds(actor)
    if not actor or type(actor.GetActiveBoundingBox) ~= "function" then return nil end
    local ok, a, b, c, d, e, f = pcall(actor.GetActiveBoundingBox, actor)
    if not ok or a == nil then return nil end
    local x1, y1, z1, x2, y2, z2
    if type(a) == "number" then
        x1, y1, z1, x2, y2, z2 = a, b, c, d, e, f
    elseif type(a) == "table" and type(b) == "table" then
        local function xyz(v)
            if type(v.GetXYZ) == "function" then return v:GetXYZ() end
            return v.x, v.y, v.z
        end
        x1, y1, z1 = xyz(a)
        x2, y2, z2 = xyz(b)
    end
    local values = { x1, y1, z1, x2, y2, z2 }
    for i = 1, 6 do
        local v = values[i]
        if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    end
    local size = math.max(math.abs(x2 - x1), math.abs(y2 - y1), math.abs(z2 - z1))
    if size < 0.001 then return nil end
    return math.min(x1, x2), math.min(y1, y2), math.min(z1, z2), math.max(x1, x2), math.max(y1, y2), math.max(z1, z2)
end

-- Returns the size multiplier and the slide (panX, panY, a share of the
-- camera distance) that show the box whole and centered, for a camera
-- dist away with a field of view of fovDeg degrees. The box is taken at
-- size 1; the size scales it about the model's origin.
function AV.FitFromBounds(minX, minY, minZ, maxX, maxY, maxZ, dist, fovDeg)
    dist, fovDeg = dist or 3, fovDeg or 60
    local half = math.max(maxY - minY, maxZ - minZ) / 2
    if half < 0.0005 then half = 0.0005 end
    local visibleHalf = dist * math.tan(math.rad(fovDeg) / 2)
    local scale = visibleHalf * AV.FIT_FILL / half
    local centerY, centerZ = (minY + maxY) / 2, (minZ + maxZ) / 2
    return scale, centerY * scale / dist, centerZ * scale / dist
end

-- Asks the actor for its box every AV.FIT_RETRY_DELAY seconds, up to
-- AV.FIT_RETRIES times, while isCurrent() stays true (it turns false
-- when another model replaced this one). onReady(minX, ..., maxZ) runs
-- with the first box found; onTimeout() runs when none came. The first
-- check is immediate.
function AV.WhenActorBoundsReady(actor, isCurrent, onReady, onTimeout)
    local tries = 0
    local function check()
        if isCurrent and not isCurrent() then return end
        local loaded = true
        if type(actor.IsLoaded) == "function" then
            local ok, v = pcall(actor.IsLoaded, actor)
            loaded = not ok or v ~= false
        end
        local x1, y1, z1, x2, y2, z2
        if loaded then x1, y1, z1, x2, y2, z2 = AV.GetActorBounds(actor) end
        if x1 then
            if onReady then onReady(x1, y1, z1, x2, y2, z2) end
            return
        end
        tries = tries + 1
        if tries > AV.FIT_RETRIES or not (C_Timer and C_Timer.After) then
            if onTimeout then onTimeout() end
            return
        end
        C_Timer.After(AV.FIT_RETRY_DELAY, check)
    end
    check()
end

--------------------------------------------------------------------------
-- Inverted controls
-- One account-wide choice (NyxStudioDB.invertModelControls, off by
-- default) that every model preview reads: when on, each drag in a
-- preview moves the other way (spin, tilt and slide). Scroll zoom is not
-- affected.
--------------------------------------------------------------------------

-- Returns true when the model previews' drag directions are reversed.
function AV.ModelControlsInverted()
    local db = NS.GetDB and NS:GetDB()
    return type(db) == "table" and db.invertModelControls == true
end

-- Turns inverted model controls on or off for the whole account.
function AV.SetModelControlsInverted(on)
    local db = NS.GetDB and NS:GetDB()
    if type(db) == "table" then db.invertModelControls = on and true or false end
end

--------------------------------------------------------------------------
-- Model framing around a bar
-- A bar's model scene is larger than the bar: the bar plus a margin of
-- one bar length (its longer side) on every side. The field of view is
-- widened to match, so the effect is drawn at the same size it would be
-- in a scene exactly the bar's size, and the bar (which clips the scene)
-- shows the same picture. The extra room lets the effect be moved
-- anywhere over the bar without running off the scene's edge, and lets
-- a preview show the whole scene with the bar's outline on it.
--
-- cfg.offsetX and cfg.offsetY move the scene's center from the bar's
-- center, as a share of the bar's width and height (0.5 = half the bar,
-- right or up). They reach as far as the scene's margin, so the bar can
-- sit anywhere on the scene (AV.BarOffsetLimit).
--------------------------------------------------------------------------

-- Returns the scene's width and height for a w by h bar.
function AV.BarSceneSize(w, h)
    local m = math.max(w, h)
    return w + 2 * m, h + 2 * m
end

-- Returns the farthest offsetX and offsetY for a w by h bar: the offsets
-- that put the bar at the scene's edge. For a bar wider than tall that
-- is 1 sideways and w / h up or down.
function AV.BarOffsetLimit(w, h)
    w, h = math.max(1, tonumber(w) or 1), math.max(1, tonumber(h) or 1)
    local m = math.max(w, h)
    return m / w, m / h
end

-- Returns the field of view (degrees) for a scene sceneH tall that draws
-- the effect at the size fov (degrees) gives in a scene barH tall.
function AV.WidenFov(fov, sceneH, barH)
    if not barH or barH <= 0 then return fov end
    local k = sceneH / barH
    local wide = 2 * math.deg(math.atan(k * math.tan(math.rad(fov) / 2)))
    return math.min(179, wide)
end

-- Sizes scene for a w by h bar and centers it on anchor (normally the
-- bar's frame) moved by cfg.offsetX and cfg.offsetY, all times scale
-- (1 by default; previews pass a smaller scale). Then aims its camera
-- with the widened field of view.
function AV.PlaceBarScene(scene, anchor, w, h, cfg, scale)
    cfg, scale = cfg or {}, scale or 1
    local sw, sh = AV.BarSceneSize(w, h)
    scene:ClearAllPoints()
    scene:SetSize(sw * scale, sh * scale)
    scene:SetPoint("CENTER", anchor, "CENTER", (cfg.offsetX or 0) * w * scale, (cfg.offsetY or 0) * h * scale)
    AV.ApplySceneCamera(scene, {
        cameraDistance = cfg.cameraDistance,
        fov = AV.WidenFov(cfg.fov or 60, sh, h),
    })
end
