-- NyxStudio_Index/ArtIndexData.lua
-- Last updated: November 15, 2026 12:12am Pacific
--
-- Generated data for NyxStudio's art lists (the Texture Viewer and the
-- art designer in the Cast Bar, Resource Bars and Themes tabs): the game's interface art, atlases and spell
-- textures from Warlords of Draenor on, picked by eye. One line per item:
-- "kind;value;category;expansion;name;width;height;tier;themes", grouped by
-- category, best tier first, then by name. kind is T (texture, value is its
-- file number) or A (atlas, value is its name). width and height are in
-- pixels. tier is 1 (standout), 2 (good themed art), 3 (plain building
-- block) or 0 (not rated). themes is a comma list of theme tags (may be
-- empty). A piece cut out of a sheet ends with a tenth field, its crop:
-- "left,right,top,bottom" as fractions of the file; its width and height
-- are the piece's own. An eleventh field "ADD" marks art made for the
-- Add blend (a glow on a black ground); the crop before it may be empty.
-- Pickers start such art in Add blend, and it can be switched back to
-- Normal. The whole list is one long string read the first time a list
-- asks for it (Shared/FullIndex.lua in NyxStudio).

NyxStudioIndex_Info = NyxStudioIndex_Info or {}
NyxStudioIndex_Info.artUpdated = "Nov 2026"

NyxStudioIndex_ArtCategories = { "Bars and fills", "Borders and frames", "Glows and sparks", "Backgrounds and panels", "Icons and symbols", "Buttons", "Masks and shapes", "Arrows and markers", "Spell effects", "Ornaments", "Fonts and numbers", "Other" }
NyxStudioIndex_ArtExpansions = { PRE = "Before Warlords of Draenor", WOD = "Warlords of Draenor", LEG = "Legion", BFA = "Battle for Azeroth", SL = "Shadowlands", DF = "Dragonflight", TWW = "The War Within", MID = "Midnight" }

NyxStudioIndex_Art = [[
T;1237905;Bars and fills;LEG;Blazing fire bar;256;64;1;Fire
T;1412745;Bars and fills;LEG;Blue demon rune ribbon;256;64;1;Demonic,Arcane
T;1006553;Bars and fills;WOD;Bramble bar;256;64;1;Nature,Earth
A;FontStyle_Legion;Bars and fills;LEG;Fel cracked fill;256;256;1;Fel
T;1588827;Bars and fills;LEG;Inquisition torment fill flash;256;64;1;Venthyr,Void,Gold
T;1031661;Bars and fills;WOD;Kargath crowd flash;256;64;1;Fire,Horde
T;3193608;Bars and fills;BFA;N'Zoth ornate bar flash;256;64;1;Void,Gold
T;1129701;Bars and fills;LEG;Shadow paladin rune bar bgnd;256;64;1;Void,Runic
T;4918749;Bars and fills;DF;Shadowflame edge fill;256;256;1;Fire,Shadow
T;1006556;Bars and fills;WOD;Vine bar;256;64;1;Nature
T;978573;Bars and fills;WOD;Violet demon rune ribbon;256;64;1;Demonic,Shadow
T;1452758;Bars and fills;LEG;Xavius nightmare fill;256;64;1;Shadow,Void,Nightmare
T;4696956;Bars and fills;DF;Alchemy bar fill (still);858;36;2;Profession,Arcane;0,0.41895,0,0.01758
A;_AllianceFrame_ParchmentHeader-Mid;Bars and fills;BFA;Alliance blue header;128;41;2;Alliance
A;Campaign_Alliance;Bars and fills;WOD;Alliance campaign header;608;138;2;Alliance
A;campaign_LegacyoftheAmani;Bars and fills;MID;Amani campaign header;608;138;2;Troll
A;Campaign_Arator;Bars and fills;TWW;Arator campaign header;608;138;2;Gold
A;Mage-ArcaneChargeBar;Bars and fills;LEG;Arcane charge bar;125;15;2;Arcane
T;878087;Bars and fills;WOD;Arcane twisting link;256;128;2;Arcane
T;3614115;Bars and fills;SL;Ardenweald anima bar fill;256;64;2;NightFae,Covenant
A;Campaign_Ardenweald;Bars and fills;SL;Ardenweald campaign header;608;138;2;NightFae
T;898401;Bars and fills;WOD;Arsenal bar fill;256;64;2;Fire,Metal
T;1769135;Bars and fills;LEG;Artifact Argus blue ribbon;256;128;2;Arcane,Frost
T;1616364;Bars and fills;LEG;Artifact blue ribbon;256;128;2;Arcane,Frost
T;1710434;Bars and fills;LEG;Artifact cyan ribbon;256;128;2;Arcane,Frost
T;1601914;Bars and fills;LEG;Artifact dark red ribbon;256;128;2;Blood,Fire
T;2016949;Bars and fills;LEG;Artifact fel ribbon;256;128;2;Fel
T;1659449;Bars and fills;LEG;Artifact fire ribbon;256;128;2;Fire
T;1601928;Bars and fills;LEG;Artifact light blue ribbon;256;128;2;Arcane,Frost
T;2159764;Bars and fills;LEG;Artifact nature ribbon;256;128;2;Nature,Fel
T;1632952;Bars and fills;LEG;Artifact pale gold ribbon;256;128;2;Holy
T;1601921;Bars and fills;LEG;Artifact pink ribbon;256;128;2;Arcane
T;5014246;Bars and fills;LEG;Artifact power fill (still);39;632;2;Artifact,Gold;0,0.01904,0,0.61719
T;1778199;Bars and fills;LEG;Artifact red ribbon;256;128;2;Blood
T;1601907;Bars and fills;LEG;Artifact red-orange ribbon;256;128;2;Fire
T;1661520;Bars and fills;LEG;Artifact thick gold ribbon;256;128;2;Holy
T;5100662;Bars and fills;LEG;Artifact void ribbon;256;128;2;Void,Arcane
T;1601932;Bars and fills;LEG;Artifact yellow ribbon;256;128;2;Holy,Gold
A;Unit_Druid_AstralPower_Fill;Bars and fills;TWW;Astral power fill;126;10;2;Druid,Celestial
T;6383310;Bars and fills;MID;Astral wave band;512;512;2;Celestial,Arcane
T;2203828;Bars and fills;BFA;Azerite bar fill;256;64;2;Azerite,Gold
A;Campaign_Azurespan;Bars and fills;DF;Azure Span campaign header;608;138;2;Dragonflight,Frost
A;BastionAnima-Horizontal-Fill;Bars and fills;SL;Bastion anima bar;256;50;2;Kyrian,Frost
T;3614119;Bars and fills;SL;Bastion anima bar fill;256;64;2;Kyrian,Covenant
A;Campaign_Bastion;Bars and fills;SL;Bastion campaign header;608;138;2;Kyrian
T;4683154;Bars and fills;DF;Blacksmithing bar fill (still);858;36;2;Profession,Fire;0,0.41895,0,0.01758
T;1000103;Bars and fills;WOD;Blood beam;256;128;2;Blood
T;878088;Bars and fills;WOD;Blood twisting link;256;128;2;Blood
T;3519777;Bars and fills;SL;Blue braided beam;512;256;2;Arcane
T;3698708;Bars and fills;SL;Blue glow bar;512;512;2;Kyrian
T;3177009;Bars and fills;SL;Blue line bar;256;256;2;Kyrian
A;delves-companion-progress-fill-blue;Bars and fills;TWW;Blue progress ring;166;166;2;Frost
A;SpecDial_Fill_Flipbook_DefaultBlue;Bars and fills;DF;Blue ring fill;329;328;2;Arcane
T;5855140;Bars and fills;TWW;Blue rune beam;128;128;2;Arcane,Shadow
T;3511255;Bars and fills;SL;Blue streak bar;256;128;2;NightFae
T;1043314;Bars and fills;WOD;Blue streak fill;64;64;2;Arcane
T;1990284;Bars and fills;BFA;Blue twisted beam;256;128;2;Arcane,Water
T;3195317;Bars and fills;SL;Blue twisted ribbon;256;128;2;Arcane
T;878104;Bars and fills;WOD;Blue web glow bar;256;64;2;Arcane,Lightning
T;878105;Bars and fills;WOD;Blue-violet web glow bar;256;64;2;Arcane,Shadow
T;1059356;Bars and fills;WOD;Bullet bar fill;256;64;2;Tech
A;Campaign_1027;Bars and fills;DF;Campaign header violet;608;138;2;Neutral
A;Campaign_Candle;Bars and fills;TWW;Candle campaign header;608;138;2;Fire
A;thewarwithin-landingpage-renownbutton-candle;Bars and fills;SL;Candle renown bar;508;160;2;Earth
A;_ClassHall_ParchmentHeader-Mid;Bars and fills;LEG;Class hall gold header;128;41;2;ClassHall,Gold
A;_ClassHall_ParchmentHeaderSelect-Mid;Bars and fills;LEG;Class hall gold header;128;41;2;ClassHall,Gold
A;UF-DDH-CollapsingStar-Bar;Bars and fills;MID;Collapsing star bar;124;10;2;Void,DemonHunter
T;840385;Icons and symbols;WOD;Conduit swirl icon;44;43;2;Soulbind,Shadowlands,Frost;0.16797,0.33984,0.15625,0.82812
T;840387;Icons and symbols;WOD;Conduit claw icon;43;36;2;Soulbind,Shadowlands,Frost;0.17578,0.34375,0.1875,0.75
T;840389;Icons and symbols;WOD;Conduit ring icon;37;37;2;Soulbind,Shadowlands,Frost;0.18359,0.32812,0.1875,0.76562
T;840391;Icons and symbols;WOD;Conduit triskele icon;38;37;2;Soulbind,Shadowlands,Frost;0.19141,0.33984,0.1875,0.76562
T;1729231;Bars and fills;BFA;Constellar twisting link;256;128;2;Frost,Celestial
T;4872261;Bars and fills;DF;Cooking bar fill (still);858;36;2;Profession;0,0.41895,0,0.03516
A;cosmic-bar-fill-white;Bars and fills;DF;Crystal white fill;244;24;2;Crystal,Frost
T;6731593;Bars and fills;MID;Cyan beam;256;64;2;Frost,Lightning
T;3519776;Bars and fills;SL;Cyan braided threads;512;256;2;Frost
T;6653639;Bars and fills;MID;Cyan glow bar;512;512;2;Frost
T;1726807;Bars and fills;BFA;Cyan target line bar;128;512;2;Frost,Water
T;6983848;Bars and fills;MID;Dark smoke bar;256;64;2;Smoke,Shadow;;ADD
A;_DemonHunter-DemonicPainBar;Bars and fills;LEG;Demonic pain bar;128;10;2;Fire,DemonHunter
A;Campaign_Dracthyrawaken;Bars and fills;DF;Dracthyr campaign header;608;138;2;Dragonflight
A;Campaign_Dragonflight;Bars and fills;DF;Dragonflight campaign header;608;138;2;Dragonflight
A;_Druid-LunarBar;Bars and fills;LEG;Druid lunar bar;128;10;2;Celestial,Druid
T;1719603;Bars and fills;BFA;Druid vine beam;256;64;2;Nature
A;Unit_Evoker_EbonMight_Fill;Bars and fills;DF;Ebon might fill;126;10;2;Evoker,Fire
A;DruidEclipse-BaseBar;Bars and fills;WOD;Eclipse base bar;140;37;2;Druid,Celestial
A;Campaign_EmeraldDream;Bars and fills;DF;Emerald Dream campaign header;608;138;2;Nature
T;4693223;Bars and fills;DF;Enchanting bar fill (still);858;36;2;Profession,Arcane;0,0.41895,0,0.01758
T;4881558;Bars and fills;DF;Engineering bar fill (still);858;36;2;Profession,Gold,Tech;0,0.41895,0,0.01758
A;ui-hud-wowlabs-actionbar-xp-fill;Bars and fills;TWW;Engraved radial fill ring;320;320;2;Arcane,Runic
A;campaign_exilesreach;Bars and fills;TWW;Exiles Reach campaign header;608;138;2;Nature
T;3894477;Bars and fills;SL;Eye of the Jailer ring fill eyeofthejailer fill;128;128;2;Shadow
T;1114597;Bars and fills;LEG;Fel beam;256;128;2;Fel
T;1130145;Bars and fills;LEG;Fel corruption bar fill;256;64;2;Fel
T;1130149;Bars and fills;LEG;Fel corruption bar fill;256;64;2;Fel
T;1589384;Bars and fills;LEG;Fel flame edge;256;256;2;Fel
T;878106;Bars and fills;WOD;Fel web glow bar;256;64;2;Fel
T;1036121;Bars and fills;WOD;Felbreaker shield bar fill;256;64;2;Arcane,Fel
A;_GarrMission_ParchmentHeader-Mid;Bars and fills;WOD;Fiery mission header;128;41;2;Fire
T;878089;Bars and fills;WOD;Fiery twisting link;256;128;2;Fire
T;1618200;Bars and fills;LEG;Fire beam;256;64;2;Fire
T;2165723;Bars and fills;BFA;Fire beam;256;64;2;Fire
A;Campaign_SecretsoftheFirstOnes;Bars and fills;SL;First Ones campaign header;608;138;2;Gold,Titan
T;4881612;Bars and fills;DF;Fishing bar fill (still);858;36;2;Profession,Water;0,0.41895,0,0.03516
A;Campaign_Fist;Bars and fills;TWW;Fist campaign header;608;138;2;Blood,Horde
A;Campaign_Flame;Bars and fills;TWW;Flame campaign header;608;138;2;Fire
A;thewarwithin-landingpage-renownbutton-flame;Bars and fills;SL;Flame renown bar;508;160;2;Earth,Fire
T;1592485;Bars and fills;LEG;Frost beam tile;256;256;2;Frost
A;Unit_DemonHunter_Fury_Fill;Bars and fills;TWW;Fury fill;126;10;2;DemonHunter,Arcane
T;898405;Bars and fills;WOD;Garrosh energy bar fill;256;64;2;Shadow,Metal,Spiked
T;5175175;Bars and fills;SL;Gold beam;256;256;2;Holy,Gold
T;7550566;Bars and fills;MID;Gold beam;256;128;2;Holy,Gold
T;4391192;Bars and fills;DF;Gold flame band;512;256;2;Holy,Fire
A;FontStyle_Garrisons;Bars and fills;WOD;Gold text fill;256;256;2;Gold
T;975561;Bars and fills;WOD;Gold twisting link;256;128;2;Holy,Gold
T;1634711;Bars and fills;LEG;Gold-black gradient;256;128;2;Gold
T;7319684;Bars and fills;MID;Golden radial bar fill;256;256;2;Gold,Housing
T;4881598;Bars and fills;DF;Green dial fill (still);328;326;2;Profession,Nature;0.00098,0.16113,0.00146,0.16064
T;5170619;Bars and fills;TWW;Green glow bar;512;512;2;Fel
T;6435799;Bars and fills;MID;Green spirit beam;256;128;2;Spirit,Nature
T;6129838;Bars and fills;MID;Grey bar with green fringe;256;256;2;Nature
T;4872270;Bars and fills;DF;Herbalism bar fill (still);858;36;2;Profession,Nature;0,0.41895,0,0.01758
T;1589387;Bars and fills;LEG;Holy flame edge;256;256;2;Holy
A;Campaign_Horde;Bars and fills;WOD;Horde campaign header;608;138;2;Horde
A;_HordeFrame_ParchmentHeaderSelect-Mid;Bars and fills;BFA;Horde fiery header;128;41;2;Horde,Fire
T;2037631;Bars and fills;BFA;Indigo to cyan gradient bar;256;128;2;Void,Frost
T;1588826;Bars and fills;LEG;Inquisition torment bar fill;256;64;2;Venthyr,Void,Gold
A;Unit_Priest_Insanity_Fill;Bars and fills;TWW;Insanity fill;126;10;2;Priest,Void
T;4872264;Bars and fills;DF;Inscription bar fill (still);858;36;2;Profession,Nature;0,0.41895,0,0.01758
A;FontStyle_IronHordeMetal;Bars and fills;LEG;Iron Horde metal fill;256;256;2;Fire,Metal
T;2565843;Bars and fills;BFA;Jaina bar fill;256;64;2;Frost,Water
T;4693237;Bars and fills;DF;Jewelcrafting bar fill (still);858;36;2;Profession,Crystal;0,0.41895,0,0.01758
A;thewarwithin-landingpage-renownbutton-Karesh;Bars and fills;SL;K'aresh renown bar;508;160;2;Arcane,Void
T;1031660;Bars and fills;WOD;Kargath crowd bar fill;256;64;2;Fire,Horde
A;Campaign_Kyrian;Bars and fills;SL;Kyrian campaign header;608;138;2;Kyrian
A;shadowlands-landingpage-renownbutton-kyrian;Bars and fills;SL;Kyrian renown bar;482;126;2;Kyrian,Covenant
T;2981813;Bars and fills;BFA;Lady Ashvane bar fill;256;64;2;Water,Naval
T;4391714;Bars and fills;DF;Lava band;512;512;2;Molten,Fire
T;1319707;Bars and fills;LEG;Lava crack column;256;512;2;Molten
T;946091;Spell effects;WOD;Green leaf;24;21;2;Nature;0.21094,0.30469,0.20312,0.53125
T;946091;Spell effects;WOD;Gold leaf;19;19;2;Nature;0.30859,0.38281,0.375,0.67188
T;4696971;Bars and fills;DF;Leatherworking bar fill (still);858;36;2;Profession,Earth;0,0.41895,0,0.01758
A;campaign_legion;Bars and fills;LEG;Legion campaign header;608;138;2;Fel,Legion
A;CovenantSanctum-Level-Border-Kyrian;Bars and fills;SL;Level Border Kyrian;243;76;2;Kyrian
A;CovenantSanctum-Level-Border-Necrolord;Bars and fills;SL;Level Border Necrolord;243;76;2;Necrolord
A;CovenantSanctum-Level-Border-Nightfae;Bars and fills;SL;Level Border Nightfae;243;76;2;NightFae
A;CovenantSanctum-Level-Border-Venthyr;Bars and fills;SL;Level Border Venthyr;243;76;2;Venthyr
A;campaign_light;Bars and fills;MID;Light campaign header;608;138;2;Holy
T;840433;Bars and fills;WOD;Lightning charges bar fill;256;64;2;Storm
T;796705;Bars and fills;WOD;Lightning fill;256;64;2;Storm
A;Campaign_Lorewalking;Bars and fills;MID;Lorewalking campaign header;608;138;2;Earth
T;1592500;Bars and fills;LEG;Lunar beam;256;128;2;Celestial,Arcane
A;DruidEclipse-LunarBar;Bars and fills;WOD;Lunar eclipse bar;110;37;2;Druid,Celestial
A;Unit_Shaman_Maelstrom_Fill;Bars and fills;TWW;Maelstrom fill;126;10;2;Shaman,Water,Storm
A;UF-DDH-MetaFury;Bars and fills;MID;Magenta fury bar;124;10;2;Arcane,DemonHunter
T;3614123;Bars and fills;SL;Maldraxxus anima bar fill;256;64;2;Necrolord,Covenant
A;Campaign_Maldraxxus;Bars and fills;SL;Maldraxxus campaign header;608;138;2;Necrolord
A;thewarwithin-landingpage-renownbutton-ManaforgeVandals;Bars and fills;SL;Manaforge renown bar;508;160;2;Arcane
A;Campaign_Maw;Bars and fills;SL;Maw campaign header;608;138;2;Maw,Shadow
T;4872225;Bars and fills;DF;Mining bar fill (still);858;36;2;Profession,Earth;0,0.41895,0,0.01758
T;7758154;Bars and fills;MID;Moss-fringed bar;256;256;2;Nature
T;3193607;Bars and fills;BFA;N'Zoth bar fill;256;64;2;Void
T;1036805;Bars and fills;WOD;Naaru charge bar fill;256;64;2;Holy,Naaru
A;Campaign_Necrolord;Bars and fills;SL;Necrolord campaign header;608;138;2;Necrolord
A;shadowlands-landingpage-renownbutton-necrolord;Bars and fills;SL;Necrolord renown bar;482;126;2;Necrolord,Covenant
A;shadowlands-landingpage-renownbutton-nightfae;Bars and fills;SL;Night Fae renown bar;482;126;2;NightFae,Covenant
A;thewarwithin-landingpage-renownbutton-Nightfall;Bars and fills;SL;Nightfall renown bar;508;160;2;Shadow
A;Campaign_Ohnplains;Bars and fills;DF;Ohnahran campaign header;608;138;2;Nature
T;4687507;Bars and fills;DF;Orange dial fill (still);328;328;2;Profession,Fire,Gold;0.00098,0.16113,0.00098,0.16113
T;1611702;Bars and fills;LEG;Orange edge gradient;256;256;2;Fire
T;4663342;Bars and fills;DF;Orange energy beam;256;128;2;Fire
T;1545188;Bars and fills;LEG;Orange flare ribbon;256;64;2;Fire,Holy;;ADD
A;house-upgrade-radial-bar-fill;Bars and fills;MID;Orange radial fill;112;112;2;Fire,Gold
T;4918753;Bars and fills;DF;Orange-gold flame edge;256;256;2;Fire
A;Campaign_Oribos;Bars and fills;SL;Oribos campaign header;608;138;2;Oribos
A;campaign_pandaria;Bars and fills;PRE;Pandaria campaign header;608;138;2;Eastern,Pandaren
A;FontStyle_Parchment;Bars and fills;LEG;Parchment fill;256;256;2;Parchment
T;7758156;Bars and fills;MID;Petal-fringed bar;256;256;2;Nature
T;1604360;Bars and fills;LEG;Pink-black gradient;256;128;2;Arcane
A;Campaign_Planet;Bars and fills;TWW;Planet campaign header;608;138;2;Void,Celestial
T;898409;Bars and fills;WOD;Pride bar fill;256;64;2;Shadow,Gold,Eastern
T;1397443;Bars and fills;LEG;Priest artifact ribbon;256;128;2;Holy,Spirit
A;_Priest-InsanityBar;Bars and fills;LEG;Priest insanity bar;128;10;2;Void,Shadow
T;4696968;Bars and fills;DF;Purple dial fill (still);328;326;2;Profession,Arcane;0.00098,0.16113,0.00146,0.16064
T;4675864;Bars and fills;DF;Purple energy beam;256;128;2;Shadow
T;1237522;Bars and fills;LEG;Purple flame edge;256;256;2;Shadow
T;1417703;Bars and fills;LEG;Rainbow gradient;128;128;2;Prismatic
T;3009753;Bars and fills;SL;Rainbow spectrum;128;128;2;Prismatic
T;1381676;Bars and fills;LEG;Ray of frost beam;256;128;2;Frost
T;3236072;Bars and fills;SL;Red chain beam;256;128;2;Blood
T;4693240;Bars and fills;DF;Red dial fill (still);328;327;2;Profession,Blood;0.00098,0.16113,0.00098,0.16064
T;1131302;Bars and fills;LEG;Red fel corruption bar fill;256;64;2;Fel,Blood
T;1131306;Bars and fills;LEG;Red fel corruption bar fill;256;64;2;Fel,Blood
T;5055128;Bars and fills;DF;Red fire band;256;256;2;Fire
T;1623719;Bars and fills;LEG;Red fire beam;512;128;2;Fire
T;1377687;Bars and fills;LEG;Red flare line;512;64;2;Fire;;ADD
T;894561;Bars and fills;WOD;Red laser beam;256;128;2;Blood
A;_BattleBar-Mid;Bars and fills;WOD;Red scale battle bar;256;124;2;Leather,Horde
T;878107;Bars and fills;WOD;Red-orange web glow bar;256;64;2;Fire
T;1572571;Bars and fills;LEG;Restoration water beam;512;256;2;Water
T;3614127;Bars and fills;SL;Revendreth anima bar fill;256;64;2;Venthyr,Covenant
A;Campaign_Revendreth;Bars and fills;SL;Revendreth campaign header;608;138;2;Venthyr
A;Campaign_Rocket;Bars and fills;TWW;Rocket campaign header;608;138;2;Tech
A;thewarwithin-landingpage-renownbutton-rocket;Bars and fills;SL;Rocket renown bar;508;160;2;Nature,Goblin
T;1660565;Bars and fills;BFA;Shadow magic beam;256;128;2;Shadow
T;1129702;Icons and symbols;LEG;Violet paladin rune;43;44;2;Paladin,Shadow,Runic;0.64062,0.80859,0.17188,0.85938
T;1129702;Icons and symbols;LEG;Violet paladin runes;116;41;2;Paladin,Shadow,Runic;0.17188,0.625,0.20312,0.84375
A;_Shaman-MaelstromBar;Bars and fills;LEG;Shaman maelstrom bar;128;10;2;Water,Shaman
T;3023865;Bars and fills;SL;Sivara ice bar fill;256;64;2;Frost,Water
T;3023870;Bars and fills;SL;Sivara venom bar fill;256;64;2;Poison,Nature
T;4872267;Bars and fills;DF;Skinning bar fill (still);858;36;2;Profession,Earth;0,0.41895,0,0.01758
A;campaign_sky;Bars and fills;MID;Sky campaign header;608;138;2;Arcane
A;DruidEclipse-SolarBar;Bars and fills;WOD;Solar eclipse bar;109;34;2;Druid,Celestial,Holy
A;FontStyle_Metal;Bars and fills;LEG;Steel fill;256;256;2;Metal
A;plunderstorm-stormbar-fill-filling;Bars and fills;TWW;Storm bar fill;464;56;2;Water,Frost
A;Campaign_Storm;Bars and fills;TWW;Storm campaign header;608;138;2;Water
A;thewarwithin-landingpage-renownbutton-storm;Bars and fills;SL;Storm renown bar;508;160;2;Storm
T;4693230;Bars and fills;DF;Tailoring bar fill (still);858;36;2;Profession,Arcane;0,0.41895,0,0.01758
T;2445798;Bars and fills;BFA;Teal twisted beam;256;128;2;Spirit,Nature
A;Campaign_Thaldraszus;Bars and fills;DF;Thaldraszus campaign header;608;138;2;Gold,Dragonflight
T;796640;Bars and fills;WOD;Thunder King bar fill;256;64;2;Storm,Eastern
T;796709;Bars and fills;WOD;Thunder King bar fill;32;64;2;Storm,Eastern
T;803880;Bars and fills;WOD;Thunder King bar fill;32;64;2;Storm,Eastern
T;803883;Bars and fills;WOD;Thunder King bar fill;32;64;2;Storm,Eastern
T;803886;Bars and fills;WOD;Thunder King bar fill;32;64;2;Storm,Eastern
T;803889;Bars and fills;WOD;Thunder King bar fill;32;64;2;Storm,Eastern
A;junkyard-scorebar-fill-max;Bars and fills;MID;Toxic green slime fill;229;19;2;Nature,Goblin
T;1041331;Bars and fills;WOD;Twin Ogron bar fill;256;64;2;Fire,Metal
T;4726035;Bars and fills;DF;Twisted void bar;256;128;2;Void
A;Campaign_Venthyr;Bars and fills;SL;Venthyr campaign header;608;138;2;Venthyr,Blood
A;shadowlands-landingpage-renownbutton-venthyr;Bars and fills;SL;Venthyr renown bar;482;126;2;Venthyr,Covenant
T;946092;Bars and fills;WOD;Vine beam;256;64;2;Nature
T;1398979;Bars and fills;LEG;Violet edge gradient;256;256;2;Shadow
T;1843998;Bars and fills;BFA;Violet-black gradient;256;128;2;Shadow,Arcane
T;5412495;Bars and fills;TWW;Void fill (still);121;11;2;Priest,Void;0,0.11816,0.01172,0.02246
T;7323750;Bars and fills;MID;Void flame band;512;256;2;Void
A;UF-DDH-VoidMeta-Bar;Bars and fills;MID;Void meta bar;124;10;2;Void,DemonHunter
A;Campaign_Walkingshore;Bars and fills;DF;Waking Shores campaign header;608;138;2;Blood
T;4299314;Bars and fills;DF;Water column;128;256;2;Water
A;Campaign_Web;Bars and fills;TWW;Web campaign header;608;138;2;Void,Nerubian
A;thewarwithin-landingpage-renownbutton-web;Bars and fills;SL;Web renown bar;508;160;2;Blood,Nerubian
T;1589379;Bars and fills;LEG;Wispy fel beam;256;128;2;Fel
T;1612981;Bars and fills;LEG;Wispy violet beam;256;128;2;Shadow
A;Campaign_ZaralekCavern;Bars and fills;DF;Zaralek campaign header;608;138;2;Void,Earth
A;RaidFrame-Absorb-Fill;Bars and fills;MID;Absorb fill;32;32;3;Neutral
A;RaidFrame-Absorb-Overlay;Bars and fills;MID;Absorb stripes overlay;32;32;3;Neutral
A;Objective-Header-CampaignAlliance;Bars and fills;WOD;Alliance campaign header;274;42;3;Alliance
A;warfront_alliance_double-frame;Bars and fills;BFA;Alliance warfront bar;243;77;3;Alliance
A;AnimaChannel-Bar-Background;Bars and fills;SL;Anima chain bar;272;38;3;Neutral
A;_AnimaChannel-Channel-Line-horizontal;Bars and fills;SL;Anima channel line;32;32;3;Neutral
A;_AnimaChannel-Reinforce-Line-horizontal;Bars and fills;SL;Anima reinforce line;32;32;3;Neutral
T;3614114;Bars and fills;SL;Ardenweald anima bar bgnd;256;64;3;NightFae,Covenant
T;3614116;Bars and fills;SL;Ardenweald anima bar flash;256;64;3;NightFae,Covenant
T;3614117;Bars and fills;SL;Ardenweald anima bar spark;16;64;3;NightFae,Covenant;;ADD
T;898400;Bars and fills;WOD;Arsenal bar bgnd;256;64;3;Fire,Metal
T;898402;Bars and fills;WOD;Arsenal bar flash;256;64;3;Fire,Metal
T;898403;Bars and fills;WOD;Arsenal bar spark;8;64;3;Fire,Metal
T;1126606;Bars and fills;LEG;Artifact piece;128;16;3;Artifact
T;1126607;Bars and fills;LEG;Artifact piece;128;16;3;Artifact
T;1134738;Bars and fills;LEG;Artifact piece;128;16;3;Artifact
T;1134739;Bars and fills;LEG;Artifact piece;128;16;3;Artifact
A;UI-HUD-ExperienceBar-Fill-ArtifactPower;Bars and fills;LEG;Artifact power fill;563;9;3;Artifact,Gold
T;5011300;Bars and fills;LEG;Artifact power fx panel;1129;573;3;Artifact;0,0.55127,0,0.55957
T;5011300;Bars and fills;LEG;Artifact power flare (still);87;142;3;Artifact;0.01416,0.05664,0.55957,0.69824
T;2203827;Bars and fills;BFA;Azerite bar bgnd;256;64;3;Azerite,Gold
T;2203829;Bars and fills;BFA;Azerite bar flash;256;64;3;Azerite,Gold
T;2203830;Bars and fills;BFA;Azerite bar spark;16;64;3;Azerite,Gold
T;3040830;Bars and fills;SL;Azshara wards azsharawards red fill;60;59;3;Water,Naval
T;3021155;Bars and fills;SL;Azshara wards azsharawards spark;60;59;3;Water,Naval
T;3021218;Bars and fills;SL;Azshara wards azsharawards sparkblue;64;64;3;Water,Naval
T;3021219;Bars and fills;SL;Azshara wards azsharawards sparkyellow;64;64;3;Water,Naval
T;895570;Bars and fills;WOD;Banded gradient bar;256;128;3;Neutral,Earth
A;BastionAnima-Horizontal-BG;Bars and fills;SL;Bastion anima bar back;256;50;3;Kyrian
T;3614118;Bars and fills;SL;Bastion anima bar bgnd;256;64;3;Kyrian,Covenant
T;3614120;Bars and fills;SL;Bastion anima bar flash;256;64;3;Kyrian,Covenant
A;worldstate-capturebar-framebar-bastionarmor;Bars and fills;SL;Bastion armor capture bar;162;37;3;Kyrian
T;2904312;Bars and fills;BFA;Blue bar with white core;128;128;3;Frost
A;UI-CastingBar-Full-ApplyingCrafting;Bars and fills;DF;Blue cast fill;209;11;3;Arcane
A;_pvpqueue-conquestbar-fill-blue;Bars and fills;BFA;Blue conquest fill;256;17;3;Neutral
T;7447510;Bars and fills;MID;Blue gold gradient;128;128;3;Holy,Gold
T;3604402;Bars and fills;SL;Blue gradient;256;256;3;NightFae
A;Cast_Crafting_PipGlow;Bars and fills;DF;Blue gradient pip;74;24;3;Frost
T;3166274;Bars and fills;SL;Blue line bar;256;256;3;Kyrian
A;dragonflight-landingpage-radial-tuskarr;Bars and fills;DF;Blue progress arc;96;96;3;Frost
T;6226114;Bars and fills;TWW;Blue progress ring;256;256;3;Arcane
T;6382826;Bars and fills;MID;Blue sky gradient;1024;1024;3;Frost,Celestial
A;jailerstower-scorebar-fill-full;Bars and fills;SL;Blue thin fill;512;17;3;Frost
A;ChallengeMode-TimerFill;Bars and fills;WOD;Blue timer fill;223;11;3;Frost
A;gradientbar-background-middle;Bars and fills;MID;Blue to gold gradient bar;176;38;3;Frost,Gold
T;6843219;Bars and fills;MID;Blue-pink gradient bar;64;256;3;Arcane
A;bonusobjectives-bar-frame;Bars and fills;LEG;Bonus objective bar frame;240;51;3;Neutral
A;ui-hud-boss-center-fill-health;Bars and fills;MID;Boss health red fill;237;27;3;Fire,Blood
A;wowlabs-currency-container-2x;Bars and fills;TWW;Bronze currency container;196;76;3;Earth
A;UI-Journeys-Delve-Companion-button;Bars and fills;TWW;Bronze delve bar;313;103;3;Earth
A;Professions-QualityBar-12-BarBGx2-Tier2;Bars and fills;MID;Bronze quality fill;372;52;3;Gold
T;1059354;Bars and fills;WOD;Bullet bar bgnd;256;64;3;Tech
T;1059357;Bars and fills;WOD;Bullet bar flash;256;64;3;Tech
T;136570;Bars and fills;PRE;Classic skill bar;256;32;3;Neutral
T;137012;Bars and fills;PRE;Classic status bar;64;8;3;Neutral
A;UF-DDH-CollapsingStar-Bar-Glow;Bars and fills;MID;Collapsing star bar glow;124;10;3;Void,DemonHunter
A;ClassHall-CombatAlly;Bars and fills;LEG;Combat ally bar;890;115;3;ClassHall
T;840384;Bars and fills;WOD;Conduit bar bgnd;256;64;3;Storm,Titan
T;840386;Bars and fills;WOD;Conduit bar bgnd;256;64;3;Storm,Titan
T;840388;Bars and fills;WOD;Conduit bar bgnd;256;64;3;Storm,Titan
T;840390;Bars and fills;WOD;Conduit bar bgnd;256;64;3;Storm,Titan
T;948162;Bars and fills;WOD;Cyan gradient;128;128;3;Frost
T;1616942;Bars and fills;LEG;Deep blue gradient;256;256;3;Water
A;heartofazeroth-list-background;Bars and fills;BFA;Ember vertical fill;184;473;3;Fire
A;ui-hud-wowlabs-actionbar-xp-futurefill;Bars and fills;TWW;Engraved radial fill alt;320;320;3;Arcane,Fire
T;5014232;Bars and fills;DF;Experience fill (still);1130;106;3;Arcane;0,0.55176,0,0.10352
T;1725202;Bars and fills;LEG;Faint artifact ribbon;256;128;3;Arcane
T;2202475;Bars and fills;LEG;Faint fel ribbon;256;128;3;Fel
T;2202473;Bars and fills;LEG;Faint nature ribbon;256;128;3;Nature
T;1130146;Bars and fills;LEG;Fel corruption bar flash;256;64;3;Fel;;ADD
T;1130148;Bars and fills;LEG;Fel corruption bar horizontal bgnd;256;64;3;Fel
T;1130150;Bars and fills;LEG;Fel corruption bar horizontal bgnd;256;64;3;Fel
T;1130147;Bars and fills;LEG;Fel corruption bar spark;8;64;3;Fel;;ADD
A;_Legionfall_BarFill_Active;Bars and fills;LEG;Fel green bar fill;256;17;3;Fel
T;1036120;Bars and fills;WOD;Felbreaker shield bar bgnd;256;64;3;Arcane,Fel
T;1036122;Bars and fills;WOD;Felbreaker shield bar flash;256;64;3;Arcane,Fel
T;1036123;Bars and fills;WOD;Felbreaker shield bar spark;16;64;3;Arcane,Fel
T;1062073;Bars and fills;WOD;Fuel gauge fill;256;64;3;Tech,Fire
A;ClassOverlay-Fury;Bars and fills;LEG;Fury bar;118;11;3;DemonHunter,Void
T;898404;Bars and fills;WOD;Garrosh energy bar bgnd;256;64;3;Shadow,Metal,Spiked
T;898406;Bars and fills;WOD;Garrosh energy bar flash;256;64;3;Shadow,Metal,Spiked
T;898407;Bars and fills;WOD;Garrosh energy bar spark;8;64;3;Shadow,Metal,Spiked
A;_pvpqueue-conquestbar-fill-yellow;Bars and fills;BFA;Gold bar fill;256;17;3;Holy
T;1087513;Bars and fills;WOD;Gold gradient;128;128;3;Gold
T;5768791;Bars and fills;TWW;Gold gradient;64;64;3;Holy
T;7385913;Bars and fills;MID;Gold gradient;128;128;3;Gold
A;housing-dashboard-fillbar-fill-threshold;Bars and fills;MID;Gold gradient fill;142;25;3;Gold
A;Cast_Standard_PipGlow;Bars and fills;DF;Gold gradient pip;74;24;3;Gold
A;dragonflight-landingpage-radial-centaur;Bars and fills;DF;Gold progress arc;96;96;3;Gold
T;4723401;Bars and fills;DF;Gold quality fill (still);376;56;3;Gold;0,0.18359,0,0.05469
A;_honorsystem-bar-fill-rested;Bars and fills;LEG;Gold rested bar;256;17;3;Gold
A;socialqueuing-row-select;Bars and fills;LEG;Gold row highlight;301;55;3;Gold
A;housing-advancedmode-scale-bar-fill;Bars and fills;MID;Gold scale bar;198;21;3;Gold
A;dragonflight-scenario-barfill;Bars and fills;DF;Gold scenario fill;231;9;3;Gold
A;Timer-Fill;Bars and fills;WOD;Gold timer fill;339;17;3;Gold
A;lootroll-timer-fill;Bars and fills;TWW;Gold timer fill;468;26;3;Gold
T;987167;Bars and fills;WOD;Gold timer ring;64;64;3;Gold
A;UI-Frame-DastardlyDuos-Bar-Frame-gold;Bars and fills;MID;Gold-edged small bar;99;24;3;Gold
A;colorblind-bar-green;Bars and fills;LEG;Green bar;108;17;3;Nature
A;UI-CastingBar-Full-Channel;Bars and fills;DF;Green channel fill;209;11;3;Nature
A;pet-list-bg-cunning-active;Bars and fills;TWW;Green eye pet bar;246;74;3;Nature
T;5493112;Bars and fills;TWW;Green fuzzy edge bar;256;256;3;Nature
T;1037405;Bars and fills;WOD;Green gradient strip;512;1024;3;Nature
A;MainPet-HealthBarFill;Bars and fills;WOD;Green health fill;145;37;3;Nature
A;UI-HUD-UnitFrame-Player-PortraitOff-Bar-Health;Bars and fills;DF;Green health fill;126;23;3;Nature
T;6010342;Bars and fills;TWW;Green progress ring;256;256;3;Nature
T;1115020;Bars and fills;LEG;Grey smoke beam;256;64;3;Smoke,Neutral
A;machinebar-fill-white;Bars and fills;MID;Heat gradient fill;224;17;3;Fire
A;Objective-Header-CampaignHorde;Bars and fills;WOD;Horde campaign header;274;42;3;Horde
A;warfront_horde_double-frame;Bars and fills;BFA;Horde warfront bar;243;77;3;Horde
T;2901785;Bars and fills;BFA;Ice bar background bgnd;256;64;3;Frost
A;UI-HUD-Nameplates-ImportantCast;Bars and fills;MID;Important cast bar;264;16;3;Gold
T;1588825;Bars and fills;LEG;Inquisition torment bar bgnd;256;64;3;Venthyr,Void,Gold
T;1588829;Bars and fills;LEG;Inquisition torment bar spark;8;64;3;Venthyr,Void,Gold;;ADD
A;UI-CastingBar-Interrupted;Bars and fills;DF;Interrupted bar;209;11;3;Blood
T;2565842;Bars and fills;BFA;Jaina bar bgnd;256;64;3;Frost,Water
T;2565844;Bars and fills;BFA;Jaina bar flash;256;64;3;Frost,Water
T;2565845;Bars and fills;BFA;Jaina bar spark;8;64;3;Frost,Water;;ADD
T;1031659;Bars and fills;WOD;Kargath crowd bar bgnd;256;64;3;Fire,Horde
T;1031662;Bars and fills;WOD;Kargath crowd bar spark;8;64;3;Fire,Horde
A;_AnimaChannel-Channel-Line-horizontal-Kyrian;Bars and fills;SL;Kyrian anima line;32;32;3;Kyrian
A;Callings-Header-Kyrian;Bars and fills;SL;Kyrian calling header;608;62;3;Kyrian
T;2981812;Bars and fills;BFA;Lady Ashvane bar bgnd;256;64;3;Water,Naval
T;2990437;Bars and fills;BFA;Lady Ashvane bar flash;256;64;3;Water,Naval
T;2981814;Bars and fills;BFA;Lady Ashvane bar spark;16;64;3;Water,Naval
T;7702544;Bars and fills;MID;Lava strip;512;128;3;Fire,Molten
T;5155035;Bars and fills;TWW;Legendary orange gradient;64;64;3;Fire
A;Talent-Selection-Legendary;Bars and fills;WOD;Legendary selection bar;190;45;3;Gold
T;840432;Bars and fills;WOD;Lightning charges bar bgnd;256;64;3;Storm
T;840434;Bars and fills;WOD;Lightning charges bar flash;256;64;3;Storm;;ADD
T;840435;Bars and fills;WOD;Lightning charges bar spark;8;64;3;Storm;;ADD
A;thewarwithin-landingpage-renownbutton-locked;Bars and fills;SL;Locked renown bar;508;160;3;Shadow
A;DruidEclipse-LunarCover;Bars and fills;WOD;Lunar bar cover;60;35;3;Druid,Celestial
A;hud-MainMenuBar-large;Bars and fills;BFA;Main menu bar strip;804;49;3;Neutral
T;3614122;Bars and fills;SL;Maldraxxus anima bar bgnd;256;64;3;Necrolord,Covenant
T;3614124;Bars and fills;SL;Maldraxxus anima bar flash;256;64;3;Necrolord,Covenant
T;3614125;Bars and fills;SL;Maldraxxus anima bar spark;16;64;3;Necrolord,Covenant;;ADD
A;midnight-scenario-barfill;Bars and fills;MID;Midnight bar fill;240;8;3;Void
T;3193605;Bars and fills;BFA;N'Zoth bar bgnd;256;64;3;Void
T;3193610;Bars and fills;BFA;N'Zoth bar spark;16;64;3;Void
T;1036804;Bars and fills;WOD;Naaru charge bar bgnd;256;64;3;Holy,Naaru
T;1036806;Bars and fills;WOD;Naaru charge bar flash;256;64;3;Holy,Naaru
T;1036807;Bars and fills;WOD;Naaru charge bar spark;16;64;3;Holy,Naaru
A;nameplates-bar-fill;Bars and fills;BFA;Nameplate fill;256;32;3;Neutral
A;_AnimaChannel-Channel-Line-horizontal-Necrolord;Bars and fills;SL;Necrolord anima line;32;32;3;Necrolord
A;Callings-Header-Necrolord;Bars and fills;SL;Necrolord calling header;608;62;3;Necrolord
A;_AnimaChannel-Channel-Line-horizontal-NightFae;Bars and fills;SL;Night Fae anima line;32;32;3;NightFae
A;Callings-Header-NightFae;Bars and fills;SL;Night Fae calling header;608;62;3;NightFae
A;UI-QuestTracker-Primary-Objective-Header;Bars and fills;TWW;Objective header bar;300;40;3;Gold
A;delves-dashboard-bar-fill;Bars and fills;TWW;Orange delve bar;471;32;3;Fire
A;ui-castingbar-glow-tier2-empower-2x;Bars and fills;DF;Orange empower fill;418;22;3;Fire
T;3023993;Bars and fills;SL;Orange glow band;512;512;3;Fire,Gold
A;friends-RAF-headerBG;Bars and fills;MID;Orange header bar;409;126;3;Fire
A;thewarwithin-landingpage-radial-candle;Bars and fills;WOD;Orange progress ring;96;96;3;Fire
A;Professions-QualityBar-BarBGx2-Tier5Cap;Bars and fills;DF;Orange quality fill;372;52;3;Fire
A;widgetstatusbar-fill-yellow;Bars and fills;DF;Orange status fill;256;15;3;Fire
A;Capacitance-Blacksmithing-TimerFill;Bars and fills;WOD;Orange timer fill;275;15;3;Fire
A;_orderhall-commandbar-bg;Bars and fills;LEG;Order hall command bar;128;25;3;ClassHall
T;1369760;Bars and fills;LEG;Order hall timer fill;64;64;3;ClassHall,Nature
T;1384873;Bars and fills;LEG;Pink purple gradient;256;128;3;Arcane
T;898408;Bars and fills;WOD;Pride bar bgnd;256;64;3;Shadow,Gold,Eastern
T;898410;Bars and fills;WOD;Pride bar flash;256;64;3;Shadow,Gold,Eastern
T;898412;Bars and fills;WOD;Pride bar spark;8;64;3;Shadow,Gold,Eastern
A;thewarwithin-landingpage-radial-Karesh;Bars and fills;WOD;Purple progress ring;96;96;3;Arcane
A;transmog-toast-bg;Bars and fills;LEG;Purple toast bar;253;75;3;Arcane
T;1865827;Bars and fills;BFA;Purple-black gradient;64;64;3;Shadow
A;raidframe-hp-bg-white;Bars and fills;MID;Raid hp white fill;32;32;3;Neutral
T;7363314;Bars and fills;MID;Rainbow gradient;128;128;3;Arcane
A;colorblind-bar-red;Bars and fills;LEG;Red bar;108;17;3;Blood
A;_Legionfall_BarFill_UnderAttack;Bars and fills;LEG;Red bar fill;256;17;3;Fire
A;Soulbinds_Collection_CategoryHeader;Bars and fills;SL;Red category header bar;432;46;3;Soulbind,Venthyr
A;_pvpqueue-conquestbar-fill-red;Bars and fills;BFA;Red conquest fill;256;17;3;Neutral
A;ui-castingbar-glow-tier1-empower-2x;Bars and fills;DF;Red empower fill;418;22;3;Fire,Blood
T;1131301;Bars and fills;LEG;Red fel corruption bar bgnd;256;64;3;Fel,Blood
T;1131305;Bars and fills;LEG;Red fel corruption bar bgnd;256;64;3;Fel,Blood
T;1131303;Bars and fills;LEG;Red fel corruption bar flash;256;64;3;Fel,Blood;;ADD
T;1131304;Bars and fills;LEG;Red fel corruption bar spark;8;64;3;Fel,Blood;;ADD
A;_honorsystem-bar-fill;Bars and fills;LEG;Red honor bar;256;17;3;Neutral
A;UI-Journeys-renown-progressbar-BG;Bars and fills;SL;Renown progress bar piece;335;18;3;Neutral
A;UI-Journeys-renown-progressbar-fill;Bars and fills;SL;Renown progress bar piece;335;18;3;Neutral
A;UI-Journeys-renown-progressbar-frame;Bars and fills;SL;Renown progress bar piece;335;18;3;Neutral
A;UI-Journeys-renown-radial-fill;Bars and fills;SL;Renown radial fill;96;96;3;Neutral
T;5014178;Bars and fills;DF;Rested fill (still);39;632;3;Arcane,Water;0,0.01904,0,0.61719
T;3614126;Bars and fills;SL;Revendreth anima bar bgnd;256;64;3;Venthyr,Covenant
T;3614128;Bars and fills;SL;Revendreth anima bar flash;256;64;3;Venthyr,Covenant
T;3614129;Bars and fills;SL;Revendreth anima bar spark;16;64;3;Venthyr,Covenant;;ADD
A;ClassOverlay-RunicPower;Bars and fills;LEG;Runic power bar;142;6;3;DeathKnight,Frost
A;themed-scenario-challenge-button-pressed-2x;Bars and fills;MID;Scenario bar;528;100;3;Earth
T;3023864;Bars and fills;SL;Sivara ice bar bgnd;256;64;3;Frost,Water
T;3023866;Bars and fills;SL;Sivara ice bar flash;256;64;3;Frost,Water
T;3023868;Bars and fills;SL;Sivara ice bar spark;8;64;3;Frost,Water;;ADD
T;3023869;Bars and fills;SL;Sivara venom bar bgnd;256;64;3;Poison,Nature
T;3023871;Bars and fills;SL;Sivara venom bar flash;256;64;3;Poison,Nature
T;3023873;Bars and fills;SL;Sivara venom bar spark;8;64;3;Poison,Nature;;ADD
A;spellbook-item-backplate;Bars and fills;TWW;Soft item backplate;256;64;3;Parchment
A;spec-hover-background;Bars and fills;DF;Soft vertical gradient;395;856;3;Neutral
A;DruidEclipse-SolarCover;Bars and fills;WOD;Solar bar cover;74;32;3;Druid,Holy
T;130871;Bars and fills;PRE;Solid white;8;8;3;Neutral
A;Soulbinds_Collection_Scrollbar_Background;Bars and fills;SL;Soulbind scrollbar piece;20;1548;3;Soulbind
A;Soulbinds_Collection_Scrollbar_Backplate;Bars and fills;SL;Soulbind scrollbar piece;32;876;3;Soulbind
A;Soulbinds_Collection_Scrollbar_Thumb;Bars and fills;SL;Soulbind scrollbar piece;4;1044;3;Soulbind
A;Soulbinds_Collection_Scrollbar_Thumb_Wide;Bars and fills;SL;Soulbind scrollbar piece;20;1044;3;Soulbind
A;Unit_Monk_Stagger_Fill_Green;Bars and fills;TWW;Stagger fill;126;10;3;Monk,Nature
A;plunderstorm-stormbar-BGCenter;Bars and fills;TWW;Storm bar background;352;56;3;Plunderstorm,Water
A;plunderstorm-stormbar-background;Bars and fills;TWW;Storm bar background;464;55;3;Plunderstorm,Water
A;stormcapture-frame-air;Bars and fills;DF;Storm capture bar;179;27;3;Storm
T;6983759;Bars and fills;MID;Sunset gradient;1024;1024;3;Fire
A;Professions-QualityBar-BarBGx2-Tier4;Bars and fills;DF;Teal gold quality fill;372;52;3;Water,Gold
A;_islands-queue-progressbar-fill;Bars and fills;BFA;Teal progress fill;471;19;3;Water
A;evergreen-scenario-barfill;Bars and fills;TWW;Thin gold bar fill;231;9;3;Holy
T;796639;Bars and fills;WOD;Thunder King bar bgnd;256;64;3;Storm,Eastern
T;796708;Bars and fills;WOD;Thunder King bar bgnd;32;64;3;Storm,Eastern
T;803879;Bars and fills;WOD;Thunder King bar bgnd;32;64;3;Storm,Eastern
T;803882;Bars and fills;WOD;Thunder King bar bgnd;32;64;3;Storm,Eastern
T;803885;Bars and fills;WOD;Thunder King bar bgnd;32;64;3;Storm,Eastern
T;803888;Bars and fills;WOD;Thunder King bar bgnd;32;64;3;Storm,Eastern
T;796710;Bars and fills;WOD;Thunder King bar flash;32;64;3;Storm,Eastern;;ADD
T;803881;Bars and fills;WOD;Thunder King bar flash;32;64;3;Storm,Eastern;;ADD
T;803884;Bars and fills;WOD;Thunder King bar flash;32;64;3;Storm,Eastern;;ADD
T;803887;Bars and fills;WOD;Thunder King bar flash;32;64;3;Storm,Eastern;;ADD
T;803890;Bars and fills;WOD;Thunder King bar flash;32;64;3;Storm,Eastern;;ADD
T;1041330;Bars and fills;WOD;Twin Ogron bar bgnd;256;64;3;Fire,Metal
T;1041332;Bars and fills;WOD;Twin Ogron bar flash;256;64;3;Fire,Metal
T;1041333;Bars and fills;WOD;Twin Ogron bar spark;16;64;3;Fire,Metal
A;_AnimaChannel-Channel-Line-horizontal-Venthyr;Bars and fills;SL;Venthyr anima line;32;32;3;Venthyr
A;_AnimaChannel-Channel-Line-horizontal-Venthyr-zhCN;Bars and fills;SL;Venthyr anima line;32;32;3;Venthyr
A;Callings-Header-Venthyr;Bars and fills;SL;Venthyr calling header;608;62;3;Venthyr
T;1414320;Bars and fills;LEG;Vertical white gradient;256;256;3;Neutral
A;UI-Frame-Bar-Fill-White;Bars and fills;BFA;White bar fill;256;17;3;Neutral
T;1140503;Bars and fills;LEG;White beam;256;128;3;Neutral
T;1712346;Bars and fills;BFA;White beam gradient;128;128;3;Neutral
A;UI-HUD-CoolDownManager-Bar;Bars and fills;MID;White cooldown bar;124;10;3;Neutral
A;ui-castingbar-glow-tier4-empower-2x;Bars and fills;DF;White empower fill;418;22;3;Holy
T;1381398;Bars and fills;LEG;White glow beam;256;128;3;Neutral
T;1304136;Bars and fills;LEG;White streak bar;256;256;3;Neutral
A;ZoneAbility-Generic-AbilityBar;Bars and fills;WOD;Wood ability bar;153;27;3;Earth
T;7388889;Bars and fills;MID;Wood sign bar;512;64;3;Wood,Housing
A;worldquest-tracker;Bars and fills;LEG;World quest tracker bar;278;71;3;Gold
T;1452757;Bars and fills;LEG;Xavius bar bgnd;256;64;3;Shadow,Void,Nightmare
T;1452759;Bars and fills;LEG;Xavius bar flash;256;64;3;Shadow,Void,Nightmare
T;1452760;Bars and fills;LEG;Xavius bar spark;16;64;3;Shadow,Void,Nightmare
A;UI-CastingBar-Full-Standard;Bars and fills;DF;Yellow cast fill;209;11;3;Gold
T;1674950;Bars and fills;BFA;Yellow green gradient;256;128;3;Nature,Gold
T;4497916;Borders and frames;DF;Cyan rimmed target disc;512;512;1;Frost,Water
T;4204764;Borders and frames;DF;Earth target disc;512;512;1;Earth,Gold
T;940554;Borders and frames;WOD;Fel chain;256;64;1;Fel
T;940555;Borders and frames;WOD;Fire chain;256;64;1;Fire,Molten
A;UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold;Borders and frames;DF;Gold elite dragon ring;80;79;1;Dragon,Gold
A;UI-Achievement-Bling;Borders and frames;SL;Gold laurel bling ring;107;107;1;Gold,Regal
A;GarrZoneAbility-Inn;Borders and frames;SL;Inn arcane ability frame;256;128;1;Arcane,Void
T;940557;Borders and frames;WOD;Iron chain;256;64;1;Neutral,Earth
A;Kyrian-NineSlice-CornerBottomLeft;Borders and frames;SL;Kyrian ornate frame corner;166;166;1;Kyrian,Gold
A;Kyrian-NineSlice-CornerBottomRight;Borders and frames;SL;Kyrian ornate frame corner;166;166;1;Kyrian,Gold
A;Kyrian-NineSlice-CornerTopLeft;Borders and frames;SL;Kyrian ornate frame corner;166;166;1;Kyrian,Gold
A;Kyrian-NineSlice-CornerTopRight;Borders and frames;SL;Kyrian ornate frame corner;166;166;1;Kyrian,Gold
A;GarrZoneAbility-MageTower;Borders and frames;SL;Mage tower lightning frame;256;128;1;Arcane,Frost
A;NightFae-NineSlice-CornerBottomLeft;Borders and frames;SL;Night Fae thorn frame corner;166;166;1;NightFae
A;NightFae-NineSlice-CornerBottomRight;Borders and frames;SL;Night Fae thorn frame corner;166;166;1;NightFae
A;NightFae-NineSlice-CornerTopLeft;Borders and frames;SL;Night Fae thorn frame corner;166;166;1;NightFae
A;NightFae-NineSlice-CornerTopRight;Borders and frames;SL;Night Fae thorn frame corner;166;166;1;NightFae
T;3133391;Borders and frames;SL;Old god red target disc;512;512;1;Fire,Blood
T;1085058;Borders and frames;WOD;Ornate gold-trim border strip;128;128;1;Holy,Gold
A;eyeofthejailer-state5-borderglow2;Borders and frames;SL;Red spiked Jailer eye ring;120;120;1;Maw,Blood
T;1001691;Borders and frames;WOD;Sand-gold rimmed disc;512;512;1;Earth,Gold
T;1122476;Borders and frames;LEG;Shadow chain;256;64;1;Shadow
T;4730350;Borders and frames;DF;Shadowflame target disc;512;512;1;Fire,Shadow
A;Dragonflight-NineSlice-CornerBottomLeft;Borders and frames;DF;Silver dragon frame corner;166;166;1;Dragonflight,Dragon
A;Dragonflight-NineSlice-CornerBottomRight;Borders and frames;DF;Silver dragon frame corner;166;166;1;Dragonflight,Dragon
A;Dragonflight-NineSlice-CornerTopLeft;Borders and frames;DF;Silver dragon frame corner;166;166;1;Dragonflight,Dragon
A;Dragonflight-NineSlice-CornerTopRight;Borders and frames;DF;Silver dragon frame corner;166;166;1;Dragonflight,Dragon
A;UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged;Borders and frames;DF;Winged gold dragon ring;99;81;1;Dragon,Gold
A;UI-Achievement-Alert-Background;Borders and frames;SL;Achievement alert frame;310;101;2;Gold
T;1053204;Ornaments;WOD;Alliance twin shield crest;64;52;2;Alliance,Gold;0,1,0.01953,0.22266
T;1053204;Bars and fills;WOD;Alliance blue and gold bar;64;49;2;Alliance,Gold;0,1,0.27734,0.46875
T;1053204;Ornaments;WOD;Gold filigree crown ornament;61;19;2;Alliance,Gold,Regal;0.04688,1,0.63672,0.71094
T;982814;Borders and frames;WOD;Alliance alt power frame;256;64;2;Alliance,Gold
A;GarrZoneAbility-BarracksAlliance;Borders and frames;SL;Alliance barracks ability frame;256;128;2;Alliance,Gold
A;_Alliance-NineSlice-EdgeTop;Borders and frames;BFA;Alliance gold edge;256;30;2;Alliance,Gold
A;!Alliance-NineSlice-EdgeLeft;Borders and frames;BFA;Alliance gold frame piece;30;256;2;Alliance,Gold
A;!Alliance-NineSlice-EdgeRight;Borders and frames;BFA;Alliance gold frame piece;30;256;2;Alliance,Gold
A;Alliance-NineSlice-Corner;Borders and frames;BFA;Alliance gold frame piece;166;166;2;Alliance,Gold
A;titleprestige-prestigeiconplate-alliance;Borders and frames;LEG;Alliance prestige plate;158;171;2;Alliance
A;_UI-Frame-Alliance-TitleMiddle;Borders and frames;BFA;Alliance title banner;128;85;2;Alliance,Gold
A;UI-Frame-Alliance-TitleLeft;Borders and frames;BFA;Alliance title plate left;202;85;2;Alliance,Gold
A;UI-Frame-Alliance-TitleRight;Borders and frames;BFA;Alliance title plate right;202;85;2;Alliance,Gold
T;876185;Borders and frames;WOD;Amber extra button frame;256;128;2;Amber,Mantid
A;Relic-Arcane-Slot;Borders and frames;LEG;Arcane relic ring small;72;72;2;Arcane,Artifact
T;1001690;Borders and frames;WOD;Arcane target disc;512;512;2;Arcane
A;ardenweald-zone-ability-2;Borders and frames;SL;Ardenweald ability frame;256;128;2;NightFae
A;GarrZoneAbility-Armory;Borders and frames;SL;Armory ability frame;256;128;2;Fire,Gold
A;ui-frame-legionartifact-border;Borders and frames;LEG;Artifact border;588;588;2;Fel,Artifact
A;ui-frame-legionartifact-border-active;Borders and frames;LEG;Artifact border active;588;588;2;Fel,Artifact
A;Artifacts-ItemIconBorder;Borders and frames;LEG;Artifact icon border;86;86;2;Artifact,Metal
A;lemixArtifact-node-choice-disabled;Borders and frames;LEG;Artifact node choice disabled;116;104;2;Artifact,Metal
A;lemixArtifact-node-choice-green;Borders and frames;LEG;Artifact node choice green;116;104;2;Artifact,Fel
A;lemixArtifact-node-choice-locked;Borders and frames;LEG;Artifact node choice locked;116;104;2;Artifact,Metal
A;lemixArtifact-node-choice-slash-green;Borders and frames;LEG;Artifact node choice slash green;116;104;2;Artifact,Fel
A;lemixArtifact-node-choice-yellow;Borders and frames;LEG;Artifact node choice yellow;116;104;2;Artifact,Gold
T;1595550;Borders and frames;LEG;Artifact perk ring;128;128;2;Artifact,Gold
A;Tooltip-Azerite-NineSlice-CornerBottomLeft;Borders and frames;BFA;Azerite tooltip corner bottom left;32;32;2;Azerite,Gold
A;Tooltip-Azerite-NineSlice-CornerBottomRight;Borders and frames;BFA;Azerite tooltip corner bottom right;32;32;2;Azerite,Gold
A;Tooltip-Azerite-NineSlice-CornerTopLeft;Borders and frames;BFA;Azerite tooltip corner top left;32;32;2;Azerite,Gold
A;Tooltip-Azerite-NineSlice-CornerTopRight;Borders and frames;BFA;Azerite tooltip corner top right;32;32;2;Azerite,Gold
A;bastion-zone-ability-2;Borders and frames;SL;Bastion ability frame;256;128;2;Kyrian
T;1559041;Borders and frames;LEG;Blood chain;256;64;2;Blood
A;Relic-Blood-Slot;Borders and frames;LEG;Blood relic ring small;72;72;2;Blood,Artifact
A;talents-animations-heroclass-backplate-full-glow;Borders and frames;SL;Blue glow backplate frame;242;362;2;Arcane;;ADD
A;talents-animations-heroclass-backplate-full-glow-expanded;Borders and frames;SL;Blue glow backplate frame wide;286;362;2;Arcane
A;stormblue-extrabutton;Borders and frames;DF;Blue lightning button frame;256;128;2;Storm,Arcane
A;eyeofthejailer-state4-borderglow1;Borders and frames;SL;Blue rimmed spiked ring;120;120;2;Maw,Frost
A;UI-HUD-UnitFrame-Target-Boss-Small-PortraitOff;Borders and frames;DF;Boss portrait dragon frame;115;56;2;Dragon,Gold
T;3007277;Borders and frames;SL;Bright rim circle;512;512;2;Neutral
A;dragonriding_sgvigor_frame_bronze;Borders and frames;DF;Bronze diamond frame;89;125;2;Metal
A;heartofazeroth-orb-ring;Borders and frames;BFA;Bronze large ring;859;851;2;Metal
A;Soulbinds_Tree_Conduit_Ring;Borders and frames;SL;Bronze octagon ring;112;114;2;Soulbind,Venthyr
A;barbershop-background;Borders and frames;WOD;Bronze piped frame;266;348;2;Metal,Gold
A;TalkingHeads-Housing-PortraitFrame;Borders and frames;MID;Bronze portrait frame;143;143;2;Housing,Earth
A;UI-Centaur-RewardFrame;Borders and frames;DF;Bronze ring frame;128;128;2;Earth,Tribal
T;5155281;Borders and frames;DF;Bronze ring portal;512;512;2;Earth,Fire
A;talents-warmode-ring;Borders and frames;DF;Bronze ring with gem;188;200;2;Earth,Nature
A;house-chest-list-item-room-frame;Borders and frames;MID;Bronze rounded frame;192;196;2;Metal
T;1059359;Borders and frames;WOD;Bullet bar frame;256;64;2;Tech
A;UI-EJ-Cataclysm;Borders and frames;BFA;Cataclysm fiery frame;786;425;2;Fire,Cataclysm
A;delves-companion-portrait-frame;Borders and frames;TWW;Companion portrait ring;228;247;2;Metal
T;2150555;Borders and frames;BFA;Constellar target disc;512;512;2;Celestial
A;Soulbinds_Tree_Ring;Borders and frames;SL;Copper ring;112;112;2;Soulbind
A;Tooltip-Corrupted-NineSlice-CornerBottomLeft;Borders and frames;BFA;Corrupted tooltip corner bottom left;32;32;2;Void,OldGod
A;Tooltip-Corrupted-NineSlice-CornerBottomRight;Borders and frames;BFA;Corrupted tooltip corner bottom right;32;32;2;Void,OldGod
A;Tooltip-Corrupted-NineSlice-CornerTopLeft;Borders and frames;BFA;Corrupted tooltip corner top left;32;32;2;Void,OldGod
A;Tooltip-Corrupted-NineSlice-CornerTopRight;Borders and frames;BFA;Corrupted tooltip corner top right;32;32;2;Void,OldGod
A;worldmap-highlight-cosmic-azeroth;Borders and frames;BFA;Cosmic map ring Azeroth;448;423;2;Gold,Celestial
A;dragonriding_sgvigor_frame_dark;Borders and frames;DF;Dark diamond frame;89;125;2;Shadow,Metal
T;3883808;Borders and frames;SL;Dark gem chain;256;64;2;Shadow
A;Azerite-TitanBG-Rank2;Borders and frames;BFA;Dark titan ring;500;500;2;Titan,Metal
T;6872234;Borders and frames;MID;Diamond gold frame;256;256;2;Gold
A;UI-Frame-DiamondMetal-CornerBottomLeft;Borders and frames;SL;Diamond metal frame piece;128;128;2;Metal
A;UI-Frame-DiamondMetal-CornerBottomRight;Borders and frames;SL;Diamond metal frame piece;128;128;2;Metal
A;UI-Frame-DiamondMetal-CornerTopLeft;Borders and frames;SL;Diamond metal frame piece;128;128;2;Metal
A;UI-Frame-DiamondMetal-CornerTopRight;Borders and frames;SL;Diamond metal frame piece;128;128;2;Metal
A;UI-Frame-DiamondMetal-Header-CornerLeft;Borders and frames;SL;Diamond metal frame piece;128;156;2;Metal
A;UI-Frame-DiamondMetal-Header-CornerRight;Borders and frames;SL;Diamond metal frame piece;128;156;2;Metal
A;UI-Frame-Dragonflight-TitleLeft;Borders and frames;DF;Dragonflight title left;202;85;2;Dragon,Earth
A;UI-Frame-Dragonflight-TitleRight;Borders and frames;DF;Dragonflight title right;202;85;2;Dragon,Earth
A;transmog-itemCard-electrified;Borders and frames;MID;Electrified pink card frame;137;175;2;Arcane,Storm
A;hud-TargetingFrame-elite;Borders and frames;BFA;Elite gold dragon frame;256;128;2;Gold,Dragon
T;774879;Borders and frames;WOD;Engineering extra button frame;256;128;2;Tech,Storm
A;ui-hud-wowlabs-actionbar-xp-frame;Borders and frames;TWW;Engraved radial frame;320;320;2;Runic,Earth
T;1129687;Borders and frames;LEG;Eye of Terrok button frame;256;128;2;Fire,Shadow
T;1466424;Borders and frames;LEG;Fel extra button frame;256;128;2;Fel
A;Relic-Fel-Slot;Borders and frames;LEG;Fel relic ring small;72;72;2;Fel,Artifact
T;1001692;Borders and frames;WOD;Fel-gold disc;512;512;2;Fel,Holy
T;902188;Borders and frames;WOD;Fiery border frame;128;128;2;Fire,Molten
A;fire-extrabutton;Borders and frames;DF;Fiery extra button frame;256;128;2;Fire
T;1056886;Borders and frames;WOD;Fiery square frame;512;512;2;Fire,Molten
T;4880073;Borders and frames;DF;Fire extra button frame;256;128;2;Fire
A;Relic-Fire-Slot;Borders and frames;LEG;Fire relic ring small;72;72;2;Fire,Artifact
T;1720817;Borders and frames;BFA;Fire side edges;512;512;2;Fire
T;1005774;Borders and frames;WOD;Fire square frame;256;256;2;Fire
T;1001600;Borders and frames;WOD;Fire target disc;512;512;2;Fire
T;1559042;Borders and frames;LEG;Frost chain;256;64;2;Frost
A;Relic-Frost-Slot;Borders and frames;LEG;Frost relic ring small;72;72;2;Frost,Artifact
T;1001693;Borders and frames;WOD;Frost target disc;512;512;2;Frost
T;5482035;Borders and frames;TWW;Glass ring;512;512;2;Arcane,Crystal
A;pet-list_active-ring_2x;Borders and frames;TWW;Glowing gold ring large;180;180;2;Gold
A;SpecDial_Center_OuterRing;Borders and frames;DF;Gold dial ring;130;130;2;Titan,Gold
A;heartofazeroth-infinite;Borders and frames;BFA;Gold diamond frame;108;108;2;Gold
A;worldquest-questmarker-dragon;Borders and frames;LEG;Gold dragon marker ring;64;64;2;Dragon,Gold
A;UI-Achievement-Guild-IconFrame;Borders and frames;SL;Gold guild icon frame;78;75;2;Gold,Regal
A;greatVault-frame;Borders and frames;TWW;Gold octagon frame;99;99;2;Gold
A;Soulbinds_Tree_Conduit_Ring_Enhanced;Borders and frames;SL;Gold octagon ring;112;114;2;Soulbind,Gold
A;dragonriding_vigor_frame;Borders and frames;DF;Gold oval frame;120;130;2;Gold
A;Artifacts-PerkRing-Final;Borders and frames;LEG;Gold perk ring;111;111;2;Gold,Artifact
A;UI-Frame-PortraitMetal-CornerTopLeft;Borders and frames;BFA;Gold portrait corner ring;150;150;2;Gold
A;Artifacts-PerkRing-MainProc;Borders and frames;LEG;Gold proc ring;92;92;2;Gold
A;Professions-Recrafting-Frame-Item;Borders and frames;DF;Gold recraft frame;100;100;2;Gold
A;services-cover-ring;Borders and frames;LEG;Gold ring;80;82;2;Gold
A;Talent-RingWithDot;Borders and frames;WOD;Gold ring with dot;121;120;2;Gold,Regal
A;UI-LFG-RoleIcon-Incentive;Borders and frames;TWW;Gold role ring;256;256;2;Gold
T;4626363;Borders and frames;DF;Gold rune column - thin notched line;47;512;3;Gold,Neutral;0.07617,0.16797,0,1;ADD
T;4626363;Borders and frames;DF;Gold rune column - faceted pillar;73;512;2;Gold,Titan;0.22266,0.36523,0,1
T;4626363;Borders and frames;DF;Gold rune column - rune strip;27;512;1;Gold,Runic,Titan;0.50391,0.55664,0,1;ADD
T;4626363;Borders and frames;DF;Gold rune column - plain pillar;73;512;2;Gold,Metal;0.6875,0.83008,0,1
T;4626363;Borders and frames;DF;Gold rune column - block strip;75;512;2;Gold,Titan;0.84961,0.99609,0,1;ADD
A;LoadingScreen-LeftBookend;Borders and frames;SL;Gold scrolled bookend;350;1154;2;Gold,Wood
T;1305021;Borders and frames;LEG;Gold shield frame;256;256;2;Holy,Gold
A;services-icon-goldborder;Borders and frames;LEG;Gold square frame;62;62;2;Gold
T;1369293;Borders and frames;LEG;Gold-violet shield frame;256;256;2;Gold,Shadow
T;2958822;Borders and frames;BFA;Golden target disc;512;512;2;Fire,Holy
T;1723793;Borders and frames;BFA;Green hex frame;128;128;2;Fel
A;UI-Achievement-Guild-background;Borders and frames;SL;Guild achievement frame;321;104;2;Gold
T;2203955;Borders and frames;BFA;Heart of Azeroth button frame;256;128;2;Azerite,Arcane
A;!GenericMetal2-NineSlice-EdgeLeft;Borders and frames;SL;Heavy metal pipe frame piece;128;1024;2;Metal
A;!GenericMetal2-NineSlice-EdgeRight;Borders and frames;SL;Heavy metal pipe frame piece;128;1024;2;Metal
A;GenericMetal2-NineSlice-CornerBottomLeft;Borders and frames;SL;Heavy metal pipe frame piece;128;128;2;Metal
A;GenericMetal2-NineSlice-CornerBottomRight;Borders and frames;SL;Heavy metal pipe frame piece;128;128;2;Metal
A;GenericMetal2-NineSlice-CornerTopLeft;Borders and frames;SL;Heavy metal pipe frame piece;128;128;2;Metal
A;GenericMetal2-NineSlice-CornerTopRight;Borders and frames;SL;Heavy metal pipe frame piece;128;128;2;Metal
A;UI-Frame-Portrait-HiRes;Borders and frames;BFA;Hi-res portrait ring;235;240;2;Gold,Metal
A;UF-HolyPower-RuneHolder;Borders and frames;DF;Holy power rune holder;150;43;2;Paladin,Holy,Runic
A;Relic-Holy-Slot;Borders and frames;LEG;Holy relic ring small;72;72;2;Holy,Artifact
T;1001694;Borders and frames;WOD;Holy target disc;512;512;2;Holy
T;982815;Borders and frames;WOD;Horde alt power frame;256;64;2;Horde
T;985508;Borders and frames;WOD;Horde alt power frame - end cap;64;55;2;Horde,Metal,Spiked;0,1,0.01562,0.23047
T;985508;Bars and fills;WOD;Horde alt power frame - red bar fill;64;54;2;Horde,Metal;0,1,0.26953,0.48047
T;985508;Arrows and markers;WOD;Horde alt power frame - marker up;52;20;3;Horde,Metal;0.09375,0.90625,0.62109,0.69922
A;GarrZoneAbility-BarracksHorde;Borders and frames;SL;Horde barracks ability frame;256;128;2;Horde,Blood
T;1016653;Borders and frames;WOD;Horde barracks button frame;256;128;2;Horde,Metal,Spiked
A;_Horde-NineSlice-EdgeTop;Borders and frames;BFA;Horde edge;256;30;2;Horde
A;!Horde-NineSlice-EdgeLeft;Borders and frames;BFA;Horde iron frame piece;30;256;2;Horde
A;!Horde-NineSlice-EdgeRight;Borders and frames;BFA;Horde iron frame piece;30;256;2;Horde
A;Horde-NineSlice-Corner;Borders and frames;BFA;Horde iron frame piece;166;166;2;Horde
A;titleprestige-prestigeiconplate-horde;Borders and frames;LEG;Horde prestige plate;158;171;2;Horde
A;_UI-Frame-Horde-TitleMiddle;Borders and frames;BFA;Horde red title banner;128;85;2;Horde,Gold
A;UI-Frame-Horde-TitleLeft;Borders and frames;BFA;Horde title plate left;202;85;2;Horde
A;UI-Frame-Horde-TitleRight;Borders and frames;BFA;Horde title plate right;202;85;2;Horde
T;8145465;Borders and frames;MID;Housing extra button frame;256;128;2;Housing,Nature,Gold
A;ui-hud-minimap-housing-indoor-static-bg;Borders and frames;MID;Housing round minimap frame;438;460;2;Housing
T;3723069;Borders and frames;SL;Ice gem chain;256;64;2;Frost,Crystal
T;1588828;Borders and frames;LEG;Inquisition torment bar frame;256;64;2;Venthyr,Void,Gold
A;Relic-Iron-Slot;Borders and frames;LEG;Iron relic ring small;72;72;2;Metal,Artifact
A;ChallengeMode-KeystoneSlotFrame;Borders and frames;LEG;Keystone slot ring;120;120;2;Gold,Arcane
A;CovenantChoice-Offering-Ability-Frame-Kyrian;Borders and frames;SL;Kyrian ability frame;63;127;2;Kyrian
A;!Kyrian-NineSlice-EdgeLeft;Borders and frames;SL;Kyrian side edge;30;256;2;Kyrian
A;!Kyrian-NineSlice-EdgeRight;Borders and frames;SL;Kyrian side edge;30;256;2;Kyrian
A;Adventurers-Frame-Soulbind-Kyrian;Borders and frames;SL;Kyrian soulbind ring;94;96;2;Kyrian
A;_UI-Frame-Kyrian-TitleMiddle;Borders and frames;SL;Kyrian title banner;128;85;2;Kyrian
A;UI-Frame-Kyrian-TitleLeft;Borders and frames;SL;Kyrian title plate left;202;85;2;Kyrian,Angelic
A;UI-Frame-Kyrian-TitleRight;Borders and frames;SL;Kyrian title plate right;202;85;2;Kyrian,Angelic
A;services-ring-large;Borders and frames;LEG;Large gold ring;72;73;2;Gold
A;hud-PlayerFrame-portraitring-large;Borders and frames;BFA;Large portrait ring;186;186;2;Gold,Metal
A;honorsystem-prestige-laurel;Borders and frames;LEG;Laurel ring;262;220;2;Metal
T;1318633;Borders and frames;LEG;Lava rock frame;256;256;2;Molten,Fire
A;spellbook-item-iconframe-sheen-mask;Borders and frames;TWW;Leafy filigree icon frame;128;128;2;Neutral,Nature
A;LegendaryToast-background;Borders and frames;LEG;Legendary dragon toast frame;302;119;2;Fire,Dragon
A;Relic-Life-Slot;Borders and frames;LEG;Life relic ring small;72;72;2;Nature,Artifact
A;GarrZoneAbility-LumberMill;Borders and frames;SL;Lumber mill ability frame;256;128;2;Fire,Wood
T;1016656;Borders and frames;WOD;Mage tower button frame;256;128;2;Arcane
A;maldraxxus-zone-ability-2;Borders and frames;SL;Maldraxxus ability frame;256;128;2;Necrolord
T;3622026;Borders and frames;SL;Maldraxxus anima disc;512;512;2;Necrolord
A;!Marine-NineSlice-EdgeLeft;Borders and frames;BFA;Marine coral frame piece;30;256;2;Naval
A;!Marine-NineSlice-EdgeRight;Borders and frames;BFA;Marine coral frame piece;30;256;2;Naval
A;Marine-NineSlice-CornerBottomLeft;Borders and frames;BFA;Marine coral frame piece;166;166;2;Naval
A;Marine-NineSlice-CornerBottomRight;Borders and frames;BFA;Marine coral frame piece;166;166;2;Naval
A;Marine-NineSlice-CornerTopLeft;Borders and frames;BFA;Marine coral frame piece;166;166;2;Naval
A;Marine-NineSlice-CornerTopRight;Borders and frames;BFA;Marine coral frame piece;166;166;2;Naval
T;985510;Borders and frames;WOD;Material counter frame - end cap;30;49;3;Wood,Profession;0.26562,0.73438,0.02734,0.21875
T;985510;Bars and fills;WOD;Material counter frame - wood bar;64;49;3;Wood;0,1,0.27734,0.46875
T;985510;Icons and symbols;WOD;Material counter frame - crate icon;40;39;2;Wood,Profession;0.1875,0.8125,0.59375,0.74609
T;3622809;Borders and frames;SL;Maw rim circle;512;512;2;Shadow
A;Tooltip-Maw-NineSlice-CornerBottomLeft;Borders and frames;SL;Maw tooltip corner bottom left;32;32;2;Maw
A;Tooltip-Maw-NineSlice-CornerBottomRight;Borders and frames;SL;Maw tooltip corner bottom right;32;32;2;Maw
A;Tooltip-Maw-NineSlice-CornerTopLeft;Borders and frames;SL;Maw tooltip corner top left;32;32;2;Maw
A;Tooltip-Maw-NineSlice-CornerTopRight;Borders and frames;SL;Maw tooltip corner top right;32;32;2;Maw
A;ui-frame-midnight-border;Borders and frames;MID;Midnight ornate border;582;580;2;Void,Arcane
A;_ui-frame-midnight-titlemiddle;Borders and frames;MID;Midnight title banner;128;85;2;Midnight,Void
A;ui-frame-midnight-titleleft;Borders and frames;MID;Midnight title left;202;85;2;Void,Arcane
A;ui-frame-midnight-titleright;Borders and frames;MID;Midnight title right;202;85;2;Void,Arcane
A;ui-ej-midnight;Borders and frames;MID;Midnight void frame;786;425;2;Void,Midnight
T;796706;Borders and frames;WOD;Mogu counter frame - end cap;30;55;2;Eastern,Stone;0.26562,0.73438,0.01562,0.23047
T;796706;Bars and fills;WOD;Mogu counter frame - jade bar;64;53;2;Eastern,Stone;0,1,0.26953,0.47656
T;796706;Ornaments;WOD;Mogu counter frame - small ornament;38;18;3;Eastern,Stone;0.20312,0.79688,0.61719,0.6875
T;796706;Ornaments;WOD;Mogu counter frame - gold gem;47;27;2;Eastern,Gold;0.125,0.85938,0.80078,0.90625
T;1389170;Borders and frames;LEG;Mossy border frame;128;128;2;Poison,Earth
T;3193609;Ornaments;BFA;N'Zoth bar frame - eye centerpiece;68;31;1;OldGod,Void;0.36719,0.63281,0.01562,0.5
T;3193609;Ornaments;BFA;N'Zoth bar frame - tentacle left;51;19;2;OldGod,Void;0.07422,0.27344,0.6875,0.98438
T;3193609;Ornaments;BFA;N'Zoth bar frame - tentacle right;51;19;2;OldGod,Void;0.72656,0.92578,0.6875,0.98438
T;1001695;Borders and frames;WOD;Nature target disc;512;512;2;Nature
T;2499830;Borders and frames;BFA;Necro target disc;512;512;2;Necrolord,Poison
A;CovenantChoice-Offering-Ability-Frame-Necrolord;Borders and frames;SL;Necrolord ability frame;63;127;2;Necrolord
A;!Necrolord-NineSlice-EdgeLeft;Borders and frames;SL;Necrolord frame piece;30;256;2;Necrolord
A;!Necrolord-NineSlice-EdgeRight;Borders and frames;SL;Necrolord frame piece;30;256;2;Necrolord
A;Necrolord-NineSlice-CornerBottomLeft;Borders and frames;SL;Necrolord frame piece;166;166;2;Necrolord
A;Necrolord-NineSlice-CornerBottomRight;Borders and frames;SL;Necrolord frame piece;166;166;2;Necrolord
A;Necrolord-NineSlice-CornerTopLeft;Borders and frames;SL;Necrolord frame piece;166;166;2;Necrolord
A;Necrolord-NineSlice-CornerTopRight;Borders and frames;SL;Necrolord frame piece;166;166;2;Necrolord
A;Adventurers-Frame-Soulbind-Necrolord;Borders and frames;SL;Necrolord soulbind ring;94;96;2;Necrolord
A;_UI-Frame-Necrolord-TitleMiddle;Borders and frames;SL;Necrolord title banner;128;85;2;Necrolord
A;UI-Frame-Necrolord-TitleLeft;Borders and frames;SL;Necrolord title left;202;85;2;Necrolord,Spiked
A;UI-Frame-Necrolord-TitleRight;Borders and frames;SL;Necrolord title right;202;85;2;Necrolord,Spiked
A;nerubian-extrabutton;Borders and frames;TWW;Nerubian extra button frame;256;128;2;Nerubian,Void
A;CovenantChoice-Offering-Ability-Frame-NightFae;Borders and frames;SL;Night Fae ability frame;63;127;2;NightFae
A;!NightFae-NineSlice-EdgeLeft;Borders and frames;SL;Night Fae side edge;30;256;2;NightFae
A;!NightFae-NineSlice-EdgeRight;Borders and frames;SL;Night Fae side edge;30;256;2;NightFae
A;Adventurers-Frame-Soulbind-Fae;Borders and frames;SL;Night Fae soulbind ring;94;96;2;NightFae
A;_UI-Frame-NightFae-TitleMiddle;Borders and frames;SL;Night Fae title banner;128;85;2;NightFae
A;UI-Frame-NightFae-TitleLeft;Borders and frames;SL;Night Fae title left;202;85;2;NightFae,Moon
A;UI-Frame-NightFae-TitleRight;Borders and frames;SL;Night Fae title right;202;85;2;NightFae,Moon
T;1387300;Borders and frames;LEG;Nightborne portal frame;256;256;2;Nightborne,Arcane
T;1465910;Borders and frames;LEG;Nightmare red disc;512;512;2;Blood
T;927629;Borders and frames;WOD;Ogre counter frame - spiked cap;64;64;2;Metal,Spiked;0,1,0,0.25
T;927629;Bars and fills;WOD;Ogre counter frame - stone bar;64;47;3;Stone,Metal;0,1,0.28125,0.46484
T;927629;Ornaments;WOD;Ogre counter frame - skull trio;41;27;2;Spooky,Undead;0.1875,0.82812,0.59766,0.70312
A;services-ring-wod;Borders and frames;LEG;Orcish iron ring;72;68;2;Metal,Horde
A;!Oribos-NineSlice-EdgeLeft;Borders and frames;SL;Oribos frame piece;30;256;2;Oribos
A;!Oribos-NineSlice-EdgeRight;Borders and frames;SL;Oribos frame piece;30;256;2;Oribos
A;Oribos-NineSlice-CornerBottomLeft;Borders and frames;SL;Oribos frame piece;166;166;2;Oribos
A;Oribos-NineSlice-CornerBottomRight;Borders and frames;SL;Oribos frame piece;166;166;2;Oribos
A;Oribos-NineSlice-CornerTopLeft;Borders and frames;SL;Oribos frame piece;166;166;2;Oribos
A;Oribos-NineSlice-CornerTopRight;Borders and frames;SL;Oribos frame piece;166;166;2;Oribos
A;UI-Frame-Oribos-TitleLeft;Borders and frames;SL;Oribos title left;202;85;2;Shadow
A;UI-Frame-Oribos-TitleRight;Borders and frames;SL;Oribos title right;202;85;2;Shadow
T;4578756;Borders and frames;DF;Ornate filigree corner left;256;256;2;Runic,Arcane
T;4578757;Borders and frames;DF;Ornate filigree corner right;256;256;2;Runic,Arcane
T;4668145;Borders and frames;DF;Ornate filigree frame;768;640;2;Runic,Arcane
A;worldquest-followerabilityframe;Borders and frames;LEG;Ornate gold follower frame;101;86;2;Gold,Regal
A;spellbook-item-iconframe;Borders and frames;TWW;Ornate gold icon frame;138;131;2;Gold,Regal
A;transmog-tabs-frame;Borders and frames;MID;Ornate square frame;171;171;2;Neutral,Gold
A;!plunderstorm-nineslice-edgeleft;Borders and frames;TWW;Plunderstorm gold frame piece;30;256;2;Plunderstorm,Gold
A;!plunderstorm-nineslice-edgeright;Borders and frames;TWW;Plunderstorm gold frame piece;30;256;2;Plunderstorm,Gold
A;plunderstorm-nineslice-cornerbottomleft;Borders and frames;TWW;Plunderstorm gold frame piece;166;166;2;Plunderstorm,Gold
A;plunderstorm-nineslice-cornerbottomright;Borders and frames;TWW;Plunderstorm gold frame piece;166;166;2;Plunderstorm,Gold
A;plunderstorm-nineslice-cornertopleft;Borders and frames;TWW;Plunderstorm gold frame piece;166;166;2;Plunderstorm,Gold
A;plunderstorm-nineslice-cornertopright;Borders and frames;TWW;Plunderstorm gold frame piece;166;166;2;Plunderstorm,Gold
T;898411;Borders and frames;WOD;Pride bar frame;256;64;2;Shadow,Gold,Eastern
T;4259813;Borders and frames;DF;Progenitor letter frame bottom left;256;128;2;Progenitor
T;4259814;Borders and frames;DF;Progenitor letter frame bottom right;64;128;2;Progenitor
T;4259815;Borders and frames;DF;Progenitor letter frame top left;256;256;2;Progenitor
A;talenttree-PowerSystem-background;Borders and frames;WOD;Purple crystal power panel;910;670;2;Void,Arcane
A;transmog-itemCard-transmogrified;Borders and frames;MID;Purple glow card frame;114;146;2;Arcane,Void
A;stormpurple-extrabutton;Borders and frames;DF;Purple lightning button frame;256;128;2;Storm,Void
A;Professions-Specialization-Node-Alchemy;Borders and frames;DF;Purple specialization ring;128;128;2;Void,Arcane
T;6006482;Borders and frames;MID;Red ring portal;512;512;2;Blood,Shadow
A;Soulbinds_Portrait_Selected;Borders and frames;SL;Red selected portrait frame;252;324;2;Venthyr,Soulbind
A;Relicforge-Bottomleft-corner;Borders and frames;LEG;Relic forge dark claw corner;71;63;2;Shadow,Metal
A;Relicforge-Bottomright-corner;Borders and frames;LEG;Relic forge dark claw corner;71;63;2;Shadow,Metal
A;Relicforge-Topleft-corner;Borders and frames;LEG;Relic forge dark claw corner;49;68;2;Shadow,Metal
A;Relicforge-Topright-corner;Borders and frames;LEG;Relic forge dark claw corner;49;68;2;Shadow,Metal
A;CovenantSanctum-Resevoir-Empty-Kyrian;Borders and frames;SL;Reservoir Empty Kyrian;344;336;2;Kyrian
A;CovenantSanctum-Resevoir-Empty-Necrolord;Borders and frames;SL;Reservoir Empty Necrolord;344;336;2;Necrolord
A;CovenantSanctum-Resevoir-Empty-Nightfae;Borders and frames;SL;Reservoir Empty Nightfae;344;336;2;NightFae
A;CovenantSanctum-Resevoir-Empty-Venthyr;Borders and frames;SL;Reservoir Empty Venthyr;344;336;2;Venthyr
T;5055131;Borders and frames;DF;Runic violet column;512;2048;2;Void,Titan
T;940558;Borders and frames;WOD;Rusted chain;256;64;2;Earth
A;shadoworbs-large-Frame;Borders and frames;WOD;Shadow orb frame large;159;54;2;Shadow,Void
A;shadoworbs-small-Frame;Borders and frames;WOD;Shadow orb frame small;159;45;2;Shadow,Void
A;Relic-Shadow-Slot;Borders and frames;LEG;Shadow relic ring small;72;72;2;Shadow,Void,Artifact
T;1711436;Borders and frames;BFA;Shadow side edges;512;512;2;Shadow
T;1001697;Borders and frames;WOD;Shadow target disc;512;512;2;Shadow
A;dragonriding_sgvigor_frame_silver;Borders and frames;DF;Silver diamond frame;89;125;2;Metal
A;ui-hud-unitframe-target-portraiton-boss-rare-silver;Borders and frames;DF;Silver rare dragon ring;80;79;2;Dragon,Metal
T;3023867;Borders and frames;SL;Sivara ice bar frame;256;64;2;Frost,Water
T;3023872;Borders and frames;SL;Sivara venom bar frame;256;64;2;Poison,Nature
T;940556;Borders and frames;WOD;Snowy iron chain;256;64;2;Frost,Neutral
T;1589183;Borders and frames;LEG;Soul cage button frame;256;128;2;Shadow,Spooky
T;796702;Borders and frames;WOD;Soul swap button frame;256;128;2;Arcane,Water
A;eyeofthejailer-state0-border;Borders and frames;SL;Spiked dark ring;120;120;2;Maw,Shadow
A;services-popup-bot;Borders and frames;LEG;Spiked iron frame piece;198;44;2;Metal,Spiked
A;services-popup-botleft;Borders and frames;LEG;Spiked iron frame piece;104;44;2;Metal,Spiked
A;services-popup-botright;Borders and frames;LEG;Spiked iron frame piece;104;44;2;Metal,Spiked
A;services-popup-left;Borders and frames;LEG;Spiked iron frame piece;64;32;2;Metal,Spiked
A;services-popup-right;Borders and frames;LEG;Spiked iron frame piece;64;32;2;Metal,Spiked
A;services-popup-top;Borders and frames;LEG;Spiked iron frame piece;198;60;2;Metal,Spiked
A;services-popup-topleft;Borders and frames;LEG;Spiked iron frame piece;106;60;2;Metal,Spiked
A;services-popup-topright;Borders and frames;LEG;Spiked iron frame piece;106;60;2;Metal,Spiked
T;8038522;Borders and frames;MID;Spiked side edge - left;81;512;2;Spiked,Neutral;0.03516,0.19336,0,1
T;8038522;Borders and frames;MID;Spiked side edge - right;81;512;2;Spiked,Neutral;0.80664,0.96484,0,1
A;ChallengeMode-SpikeyStar;Borders and frames;WOD;Spiked star frame;200;200;2;Gold,Metal
T;1778145;Borders and frames;BFA;Spiked warning frame;256;256;2;Metal,Spiked
T;940559;Borders and frames;WOD;Square snowy chain;256;64;2;Frost,Neutral
A;GarrZoneAbility-Stables;Borders and frames;SL;Stables ability frame;256;128;2;Leather
A;Portrait-Frame;Borders and frames;SL;Steel portrait ring;119;119;2;Metal
A;SpecDial_Outer_Base;Borders and frames;DF;Stone dial base;338;338;2;Titan,Earth
A;_transmog-preview-QuestPortrait-StoneSwirls-Top;Borders and frames;LEG;Stone swirl top edge;128;18;2;Stone
A;TalkingHeads-Alliance-PortraitFrame;Borders and frames;LEG;Talking head portrait frame;143;143;2;Alliance,Gold
A;Azerite-CenterTrait-Ring;Borders and frames;BFA;Teal azerite ring;126;126;2;Azerite,Frost
T;4620883;Borders and frames;DF;Thin cone outline - left;430;986;2;Regal,Neutral;0.0498,0.46973,0.01172,0.97461
T;4620883;Borders and frames;DF;Thin cone outline - right;430;985;2;Regal,Neutral;0.53027,0.9502,0.0127,0.97461
T;1568903;Borders and frames;LEG;Thin rune square circle;512;512;2;Arcane,Runic
A;eyeofthejailer-bar;Borders and frames;SL;Thorned iron ring;128;128;2;Maw,Shadow
T;1580911;Borders and frames;LEG;Thorny wisp ring;256;256;2;Neutral,Spiked
T;796641;Borders and frames;WOD;Thunder King bar frame;256;64;2;Storm,Eastern
A;SpecDial_Outer_TitanLineRing;Borders and frames;DF;Titan line gold ring;281;281;2;Titan,Gold
A;Torghast-Empowered;Borders and frames;SL;Torghast empowered winged frame;256;128;2;Torghast,Frost
A;GarrZoneAbility-TradingPost;Borders and frames;SL;Trading post ability frame;256;128;2;Gold
A;GarrZoneAbility-TrainingPit;Borders and frames;SL;Training pit ability frame;256;128;2;Metal
A;air-extrabutton;Borders and frames;DF;Twisted air button frame;256;128;2;Storm,Metal
T;1559043;Borders and frames;LEG;Unholy chain;256;64;2;Shadow
A;CovenantChoice-Offering-Ability-Frame-Venthyr;Borders and frames;SL;Venthyr ability frame;63;127;2;Venthyr
A;Venthyr-NineSlice-CornerBottomLeft;Borders and frames;SL;Venthyr gothic corner;166;166;2;Venthyr,Spooky
A;Venthyr-NineSlice-CornerBottomRight;Borders and frames;SL;Venthyr gothic corner;166;166;2;Venthyr,Spooky
A;Venthyr-NineSlice-CornerTopLeft;Borders and frames;SL;Venthyr gothic corner;166;166;2;Venthyr,Spooky
A;Venthyr-NineSlice-CornerTopRight;Borders and frames;SL;Venthyr gothic corner;166;166;2;Venthyr,Spooky
A;Adventurers-Frame-Soulbind-Revendrath;Borders and frames;SL;Venthyr soulbind ring;94;96;2;Venthyr
A;_UI-Frame-Venthyr-TitleMiddle;Borders and frames;SL;Venthyr title banner;128;85;2;Venthyr
A;UI-Frame-Venthyr-TitleLeft;Borders and frames;SL;Venthyr title left;202;85;2;Venthyr,Blood
A;UI-Frame-Venthyr-TitleRight;Borders and frames;SL;Venthyr title right;202;85;2;Venthyr,Blood
A;house-upgrade-radial-windowframe;Borders and frames;MID;Vine wrapped round window;248;153;2;Nature,Wood
T;1617246;Borders and frames;LEG;Violet-gold disc;512;512;2;Celestial,Arcane
A;bfa-threats-mapborder;Borders and frames;BFA;Void corruption map border;1394;928;2;Void,OldGod
A;pvptalents-warmode-ring;Borders and frames;WOD;War mode ring;80;84;2;Metal,Nature
A;ui-frame-thewarwithin-border;Borders and frames;TWW;War Within bronze border;588;588;2;Earth,Earthen
A;UI-EJ-TheWarWithin;Borders and frames;MID;War Within journal header;786;425;2;KhazAlgar
A;ui-frame-thewarwithin-titleleft;Borders and frames;TWW;War Within title left;202;85;2;Earth,Earthen
A;ui-frame-thewarwithin-titleright;Borders and frames;TWW;War Within title right;202;85;2;Earth,Earthen
A;water-extrabutton;Borders and frames;DF;Water extra button frame;256;128;2;Water
A;Relic-Water-Slot;Borders and frames;LEG;Water relic ring small;72;72;2;Water,Artifact
T;1001698;Borders and frames;WOD;Water target disc;512;512;2;Water
A;stormwhite-extrabutton;Borders and frames;DF;White lightning button frame;256;128;2;Storm,Holy
A;Relic-Wind-Slot;Borders and frames;LEG;Wind relic ring small;72;72;2;Storm,Artifact
A;heartofazeroth-slot-major-ring;Borders and frames;BFA;Winged gold slot ring;110;82;2;Azerite,Gold
T;7012488;Borders and frames;MID;Wood frame;1024;1024;2;Wood,Housing
A;ZoneAbility-Generic-SpellBox;Borders and frames;WOD;Wooden crate frame;76;66;2;Earth,Wood
A;GarrZoneAbility-Workshop;Borders and frames;SL;Workshop ability frame;256;128;2;Fire,Metal
A;stormyellow-extrabutton;Borders and frames;DF;Yellow lightning button frame;256;128;2;Storm,Nature
A;AnimaChannel-NineSlice-Corner;Borders and frames;SL;Anima channel corner;32;32;3;Shadowlands
A;_AnimaChannel-NineSlice-EdgeBottom;Borders and frames;SL;Anima channel edge bottom;32;9;3;Shadowlands
A;!AnimaChannel-NineSlice-EdgeLeft;Borders and frames;SL;Anima channel edge left;9;32;3;Shadowlands
A;!AnimaChannel-NineSlice-EdgeRight;Borders and frames;SL;Anima channel edge right;9;32;3;Shadowlands
A;_AnimaChannel-NineSlice-EdgeTop;Borders and frames;SL;Anima channel edge top;32;9;3;Shadowlands
A;AnimaChannel-CurrencyBorder;Borders and frames;SL;Anima currency border;189;37;3;Venthyr
A;Artifacts-MageArcane-KnowledgeRank;Borders and frames;LEG;Arcane Mage rank ring;57;56;3;Mage,Arcane
A;ardenweald-zone-ability;Borders and frames;SL;Ardenweald ability frame small;256;128;3;NightFae
A;dressingroom-itemborder-artifact;Borders and frames;LEG;Artifact item border small;40;40;3;Artifact,Gold
A;auctionhouse-itemicon-border-artifact;Borders and frames;LEG;Artifact item ring;136;136;3;Gold,Artifact
A;loottoast-itemborder-artifact;Borders and frames;LEG;Artifact item square;58;58;3;Artifact,Gold
A;lemixArtifactnode-choiceflyout-circle-disabled;Borders and frames;LEG;Artifact node choiceflyout circle disabled;64;64;3;Artifact,Metal
A;lemixArtifact-node-choiceflyout-circle-green;Borders and frames;LEG;Artifact node choiceflyout circle green;64;64;3;Artifact,Fel
A;lemixArtifact-node-choiceflyout-circle-locked;Borders and frames;LEG;Artifact node choiceflyout circle locked;64;64;3;Artifact,Metal
A;lemixArtifact-node-choiceflyout-circle-yellow;Borders and frames;LEG;Artifact node choiceflyout circle yellow;64;64;3;Artifact,Gold
A;lemixArtifact-node-circle-disabled;Borders and frames;LEG;Artifact node circle disabled;50;50;3;Artifact,Metal
A;lemixArtifact-node-circle-green;Borders and frames;LEG;Artifact node circle green;50;50;3;Artifact,Fel
A;lemixArtifact-node-circle-locked;Borders and frames;LEG;Artifact node circle locked;50;50;3;Artifact,Metal
A;lemixArtifact-node-circle-yellow;Borders and frames;LEG;Artifact node circle yellow;50;50;3;Artifact,Gold
A;lemixArtifact-node-square-disabled;Borders and frames;LEG;Artifact node square disabled;80;80;3;Artifact,Metal
A;lemixArtifact-node-square-green;Borders and frames;LEG;Artifact node square green;80;80;3;Artifact,Fel
A;lemixArtifact-node-square-locked;Borders and frames;LEG;Artifact node square locked;80;80;3;Artifact,Metal
A;lemixArtifact-node-square-yellow;Borders and frames;LEG;Artifact node square yellow;80;80;3;Artifact,Gold
A;lemixArtifact-node-stats-disabled;Borders and frames;LEG;Artifact node stats disabled;40;40;3;Artifact,Metal
A;lemixArtifact-node-stats-green;Borders and frames;LEG;Artifact node stats green;40;40;3;Artifact,Fel
A;lemixArtifact-node-stats-locked;Borders and frames;LEG;Artifact node stats locked;40;40;3;Artifact,Metal
A;lemixArtifact-node-stats-yellow;Borders and frames;LEG;Artifact node stats yellow;40;40;3;Artifact,Gold
A;Artifacts-PointsBox;Borders and frames;LEG;Artifact points box;28;24;3;Legion,Gold
A;Artifacts-PointsBoxGreen;Borders and frames;LEG;Artifact points box green;28;24;3;Legion,Fel
T;1270146;Borders and frames;LEG;Artifact quest border;64;64;3;Artifact,Gold
A;loottab-set-itemborder-artifact;Borders and frames;LEG;Artifact small border;41;41;3;Artifact
A;dressingroom-itemborder-small-artifact;Borders and frames;LEG;Artifact small item border;28;28;3;Legion,Gold
A;AzeriteIconFrame;Borders and frames;BFA;Azerite corner brackets;64;64;3;Azerite
T;1940690;Borders and frames;BFA;Azerite rank ring;1024;1024;3;Azerite,Gold
T;2145422;Borders and frames;BFA;Azerite tooltip border - edge;24;32;3;Azerite,Metal;0.20312,0.29688,0,1
T;2145422;Borders and frames;BFA;Azerite tooltip border - corner caps;140;32;2;Azerite,Metal;0.45312,1,0,1
A;guildfinder-card-guildbanner-border;Borders and frames;BFA;Banner outline;246;168;3;Neutral
A;ui-storm-headerfill;Borders and frames;SL;Blue arc ring;182;220;3;Storm
A;transmog-itemCard-hover;Borders and frames;MID;Blue card frame;114;146;3;Arcane
T;5738734;Borders and frames;TWW;Blue glow frame;256;256;3;Frost
A;shop-toast;Borders and frames;WOD;Blue gold toast frame;277;98;3;Gold,Regal
A;loottoast-itemborder-blue;Borders and frames;WOD;Blue item square;58;58;3;Frost
A;AnimaChannel-Icon-Device-NightFae-Border;Borders and frames;SL;Blue octagon border;52;53;3;NightFae
A;UI-Frame-Alliance-Portrait;Borders and frames;BFA;Blue portrait frame;205;109;3;Alliance
A;socket-punchcard-blue-closed;Borders and frames;BFA;Blue punchcard socket;49;47;3;Tech
A;communities-ring-blue;Borders and frames;BFA;Blue ring;95;96;3;Frost,Metal
A;UI-HUD-RotationHelper-Highlight-2x;Borders and frames;MID;Blue rounded frame;90;90;3;Arcane
A;socket-blue-closed;Borders and frames;BFA;Blue socket frame;52;53;3;Crystal
A;transmog-set-border-highlighted;Borders and frames;LEG;Blue tall card frame;132;188;3;Arcane
A;challenges-toast;Borders and frames;WOD;Blue toast bar;311;78;3;Frost
A;ui-hud-boss-center-frame;Borders and frames;MID;Boss center frame;242;41;3;Metal
A;UI-Frame-BossPortrait-9slice;Borders and frames;TWW;Boss portrait frame;216;190;3;Metal
A;BossBanner-PortraitBorder;Borders and frames;WOD;Boss portrait ring;61;61;3;Metal
A;Adventurers-Followers-Frame-Troops;Borders and frames;WOD;Bronze follower ring;94;96;3;Metal
A;Barbershop-Top;Borders and frames;WOD;Bronze frame top;271;102;3;Metal,Gold
A;cyphersetupgrade-rightitem-border-full;Borders and frames;DF;Bronze gem frame;82;95;3;Metal
A;pvpqueue-sidebar-honorbar-background;Borders and frames;BFA;Bronze honor ring;196;171;3;Metal
A;PetJournal-BattleSlot-IconBorder;Borders and frames;WOD;Bronze icon border;53;54;3;Metal
A;UI-Achievement-IconFrame;Borders and frames;SL;Bronze icon frame;74;74;3;Earth
A;spellbook-item-iconframe-inactive;Borders and frames;TWW;Bronze icon frame inactive;136;127;3;Earth
A;majorfaction-celebration-thewarwithin-content-ring;Borders and frames;TWW;Bronze large ring;128;128;3;Metal
A;mythicplus-popup-ring;Borders and frames;BFA;Bronze popup ring;77;77;3;Metal
A;Portrait-Frame-Nameplate-scaledup;Borders and frames;SL;Bronze portrait ring;92;93;3;Metal
A;bluemenu-Ring;Borders and frames;WOD;Bronze ring;102;103;3;Metal
A;ui-ej-memory-darkring;Borders and frames;SL;Bronze ring;70;70;3;Earth
A;spellbook-item-iconframe-passive-inactive;Borders and frames;TWW;Bronze ring frame;112;112;3;Earth
A;AdventureMap-combatally-ring;Borders and frames;LEG;Bronze ring small;58;58;3;Metal
A;transmog-gearSlot-default;Borders and frames;MID;Bronze slot frame;59;59;3;Earth
A;ShipMission_ShipFollower-TypeFrame;Borders and frames;WOD;Bronze square frame;78;78;3;Metal
T;1012304;Borders and frames;WOD;Bronze timer ring;64;64;3;Earth
A;Toast-Frame;Borders and frames;WOD;Bronze toast frame;311;78;3;Earth
A;Neutraltrait-border-selected;Borders and frames;LEG;Bronze trait ring;80;80;3;Metal
T;1009093;Borders and frames;WOD;Bubble ring;256;256;3;Neutral
A;LoadingScreen-BottomOuter;Borders and frames;SL;Carved gold bottom edge;400;100;3;Gold,Wood
T;1503323;Borders and frames;LEG;Chain ring;256;256;3;Neutral
A;ClassHall_InfoBoxMission-Corner;Borders and frames;LEG;Class hall corner;135;135;3;ClassHall
A;socket-cogwheel-closed;Borders and frames;BFA;Cogwheel socket frame;49;47;3;Gold,Tech
A;Soulbinds_Collection_Conduit_Border_Glass;Borders and frames;SL;Conduit glass;64;64;3;Soulbind
A;worldmap-highlight-cosmic-draenor;Borders and frames;WOD;Cosmic map ring Draenor;359;364;3;Gold,Celestial
A;worldmap-highlight-cosmic-outland;Borders and frames;BFA;Cosmic map ring Outland;386;374;3;Gold,Celestial
A;worldmap-highlight-cosmic-Shadowlands;Borders and frames;SL;Cosmic map ring Shadowlands;460;400;3;Gold,Celestial
A;CovenantSanctum-Icon-RankBorder;Borders and frames;SL;Covenant rank border;22;18;3;Shadowlands
A;ConduitIconFrame-Corners;Borders and frames;SL;Cyan corner brackets;64;64;3;Frost
A;cypher-zone-ability-2;Borders and frames;DF;Cypher ability frame;256;128;3;Titan,Progenitor
A;house-chest-list-item-active;Borders and frames;MID;Dark gold card frame;192;196;3;Gold
A;SpecDial_Center_InnerRing;Borders and frames;DF;Dark inner ring;73;73;3;Titan,Metal
A;charactercreate-ring-metaldark;Borders and frames;LEG;Dark metal ring;278;280;3;Metal
A;greatVault-frame-dis;Borders and frames;TWW;Dark octagon frame;99;99;3;Shadow,Metal
A;Soulbinds_Tree_Conduit_Ring_Disabled;Borders and frames;SL;Dark octagon ring;112;114;3;Soulbind,Metal
A;ui-hud-wowlabs-actionbar-xp-bg;Borders and frames;TWW;Dark red ring;320;320;3;Plunderstorm,Blood
A;Soulbinds_Tree_Ring_Disabled;Borders and frames;SL;Dark ring;112;112;3;Soulbind,Metal
A;ChromieTime-Button-Frame;Borders and frames;SL;Dark rounded frame;226;133;3;Neutral
A;QuestLog-frame;Borders and frames;TWW;Dark rounded frame;107;107;3;Metal
A;talents-node-apex-active-large-gray;Borders and frames;DF;Dark square frame;80;80;3;Neutral
T;1694171;Borders and frames;BFA;Dark thorny ring;256;256;3;Shadow,Spiked
A;Azerite-CenterTrait-RingDisable;Borders and frames;BFA;Dark trait ring;130;130;3;Metal
A;_DarkWoodFrameTile-Top;Borders and frames;WOD;Dark wood edge;256;28;3;Wood
A;!Achievement-Wood-NineSlice-EdgeLeft;Borders and frames;DF;Dark wood frame piece;64;64;3;Wood
A;!Achievement-Wood-NineSlice-EdgeRight;Borders and frames;DF;Dark wood frame piece;64;64;3;Wood
A;!DarkWoodFrameTile-Left;Borders and frames;WOD;Dark wood frame piece;28;256;3;Wood
A;Achievement-Wood-NineSlice-CornerBottomLeft;Borders and frames;DF;Dark wood frame piece;64;64;3;Wood
A;Achievement-Wood-NineSlice-CornerBottomRight;Borders and frames;DF;Dark wood frame piece;64;64;3;Wood
A;Achievement-Wood-NineSlice-CornerTopLeft;Borders and frames;DF;Dark wood frame piece;64;64;3;Wood
A;Achievement-Wood-NineSlice-CornerTopRight;Borders and frames;DF;Dark wood frame piece;64;64;3;Wood
A;DarkWoodFrameCorner;Borders and frames;WOD;Dark wood frame piece;64;64;3;Wood
A;GarrLanding-lowerleft;Borders and frames;WOD;Dark wood landing corner;209;158;3;Wood
A;GarrLanding-lowerright;Borders and frames;WOD;Dark wood landing corner;209;158;3;Wood
A;GarrLanding-upperleft;Borders and frames;WOD;Dark wood landing corner;209;158;3;Wood
A;GarrLanding-upperright;Borders and frames;WOD;Dark wood landing corner;208;158;3;Wood
T;6324680;Borders and frames;MID;Dashed circle;512;512;3;Neutral
A;wowlabs_minimapvoid-ring-prediction;Borders and frames;TWW;Dashed ring;1000;1000;3;Neutral
A;UI-HUD-CoolDownManager-Debuff-Bleed;Borders and frames;MID;Debuff border;64;64;3;Blood
A;Artifacts-DemonHunter-KnowledgeRank;Borders and frames;LEG;Demon Hunter rank ring;57;56;3;DemonHunter,Fel
T;6872232;Borders and frames;MID;Diamond bronze ring;256;256;3;Earth
A;UI-DiamondDialogBox-Border;Borders and frames;MID;Diamond dialog border;70;70;3;Metal
T;6851310;Borders and frames;MID;Diamond metal border;256;256;3;Metal
A;!UI-Frame-DiamondMetal-EdgeLeft;Borders and frames;SL;Diamond metal edge left;128;128;3;Metal
A;!UI-Frame-DiamondMetal-EdgeRight;Borders and frames;SL;Diamond metal edge right;128;128;3;Metal
A;socket-domination-background;Borders and frames;BFA;Domination socket background;51;51;3;Domination,Shadow
A;socket-domination-closed;Borders and frames;BFA;Domination socket frame;51;51;3;Domination,Metal
A;heartofazeroth-slot-major-glowrings;Borders and frames;BFA;Double blue ring;214;214;3;Arcane
A;_Dragonflight-Nineslice-EdgeTop;Borders and frames;DF;Dragonflight edge;256;30;3;Dragonflight
A;!Dragonflight-NineSlice-EdgeLeft;Borders and frames;DF;Dragonflight side edge;30;256;3;Dragonflight
A;!Dragonflight-NineSlice-EdgeRight;Borders and frames;DF;Dragonflight side edge;30;256;3;Dragonflight
A;Artifacts-Druid-KnowledgeRank;Borders and frames;LEG;Druid rank ring;57;56;3;Druid,Nature,Celestial
A;ClassHall_Follower-EquipmentFrame;Borders and frames;LEG;Equipment slot frame;78;78;3;ClassHall,Metal
A;ui-flame-headerfill;Borders and frames;SL;Flame arc ring;182;220;3;Fire
A;!ForgeBorder-Right;Borders and frames;LEG;Forge metal border piece;16;256;3;Metal
A;ForgeBorder-CornerBottomLeft;Borders and frames;LEG;Forge metal border piece;64;64;3;Metal
A;ForgeBorder-CornerBottomRight;Borders and frames;LEG;Forge metal border piece;64;64;3;Metal
A;ForgeBorder-CornerTopRight;Borders and frames;LEG;Forge metal border piece;64;64;3;Metal
A;Artifacts-DeathKnightFrost-KnowledgeRank;Borders and frames;LEG;Frost Death Knight rank ring;57;56;3;DeathKnight,Frost
A;UI-Frame-GenericMetal-Corner;Borders and frames;BFA;Generic metal corner;166;166;3;Metal
T;1568901;Borders and frames;LEG;Glass ring;512;512;3;Neutral
T;2994796;Borders and frames;BFA;Glass ring;256;256;3;Neutral
T;5869159;Borders and frames;TWW;Glass ring;512;512;3;Arcane
A;UI-Centaur-HeaderFill;Borders and frames;DF;Gold arc ring;182;220;3;Gold
A;bag-border;Borders and frames;DF;Gold bag ring;61;61;3;Gold
A;transmog-itemCard-current;Borders and frames;MID;Gold card frame;114;146;3;Gold
T;1026164;Borders and frames;WOD;Gold castbar border;128;32;3;Gold
A;talents-node-choice-yellow;Borders and frames;DF;Gold choice node;116;104;3;Gold
A;RecruitAFriend_ClaimPane_GoldRing;Borders and frames;SL;Gold claim ring;68;68;3;Gold
A;adventures-mission-frame-elite;Borders and frames;WOD;Gold coin frame;80;80;3;Gold
A;characterupdate-9slice-bottomleftcorner;Borders and frames;TWW;Gold corner bottom left;44;44;3;Gold
A;characterupdate-9slice-bottomrightcorner;Borders and frames;TWW;Gold corner bottom right;44;44;3;Gold
A;transmog-outfit-spellFrame-active-locked;Borders and frames;MID;Gold corner square;50;50;3;Gold
A;characterupdate-9slice-topleftcorner;Borders and frames;TWW;Gold corner top left;44;44;3;Gold
A;characterupdate-9slice-toprightcorner;Borders and frames;TWW;Gold corner top right;44;44;3;Gold
A;Vehicle-Trap-Gold;Borders and frames;LEG;Gold elite dragon crest;32;32;3;Gold,Dragon
A;Map_Faction_Ring;Borders and frames;WOD;Gold faction ring;90;90;3;Gold
A;footer_active-ring;Borders and frames;TWW;Gold footer ring;88;102;3;Gold
A;Talent-Highlight;Borders and frames;WOD;Gold highlight frame;200;53;3;Gold
A;loottoast-itemborder-gold;Borders and frames;WOD;Gold item square;58;58;3;Gold
A;UI-Journeys-Delve-rewardicon-octagon-frame-yellow;Borders and frames;TWW;Gold octagon frame;54;54;3;Gold
A;Monuments-Frame;Borders and frames;WOD;Gold plaque frame;333;91;3;Gold
A;UnitFrame_CurrentPlayer;Borders and frames;BFA;Gold player frame;345;151;3;Gold
A;_GarrMission_RewardsBorder-Top;Borders and frames;WOD;Gold reward border;64;25;3;Gold
A;delves-dashboard-bar-reward-border;Borders and frames;TWW;Gold reward ring;73;73;3;Gold
A;communities-ring-gold;Borders and frames;BFA;Gold ring;95;96;3;Gold
A;themed-scenario-challenge-gold-circle-2x;Borders and frames;MID;Gold ring;74;74;3;Gold
A;tokens-frame-large;Borders and frames;TWW;Gold ring frame;146;146;3;Gold
A;pet-list_default-ring_2x;Borders and frames;TWW;Gold ring large;180;180;3;Gold
A;Ritual-Sites-Frame-Selected;Borders and frames;MID;Gold ritual ring;72;72;3;Gold
A;housing-item-toast-frame;Borders and frames;MID;Gold rounded frame;291;94;3;Gold
A;roll100-outline-top;Borders and frames;TWW;Gold rounded outline;235;75;3;Gold
A;Talent-Selection;Borders and frames;WOD;Gold selection frame;190;45;3;Gold
A;orderhalltalents-spellborder-yellow-large;Borders and frames;LEG;Gold spell border large;70;70;3;ClassHall,Gold
A;collections-itemborder-collected;Borders and frames;WOD;Gold square border;56;56;3;Gold
A;transmog-frame-selected;Borders and frames;LEG;Gold square frame;62;62;3;Gold
A;Garr_Specialization_IconSelected;Borders and frames;WOD;Gold square frame ornate;49;49;3;Gold
A;AftLevelup-IconFrame;Borders and frames;LEG;Gold square icon frame;80;80;3;Gold
A;pvptalents-talentborder;Borders and frames;WOD;Gold talent ring;58;58;3;Gold
A;transmog-set-border-current;Borders and frames;LEG;Gold tall card frame;132;188;3;Gold
A;ChallengeMode-Timer;Borders and frames;WOD;Gold timer frame;261;87;3;Gold
A;playerchoice-gold-divider;Borders and frames;MID;Gold vertical divider;22;466;3;Gold
T;3004125;Borders and frames;SL;Gold ward ring;64;64;3;Gold
A;plunderstorm-waypoint-ring;Borders and frames;TWW;Gold waypoint ring;52;52;3;Gold
A;talents-heroclass-ring-selectionpane-gray;Borders and frames;TWW;Gray selection ring;248;248;3;Neutral
A;talents-node-choiceflyout-square-gray;Borders and frames;DF;Gray square node;128;128;3;Neutral
A;talents-node-choice-green;Borders and frames;DF;Green choice node;116;104;3;Nature
T;5738745;Borders and frames;TWW;Green glow frame;256;256;3;Nature
A;auctionhouse-itemicon-border-green;Borders and frames;SL;Green item ring;136;136;3;Nature
A;orderhalltalents-spellborder-green-large;Borders and frames;LEG;Green spell border large;70;70;3;ClassHall,Nature
A;talents-node-choiceflyout-square-green;Borders and frames;DF;Green square node;128;128;3;Nature
A;talents-heroclass-ring-intro;Borders and frames;TWW;Hero ring intro;192;192;3;Nature
A;Artifacts-Hunter-KnowledgeRank;Borders and frames;LEG;Hunter rank ring;57;56;3;Hunter,Nature
A;socket-hydraulic-closed;Borders and frames;BFA;Hydraulic socket frame;59;54;3;Tech,Metal
A;CovenantSanctum-Icon-Border-Kyrian;Borders and frames;SL;Icon Border Kyrian;128;128;3;Kyrian
A;CovenantSanctum-Icon-Border-Necrolord;Borders and frames;SL;Icon Border Necrolord;128;128;3;Necrolord
A;CovenantSanctum-Icon-Border-Nightfae;Borders and frames;SL;Icon Border Nightfae;128;128;3;NightFae
A;CovenantSanctum-Icon-Border-Venthyr;Borders and frames;SL;Icon Border Venthyr;128;128;3;Venthyr
T;8033663;Borders and frames;MID;Inside frame;256;256;3;Metal
A;ui-Karesh-headerfill;Borders and frames;SL;K'aresh arc ring;182;220;3;Void
A;CovenantChoice-Offering-Ability-Ring-Kyrian;Borders and frames;SL;Kyrian ability ring;80;82;3;Kyrian,Gold
A;CovenantSanctum-Divider-Kyrian;Borders and frames;SL;Kyrian divider;24;585;3;Kyrian
A;_Kyrian-NineSlice-EdgeBottom;Borders and frames;SL;Kyrian edge;256;30;3;Kyrian
A;_Kyrian-NineSlice-EdgeTop;Borders and frames;SL;Kyrian edge;256;30;3;Kyrian
A;UI-Frame-Kyrian-ExitButtonBorder;Borders and frames;SL;Kyrian exit border;33;32;3;Kyrian
A;AnimaChannel-Icon-Device-Kyrian-Border;Borders and frames;SL;Kyrian octagon border;52;53;3;Kyrian
A;UI-Frame-Kyrian-Portrait;Borders and frames;SL;Kyrian portrait frame;205;109;3;Kyrian
A;UI-Frame-Kyrian-PortraitWider;Borders and frames;SL;Kyrian portrait frame wide;390;207;3;Kyrian
A;CovenantChoice-Offering-Preview-Frame-Kyrian;Borders and frames;SL;Kyrian preview frame;414;432;3;Kyrian
A;housing-wood-frame;Borders and frames;MID;Large wood frame;448;320;3;Wood
A;itembelt-legendary-frame-highlight;Borders and frames;TWW;Legendary orange ring;72;72;3;Fire,Gold
A;talents-heroclass-ring-intro-locked;Borders and frames;TWW;Locked ring;192;192;3;Neutral
A;_Marine-NineSlice-EdgeTop;Borders and frames;BFA;Marine rope edge;256;30;3;Naval
A;_UI-Frame-Marine-TitleMiddle;Borders and frames;BFA;Marine title banner;128;85;3;Naval
A;UI-Frame-Marine-TitleLeft;Borders and frames;BFA;Marine title left;202;85;3;Naval
A;UI-Frame-Marine-TitleRight;Borders and frames;BFA;Marine title right;202;85;3;Naval
A;GarrMissionLocation-Maw-follower-socket-01;Borders and frames;SL;Maw stone socket;108;108;3;Maw,Stone
T;3636401;Borders and frames;SL;Maw tooltip border - edge;24;32;3;Maw,Metal;0.20312,0.29688,0,1
T;3636401;Borders and frames;SL;Maw tooltip border - corners;140;32;3;Maw,Metal;0.45312,1,0,1
A;_Mechagon-NineSlice-EdgeTop;Borders and frames;BFA;Mechagon edge;256;30;3;Tech
A;!Mechagon-NineSlice-EdgeLeft;Borders and frames;BFA;Mechagon frame piece;30;256;3;Tech
A;!Mechagon-NineSlice-EdgeRight;Borders and frames;BFA;Mechagon frame piece;30;256;3;Tech
A;Mechagon-NineSlice-Corner;Borders and frames;BFA;Mechagon frame piece;166;166;3;Tech
A;UI-Frame-Mechagon-PortraitDisable;Borders and frames;BFA;Mechagon portrait frame;205;109;3;Tech
A;_UI-Frame-Mechagon-TitleMiddle;Borders and frames;BFA;Mechagon title banner;128;85;3;Tech
A;UI-Frame-Mechagon-TitleLeft;Borders and frames;BFA;Mechagon title left;202;85;3;Tech
A;UI-Frame-Mechagon-TitleRight;Borders and frames;BFA;Mechagon title right;202;85;3;Tech
A;socket-meta-background;Borders and frames;BFA;Meta socket background;58;53;3;Metal
A;Metal-Bar;Borders and frames;SL;Metal bar frame;239;80;3;Metal
A;mountequipment-slot-corners;Borders and frames;BFA;Metal corner studs;134;134;3;Metal
A;UI-Frame-Metal-CornerTopLeft;Borders and frames;BFA;Metal corner top left;150;150;3;Metal
A;UI-Frame-Metal-CornerTopRight;Borders and frames;BFA;Metal corner top right;150;150;3;Metal
A;UI-Frame-TopCornerRight-HiRes;Borders and frames;BFA;Metal pipe corner;158;138;3;Metal
A;ItemUpgrade_SlotBorder;Borders and frames;DF;Metal slot border;70;72;3;Metal
A;Frame_Timer;Borders and frames;BFA;Metal timer frame;122;72;3;Metal
A;Upgrade-Frame-Metal;Borders and frames;SL;Metal upgrade frame;78;78;3;Metal
A;ui-frame-midnight-border-title-bg;Borders and frames;MID;Midnight title backing;281;84;3;Void
A;UI-HUD-Minimap-Frame;Borders and frames;DF;Minimap ring;438;460;3;Neutral
A;Mixedtrait-border;Borders and frames;LEG;Mixed trait ring;56;54;3;Void,Gold
A;Artifacts-Monk-KnowledgeRank;Borders and frames;LEG;Monk rank ring;57;56;3;Monk,Eastern
A;CovenantChoice-Offering-Ability-Ring-Necrolord;Borders and frames;SL;Necrolord ability ring;80;82;3;Necrolord,Metal
A;CovenantSanctum-Divider-Necrolord;Borders and frames;SL;Necrolord divider;24;585;3;Necrolord
A;_Necrolord-NineSlice-EdgeBottom;Borders and frames;SL;Necrolord edge;256;30;3;Necrolord
A;_Necrolord-NineSlice-EdgeTop;Borders and frames;SL;Necrolord edge;256;30;3;Necrolord
A;UI-Frame-Necrolord-ExitButtonBorder;Borders and frames;SL;Necrolord exit border;33;32;3;Necrolord
A;UI-Frame-Necrolords-Portrait;Borders and frames;SL;Necrolord portrait frame;205;109;3;Necrolord
A;UI-Frame-Necrolord-PortraitWider;Borders and frames;SL;Necrolord portrait frame wide;390;207;3;Necrolord
A;CovenantChoice-Offering-Preview-Frame-Necrolord;Borders and frames;SL;Necrolord preview frame;414;432;3;Necrolord
A;UI-Frame-Neutral-TitleLeft;Borders and frames;BFA;Neutral title left;202;85;3;Earth
A;UI-Frame-Neutral-TitleRight;Borders and frames;BFA;Neutral title right;202;85;3;Earth
A;!Neutral-NineSlice-EdgeLeft;Borders and frames;BFA;Neutral wood frame piece;30;256;3;Wood
A;!Neutral-NineSlice-EdgeRight;Borders and frames;BFA;Neutral wood frame piece;30;256;3;Wood
A;Neutral-NineSlice-Corner;Borders and frames;BFA;Neutral wood frame piece;166;166;3;Wood
A;CovenantChoice-Offering-Ability-Ring-NightFae;Borders and frames;SL;Night Fae ability ring;80;82;3;NightFae,Metal
A;CovenantSanctum-Divider-Nightfae;Borders and frames;SL;Night Fae divider;24;585;3;NightFae
A;_NightFae-NineSlice-EdgeBottom;Borders and frames;SL;Night Fae edge;256;30;3;NightFae
A;_NightFae-NineSlice-EdgeTop;Borders and frames;SL;Night Fae edge;256;30;3;NightFae
A;UI-Frame-NightFae-ExitButtonBorder;Borders and frames;SL;Night Fae exit border;33;32;3;NightFae
A;AnimaChannel-Icon-Device-Necrolord-Border;Borders and frames;SL;Night Fae octagon border;52;53;3;NightFae
A;UI-Frame-NightFae-Portrait;Borders and frames;SL;Night Fae portrait frame;205;109;3;NightFae
A;UI-Frame-NightFae-PortraitWider;Borders and frames;SL;Night Fae portrait frame wide;390;207;3;NightFae
A;CovenantChoice-Offering-Preview-Frame-NightFae;Borders and frames;SL;Night Fae preview frame;414;432;3;NightFae
A;UI-HUD-ActionBar-Interrupt-Mask-2x;Borders and frames;TWW;Notched square frame;128;128;3;Neutral
A;UI-HUD-ActionBar-Frame;Borders and frames;TWW;Octagon action frame;110;110;3;Metal
A;Soulbinds_Collection_Conduit_Border;Borders and frames;SL;Octagon conduit border;64;64;3;Soulbind
A;ConduitIconFrame;Borders and frames;SL;Octagon frame;64;64;3;Neutral
A;Soulbinds_Tree_Conduit_Background;Borders and frames;SL;Octagon socket;112;114;3;Soulbind,Metal
A;Soulbinds_Tree_Conduit_Background_Disabled;Borders and frames;SL;Octagon socket disabled;112;114;3;Soulbind,Metal
A;Azerite-Trait-Ring-Open;Borders and frames;BFA;Open teal ring;107;107;3;Azerite,Frost
A;loottoast-itemborder-orange;Borders and frames;WOD;Orange item square;58;58;3;Fire
T;2131913;Borders and frames;BFA;Orange ring;128;128;3;Fire
A;_Oribos-NineSlice-EdgeTop;Borders and frames;SL;Oribos edge;256;30;3;Oribos
A;_UI-Frame-Oribos-TitleMiddle;Borders and frames;SL;Oribos title banner;128;85;3;Oribos
T;4578753;Borders and frames;DF;Ornate line splat piece;256;256;3;Runic,Arcane
T;4578754;Borders and frames;DF;Ornate line splat piece;256;256;3;Runic,Arcane
T;4578755;Borders and frames;DF;Ornate line splat piece;128;128;3;Runic,Arcane
A;UI-HUD-ActionBar-Target-Mask-2x;Borders and frames;TWW;Ornate ring square frame;64;64;3;Neutral
A;Artifacts-Paladin-KnowledgeRank;Borders and frames;LEG;Paladin rank ring;57;56;3;Paladin,Holy
A;ui-stars-headerfill;Borders and frames;SL;Pink arc ring;182;220;3;Arcane
A;transmog-set-border-selected;Borders and frames;LEG;Pink tall card frame;150;206;3;Arcane
A;UI-HUD-UnitFrame-HighContrast-Player-PortraitOn;Borders and frames;TWW;Player frame;198;71;3;Gold
A;_plunderstorm-nineslice-edgetop;Borders and frames;TWW;Plunderstorm edge;256;30;3;Plunderstorm
A;UI-Frame-CypherChoice-PendingButtonFXMask;Borders and frames;DF;Pointed bar outline;253;39;3;Neutral
A;Soulbinds_Portrait_Border;Borders and frames;SL;Portrait border;252;324;3;Soulbind,Shadow
A;UI-Frame-Portrait;Borders and frames;BFA;Portrait ring;78;78;3;Metal
A;Artifacts-Priest-KnowledgeRank;Borders and frames;LEG;Priest rank ring;57;56;3;Priest,Holy
A;progenitor-extrabutton;Borders and frames;DF;Progenitor extra button frame;256;128;3;Progenitor,Titan
A;legionmission-portraitring-epicplus;Borders and frames;LEG;Purple portrait ring;68;61;3;Arcane
A;Darktrait-border-selected;Borders and frames;LEG;Purple ring;80;80;3;Void
A;transmog-gearSlot-transmogrified;Borders and frames;MID;Purple slot frame;59;59;3;Arcane
A;orderhalltalents-rankborder;Borders and frames;LEG;Rank border;33;22;3;ClassHall
A;orderhalltalents-rankborder-green;Borders and frames;LEG;Rank border;33;22;3;ClassHall
A;orderhalltalents-rankborder-yellow;Borders and frames;LEG;Rank border;33;22;3;ClassHall
A;recipetoast-bg;Borders and frames;LEG;Recipe toast;312;89;3;Leather,Gold
A;ui-web-headerfill;Borders and frames;SL;Red arc ring;182;220;3;Blood
A;socket-punchcard-red-closed;Borders and frames;BFA;Red punchcard socket;49;47;3;Tech
A;azsharawards-fallingglow;Borders and frames;BFA;Red ring;60;59;3;Blood
A;Relicforge-Bottomframe;Borders and frames;LEG;Relic forge edge;469;16;3;Shadow
A;Relicforge-Leftframe;Borders and frames;LEG;Relic forge edge;23;537;3;Shadow
A;Relicforge-Rightframe;Borders and frames;LEG;Relic forge edge;23;537;3;Shadow
A;Relicforge-Topframe;Borders and frames;LEG;Relic forge edge;469;16;3;Shadow
A;Relicforge-Slot-frame;Borders and frames;LEG;Relic forge slot frame;67;67;3;Gold,Metal
A;Relicforge-Slot-frame-Active;Borders and frames;LEG;Relic forge slot frame;67;67;3;Gold,Metal
T;1313680;Borders and frames;LEG;Relic icon frame;64;64;3;Artifact
A;shadowlands-landingpage-renownbutton-kyrian-down;Borders and frames;SL;Renown bar outline;482;126;3;Kyrian,Covenant
A;shadowlands-landingpage-renownbutton-necrolord-down;Borders and frames;SL;Renown bar outline;482;126;3;Necrolord,Covenant
A;shadowlands-landingpage-renownbutton-nightfae-down;Borders and frames;SL;Renown bar outline;482;126;3;NightFae,Covenant
A;shadowlands-landingpage-renownbutton-venthyr-down;Borders and frames;SL;Renown bar outline;482;126;3;Venthyr,Covenant
A;CovenantSanctum-Renown-Divider-Kyrian;Borders and frames;SL;Renown Divider Kyrian;716;26;3;Kyrian
A;CovenantSanctum-Renown-Divider-Necrolord;Borders and frames;SL;Renown Divider Necrolord;716;26;3;Necrolord
A;CovenantSanctum-Renown-Divider-Nightfae;Borders and frames;SL;Renown Divider Nightfae;716;26;3;NightFae
A;CovenantSanctum-Renown-Divider-Venthyr;Borders and frames;SL;Renown Divider Venthyr;716;26;3;Venthyr
A;CovenantSanctum-Renown-Hexagon-Border-Disabled;Borders and frames;SL;Renown Hexagon Border Disabled;55;65;3;Shadowlands
A;CovenantSanctum-Renown-Hexagon-Border-Kyrian;Borders and frames;SL;Renown Hexagon Border Kyrian;55;65;3;Kyrian
A;CovenantSanctum-Renown-Hexagon-Border-Necrolord;Borders and frames;SL;Renown Hexagon Border Necrolord;55;65;3;Necrolord
A;CovenantSanctum-Renown-Hexagon-Border-Nightfae;Borders and frames;SL;Renown Hexagon Border Nightfae;55;65;3;NightFae
A;covenantsanctum-renown-hexagon-border-standard;Borders and frames;SL;renown hexagon border standard;55;65;3;Shadowlands
A;CovenantSanctum-Renown-Hexagon-Border-Venthyr;Borders and frames;SL;Renown Hexagon Border Venthyr;55;65;3;Venthyr
A;CovenantSanctum-Renown-Hexagon-Next-Border-Kyrian;Borders and frames;SL;Renown Hexagon Next Border Kyrian;55;65;3;Kyrian
A;CovenantSanctum-Renown-Hexagon-Next-Border-Necrolord;Borders and frames;SL;Renown Hexagon Next Border Necrolord;55;65;3;Necrolord
A;CovenantSanctum-Renown-Hexagon-Next-Border-Nightfae;Borders and frames;SL;Renown Hexagon Next Border Nightfae;55;65;3;NightFae
A;covenantsanctum-renown-hexagon-next-border-standard;Borders and frames;SL;renown hexagon next border standard;55;65;3;Shadowlands
A;CovenantSanctum-Renown-Hexagon-Next-Border-Venthyr;Borders and frames;SL;Renown Hexagon Next Border Venthyr;55;65;3;Venthyr
A;CovenantSanctum-Renown-Icon-Border-Disabled;Borders and frames;SL;Renown Icon Border Disabled;55;55;3;Shadowlands
A;CovenantSanctum-Renown-Icon-Border-Kyrian;Borders and frames;SL;Renown Icon Border Kyrian;55;65;3;Kyrian
A;CovenantSanctum-Renown-Icon-Border-Necrolord;Borders and frames;SL;Renown Icon Border Necrolord;55;65;3;Necrolord
A;CovenantSanctum-Renown-Icon-Border-Nightfae;Borders and frames;SL;Renown Icon Border Nightfae;55;65;3;NightFae
A;CovenantSanctum-Renown-Icon-Border-Venthyr;Borders and frames;SL;Renown Icon Border Venthyr;55;65;3;Venthyr
A;CovenantSanctum-Renown-Next-Border-Kyrian;Borders and frames;SL;Renown Next Border Kyrian;55;65;3;Kyrian
A;CovenantSanctum-Renown-Next-Border-Necrolord;Borders and frames;SL;Renown Next Border Necrolord;55;65;3;Necrolord
A;CovenantSanctum-Renown-Next-Border-Nightfae;Borders and frames;SL;Renown Next Border Nightfae;55;65;3;NightFae
A;covenantsanctum-renown-next-border-standard;Borders and frames;SL;renown next border standard;55;65;3;Shadowlands
A;CovenantSanctum-Renown-Next-Border-Venthyr;Borders and frames;SL;Renown Next Border Venthyr;55;65;3;Venthyr
A;UI-Journeys-renown-radial-bar;Borders and frames;SL;Renown radial frame;96;96;3;Metal
A;plunderstorm-glues-nametag-renown;Borders and frames;SL;Renown ring;42;42;3;Plunderstorm
A;CovenantSanctum-Renown-Special-Border-Kyrian;Borders and frames;SL;Renown Special Border Kyrian;55;65;3;Kyrian
A;CovenantSanctum-Renown-Special-Border-Necrolord;Borders and frames;SL;Renown Special Border Necrolord;55;65;3;Necrolord
A;CovenantSanctum-Renown-Special-Border-Nightfae;Borders and frames;SL;Renown Special Border Nightfae;55;65;3;NightFae
A;CovenantSanctum-Renown-Special-Border-Venthyr;Borders and frames;SL;Renown Special Border Venthyr;55;65;3;Venthyr
A;CovenantSanctum-Renown-Special-Disabled-Border-Kyrian;Borders and frames;SL;Renown Special Disabled Border Kyrian;55;65;3;Kyrian
A;CovenantSanctum-Renown-Special-Disabled-Border-Necrolord;Borders and frames;SL;Renown Special Disabled Border Necrolord;55;65;3;Necrolord
A;CovenantSanctum-Renown-Special-Disabled-Border-Nightfae;Borders and frames;SL;Renown Special Disabled Border Nightfae;55;65;3;NightFae
A;CovenantSanctum-Renown-Special-Disabled-Border-Venthyr;Borders and frames;SL;Renown Special Disabled Border Venthyr;55;65;3;Venthyr
A;CovenantSanctum-Renown-Special-Next-Border-Kyrian;Borders and frames;SL;Renown Special Next Border Kyrian;55;65;3;Kyrian
A;CovenantSanctum-Renown-Special-Next-Border-Necrolord;Borders and frames;SL;Renown Special Next Border Necrolord;55;65;3;Necrolord
A;CovenantSanctum-Renown-Special-Next-Border-Nightfae;Borders and frames;SL;Renown Special Next Border Nightfae;55;65;3;NightFae
A;CovenantSanctum-Renown-Special-Next-Border-Venthyr;Borders and frames;SL;Renown Special Next Border Venthyr;55;65;3;Venthyr
A;CovenantSanctum-Renown-Title-Divider-Kyrian;Borders and frames;SL;Renown Title Divider Kyrian;625;10;3;Kyrian
A;CovenantSanctum-Renown-Title-Divider-Necrolord;Borders and frames;SL;Renown Title Divider Necrolord;625;10;3;Necrolord
A;CovenantSanctum-Renown-Title-Divider-Nightfae;Borders and frames;SL;Renown Title Divider Nightfae;625;10;3;NightFae
A;CovenantSanctum-Renown-Title-Divider-Venthyr;Borders and frames;SL;Renown Title Divider Venthyr;625;10;3;Venthyr
A;Artifacts-Rogue-KnowledgeRank;Borders and frames;LEG;Rogue rank ring;57;56;3;Rogue,Shadow
A;runecarving-frame-item-legendary;Borders and frames;SL;Runecarving slot frame;155;49;3;Shadowlands,Runic
A;runecarving-icon-center-empty;Borders and frames;SL;Runecarving slot frame;88;88;3;Shadowlands,Runic
A;runecarving-icon-center-empty-error;Borders and frames;SL;Runecarving slot frame;88;88;3;Shadowlands,Runic
A;runecarving-icon-center-pressed;Borders and frames;SL;Runecarving slot frame;88;88;3;Shadowlands,Runic
A;runecarving-icon-center-selected;Borders and frames;SL;Runecarving slot frame;88;88;3;Shadowlands,Runic
A;runecarving-icon-center-selected-error;Borders and frames;SL;Runecarving slot frame;88;88;3;Shadowlands,Runic
A;runecarving-icon-power-empty;Borders and frames;SL;Runecarving slot frame;78;78;3;Shadowlands,Runic
A;runecarving-icon-power-empty-error;Borders and frames;SL;Runecarving slot frame;78;78;3;Shadowlands,Runic
A;runecarving-icon-power-pressed;Borders and frames;SL;Runecarving slot frame;78;78;3;Shadowlands,Runic
A;runecarving-icon-power-selected;Borders and frames;SL;Runecarving slot frame;78;78;3;Shadowlands,Runic
A;runecarving-icon-reagent-border;Borders and frames;SL;Runecarving slot frame;48;49;3;Shadowlands,Runic
A;runecarving-icon-reagent-empty;Borders and frames;SL;Runecarving slot frame;49;50;3;Shadowlands,Runic
A;runecarving-icon-reagent-empty-error;Borders and frames;SL;Runecarving slot frame;49;50;3;Shadowlands,Runic
A;runecarving-icon-reagent-pressed;Borders and frames;SL;Runecarving slot frame;49;50;3;Shadowlands,Runic
A;runecarving-icon-reagent-selected;Borders and frames;SL;Runecarving slot frame;48;49;3;Shadowlands,Runic
A;runecarving-icon-reagent-selectedother;Borders and frames;SL;Runecarving slot frame;48;49;3;Shadowlands,Runic
A;runecarving-menu-power-border;Borders and frames;SL;Runecarving slot frame;72;72;3;Shadowlands,Runic
A;runecarving-menu-power-selected;Borders and frames;SL;Runecarving slot frame;72;72;3;Shadowlands,Runic
A;runecarving-menu-reagent-selected;Borders and frames;SL;Runecarving slot frame;48;49;3;Shadowlands,Runic
A;runecarving-upgrade-icon-center-empty;Borders and frames;SL;Runecarving slot frame;88;88;3;Shadowlands,Runic
A;runecarving-upgrade-icon-center-pressed;Borders and frames;SL;Runecarving slot frame;88;88;3;Shadowlands,Runic
A;runecarving-upgrade-icon-slot-empty;Borders and frames;SL;Runecarving slot frame;74;74;3;Shadowlands,Runic
A;runecarving-upgrade-icon-slot-pressed;Borders and frames;SL;Runecarving slot frame;74;74;3;Shadowlands,Runic
A;thewarwithin-scenario-frame;Borders and frames;MID;Scenario frame;249;76;3;Earth
T;875213;Borders and frames;WOD;Segmented ring frame;128;128;3;Neutral
A;RecruitAFriend_ClaimPane_SepiaRing;Borders and frames;SL;Sepia ring;64;64;3;Metal
A;Artifacts-PriestShadow-KnowledgeRank;Borders and frames;LEG;Shadow Priest rank ring;57;56;3;Priest,Shadow,Void
A;Artifacts-Shaman-KnowledgeRank;Borders and frames;LEG;Shaman rank ring;57;56;3;Shaman,Water,Earth
A;communities-guildbanner-border;Borders and frames;BFA;Shield outline;74;69;3;Neutral
A;bag-reagent-border;Borders and frames;DF;Silver bag ring;61;61;3;Metal
A;adventures-mission-frame-medium;Borders and frames;WOD;Silver coin frame;80;80;3;Metal
A;CovenantChoice-Celebration-Content-Ring;Borders and frames;SL;Silver content ring;128;128;3;Metal
A;Adventurers-Followers-Frame;Borders and frames;WOD;Silver follower ring;94;96;3;Metal
A;heartofazeroth-slot-minor-ring;Borders and frames;BFA;Silver gem ring;80;80;3;Metal
A;auctionhouse-itemicon-border-color;Borders and frames;SL;Silver item ring;136;136;3;Metal
A;loottoast-itemborder-white;Borders and frames;WOD;Silver item square;58;58;3;Metal
A;Professions-ChoiceReagent-Frame;Borders and frames;DF;Silver reagent frame;100;100;3;Metal
A;Adventure-Mission-Silver-Ring;Borders and frames;WOD;Silver ring;67;68;3;Metal
A;dragonflight-landingbutton-circlehighlight;Borders and frames;DF;Silver ring;100;100;3;Metal
T;6310331;Borders and frames;MID;Silver ring;512;512;3;Neutral
A;queensconservatory-seedborder;Borders and frames;WOD;Silver seed ring;79;79;3;Metal
A;MainPet-Frame;Borders and frames;WOD;Silver square frame;110;109;3;Metal
T;6217139;Borders and frames;MID;Sketch ring;512;512;3;Neutral
T;6981678;Borders and frames;MID;Sketchy white ring;512;512;3;Neutral
A;transmog-frame;Borders and frames;LEG;Small bronze frame;58;57;3;Earth
A;spec-sampleabilityring;Borders and frames;DF;Small dark ring;62;60;3;Neutral
A;UI-Achievement-Guild-IconFrame-Small;Borders and frames;SL;Small gold icon frame;44;42;3;Gold
A;ui-frame-portraitmetal-cornertopleftsmall;Borders and frames;BFA;Small gold portrait ring;150;150;3;Gold
A;Adventures-Ring-Gold;Borders and frames;WOD;Small gold ring;40;40;3;Gold
A;spellbook-rotationhelper-iconframe;Borders and frames;TWW;Small gold square frame;66;66;3;Gold
A;Artifacts-PerkRing-Small;Borders and frames;LEG;Small perk ring;60;60;3;Gold
A;shadowlands-landingpage-soulbindsbutton-down;Borders and frames;SL;Soulbind button outline;482;126;3;Covenant
A;CovenantChoice-Offering-Soulbinds-Frame;Borders and frames;SL;Soulbind card frame;90;114;3;Metal
T;3538754;Borders and frames;SL;Soulbind link line;32;128;3;Soulbind,Venthyr
T;3538757;Borders and frames;SL;Soulbind link line;32;128;3;Soulbind,Venthyr
T;3538761;Borders and frames;SL;Soulbind link line;32;256;3;Soulbind,Venthyr
A;Soulbinds_Collection_SpecBorder_Primary;Borders and frames;SL;Spec border;48;48;3;Soulbind
A;Soulbinds_Collection_SpecBorder_Secondary;Borders and frames;SL;Spec border;48;48;3;Soulbind
A;Soulbinds_Collection_SpecBorder_Tertiary;Borders and frames;SL;Spec border;48;48;3;Soulbind
A;orderhalltalents-spellborder;Borders and frames;LEG;Spell border;50;50;3;ClassHall
A;orderhalltalents-spellborder-green;Borders and frames;LEG;Spell border;50;50;3;ClassHall
A;orderhalltalents-spellborder-yellow;Borders and frames;LEG;Spell border;50;50;3;ClassHall
A;orderhalltalents-spellborder-large;Borders and frames;LEG;Spell border large;70;70;3;ClassHall,Metal
A;Spinner_Ring;Borders and frames;TWW;Spinner ring;142;142;3;Gold
A;_StoneFrameTile-Top;Borders and frames;LEG;Stone frame edge;512;28;3;Stone
A;ZoneAbility-Generic-IconBorder;Borders and frames;WOD;Stone icon border;63;65;3;Earth
A;UI-MoneyFrame-Large;Borders and frames;BFA;Stone money frame;172;120;3;Metal
A;orderhalltalents-choice-talent-middle;Borders and frames;LEG;Talent frame;56;60;3;ClassHall
A;orderhalltalents-choice-talent-side;Borders and frames;LEG;Talent frame;61;60;3;ClassHall
A;orderhalltalents-choice-track;Borders and frames;LEG;Talent track;60;60;3;ClassHall
A;orderhalltalents-choice-track-on;Borders and frames;LEG;Talent track;60;60;3;ClassHall
A;UI-Frame-CypherChoice-FX-LineMask;Borders and frames;DF;Tall hexagon outline;512;512;3;Neutral
A;UI-HUD-UnitFrame-HighContrast-Target-PortraitOn;Borders and frames;TWW;Target frame;192;67;3;Gold
A;UI-Dream-Headerfill;Borders and frames;DF;Teal arc ring;182;220;3;Nature,Dream
A;auctionhouse-itemicon-border-account;Borders and frames;SL;Teal item ring;136;136;3;Frost
A;charactercreate-ring-alliance;Borders and frames;LEG;Thin blue ring;278;280;3;Arcane
T;4696796;Borders and frames;DF;Thin circle;512;512;3;Neutral
A;Radial_Wheel_BarBG_CoolDown;Borders and frames;TWW;Thin dark ring;290;290;3;Neutral
A;ui-frame-genericplayerchoice-cardframe;Borders and frames;DF;Thin gold card frame;286;578;3;Gold
A;evergreen-weeklyrewards-frame;Borders and frames;TWW;Thin gold frame;1175;662;3;Gold
A;!partypose-scoreboard-NineSlice-EdgeLeft;Borders and frames;BFA;Thin metal frame piece;11;148;3;Metal
A;!partypose-scoreboard-NineSlice-EdgeRight;Borders and frames;BFA;Thin metal frame piece;11;148;3;Metal
A;partypose-scoreboard-NineSlice-CornerBottomLeft;Borders and frames;BFA;Thin metal frame piece;201;201;3;Metal
A;partypose-scoreboard-NineSlice-CornerBottomRight;Borders and frames;BFA;Thin metal frame piece;200;201;3;Metal
A;partypose-scoreboard-NineSlice-CornerTopLeft;Borders and frames;BFA;Thin metal frame piece;201;200;3;Metal
A;partypose-scoreboard-NineSlice-CornerTopRight;Borders and frames;BFA;Thin metal frame piece;200;200;3;Metal
T;894223;Borders and frames;WOD;Thin molten ring;512;512;3;Fire
T;2037596;Borders and frames;BFA;Thin white circle;256;256;3;Neutral
T;953564;Borders and frames;WOD;Thin yellow ring;512;512;3;Holy
A;spec-thumbnailborder-off;Borders and frames;DF;Thumbnail border;322;202;3;Neutral
A;orderhalltalents-timer-bg;Borders and frames;LEG;Timer ring;64;64;3;ClassHall
A;jailerstower-animapowerlist-powerborder;Borders and frames;SL;Torghast power ring;51;51;3;Maw
A;jailerstower-animapowerlist-powerborder-blue;Borders and frames;SL;Torghast power ring;40;40;3;Maw
A;jailerstower-animapowerlist-powerborder-green;Borders and frames;SL;Torghast power ring;40;40;3;Maw
A;jailerstower-animapowerlist-powerborder-purple;Borders and frames;SL;Torghast power ring;40;40;3;Maw
A;jailerstower-animapowerlist-powerborder-white;Borders and frames;SL;Torghast power ring;40;40;3;Maw
A;UI-HUD-UnitFrame-TotemFrame;Borders and frames;DF;Totem ring frame;30;30;3;Shaman,Gold
A;Soulbinds_Tree_Connector_Diagonal_Close;Borders and frames;SL;Tree connector;128;128;3;Soulbind,Venthyr
A;Soulbinds_Tree_Connector_Diagonal_Close_Mask;Borders and frames;SL;Tree connector;128;128;3;Soulbind,Venthyr
A;Soulbinds_Tree_Connector_Diagonal_Far;Borders and frames;SL;Tree connector;128;256;3;Soulbind,Venthyr
A;Soulbinds_Tree_Connector_Diagonal_Far_Mask;Borders and frames;SL;Tree connector;128;256;3;Soulbind,Venthyr
A;Soulbinds_Tree_Connector_Vertical;Borders and frames;SL;Tree connector;128;128;3;Soulbind,Venthyr
A;Soulbinds_Tree_Connector_Vertical_Mask;Borders and frames;SL;Tree connector;128;128;3;Soulbind,Venthyr
A;Trinket-Frame;Borders and frames;SL;Trinket ring;65;65;3;Metal
A;CovenantSanctum-Upgrade-Border-Available;Borders and frames;SL;Upgrade Border Available;257;56;3;Shadowlands
A;CovenantSanctum-Upgrade-Border-Kyrian;Borders and frames;SL;Upgrade Border Kyrian;257;56;3;Kyrian
A;CovenantSanctum-Upgrade-Border-Necrolord;Borders and frames;SL;Upgrade Border Necrolord;257;56;3;Necrolord
A;CovenantSanctum-Upgrade-Border-Nightfae;Borders and frames;SL;Upgrade Border Nightfae;257;56;3;NightFae
A;CovenantSanctum-Upgrade-Border-Venthyr;Borders and frames;SL;Upgrade Border Venthyr;257;56;3;Venthyr
A;CovenantSanctum-Upgrade-Icon-Border-Disabled;Borders and frames;SL;Upgrade Icon Border Disabled;47;47;3;Shadowlands
A;CovenantSanctum-Upgrade-Icon-Border-Kyrian;Borders and frames;SL;Upgrade Icon Border Kyrian;47;47;3;Kyrian
A;CovenantSanctum-Upgrade-Icon-Border-Necrolord;Borders and frames;SL;Upgrade Icon Border Necrolord;47;47;3;Necrolord
A;CovenantSanctum-Upgrade-Icon-Border-Nightfae;Borders and frames;SL;Upgrade Icon Border Nightfae;47;47;3;NightFae
A;CovenantSanctum-Upgrade-Icon-Border-Venthyr;Borders and frames;SL;Upgrade Icon Border Venthyr;47;47;3;Venthyr
A;CovenantChoice-Offering-Ability-Ring-Venthyr;Borders and frames;SL;Venthyr ability ring;80;82;3;Venthyr,Gold
A;CovenantSanctum-Divider-Venthyr;Borders and frames;SL;Venthyr divider;24;585;3;Venthyr
A;_Venthyr-NineSlice-EdgeBottom;Borders and frames;SL;Venthyr edge;256;30;3;Venthyr
A;_Venthyr-NineSlice-EdgeTop;Borders and frames;SL;Venthyr edge;256;30;3;Venthyr
A;!Venthyr-NineSlice-EdgeLeft;Borders and frames;SL;Venthyr edge left;30;256;3;Venthyr,Spooky
A;!Venthyr-NineSlice-EdgeRight;Borders and frames;SL;Venthyr edge right;30;256;3;Venthyr,Spooky
A;UI-Frame-Venthyr-ExitButtonBorder;Borders and frames;SL;Venthyr exit border;33;32;3;Venthyr
T;3853106;Borders and frames;SL;Venthyr extra button frame;256;128;3;Venthyr
A;AnimaChannel-Icon-Device-Venthyr-Border;Borders and frames;SL;Venthyr octagon border;52;53;3;Venthyr
A;UI-Frame-Venthyr-Portrait;Borders and frames;SL;Venthyr portrait frame;205;109;3;Venthyr
A;UI-Frame-Venthyr-PortraitWider;Borders and frames;SL;Venthyr portrait frame wide;390;207;3;Venthyr
A;CovenantChoice-Offering-Preview-Frame-Venthyr;Borders and frames;SL;Venthyr preview frame;414;432;3;Venthyr
A;ui-frame-thewarwithin-border-small;Borders and frames;TWW;War Within bronze border small;352;352;3;Earth,Earthen
A;_ui-frame-thewarwithin-titlemiddle;Borders and frames;TWW;War Within title banner;128;85;3;Earthen
A;Artifacts-Warlock-KnowledgeRank;Borders and frames;LEG;Warlock rank ring;57;56;3;Warlock,Fel,Shadow
A;Artifacts-Warrior-KnowledgeRank;Borders and frames;LEG;Warrior rank ring;57;56;3;Warrior,Earth
A;Portrait-frame-color;Borders and frames;SL;White portrait ring;79;79;3;Neutral
T;1023513;Borders and frames;WOD;White rim orb ring;256;256;3;Neutral;;ADD
A;UI-Frame-CypherChoice-Portrait-border;Borders and frames;DF;White ring;178;180;3;Neutral
T;1305020;Borders and frames;LEG;White shield frame;256;256;3;Neutral
A;_Achievement-Wood-NineSlice-EdgeTop;Borders and frames;DF;Wood achievement edge;64;64;3;Wood
A;housing-dashboard-filigree-wood-small-BL;Borders and frames;MID;Wood filigree corner bottom left;23;23;3;Wood,Housing
A;housing-dashboard-filigree-wood-small-BR;Borders and frames;MID;Wood filigree corner bottom right;23;23;3;Wood,Housing
A;housing-dashboard-filigree-wood-small-TL;Borders and frames;MID;Wood filigree corner top left;23;23;3;Wood,Housing
A;housing-dashboard-filigree-wood-small-TR;Borders and frames;MID;Wood filigree corner top right;23;23;3;Wood,Housing
A;housing-item-wood-frame_64;Borders and frames;MID;Wood square frame;64;64;3;Wood
A;socket-yellow-closed;Borders and frames;BFA;Yellow socket corners;52;54;3;Gold
A;Soulbinds_BackgroundFX_GridBurst;Glows and sparks;SL;Blue glow ring;1024;1024;1;Arcane,Soulbind
A;Artifacts-PerkRing-MainProc-Glow;Glows and sparks;LEG;Eclipse glow;120;120;1;Void,Shadow;;ADD
A;Soulbinds_Tree_ActivateFX_Diamond;Glows and sparks;SL;Glowing rune diamond;389;380;1;Arcane,Soulbind,Crystal
A;Soulbinds_Portrait_Active;Glows and sparks;SL;Glowing rune diamond small;108;106;1;Arcane,Soulbind,Crystal
A;Mage-ArcaneCharge-Spark;Glows and sparks;LEG;Arcane charge spark;57;72;2;Arcane;;ADD
A;Relic-Arcane-TraitGlow;Glows and sparks;LEG;Arcane relic ring glow;120;120;2;Arcane,Artifact
A;lemixArtifact-node-circle-glw-FX;Glows and sparks;LEG;Artifact node circle glw FX;100;100;2;Artifact,Metal
A;lemixArtifact-node-FX;Glows and sparks;LEG;Artifact node FX;96;93;2;Artifact,Metal
A;lemixArtifact-node-FX-2;Glows and sparks;LEG;Artifact node FX 2;85;85;2;Artifact,Metal
A;lemixArtifact-node-inifinite-FX;Glows and sparks;LEG;Artifact node inifinite FX;168;162;2;Artifact,Metal
T;6383306;Glows and sparks;MID;Astral flare;128;128;2;Celestial,Arcane
A;Relic-Blood-TraitGlow;Glows and sparks;LEG;Blood relic ring glow;120;120;2;Blood,Artifact
T;877385;Glows and sparks;WOD;Blue aura ring;256;256;2;Arcane
A;ChallengeMode-Runes-CircleGlow;Glows and sparks;LEG;Blue circle glow;96;96;2;Arcane,Frost
T;797482;Glows and sparks;WOD;Blue crackle orb;256;256;2;Lightning,Void
A;Azerite-TitanBG-Glow-Rank2;Glows and sparks;BFA;Blue double ring glow;480;480;2;Azerite,Frost
A;oribos-weeklyrewards-orb-dialog;Glows and sparks;SL;Blue energy orb;140;120;2;Arcane,Frost
A;jailerstower-scorebar-backgroundglow-full;Glows and sparks;SL;Blue flame bar glow;265;80;2;Frost,Maw
T;7353531;Glows and sparks;MID;Blue flame fringe;256;256;2;Frost,Spirit
T;3525416;Glows and sparks;SL;Blue flower glow;512;512;2;NightFae
A;ShipMission-RedGlowRing;Glows and sparks;WOD;Blue glow ring;88;88;2;Arcane,Water
A;heartofazeroth-slot-minor-glow;Glows and sparks;BFA;Blue glow ring;158;157;2;Arcane
T;1543823;Glows and sparks;LEG;Blue lifebloom ring;256;256;2;Nature,Arcane
A;Soulbinds_BackgroundFX_Sheen;Glows and sparks;SL;Blue nebula sheen;1735;876;2;Arcane,Soulbind
A;heartofazeroth-animation-ring;Glows and sparks;SL;Blue ring glow large;511;476;2;Frost,Arcane;;ADD
A;PowerSwirlAnimation-SpinningGlowys-Soulbinds;Glows and sparks;SL;Blue spinning arcs;70;70;2;Frost
T;3459226;Glows and sparks;SL;Blue star burst;256;256;2;Arcane,Frost
A;GarrisonFX_BlueFlare;Glows and sparks;WOD;Blue star flare;128;128;2;Frost,Arcane;;ADD
T;7139317;Glows and sparks;SL;Blue star flare;128;128;2;Arcane,Frost
T;3570790;Glows and sparks;SL;Blue star spark;256;256;2;NightFae
A;PowerSwirlAnimation-StarBurst-Soulbinds;Glows and sparks;SL;Blue starburst;133;133;2;Frost,Arcane
T;897046;Glows and sparks;WOD;Blue white shockwave ring;128;128;2;Frost,Arcane
T;1560380;Glows and sparks;LEG;Bright lifebloom;256;256;2;Nature,Holy
T;6870585;Glows and sparks;MID;Bright white ring;512;512;2;Holy,Neutral
T;1452782;Glows and sparks;LEG;Bright wispy ring;256;256;2;Neutral
T;5424066;Glows and sparks;TWW;Broken light ray;457;92;3;Holy;0.05859,0.95117,0.03516,0.21484
T;852935;Glows and sparks;WOD;Corruption energy blob;128;64;2;Arcane,Void
T;1388007;Glows and sparks;LEG;Cyan corruption spin;128;128;2;Arcane
T;1954277;Glows and sparks;BFA;Cyan flame fringe;128;128;2;Frost,Arcane
A;Azerite-Trait-RingGlow;Glows and sparks;BFA;Cyan ring glow;135;135;2;Frost,Arcane
T;1729220;Glows and sparks;BFA;Cyan star flare;128;128;2;Frost
T;4334643;Glows and sparks;DF;Cyan star flare;256;256;2;Arcane,Frost
A;eyeofthejailer-state4-centereffect3;Glows and sparks;SL;Cyan star spark;120;120;2;Frost,Arcane
T;4715189;Glows and sparks;DF;Ember orb glow;512;512;2;Fire,Void
A;Relic-Fel-TraitGlow;Glows and sparks;LEG;Fel relic ring glow;120;120;2;Fel,Artifact
T;7930871;Glows and sparks;MID;Fel star flare;256;256;2;Fel
T;5531044;Glows and sparks;TWW;Fiery gold ring;1024;1024;2;Holy,Fire
T;4730332;Glows and sparks;DF;Fire orb glow;128;128;2;Fire
A;Relic-Fire-TraitGlow;Glows and sparks;LEG;Fire relic ring glow;120;120;2;Fire,Artifact
A;Artifacts-Anim-Glowies;Glows and sparks;LEG;Floating embers;338;338;2;Fire;;ADD
A;Relic-Frost-TraitGlow;Glows and sparks;LEG;Frost relic ring glow;120;120;2;Frost,Artifact
T;7034755;Glows and sparks;MID;Frost starburst;2048;2048;2;Frost
T;794546;Glows and sparks;WOD;Galactic swirl;128;128;2;Celestial
A;ChallengeMode-Runes-BL-Glow;Glows and sparks;LEG;Glowing blue rune;78;78;2;Arcane,Runic
A;ChallengeMode-Runes-BR-Glow;Glows and sparks;LEG;Glowing blue rune;78;78;2;Arcane,Runic
A;ChallengeMode-Runes-L-Glow;Glows and sparks;LEG;Glowing blue rune;78;78;2;Arcane,Runic
A;ChallengeMode-Runes-R-Glow;Glows and sparks;LEG;Glowing blue rune;78;78;2;Arcane,Runic
A;ChallengeMode-Runes-T-Glow;Glows and sparks;LEG;Glowing blue rune;78;78;2;Arcane,Runic
A;worldquest-questmarker-dragon-glow;Glows and sparks;LEG;Glowing dragon marker;96;96;2;Dragon,Gold
A;greatVault-frame-gleam;Glows and sparks;TWW;Glowing gold octagon;99;99;2;Gold,Holy
A;spellbook-item-unassigned-glow;Glows and sparks;TWW;Glowing icon frame;127;127;2;Gold,Holy
A;Soulbinds_Tree_Conduit_Ring_Glow;Glows and sparks;SL;Glowing octagon ring;120;120;2;Frost,Soulbind
A;wowlabs_minimapvoid-ring-single;Glows and sparks;TWW;Glowing white ring;1000;1000;2;Neutral,Frost
T;6043563;Glows and sparks;MID;Glowing white ring;512;512;2;Neutral
T;4620777;Glows and sparks;DF;Gold arch glow;64;128;2;Holy,Gold;;ADD
A;timerunning-redbutton-glow;Glows and sparks;TWW;Gold cloudy orb;278;278;2;Gold
A;heartofazeroth-infinite-unlearned;Glows and sparks;BFA;Gold diamond glow;200;200;2;Azerite,Holy;;ADD
A;SpecDial_TitanLineGlow;Glows and sparks;DF;Gold double ring glow;289;290;2;Gold,Titan,Holy
T;7307330;Glows and sparks;MID;Gold four-point star;256;256;2;Holy
A;titleprestige-glowcover;Glows and sparks;LEG;Gold glow ring;216;216;2;Gold,Holy
A;timerunning-infographic-logo-FX;Glows and sparks;TWW;Gold lens flare;541;312;2;Gold,Holy
T;5927981;Glows and sparks;TWW;Gold light circle;512;512;2;Gold,Holy
A;timerunning-dialog-frameglow;Glows and sparks;TWW;Gold orb glow;357;357;2;Gold,Holy
T;1695105;Glows and sparks;BFA;Gold ringed sun;512;512;2;Gold,Holy
T;1503328;Glows and sparks;LEG;Gold ripple rings;128;128;2;Holy,Gold
A;GearEnchantFX_CharUI_DarkGold;Glows and sparks;TWW;Gold smoke orb;414;415;2;Gold
A;Artifacts-Anim-Sparks;Glows and sparks;LEG;Gold spark burst;680;680;2;Gold;;ADD
A;GarrMission_CurrentEncounter-SpikeyGlow;Glows and sparks;WOD;Gold spiky ring glow;152;120;2;Holy,Gold
A;PowerSwirlAnimation-SpinningGlowys;Glows and sparks;SL;Gold spinning arcs;70;70;2;Holy
T;4393219;Glows and sparks;DF;Gold star flare;256;256;2;Gold,Holy
T;5550676;Glows and sparks;TWW;Gold star sparkle;256;256;2;Holy,Gold
T;1232358;Glows and sparks;LEG;Gold swirl;128;128;2;Holy,Gold
A;greatVault-FX-gold1;Glows and sparks;MID;Gold swirl arcs;113;106;2;Gold
A;evergreen-weeklyrewards-reward-unlocked-fx-swirl;Glows and sparks;TWW;Gold swirl ring;175;161;2;Gold
T;1305022;Glows and sparks;LEG;Golden dome;512;512;2;Holy,Gold
T;4629305;Glows and sparks;DF;Golden light column;512;512;2;Holy
A;Artifacts-Anim-Orb;Glows and sparks;LEG;Golden light orb;256;256;2;Holy
T;5355162;Glows and sparks;TWW;Golden light rays;128;128;2;Holy
T;5912346;Glows and sparks;TWW;Golden rays (still);120;621;2;Gold;0.02148,0.13867,0.02441,0.63086
A;ArtifactsFX-StarBurst;Glows and sparks;LEG;Golden starburst;133;133;2;Holy
A;BonusChest-Burst-Uncommon;Glows and sparks;WOD;Golden starburst;156;133;2;Holy;;ADD
A;titleprestige-starglow;Glows and sparks;LEG;Golden sun burst ring;355;359;2;Holy,Gold
A;BossBanner-RedFlash;Glows and sparks;WOD;Golden sun flash;92;92;2;Holy,Fire;;ADD
A;orderhalltalents-done-glow;Glows and sparks;LEG;Golden sun ring;146;146;2;Holy,Gold
T;1583021;Glows and sparks;LEG;Green glass orb;256;256;2;Nature,Fel
T;3556467;Glows and sparks;SL;Green glow ring;256;256;2;Necrolord
A;timerunning-infographic-logo-fx-legion;Glows and sparks;LEG;Green lens flare;541;312;2;Fel,Nature
A;Soulbinds_Tree_Conduit_Ring_PendingAnimation_Glow;Glows and sparks;SL;Green octagon glow;124;126;2;Nature,Soulbind,Fel
A;MissionFX-SparkLines;Glows and sparks;WOD;Green spark lines;120;120;2;Fel;;ADD
A;Relic-Holy-TraitGlow;Glows and sparks;LEG;Holy relic ring glow;120;120;2;Holy,Artifact
A;Soulbinds_Tree_Ring_Glow;Glows and sparks;SL;Ice blue glow ring;120;120;2;Frost,Arcane,Soulbind
A;CovenantSanctum-Icon-Glow-Kyrian;Glows and sparks;SL;Icon Glow Kyrian;128;128;2;Kyrian
A;CovenantSanctum-Icon-Glow-Necrolord;Glows and sparks;SL;Icon Glow Necrolord;128;128;2;Necrolord
A;CovenantSanctum-Icon-Glow-Nightfae;Glows and sparks;SL;Icon Glow Nightfae;128;128;2;NightFae
A;CovenantSanctum-Icon-Glow-Venthyr;Glows and sparks;SL;Icon Glow Venthyr;128;128;2;Venthyr
T;3389520;Glows and sparks;SL;Iridescent orb;512;512;2;Arcane
T;6043554;Glows and sparks;MID;Iridescent ring;256;256;2;Arcane
A;Relic-Iron-TraitGlow;Glows and sparks;LEG;Iron relic ring glow;120;120;2;Metal,Artifact
A;BonusChest-KeyholeBurst;Glows and sparks;WOD;Keyhole light burst;118;128;2;Holy
A;ItemUpgrade_FX_FrameDecor_Ring;Glows and sparks;DF;Large white ring glow;722;722;2;Neutral
T;1663787;Glows and sparks;BFA;Lava orb;256;256;2;Earth,Fire
A;Relic-Life-TraitGlow;Glows and sparks;LEG;Life relic ring glow;120;120;2;Nature,Artifact
T;1519554;Glows and sparks;LEG;Lifebloom ring;256;256;2;Nature,Fire
T;1667639;Glows and sparks;BFA;Magenta star flare;128;128;2;Arcane
A;Nzoth-charactersheet-icon-glow;Glows and sparks;BFA;N'Zoth eye glow;61;106;2;Void,Spooky
T;5465846;Glows and sparks;TWW;Nebula orb;256;256;2;Celestial,Arcane
A;talents-animations-gridburst;Glows and sparks;SL;Orange glow ring;1024;1024;2;Fire,Gold
A;LegendaryToast-OrangeStarglow;Glows and sparks;LEG;Orange star ring glow;200;202;2;Fire,Holy
A;PowerSwirlAnimation-StarBurst;Glows and sparks;SL;Peach starburst;133;133;2;Fire,Holy
T;3009470;Glows and sparks;SL;Pink blue orb;128;128;2;Arcane
T;1543832;Glows and sparks;LEG;Pink lifebloom ring;256;256;2;Nature,Arcane
T;7139319;Glows and sparks;SL;Pink star flare;128;128;2;Arcane,Void
T;7508304;Glows and sparks;MID;Pink void star flare;256;256;2;Void,Arcane
T;6843222;Glows and sparks;MID;Pink-blue orb;128;128;2;Arcane
T;6373434;Glows and sparks;MID;Prismatic bubble orb;1024;1024;2;Prismatic
T;4272483;Glows and sparks;DF;Prismatic burst ring;256;256;2;Arcane
A;greatVault-start;Glows and sparks;TWW;Prismatic octagon glow;129;129;2;Crystal,Arcane
T;5502178;Glows and sparks;TWW;Prismatic orb;128;128;2;Prismatic
T;6325326;Glows and sparks;MID;Prismatic ring;512;512;2;Prismatic
T;5199404;Glows and sparks;TWW;Proc loop (still);61;61;2;Gold;0.41406,0.44385,0.00391,0.06348
T;7154845;Glows and sparks;SL;Purple arc glow;256;256;2;Arcane,Void
T;1398981;Glows and sparks;LEG;Purple aura ring;256;256;2;Shadow
A;transmog-FX-floorLines-Glw;Glows and sparks;MID;Purple glow ellipse;335;125;2;Arcane
A;Insanity-PurpleBurstOn;Glows and sparks;LEG;Purple insanity burst bar;174;27;2;Void
A;ArtifactsFX-SpinningGlowys-Purple;Glows and sparks;LEG;Purple spinning arcs;70;70;2;Arcane
A;azeritereforger-glow;Glows and sparks;BFA;Purple spiral glyph glow;133;135;2;Void,Arcane
A;AftLevelup-PurpleStarBurst;Glows and sparks;LEG;Purple starburst;133;133;2;Arcane
T;1720158;Glows and sparks;BFA;Purple starburst;512;512;2;Shadow
T;879200;Glows and sparks;WOD;Radial sunburst;128;128;2;Neutral
T;1355381;Glows and sparks;LEG;Red nightmare blob;128;64;2;Blood
A;azsharawards-fallingglow-bg;Glows and sparks;BFA;Red ring glow;115;115;2;Blood,Fire
A;eyeofthejailer-state5-transitionglow;Glows and sparks;SL;Red spiked glow;120;120;2;Maw,Blood
A;eyeofthejailer-state5-centereffect3;Glows and sparks;SL;Red star spark;120;120;2;Fire
T;2817407;Glows and sparks;BFA;Red sun orb;128;128;2;Fire,Blood
A;CovenantSanctum-Renown-Next-Glow-Kyrian;Glows and sparks;SL;Renown Next Glow Kyrian;89;91;2;Kyrian
A;CovenantSanctum-Renown-Next-Glow-Necrolord;Glows and sparks;SL;Renown Next Glow Necrolord;89;91;2;Necrolord
A;CovenantSanctum-Renown-Next-Glow-Nightfae;Glows and sparks;SL;Renown Next Glow Nightfae;89;91;2;NightFae
A;CovenantSanctum-Renown-Next-Glow-Venthyr;Glows and sparks;SL;Renown Next Glow Venthyr;89;91;2;Venthyr
A;CovenantSanctum-Resevoir-Glow-Kyrian;Glows and sparks;SL;Reservoir Glow Kyrian;344;336;2;Kyrian
A;CovenantSanctum-Resevoir-Glow-Necrolord;Glows and sparks;SL;Reservoir Glow Necrolord;344;336;2;Necrolord
A;CovenantSanctum-Resevoir-Glow-Nightfae;Glows and sparks;SL;Reservoir Glow Nightfae;344;336;2;NightFae
A;CovenantSanctum-Resevoir-Glow-Venthyr;Glows and sparks;SL;Reservoir Glow Venthyr;344;336;2;Venthyr
A;CovenantSanctum-Reservoir-Idle-Kyrian-Glow;Glows and sparks;SL;Reservoir Idle Kyrian Glow;256;256;2;Kyrian
A;CovenantSanctum-Reservoir-Idle-NightFae-Glow;Glows and sparks;SL;Reservoir Idle Night Fae Glow;256;256;2;NightFae
A;CovenantSanctum-Reservoir-Idle-Venthyr-Glow;Glows and sparks;SL;Reservoir Idle Venthyr Glow;256;256;2;Venthyr
A;runecarving-frame-glow;Glows and sparks;SL;Runecarving ring glow;448;454;2;Shadowlands,Runic
A;runecarving-background-smoke;Glows and sparks;SL;Runecarving smoke;588;676;2;Shadowlands,Runic
A;Relic-Shadow-TraitGlow;Glows and sparks;LEG;Shadow relic ring glow;120;120;2;Shadow,Void,Artifact
T;4478968;Glows and sparks;DF;Sparkle ring;512;512;2;Frost
A;ArtifactsFX-SpinningGlowys;Glows and sparks;LEG;Spinning glow arcs;70;70;2;Holy
T;4696781;Glows and sparks;DF;Star sparkles (still);61;61;2;Celestial;0.31445,0.43359,0.06445,0.18359
T;1004199;Glows and sparks;WOD;Starry space orb;256;256;2;Celestial
T;5305490;Glows and sparks;TWW;Sun glow;512;512;2;Holy,Fire
T;1266957;Glows and sparks;LEG;Sunwell star glow;128;128;2;Holy,BloodElf
T;1694173;Glows and sparks;BFA;Violet glass orb;256;256;2;Arcane
A;ArtifactsFX-StarBurst-Purple;Glows and sparks;LEG;Violet starburst;133;133;2;Arcane
A;UI-Frame-jailerstower-Portrait-QualityEpic;Glows and sparks;SL;Void portal ring;178;180;2;Void,Shadow
A;pvptalents-warmode-glow;Glows and sparks;WOD;War mode gold glow;105;110;2;Holy,Gold
A;Relic-Water-TraitGlow;Glows and sparks;LEG;Water relic ring glow;120;120;2;Water,Artifact
T;1089058;Glows and sparks;WOD;White fire ring burst;128;128;2;Neutral;;ADD
A;Soulbinds_Portrait_Highlight;Glows and sparks;SL;White portrait glow frame;276;348;2;Holy,Soulbind
A;ChallengeMode-WhiteSpikeyGlow;Glows and sparks;WOD;White spiky glow;186;209;2;Holy
T;4478957;Glows and sparks;DF;White star burst;256;256;2;Frost
A;Adventures-Buff-Heal-Burst;Glows and sparks;WOD;White starburst;129;138;2;Holy,Neutral
A;PowerSwirlAnimation-WhiteStarBurst;Glows and sparks;SL;White starburst;133;133;2;Neutral
T;1062094;Glows and sparks;WOD;White starburst;512;512;2;Neutral
A;Relic-Wind-TraitGlow;Glows and sparks;LEG;Wind relic ring glow;120;120;2;Storm,Artifact
T;1112668;Glows and sparks;LEG;Wispy ring;256;256;2;Neutral
T;1603046;Glows and sparks;LEG;Yellow explosion ring;256;256;2;Fire,Holy;;ADD
A;UI-niffen-Highlight-Top;Glows and sparks;DF;Amber fan glow;690;300;3;Fire
A;evergreen-weeklyrewards-reward-fx-backglow;Glows and sparks;TWW;Amber soft backglow;168;115;3;Fire
A;UF-RogueCP-BG-AnimaGlow;Glows and sparks;SL;Anima combo glow;48;48;3;Rogue,Covenant,Holy
T;3622020;Glows and sparks;SL;Anima maw target glow;512;512;3;Spirit,Shadow
A;SpecDial_EdgeShine;Glows and sparks;DF;Arc edge shine;353;353;3;Gold
A;Artifacts-MageArcane-Header;Glows and sparks;LEG;Arcane Mage header line;720;138;3;Mage,Arcane
A;UF-Arcane-Icon;Glows and sparks;DF;Arcane orb spark;19;19;3;Arcane,Mage
T;1604362;Glows and sparks;LEG;Arcane sparkle - cross star;56;58;3;Arcane;0.63672,0.85547,0.12109,0.34766
T;1604362;Glows and sparks;LEG;Arcane sparkle - starburst;69;62;2;Arcane;0.11719,0.38672,0.125,0.36719
T;1604362;Glows and sparks;LEG;Arcane sparkle - twinkle;47;65;3;Arcane;0.16797,0.35156,0.625,0.87891
T;1604362;Glows and sparks;LEG;Arcane sparkle - flare streak;78;42;3;Arcane;0.60547,0.91016,0.66797,0.83203
A;bags-glow-artifact;Glows and sparks;LEG;Artifact item glow;39;39;3;Artifact,Gold
T;5014246;Glows and sparks;LEG;Artifact power flare (still);87;142;3;Artifact,Gold;0.01416,0.05664,0.61719,0.75586
A;Skillbar_Flare_Alchemy;Glows and sparks;DF;Bar edge flare;53;33;3;Neutral
A;Skillbar_Flare_Enchanting;Glows and sparks;DF;Bar edge flare cyan;53;33;3;Neutral
A;bonusobjectives-bar-sheen;Glows and sparks;LEG;Bar sheen;97;44;3;Neutral
T;3486732;Glows and sparks;SL;Bastion anima base;512;512;3;Kyrian,Covenant
A;BastionAnima-Horizontal-Flash;Glows and sparks;SL;Bastion anima flash;256;64;3;Kyrian,Frost
A;BastionAnima-Horizontal-Spark;Glows and sparks;SL;Bastion anima spark;8;64;3;Kyrian,Frost;;ADD
A;eyeofthejailer-state4-centereffect2;Glows and sparks;SL;Blue core orb;120;120;3;Maw,Frost
T;3578476;Glows and sparks;SL;Blue corner glow;256;256;3;NightFae
T;3164996;Glows and sparks;SL;Blue diamond spark;50;99;3;Frost,Crystal;0.64844,0.84375,0.0625,0.44922
T;3164996;Glows and sparks;SL;Blue diamond spark - bent;46;78;3;Frost,Crystal;0.65625,0.83594,0.59766,0.90234
T;1805049;Glows and sparks;BFA;Blue dome glow;512;512;3;Arcane,Void
T;6118198;Glows and sparks;MID;Blue dome glow;512;512;3;Arcane
T;2458547;Glows and sparks;BFA;Blue edged blob;128;128;3;Arcane
A;Soulbinds_Collection_Entry_Glow;Glows and sparks;SL;Blue entry glow;484;136;3;Arcane,Soulbind
T;1628280;Glows and sparks;LEG;Blue fairy sparkle - cross star;36;37;3;Arcane,Frost;0.60156,0.88281,0.09375,0.38281
T;1628280;Glows and sparks;LEG;Blue fairy sparkle - glow dot;28;28;3;Arcane,Frost;0.14062,0.35938,0.63281,0.85156
T;1628231;Glows and sparks;LEG;Blue flare;256;256;3;Arcane
T;2495184;Glows and sparks;BFA;Blue flare streak;128;128;3;Frost,Arcane
T;1624476;Glows and sparks;LEG;Blue glow;128;128;3;Arcane
T;3511267;Glows and sparks;SL;Blue glow;256;256;3;NightFae
T;3511270;Glows and sparks;SL;Blue glow;128;128;3;NightFae
A;callings-backhighlight-full;Glows and sparks;SL;Blue glow orb;45;46;3;Arcane,Frost
T;3590171;Glows and sparks;SL;Blue glow orb;512;512;3;NightFae
T;3511249;Glows and sparks;SL;Blue glow ring;128;128;3;NightFae
T;6653637;Glows and sparks;MID;Blue glow ring;128;128;3;Arcane
T;917913;Glows and sparks;WOD;Blue glow ring;256;256;3;Arcane
T;1267402;Glows and sparks;LEG;Blue glow square;64;64;3;Arcane
T;6874945;Glows and sparks;MID;Blue lens flare;128;128;3;Arcane
T;2007004;Glows and sparks;BFA;Blue lens flare streak;128;128;3;Arcane
T;6891888;Glows and sparks;MID;Blue orb;256;256;3;Arcane
T;2102829;Glows and sparks;BFA;Blue orb glow;128;128;3;Frost,Arcane
T;6860518;Glows and sparks;MID;Blue orb glow;128;128;3;Arcane
A;oribos-weeklyrewards-orb-unlocked;Glows and sparks;SL;Blue orb wisp;212;119;3;Arcane,Frost
A;mappinglowblue-background;Glows and sparks;TWW;Blue pin glow;45;46;3;Arcane,Frost
T;6021112;Glows and sparks;MID;Blue pink orb;128;128;3;Arcane
A;PowerSwirlAnimation-BlueRing;Glows and sparks;SL;Blue power ring;142;142;3;Frost
A;PowerSwirlAnimation-YellowRing-Soulbinds;Glows and sparks;SL;Blue ring;100;100;3;Frost
A;AzeriteFX-BlueRing;Glows and sparks;BFA;Blue ring glow;142;142;3;Frost
A;UI-Frame-jailerstower-Portrait-QualityRare;Glows and sparks;SL;Blue ring glow;178;180;3;Arcane
A;dragonriding_vigor_flash;Glows and sparks;DF;Blue ring glow;120;130;3;Frost
T;1307018;Glows and sparks;LEG;Blue ring glow;64;64;3;Arcane,Water;;ADD
A;common-roundhighlight;Glows and sparks;BFA;Blue round highlight;114;114;3;Arcane
A;queensconservatory-seedborder-highlight;Glows and sparks;WOD;Blue seed ring;79;79;3;Frost
T;4898626;Glows and sparks;DF;Blue shard spark;128;128;3;Frost
A;Cast_Crafting_ShineWipe;Glows and sparks;DF;Blue shine wipe;552;239;3;Frost
A;heartofazeroth-slot-major-glow;Glows and sparks;BFA;Blue slot glow;208;184;3;Azerite,Arcane;;ADD
T;1383404;Glows and sparks;LEG;Blue soft orb;256;256;3;Arcane,Frost;;ADD
T;3511276;Glows and sparks;SL;Blue spark;128;128;3;NightFae
T;3578473;Glows and sparks;SL;Blue spark;128;128;3;NightFae
T;6727972;Glows and sparks;MID;Blue sparkle - long star;94;105;2;Frost,Arcane;0.06641,0.43359,0.04688,0.45703
T;6727972;Glows and sparks;MID;Blue sparkle - small star;36;39;3;Frost,Arcane;0.68359,0.82422,0.17969,0.33203
T;6727972;Glows and sparks;MID;Blue sparkle - tall star;45;101;3;Frost,Arcane;0.16406,0.33984,0.55469,0.94922
A;eyeofthejailer-state0-transitionglow;Glows and sparks;SL;Blue spiked glow;120;120;3;Maw,Frost
A;collections-upgradeglow-blue;Glows and sparks;WOD;Blue square glow;100;100;3;Frost
A;newplayertutorial-drag-slotblue;Glows and sparks;WOD;Blue square glow;152;152;3;Frost
A;AzeriteArmor-CharacterInfo-Border-Glow;Glows and sparks;BFA;Blue square glow edge;53;41;3;Arcane
A;combattimeline-fx-pause;Glows and sparks;MID;Blue square glow soft;86;86;3;Frost
T;2532363;Glows and sparks;BFA;Blue star flare;128;128;3;Frost,Arcane
T;6692565;Glows and sparks;MID;Blue star sparkle;64;64;3;Arcane
T;3154187;Glows and sparks;SL;Blue streak;256;128;3;Kyrian
T;3511261;Glows and sparks;SL;Blue streak;256;128;3;NightFae
T;3511273;Glows and sparks;SL;Blue wisp;128;128;3;NightFae
T;3703254;Glows and sparks;SL;Blue wisp;256;256;3;Kyrian
T;5546993;Glows and sparks;TWW;Blue-violet glow;128;128;3;Arcane
T;1508092;Glows and sparks;LEG;Blue-violet lens flare;256;128;3;Arcane
A;timerunning-dialog-framebackglow;Glows and sparks;TWW;Bronze octagon glow;93;93;3;Bronze
T;2388510;Glows and sparks;BFA;Bubble;128;128;3;Water,Neutral
A;NavalMap-Alliance-Fog;Glows and sparks;WOD;Cloud fog patch;449;351;3;Neutral
T;1628266;Glows and sparks;LEG;Colored sparkle dots 1;19;19;3;Prismatic;0.10938,0.40625,0.10938,0.40625
T;1628266;Glows and sparks;LEG;Colored sparkle dots 2;19;19;3;Prismatic;0.60938,0.90625,0.10938,0.40625
T;1628266;Glows and sparks;LEG;Colored sparkle dots 3;19;19;3;Prismatic;0.10938,0.40625,0.60938,0.90625
T;1628266;Glows and sparks;LEG;Colored sparkle dots 4;19;18;3;Prismatic;0.60938,0.90625,0.60938,0.89062
T;6870579;Glows and sparks;MID;Violet sparkle - burst;37;34;3;Arcane;0.05078,0.19531,0.10938,0.375
T;6870579;Glows and sparks;MID;Teal sparkle - burst;36;34;3;Frost;0.55469,0.69531,0.10938,0.375
T;6870579;Glows and sparks;MID;Violet sparkle - flare;42;31;3;Arcane;0.29688,0.46094,0.625,0.86719
T;6870579;Glows and sparks;MID;Teal sparkle - flare;43;33;3;Frost;0.79297,0.96094,0.625,0.88281
A;Soulbinds_Tree_Conduit_Ring_PendingAnimation_Dot;Glows and sparks;SL;Conduit ring dot;24;24;3;Shadowlands
T;6217055;Glows and sparks;MID;Crescent glow;1024;1024;3;Moon
T;5792744;Glows and sparks;TWW;Crescent ring arcs;256;256;3;Neutral;;ADD
A;countdown-swords-glow;Glows and sparks;BFA;Crossed swords glow;256;256;3;Neutral
T;1727932;Glows and sparks;BFA;Cyan burst;256;256;3;Frost,Arcane
A;dragonriding_sgvigor_flash;Glows and sparks;DF;Cyan diamond glow;105;140;3;Frost
A;talents-node-choice-newglow;Glows and sparks;DF;Cyan glow octagon;176;168;3;Frost,Arcane
A;communities-chat-icon-plus;Glows and sparks;BFA;Cyan glowing plus;128;130;3;Frost
T;1334019;Glows and sparks;LEG;Cyan impact streak;256;128;3;Frost
T;6870711;Glows and sparks;SL;Cyan orb;512;512;3;Arcane,Water
T;6889230;Glows and sparks;MID;Cyan orb;256;256;3;Water
T;3185314;Glows and sparks;BFA;Cyan ring glow;128;128;3;Water,Frost
T;1693514;Glows and sparks;BFA;Cyan sparkle - cross star;56;58;3;Frost,Arcane;0.63672,0.85547,0.12109,0.34766
T;1693514;Glows and sparks;BFA;Cyan sparkle - starburst;69;62;2;Frost,Arcane;0.11719,0.38672,0.125,0.36719
T;1693514;Glows and sparks;BFA;Cyan sparkle - twinkle;47;65;3;Frost,Arcane;0.16797,0.35156,0.625,0.87891
T;1693514;Glows and sparks;BFA;Cyan sparkle - flare streak;78;42;3;Frost,Arcane;0.60547,0.91016,0.66797,0.83203
A;RotationHelper_SmallAnts_1frame;Glows and sparks;MID;Cyan square glow;76;76;3;Frost
T;2085148;Glows and sparks;BFA;Cyan star scatter;256;256;3;Celestial
T;1733528;Glows and sparks;BFA;Dark core ring;512;512;3;Void,Frost
T;4687035;Glows and sparks;DF;Dark void orb;128;128;3;Void
A;Artifacts-DemonHunter-Header;Glows and sparks;LEG;Demon Hunter header line;896;126;3;DemonHunter,Fel
A;Soulbinds_BackgroundFX_ChargeSheen;Glows and sparks;SL;Diagonal sheen streak;87;138;3;Neutral
T;3578482;Glows and sparks;SL;Dim glow;128;128;3;NightFae
T;3641129;Glows and sparks;SL;Dim green glow;128;128;3;Necrolord
T;3641131;Glows and sparks;SL;Dim green glow;128;128;3;Necrolord
T;3578479;Glows and sparks;SL;Dim indigo orb;128;128;3;NightFae
T;3307741;Glows and sparks;SL;Dim red glow;128;128;3;Venthyr
T;3307740;Glows and sparks;SL;Dim red orb;128;128;3;Venthyr
A;Artifacts-Druid-Header;Glows and sparks;LEG;Druid header line;896;180;3;Druid,Nature,Celestial
A;heartofazeroth-animation-glowies;Glows and sparks;SL;Ember field;733;715;3;Fire,Gold;;ADD
A;Soulbinds_Collection_Entry_Highlight;Glows and sparks;SL;Entry highlight lines;484;80;3;Arcane,Soulbind
A;Soulbinds_Collection_Entry_Selected;Glows and sparks;SL;Entry selected lines;484;80;3;Gold,Soulbind
T;3155289;Glows and sparks;SL;Faint corner glow;256;256;3;Kyrian
T;3187526;Glows and sparks;SL;Faint edge haze;256;256;3;Kyrian
T;1675502;Glows and sparks;BFA;Fel flare;256;256;3;Fel
T;1029567;Glows and sparks;WOD;Fel portal glow;256;256;3;Fel
T;2011681;Glows and sparks;BFA;Fel sparkle - cross star;56;58;3;Fel;0.63672,0.85547,0.12109,0.34766
T;2011681;Glows and sparks;BFA;Fel sparkle - starburst;69;62;2;Fel;0.11719,0.38672,0.125,0.36719
T;2011681;Glows and sparks;BFA;Fel sparkle - twinkle;47;65;3;Fel;0.16797,0.35156,0.625,0.87891
T;2011681;Glows and sparks;BFA;Fel sparkle - flare streak;78;42;3;Fel;0.60547,0.91016,0.66797,0.83203
T;1660534;Glows and sparks;BFA;Fire impact streak;256;128;3;Fire
T;5046498;Glows and sparks;DF;Fire orb;512;512;3;Fire
T;1269426;Glows and sparks;LEG;Fire puff;128;128;3;Fire
T;902187;Glows and sparks;WOD;Fire ring blur;256;256;3;Fire
T;6234916;Glows and sparks;MID;Fire spark - flare;69;65;2;Fire;0.60547,0.875,0.10938,0.36328
T;6234916;Glows and sparks;MID;Fire spark - white hot;61;43;2;Fire;0.13672,0.375,0.15625,0.32422
T;1620392;Glows and sparks;LEG;Flame edge strip;128;128;3;Neutral
A;FogofWar;Glows and sparks;LEG;Fog cloud;341;371;3;Neutral
T;1559134;Glows and sparks;LEG;Four point star sparkle;64;64;3;Neutral,Celestial;;ADD
T;2518061;Glows and sparks;BFA;Four-point star;64;64;3;Neutral
T;2564846;Glows and sparks;BFA;Frost arc;256;256;3;Frost
A;Artifacts-DeathKnightFrost-Header;Glows and sparks;LEG;Frost Death Knight header line;720;125;3;DeathKnight,Frost
T;4395048;Glows and sparks;DF;Frost flare;128;128;3;Frost
T;4881352;Glows and sparks;DF;Glow ring;128;128;3;Neutral
A;itembelt-frame-highlight;Glows and sparks;TWW;Glowing gold ring;72;72;3;Gold
A;timerunning-dialog-frameglow-mask;Glows and sparks;TWW;Glowing octagon outline;128;128;3;Neutral
T;944539;Glows and sparks;WOD;Glowing ring;512;512;3;Neutral
A;UI-CooldownManager-PandemicBorder-Mask-2x;Glows and sparks;MID;Glowing rounded square;128;128;3;Neutral
A;bag-main-highlight;Glows and sparks;DF;Gold bag glow;96;96;3;Gold
A;challenges-bannershine;Glows and sparks;WOD;Gold banner shine;222;106;3;Gold
A;UI-QuestTracker-OBJFX-BarGlow;Glows and sparks;TWW;Gold bar glow;187;28;3;Gold
A;bonusobjectives-bar-glow;Glows and sparks;LEG;Gold bar glow;205;31;3;Gold
A;delves-dashboard-bar-background-glow;Glows and sparks;TWW;Gold bar glow;475;35;3;Gold
A;OBJFX-BarGlow;Glows and sparks;WOD;Gold bar glow line;339;37;3;Gold
A;UI-Frame-CypherChoice-FX-BottomGlow;Glows and sparks;DF;Gold bottom glow;205;197;3;Gold
A;glues-gameMode-glw-bottom;Glows and sparks;TWW;Gold bottom glow;189;96;3;Gold
A;Garr_BuildingPlacementExplosion;Glows and sparks;WOD;Gold burst;97;63;3;Gold,Fire
T;1706008;Glows and sparks;BFA;Gold burst;256;256;3;Fire,Gold
A;plunderstorm-toast-levelup-background;Glows and sparks;TWW;Gold burst haze;600;524;3;Gold
A;roll100-cardBG-glow-inner;Glows and sparks;TWW;Gold card glow;235;75;3;Gold
A;dragonflight-landingbutton-circleglow;Glows and sparks;DF;Gold circle glow;100;100;3;Gold
A;AftLevelup-CloudyLineLeft;Glows and sparks;LEG;Gold cloud line;255;67;3;Gold
A;greatVault-FX-gold3;Glows and sparks;MID;Gold cloud puff;152;113;3;Gold
A;TalkingHeads-Glow-TopSpike;Glows and sparks;LEG;Gold crown spike glow;46;30;3;Holy;;ADD
A;charactercreate-customize-palette-selected;Glows and sparks;LEG;Gold ellipse;102;40;3;Gold
A;mythicplus-chest-collect-sparkles;Glows and sparks;BFA;Gold ember sparkles;269;188;3;Holy,Fire;;ADD
T;1696299;Glows and sparks;BFA;Gold fairy sparkle - cross star;36;37;3;Holy,Gold;0.60156,0.88281,0.09375,0.38281
T;1696299;Glows and sparks;BFA;Gold fairy sparkle - glow dot;28;28;3;Holy,Gold;0.14062,0.35938,0.63281,0.85156
A;UnitFrame_CurrentPlayer_FocusFireOverlay;Glows and sparks;BFA;Gold fire overlay;372;151;3;Gold,Fire
A;ItemUpgrade_FX_Tooltip_Goldflake;Glows and sparks;DF;Gold flake scatter;403;415;3;Gold
A;Cast_Standard_Flakes02;Glows and sparks;DF;Gold flakes;256;74;3;Gold
T;1628230;Glows and sparks;LEG;Gold flare;256;256;3;Gold,Holy
A;!ItemUpgrade_FX_FrameDecor_IdleGlow;Glows and sparks;DF;Gold fleck haze;643;1024;3;Gold
T;1634714;Glows and sparks;LEG;Gold glow;128;128;3;Holy,Gold
T;7608710;Glows and sparks;MID;Gold glow;128;128;3;Holy
A;weeklyrewards-frame-burst;Glows and sparks;SL;Gold glow rect;256;153;3;Gold
T;917972;Glows and sparks;WOD;Gold glow ring;256;256;3;Holy,Gold
A;UF-RogueCP-Frame-Glow;Glows and sparks;DF;Gold glow ring small;46;46;3;Gold
A;UI-CooldownManager-ActiveGlow;Glows and sparks;MID;Gold glow square;64;64;3;Gold
A;transmog-gearSlot-selected;Glows and sparks;MID;Gold glow square;65;65;3;Gold
T;1450318;Glows and sparks;LEG;Gold god rays - side fan;84;54;2;Holy,Gold;0.09375,0.75,0.09375,0.51562;ADD
T;1450318;Glows and sparks;LEG;Gold god rays - upward fan;84;50;2;Holy,Gold;0.09375,0.75,0.52344,0.91406;ADD
A;spec-selected-background1;Glows and sparks;DF;Gold gradient wash;395;856;3;Gold,Holy
A;LevelUp-Glow-Gold;Glows and sparks;SL;Gold half glow;224;115;3;Gold
A;Objective-Header;Glows and sparks;WOD;Gold header glow;297;86;3;Gold
A;AdventureMap-textlabelglow;Glows and sparks;LEG;Gold label glow;122;22;3;Gold
T;5662264;Glows and sparks;TWW;Gold lens flare;256;256;3;Holy
A;ui-frame-genericplayerchoice-cardframe-silver-glow;Glows and sparks;DF;Gold light beam;602;604;3;Gold,Holy
A;Cast_Standard_LineGlow;Glows and sparks;DF;Gold line glow;420;24;3;Gold
A;OBJFX_LineGlow;Glows and sparks;WOD;Gold line glow;230;22;3;Gold
A;_Adventures-Mission-Highlight-Mid;Glows and sparks;WOD;Gold mission highlight;128;87;3;Gold
T;1862389;Glows and sparks;BFA;Gold orb;128;128;3;Gold
T;2958232;Glows and sparks;BFA;Gold orb glow;128;128;3;Gold
T;5155388;Glows and sparks;TWW;Gold orb glow;512;512;3;Gold
T;7469382;Glows and sparks;MID;Gold orb glow;128;128;3;Gold,Holy
T;7967042;Glows and sparks;MID;Gold orb glow;128;128;3;Gold
A;roll100-outerGlow-1;Glows and sparks;TWW;Gold outline glow;274;114;3;Gold
A;greatVault-FX-particles2;Glows and sparks;MID;Gold particle scatter;204;180;3;Holy
A;SpecDial_LastPip_BorderGlow;Glows and sparks;DF;Gold pip glow;51;75;3;Gold
A;UI-Frame-CypherChoice-FX-Pixels01;Glows and sparks;DF;Gold pixel motes;117;135;3;Gold
A;CurrentPlayer-Glow;Glows and sparks;BFA;Gold player ring glow;128;128;3;Gold
A;house-upgrade-bg-radial-glow-center;Glows and sparks;MID;Gold radial glow;208;208;3;Holy
A;Rewards-Top;Glows and sparks;WOD;Gold rewards topper line;167;22;3;Gold
A;ChallengeMode-KeystoneSlotFrameGlow;Glows and sparks;LEG;Gold ring glow;120;120;3;Gold
A;GarrMission_CurrentEncounter-Glow;Glows and sparks;WOD;Gold ring glow;70;70;3;Gold
A;adventures-mission-follower-tutorial-ring;Glows and sparks;WOD;Gold ring glow;108;108;3;Gold
A;services-ring-large-glowpulse;Glows and sparks;LEG;Gold ring glow pulse;145;138;3;Gold
A;pvptalents-talentborder-glow;Glows and sparks;WOD;Gold ring glow small;68;68;3;Gold
A;Lighttrait-glow;Glows and sparks;LEG;Gold ring glow soft;74;74;3;Holy
A;talents-animations-sheen;Glows and sparks;SL;Gold sheen wash;1612;774;3;Gold,Holy
A;plunderstorm-glues-logo-backglow;Glows and sparks;TWW;Gold soft glow;225;225;3;Gold
A;greatVault-bg-circGlow;Glows and sparks;TWW;Gold soft glow large;271;271;3;Gold
T;5174861;Glows and sparks;TWW;Gold soft orb;128;128;3;Holy;;ADD
A;UI-HUD-ActionBar-PetAutoCast-Ants;Glows and sparks;TWW;Gold spark ants;77;77;3;Gold
A;evergreen-weeklyrewards-reward-unlocked-fx-sparkle01;Glows and sparks;TWW;Gold sparkle scatter;65;67;3;Holy
T;5076131;Glows and sparks;DF;Gold speckles;128;128;3;Gold
A;combattimeline-fx-highlight;Glows and sparks;MID;Gold square glow;86;86;3;Gold
A;GearEnchant_IconBorder;Glows and sparks;TWW;Gold square glow rounded;72;72;3;Gold
A;BattleBar-Button-Highlight;Glows and sparks;WOD;Gold square highlight;93;93;3;Gold
A;AftLevelup-IconGlow;Glows and sparks;LEG;Gold square icon glow;80;80;3;Holy;;ADD
T;1779944;Glows and sparks;BFA;Gold star flash;128;128;3;Holy,Gold
T;6692562;Glows and sparks;MID;Gold star sparkle;64;64;3;Holy,Gold
T;1717667;Glows and sparks;BFA;Gold star specks;256;256;3;Celestial,Gold
A;Garr_NotificationGlow;Glows and sparks;WOD;Gold streak glow;359;60;3;Gold;;ADD
A;QuestLog-Tab-side-Glow-Select;Glows and sparks;TWW;Gold tab glow;51;60;3;Gold
A;loottoast-glow;Glows and sparks;WOD;Gold toast glow;285;105;3;Gold
A;wowlabs_spellbucketicon-sword;Glows and sparks;TWW;Gold twin sparkle;32;32;3;Holy,Gold
T;1032522;Glows and sparks;WOD;Gold twinkle - diagonal;24;25;3;Gold,Holy;0.10938,0.48438,0.0625,0.45312;ADD
T;1032522;Glows and sparks;WOD;Gold twinkle - upright;28;28;3;Gold,Holy;0.51562,0.95312,0.51562,0.95312;ADD
A;Adventure-MissionEnd-Burst;Glows and sparks;WOD;Golden soft burst;288;305;3;Holy
A;Garr_BuildingUpgradeExplosion;Glows and sparks;WOD;Green burst;97;63;3;Nature,Fel
T;3641135;Glows and sparks;SL;Green corner glow;256;256;3;Necrolord
A;dreamsurge-backhighlight-full;Glows and sparks;TWW;Green dream glow orb;45;46;3;Nature
T;1628273;Glows and sparks;LEG;Green fairy sparkle - cross star;36;37;3;Nature,Fel;0.60156,0.88281,0.09375,0.38281
T;1628273;Glows and sparks;LEG;Green fairy sparkle - glow dot;28;28;3;Nature,Fel;0.14062,0.35938,0.63281,0.85156
T;1724832;Glows and sparks;BFA;Green glow;128;128;3;Fel,Nature
T;3521989;Glows and sparks;SL;Green glow;128;128;3;Necrolord
T;6874950;Glows and sparks;MID;Green glow;128;128;3;Nature
A;talents-node-apex-large-glow;Glows and sparks;DF;Green glow circle;148;148;3;Nature
A;talents-node-choiceflyout-circle-greenglow;Glows and sparks;DF;Green glow circle node;108;108;3;Nature
A;talents-node-choice-greenglow;Glows and sparks;DF;Green glow octagon;176;168;3;Nature
T;1719096;Glows and sparks;BFA;Green glow orb;256;256;3;Fel;;ADD
T;6226077;Glows and sparks;MID;Green glow orb;128;128;3;Nature
A;UI-HUD-ActionBar-Channel-Complete-Glow;Glows and sparks;TWW;Green glow ring;93;93;3;Nature
A;talents-heroclass-ring-intro-glow;Glows and sparks;TWW;Green glow ring;252;252;3;Nature
T;5493150;Glows and sparks;TWW;Green glow ring;256;256;3;Fel,Nature
A;talents-node-apex-active-large-glow;Glows and sparks;DF;Green glow square;148;148;3;Nature
A;talents-node-choiceflyout-square-greenglow;Glows and sparks;DF;Green glow square node;216;216;3;Nature
A;Soulbinds_Tree_Conduit_Ring_PendingAnimation_Stick;Glows and sparks;SL;Green glow stick;10;59;3;Nature,Soulbind
A;LevelUp-Glow-Green;Glows and sparks;SL;Green half glow;224;115;3;Nature
A;Professions-Specialization-Node-ChoiceGlow;Glows and sparks;DF;Green node ring;78;78;3;Nature
T;7645748;Glows and sparks;MID;Green orb;128;128;3;Fel,Nature
A;Ping_SpotGlw_Assist_In;Glows and sparks;TWW;Green ping glow;37;37;3;Nature
A;Ping_SpotGlw_Assist_Out;Glows and sparks;TWW;Green ping glow;53;53;3;Nature
A;GarrMission_EncounterBar-CheckMarkCircleSwipe;Glows and sparks;WOD;Green ring glow;64;64;3;Nature,Fel;;ADD
A;Garr_LevelBadgeGlow;Glows and sparks;WOD;Green ring glow;96;91;3;Nature
T;2126823;Glows and sparks;BFA;Green ring glow;128;128;3;Fel
A;Garr_UpgradeTimerGlow;Glows and sparks;WOD;Green soft disc;72;72;3;Nature,Fel
T;3521990;Glows and sparks;SL;Green spark;128;128;3;Necrolord
T;3641133;Glows and sparks;SL;Green spark;128;128;3;Necrolord
T;838749;Glows and sparks;WOD;Green splash burst;256;256;3;Fel;;ADD
A;ClickCast-Highlight-Spellbook;Glows and sparks;DF;Green square glow;72;72;3;Nature
A;newplayertutorial-drag-slotgreen;Glows and sparks;WOD;Green square glow;152;152;3;Nature
A;orderhalltalents-choice-prereq-highlight-glow;Glows and sparks;LEG;Green square glow large;152;152;3;Nature
T;5142767;Glows and sparks;TWW;Green star burst;256;256;3;Nature
A;BonusChest-GreenGlow-Wide;Glows and sparks;WOD;Green wide glow;244;64;3;Nature
A;Cast_Channel_WispGlow;Glows and sparks;DF;Green wisp glow;104;32;3;Nature
A;Ping_GroundMarker_BG_Assist;Glows and sparks;TWW;Ground marker orb glow;58;58;3;Neutral
A;Ping_GroundMarker_BG_Attack;Glows and sparks;TWW;Ground marker orb glow;58;58;3;Neutral
A;Ping_GroundMarker_BG_NonThreat;Glows and sparks;TWW;Ground marker orb glow;58;58;3;Neutral
A;decor-ability-expert-fx-circlehighlight;Glows and sparks;MID;Half moon glow;176;178;3;Holy
A;UI-HUD-RotationHelper-Active-FX;Glows and sparks;MID;Half-moon glow;140;140;3;Moon,Holy
A;pvpscoreboard-header-glow;Glows and sparks;BFA;Header lens glow;993;167;3;Neutral
T;4956911;Glows and sparks;DF;Hellbeam glow;256;128;3;Fire,Blood
A;warwithin-landingbutton-glow;Glows and sparks;LEG;Hexagon glow;100;100;3;Fire,Earth
T;2429631;Glows and sparks;BFA;Holy flare;128;128;3;Holy
A;Artifacts-Hunter-Header;Glows and sparks;LEG;Hunter header line;720;65;3;Hunter,Nature
A;CovenantSanctum-Icon-Hover;Glows and sparks;SL;Icon Hover;94;94;3;Shadowlands
A;CovenantSanctum-Icon-Select;Glows and sparks;SL;Icon Select;97;97;3;Shadowlands
A;UF-Essence-FX-Burst;Glows and sparks;DF;Iridescent essence burst;43;47;3;Dragon,Arcane
A;greatVault-windFX-2;Glows and sparks;TWW;Iridescent wisp;283;273;3;Arcane
A;BonusChest-KeyholeGlow;Glows and sparks;WOD;Keyhole glow;45;57;3;Holy
A;greatVault-keyHole-glow;Glows and sparks;TWW;Keyhole light;75;75;3;Holy
A;CovenantSanctum-Bag-Glow-Kyrian;Glows and sparks;SL;Kyrian bag glow;204;72;3;Kyrian
A;CovenantChoice-Celebration-KyrianGlowLine;Glows and sparks;SL;Kyrian glow line;324;18;3;Kyrian
T;7477713;Glows and sparks;MID;Lavender orb glow;128;128;3;Arcane
A;heartofazeroth-animation-lensflareline;Glows and sparks;SL;Lens flare line;1367;187;3;Nature
T;7152520;Glows and sparks;MID;Lens flare - rainbow streak;83;37;2;Prismatic;0.07031,0.39453,0.16406,0.30859;ADD
T;7152520;Glows and sparks;MID;Lens flare - gold;120;37;2;Gold,Holy;0.51562,0.98438,0.16406,0.30859;ADD
T;7152520;Glows and sparks;MID;Lens flare - blue haze;83;35;3;Frost;0.07031,0.39453,0.67578,0.8125;ADD
T;7152520;Glows and sparks;MID;Lens flare - dotted streak;120;35;3;Gold;0.51562,0.98438,0.67578,0.8125;ADD
A;OBJFX_LineBurst;Glows and sparks;WOD;Lens flare streak;86;20;3;Neutral
A;Soulbinds_Tree_ActivateFX_LensFlare;Glows and sparks;SL;Lens flare streak;1367;187;3;Nature,Soulbind
T;1612621;Glows and sparks;LEG;Lens flare streak;128;128;3;Fire
T;2466545;Glows and sparks;BFA;Lens flare streak;128;128;3;Fire
T;4215831;Glows and sparks;DF;Lens flare streak;128;128;3;Fire
T;4215859;Glows and sparks;DF;Lens flare streak;128;128;3;Fire
A;Lightlink-glow;Glows and sparks;LEG;Light claw glow;87;101;3;Holy
T;5870936;Glows and sparks;TWW;Light shield ring;512;512;3;Holy
T;5502699;Glows and sparks;TWW;Magenta glow;256;256;3;Arcane
T;5658634;Glows and sparks;TWW;Magenta gradient glow;256;256;3;Arcane
T;1545176;Glows and sparks;LEG;Magenta lens flare;256;128;3;Arcane
A;ItemUpgrade_FX_FrameDecor_MicaFlecksSheen;Glows and sparks;DF;Mica sheen;738;726;3;Arcane
A;UI-HUD-MicroMenu-Highlightalert;Glows and sparks;DF;Micro button glow alert;64;82;3;Gold
A;midnight-landingbutton-circleglow;Glows and sparks;MID;Midnight ring glow;100;100;3;Void,Arcane
A;midnight-landingbutton-highlight;Glows and sparks;MID;Midnight spiky highlight;100;100;3;Void
A;Artifacts-Monk-Header;Glows and sparks;LEG;Monk header line;896;145;3;Monk,Eastern
A;CovenantSanctum-Bag-Glow-Necrolord;Glows and sparks;SL;Necrolord bag glow;204;72;3;Necrolord
A;CovenantChoice-Celebration-NecrolordGlowLine;Glows and sparks;SL;Necrolord glow line;324;18;3;Necrolord
A;CovenantSanctum-Bag-Glow-Nightfae;Glows and sparks;SL;Night Fae bag glow;204;72;3;NightFae
A;CovenantChoice-Celebration-NightFaeGlowLine;Glows and sparks;SL;Night Fae glow line;324;18;3;NightFae
A;Azerite-SmallChannel-Spark;Glows and sparks;BFA;Orange channel spark;64;16;3;Fire;;ADD
T;4619134;Glows and sparks;DF;Orange dome glow;512;512;3;Fire
A;GarrMission_LevelUpBanner;Glows and sparks;WOD;Orange double line glow;140;70;3;Fire
T;1612622;Glows and sparks;LEG;Orange fire glow;128;128;3;Fire
T;7414795;Glows and sparks;MID;Orange flare;128;128;3;Fire
T;5753738;Glows and sparks;DF;Orange glow;128;128;3;Fire
A;UI-HUD-RotationHelper-ProcAltGlow-2x;Glows and sparks;MID;Orange glow square;96;96;3;Fire
A;ui-candle-highlight-bottom;Glows and sparks;SL;Orange glow streak;768;263;3;Fire
A;Evergreen-toast-celebration-glow;Glows and sparks;MID;Orange half glow;282;125;3;Fire
A;bags-glow-orange;Glows and sparks;WOD;Orange item glow;39;39;3;Fire
A;wowlabs-background-rays;Glows and sparks;TWW;Orange light rays;442;128;3;Fire
T;875254;Glows and sparks;WOD;Orange orb;64;64;3;Fire
A;Neutraltrait-Glow;Glows and sparks;LEG;Orange ring glow;74;74;3;Fire
A;BonusChest-OrangeSmoke-Wide;Glows and sparks;WOD;Orange smoke glow;228;64;3;Fire
A;legendaryscrapper-glow;Glows and sparks;DF;Orange square glow;97;97;3;Fire
T;4272476;Glows and sparks;DF;Orange star flare;256;256;3;Fire
A;housing-celebrationtoast-outerglowrays;Glows and sparks;MID;Orange star glow;540;529;3;Fire
A;BonusChest-OrangeGlow-Wide;Glows and sparks;WOD;Orange wide glow;244;64;3;Fire
A;legionmission-map-orderhall-glow;Glows and sparks;LEG;Order hall map glow;142;109;3;ClassHall
A;legionmission-map-orderhall-textglow;Glows and sparks;LEG;Order hall text glow;122;22;3;ClassHall,Gold
A;Artifacts-Paladin-Header;Glows and sparks;LEG;Paladin header line;720;83;3;Paladin,Holy
A;azsharawards-state1-fillingglow;Glows and sparks;BFA;Pale blue soft glow;107;107;3;Frost
A;Cleanse-reforger-glow;Glows and sparks;BFA;Pale blue square glow;202;187;3;Frost
A;azsharawards-state2-fillingglow;Glows and sparks;BFA;Pale gold soft glow;107;107;3;Holy
T;1471356;Glows and sparks;LEG;Pale horizontal flare;128;128;3;DeathKnight,Frost;;ADD
T;3556396;Glows and sparks;SL;Pale star flare;128;128;3;Nature,Holy;;ADD
A;AftLevelup-NeutralStarBurst;Glows and sparks;LEG;Peach starburst;124;123;3;Fire
A;Artifacts-PerkRing-Highlight;Glows and sparks;LEG;Perk ring highlight;46;46;3;Frost
A;Artifacts-PerkRing-Final-Shine;Glows and sparks;LEG;Perk ring shine;111;111;3;Gold
T;6891939;Glows and sparks;MID;Pink bubble pop (still);73;75;3;Arcane;0.80469,0.94727,0.04883,0.19531
T;6652180;Glows and sparks;MID;Pink dome glow;512;512;3;Arcane
T;6043561;Glows and sparks;MID;Pink glow ring;128;128;3;Arcane
T;4215705;Glows and sparks;DF;Pink lens flare;128;128;3;Arcane
T;7035008;Glows and sparks;MID;Pink radial glow;512;512;3;Arcane
T;1604371;Glows and sparks;LEG;Pink sparkle - cross star;56;58;3;Arcane,Festive;0.63672,0.85547,0.12109,0.34766
T;1604371;Glows and sparks;LEG;Pink sparkle - starburst;69;62;2;Arcane,Festive;0.11719,0.38672,0.125,0.36719
T;1604371;Glows and sparks;LEG;Pink sparkle - twinkle;47;65;3;Arcane,Festive;0.16797,0.35156,0.625,0.87891
T;1604371;Glows and sparks;LEG;Pink sparkle - flare streak;78;42;3;Arcane,Festive;0.60547,0.91016,0.66797,0.83203
T;4419929;Glows and sparks;DF;Pink star sparkle;256;256;3;Arcane
T;4620757;Glows and sparks;DF;Pixie sparkles;128;128;3;Neutral,Celestial;;ADD
A;UI-HUD-UnitFrame-Player-PortraitOn-OuterGlow;Glows and sparks;TWW;Player frame outer glow;223;99;3;Neutral
A;Artifacts-Priest-Header;Glows and sparks;LEG;Priest header line;720;110;3;Priest,Holy
T;4272490;Glows and sparks;DF;Prismatic cross flare;128;128;3;Arcane
T;5206217;Glows and sparks;DF;Prismatic star sparkle;256;256;3;Prismatic
T;5199404;Glows and sparks;TWW;Proc start (still);117;125;3;Gold;0.0127,0.06982,0.18359,0.30566
T;4508138;Glows and sparks;DF;Purple arc glow;256;256;3;Arcane
A;Darklink-glow;Glows and sparks;LEG;Purple claw glow;87;101;3;Void
A;Artifacts-PerkRing-PurpleGlow;Glows and sparks;LEG;Purple dot glow;50;50;3;Arcane
T;1865819;Glows and sparks;BFA;Purple glow;128;128;3;Shadow
T;1576961;Glows and sparks;LEG;Purple glow ring;256;256;3;Arcane;;ADD
A;transmog-gearSlot-FX-spark-BG;Glows and sparks;MID;Purple glow square;84;84;3;Arcane
T;1466895;Glows and sparks;LEG;Purple impact streak;256;128;3;Arcane
A;bags-glow-purple;Glows and sparks;WOD;Purple item glow;39;39;3;Arcane
A;Darktrait-Glow;Glows and sparks;LEG;Purple ring glow;74;74;3;Void
T;2126817;Glows and sparks;BFA;Purple ring glow;128;128;3;Void
A;Insanity-TopPurpleShadow;Glows and sparks;LEG;Purple shadow arc;104;52;3;Void
A;ArtifactsFX-PointSideBurstLeft-Purple;Glows and sparks;LEG;Purple side burst;33;35;3;Arcane
A;ArtifactsFX-PointSideBurstRight-Purple;Glows and sparks;LEG;Purple side burst;33;35;3;Arcane
T;7508997;Glows and sparks;MID;Purple sparks (still);41;49;3;Arcane;0.68457,0.72461,0.05469,0.15039
A;Nzoth-charactersheet-item-glow;Glows and sparks;BFA;Purple square glow;66;66;3;Void
T;3072842;Glows and sparks;SL;Radial ring wisps;128;128;3;Neutral
A;Radial_Wheel_Select_Wedge_Count_4;Glows and sparks;TWW;Radial wedge glow;172;288;3;Gold
T;5567873;Glows and sparks;TWW;Radial white burst;512;512;3;Neutral;;ADD
T;7154846;Glows and sparks;SL;Rainbow arc;256;256;3;Arcane
T;2480172;Glows and sparks;BFA;Rainbow plane glow;512;256;3;Arcane
T;5790035;Glows and sparks;TWW;Rainbow ring;256;256;3;Arcane
T;1659489;Glows and sparks;BFA;Rainbow star flare;128;128;3;Holy,Arcane;;ADD
A;Relic-Rankselected-circle;Glows and sparks;LEG;Rank select ring;43;43;3;Neutral
A;Cast_Interrupt_OuterGlow;Glows and sparks;DF;Red bar outer glow;444;50;3;Blood
T;1778128;Glows and sparks;BFA;Red burst;256;256;3;Blood
A;eyeofthejailer-state5-centereffect2;Glows and sparks;SL;Red core orb;120;120;3;Maw,Blood
T;3307739;Glows and sparks;SL;Red corner glow;256;256;3;Venthyr
T;5098221;Glows and sparks;DF;Red diamond flare;128;128;3;Blood,Gold
T;1628253;Glows and sparks;LEG;Red fairy sparkle - cross star;36;37;3;Fire,Blood;0.60156,0.88281,0.09375,0.38281
T;1628253;Glows and sparks;LEG;Red fairy sparkle - glow dot;28;28;3;Fire,Blood;0.14062,0.35938,0.63281,0.85156
T;1628250;Glows and sparks;LEG;Red flare;256;256;3;Blood
A;UI-prey-targeticon-glow;Glows and sparks;MID;Red glow;96;96;3;Blood
T;1728332;Glows and sparks;BFA;Red glow;128;128;3;Blood
T;3208946;Glows and sparks;SL;Red glow orb;128;128;3;Blood
T;5634017;Glows and sparks;TWW;Red glow orb;128;128;3;Blood
A;communities-chat-icon-minus;Glows and sparks;BFA;Red glowing minus;128;78;3;Blood
T;4742401;Glows and sparks;DF;Red orb glow;128;128;3;Fire
A;Ping_SpotGlw_Threat_In;Glows and sparks;TWW;Red ping glow;37;37;3;Blood
A;Ping_SpotGlw_Threat_Out;Glows and sparks;TWW;Red ping glow;53;53;3;Blood
T;2067407;Glows and sparks;BFA;Red ring glow;128;128;3;Blood
A;128-RedButton-ArrowDown-Highlight;Glows and sparks;LEG;Red soft glow;128;128;3;Fire
T;3307738;Glows and sparks;SL;Red spark;128;128;3;Venthyr
T;3502323;Glows and sparks;SL;Red spark;128;128;3;Venthyr
A;RedCCIconGlow;Glows and sparks;BFA;Red square glow;128;128;3;Fire
A;charactercreate-customize-button-redglow;Glows and sparks;LEG;Red square glow;106;102;3;Blood
A;combattimeline-fx-deadlyglow-base;Glows and sparks;MID;Red square glow;86;86;3;Fire
A;UI-Journeys-Renown-divider-glow;Glows and sparks;SL;Renown divider glow;831;175;3;Fire
A;CovenantSanctum-Renown-Hexagon-Hover;Glows and sparks;SL;Renown Hexagon Hover;55;65;3;Shadowlands
A;CovenantSanctum-Renown-Icon-Hover;Glows and sparks;SL;Renown Icon Hover;55;65;3;Shadowlands
A;CovenantSanctum-Reservoir-Hover;Glows and sparks;SL;Reservoir Hover;254;253;3;Shadowlands
A;CovenantSanctum-Reservoir-Idle-Kyrian-Speck;Glows and sparks;SL;Reservoir Idle Kyrian Speck;256;256;3;Kyrian
A;CovenantSanctum-Reservoir-Idle-Kyrian-Speck2;Glows and sparks;SL;Reservoir Idle Kyrian Speck2;256;256;3;Kyrian
A;CovenantSanctum-Reservoir-Idle-Necrolord-Speck;Glows and sparks;SL;Reservoir Idle Necrolord Speck;256;256;3;Necrolord
A;CovenantSanctum-Reservoir-Idle-Necrolord-Speck2;Glows and sparks;SL;Reservoir Idle Necrolord Speck2;256;256;3;Necrolord
A;CovenantSanctum-Reservoir-Idle-NightFae-Speck;Glows and sparks;SL;Reservoir Idle Night Fae Speck;256;256;3;NightFae
A;CovenantSanctum-Reservoir-Idle-NightFae-Speck2;Glows and sparks;SL;Reservoir Idle Night Fae Speck2;256;256;3;NightFae
A;CovenantSanctum-Reservoir-Select;Glows and sparks;SL;Reservoir Select;254;253;3;Shadowlands
A;CovenantSanctum-Reservoir-Spark-Glow-Kyrian;Glows and sparks;SL;Reservoir Spark Glow Kyrian;300;60;3;Kyrian
A;CovenantSanctum-Reservoir-Spark-Glow-Necrolord;Glows and sparks;SL;Reservoir Spark Glow Necrolord;300;60;3;Necrolord
A;CovenantSanctum-Reservoir-Spark-Glow-Nightfae;Glows and sparks;SL;Reservoir Spark Glow Nightfae;300;60;3;NightFae
A;CovenantSanctum-Reservoir-Spark-Glow-Venthyr;Glows and sparks;SL;Reservoir Spark Glow Venthyr;300;60;3;Venthyr
A;CovenantSanctum-Reservoir-Spark-Kyrian;Glows and sparks;SL;Reservoir Spark Kyrian;300;60;3;Kyrian
A;CovenantSanctum-Reservoir-Spark-Necrolord;Glows and sparks;SL;Reservoir Spark Necrolord;300;60;3;Necrolord
A;CovenantSanctum-Reservoir-Spark-Nightfae;Glows and sparks;SL;Reservoir Spark Nightfae;300;60;3;NightFae
A;CovenantSanctum-Reservoir-Spark-Venthyr;Glows and sparks;SL;Reservoir Spark Venthyr;300;60;3;Venthyr
A;Artifacts-Rogue-Header;Glows and sparks;LEG;Rogue header line;720;79;3;Rogue,Shadow
A;UF-HolyPower-RuneHolder-Glow;Glows and sparks;DF;Rune holder glow;150;43;3;Paladin,Holy
A;runecarving-icon-bag-item-glow;Glows and sparks;SL;Runecarving glow;63;62;3;Shadowlands,Runic
A;Section_Expand_glowing_Left;Glows and sparks;DF;Section expand glow;64;25;3;Gold
A;Section_Expand_glowing_right;Glows and sparks;DF;Section expand glow;64;25;3;Gold
A;Artifacts-PriestShadow-Header;Glows and sparks;LEG;Shadow Priest header line;720;114;3;Priest,Shadow,Void
A;Artifacts-Shaman-Header;Glows and sparks;LEG;Shaman header line;720;99;3;Shaman,Water,Earth
A;ItemUpgrade_FX_Tooltip_ConfirmSheen;Glows and sparks;DF;Sheen streak;474;427;3;Neutral
A;TalkingHeads-Glow-SideBarGlow;Glows and sparks;LEG;Side bar glow;23;86;3;Gold;;ADD
A;ArtifactsFX-PointSideBurstLeft;Glows and sparks;LEG;Side spark burst;33;35;3;Neutral
A;ArtifactsFX-PointSideBurstRight;Glows and sparks;LEG;Side spark burst;33;35;3;Neutral
T;6020789;Glows and sparks;SL;Small blue orb;128;128;3;Arcane
T;1541424;Glows and sparks;LEG;Small cyan ring glow;64;64;3;Arcane
A;FXAM-SmallSpikeyGlow;Glows and sparks;LEG;Small spiky glow;40;52;3;Holy
A;ComboPoints-FX-Star;Glows and sparks;LEG;Small white star flash;25;25;3;Neutral;;ADD
T;1624800;Glows and sparks;LEG;Small yellow star;64;64;3;Holy,Gold
A;ItemUpgrade_FX_Tooltip_Overlay;Glows and sparks;DF;Smoke ring;374;346;3;Neutral
T;2165736;Glows and sparks;BFA;Smoke ring glow;128;128;3;Neutral
T;1658410;Glows and sparks;BFA;Smoky ring burst;128;128;3;Neutral;;ADD
T;903990;Glows and sparks;WOD;Snow sparkle cloud;256;256;3;Frost
T;1373166;Glows and sparks;LEG;Soft blue glow;128;128;3;Arcane
A;AftLevelup-SoftCloud;Glows and sparks;LEG;Soft cloud wash;256;96;3;Neutral
A;Artifacts-PerkRing-NeutralGlow;Glows and sparks;LEG;Soft dot glow;50;50;3;Neutral
A;Artifacts-PerkRing-WhiteGlow;Glows and sparks;LEG;Soft dot glow;50;50;3;Neutral
A;bags-glow-flash;Glows and sparks;WOD;Soft flash;90;90;3;Arcane
A;Lighttrait-backglow;Glows and sparks;LEG;Soft gold glow;172;172;3;Holy
T;7411817;Glows and sparks;MID;Soft green vignette glow;512;512;3;Nature
A;housing-layout-room-orb-ring-rays1;Glows and sparks;MID;Soft ring rays;132;132;3;Holy
T;1361243;Glows and sparks;LEG;Soft ring - bright;106;100;3;Neutral;0.04297,0.45703,0.05469,0.44531;ADD
T;1361243;Glows and sparks;LEG;Soft ring - wide dim;106;103;3;Neutral;0.04297,0.45703,0.55078,0.95312;ADD
T;1361243;Glows and sparks;LEG;Soft ring - arc pair;106;103;3;Neutral;0.54297,0.95703,0.55078,0.95312;ADD
T;5152433;Glows and sparks;TWW;Soft star burst;256;256;3;Neutral
A;heartofazeroth-animation-sunburst;Glows and sparks;SL;Soft sunburst;732;749;3;Holy,Gold
A;Neutraltrait-backglow;Glows and sparks;LEG;Soft violet glow;170;169;3;Arcane
A;OBJFX_Glow;Glows and sparks;WOD;Soft white dot glow;64;64;3;Neutral
A;ui-frame-genericplayerchoice-portrait-qualitywhite-01;Glows and sparks;DF;Soft white glow;140;140;3;Neutral
T;5738830;Glows and sparks;TWW;Soft white glow;256;256;3;Neutral
A;ui-frame-cypherchoice-portrait-fx-back-white;Glows and sparks;DF;Soft white orb;118;117;3;Neutral
T;5041544;Glows and sparks;DF;Soft white orb;512;512;3;Neutral
T;6920605;Glows and sparks;MID;Soft white orb;256;256;3;Neutral
A;UI-Achievement-Alert-Background-Mini-Glow;Glows and sparks;SL;Soft white rect glow;314;136;3;Neutral;;ADD
T;4732242;Glows and sparks;DF;Soft white smear;256;128;3;Neutral
A;LoadingScreen-Gradient;Glows and sparks;SL;Soft white vignette;256;256;3;Neutral
A;ChallengeMode-SoftYellowGlow;Glows and sparks;WOD;Soft yellow glow;206;206;3;Gold
T;1513274;Glows and sparks;LEG;Solar lens flare;256;128;3;Holy,Fire
A;shadowlands-landingpage-soulbindsbutton-highlight;Glows and sparks;SL;Soulbind button highlight;482;126;3;Covenant
T;7880170;Glows and sparks;SL;Soulbind teal glow - bright;77;77;3;Soulbind,Shadowlands;0.10156,0.40234,0.10156,0.40234
T;7880170;Glows and sparks;SL;Soulbind teal glow - medium;73;73;3;Soulbind,Shadowlands;0.60938,0.89453,0.10938,0.39453
T;7880170;Glows and sparks;SL;Soulbind teal glow - soft;65;65;3;Soulbind,Shadowlands;0.125,0.37891,0.625,0.87891
T;7880170;Glows and sparks;SL;Soulbind teal glow - faint;45;45;3;Soulbind,Shadowlands;0.66406,0.83984,0.66406,0.83984
A;ui-frame-cypherchoice-portrait-fx-sparkles;Glows and sparks;DF;Sparkle motes;82;72;3;Neutral
T;4696760;Glows and sparks;DF;Violet star sparkle;121;140;3;Arcane;0.13281,0.36914,0.11133,0.38477
T;4696760;Glows and sparks;DF;Prismatic star sparkle;86;92;3;Prismatic;0.67578,0.84375,0.17578,0.35547
A;Spinner_Sparks;Glows and sparks;TWW;Spinner sparks;142;142;3;Gold
T;1729855;Glows and sparks;BFA;Spirit blue glow;128;128;3;Spirit
T;1024944;Glows and sparks;WOD;Star flash;128;128;3;Neutral
A;OBJFX_StarBurst;Glows and sparks;WOD;Star sparkle;64;64;3;Neutral
T;5738831;Glows and sparks;TWW;Star sparkle;128;128;3;Neutral
T;7082581;Glows and sparks;MID;Star sparkles;256;256;3;Celestial
T;4696758;Glows and sparks;DF;Star sparkles (still);116;113;3;Celestial,Arcane;0.76367,0.99023,0.26562,0.48633
T;998942;Glows and sparks;WOD;Sun flare;128;128;3;Holy
A;talents-animations-particles;Glows and sparks;SL;Talent particles;1308;774;3;Neutral
T;4517885;Glows and sparks;DF;Teal crescent glow;256;256;3;Nature
A;ChallengeMode-Runes-SmallCircleGlow;Glows and sparks;LEG;Teal double ring;134;133;3;Arcane
T;1054863;Glows and sparks;WOD;Teal orb;64;64;3;Water
T;6870710;Glows and sparks;SL;Teal orb;512;512;3;Arcane
A;eyeofthejailer-state0-backgroundglow;Glows and sparks;SL;Teal soft glow;214;178;3;Frost
T;5482038;Glows and sparks;TWW;Teal thick ring;256;256;3;Water,Arcane
T;3536046;Glows and sparks;SL;Teal wisp;256;256;3;Necrolord
T;7241600;Glows and sparks;MID;Thin blue ring;256;256;3;Frost
A;ArtifactsFX-YellowRing;Glows and sparks;LEG;Thin glowing ring;50;50;3;Gold
A;ArtifactsFX-YellowRing-Neutral;Glows and sparks;LEG;Thin glowing ring;50;50;3;Gold
T;4629286;Glows and sparks;DF;Thin gold ring;512;512;3;Fire
A;ArtifactsFX-YellowRing-Purple;Glows and sparks;LEG;Thin purple ring;50;50;3;Arcane
A;Cast_Channel_Sparkles_02;Glows and sparks;DF;Tiny gold sparkles;65;17;3;Gold
A;bonusobjectives-bar-starburst;Glows and sparks;LEG;Tiny sparkle;36;36;3;Neutral
T;3948924;Glows and sparks;SL;Tiny sparkle - light wedge;46;48;3;Neutral;0.41797,0.59766,0.08594,0.27344
T;3948924;Glows and sparks;SL;Tiny sparkle - glow dot;90;93;3;Neutral;0.32031,0.67188,0.33203,0.69531
A;CacheToast-Glow;Glows and sparks;WOD;Toast glow frame;286;109;3;Neutral
A;loottoast-sheen;Glows and sparks;WOD;Toast sheen;171;75;3;Neutral
A;jailerstower-animapowerlist-highlight;Glows and sparks;SL;Torghast highlight;45;45;3;Maw,Frost
A;CovenantSanctum-Upgrade-Hover;Glows and sparks;SL;Upgrade Hover;257;56;3;Shadowlands
A;CovenantSanctum-Bag-Glow-Venthyr;Glows and sparks;SL;Venthyr bag glow;204;72;3;Venthyr
A;CovenantChoice-Celebration-VenthyrGlowLine;Glows and sparks;SL;Venthyr glow line;322;18;3;Venthyr
A;covenantchoice-celebration-venthyrglowline-zhcn;Glows and sparks;SL;Venthyr glow line;322;18;3;Venthyr
A;Professions-QualityBar-Flare;Glows and sparks;DF;Vertical flare;26;131;3;Gold
T;4895297;Glows and sparks;DF;Vertical light rays;256;256;3;Neutral;;ADD
A;Mage-ArcaneCharge-SmallSpark;Glows and sparks;LEG;Violet arcane spark;38;39;3;Arcane;;ADD
A;ui-Karesh-highlight-top;Glows and sparks;SL;Violet fan glow;690;300;3;Arcane
T;1661529;Glows and sparks;BFA;Violet portal glow;128;128;3;Arcane;;ADD
A;Darktrait-backglow;Glows and sparks;LEG;Violet soft glow;172;172;3;Shadow,Arcane
T;1368959;Glows and sparks;LEG;Violet star flare;256;256;3;Arcane;;ADD
A;Artifacts-Warlock-Header;Glows and sparks;LEG;Warlock header line;720;92;3;Warlock,Fel,Shadow
A;Artifacts-Warrior-Header;Glows and sparks;LEG;Warrior header line;720;62;3;Warrior,Earth
T;7139325;Glows and sparks;SL;White arc;256;256;3;Neutral
A;greatVault-FX-circGlow;Glows and sparks;MID;White burst glow;271;271;3;Neutral
T;4530250;Glows and sparks;DF;White diamond glow;512;512;3;Neutral
T;7263388;Glows and sparks;MID;White dome glow;256;256;3;Neutral
T;1778005;Glows and sparks;BFA;White energy wedge;128;64;3;Neutral
T;1632950;Glows and sparks;LEG;White fairy sparkle - cross star;33;34;3;Neutral,Holy;0.61719,0.875,0.10156,0.36719
T;1632950;Glows and sparks;LEG;White fairy sparkle - glow dot;26;27;3;Neutral,Holy;0.14844,0.35156,0.64062,0.85156
T;986749;Glows and sparks;WOD;White glow donut;128;128;3;Neutral;;ADD
T;4637418;Glows and sparks;DF;White glow ring;256;256;3;Neutral
A;UI-CooldownManager-VisualAlert-Glow;Glows and sparks;MID;White glow square;61;61;3;Neutral
A;roll100-cardBG-slam-gradient;Glows and sparks;TWW;White gold slam;235;75;3;Holy
T;1724828;Glows and sparks;BFA;White horizontal flare;128;128;3;Neutral
A;AftLevelup-WhiteIconGlow;Glows and sparks;LEG;White icon glow;97;97;3;Neutral
A;loottoast-itemborder-glow;Glows and sparks;WOD;White item glow;68;68;3;Neutral
T;5737271;Glows and sparks;TWW;White lens flare;128;128;3;Neutral
A;greatVault-frame-glow;Glows and sparks;TWW;White octagon glow;129;129;3;Neutral
A;plunderstorm-map-zoneSelected;Glows and sparks;MID;White ring glow;183;183;3;Neutral
A;Adventures-Buff-Heal-Ring;Glows and sparks;WOD;White ring outline;109;109;3;Neutral
T;3570806;Glows and sparks;SL;White ring - glossy;76;90;3;Neutral,Water;0.05859,0.35547,0.02734,0.37891
T;5503848;Glows and sparks;TWW;White soft dot glow;64;64;3;Neutral;;ADD
A;BonusChest-CircleGlow;Glows and sparks;WOD;White soft glow;99;98;3;Neutral
T;1983729;Glows and sparks;BFA;White sparkle - cross star;35;32;3;Neutral,Holy;0.10938,0.38281,0.11719,0.36719
T;1983729;Glows and sparks;BFA;White sparkle - starburst;29;30;2;Neutral,Holy;0.63281,0.85938,0.11719,0.35156
T;1983729;Glows and sparks;BFA;White sparkle - twinkle;24;30;3;Neutral,Holy;0.16406,0.35156,0.625,0.85938
T;1983729;Glows and sparks;BFA;White sparkle - flare streak;37;22;3;Neutral,Holy;0.60938,0.89844,0.66406,0.83594
T;1723052;Glows and sparks;BFA;White sphere;256;256;3;Neutral
T;1033928;Glows and sparks;WOD;White star;64;64;3;Neutral
T;1706325;Glows and sparks;BFA;White star burst;128;128;3;Holy
T;7212005;Glows and sparks;SL;White star burst;256;256;3;Neutral
T;5198909;Glows and sparks;TWW;White star flare;128;128;3;Neutral
T;1601968;Glows and sparks;LEG;White star flash;128;128;3;Neutral;;ADD
A;AftLevelup-WhiteStarBurst;Glows and sparks;LEG;White star sparkle;133;133;3;Neutral
T;7082578;Glows and sparks;MID;White star sparkle - tall;33;50;3;Neutral,Celestial;0.625,0.88281,0.03906,0.42969
T;7082578;Glows and sparks;MID;White star sparkle - round;31;38;3;Neutral,Celestial;0.63281,0.875,0.60156,0.89844
T;2958227;Glows and sparks;BFA;White swirl ring;512;512;3;Neutral
T;1616945;Glows and sparks;LEG;White vertical beam;128;128;3;Neutral
A;Cast_Empowered_OuterGlow;Glows and sparks;DF;Yellow bar outer glow;444;50;3;Gold
A;UI-HUD-ActionBar-Casting-Complete-Glow;Glows and sparks;TWW;Yellow glow ring;93;93;3;Gold
A;charactercreate-ring-select;Glows and sparks;LEG;Yellow glow ring;236;236;3;Gold
T;1398976;Glows and sparks;LEG;Yellow green aura ring;256;256;3;Nature,Holy;;ADD
A;PowerSwirlAnimation-YellowRing;Glows and sparks;SL;Yellow ring;100;100;3;Gold
A;roll100-cardBG-slam;Glows and sparks;TWW;Yellow slam glow;311;119;3;Gold
A;BonusChest-Smoke-Uncommon;Glows and sparks;WOD;Yellow smoke puff;80;80;3;Holy,Nature;;ADD
A;collections-upgradeglow;Glows and sparks;WOD;Yellow square glow;100;100;3;Gold
A;BonusChest-BonusTextGlow;Glows and sparks;WOD;Yellow wide glow;311;61;3;Gold
A;spec-thumbnail-warlock-affliction;Backgrounds and panels;DF;Affliction art;306;186;1;Warlock,Shadow
A;spec-thumbnail-mage-arcane;Backgrounds and panels;DF;Arcane mage art;306;186;1;Mage,Arcane
A;Artifacts-MageArcane-BG;Backgrounds and panels;LEG;Arcane Mage artifact backdrop;896;615;1;Mage,Arcane,Artifact
T;1119948;Backgrounds and panels;LEG;Arcane swirl;512;512;1;Arcane,Shadow
A;UI-Frame-NightFaeChoice-CardParchment;Backgrounds and panels;SL;Ardenweald choice card art;252;464;1;NightFae,Nature,Moon
A;UI-Frame-NightFaeChoice-ScrollingBG;Backgrounds and panels;SL;Ardenweald painted vista;1026;577;1;NightFae,Nature,Moon
A;spec-thumbnail-warrior-arms;Backgrounds and panels;DF;Arms art;306;186;1;Warrior,Frost
A;spec-thumbnail-rogue-assassination;Backgrounds and panels;DF;Assassination art;306;186;1;Rogue,Poison
A;spec-thumbnail-evoker-augmentation;Backgrounds and panels;DF;Augmentation evoker art;306;186;1;Evoker,Dragon,Gold
A;spec-thumbnail-druid-balance;Backgrounds and panels;DF;Balance druid art;306;186;1;Druid,Celestial
A;UI-Frame-KyrianChoice-ScrollingBG;Backgrounds and panels;SL;Bastion painted vista;1026;577;1;Kyrian,Angelic,Holy
A;spec-thumbnail-hunter-beastmastery;Backgrounds and panels;DF;Beast Mastery art;306;186;1;Hunter,Nature
A;spec-thumbnail-deathknight-blood;Backgrounds and panels;DF;Blood DK art;306;186;1;DeathKnight,Blood
T;3525484;Backgrounds and panels;SL;Blue electric water;512;512;1;Frost,Lightning
T;3522953;Backgrounds and panels;SL;Blue energy strands;512;512;1;Frost,Lightning
A;heartofazeroth-animation-titans;Backgrounds and panels;SL;Blue nebula;972;810;1;Celestial,Arcane;;ADD
A;talenttree-mother-background;Backgrounds and panels;SL;Blue nebula backdrop;356;443;1;Celestial,Arcane
T;5055254;Backgrounds and panels;DF;Blue-violet starfield;512;512;1;Celestial
A;spec-thumbnail-monk-brewmaster;Backgrounds and panels;DF;Brewmaster art;306;186;1;Monk,Eastern
T;3522951;Backgrounds and panels;SL;Bright blue strands;512;512;1;Frost,Lightning
T;5358846;Backgrounds and panels;TWW;Dark lava cells;512;512;1;Molten,Fire
A;orderhalltalents-background-deathknight;Backgrounds and panels;LEG;Death Knight order hall talent backdrop;322;382;1;DeathKnight,Blood,ClassHall
T;7178946;Backgrounds and panels;MID;Deep blue crystal facets;2048;2048;1;Frost,Crystal
A;Artifacts-DemonHunter-BG;Backgrounds and panels;LEG;Demon Hunter artifact backdrop;896;615;1;DemonHunter,Fel,Artifact
A;orderhalltalents-background-demonhunter;Backgrounds and panels;LEG;Demon Hunter order hall talent backdrop;322;382;1;DemonHunter,Fel,ClassHall
A;spec-thumbnail-warlock-demonology;Backgrounds and panels;DF;Demonology art;306;186;1;Warlock,Fel,Fire
A;spec-thumbnail-warlock-destruction;Backgrounds and panels;DF;Destruction art;306;186;1;Warlock,Fire
A;spec-thumbnail-evoker-devastation;Backgrounds and panels;DF;Devastation evoker art;306;186;1;Evoker,Dragon,Fire
A;spec-thumbnail-demonhunter-devourer;Backgrounds and panels;DF;Devourer DH art;306;186;1;DemonHunter,Void
A;spec-thumbnail-priest-discipline;Backgrounds and panels;DF;Discipline art;306;186;1;Priest,Holy
A;Artifacts-Druid-BG;Backgrounds and panels;LEG;Druid artifact backdrop;896;615;1;Druid,Nature,Celestial,Artifact
A;orderhalltalents-background-druid;Backgrounds and panels;LEG;Druid order hall talent backdrop;322;382;1;Druid,Nature,ClassHall
A;spec-thumbnail-shaman-elemental;Backgrounds and panels;DF;Elemental shaman art;306;186;1;Shaman,Storm,Fire
A;spec-thumbnail-shaman-enhancement;Backgrounds and panels;DF;Enhancement art;306;186;1;Shaman,Storm
A;spec-thumbnail-druid-feral;Backgrounds and panels;DF;Feral druid art;306;186;1;Druid,Nature
A;spec-thumbnail-mage-fire;Backgrounds and panels;DF;Fire mage art;306;186;1;Mage,Fire
T;4662852;Backgrounds and panels;DF;Flowing fire;512;512;1;Fire
A;Artifacts-DeathKnightFrost-BG;Backgrounds and panels;LEG;Frost Death Knight artifact backdrop;896;615;1;DeathKnight,Frost,Artifact
A;spec-thumbnail-deathknight-frost;Backgrounds and panels;DF;Frost DK art;306;186;1;DeathKnight,Frost
A;spec-thumbnail-mage-frost;Backgrounds and panels;DF;Frost mage art;306;186;1;Mage,Frost
A;spec-thumbnail-warrior-fury;Backgrounds and panels;DF;Fury art;306;186;1;Warrior,Fire
T;4294797;Backgrounds and panels;DF;Gold filigree lattice;512;512;1;Gold,Holy
T;4279728;Backgrounds and panels;DF;Gold knotwork;512;512;1;Gold,Tribal
A;spec-thumbnail-druid-guardian;Backgrounds and panels;DF;Guardian druid art;306;186;1;Druid,Earth
A;spec-thumbnail-demonhunter-havoc;Backgrounds and panels;DF;Havoc DH art;306;186;1;DemonHunter,Fel
A;spec-thumbnail-paladin-holy;Backgrounds and panels;DF;Holy paladin art;306;186;1;Paladin,Holy
A;spec-thumbnail-priest-holy;Backgrounds and panels;DF;Holy priest art;306;186;1;Priest,Holy
A;talenttree-horde-background;Backgrounds and panels;WOD;Horde war banner panel;341;506;1;Horde
A;talenttree-horrificvision-background;Backgrounds and panels;WOD;Horrific vision eye backdrop;640;740;1;Void,Gold
A;Artifacts-Hunter-BG;Backgrounds and panels;LEG;Hunter artifact backdrop;896;615;1;Hunter,Nature,Artifact
A;orderhalltalents-background-hunter;Backgrounds and panels;LEG;Hunter order hall talent backdrop;322;382;1;Hunter,ClassHall
A;charactercreate-startingzone-deathknight-alliedraces;Backgrounds and panels;SL;Icecrown start;1022;664;1;DeathKnight,Frost
A;orderhalltalents-background-mage;Backgrounds and panels;LEG;Mage order hall talent backdrop;322;382;1;Mage,Arcane,ClassHall
A;spec-thumbnail-hunter-marksmanship;Backgrounds and panels;DF;Marksmanship art;306;186;1;Hunter
A;spec-thumbnail-monk-mistweaver;Backgrounds and panels;DF;Mistweaver art;306;186;1;Monk,Eastern,Nature
T;1387805;Backgrounds and panels;LEG;Molten lava cells;256;256;1;Molten,Fire
A;Artifacts-Monk-BG;Backgrounds and panels;LEG;Monk artifact backdrop;896;615;1;Monk,Eastern,Artifact
A;orderhalltalents-background-monk;Backgrounds and panels;LEG;Monk order hall talent backdrop;322;382;1;Monk,Eastern,ClassHall
A;Full_Layout_Artisinal_Garden_Evening;Backgrounds and panels;MID;Moon in night clouds;162;162;1;Celestial
A;spec-thumbnail-rogue-outlaw;Backgrounds and panels;DF;Outlaw art;306;186;1;Rogue,Naval
A;Artifacts-Paladin-BG;Backgrounds and panels;LEG;Paladin artifact backdrop;896;615;1;Paladin,Holy,Artifact
A;orderhalltalents-background-paladin;Backgrounds and panels;LEG;Paladin order hall talent backdrop;322;382;1;Paladin,Holy,ClassHall
T;7148190;Backgrounds and panels;MID;Pink nebula;256;256;1;Celestial,Arcane
T;7154844;Backgrounds and panels;SL;Pink teal nebula;256;256;1;Celestial,Arcane
A;spec-thumbnail-evoker-preservation;Backgrounds and panels;DF;Preservation evoker art;306;186;1;Evoker,Dragon,Nature
A;Artifacts-Priest-BG;Backgrounds and panels;LEG;Priest artifact backdrop;896;615;1;Priest,Holy,Artifact
A;orderhalltalents-background-priest;Backgrounds and panels;LEG;Priest order hall talent backdrop;322;382;1;Priest,Holy,ClassHall
A;spec-thumbnail-paladin-protection;Backgrounds and panels;DF;Protection paladin art;306;186;1;Paladin,Holy,Gold
A;spec-thumbnail-warrior-protection;Backgrounds and panels;DF;Protection warrior art;306;186;1;Warrior,Fire,Metal
T;4703693;Backgrounds and panels;DF;Purple lava veins;1024;1024;1;Void,Arcane
T;1596462;Backgrounds and panels;LEG;Purple nebula;512;512;1;Celestial,Arcane
T;4696764;Backgrounds and panels;DF;Purple starry galaxy;256;256;1;Celestial,Arcane
A;azeritereforger-background;Backgrounds and panels;BFA;Reforger void panel;323;197;1;Void,Arcane,Titan
A;spec-thumbnail-druid-restoration;Backgrounds and panels;DF;Restoration druid art;306;186;1;Druid,Nature
A;spec-thumbnail-shaman-restoration;Backgrounds and panels;DF;Restoration shaman art;306;186;1;Shaman,Water
A;spec-thumbnail-paladin-retribution;Backgrounds and panels;DF;Retribution art;306;186;1;Paladin,Holy
A;UI-Frame-VenthyrChoice-ScrollingBG;Backgrounds and panels;SL;Revendreth painted vista;1026;577;1;Venthyr,Spooky
A;Artifacts-Rogue-BG;Backgrounds and panels;LEG;Rogue artifact backdrop;896;615;1;Rogue,Shadow,Artifact
A;orderhalltalents-background-rogue;Backgrounds and panels;LEG;Rogue order hall talent backdrop;322;382;1;Rogue,Shadow,ClassHall
A;spec-thumbnail-priest-shadow;Backgrounds and panels;DF;Shadow priest art;306;186;1;Priest,Shadow,Void
A;Artifacts-PriestShadow-BG;Backgrounds and panels;LEG;Shadow Priest artifact backdrop;896;615;1;Priest,Shadow,Void,Artifact
A;Artifacts-Shaman-BG;Backgrounds and panels;LEG;Shaman artifact backdrop;896;615;1;Shaman,Water,Earth,Artifact
A;orderhalltalents-background-shaman;Backgrounds and panels;LEG;Shaman order hall talent backdrop;322;382;1;Shaman,Storm,ClassHall
A;Soulbinds_Background_Activate;Backgrounds and panels;SL;Soulbinds backdrop activated;888;876;1;Soulbind,Covenant,Arcane
T;6043566;Backgrounds and panels;MID;Starry nebula;256;256;1;Celestial,Arcane
A;spec-thumbnail-rogue-subtlety;Backgrounds and panels;DF;Subtlety art;306;186;1;Rogue,Shadow
A;spec-thumbnail-hunter-survival;Backgrounds and panels;DF;Survival art;306;186;1;Hunter,Tribal
A;_GarrMissionLocation-Maw-Mid;Backgrounds and panels;SL;The Maw vista;1024;285;1;Landscape,Maw,Shadow
T;2416635;Backgrounds and panels;BFA;Tiger loa stripes;512;512;1;Voodoo,Fire
A;talents-animations-titans;Backgrounds and panels;SL;Titan blue nebula;972;810;1;Titan,Celestial,Arcane;;ADD
A;spec-thumbnail-deathknight-unholy;Backgrounds and panels;DF;Unholy DK art;306;186;1;DeathKnight,Plague
A;spec-thumbnail-demonhunter-vengeance;Backgrounds and panels;DF;Vengeance DH art;306;186;1;DemonHunter,Fel,Arcane
T;5143623;Backgrounds and panels;TWW;Violet magma cells;512;512;1;Void,Molten
T;1776826;Backgrounds and panels;BFA;Void elf starry scene;256;256;1;VoidElf,Void,Celestial
A;charactercreate-startingzone-voidelf;Backgrounds and panels;SL;Void elf start;1022;664;1;Void,Celestial
A;Artifacts-Warlock-BG;Backgrounds and panels;LEG;Warlock artifact backdrop;896;615;1;Warlock,Fel,Shadow,Artifact
A;orderhalltalents-background-warlock;Backgrounds and panels;LEG;Warlock order hall talent backdrop;322;382;1;Warlock,Fel,ClassHall
A;Artifacts-Warrior-BG;Backgrounds and panels;LEG;Warrior artifact backdrop;896;615;1;Warrior,Earth,Artifact
A;orderhalltalents-background-warrior;Backgrounds and panels;LEG;Warrior order hall talent backdrop;322;382;1;Warrior,Fire,ClassHall
A;spec-thumbnail-monk-windwalker;Backgrounds and panels;DF;Windwalker art;306;186;1;Monk,Eastern
T;5550898;Backgrounds and panels;TWW;Acid swirl;256;256;2;Poison,Fel
A;talents-background-warlock-affliction;Backgrounds and panels;DF;Affliction talent backdrop;1612;774;2;Warlock,Shadow
A;Professions-Recipe-Background-Alchemy;Backgrounds and panels;DF;Alchemy embossed panel;675;548;2;Profession,Parchment
A;talenttree-alliance-background;Backgrounds and panels;WOD;Alliance banner backdrop;341;506;2;Alliance
A;AllianceScenario-TrackerHeader;Backgrounds and panels;BFA;Alliance blue header;243;77;2;Alliance
A;loottoast-bg-alliance;Backgrounds and panels;WOD;Alliance loot toast;278;98;2;Alliance,Gold
A;UI-Frame-Alliance-CardParchment;Backgrounds and panels;BFA;Alliance parchment card;254;439;2;Parchment,Alliance
A;pvpqueue-background-casual-alliance;Backgrounds and panels;BFA;Alliance PvP art;387;291;2;Alliance
A;QuestBG-Alliance;Backgrounds and panels;LEG;Alliance quest parchment;299;407;2;Parchment,Alliance
A;pvprated-loottoast-bg-alliance;Backgrounds and panels;LEG;Alliance rated toast;277;113;2;Alliance,Gold
A;UI-Frame-Alliance-BackgroundTile;Backgrounds and panels;BFA;Alliance stone tile;256;256;2;Alliance,Stone
A;_GarrMissionLocation-TownAlliance-Back;Backgrounds and panels;WOD;Alliance town;1024;285;2;Landscape,Alliance
A;BFA-mission-complete-background-Alliance;Backgrounds and panels;BFA;Alliance war room;690;333;2;Alliance,Interior
T;7385643;Backgrounds and panels;MID;Amber fire swirl;256;256;2;Gold,Fire
T;7834246;Backgrounds and panels;MID;Amber honeycomb;512;512;2;Gold,Nature
T;7967530;Backgrounds and panels;MID;Amber molten blobs;512;512;2;Gold,Molten
T;5795828;Backgrounds and panels;TWW;Ancestral cloud curls;256;256;2;Spirit,Smoke
T;7411641;Backgrounds and panels;MID;Aqua swirl lines;256;256;2;Frost,Water
A;_GarrMissionLocation-ArathiHighlands-Mid;Backgrounds and panels;WOD;Arathi Highlands vista;1024;285;2;Landscape,Nature
T;2529773;Backgrounds and panels;BFA;Arcane cloud ring;256;256;2;Arcane
T;1561710;Backgrounds and panels;LEG;Arcane electric liquid;256;256;2;Arcane
T;4329659;Backgrounds and panels;DF;Arcane marbled energy;256;256;2;Arcane
T;1715470;Backgrounds and panels;BFA;Arcane starfield;256;256;2;Celestial,Arcane;;ADD
T;982955;Backgrounds and panels;WOD;Arcane starfield;256;256;2;Celestial,Arcane
A;talents-background-mage-arcane;Backgrounds and panels;DF;Arcane talent backdrop;1612;774;2;Mage,Arcane
T;1096603;Backgrounds and panels;WOD;Arcane wispy dirt;128;128;2;Arcane
T;2735674;Backgrounds and panels;BFA;Arcane wispy magic;512;512;2;Arcane
A;delve-entrance-background-Archival-Assault;Backgrounds and panels;TWW;Archival delve scene;584;384;2;Arcane,Interior
A;_GarrMissionLocation-Ardenweald-Mid;Backgrounds and panels;SL;Ardenweald vista;1024;285;2;Landscape,NightFae
T;1541422;Backgrounds and panels;LEG;Argus dark rock;1024;1024;2;Void,Shadow
T;1541421;Backgrounds and panels;LEG;Argus purple rock;1024;1024;2;Void,Titan
A;_GarrMissionLocation-Argus-Mid;Backgrounds and panels;LEG;Argus vista;1024;285;2;Landscape,Fel
A;talents-background-warrior-arms;Backgrounds and panels;DF;Arms talent backdrop;1612;774;2;Warrior
A;_GarrMissionLocation-Ashenvale-Mid;Backgrounds and panels;WOD;Ashenvale vista;1024;285;2;Landscape,Nature
A;talents-background-rogue-assassination;Backgrounds and panels;DF;Assassination talent backdrop;1612;774;2;Rogue,Poison
T;6383301;Backgrounds and panels;MID;Astral blue-pink marble;512;512;2;Celestial,Arcane
A;talents-background-evoker-augmentation;Backgrounds and panels;DF;Augmentation talent backdrop;1612;774;2;Evoker,Dragon
T;1983747;Backgrounds and panels;BFA;Azerite gold mist;256;256;2;Gold,Holy
T;2168545;Backgrounds and panels;BFA;Azerite gold wisps;128;128;2;Gold,Titan
A;LootToast-Azerite;Backgrounds and panels;BFA;Azerite loot toast;277;98;2;Azerite,Gold
A;Azerite-Background;Backgrounds and panels;BFA;Azerite ring backdrop;1033;1022;2;Azerite
A;_GarrMissionLocation-Azshara-Mid;Backgrounds and panels;WOD;Azshara vista;1024;285;2;Landscape,Nature
A;_GarrMissionLocation-Azsuna-Mid;Backgrounds and panels;WOD;Azsuna vista;1024;285;2;Landscape,Arcane
A;talents-background-druid-balance;Backgrounds and panels;DF;Balance talent backdrop;1612;774;2;Druid,Celestial
T;1336404;Backgrounds and panels;LEG;Bark;512;512;2;Nature,Earth
A;_GarrMissionLocation-Bastion-Mid;Backgrounds and panels;SL;Bastion vista;1024;285;2;Landscape,Kyrian
A;accountupgradebanner-bfa;Backgrounds and panels;BFA;Battle for Azeroth art;200;134;2;Alliance,Horde
A;chromietime-portrait-small-battleforazeroth;Backgrounds and panels;SL;Battle for Azeroth scene;312;173;2;Landscape,Alliance,Horde
A;talents-background-hunter-beastmastery;Backgrounds and panels;DF;Beast Mastery talent backdrop;1612;774;2;Hunter,Nature
A;belameth_meetingroom;Backgrounds and panels;MID;Belameth blue chamber;162;162;2;Arcane,Interior,Water
A;belameth_templeroom;Backgrounds and panels;MID;Belameth blue chamber;162;162;2;Arcane,Interior,Water
T;1728329;Backgrounds and panels;BFA;Black-red death magic;256;256;2;Blood,Shadow
A;_GarrMissionLocation-BlackrockMountain-Back;Backgrounds and panels;WOD;Blackrock fiery sky;1024;285;2;Fire,Molten
T;1120190;Backgrounds and panels;LEG;Blackrock Foundry loading art;1024;1024;2;Fire,Metal,Horde
A;_GarrMissionLocation-BlackrockMountain-Mid;Backgrounds and panels;WOD;Blackrock Mountain vista;1024;285;2;Landscape,Fire,Molten
A;Professions-Recipe-Background-Blacksmithing;Backgrounds and panels;DF;Blacksmithing embossed panel;675;548;2;Profession,Parchment
A;talents-background-deathknight-blood;Backgrounds and panels;DF;Blood DK talent backdrop;1612;774;2;DeathKnight,Blood
A;transmog-background-race-bloodelf;Backgrounds and panels;LEG;Blood elf scene panel;294;494;2;BloodElf,Silvermoon
A;charactercreate-startingzone-bloodelf;Backgrounds and panels;SL;Blood elf start;1022;664;2;BloodElf,Holy
T;1601220;Backgrounds and panels;LEG;Blood fel veins;512;512;2;Blood
T;1028889;Backgrounds and panels;WOD;Blood marble swirl;512;512;2;Blood,Shadow
T;1545353;Backgrounds and panels;LEG;Blood pyroclastic cloud;128;128;2;Blood,Smoke
T;2067372;Backgrounds and panels;BFA;Blood slime;256;256;2;Blood
T;2036871;Backgrounds and panels;BFA;Blood troll goop;256;256;2;Blood,Troll
T;1778004;Backgrounds and panels;BFA;Blood vein network;256;256;2;Blood
T;1452781;Backgrounds and panels;LEG;Blood veins;256;256;2;Blood
T;1601200;Backgrounds and panels;LEG;Blood wisps;256;256;2;Blood
T;5634028;Backgrounds and panels;TWW;Bloodthorn roots;256;256;2;Blood,Nature
T;1576963;Backgrounds and panels;LEG;Blue arcane wisps;256;256;2;Frost,Water
T;1113697;Backgrounds and panels;LEG;Blue blood splat pattern;256;256;2;Water,Blood
T;1028890;Backgrounds and panels;WOD;Blue caustics;256;256;2;Water
T;1346448;Backgrounds and panels;LEG;Blue cobble cells;512;512;2;Arcane,Earth
T;1775785;Backgrounds and panels;BFA;Blue constellation lines;512;512;2;Celestial,Frost
T;5098774;Backgrounds and panels;DF;Blue crystal cave;512;512;2;Crystal,Frost
T;1282254;Backgrounds and panels;LEG;Blue crystal facets;512;512;2;Crystal
T;7111317;Backgrounds and panels;MID;Blue crystal ice;512;512;2;Frost,Crystal
T;1503342;Backgrounds and panels;LEG;Blue double wisps;128;128;2;Arcane,Frost
T;7289902;Backgrounds and panels;MID;Blue electric caustics;512;512;2;Arcane,Lightning
T;1273154;Backgrounds and panels;LEG;Blue electric liquid;256;256;2;Lightning,Arcane
T;982918;Backgrounds and panels;WOD;Blue electric liquid;256;256;2;Storm,Arcane
T;6378469;Backgrounds and panels;TWW;Blue electric veins;256;256;2;Arcane,Storm
T;7263390;Backgrounds and panels;MID;Blue electric veins;512;512;2;Arcane,Lightning
T;942429;Backgrounds and panels;WOD;Blue fire;128;128;2;Frost,Arcane
T;2160757;Backgrounds and panels;BFA;Blue flames;256;256;2;Frost,Arcane
T;6190029;Backgrounds and panels;MID;Blue flames;256;256;2;Frost,Arcane
T;7476876;Backgrounds and panels;MID;Blue glowing goo;256;256;2;Water,Void
T;6730405;Backgrounds and panels;MID;Blue hall portal vignette;512;512;2;Arcane
T;1307015;Backgrounds and panels;LEG;Blue hex shield grid;256;256;2;Tech,Arcane
T;4281042;Backgrounds and panels;DF;Blue ice veins;256;256;2;Frost
T;1694421;Backgrounds and panels;BFA;Blue lava goop;256;256;2;Arcane,Water
T;2109771;Backgrounds and panels;BFA;Blue lava veins;256;256;2;Arcane,Frost
T;4563829;Backgrounds and panels;DF;Blue ley crystals;1024;1024;2;Crystal,Arcane
T;1954167;Backgrounds and panels;BFA;Blue lightning cells;256;256;2;Storm,Frost
T;5795830;Backgrounds and panels;TWW;Blue lightning cracks;256;256;2;Lightning,Frost
T;4627230;Backgrounds and panels;DF;Blue lightning field;256;256;2;Storm,Frost
T;1237658;Backgrounds and panels;LEG;Blue lightning web;256;256;2;Lightning,Arcane;;ADD
T;3155089;Backgrounds and panels;SL;Blue line weave;256;256;2;Kyrian
T;3166272;Backgrounds and panels;SL;Blue line weave;512;512;2;Kyrian
T;5869149;Backgrounds and panels;TWW;Blue purple swirl;512;512;2;Arcane,Void
T;1503345;Backgrounds and panels;LEG;Blue pyroclastic cloud;128;128;2;Water
T;6180176;Backgrounds and panels;MID;Blue rain streaks;256;256;2;Water,Frost
A;honorsystem-prestige-laurel-bg-alliance;Backgrounds and panels;LEG;Blue silk disc;134;134;2;Alliance
T;3525486;Backgrounds and panels;SL;Blue sky clouds;256;256;2;Frost,Celestial
T;7082242;Backgrounds and panels;MID;Blue sparkle field;2048;2048;2;Celestial,Arcane
T;7452979;Backgrounds and panels;MID;Blue starfield;512;512;2;Celestial
T;4741749;Backgrounds and panels;DF;Blue starry sky;512;512;2;Celestial,Void
T;6890483;Backgrounds and panels;MID;Blue starry wisps;256;256;2;Celestial,Frost
T;3617039;Backgrounds and panels;SL;Blue strand weave;512;512;2;Water,Arcane
T;3487162;Backgrounds and panels;SL;Blue streak lines;512;512;2;Water,Frost
T;6874947;Backgrounds and panels;MID;Blue swirl wisps;256;256;2;Arcane,Water
T;1983727;Backgrounds and panels;BFA;Blue urn mist;256;256;2;Spirit,Water
T;7143558;Backgrounds and panels;MID;Blue violet molten energy;256;256;2;Arcane,Void
T;6383340;Backgrounds and panels;MID;Blue void cells;256;256;2;Void
T;2144015;Backgrounds and panels;BFA;Blue void cracks;256;256;2;Void
T;5911392;Backgrounds and panels;TWW;Blue void goo;256;256;2;Void,Water
T;2123188;Backgrounds and panels;BFA;Blue void holes;256;256;2;Void,Arcane
T;2160759;Backgrounds and panels;BFA;Blue water;512;512;2;Water
T;2530674;Backgrounds and panels;BFA;Blue water bands;256;256;2;Water,Frost
T;7411659;Backgrounds and panels;MID;Blue water strands;512;512;2;Water,Frost
T;4696768;Backgrounds and panels;DF;Blue water swirl;512;512;2;Water
T;7339122;Backgrounds and panels;MID;Blue water with gold;128;128;2;Water,Gold
T;7241601;Backgrounds and panels;MID;Blue wispy strands;512;512;2;Frost,Spirit
T;7013275;Backgrounds and panels;MID;Blue-teal marble;256;256;2;Water,Arcane
T;6653636;Backgrounds and panels;MID;Blue-violet bubble veins;256;256;2;Arcane,Void
T;1671763;Backgrounds and panels;BFA;Blue-violet chunky energy;256;256;2;Arcane
T;1373151;Backgrounds and panels;LEG;Blue-violet electric liquid;256;256;2;Arcane
T;4741753;Backgrounds and panels;DF;Blue-violet marble;512;512;2;Void,Arcane
T;4881345;Backgrounds and panels;DF;Blue-violet marble swirl;512;512;2;Arcane,Water
T;1269416;Backgrounds and panels;LEG;Blue-violet starry veins;256;256;2;Arcane
T;1626059;Backgrounds and panels;LEG;Blue-violet veins;256;256;2;Arcane
T;4741752;Backgrounds and panels;DF;Blue-violet wisps;512;512;2;Arcane,Void
T;1778125;Backgrounds and panels;BFA;Blue-white lightning web;256;256;2;Lightning
T;6076653;Backgrounds and panels;MID;Bone cell pattern;1024;1024;2;Spooky
T;1373145;Backgrounds and panels;LEG;Bone wall;512;512;2;Undead,Spooky
A;book-bg;Backgrounds and panels;LEG;Book parchment page;486;494;2;Parchment
A;talents-background-monk-brewmaster;Backgrounds and panels;DF;Brewmaster talent backdrop;1612;774;2;Monk,Eastern
T;6653635;Backgrounds and panels;MID;Bright blue electric;256;256;2;Frost,Lightning
T;1583022;Backgrounds and panels;LEG;Bright fel creep;512;512;2;Fel
T;1807129;Backgrounds and panels;BFA;Bright fire energy;256;256;2;Fire
T;7114251;Backgrounds and panels;MID;Bright flame tile;256;256;2;Fire
A;legionmission-background-combatally;Backgrounds and panels;LEG;Broken Isles map;918;619;2;Map,Parchment
A;_GarrMissionLocation-Legion-Mid;Backgrounds and panels;LEG;Broken Shore vista;1024;285;2;Landscape,Fel
A;Ritual-Sites-Background-BrokenThrone;Backgrounds and panels;MID;Broken Throne ritual scene;584;384;2;Void,Shadow
A;accountupgradebanner-bc;Backgrounds and panels;WOD;Burning Crusade art;198;99;2;Fel,BloodElf
A;ChromieTime-Portrait-Small-BurningCrusade;Backgrounds and panels;SL;Burning Crusade dark portal;312;173;2;Fel
A;CampCollection-BG-image5;Backgrounds and panels;MID;Camp fiery stage;214;173;2;Fire,Interior
A;CampCollection-BG-image6;Backgrounds and panels;MID;Camp purple vortex;214;173;2;Void,Arcane
A;thewarwithin-majorfactions-candle-background;Backgrounds and panels;SL;Candle cavern scene;820;578;2;KhazAlgar,Fire
T;7010310;Backgrounds and panels;MID;Carved stone with teal glow;1024;1024;2;Earth,Arcane
T;2495180;Backgrounds and panels;BFA;Carved swirl stone;512;512;2;Stone,NightElf
T;1445065;Backgrounds and panels;LEG;Carved totem wood;256;256;2;Tribal,Nature
A;warboard-background;Backgrounds and panels;BFA;Carved war table wood;597;502;2;Wood
A;accountupgradebanner-cataclysm;Backgrounds and panels;WOD;Cataclysm Deathwing art;200;140;2;Fire,Dragon
A;ChromieTime-Portrait-Small-Cataclysm;Backgrounds and panels;SL;Cataclysm scene;312;173;2;Fire,Landscape
A;Dragonflight-MajorFactions-Centaur-Background;Backgrounds and panels;DF;Centaur faction backdrop;820;578;2;Dragonflight,Landscape
T;6214905;Backgrounds and panels;MID;Chromatic streaks;512;512;2;Arcane
T;1671274;Backgrounds and panels;LEG;Chromie order hall art;512;512;2;ClassHall,Bronze
A;talenttree-chromie-background;Backgrounds and panels;WOD;Chromie time backdrop;322;438;2;Bronze,Celestial
A;ClassHall_InfoBoxMission-BackgroundTile;Backgrounds and panels;LEG;Class hall dark tile;256;256;2;ClassHall,Stone
A;ClassHall_StoneFrame-BackgroundTile;Backgrounds and panels;LEG;Class hall stone tile;256;256;2;ClassHall,Stone
T;3450737;Backgrounds and panels;SL;Classic quest parchment;512;512;2;Parchment
A;Full_Layout_Artisinal_Garden_Daylight;Backgrounds and panels;MID;Cloudy mountain sky;162;162;2;Celestial,Landscape
A;delve-entrance-background-collegiate-calamity;Backgrounds and panels;TWW;Collegiate delve scene;584;384;2;Celestial,Arcane
T;1706258;Backgrounds and panels;BFA;Consecrated gold ground;512;512;2;Holy
T;1707361;Backgrounds and panels;BFA;Consecrated ground cells;512;512;2;Holy,Gold
T;1248078;Backgrounds and panels;LEG;Consecration crackle tile;256;256;2;Holy,Gold
A;queensconservatory-bg;Backgrounds and panels;WOD;Conservatory panel;344;166;2;Nature,Arcane
A;Professions-Recipe-Background-Cooking;Backgrounds and panels;DF;Cooking embossed panel;675;548;2;Profession,Parchment
A;Cleanse-reforger-background;Backgrounds and panels;BFA;Cosmic reforger panel;337;210;2;Celestial,Arcane
T;3500428;Backgrounds and panels;SL;Covenant quest parchment;512;512;2;Parchment,Covenant
T;1103340;Backgrounds and panels;LEG;Crimson gold swirls;512;512;2;Blood,Fire
T;4876484;Backgrounds and panels;DF;Crimson lava cells;512;512;2;Blood,Molten
T;7411642;Backgrounds and panels;MID;Crimson molten energy;256;256;2;Blood,Fire
T;1344282;Backgrounds and panels;LEG;Crusted lava;256;256;2;Fire,Molten
T;6730470;Backgrounds and panels;MID;Crypt portal vignette;512;512;2;Nature,Spooky
T;2202649;Backgrounds and panels;BFA;Cyan blobs;256;256;2;Frost,Water
T;1558864;Backgrounds and panels;LEG;Cyan electric liquid;256;256;2;Arcane,Frost
T;5857269;Backgrounds and panels;TWW;Cyan electric web;512;512;2;Frost,Lightning
T;6653640;Backgrounds and panels;MID;Cyan energy flow;256;256;2;Frost,Arcane
T;1716964;Backgrounds and panels;BFA;Cyan flame wall;256;256;2;Water,Frost
T;1723069;Backgrounds and panels;BFA;Cyan geometric crystal;512;512;2;Frost,Crystal,Titan
T;1024945;Backgrounds and panels;WOD;Cyan lightning web;256;256;2;Storm,Frost
T;6653634;Backgrounds and panels;MID;Cyan sigil veins;256;256;2;Frost,Arcane
T;6890482;Backgrounds and panels;MID;Cyan sparkle;256;256;2;Water,Arcane
T;1662143;Backgrounds and panels;BFA;Cyan tide waves;512;512;2;Water
T;1543838;Backgrounds and panels;LEG;Cyan to magenta wisps;256;256;2;Arcane
T;8162643;Backgrounds and panels;MID;Cyan water caustics;256;256;2;Water
T;1616116;Backgrounds and panels;LEG;Cyan wisps;256;256;2;Frost,Water
T;1616689;Backgrounds and panels;LEG;Cyan wispy energy;128;128;2;Frost,Lightning
T;1385642;Backgrounds and panels;LEG;Cyan-blue wisps;128;128;2;Arcane,Water
T;3073480;Backgrounds and panels;SL;Cyan-white strands;512;512;2;Frost,Water
A;cypher-customization-background;Backgrounds and panels;WOD;Cypher console panel;666;372;2;Progenitor
A;cyphertalents-background;Backgrounds and panels;WOD;Cypher talents panel;730;524;2;Progenitor
A;Ritual-Sites-Background-Daggerspine;Backgrounds and panels;MID;Daggerspine ritual scene;584;384;2;Nature,Water
A;_GarrMissionLocation-Dalaran-Mid;Backgrounds and panels;WOD;Dalaran vista;1024;285;2;Landscape,Arcane
T;7318874;Backgrounds and panels;MID;Dark blue crystal shards;512;512;2;Crystal,Void
T;2030526;Backgrounds and panels;BFA;Dark blue flame tile;256;256;2;Void,Shadow
T;7241613;Backgrounds and panels;MID;Dark blue liquid swirl;512;512;2;Void,Water
T;7112366;Backgrounds and panels;MID;Dark blue nebula;256;256;2;Void,Celestial;;ADD
A;Forge-Background;Backgrounds and panels;LEG;Dark carved panel;460;615;2;Neutral
A;communities-widebackground;Backgrounds and panels;BFA;Dark dragon panel;613;336;2;Shadow,Dragon
A;UI-Frame-CypherChoice-CardParchment-Style1;Backgrounds and panels;DF;Dark gold-edged card;292;573;2;Titan,Gold
T;6160024;Backgrounds and panels;MID;Dark green swirl;256;256;2;Nature,Poison
T;3948226;Backgrounds and panels;SL;Dark grey strands;512;512;2;Shadow,Void
A;AlliedRace-UnlockingFrame-ModelBackground-DarkIronDwarf;Backgrounds and panels;BFA;Dark Iron backdrop;314;578;2;DarkIron,Fire
T;2054328;Backgrounds and panels;BFA;Dark Iron forge scene;256;256;2;DarkIron,Fire,Molten
A;charactercreate-startingzone-darkirondwarf;Backgrounds and panels;SL;Dark Iron start;1022;664;2;DarkIron,Fire,Molten
T;5751475;Backgrounds and panels;TWW;Dark navy marble;512;512;2;Void,Shadow
T;4696850;Backgrounds and panels;DF;Dark navy smoke swirl;512;512;2;Void,Shadow
T;5207556;Backgrounds and panels;TWW;Dark portal swirl;512;512;2;Void,Arcane
T;1728327;Backgrounds and panels;BFA;Dark red cloud tile;512;512;2;Blood,Shadow
T;5684959;Backgrounds and panels;TWW;Dark red swirl;1024;1024;2;Blood,Shadow
T;3311418;Backgrounds and panels;SL;Dark red vines;512;512;2;Venthyr,Blood
T;6905848;Backgrounds and panels;MID;Dark rock with blue sparks;512;512;2;Stone,Void
T;7082560;Backgrounds and panels;MID;Dark rock with violet sparks;512;512;2;Stone,Void
A;legendaryscrapper-background;Backgrounds and panels;DF;Dark runic machine panel;323;194;2;Shadow,Runic
T;6730859;Backgrounds and panels;MID;Dark spires portal vignette;512;512;2;Void
T;1729856;Backgrounds and panels;BFA;Dark spirit cloud tile;128;128;2;Shadow,Frost
T;6105012;Backgrounds and panels;MID;Dark starry horizon;512;256;2;Celestial,Shadow
T;6730483;Backgrounds and panels;MID;Dark tower portal vignette;512;512;2;Fire,Shadow
T;5857660;Backgrounds and panels;TWW;Dark violet swirl;512;512;2;Void,Arcane
T;796721;Backgrounds and panels;WOD;Dark water cells;256;256;2;Water,Void
A;scoreboard-background-warfronts-darkshore-alliance;Backgrounds and panels;BFA;Darkshore night vista;1022;602;2;Landscape,Celestial,Nature
A;_GarrMissionLocation-Darkshore-Mid;Backgrounds and panels;WOD;Darkshore vista;1024;285;2;Landscape,Nature
A;dressingroom-background-deathknight;Backgrounds and panels;BFA;Death Knight dressing room;478;500;2;DeathKnight,Frost
A;legionmission-complete-background-deathknight;Backgrounds and panels;LEG;Death Knight order hall scene;690;333;2;DeathKnight,Frost,ClassHall
A;UI-Character-Info-DeathKnight-BG;Backgrounds and panels;LEG;Death Knight panel;197;355;2;DeathKnight
A;charactercreate-startingzone-deathknight;Backgrounds and panels;SL;Death Knight start;1022;664;2;DeathKnight,Frost
T;5656373;Backgrounds and panels;TWW;Deep blue caustics;256;256;2;Arcane,Void
T;3225617;Backgrounds and panels;SL;Deep blue electric;256;256;2;Arcane
T;2126803;Backgrounds and panels;BFA;Deep blue flames;256;256;2;Void
T;3307829;Backgrounds and panels;SL;Deep blue liquid bands;256;256;2;Water,Arcane
T;6372435;Backgrounds and panels;MID;Deep blue liquid swirl;256;256;2;Water,Arcane
T;6795007;Backgrounds and panels;MID;Deep blue starfield;512;512;2;Celestial,Void
T;2066112;Backgrounds and panels;BFA;Deep blue veins;256;256;2;Arcane,Frost
T;3307831;Backgrounds and panels;SL;Deep blue waves;256;256;2;Void,Water
T;5246366;Backgrounds and panels;TWW;Deep green swirls;512;512;2;Nature,Plague
T;6076643;Backgrounds and panels;MID;Defile cells;256;256;2;Shadow,Poison
A;delves-companion-background;Backgrounds and panels;TWW;Delve companion panel;336;460;2;Delves,Earthen
A;delves-dashboard-background;Backgrounds and panels;TWW;Delves dashboard scene;551;401;2;Delves,Shadow
A;dressingroom-background-demonhunter;Backgrounds and panels;BFA;Demon Hunter dressing room;478;500;2;DemonHunter,Fel
A;legionmission-complete-background-demonhunter;Backgrounds and panels;LEG;Demon Hunter order hall scene;690;333;2;DemonHunter,Fel,ClassHall
A;charactercreate-startingzone-demonhunter;Backgrounds and panels;SL;Demon Hunter start;1022;664;2;DemonHunter,Fel
A;talents-background-warlock-demonology;Backgrounds and panels;DF;Demonology talent backdrop;1612;774;2;Warlock,Fel
T;3185304;Backgrounds and panels;SL;Desert sunset scene;256;256;2;Vulpera,Earth
A;_GarrMissionLocation-SpiresofArak-Back;Backgrounds and panels;WOD;Desert sunset sky;1024;285;2;Celestial
A;talents-background-warlock-destruction;Backgrounds and panels;DF;Destruction talent backdrop;1612;774;2;Warlock,Fire
A;talents-background-evoker-devastation;Backgrounds and panels;DF;Devastation talent backdrop;1612;774;2;Evoker,Dragon,Fire
A;talents-background-demonhunter-devourer;Backgrounds and panels;MID;Devourer talent backdrop;1612;774;2;DemonHunter,Void
T;7456052;Backgrounds and panels;MID;Devouring cosmos swirl;512;512;2;Celestial,Void
A;talents-background-priest-discipline;Backgrounds and panels;DF;Discipline talent backdrop;1612;774;2;Priest,Holy
T;5316653;Backgrounds and panels;TWW;Draconium scales;512;512;2;Dragon,Crystal
T;4709136;Backgrounds and panels;DF;Dracthyr scene;256;256;2;Dracthyr,Dragon
A;transmog-background-race-dracthyr;Backgrounds and panels;DF;Dracthyr scene panel;294;494;2;Dracthyr,Dragon
T;1054857;Backgrounds and panels;WOD;Draenei purple crystal;512;512;2;Draenei,Crystal
A;transmog-background-race-draenei;Backgrounds and panels;LEG;Draenei scene panel;294;494;2;Draenei,Arcane
A;charactercreate-startingzone-draenei;Backgrounds and panels;SL;Draenei start;1022;664;2;Draenei,Crystal
A;NavalMap01;Backgrounds and panels;WOD;Draenor naval map;934;630;2;Map,Parchment
A;ChromieTime-Portrait-Small-WarlordsofDraenor;Backgrounds and panels;WOD;Draenor scene;312;173;2;Orc,Earth
A;Dragonflight-Landingpage-Background;Backgrounds and panels;DF;Dragon Isles landing bg;880;618;2;Dragon
A;accountupgradebanner-dragonflight;Backgrounds and panels;DF;Dragonflight art;200;134;2;Dragon
A;completiondialog-dragonflightcampaign-background;Backgrounds and panels;DF;Dragonflight dusk painting;770;598;2;Dragonflight,Landscape
A;ChromieTime-Portrait-Small-Dragonflight;Backgrounds and panels;DF;Dragonflight scene;312;173;2;Dragonflight,Landscape
A;dragonriding-talents-background;Backgrounds and panels;DF;Dragonriding carved panel;604;777;2;Dragon,Runic
A;loottoast-dragonriding;Backgrounds and panels;DF;Dragonriding loot toast;281;115;2;Dragon,Metal
A;dragonflight-majorfactions-Dream-background;Backgrounds and panels;DF;Dream faction backdrop;822;580;2;Dragonflight,Nature
T;5331950;Backgrounds and panels;TWW;Dream marble;256;256;2;Nature,Prismatic
A;dressingroom-background-druid;Backgrounds and panels;BFA;Druid dressing room;478;500;2;Druid,Nature
A;legionmission-complete-background-druid;Backgrounds and panels;LEG;Druid order hall scene;690;333;2;Druid,Nature,ClassHall
A;_GarrMissionLocation-Drustvar-Mid;Backgrounds and panels;WOD;Drustvar vista;1024;285;2;Landscape,Nature,Spooky
A;housing-dashboard-bg-durotar-2x;Backgrounds and panels;MID;Durotar homestead scene;1592;964;2;Horde,Landscape
A;_GarrMissionLocation-Durotar-Mid;Backgrounds and panels;WOD;Durotar vista;1024;285;2;Landscape,Earth,Horde
A;transmog-background-race-dwarf;Backgrounds and panels;LEG;Dwarf backdrop;294;494;2;Dwarf,Stone
A;charactercreate-startingzone-dwarf;Backgrounds and panels;SL;Dwarf start;1022;664;2;Dwarf,Frost
T;5055197;Backgrounds and panels;DF;Earth strata;512;512;2;Earth
A;AlliedRace-UnlockingFrame-ModelBackground-Earthen;Backgrounds and panels;TWW;Earthen backdrop;314;578;2;Earthen,Stone
T;7852482;Backgrounds and panels;TWW;Earthen dwarf hall scene;256;256;2;Earthen,Titan
A;transmog-background-race-earthen;Backgrounds and panels;TWW;Earthen scene panel;294;494;2;Earthen,Earth
A;charactercreate-startingzone-earthen;Backgrounds and panels;TWW;Earthen start;1022;664;2;Earthen,Earth
T;5903854;Backgrounds and panels;TWW;Earthen vault scene;256;256;2;Earthen,Titan
A;talents-background-shaman-elemental;Backgrounds and panels;DF;Elemental talent backdrop;1612;774;2;Shaman,Storm
T;1522968;Backgrounds and panels;LEG;Elementium;128;128;2;Prismatic,Crystal
A;housing-dashboard-bg-elwynn-2x;Backgrounds and panels;MID;Elwynn homestead scene;1592;964;2;Alliance,Nature
A;subsupgrade-banner-thewarwithin-bg;Backgrounds and panels;MID;Ember smoke panel;287;364;2;Fire
T;1307224;Backgrounds and panels;LEG;Ember starfield;256;256;2;Fire,Celestial
T;2101171;Backgrounds and panels;BFA;Embossed metal tile (still);52;52;2;Metal,Dragon;0.63281,0.68359,0,0.05078
A;Professions-Recipe-Background-Enchanting;Backgrounds and panels;DF;Enchanting embossed panel;675;548;2;Profession,Parchment
A;Professions-Recipe-Background-Engineering;Backgrounds and panels;DF;Engineering embossed panel;675;548;2;Profession,Parchment
A;talents-background-shaman-enhancement;Backgrounds and panels;DF;Enhancement talent backdrop;1612;774;2;Shaman,Storm
A;dressingroom-background-evoker;Backgrounds and panels;DF;Evoker dressing room;478;500;2;Evoker,Dragon
A;charactercreate-startingzone-exilesreach;Backgrounds and panels;SL;Exiles Reach start;1022;664;2;Landscape
A;Dragonflight-MajorFactions-Expedition-Background;Backgrounds and panels;DF;Expedition faction backdrop;820;578;2;Dragonflight,Landscape
T;1329892;Backgrounds and panels;LEG;Eyeballs;1024;1024;2;Spooky,Blood
A;CreditsScreen-Keyart-10;Backgrounds and panels;TWW;Faded key art blue battle;1425;966;2;Frost
A;CreditsScreen-Keyart-8;Backgrounds and panels;SL;Faded key art dark lord;1425;966;2;Shadow
A;CreditsScreen-Keyart-3;Backgrounds and panels;SL;Faded key art Deathwing;1425;966;2;Fire,Dragon
A;CreditsScreen-Keyart-9;Backgrounds and panels;DF;Faded key art dragons;1425;966;2;Fire,Dragonflight
A;CreditsScreen-Keyart-7;Backgrounds and panels;BFA;Faded key art faction clash;1425;966;2;Alliance,Horde
A;CreditsScreen-Keyart-6;Backgrounds and panels;LEG;Faded key art fel demon;1425;966;2;Fel,Legion
A;CreditsScreen-Keyart-1;Backgrounds and panels;SL;Faded key art fel hero;1425;966;2;Fel
A;CreditsScreen-Keyart-0;Backgrounds and panels;SL;Faded key art gryphon rider;1425;966;2;Alliance
A;CreditsScreen-Keyart-11;Backgrounds and panels;MID;Faded key art heroes;1425;966;2;Neutral
A;CreditsScreen-Keyart-2;Backgrounds and panels;SL;Faded key art Lich King;1425;966;2;Frost,Undead
A;CreditsScreen-Keyart-5;Backgrounds and panels;WOD;Faded key art orcs;1425;966;2;Orc,Tribal
A;CreditsScreen-Keyart-4;Backgrounds and panels;SL;Faded key art Pandaren;1425;966;2;Eastern,Pandaren
A;LoadingScreen-leftBackground;Backgrounds and panels;SL;Faded world map left;2000;1968;2;Map,Parchment
T;7411949;Backgrounds and panels;MID;Fel and violet flames;256;256;2;Fel,Shadow
T;1399838;Backgrounds and panels;LEG;Fel arcane wisps;256;256;2;Fel,Arcane
T;2126785;Backgrounds and panels;BFA;Fel cells on black;128;128;2;Fel
T;5243919;Backgrounds and panels;TWW;Fel chunks;512;512;2;Fel
T;1388004;Backgrounds and panels;LEG;Fel corruption;512;512;2;Fel
T;1675496;Backgrounds and panels;BFA;Fel crackle tile;512;512;2;Fel
T;1589381;Backgrounds and panels;LEG;Fel creep;512;512;2;Fel
T;1139477;Backgrounds and panels;LEG;Fel crystal;512;512;2;Fel,Crystal
T;1522969;Backgrounds and panels;LEG;Fel crystal rock;2048;2048;2;Fel
T;1117070;Backgrounds and panels;LEG;Fel crystal veins;512;512;2;Fel
T;1503350;Backgrounds and panels;LEG;Fel electric liquid;256;256;2;Fel
T;1583026;Backgrounds and panels;LEG;Fel electric liquid;256;256;2;Fel,Storm
T;2016947;Backgrounds and panels;BFA;Fel energy flames;256;256;2;Fel
T;5884204;Backgrounds and panels;TWW;Fel flames tile;256;256;2;Fel
T;953559;Backgrounds and panels;WOD;Fel goop;256;256;2;Fel,Plague
A;_GarrMissionLocation-TannanJungle-Back;Backgrounds and panels;WOD;Fel green sky;1024;285;2;Fel
T;6740275;Backgrounds and panels;MID;Fel green smoke;512;512;2;Fel
T;1634300;Backgrounds and panels;LEG;Fel green veins;256;256;2;Fel
T;961907;Backgrounds and panels;WOD;Fel lava;256;256;2;Fel,Molten
T;1716128;Backgrounds and panels;BFA;Fel lava blobs;256;256;2;Fel,Molten
T;1503019;Backgrounds and panels;LEG;Fel lightning web;256;256;2;Storm,Fel
T;1117068;Backgrounds and panels;LEG;Fel liquid;1024;1024;2;Fel
T;1455694;Backgrounds and panels;LEG;Fel liquid swirls;512;512;2;Fel
T;1729512;Backgrounds and panels;BFA;Fel nebula;512;512;2;Fel,Nature
T;1868697;Backgrounds and panels;BFA;Fel on black;256;256;2;Fel
T;1375941;Backgrounds and panels;LEG;Fel pyroclastic cloud;512;512;2;Fel
T;2126820;Backgrounds and panels;BFA;Fel sharp fire on black;256;256;2;Fel
T;2126784;Backgrounds and panels;BFA;Fel swirl;256;256;2;Fel
T;2126818;Backgrounds and panels;BFA;Fel urn mist;256;256;2;Fel
T;2131420;Backgrounds and panels;BFA;Fel warlock goop;256;256;2;Fel
T;5170356;Backgrounds and panels;TWW;Fel wisp ripple;256;256;2;Fel,Nature
A;talents-background-druid-feral;Backgrounds and panels;DF;Feral talent backdrop;1612;774;2;Druid,Nature
T;1353421;Backgrounds and panels;LEG;Fiery energy cloud;512;512;2;Fire
T;1729511;Backgrounds and panels;BFA;Fiery explosion;512;512;2;Fire,Molten
A;themed-scenario-titlebg-2x;Backgrounds and panels;MID;Filigree title backdrop;700;330;2;Gold,Shadow
T;2159813;Backgrounds and panels;BFA;Fire chunks;512;512;2;Molten,Fire
T;3589675;Backgrounds and panels;SL;Fire chunks on dark;256;256;2;Fire,Molten
T;1399992;Backgrounds and panels;LEG;Fire cloud wisps;128;128;2;Fire
T;1624804;Backgrounds and panels;LEG;Fire explosion core;256;256;2;Fire,Molten
T;1659402;Backgrounds and panels;BFA;Fire flame tile;512;512;2;Fire
T;4904836;Backgrounds and panels;DF;Fire flames tile;256;256;2;Fire
T;6871782;Backgrounds and panels;MID;Fire gold tile;256;256;2;Fire,Gold
T;1617527;Backgrounds and panels;LEG;Fire ground decal;256;256;2;Fire,Molten
A;talents-background-mage-fire;Backgrounds and panels;DF;Fire mage talent backdrop;1612;774;2;Mage,Fire
T;4533349;Backgrounds and panels;DF;Fire marble;256;256;2;Fire,Molten
T;5369990;Backgrounds and panels;TWW;Fire nebula;1024;1024;2;Fire
T;984068;Backgrounds and panels;WOD;Fire pyroclastic cloud;512;512;2;Fire
T;1043330;Backgrounds and panels;WOD;Fire sky gradient;512;512;2;Fire
T;1612624;Backgrounds and panels;LEG;Fire tornado flames;256;256;2;Fire
T;4007017;Backgrounds and panels;SL;Fire wall;512;512;2;Fire
A;Professions-Recipe-Background-Fishing;Backgrounds and panels;DF;Fishing embossed panel;675;548;2;Profession,Parchment
T;4254135;Backgrounds and panels;DF;Flame pattern;256;256;2;Fire
T;5384970;Backgrounds and panels;TWW;Flames with white core;256;256;2;Fire
T;6730534;Backgrounds and panels;MID;Floating isles portal vignette;512;512;2;Arcane,Celestial
T;6730337;Backgrounds and panels;MID;Forest portal vignette;512;512;2;Nature
T;6730122;Backgrounds and panels;MID;Forge portal vignette;512;512;2;Earth,Fire
A;transmog-background-race-scourge;Backgrounds and panels;LEG;Forsaken backdrop;294;494;2;Undead,Shadow
A;Headhunter_BG;Backgrounds and panels;WOD;Framed hide panel;321;369;2;Leather,Tribal
T;6730463;Backgrounds and panels;MID;Frost cave portal vignette;512;512;2;Frost
T;4497813;Backgrounds and panels;DF;Frost cloud scroll;256;256;2;Frost
A;talents-background-deathknight-frost;Backgrounds and panels;DF;Frost DK talent backdrop;1612;774;2;DeathKnight,Frost
A;talents-background-mage-frost;Backgrounds and panels;DF;Frost mage talent backdrop;1612;774;2;Mage,Frost
A;_GarrMissionLocation-FrostfireRidge-Mid;Backgrounds and panels;WOD;Frostfire Ridge vista;1024;285;2;Landscape,Frost
A;_GarrMissionLocation-FrostfireSea-Mid;Backgrounds and panels;WOD;Frostfire sea;1024;285;2;Landscape,Water,Frost
T;1239097;Backgrounds and panels;LEG;Frostfire volcano blotches;128;128;2;Fire,Molten
T;7456441;Backgrounds and panels;MID;Frosty blue sky;256;256;2;Frost,Celestial
A;talents-background-warrior-fury;Backgrounds and panels;DF;Fury talent backdrop;1612;774;2;Warrior,Fire
A;islands-queue-popup;Backgrounds and panels;BFA;Gem topped parchment;361;370;2;Parchment
T;1329924;Backgrounds and panels;LEG;Ghost cloud;512;512;2;Spirit
T;1334497;Backgrounds and panels;LEG;Ghostly teal veins;256;256;2;Spirit
T;1660668;Backgrounds and panels;BFA;Ghostly water veins;256;256;2;Spirit,Water
A;delves-dashboard-card-companion;Backgrounds and panels;TWW;Glowing delve card;215;283;2;Earth,Leather
A;transmog-background-race-gnome;Backgrounds and panels;LEG;Gnome scene panel;294;494;2;Gnome,Tech
A;charactercreate-startingzone-gnome;Backgrounds and panels;SL;Gnome start;1022;664;2;Tech
A;scrappingmachine-background-gnomish;Backgrounds and panels;BFA;Gnomish scrapper panel;646;454;2;Tech,Metal
A;delve-entrance-background-goblin-boss;Backgrounds and panels;TWW;Goblin delve scene;584;384;2;Goblin,Nature
A;transmog-background-race-goblin;Backgrounds and panels;LEG;Goblin scene panel;294;494;2;Goblin
A;charactercreate-startingzone-goblin;Backgrounds and panels;SL;Goblin start;1022;664;2;Goblin
T;3749295;Backgrounds and panels;SL;Gold bramble lattice;512;512;2;Gold,Nature
T;4547785;Backgrounds and panels;DF;Gold broken wave scroll;512;512;2;Gold
T;2449275;Backgrounds and panels;BFA;Gold coin pile;256;256;2;Gold
T;2449277;Backgrounds and panels;BFA;Gold coin pile;256;256;2;Gold
T;2842575;Backgrounds and panels;BFA;Gold coin pile;512;512;2;Gold
T;2449278;Backgrounds and panels;BFA;Gold coins;256;256;2;Gold
T;2318869;Backgrounds and panels;BFA;Gold cracked plates;512;512;2;Gold,Earth
T;3948543;Backgrounds and panels;SL;Gold crackle;256;256;2;Gold,Lightning
T;5829356;Backgrounds and panels;DF;Gold crystal glyph tile;256;256;2;Holy,Dragon,Crystal
T;1503315;Backgrounds and panels;LEG;Gold double wisps;128;128;2;Holy,Gold
T;5544364;Backgrounds and panels;TWW;Gold flame swirl;256;256;2;Gold,Holy
T;5636771;Backgrounds and panels;TWW;Gold flame veins;256;256;2;Holy,Gold
T;5567051;Backgrounds and panels;TWW;Gold flames;256;256;2;Holy,Fire
T;4664037;Backgrounds and panels;DF;Gold honeycomb;512;512;2;Gold,Titan
T;5682522;Backgrounds and panels;TWW;Gold marble swirl;256;256;2;Gold,Holy
T;4237662;Backgrounds and panels;DF;Gold mist;128;128;2;Holy,Gold
T;4215837;Backgrounds and panels;DF;Gold molten;256;256;2;Molten,Gold
T;1769136;Backgrounds and panels;BFA;Gold molten band;256;256;2;Holy,Molten
A;LootToast-MoreAwesome;Backgrounds and panels;WOD;Gold rim loot toast;276;96;2;Gold
T;1659409;Backgrounds and panels;BFA;Gold shards lattice;512;512;2;Holy,Gold
A;subsupgrade-banner-generic-bg;Backgrounds and panels;MID;Gold smoke panel;287;364;2;Gold,Holy
T;1589372;Backgrounds and panels;LEG;Gold veins;256;256;2;Holy,Gold
T;5201310;Backgrounds and panels;TWW;Gold wave lines;512;512;2;Holy,Gold
T;5409081;Backgrounds and panels;TWW;Gold wavy bands;256;256;2;Holy,Gold
T;1616208;Backgrounds and panels;LEG;Gold wisps;128;128;2;Gold,Holy
T;2144883;Backgrounds and panels;BFA;Gold wispy energy;256;256;2;Holy,Gold
T;2147240;Backgrounds and panels;BFA;Gold wispy veins;128;128;2;Gold,Titan
T;2475407;Backgrounds and panels;BFA;Gold-orange mist;256;256;2;Gold,Fire
T;2098297;Backgrounds and panels;BFA;Golden arcane wisps;256;256;2;Holy,Gold
T;1543828;Backgrounds and panels;LEG;Golden caustics;256;256;2;Holy,Gold
T;1660836;Backgrounds and panels;BFA;Golden ember field;512;512;2;Holy,Fire
T;1314968;Backgrounds and panels;LEG;Golden fiery energy;128;128;2;Holy,Fire
T;3209591;Backgrounds and panels;BFA;Golden fire cells;256;256;2;Fire,Gold
T;5649589;Backgrounds and panels;TWW;Golden fire tile;512;512;2;Gold,Fire
T;5343046;Backgrounds and panels;TWW;Golden flame tile;256;256;2;Fire,Gold
T;2470362;Backgrounds and panels;BFA;Golden flames tile;256;256;2;Fire,Gold
T;4007020;Backgrounds and panels;SL;Golden lava scroll;512;512;2;Fire,Molten
T;1011800;Backgrounds and panels;WOD;Golden lightning web;256;256;2;Storm,Holy
T;5682520;Backgrounds and panels;TWW;Golden molten veins;512;512;2;Holy,Molten
T;5185116;Backgrounds and panels;TWW;Golden ribbons;256;128;2;Gold,Holy
T;1616117;Backgrounds and panels;LEG;Golden wisps;256;256;2;Holy,Gold
A;_GarrMissionLocation-Gorgrond-Back;Backgrounds and panels;WOD;Gorgrond blue peaks;1024;285;2;Landscape,Nature
A;_GarrMissionLocation-Gorgrond-Mid;Backgrounds and panels;WOD;Gorgrond vista;1024;285;2;Landscape,Earth
T;7411658;Backgrounds and panels;MID;Green cells;512;512;2;Nature,Poison
T;1583016;Backgrounds and panels;LEG;Green chaos cells;256;256;2;Fel,Poison
T;1346461;Backgrounds and panels;LEG;Green cobble cells;512;512;2;Nature,Earth
T;1717666;Backgrounds and panels;BFA;Green demon crystal;256;256;2;Fel,Crystal
T;1503330;Backgrounds and panels;LEG;Green double wisps;128;128;2;Nature
T;4219045;Backgrounds and panels;DF;Green dragon clouds;256;256;2;Nature,Dragon
T;4323049;Backgrounds and panels;DF;Green dragon energy;256;256;2;Nature,Dragon
T;1117067;Backgrounds and panels;LEG;Green fel swirls;512;512;2;Fel
T;1633015;Backgrounds and panels;LEG;Green fel wisps;256;256;2;Fel
T;2168213;Backgrounds and panels;BFA;Green flame tile;512;512;2;Fel
T;1865816;Backgrounds and panels;BFA;Green goo;256;256;2;Fel,Poison
T;1868699;Backgrounds and panels;BFA;Green goo;256;256;2;Poison,Fel
T;6656165;Backgrounds and panels;MID;Green leafy canopy;512;512;2;Nature
T;1448842;Backgrounds and panels;LEG;Green moss tile;1024;1024;2;Nature,Fel
T;3607372;Backgrounds and panels;SL;Green scale cells;1024;1024;2;Nature,Poison
T;7255484;Backgrounds and panels;MID;Green sparkle field;512;512;2;Nature,Celestial
T;5364538;Backgrounds and panels;TWW;Green spiral moss;1024;1024;2;Nature
T;6247646;Backgrounds and panels;MID;Green spirit veins;256;256;2;Spirit,Nature
T;5490538;Backgrounds and panels;TWW;Green spirit wisps;256;256;2;Nature,Spirit
T;1089049;Backgrounds and panels;WOD;Green splat;256;256;2;Poison,Nature
T;7789069;Backgrounds and panels;MID;Green swirly liquid;1024;1024;2;Nature,Poison
T;1723049;Backgrounds and panels;LEG;Green tech panel;256;256;2;Fel,Tech
T;7755688;Backgrounds and panels;MID;Green toxic scales;512;512;2;Nature,Plague
T;7967661;Backgrounds and panels;MID;Green toxic water;512;512;2;Plague,Nature
T;6160025;Backgrounds and panels;MID;Green vine weave;512;512;2;Nature
T;7868582;Backgrounds and panels;MID;Green well flames;1024;1024;2;Fel,Spirit
T;1279108;Backgrounds and panels;LEG;Green-black wisps;128;128;2;Fel,Shadow
T;1387968;Backgrounds and panels;LEG;Green-cyan electric liquid;256;256;2;Nature,Water
T;1387970;Backgrounds and panels;LEG;Green-teal pyroclastic cloud;128;128;2;Poison,Nature
T;4390764;Backgrounds and panels;DF;Ground cracks fire;512;512;2;Fire,Earth
A;talents-background-druid-guardian;Backgrounds and panels;DF;Guardian talent backdrop;1612;774;2;Druid,Earth
A;thewarwithin-majorfactions-flame-background;Backgrounds and panels;SL;Hallowfall flame backdrop;820;578;2;Fire,Shadow
A;QuestBG-TheHandofFate;Backgrounds and panels;LEG;Hand of Fate quest parchment;299;407;2;Parchment,Gold
A;charactercreate-startingzone-haranir;Backgrounds and panels;SL;Haranir start;1022;664;2;Haranir,Nature
T;7818938;Backgrounds and panels;MID;Harronir cavern scene;256;256;2;Fire,Earth
A;talents-background-demonhunter-havoc;Backgrounds and panels;DF;Havoc talent backdrop;1612;774;2;DemonHunter,Fel
T;4544206;Backgrounds and panels;DF;High tide waves;256;256;2;Water
A;AlliedRace-UnlockingFrame-ModelBackground-Highmountain;Backgrounds and panels;BFA;Highmountain backdrop;314;578;2;Highmountain,Tribal
T;1776814;Backgrounds and panels;BFA;Highmountain scene;256;256;2;Tauren,Nature
A;transmog-background-race-highmountaintauren;Backgrounds and panels;BFA;Highmountain scene panel;294;494;2;Tauren,Nature
A;charactercreate-startingzone-highmountaintauren;Backgrounds and panels;SL;Highmountain start;1022;664;2;Tribal
A;_GarrMissionLocation-Highmountain-Mid;Backgrounds and panels;WOD;Highmountain vista;1024;285;2;Landscape,Tribal
A;_GarrMissionLocation-HillsbradFoothills-Mid;Backgrounds and panels;WOD;Hillsbrad vista;1024;285;2;Landscape,Nature
T;943443;Backgrounds and panels;WOD;Holy electric liquid;256;256;2;Holy,Gold
T;1373160;Backgrounds and panels;LEG;Holy fiery energy;256;256;2;Holy
T;5544398;Backgrounds and panels;TWW;Holy fire wisps;128;128;2;Holy,Gold
T;916359;Backgrounds and panels;WOD;Holy molten gold;256;256;2;Holy,Molten
T;1375681;Backgrounds and panels;LEG;Holy orange electric liquid;256;256;2;Fire,Holy
A;talents-background-paladin-holy;Backgrounds and panels;DF;Holy paladin talent backdrop;1612;774;2;Paladin,Holy
A;talents-background-priest-holy;Backgrounds and panels;DF;Holy priest talent backdrop;1612;774;2;Priest,Holy
T;1601969;Backgrounds and panels;LEG;Holy swirl;512;512;2;Holy,Gold
T;1100325;Backgrounds and panels;LEG;Holy yellow wisps;128;128;2;Holy
A;loottoast-bg-horde;Backgrounds and panels;WOD;Horde loot toast;282;100;2;Horde,Blood
A;UI-Frame-Horde-BackgroundTile;Backgrounds and panels;BFA;Horde plank tile;256;256;2;Horde,Wood
A;pvpqueue-background-casual-horde;Backgrounds and panels;BFA;Horde PvP art;387;291;2;Horde
A;QuestBG-Horde;Backgrounds and panels;LEG;Horde quest parchment;299;407;2;Parchment,Horde
A;pvprated-loottoast-bg-horde;Backgrounds and panels;LEG;Horde rated toast;281;115;2;Horde,Metal
A;HordeScenario-TrackerHeader;Backgrounds and panels;BFA;Horde red header;243;77;2;Horde,Blood
A;_GarrMissionLocation-TownHorde-Back;Backgrounds and panels;WOD;Horde town;1024;285;2;Landscape,Horde
A;BFA-mission-complete-background-Horde;Backgrounds and panels;BFA;Horde war room;690;333;2;Horde,Interior
T;1868619;Backgrounds and panels;BFA;Hot fire energy;256;256;2;Fire
T;5916724;Backgrounds and panels;TWW;Hot pink marble;256;256;2;Arcane,Void
A;housing-cornerstone-background;Backgrounds and panels;MID;Housing cornerstone panel;438;316;2;Housing
T;7291565;Backgrounds and panels;MID;Housing dashboard night;2048;1024;2;Housing,Shadow
T;7291558;Backgrounds and panels;MID;Housing welcome cottage;2048;1024;2;Housing,Nature
A;transmog-background-race-human;Backgrounds and panels;LEG;Human scene panel;294;494;2;Human,Alliance
A;charactercreate-startingzone-human;Backgrounds and panels;SL;Human start;1022;664;2;Alliance
A;dressingroom-background-hunter;Backgrounds and panels;BFA;Hunter lodge backdrop;478;500;2;Hunter,Nature
A;legionmission-complete-background-hunter;Backgrounds and panels;LEG;Hunter order hall scene;690;333;2;Hunter,Nature,ClassHall
A;hunter-stable-bg-art_cunning;Backgrounds and panels;TWW;Hunter stable backdrop;720;520;2;Hunter,Nature
T;1721545;Backgrounds and panels;BFA;Ice cliff;512;512;2;Frost
T;1371269;Backgrounds and panels;LEG;Ice ethereal energy;128;128;2;Frost
T;6653678;Backgrounds and panels;MID;Ice fractal;512;512;2;Frost,Crystal
T;3059019;Backgrounds and panels;SL;Ice streaks;512;512;2;Frost,Water
T;2823395;Backgrounds and panels;BFA;Ice water caustics;256;256;2;Water,Frost
T;1777669;Backgrounds and panels;BFA;Ice water tile;512;512;2;Frost,Water
A;ChromieTime-Portrait-Small-WrathoftheLichKing;Backgrounds and panels;SL;Icecrown scene;312;173;2;Frost,Undead
T;4547528;Backgrounds and panels;DF;Icy blue cells;512;512;2;Frost,Water
T;7143561;Backgrounds and panels;MID;Icy blue streaks;256;256;2;Frost
T;7411124;Backgrounds and panels;MID;Indigo curl streaks;256;256;2;Void,Arcane
T;878915;Backgrounds and panels;WOD;Indigo storm clouds;512;512;2;Lightning,Void
A;Professions-Recipe-Background-Inscription;Backgrounds and panels;DF;Inscription embossed panel;675;548;2;Profession,Parchment
T;1866077;Backgrounds and panels;BFA;Iridescent oil slick;256;256;2;Oil,Arcane
T;6355592;Backgrounds and panels;MID;Iridescent scales;256;256;2;Void,Water
T;3067382;Backgrounds and panels;SL;Iridescent wave lines;256;256;2;Water,Frost
A;islands-queue-card1;Backgrounds and panels;BFA;Island parchment card;457;322;2;Parchment
A;_GarrMissionLocation-Islands-Mid;Backgrounds and panels;WOD;Islands vista;1024;285;2;Landscape,Water
T;1135209;Backgrounds and panels;LEG;Jade electric liquid;256;256;2;Eastern,Nature
T;1260209;Backgrounds and panels;LEG;Jade electric liquid;256;256;2;Nature,Storm
T;1362014;Backgrounds and panels;LEG;Jade ethereal energy;128;128;2;Eastern,Water
T;1362015;Backgrounds and panels;LEG;Jade fiery energy;128;128;2;Eastern,Nature
A;Professions-Recipe-Background-Jewelcrafting;Backgrounds and panels;DF;Jewelcrafting embossed panel;675;548;2;Profession,Parchment
A;UI-EJ-BattleforAzeroth;Backgrounds and panels;BFA;Journal BfA backdrop;786;425;2;Fire,Horde
A;UI-EJ-BurningCrusade;Backgrounds and panels;BFA;Journal Burning Crusade backdrop;786;425;2;Fel
A;UI-EJ-Classic;Backgrounds and panels;BFA;Journal Classic backdrop;786;425;2;Fire
A;UI-EJ-WarlordsofDraenor;Backgrounds and panels;WOD;Journal Draenor backdrop;786;425;2;Fire,Horde
A;UI-EJ-Legion;Backgrounds and panels;LEG;Journal Legion backdrop;786;425;2;Fel
A;UI-EJ-WrathoftheLichKing;Backgrounds and panels;BFA;Journal Lich King backdrop;786;425;2;Frost
A;UI-EJ-MistsofPandaria;Backgrounds and panels;PRE;Journal Pandaria backdrop;786;425;2;Eastern,Nature
A;UI-EJ-Shadowlands;Backgrounds and panels;SL;Journal Shadowlands backdrop;786;425;2;Shadow
A;thewarwithin-majorfactions-Karesh-background;Backgrounds and panels;SL;K'aresh backdrop;820;578;2;Arcane,Void
A;AlliedRace-UnlockingFrame-ModelBackground-Kultiran;Backgrounds and panels;BFA;Kul Tiran backdrop;314;578;2;KulTiran,Nature
T;2734964;Backgrounds and panels;BFA;Kul Tiras harbor scene;256;256;2;Human,Naval
A;charactercreate-startingzone-kultiran;Backgrounds and panels;SL;Kul Tiras start;1022;664;2;Naval
A;UI-Frame-KyrianChoice-CardParchment;Backgrounds and panels;SL;Kyrian choice card art;252;464;2;Kyrian,Angelic
A;CovenantChoice-Offering-Parchment-Kyrian;Backgrounds and panels;SL;Kyrian parchment;557;435;2;Kyrian,Parchment
A;UI-Frame-Kyrian-CardParchment;Backgrounds and panels;SL;Kyrian parchment card;254;439;2;Kyrian,Parchment
A;UI-Frame-Kyrian-CardParchmentWider;Backgrounds and panels;SL;Kyrian parchment card wide;515;438;2;Kyrian,Parchment
A;CovenantChoice-Offering-Preview-Frame-Background-Kyrian;Backgrounds and panels;SL;Kyrian preview backdrop;412;431;2;Kyrian
A;QuestBG-Kyrian;Backgrounds and panels;SL;Kyrian quest parchment;299;407;2;Parchment,Kyrian
A;CovenantSanctum-Background-Kyrian;Backgrounds and panels;SL;Kyrian sanctum backdrop;644;585;2;Kyrian
A;kyrian-scenario-TrackerHeader;Backgrounds and panels;SL;Kyrian tracker header;243;77;2;Kyrian
A;Delve-entrance-background-Lairs;Backgrounds and panels;TWW;Lair eyes delve scene;584;384;2;Dragon,Shadow
A;adventureguide-pane-large;Backgrounds and panels;LEG;Large parchment;335;337;2;Parchment
T;1706006;Backgrounds and panels;BFA;Lava blobs;256;256;2;Fire,Molten
T;5141698;Backgrounds and panels;TWW;Lava blobs;256;256;2;Molten,Fire
T;4730321;Backgrounds and panels;DF;Lava cells;128;128;2;Fire,Molten
T;4521348;Backgrounds and panels;DF;Lava cracks;512;512;2;Molten,Fire
T;4876486;Backgrounds and panels;DF;Lava cracks on red;512;512;2;Molten,Fire
T;4397290;Backgrounds and panels;DF;Lava flow;512;512;2;Fire,Molten
T;4696497;Backgrounds and panels;DF;Lava shield marble;256;256;2;Fire,Molten
T;1706013;Backgrounds and panels;BFA;Lava veins;256;256;2;Fire,Molten
T;4007027;Backgrounds and panels;SL;Lava veins;256;256;2;Molten,Fire
T;5127451;Backgrounds and panels;TWW;Lava veins;256;256;2;Fire,Molten
A;Professions-Recipe-Background-Leatherworking;Backgrounds and panels;DF;Leatherworking embossed panel;675;548;2;Profession,Parchment
A;accountupgradebanner-legion;Backgrounds and panels;LEG;Legion Illidan art;200;117;2;Fel,DemonHunter
A;timerunning-infographic-background-legion;Backgrounds and panels;LEG;Legion infographic backdrop;811;538;2;Fel
A;QuestBG-Legion;Backgrounds and panels;LEG;Legion quest parchment;299;407;2;Parchment,Legion,Fel
A;ChromieTime-Portrait-Small-Legion;Backgrounds and panels;LEG;Legion scene;312;173;2;Fel,Landscape
T;1304672;Backgrounds and panels;LEG;Legion splash art;1024;1024;2;Fel
A;Legionfall_Background;Backgrounds and panels;LEG;Legionfall parchment;871;576;2;Parchment
A;AlliedRace-UnlockingFrame-ModelBackground-Lightforge;Backgrounds and panels;BFA;Lightforged backdrop;314;578;2;Lightforged,Holy
T;1776818;Backgrounds and panels;BFA;Lightforged hall scene;256;256;2;Draenei,Holy,Gold
A;charactercreate-startingzone-lightforgeddraenei;Backgrounds and panels;SL;Lightforged start;1022;664;2;Holy,Draenei
T;5738819;Backgrounds and panels;TWW;Lilac nebula veins;256;256;2;Celestial,Arcane
T;6255027;Backgrounds and panels;MID;Lilac sparkle veins;256;256;2;Arcane
T;6735886;Backgrounds and panels;MID;Lilac starry sky;256;256;2;Celestial
T;7633275;Backgrounds and panels;MID;Lime caustic cells;256;256;2;Poison,Fel
T;1399834;Backgrounds and panels;LEG;Lime caustics;256;256;2;Fel,Poison
A;RecruitAFriend_RewardPane_Parchment;Backgrounds and panels;DF;Lined parchment scroll;368;454;2;Parchment
T;1847528;Backgrounds and panels;BFA;Liquid gold;256;256;2;Gold,Holy
T;4688628;Backgrounds and panels;MID;Liquid silver;512;512;2;Neutral
A;loottab-background;Backgrounds and panels;LEG;Loot parchment;786;381;2;Parchment
T;2054332;Backgrounds and panels;BFA;Mag'har scene;256;256;2;Orc,Horde
A;dressingroom-background-mage;Backgrounds and panels;BFA;Mage dressing room;478;500;2;Mage,Arcane
A;legionmission-complete-background-mage;Backgrounds and panels;LEG;Mage order hall scene;690;333;2;Mage,Arcane,ClassHall
A;UI-Character-Info-Mage-BG;Backgrounds and panels;LEG;Mage panel;197;355;2;Mage,Arcane
T;1519556;Backgrounds and panels;LEG;Magenta caustics;256;256;2;Arcane
T;5846321;Backgrounds and panels;TWW;Magenta crystal;256;256;2;Crystal,Arcane
T;1868634;Backgrounds and panels;BFA;Magenta gold hostile wisps;256;256;2;Fire,Arcane
T;4697912;Backgrounds and panels;DF;Magenta lava;256;256;2;Void,Fire
T;4697910;Backgrounds and panels;DF;Magenta lava veins;256;256;2;Void,Fire
T;4730327;Backgrounds and panels;DF;Magenta shadow smoke;256;256;2;Shadow,Void
T;2175446;Backgrounds and panels;BFA;Magenta starfield;256;256;2;Celestial,Shadow
T;6006528;Backgrounds and panels;MID;Magenta void smoke;512;512;2;Void,Midnight
A;AlliedRace-UnlockingFrame-ModelBackground-Magharorc;Backgrounds and panels;BFA;Maghar Orc backdrop;314;578;2;Maghar,Tribal
A;charactercreate-startingzone-magharorc;Backgrounds and panels;SL;Maghar start;1022;664;2;Orc,Tribal
A;UI-Frame-NecrolordsChoice-CardParchment;Backgrounds and panels;SL;Maldraxxus choice card art;252;464;2;Necrolord,Plague
A;UI-Frame-NecrolordsChoice-ScrollingBG;Backgrounds and panels;SL;Maldraxxus painted vista;1026;577;2;Necrolord,Plague
A;_GarrMissionLocation-Maldraxxus-Mid;Backgrounds and panels;SL;Maldraxxus vista;1024;285;2;Landscape,Necrolord
A;thewarwithin-majorfactions-ManaforgeVandals-background;Backgrounds and panels;SL;Manaforge backdrop;820;578;2;Arcane,Void
A;evergreen-weeklyrewards-reward-selected-edgeglow;Backgrounds and panels;TWW;Marbled gold sphere;498;499;2;Gold,Celestial
A;UI-Frame-Marine-CardParchmentWider;Backgrounds and panels;BFA;Marine parchment card wide;515;438;2;Parchment,Water
A;talents-background-hunter-marksmanship;Backgrounds and panels;DF;Marksmanship talent backdrop;1612;774;2;Hunter
A;GarrMissionLocation-Maw-bg-01;Backgrounds and panels;SL;Maw dark stone panel;556;290;2;Maw,Stone
A;AlliedRace-UnlockingFrame-ModelBackground-Mechagnome;Backgrounds and panels;BFA;Mechagnome backdrop;314;578;2;Mechagnome,Tech
A;charactercreate-startingzone-mechagnome;Backgrounds and panels;SL;Mechagnome start;1022;664;2;Tech
A;UI-Frame-Mechagon-BackgroundTile;Backgrounds and panels;BFA;Mechagon grate tile;256;256;2;Mechagnome,Tech
A;UI-Frame-Mechagon-CardParchment;Backgrounds and panels;BFA;Mechagon rust card;254;439;2;Tech,Gnome
A;UI-Frame-Mechagon-CardParchmentWider;Backgrounds and panels;BFA;Mechagon rust card wide;515;438;2;Tech,Gnome
T;3185300;Backgrounds and panels;SL;Mechagon scene;256;256;2;Gnome,Tech
A;_GarrMissionLocation-Mechagon-Mid;Backgrounds and panels;BFA;Mechagon vista;1024;285;2;Landscape,Tech
A;completiondialog-midnightcampaign-background;Backgrounds and panels;MID;Midnight campaign painting;770;598;2;Midnight,Holy
A;Professions-Recipe-Background-Mining;Backgrounds and panels;DF;Mining embossed panel;675;548;2;Profession,Parchment
A;talents-background-monk-mistweaver;Backgrounds and panels;DF;Mistweaver talent backdrop;1612;774;2;Monk,Eastern
T;1006982;Backgrounds and panels;WOD;Molten fire;256;256;2;Fire,Molten
A;legionmission-complete-background-monk;Backgrounds and panels;LEG;Monk order hall scene;690;333;2;Monk,Eastern,ClassHall
A;dressingroom-background-monk;Backgrounds and panels;BFA;Monk temple backdrop;478;500;2;Monk,Pandaren
T;6727978;Backgrounds and panels;MID;Moonkin arcane swirl;512;512;2;Arcane,Celestial
T;1322296;Backgrounds and panels;LEG;Moonlight veins;256;256;2;Celestial,Frost
T;5738828;Backgrounds and panels;TWW;Moonlight veins;256;256;2;Celestial
T;1322291;Backgrounds and panels;LEG;Moonstone;1024;1024;2;Moon,Frost
T;5198840;Backgrounds and panels;TWW;Moss;256;256;2;Nature
T;1017691;Backgrounds and panels;WOD;Mossy rock;512;512;2;Nature,Earth
T;1719595;Backgrounds and panels;BFA;Mossy tree bark;512;512;2;Nature,Wood
A;LootToast-Nzoth;Backgrounds and panels;BFA;N'Zoth loot toast;277;98;2;Void,Spooky
T;3197200;Backgrounds and panels;SL;N'Zoth portal vignette;512;512;2;Void,Spooky
A;_GarrMissionLocation-Nagrand-Back;Backgrounds and panels;WOD;Nagrand dusk peaks;1024;285;2;Landscape,Celestial
A;_GarrMissionLocation-NagrandSea-Mid;Backgrounds and panels;WOD;Nagrand sea;1024;285;2;Landscape,Water
A;_GarrMissionLocation-Nagrand-Mid;Backgrounds and panels;WOD;Nagrand vista;1024;285;2;Landscape,Earth
T;6382439;Backgrounds and panels;TWW;Nailed wood planks;512;512;2;Wood,Goblin
A;_GarrMissionLocation-Nazjatar-Mid;Backgrounds and panels;BFA;Nazjatar vista;1024;285;2;Landscape,Water,Naga
A;_GarrMissionLocation-Nazmir-Mid;Backgrounds and panels;WOD;Nazmir vista;1024;285;2;Landscape,Troll,Voodoo
A;CovenantChoice-Offering-Parchment-Necrolord;Backgrounds and panels;SL;Necrolord parchment;557;435;2;Necrolord,Parchment
A;UI-Frame-Necrolord-CardParchment;Backgrounds and panels;SL;Necrolord parchment card;254;439;2;Necrolord,Parchment
A;UI-Frame-Necrolord-CardParchmentWider;Backgrounds and panels;SL;Necrolord parchment card wide;515;438;2;Necrolord,Parchment
A;CovenantChoice-Offering-Preview-Frame-Background-Necrolord;Backgrounds and panels;SL;Necrolord preview backdrop;412;431;2;Necrolord
A;QuestBG-Necrolord;Backgrounds and panels;SL;Necrolord quest parchment;299;407;2;Parchment,Necrolord
A;CovenantSanctum-Background-Necrolord;Backgrounds and panels;SL;Necrolord sanctum backdrop;644;585;2;Necrolord
A;covenantsanctum-background-necrolord-zhcn;Backgrounds and panels;SL;Necrolord sanctum backdrop;644;585;2;Necrolord
A;Soulbinds_Background_Necrolord;Backgrounds and panels;SL;Necrolord soulbinds backdrop;888;607;2;Necrolord,Soulbind
T;3641124;Backgrounds and panels;SL;Necrotic green flames;512;512;2;Necrolord
T;2388005;Backgrounds and panels;BFA;Necrotic teal wisps;256;256;2;Necrolord,Poison
T;3447944;Backgrounds and panels;SL;Necrotic web veins;256;256;2;Necrolord
A;delve-entrance-background-nemesis;Backgrounds and panels;TWW;Nemesis delve scene;584;384;2;Fel,Nature
T;6211940;Backgrounds and panels;MID;Neon strands;512;512;2;Arcane,Prismatic
A;Dragonflight-MajorFactions-Niffen-Background;Backgrounds and panels;DF;Niffen faction backdrop;820;578;2;Dragonflight,Earth
A;housing-dashboard-bg-welcome;Backgrounds and panels;MID;Night cottage scene;796;482;2;Landscape,Celestial
A;transmog-background-race-nightelf;Backgrounds and panels;LEG;Night elf scene panel;294;494;2;NightElf,Moon
A;charactercreate-startingzone-nightelf;Backgrounds and panels;SL;Night elf start;1022;664;2;Nature,NightElf
A;CovenantChoice-Offering-Parchment-NightFae;Backgrounds and panels;SL;Night Fae parchment;557;435;2;NightFae,Parchment
A;UI-Frame-NightFae-CardParchment;Backgrounds and panels;SL;Night Fae parchment card;254;439;2;NightFae,Parchment
A;UI-Frame-NightFae-CardParchmentWider;Backgrounds and panels;SL;Night Fae parchment card wide;515;438;2;NightFae,Parchment
A;CovenantChoice-Offering-Preview-Frame-Background-NightFae;Backgrounds and panels;SL;Night Fae preview backdrop;412;431;2;NightFae
A;CovenantSanctum-Background-Nightfae;Backgrounds and panels;SL;Night Fae sanctum backdrop;644;585;2;NightFae
T;7455469;Backgrounds and panels;MID;Night starfield;256;256;2;Celestial;;ADD
A;AlliedRace-UnlockingFrame-ModelBackground-Nightborne;Backgrounds and panels;BFA;Nightborne backdrop;314;578;2;Nightborne,Arcane
A;charactercreate-startingzone-nightborne;Backgrounds and panels;SL;Nightborne start;1022;664;2;Nightborne,Arcane
A;thewarwithin-majorfactions-nightfall-background;Backgrounds and panels;SL;Nightfall backdrop;820;578;2;Earth
T;1453190;Backgrounds and panels;LEG;Nightmare roots;1024;1024;2;Nightmare,Shadow
T;1395044;Backgrounds and panels;LEG;Niskara loading art;2048;1024;2;Void,Fel
A;_GarrMissionLocation-NorthernBarrens-Mid;Backgrounds and panels;WOD;Northern Barrens vista;1024;285;2;Landscape,Earth
T;3197202;Backgrounds and panels;SL;Ny'alotha portal vignette;512;512;2;Void,Fire
A;obliterumforge-background;Backgrounds and panels;LEG;Obliterum forge panel;322;160;2;Fel,Shadow
T;4496320;Backgrounds and panels;DF;Obsidian scale pattern;256;256;2;Dragon
T;1125473;Backgrounds and panels;LEG;Orange caustics;256;256;2;Fire,Molten
T;7411074;Backgrounds and panels;MID;Orange diagonal streaks;256;256;2;Fire
T;1572413;Backgrounds and panels;LEG;Orange electric liquid;256;256;2;Fire,Storm
T;1387806;Backgrounds and panels;LEG;Orange fiery energy;128;128;2;Fire
T;5366088;Backgrounds and panels;TWW;Orange fire marble;256;256;2;Fire
T;1611701;Backgrounds and panels;LEG;Orange fire wisps;256;256;2;Fire
T;4554959;Backgrounds and panels;DF;Orange flame lattice;256;256;2;Fire,Gold
T;8038520;Backgrounds and panels;MID;Orange flame swirls;256;256;2;Fire
T;1662482;Backgrounds and panels;BFA;Orange ghostly veins;256;256;2;Fire
T;902189;Backgrounds and panels;WOD;Orange lava cells;128;128;2;Fire,Molten
T;1273165;Backgrounds and panels;LEG;Orange lava swirls;256;256;2;Fire,Molten
T;1269427;Backgrounds and panels;LEG;Orange lightning web;256;256;2;Storm,Fire
T;1659439;Backgrounds and panels;BFA;Orange molten blobs;256;256;2;Molten,Fire
T;1611703;Backgrounds and panels;LEG;Orange molten veins;256;256;2;Fire,Molten
T;1125476;Backgrounds and panels;LEG;Orange moss flames;512;512;2;Fire
T;1271823;Backgrounds and panels;LEG;Orange splat pattern;256;256;2;Gold,Fire
T;1620780;Backgrounds and panels;LEG;Orange wisps;256;256;2;Fire
T;1659411;Backgrounds and panels;BFA;Orange-yellow veins;256;256;2;Fire
A;transmog-background-race-orc;Backgrounds and panels;LEG;Orc scene panel;294;494;2;Orc,Horde
A;charactercreate-startingzone-orc;Backgrounds and panels;SL;Orc start;1022;664;2;Orc,Earth
A;talents-background-rogue-outlaw;Backgrounds and panels;DF;Outlaw talent backdrop;1612;774;2;Rogue,Naval
T;5482420;Backgrounds and panels;TWW;Painted mural;512;512;2;Nature,Moon
A;dressingroom-background-paladin;Backgrounds and panels;BFA;Paladin dressing room;478;500;2;Paladin,Holy
A;legionmission-complete-background-paladin;Backgrounds and panels;LEG;Paladin order hall scene;690;333;2;Paladin,Holy,ClassHall
A;UI-Character-Info-Paladin-BG;Backgrounds and panels;LEG;Paladin panel;197;355;2;Paladin,Holy
T;1779946;Backgrounds and panels;BFA;Paladin stained glass window;512;512;2;Holy,Gold
T;2484185;Backgrounds and panels;BFA;Pale blue ice pattern;128;128;2;Frost
T;7549929;Backgrounds and panels;MID;Pale gold strands;512;512;2;Holy,Spirit
T;4573426;Backgrounds and panels;DF;Pale wave bands;512;512;2;Frost,Water
A;transmog-background-race-pandaren;Backgrounds and panels;LEG;Pandaren scene panel;294;494;2;Pandaren,Eastern
A;charactercreate-startingzone-pandaren;Backgrounds and panels;SL;Pandaren start;1022;664;2;Eastern,Pandaren
A;accountupgradebanner-mop;Backgrounds and panels;WOD;Pandaria art;200;117;2;Eastern,Pandaren
A;ChromieTime-Portrait-Small-MistsofPandaria;Backgrounds and panels;PRE;Pandaria scene;312;173;2;Eastern,Landscape
A;timerunning-infographic-background;Backgrounds and panels;TWW;Pandaria timerunning scene;811;539;2;Pandaren
A;UI-Frame-Alliance-CardParchmentWider;Backgrounds and panels;BFA;Parchment card wide;515;438;2;Parchment
A;parchmentpopup-bottom;Backgrounds and panels;BFA;Parchment popup piece;498;167;2;Parchment
A;parchmentpopup-bottomleft;Backgrounds and panels;BFA;Parchment popup piece;167;167;2;Parchment
A;parchmentpopup-bottomright;Backgrounds and panels;BFA;Parchment popup piece;167;167;2;Parchment
A;parchmentpopup-left;Backgrounds and panels;BFA;Parchment popup piece;167;221;2;Parchment
A;parchmentpopup-right;Backgrounds and panels;BFA;Parchment popup piece;167;221;2;Parchment
A;parchmentpopup-top;Backgrounds and panels;BFA;Parchment popup piece;498;167;2;Parchment
A;parchmentpopup-topleft;Backgrounds and panels;BFA;Parchment popup piece;167;167;2;Parchment
A;parchmentpopup-topright;Backgrounds and panels;BFA;Parchment popup piece;167;167;2;Parchment
A;TalkingHeads-Horde-TextBackground;Backgrounds and panels;LEG;Parchment strip red edge;570;155;2;Parchment,Horde
A;TalkingHeads-Alliance-TextBackground;Backgrounds and panels;LEG;Parchment text strip;570;155;2;Parchment
T;6006715;Backgrounds and panels;MID;Pastel cosmic stars;256;256;2;Celestial,Arcane
T;7411120;Backgrounds and panels;MID;Pastel diagonal streaks;256;256;2;Arcane,Prismatic
T;3947320;Backgrounds and panels;SL;Pastel marble;512;512;2;Arcane,Prismatic
T;6043564;Backgrounds and panels;MID;Pink blue arcane marble;256;256;2;Arcane
T;1757782;Backgrounds and panels;BFA;Pink blue energy burst;512;512;2;Arcane
T;7318860;Backgrounds and panels;MID;Pink crystal facets;512;512;2;Crystal,Arcane
T;1273155;Backgrounds and panels;LEG;Pink electric liquid;256;256;2;Arcane,Blood
A;transmog-locationBG-glow;Backgrounds and panels;MID;Pink nebula glow;658;386;2;Arcane;;ADD
T;6211945;Backgrounds and panels;MID;Pink-blue cosmos;512;512;2;Celestial
T;6907570;Backgrounds and panels;MID;Pink-blue haze;256;256;2;Arcane,Prismatic
T;7136233;Backgrounds and panels;MID;Pink-blue nebula;128;128;2;Celestial,Arcane
T;5757653;Backgrounds and panels;TWW;Pink-blue nebula clouds;512;512;2;Celestial,Arcane
T;6080050;Backgrounds and panels;MID;Pink-teal stripes;256;256;2;Arcane
T;4551089;Backgrounds and panels;DF;Pink-teal swirl;512;512;2;Arcane,Spirit
A;plunderstorm-pvpqueue-sidebar-background;Backgrounds and panels;TWW;Pirate sidebar art;160;375;2;Plunderstorm,Naval
A;QuestBG-Parchment;Backgrounds and panels;SL;Plain quest parchment;299;407;2;Parchment
A;plunderstorm-majorfactions-plunderstorm-background;Backgrounds and panels;DF;Plunderstorm harbor backdrop;820;578;2;Naval,Plunderstorm
T;1006544;Backgrounds and panels;WOD;Podling poison goo;256;256;2;Poison,Nature
A;talents-background-evoker-preservation;Backgrounds and panels;DF;Preservation talent backdrop;1612;774;2;Evoker,Dragon,Nature
A;dressingroom-background-priest;Backgrounds and panels;BFA;Priest dressing room;478;500;2;Priest,Shadow
A;legionmission-complete-background-priest;Backgrounds and panels;LEG;Priest order hall scene;690;333;2;Priest,Shadow,ClassHall
T;5189478;Backgrounds and panels;TWW;Prismatic blobs;512;512;2;Prismatic
T;4272478;Backgrounds and panels;DF;Prismatic energy;256;256;2;Arcane,Crystal
T;6067171;Backgrounds and panels;MID;Prismatic ritual marble;256;256;2;Arcane,Prismatic
A;talents-background-paladin-protection;Backgrounds and panels;DF;Protection paladin talent backdrop;1612;774;2;Paladin,Holy
A;talents-background-warrior-protection;Backgrounds and panels;DF;Protection warrior talent backdrop;1612;774;2;Warrior,Metal
T;6389039;Backgrounds and panels;MID;Purple blight wisps;256;256;2;Shadow
T;1711154;Backgrounds and panels;BFA;Purple blue energy cells;256;256;2;Arcane,Void
T;5049457;Backgrounds and panels;DF;Purple blue swirl;512;512;2;Arcane,Void
T;1346462;Backgrounds and panels;LEG;Purple cobble cells;512;512;2;Void,Earth
A;CosmeticToast-Background;Backgrounds and panels;DF;Purple cosmetic toast;304;105;2;Arcane
T;5756264;Backgrounds and panels;TWW;Purple cosmic marble;512;512;2;Void,Celestial
T;1719759;Backgrounds and panels;BFA;Purple crackle veins;256;256;2;Arcane,Storm
T;1664293;Backgrounds and panels;BFA;Purple crystal glow;128;128;2;Crystal,Arcane
T;7411656;Backgrounds and panels;MID;Purple curl pattern;256;256;2;Arcane,Shadow
T;942150;Backgrounds and panels;WOD;Purple electric liquid;256;256;2;Arcane,Storm
T;1415602;Backgrounds and panels;LEG;Purple faceted crystal;512;512;2;Arcane,Crystal
T;968770;Backgrounds and panels;WOD;Purple fire;128;128;2;Arcane
T;8162633;Backgrounds and panels;MID;Purple flame texture;256;256;2;Shadow,Void
T;1689521;Backgrounds and panels;BFA;Purple flame tile;512;512;2;Arcane,Void
T;2125386;Backgrounds and panels;BFA;Purple flame wall;256;256;2;Void,Arcane
T;4876482;Backgrounds and panels;DF;Purple lava;256;256;2;Void,Molten
T;6727965;Backgrounds and panels;MID;Purple lightning cells;256;256;2;Void,Storm
T;6984004;Backgrounds and panels;MID;Purple lightning on black;128;128;2;Shadow,Lightning
T;1503339;Backgrounds and panels;LEG;Purple magic cloud;512;512;2;Arcane
T;4881354;Backgrounds and panels;DF;Purple marbled swirl;512;512;2;Arcane,Void
T;4741750;Backgrounds and panels;DF;Purple night sky;512;512;2;Celestial,Void
T;1503338;Backgrounds and panels;LEG;Purple pyroclastic cloud;512;512;2;Shadow,Arcane
A;NzothScenario-Tracker-frame;Backgrounds and panels;BFA;Purple scenario frame;506;160;2;Void
T;1693093;Backgrounds and panels;BFA;Purple shadow blobs;256;256;2;Shadow
T;1687998;Backgrounds and panels;BFA;Purple shadow creep;512;512;2;Shadow
T;1958669;Backgrounds and panels;BFA;Purple shadow fire;128;128;2;Shadow
T;2126814;Backgrounds and panels;BFA;Purple shadow glow;256;256;2;Shadow
T;1826050;Backgrounds and panels;BFA;Purple shadow smoke;256;256;2;Shadow,Smoke
A;subsupgrade-banner-midnight-bg;Backgrounds and panels;MID;Purple smoke panel;287;364;2;Arcane,Void
T;1000656;Backgrounds and panels;WOD;Purple souls;256;256;2;Shadow,Spirit
T;1271824;Backgrounds and panels;LEG;Purple splat pattern;256;256;2;Shadow
T;5076244;Backgrounds and panels;DF;Purple starry nebula;512;512;2;Celestial,Arcane
T;7850603;Backgrounds and panels;MID;Purple toxin veins;256;256;2;Shadow,Poison
T;1676218;Backgrounds and panels;BFA;Purple unholy goop;256;256;2;Shadow
T;1344753;Backgrounds and panels;LEG;Purple veins;256;256;2;Arcane
T;1729513;Backgrounds and panels;BFA;Purple void nebula;512;512;2;Void,Celestial
T;1854553;Backgrounds and panels;BFA;Purple void web;256;256;2;Void,Arcane
T;2011678;Backgrounds and panels;BFA;Purple warlock wisps;128;128;2;Shadow
T;878923;Backgrounds and panels;WOD;Purple white corruption;512;512;2;Void,Arcane
T;1612978;Backgrounds and panels;LEG;Purple wisps with lightning;256;256;2;Arcane,Void
T;1616690;Backgrounds and panels;LEG;Purple wispy energy;128;128;2;Arcane
T;5456771;Backgrounds and panels;TWW;Purple-black veins;256;256;2;Shadow,Void
T;5403978;Backgrounds and panels;TWW;Quilted heart cushion panel;1024;1024;2;Festive
T;1030720;Backgrounds and panels;WOD;Rainbow sparkle wisps;256;256;2;Prismatic,Arcane
A;pvpqueue-background-rated;Backgrounds and panels;BFA;Rated PvP red hall;387;291;2;Horde,Blood
T;1716131;Backgrounds and panels;BFA;Red black ember smoke;256;256;2;Fire,Shadow
T;5612076;Backgrounds and panels;TWW;Red blotches;256;256;2;Blood
T;4637483;Backgrounds and panels;DF;Red cell pattern;256;256;2;Blood
T;1346464;Backgrounds and panels;LEG;Red cobble cells;512;512;2;Blood,Earth
T;1395175;Backgrounds and panels;LEG;Red crackle tile;256;256;2;Blood,Fire
T;1614759;Backgrounds and panels;LEG;Red crystal;512;512;2;Crystal,Blood
T;999710;Backgrounds and panels;WOD;Red crystal;256;256;2;Crystal,Blood
T;1970349;Backgrounds and panels;BFA;Red fire creep;512;512;2;Fire
T;3039597;Backgrounds and panels;SL;Red fire haze;256;256;2;Fire
T;4212018;Backgrounds and panels;DF;Red fire tile;256;256;2;Fire
T;1617518;Backgrounds and panels;LEG;Red flame tile;256;256;2;Blood,Fire
T;1778144;Backgrounds and panels;LEG;Red forest silhouette;256;256;2;Blood,Spooky
T;904333;Backgrounds and panels;WOD;Red goo;256;256;2;Blood,Fire
T;1728322;Backgrounds and panels;BFA;Red goop;256;256;2;Blood
T;4390749;Backgrounds and panels;DF;Red lava veins;1024;1024;2;Fire,Molten
T;4742419;Backgrounds and panels;DF;Red lava veins;512;512;2;Blood,Molten
T;6371058;Backgrounds and panels;TWW;Red lightning veins;128;128;2;Blood,Storm
T;944883;Backgrounds and panels;WOD;Red nether nebula;256;256;2;Celestial,Blood
T;4569767;Backgrounds and panels;DF;Red orange forge marble;256;256;2;Fire,Molten
A;honorsystem-prestige-laurel-bg-horde;Backgrounds and panels;LEG;Red silk disc;134;134;2;Horde,Blood
T;3057984;Backgrounds and panels;SL;Red strands;256;256;2;Blood
T;3487167;Backgrounds and panels;SL;Red strands;512;512;2;Blood
T;1723045;Backgrounds and panels;LEG;Red tech panel;256;256;2;Blood,Tech
T;3952786;Backgrounds and panels;SL;Red vines;512;512;2;Venthyr,Blood
T;3235751;Backgrounds and panels;SL;Red wavy wash;512;512;2;Venthyr,Blood
T;7819701;Backgrounds and panels;MID;Red-black haze;256;256;2;Blood,Fire
T;3734302;Backgrounds and panels;SL;Red-black wave bands;512;512;2;Blood,Shadow
T;3391960;Backgrounds and panels;SL;Red-black wavy lines;512;512;2;Venthyr,Blood
T;1522978;Backgrounds and panels;LEG;Red-orange shadowfill;256;256;2;Blood,Fire
T;1936745;Backgrounds and panels;LEG;Red-orange veins;256;256;2;Fire,Blood
T;1109037;Backgrounds and panels;LEG;Rejuvenation wisps;128;128;2;Nature
A;Relicforge-background;Backgrounds and panels;LEG;Relic forge backdrop;469;555;2;Shadow,Arcane
A;Relicforge-Relicsbackground;Backgrounds and panels;LEG;Relic forge inner panel;422;398;2;Shadow,Gold
A;CovenantSanctum-Renown-Background-Kyrian;Backgrounds and panels;SL;Renown Background Kyrian;720;503;2;Kyrian
A;CovenantSanctum-Renown-Background-Necrolord;Backgrounds and panels;SL;Renown Background Necrolord;720;503;2;Necrolord
A;CovenantSanctum-Renown-Background-Necrolord-zhCN;Backgrounds and panels;SL;Renown Background Necrolord zh CN;720;503;2;Necrolord
A;CovenantSanctum-Renown-Background-Nightfae;Backgrounds and panels;SL;Renown Background Nightfae;720;503;2;NightFae
A;CovenantSanctum-Renown-Background-Venthyr;Backgrounds and panels;SL;Renown Background Venthyr;720;503;2;Venthyr
A;talents-background-druid-restoration;Backgrounds and panels;DF;Restoration druid talent backdrop;1612;774;2;Druid,Nature
A;talents-background-shaman-restoration;Backgrounds and panels;DF;Restoration shaman talent backdrop;1612;774;2;Shaman,Water
A;talents-background-paladin-retribution;Backgrounds and panels;DF;Retribution talent backdrop;1612;774;2;Paladin,Holy
A;UI-Frame-VenthyrChoice-CardParchment;Backgrounds and panels;SL;Revendreth choice card art;252;464;2;Venthyr,Spooky
A;_GarrMissionLocation-Revendreth-Mid;Backgrounds and panels;SL;Revendreth vista;1024;285;2;Landscape,Venthyr
T;1970341;Backgrounds and panels;BFA;Roaring fire energy;256;256;2;Fire
T;1379076;Backgrounds and panels;LEG;Dice face - compass;150;163;2;Rogue,Parchment;0.05078,0.34375,0.05078,0.36914
T;1379076;Backgrounds and panels;LEG;Dice face - crossed swords;164;163;2;Rogue,Parchment;0.33984,0.66016,0.05078,0.36914
T;1379076;Backgrounds and panels;LEG;Dice face - skull;164;163;2;Rogue,Parchment;0.65625,0.97656,0.05078,0.36914
T;1379076;Backgrounds and panels;LEG;Dice face - ship;177;170;2;Rogue,Parchment;0.33984,0.68555,0.36523,0.69727
T;1379076;Backgrounds and panels;LEG;Dice face - cannonballs;151;170;2;Rogue,Parchment;0.68164,0.97656,0.36523,0.69727
T;1379076;Backgrounds and panels;LEG;Dice face - chest;164;150;2;Rogue,Parchment;0.33984,0.66016,0.69336,0.98633
A;dressingroom-background-rogue;Backgrounds and panels;BFA;Rogue dressing room;478;500;2;Rogue,Shadow
A;legionmission-complete-background-rogue;Backgrounds and panels;LEG;Rogue order hall scene;690;333;2;Rogue,Shadow,ClassHall
T;6730575;Backgrounds and panels;MID;Ruins portal vignette;512;512;2;Nature
T;4665459;Backgrounds and panels;DF;Sand dunes;512;512;2;Earth
T;1862453;Backgrounds and panels;BFA;Sand wispy energy;256;256;2;Earth,Smoke
T;1728310;Backgrounds and panels;BFA;Shadow creep;512;512;2;Shadow
T;1277553;Backgrounds and panels;LEG;Shadow lava;256;256;2;Shadow,Void
T;876175;Backgrounds and panels;WOD;Shadow priest smoke;128;128;2;Shadow,Arcane
A;talents-background-priest-shadow;Backgrounds and panels;DF;Shadow priest talent backdrop;1612;774;2;Priest,Shadow
T;2126808;Backgrounds and panels;BFA;Shadow urn mist;256;256;2;Shadow
T;4730345;Backgrounds and panels;DF;Shadowflame lava;256;256;2;Fire,Void,Molten
T;5305483;Backgrounds and panels;TWW;Shadowflame marble;256;256;2;Fire,Shadow
T;4703691;Backgrounds and panels;DF;Shadowflame panel;256;256;2;Fire,Shadow
A;delve-entrance-background-shadowguard-point;Backgrounds and panels;TWW;Shadowguard delve scene;584;384;2;Void,Arcane
A;accountupgradebanner-shadowlands;Backgrounds and panels;SL;Shadowlands art;200;134;2;Shadow,Maw
A;ChromieTime-Portrait-Small-Shadowlands;Backgrounds and panels;SL;Shadowlands scene;312;173;2;Shadow,Maw
A;_GarrMissionLocation-ShadowmoonValley-Back;Backgrounds and panels;WOD;Shadowmoon night clouds;1024;285;2;Celestial,Shadow
A;_GarrMissionLocation-ShadowmoonSea-Mid;Backgrounds and panels;WOD;Shadowmoon sea;1024;285;2;Landscape,Water
A;_GarrMissionLocation-ShadowmoonValley-Mid;Backgrounds and panels;WOD;Shadowmoon Valley vista;1024;285;2;Landscape,Celestial,Shadow
A;dressingroom-background-shaman;Backgrounds and panels;BFA;Shaman grove backdrop;478;500;2;Shaman,Nature
A;legionmission-complete-background-shaman;Backgrounds and panels;LEG;Shaman order hall scene;690;333;2;Shaman,Earth,ClassHall
T;1626013;Backgrounds and panels;LEG;Sharp fire cloud;512;512;2;Fire
A;Showdowns-Background-Naigtal;Backgrounds and panels;MID;Showdown backdrop Naigtal;584;384;2;Shadow,Void
A;Showdowns-Background-Val;Backgrounds and panels;MID;Showdown backdrop Val;584;384;2;Shadow,Water
A;silvermoon_armory;Backgrounds and panels;MID;Silvermoon armory room;162;162;2;Silvermoon,Regal
A;silvermoon_displayroom;Backgrounds and panels;MID;Silvermoon display room;162;162;2;Silvermoon,Regal
A;silvermoon_loftystudy;Backgrounds and panels;MID;Silvermoon lofty study;162;162;2;Silvermoon,Regal
A;silvermoon_smallstudy;Backgrounds and panels;MID;Silvermoon small study;162;162;2;Silvermoon,Regal
A;_GarrMissionLocation-SilverpineForest-Mid;Backgrounds and panels;WOD;Silverpine vista;1024;285;2;Landscape,Spooky
T;1356882;Backgrounds and panels;LEG;Sinkhole lava star;512;512;2;Molten,Earth
T;5315307;Backgrounds and panels;WOD;Sir Finley painting;1024;1024;2;Murloc
A;Professions-Recipe-Background-Skinning;Backgrounds and panels;DF;Skinning embossed panel;675;548;2;Profession,Parchment
T;1547491;Backgrounds and panels;LEG;Snowfrost cloud;512;512;2;Frost
T;1412741;Backgrounds and panels;LEG;Soft purple cloud;512;512;2;Shadow,Smoke
T;7880169;Backgrounds and panels;SL;Soulbind teal cells;128;128;2;Kyrian,Spirit
T;7880186;Backgrounds and panels;SL;Soulbind teal pattern;256;256;2;Kyrian,Spirit
A;Soulbinds_Background;Backgrounds and panels;SL;Soulbinds backdrop;888;876;2;Soulbind,Covenant,Shadow
A;_GarrMissionLocation-SouthernBarrens-Mid;Backgrounds and panels;WOD;Southern Barrens vista;1024;285;2;Landscape,Earth
A;spellbook-background-evergreen-left;Backgrounds and panels;TWW;Spellbook parchment left;806;805;2;Parchment
A;spellbook-background-evergreen-right;Backgrounds and panels;TWW;Spellbook parchment right;807;805;2;Parchment
A;_GarrMissionLocation-SpiresofArak-Mid;Backgrounds and panels;WOD;Spires of Arak vista;1024;285;2;Landscape,Arakkoa
T;1372787;Backgrounds and panels;LEG;Spirit starry mist;128;128;2;Spirit,Celestial
T;1729861;Backgrounds and panels;BFA;Spirit wisps;256;256;2;Spirit
A;splash-610-right;Backgrounds and panels;LEG;Splash airship vignette;510;584;2;Parchment,Naval
A;splash-801A-right;Backgrounds and panels;BFA;Splash Alliance heroes;510;584;2;Parchment,Alliance
A;splash-1002-right;Backgrounds and panels;DF;Splash arcane vignette;510;584;2;Parchment,Arcane
A;splash-1205-right;Backgrounds and panels;MID;Splash arch vignette;510;584;2;Parchment,Arcane
A;splash-1010-right;Backgrounds and panels;TWW;Splash aurora crystals;510;584;2;Parchment,Crystal,Nature
A;splash-8202-right;Backgrounds and panels;SL;Splash Azshara;510;584;2;Parchment,Water,Void
A;splash-910-right;Backgrounds and panels;DF;Splash banshee;510;584;2;Parchment,Shadow
A;splash-825-right;Backgrounds and panels;SL;Splash banshee queen;510;584;2;Parchment,Shadow,Undead
A;splash-10271-right;Backgrounds and panels;TWW;Splash black dragon;510;584;2;Parchment,Dragon,Shadow
A;splash-1201-2-right;Backgrounds and panels;MID;Splash blue vignette;510;584;2;Parchment,Arcane
A;splash-boost-right;Backgrounds and panels;WOD;Splash boost gate;510;584;2;Parchment,Fire
A;splash-1001-right;Backgrounds and panels;DF;Splash cosmic vignette;510;584;2;Parchment,Celestial,Arcane
A;splash-1127-right;Backgrounds and panels;MID;Splash cottage;510;584;2;Parchment,Nature,Housing
A;splash-915-right;Backgrounds and panels;DF;Splash covenant sigils;510;586;2;Parchment,Covenant
A;splash-902-right;Backgrounds and panels;SL;Splash dark armor;510;584;2;Parchment,Shadow
A;splash-9102-right;Backgrounds and panels;DF;Splash dark castle;510;584;2;Parchment,Venthyr,Shadow
A;splash-810-right;Backgrounds and panels;BFA;Splash dark forest;510;584;2;Parchment,Nature,Shadow
A;splash-1110-right;Backgrounds and panels;MID;Splash dark tower;510;584;2;Parchment,Earth
A;splash-1007-right;Backgrounds and panels;DF;Splash deep sea vignette;510;584;2;Parchment,Water
A;splash-725-right;Backgrounds and panels;BFA;Splash demon lord;510;584;2;Parchment,Fel,Fire
A;splash-1004-right;Backgrounds and panels;DF;Splash dragon sunset;510;584;2;Parchment,Dragon,Fire
A;splash-10202-right;Backgrounds and panels;TWW;Splash dream tree;510;584;2;Parchment,Nature,Celestial
A;splash-1201-right;Backgrounds and panels;MID;Splash elf vignette;510;584;2;Parchment,Silvermoon,Gold
A;splash-730-right;Backgrounds and panels;BFA;Splash elves;510;584;2;Parchment,Nature
A;splash-925-right;Backgrounds and panels;DF;Splash faction crests;510;584;2;Parchment,Alliance,Horde
A;splash-620-right;Backgrounds and panels;LEG;Splash fel vignette;510;584;2;Parchment,Fel
A;splash-704-right;Backgrounds and panels;LEG;Splash fel warrior;510;584;2;Parchment,Fel
A;splash-601-right;Backgrounds and panels;WOD;Splash fire gate;510;584;2;Parchment,Fire
A;splash-1110-2-right;Backgrounds and panels;MID;Splash forge hall;510;584;2;Parchment,Fire,Earth
A;splash-10262-right;Backgrounds and panels;TWW;Splash gem vignette;510;584;2;Parchment,Crystal,Arcane
A;splash-1015-right;Backgrounds and panels;TWW;Splash gold clockwork;510;584;2;Parchment,Titan,Gold
A;splash-1005-right;Backgrounds and panels;DF;Splash gold vignette;510;584;2;Parchment,Gold
A;splash-1210-right;Backgrounds and panels;MID;Splash green ruins;510;584;2;Parchment,Nature
A;splash-801H-right;Backgrounds and panels;BFA;Splash green sea;510;584;2;Parchment,Water,Nature
A;splash-12102-right;Backgrounds and panels;MID;Splash green vignette;510;584;2;Parchment,Fel,Nature
A;splash-815-right;Backgrounds and panels;BFA;Splash heroes;510;584;2;Parchment,Horde
A;splash-1100-right;Backgrounds and panels;TWW;Splash heroes vignette;510;584;2;Parchment,Earth
A;splash-1100Release-right;Backgrounds and panels;MID;Splash heroes vignette;510;584;2;Parchment,Nature
A;splash-1105-2-right;Backgrounds and panels;MID;Splash heroes vignette;510;584;2;Parchment,Holy
A;splash-1122-right;Backgrounds and panels;MID;Splash heroine;510;584;2;Parchment,Arcane
A;splash-1003-right;Backgrounds and panels;DF;Splash island vignette;510;584;2;Parchment,Nature
A;splash-1115-right;Backgrounds and panels;MID;Splash knight;510;584;2;Parchment,Holy,Metal
A;splash-9202-right;Backgrounds and panels;DF;Splash Lich King;510;584;2;Parchment,Frost,Undead
A;splash-735-right;Backgrounds and panels;BFA;Splash light and dark;510;584;2;Parchment,Holy,Shadow
A;splash-1117-right;Backgrounds and panels;MID;Splash lightning machine;510;584;2;Parchment,Storm,Tech
A;splash-901-right;Backgrounds and panels;SL;Splash Maw tower;510;586;2;Parchment,Shadow,Covenant
A;splash-1200-right;Backgrounds and panels;MID;Splash Midnight void;510;584;2;Parchment,Void,Shadow
A;splash-705-right;Backgrounds and panels;LEG;Splash moonlit peaks;510;584;2;Parchment,Celestial,Nature
A;splash-710-right;Backgrounds and panels;LEG;Splash moonlit tower;510;584;2;Parchment,Shadow,Celestial
A;splash-11001-right;Backgrounds and panels;MID;Splash nerubian vignette;510;584;2;Parchment,Void,Nerubian
A;splash-801-right;Backgrounds and panels;BFA;Splash night fleet;510;584;2;Parchment,Naval,Water
A;splash-11152-right;Backgrounds and panels;MID;Splash night tower;510;584;2;Parchment,Shadow
A;splash-600-right;Backgrounds and panels;WOD;Splash pandaren vignette;510;584;2;Parchment,Eastern
A;splash-720-right;Backgrounds and panels;LEG;Splash red dragon;510;584;2;Parchment,Dragon,Fire
A;splash-9252-right;Backgrounds and panels;DF;Splash red eye;510;584;2;Parchment,Fire,Shadow
A;splash-8102-right;Backgrounds and panels;BFA;Splash red sky;510;584;2;Parchment,Fire
A;splash-820-right;Backgrounds and panels;SL;Splash sea city;510;584;2;Parchment,Water
A;splash-1107-right;Backgrounds and panels;MID;Splash storm airship;510;584;2;Parchment,Storm,Tech
A;splash-1020-right;Backgrounds and panels;TWW;Splash teal grove;510;584;2;Parchment,Nature
A;splash-1017-right;Backgrounds and panels;TWW;Splash teal swirl;508;584;2;Parchment,Water,Arcane
A;splash-920-right;Backgrounds and panels;DF;Splash teal vale;510;584;2;Parchment,Nature
A;splash-112-right;Backgrounds and panels;MID;Splash void beast;510;584;2;Parchment,Void
A;splash-830-right;Backgrounds and panels;SL;Splash void eye;510;584;2;Parchment,Void
A;splash-1207-right;Backgrounds and panels;MID;Splash void eye portal;510;584;2;Parchment,Void
A;splash-8302-right;Backgrounds and panels;SL;Splash void mushroom;510;584;2;Parchment,Void
A;splash-1027-right;Backgrounds and panels;TWW;Splash void vignette;510;584;2;Parchment,Void
A;splash-10102-right;Backgrounds and panels;TWW;Splash volcano vignette;510;584;2;Parchment,Fire,Molten
A;splash-1025-right;Backgrounds and panels;TWW;Splash white beast;510;584;2;Parchment,Nature
A;splash-1026-right;Backgrounds and panels;TWW;Splash white steed;510;584;2;Parchment,Holy,Nature
A;heartofazeroth-animation-stars;Backgrounds and panels;SL;Star field;512;512;2;Celestial;;ADD
A;Soulbinds_Tree_ActivateFX_Stars;Backgrounds and panels;SL;Starfield;512;512;2;Celestial,Soulbind;;ADD
T;1273172;Backgrounds and panels;LEG;Starfield;256;256;2;Celestial;;ADD
T;5371799;Backgrounds and panels;TWW;Starry dream wash;256;256;2;Nature,Celestial
T;4219047;Backgrounds and panels;DF;Starry green clouds;256;256;2;Nature,Celestial
T;1664295;Backgrounds and panels;BFA;Starry violet wisps;256;256;2;Arcane,Celestial
A;thewarwithin-majorfactions-stars-background;Backgrounds and panels;SL;Stars faction backdrop;820;578;2;Arcane,Celestial
T;6730863;Backgrounds and panels;MID;Stone gate portal vignette;512;512;2;Earth
A;thewarwithin-majorfactions-storm-background;Backgrounds and panels;SL;Storm faction scene;820;578;2;KhazAlgar,Storm
A;_GarrMissionLocation-Stormheim-Mid;Backgrounds and panels;WOD;Stormheim vista;1024;285;2;Landscape,Vrykul
A;_GarrMissionLocation-Stormsong-Mid;Backgrounds and panels;WOD;Stormsong vista;1024;285;2;Landscape,Nature
A;stormwind_armory;Backgrounds and panels;MID;Stormwind armory room;162;162;2;Stormwind,Alliance
A;stormwind_displayroom;Backgrounds and panels;MID;Stormwind display room;162;162;2;Stormwind,Alliance
A;stormwind_grandhall;Backgrounds and panels;MID;Stormwind grand hall;162;162;2;Stormwind,Alliance
A;stormwind_kitchen;Backgrounds and panels;MID;Stormwind kitchen;162;162;2;Stormwind,Alliance
T;5198914;Backgrounds and panels;TWW;Stylized fel flames;256;256;2;Fel
T;4007024;Backgrounds and panels;SL;Stylized lava;512;512;2;Fire,Molten
T;1965835;Backgrounds and panels;BFA;Stylized red flames;256;256;2;Fire
A;talents-background-rogue-subtlety;Backgrounds and panels;DF;Subtlety talent backdrop;1612;774;2;Rogue,Shadow
T;1011803;Backgrounds and panels;WOD;Sun lightning on black;256;256;2;Holy,Lightning
A;delve-entrance-background-sunkiller-sanctum;Backgrounds and panels;TWW;Sunkiller delve scene;584;384;2;Void,Arcane
T;1266965;Backgrounds and panels;LEG;Sunwell energy streaks;128;128;2;Holy,Gold
T;1776822;Backgrounds and panels;BFA;Suramar night scene;256;256;2;Nightborne,Arcane
T;1859002;Backgrounds and panels;LEG;Suramar portal view;256;256;2;Nightborne,Arcane
A;_GarrMissionLocation-Suramar-Mid;Backgrounds and panels;LEG;Suramar vista;1024;285;2;Landscape,Nightborne,Arcane
A;talents-background-hunter-survival;Backgrounds and panels;DF;Survival talent backdrop;1612;774;2;Hunter,Tribal
T;1021104;Backgrounds and panels;WOD;Swirling starfield;256;256;2;Celestial
A;Professions-Recipe-Background-Tailoring;Backgrounds and panels;DF;Tailoring embossed panel;675;548;2;Profession,Parchment
A;_GarrMissionLocation-Talador-Mid;Backgrounds and panels;WOD;Talador vista;1024;285;2;Landscape,Draenei
T;1346466;Backgrounds and panels;LEG;Tan cobble cells;512;512;2;Earth
T;4662817;Backgrounds and panels;DF;Tan leather filigree;256;256;2;Neutral,Earth
A;_GarrMissionLocation-TannanJungle-Mid;Backgrounds and panels;WOD;Tanaan Jungle vista;1024;285;2;Landscape,Fel
A;_GarrMissionLocation-TannanSea-Mid;Backgrounds and panels;WOD;Tanaan sea;1024;285;2;Landscape,Water
A;transmog-background-race-tauren;Backgrounds and panels;LEG;Tauren scene panel;294;494;2;Tauren,Tribal
A;charactercreate-startingzone-tauren;Backgrounds and panels;SL;Tauren start;1022;664;2;Tribal,Nature
T;1671764;Backgrounds and panels;BFA;Teal arcane wisps;256;256;2;Frost,Arcane
T;1757788;Backgrounds and panels;LEG;Teal argus creep;512;512;2;Void,Celestial;;ADD
T;1387969;Backgrounds and panels;LEG;Teal corruption;512;512;2;Void,Water
T;5355916;Backgrounds and panels;TWW;Teal dragon energy;256;256;2;Water,Dragon
T;4548460;Backgrounds and panels;DF;Teal dream strands;256;256;2;Nature,Water
T;2735672;Backgrounds and panels;BFA;Teal energy;256;256;2;Spirit,Water
T;1769132;Backgrounds and panels;LEG;Teal forest silhouette;512;512;2;Water,Spooky
T;6389052;Backgrounds and panels;MID;Teal gloom liquid;256;256;2;Water,Frost
T;1724737;Backgrounds and panels;BFA;Teal nebula;512;512;2;Water,Celestial
T;6730466;Backgrounds and panels;MID;Teal portal vignette;512;512;2;Water
T;3447949;Backgrounds and panels;SL;Teal soul swirls;256;256;2;Spirit
T;4219057;Backgrounds and panels;DF;Teal starfield cloud;256;256;2;Celestial,Arcane
T;1757785;Backgrounds and panels;LEG;Teal starry nebula;512;512;2;Water,Celestial;;ADD
T;3580551;Backgrounds and panels;SL;Teal swirl;512;512;2;Water,Spirit
T;7868604;Backgrounds and panels;MID;Teal toxic cells;128;128;2;Poison
T;1445067;Backgrounds and panels;LEG;Teal water;256;256;2;Water
T;5332774;Backgrounds and panels;TWW;Teal wavy bands;256;256;2;Spirit,Water
T;6730851;Backgrounds and panels;MID;Temple portal vignette;512;512;2;Gold,Fire
T;3197187;Backgrounds and panels;BFA;Tentacle hide;1024;1024;2;Void,Earth
A;CovenantSanctum-Text-Border-Kyrian;Backgrounds and panels;SL;Text Border Kyrian;257;292;2;Kyrian
A;CovenantSanctum-Text-Border-Necrolord;Backgrounds and panels;SL;Text Border Necrolord;257;292;2;Necrolord
A;CovenantSanctum-Text-Border-Nightfae;Backgrounds and panels;SL;Text Border Nightfae;257;292;2;NightFae
A;CovenantSanctum-Text-Border-Venthyr;Backgrounds and panels;SL;Text Border Venthyr;257;292;2;Venthyr
T;1486946;Backgrounds and panels;LEG;Thal'kiel rune 1;59;65;2;Warlock,Fel,Runic;0.63086,0.74609,0.30859,0.43555
T;1486946;Backgrounds and panels;LEG;Thal'kiel rune circle;115;222;2;Warlock,Fel,Runic;0.75781,0.98242,0.30664,0.74023
T;1486946;Backgrounds and panels;LEG;Thal'kiel glow orb;22;23;2;Warlock,Fel,Runic;0.45117,0.49414,0.40234,0.44727
T;1486946;Backgrounds and panels;LEG;Thal'kiel rune 2;58;70;2;Warlock,Fel,Runic;0.63672,0.75,0.45117,0.58789
T;1486946;Backgrounds and panels;LEG;Thal'kiel rune 3;57;62;2;Warlock,Fel,Runic;0.63086,0.74219,0.60938,0.73047
A;_GarrMissionLocation-TiragardeSound-Mid;Backgrounds and panels;WOD;Tiragarde vista;1024;285;2;Landscape,Naval
A;talenttree-TitanConsole-background;Backgrounds and panels;WOD;Titan console panel;580;940;2;Titan
T;6730857;Backgrounds and panels;MID;Titan hall portal vignette;512;512;2;Arcane,Titan
T;3023252;Backgrounds and panels;SL;Titan power meter metal;256;256;2;Titan,Metal
A;talenttree-torghast-background;Backgrounds and panels;SL;Torghast engraved panel;320;455;2;Torghast,Gold
A;jailerstower-wayfinder-tierbackground-soulforges;Backgrounds and panels;SL;Torghast red round vignette;91;91;2;Maw,Fire,Blood
A;jailerstower-wayfinder-tierbackground-theupperreaches;Backgrounds and panels;SL;Torghast red round vignette;91;91;2;Maw,Fire,Blood
A;jailerstower-wayfinder-tierbackground-coldheartinterstitia;Backgrounds and panels;SL;Torghast round vignette;91;91;2;Maw,Frost
A;jailerstower-wayfinder-tierbackground-fracturechambers;Backgrounds and panels;SL;Torghast round vignette;91;91;2;Maw,Frost
A;jailerstower-wayfinder-tierbackground-skoldushall;Backgrounds and panels;SL;Torghast round vignette;91;91;2;Maw,Frost
A;jailerstower-wayfinder-background;Backgrounds and panels;SL;Torghast tower scene;807;569;2;Maw,Shadow
T;5680179;Backgrounds and panels;TWW;Toxic bubbles;512;512;2;Poison
T;7712926;Backgrounds and panels;MID;Toxic bubbles;512;512;2;Poison
T;2126822;Backgrounds and panels;BFA;Toxic green bubbles;256;256;2;Fel,Plague
T;8198353;Backgrounds and panels;MID;Toxic holes;256;256;2;Poison,Fel
A;transmog-background-race-troll;Backgrounds and panels;LEG;Troll scene panel;294;494;2;Troll,Tribal
A;charactercreate-startingzone-troll;Backgrounds and panels;SL;Troll start;1022;664;2;Troll
A;Dragonflight-MajorFactions-Tuskarr-Background;Backgrounds and panels;DF;Tuskarr faction backdrop;820;578;2;Dragonflight,Frost
A;charactercreate-startingzone-undead;Backgrounds and panels;SL;Undead start;1022;664;2;Undead,Spooky
A;_GarrMissionLocation-Underground-Back;Backgrounds and panels;WOD;Underground cavern;1024;285;2;Cave,Shadow
A;delve-entrance-background-the-underkeep;Backgrounds and panels;TWW;Underkeep delve scene;584;384;2;Crystal,Arcane
A;thewarwithin-majorfactions-rocket-background;Backgrounds and panels;SL;Undermine backdrop;820;578;2;Goblin,Tech
T;6730854;Backgrounds and panels;MID;Underwater portal vignette;512;512;2;Water
A;talents-background-deathknight-unholy;Backgrounds and panels;DF;Unholy DK talent backdrop;1612;774;2;DeathKnight,Plague
T;1399837;Backgrounds and panels;LEG;Unstable green veins;256;256;2;Fel,Nature
A;CovenantSanctum-Upgrade-Background;Backgrounds and panels;SL;Upgrade Background;257;56;2;Shadowlands
A;_GarrMissionLocation-Valsharah-Mid;Backgrounds and panels;WOD;Val'sharah vista;1024;285;2;Landscape,Nature
A;Dragonflight-MajorFactions-Valdrakken-Background;Backgrounds and panels;DF;Valdrakken faction backdrop;820;578;2;Dragonflight,Arcane
A;talents-background-demonhunter-vengeance;Backgrounds and panels;DF;Vengeance talent backdrop;1612;774;2;DemonHunter,Arcane
A;CovenantChoice-Offering-Parchment-Venthyr;Backgrounds and panels;SL;Venthyr parchment;557;435;2;Venthyr,Parchment
A;UI-Frame-Venthyr-CardParchment;Backgrounds and panels;SL;Venthyr parchment card;254;439;2;Venthyr,Parchment
A;UI-Frame-Venthyr-CardParchmentWider;Backgrounds and panels;SL;Venthyr parchment card wide;515;438;2;Venthyr,Parchment
A;CovenantChoice-Offering-Preview-Frame-Background-Venthyr;Backgrounds and panels;SL;Venthyr preview backdrop;412;431;2;Venthyr
A;QuestBG-Venthyr;Backgrounds and panels;SL;Venthyr quest parchment;299;407;2;Parchment,Venthyr
A;CovenantSanctum-Background-Venthyr;Backgrounds and panels;SL;Venthyr sanctum backdrop;644;585;2;Venthyr
A;Soulbinds_Background_Venthyr;Backgrounds and panels;SL;Venthyr soulbinds backdrop;888;607;2;Venthyr,Soulbind
T;6389040;Backgrounds and panels;MID;Violet blight flow;512;512;2;DeathKnight,Shadow
T;1498877;Backgrounds and panels;LEG;Violet caustics;256;256;2;Arcane,Void
T;1134534;Backgrounds and panels;LEG;Violet corruption;512;512;2;Void,Arcane
T;6731242;Backgrounds and panels;MID;Violet energy weave;512;512;2;Arcane
T;7414787;Backgrounds and panels;MID;Violet flames;256;256;2;Void,Shadow
T;1398441;Backgrounds and panels;LEG;Violet lightning web;256;256;2;Storm,Arcane
T;1398978;Backgrounds and panels;LEG;Violet shadow wisps;256;256;2;Shadow,Arcane
T;1695014;Backgrounds and panels;BFA;Violet squiggles;256;256;2;Shadow
T;7525741;Backgrounds and panels;MID;Violet starry streaks;256;256;2;Arcane,Celestial
T;1398980;Backgrounds and panels;LEG;Violet storm veins;256;256;2;Arcane,Shadow
T;797469;Backgrounds and panels;WOD;Violet swirls;512;512;2;Shadow,Arcane
T;1596463;Backgrounds and panels;LEG;Violet void cells;256;256;2;Void,Arcane
T;953300;Backgrounds and panels;WOD;Violet void goop;256;256;2;Void,Arcane
T;6717634;Backgrounds and panels;MID;Violet wavy veins;512;512;2;Void
T;6731240;Backgrounds and panels;MID;Violet wisps;256;256;2;Arcane
T;1692604;Backgrounds and panels;BFA;Violet-blue chunky energy;256;256;2;Void
T;6922881;Backgrounds and panels;MID;Void cosmic veins;512;512;2;Void,Arcane
A;AlliedRace-UnlockingFrame-ModelBackground-Voidelf;Backgrounds and panels;BFA;Void Elf backdrop;314;578;2;VoidElf,Void
T;6891887;Backgrounds and panels;MID;Void ripple streaks;512;512;2;Arcane,Void
T;5041652;Backgrounds and panels;DF;Void smoke swirl;512;512;2;Void
T;6717604;Backgrounds and panels;MID;Void spear veins;512;512;2;Void
T;4696780;Backgrounds and panels;DF;Void swirl;512;512;2;Void
T;1687629;Backgrounds and panels;BFA;Void tendrils;256;256;2;Void,Shadow
T;3308406;Backgrounds and panels;SL;Void tentacle stripes;512;512;2;Void,Water
T;2126806;Backgrounds and panels;BFA;Void urn mist;256;256;2;Void
A;_GarrMissionLocation-Voldun-Mid;Backgrounds and panels;WOD;Vol'dun desert vista;1024;285;2;Landscape,Earth
A;AlliedRace-UnlockingFrame-ModelBackground-Vulpera;Backgrounds and panels;BFA;Vulpera backdrop;314;578;2;Vulpera,Desert
A;accountupgradebanner-thewarwithin;Backgrounds and panels;WOD;War Within art;200;134;2;Earthen,Void
A;completiondialog-warwithincampaign-background;Backgrounds and panels;TWW;War Within campaign painting;770;598;2;KhazAlgar,Water
A;thewarwithin-landingpage-background;Backgrounds and panels;WOD;War Within landing backdrop;785;550;2;Earth,Shadow
A;completiondialog-twwpact-background;Backgrounds and panels;MID;War Within pact painting;770;598;2;KhazAlgar,Shadow
A;warboard-parchment;Backgrounds and panels;BFA;Warboard parchment;350;473;2;Parchment
A;dressingroom-background-warlock;Backgrounds and panels;BFA;Warlock backdrop;478;500;2;Warlock,Fel,Shadow
A;legionmission-complete-background-warlock;Backgrounds and panels;LEG;Warlock order hall scene;690;333;2;Warlock,Fel,ClassHall
A;accountupgradebanner-wod;Backgrounds and panels;WOD;Warlords art;200;117;2;Orc,Tribal
A;dressingroom-background-warrior;Backgrounds and panels;BFA;Warrior hall backdrop;478;500;2;Warrior,Fire
A;legionmission-complete-background-warrior;Backgrounds and panels;LEG;Warrior order hall scene;690;333;2;Warrior,Fire,ClassHall
T;4279040;Backgrounds and panels;DF;Water caustics;256;256;2;Water
T;4281028;Backgrounds and panels;DF;Water drops;256;256;2;Water
T;892356;Backgrounds and panels;WOD;Water foam;256;256;2;Water
T;1239098;Backgrounds and panels;LEG;Water veins;256;256;2;Water,Frost
T;3521958;Backgrounds and panels;SL;Wavy lines;256;256;2;Necrolord,Neutral
A;thewarwithin-majorfactions-web-background;Backgrounds and panels;SL;Web faction scene;820;578;2;KhazAlgar,Nerubian
A;welcome-background-keyart;Backgrounds and panels;MID;Welcome cottage key art;1920;1080;2;Housing,Nature
T;3154185;Backgrounds and panels;SL;White wavy lines;512;512;2;Kyrian
T;3511264;Backgrounds and panels;SL;White wavy lines;512;512;2;NightFae,Neutral
T;3521939;Backgrounds and panels;SL;White wavy lines;512;512;2;Kyrian
A;talents-background-monk-windwalker;Backgrounds and panels;DF;Windwalker talent backdrop;1612;774;2;Monk,Eastern
A;transmog-background-race-worgen;Backgrounds and panels;LEG;Worgen scene panel;294;494;2;Worgen,Spooky
A;charactercreate-startingzone-worgen;Backgrounds and panels;SL;Worgen start;1022;664;2;Worgen,Spooky
A;accountupgradebanner-wotlk;Backgrounds and panels;WOD;Wrath Lich King art;200;140;2;Frost,Undead
T;1395178;Backgrounds and panels;LEG;Yellow energy fire;256;256;2;Fire,Holy
T;5567047;Backgrounds and panels;TWW;Yellow lightning veins;256;256;2;Holy,Lightning
T;1940763;Backgrounds and panels;BFA;Yellow slime;256;256;2;Poison
T;1503321;Backgrounds and panels;LEG;Yellow veins;256;256;2;Holy,Gold
T;7938633;Backgrounds and panels;MID;Yellow-green cells;256;256;2;Poison
T;1398975;Backgrounds and panels;LEG;Yellow-green chaos wisps;256;256;2;Fel,Nature
A;AlliedRace-UnlockingFrame-ModelBackground-Zandalari;Backgrounds and panels;BFA;Zandalari backdrop;314;578;2;Zandalari,Troll
A;charactercreate-startingzone-zandalaritroll;Backgrounds and panels;BFA;Zandalari start;1022;664;2;Troll,Gold
T;2763598;Backgrounds and panels;BFA;Zandalari temple scene;256;256;2;Troll,Tribal,Gold
A;delve-entrance-background-zekvirs-lair;Backgrounds and panels;TWW;Zekvir lair delve scene;584;384;2;Blood,Fire
A;_GarrMissionLocation-Zuldazar-Mid;Backgrounds and panels;WOD;Zuldazar vista;1024;285;2;Landscape,Troll
T;4878195;Backgrounds and panels;DF;Academy art;256;128;3;Arcane
T;4196606;Backgrounds and panels;WOD;Alliance town panorama;1024;256;3;Alliance
A;Glues-AnnouncementPopup-Parchment-Bottom;Backgrounds and panels;LEG;Announcement parchment piece;541;184;3;Parchment
A;Glues-AnnouncementPopup-Parchment-Middle;Backgrounds and panels;LEG;Announcement parchment piece;540;126;3;Parchment
A;Glues-AnnouncementPopup-Parchment-Top;Backgrounds and panels;LEG;Announcement parchment piece;541;239;3;Parchment
T;4196549;Backgrounds and panels;WOD;Arathi panorama;1024;256;3;Nature
T;5947905;Backgrounds and panels;TWW;Arcane edge energy;256;256;3;Arcane
T;6930624;Backgrounds and panels;MID;Arcane frame energy;256;256;3;Arcane
T;6020540;Backgrounds and panels;MID;Arcane streak marble;256;256;3;Arcane
T;4196550;Backgrounds and panels;LEG;Argus panorama;1024;256;3;Fel,Void
A;ui-frame-legionartifact-overlay-middle;Backgrounds and panels;LEG;Artifact overlay;1142;609;3;Artifact,Shadow
A;ui-frame-legionartifact-overlay-sides;Backgrounds and panels;LEG;Artifact overlay;1142;609;3;Artifact,Shadow
A;ui-frame-legionartifact-overlay-vignette;Backgrounds and panels;LEG;Artifact overlay;1142;609;3;Artifact,Shadow
T;4196551;Backgrounds and panels;WOD;Ashenvale panorama;1024;256;3;Nature,Arcane
A;chromietime-portrait-large-battleforazeroth;Backgrounds and panels;SL;Azeroth world map;489;254;3;Map,Parchment
T;4196552;Backgrounds and panels;WOD;Azshara autumn panorama;1024;256;3;Nature,Gold
T;4196553;Backgrounds and panels;WOD;Azsuna panorama;1024;256;3;Nature,Water
T;4878188;Backgrounds and panels;DF;Azure Vaults dungeon art;256;128;3;Arcane
A;belameth_bedroom;Backgrounds and panels;MID;Belameth chamber;162;162;3;Arcane,Interior
A;belameth_theater;Backgrounds and panels;MID;Belameth chamber;162;162;3;Arcane,Interior
A;StreamCinematic-BFA-Large-Up;Backgrounds and panels;BFA;BFA cinematic;246;135;3;Alliance
T;1001685;Backgrounds and panels;WOD;Black rock;256;256;3;Earth,Shadow
T;4196557;Backgrounds and panels;WOD;Blackrock panorama;1024;256;3;Fire,Earth
T;4196554;Backgrounds and panels;WOD;Blackrock sky strip;1024;256;3;Fire
T;2203957;Backgrounds and panels;BFA;Blood splatter;256;256;3;Blood
T;2756980;Backgrounds and panels;BFA;Blue blobs;256;256;3;Water,Arcane
T;6941269;Backgrounds and panels;SL;Blue cloud;256;256;3;Arcane
T;7136985;Backgrounds and panels;SL;Blue cloud tile;256;256;3;Arcane,Frost
T;3614195;Backgrounds and panels;SL;Blue energy band;512;512;3;Arcane,Frost
T;2123266;Backgrounds and panels;BFA;Blue energy blots;256;256;3;Arcane,Frost
T;1757781;Backgrounds and panels;BFA;Blue energy frame;256;256;3;Frost,Arcane
T;1661549;Backgrounds and panels;BFA;Blue energy veins;256;256;3;Arcane,Storm
T;1729235;Backgrounds and panels;LEG;Blue flames;512;512;3;Frost,Arcane
T;4881347;Backgrounds and panels;DF;Blue goo veins;128;128;3;Water,Void
T;1371270;Backgrounds and panels;LEG;Blue mottled energy;128;128;3;Frost
T;1346469;Backgrounds and panels;LEG;Blue mottled stone;256;256;3;Water,Arcane
T;6653610;Backgrounds and panels;MID;Blue sky streaks;256;256;3;Water,Frost
A;Adventures-Missions-BG-01;Backgrounds and panels;WOD;Blue slate stone;256;256;3;Stone,Shadowlands
T;1733914;Backgrounds and panels;BFA;Blue sparkle veins;256;256;3;Arcane,Celestial
T;1729859;Backgrounds and panels;BFA;Blue spirit wisps;256;256;3;Frost,Spooky;;ADD
T;7065623;Backgrounds and panels;MID;Blue streaks;256;256;3;Arcane,Frost
T;2486686;Backgrounds and panels;BFA;Blue veins;256;256;3;Frost
T;5659422;Backgrounds and panels;TWW;Blue veins;256;256;3;Frost
T;6732993;Backgrounds and panels;MID;Blue veins;256;256;3;Water,Arcane
T;2114704;Backgrounds and panels;BFA;Blue void flames;256;256;3;Void,Arcane
T;6368880;Backgrounds and panels;MID;Blue water;512;512;3;Water
T;6372436;Backgrounds and panels;MID;Blue water;256;256;3;Water
T;2530677;Backgrounds and panels;BFA;Blue water caustics;256;256;3;Water,Frost
T;3461744;Backgrounds and panels;SL;Blue water cells;128;128;3;Water
T;796719;Backgrounds and panels;WOD;Blue water ripple;256;256;3;Water
T;1716969;Backgrounds and panels;BFA;Blue water tile;512;512;3;Water
T;5646472;Backgrounds and panels;TWW;Bone tendrils;512;512;3;Earth
T;4878189;Backgrounds and panels;DF;Brackenhide dungeon art;256;128;3;Nature
T;7658337;Backgrounds and panels;MID;Bright white smoke tile;512;512;3;Neutral
A;ui-candle-reward-slate;Backgrounds and panels;SL;Bronze reward slate;470;140;3;Earth
T;1711159;Backgrounds and panels;BFA;Brown earth;256;256;3;Earth
A;bank-frame-background;Backgrounds and panels;TWW;Brown flagstone tile;256;256;3;Stone
A;collections-background-tile;Backgrounds and panels;WOD;Brown leather tile;256;256;3;Neutral
A;themed-scenario-frame-2x;Backgrounds and panels;MID;Brown panel;505;160;3;Earth
A;UI-Background-Rock-Brown;Backgrounds and panels;MID;Brown rock tile;256;256;3;Stone,Earth
T;6372426;Backgrounds and panels;MID;Brown swirls;256;256;3;Earth
T;5387784;Backgrounds and panels;TWW;Brushed silver streaks;256;256;3;Neutral,Metal
A;StreamCinematic-BC-Large-Up;Backgrounds and panels;TWW;Burning Crusade cinematic;246;135;3;Fel
A;recruitafriend_rewardpane_parchment_generic;Backgrounds and panels;SL;Burnt edge parchment scroll;368;317;3;Parchment
A;CampCollection-BG-image3;Backgrounds and panels;MID;Camp cave;214;173;3;Cave,Frost
A;CampCollection-BG-image1;Backgrounds and panels;MID;Camp forest;214;173;3;Landscape,Nature
A;CampCollection-BG-image10;Backgrounds and panels;MID;Camp hall;214;173;3;Interior,Gold
A;CampCollection-BG-image2;Backgrounds and panels;MID;Camp meadow;214;173;3;Landscape,Nature
A;CampCollection-BG-image9;Backgrounds and panels;MID;Camp temple;214;173;3;Eastern,Interior
A;CampCollection-BG-image4;Backgrounds and panels;MID;Camp village;214;173;3;Landscape
A;CampCollection-BG-image7;Backgrounds and panels;MID;Camp village;214;173;3;Landscape
A;CampCollection-BG-image8;Backgrounds and panels;MID;Camp village;214;173;3;Landscape
A;StreamCinematic-CC-Large-Up;Backgrounds and panels;TWW;Cataclysm cinematic;246;135;3;Fire,Dragon
T;7716576;Backgrounds and panels;MID;Caustic cells;256;256;3;Water
A;centaurtalents-background;Backgrounds and panels;WOD;Centaur hide panel;372;267;3;Leather,Tribal
T;4507857;Backgrounds and panels;DF;Chilling breath;256;256;3;Frost
A;ChromieTime-Parchment;Backgrounds and panels;SL;Chromie parchment;401;514;3;Parchment
T;1498803;Borders and frames;LEG;Class hall panel - bottom edge;256;152;2;ClassHall,Legion;0,1,0.00391,0.30078
T;1498803;Borders and frames;LEG;Class hall panel - corner;218;139;2;ClassHall,Legion;0.00781,0.85938,0.30469,0.57617
T;1498804;Backgrounds and panels;LEG;Class hall combat ally piece;32;256;3;ClassHall
T;1498805;Backgrounds and panels;LEG;Class hall combat ally piece;256;256;3;ClassHall
A;_ClassHall_InfoBoxMission-Top;Backgrounds and panels;LEG;Class hall info box;256;135;3;ClassHall
A;accountupgradebanner-classic;Backgrounds and panels;WOD;Classic art;200;100;3;Dwarf
A;StreamCinematic-Classic-Large-Up;Backgrounds and panels;TWW;Classic cinematic;246;135;3;Neutral
A;parchmentpopup-background;Backgrounds and panels;BFA;Clean parchment square;275;275;3;Parchment
T;5792742;Backgrounds and panels;TWW;Cracked ground fissure;512;512;3;Earth,Stone
A;QuestBG-Parchment-Accessibility;Backgrounds and panels;SL;Cream torn parchment;299;407;3;Parchment
T;1115914;Backgrounds and panels;LEG;Creeping moss;512;512;3;Nature
A;CreditsScreen-Background-3;Backgrounds and panels;SL;Crimson parchment;512;512;3;Fire
T;6372307;Backgrounds and panels;MID;Crimson veins;256;256;3;Blood
T;5559427;Backgrounds and panels;TWW;Curly cloud tile;256;256;3;Neutral
T;6735698;Backgrounds and panels;MID;Cyan cell veins;256;256;3;Frost,Storm
T;1723058;Backgrounds and panels;LEG;Cyan currents;256;256;3;Water,Frost
T;2490946;Backgrounds and panels;BFA;Cyan goo;128;128;3;Water,Frost
T;4196558;Backgrounds and panels;WOD;Dalaran panorama;1024;256;3;Arcane
T;6891230;Backgrounds and panels;MID;Dark blue night;256;256;3;Void,Celestial
A;UI-Journeys-Delve-reward-Bar;Backgrounds and panels;TWW;Dark bronze panel;135;128;3;Earth
A;characterupdate_background;Backgrounds and panels;TWW;Dark brown gradient panel;422;708;3;Neutral
T;4202876;Backgrounds and panels;DF;Dark brown marble;256;256;3;Earth
T;5828974;Backgrounds and panels;TWW;Dark crimson smoke;512;512;3;Blood,Shadow
T;6839827;Backgrounds and panels;MID;Dark crystal field;512;512;3;Void,Crystal
A;delves-dashboard-card;Backgrounds and panels;TWW;Dark delve card;215;283;3;Earth,Leather
T;1355376;Backgrounds and panels;LEG;Dark dirt;512;512;3;Earth
T;2331943;Backgrounds and panels;BFA;Dark flesh;256;256;3;Void,Shadow
T;1966062;Backgrounds and panels;BFA;Dark grass;512;512;3;Nature,Shadow
A;islands-queue-background;Backgrounds and panels;BFA;Dark island map;922;620;3;Naval,Map
A;NoQuestsBackground;Backgrounds and panels;WOD;Dark leather panel;287;510;3;Leather
A;QuestLog-empty-quest-background;Backgrounds and panels;TWW;Dark leather quest panel;307;510;3;Leather
A;PetJournal-PetCard-BG;Backgrounds and panels;WOD;Dark pet card;408;171;3;Leather
T;1728324;Backgrounds and panels;BFA;Dark red camouflage;256;256;3;Blood,Earth
T;2119790;Backgrounds and panels;BFA;Dark red veins;256;256;3;Blood
T;1369455;Backgrounds and panels;LEG;Dark rock;1024;1024;3;Earth
T;3487852;Backgrounds and panels;SL;Dark smoke;256;256;3;Venthyr,Smoke
T;1669219;Backgrounds and panels;BFA;Dark smoke tile;256;256;3;Shadow
A;streamcinematic-generic-large-up;Backgrounds and panels;TWW;Dark stone plate;246;135;3;Earth
T;5879956;Icons and symbols;TWW;Teal void rune strip A;36;48;2;Void,Runic;0.75781,0.82812,0.17383,0.26758;ADD
T;5879956;Icons and symbols;TWW;Teal void rune strip B;41;57;2;Void,Runic;0.75781,0.83789,0.36133,0.47266;ADD
T;5879956;Icons and symbols;TWW;Teal void rune strip - alt A;39;46;2;Void,Runic;0.89648,0.97266,0.02148,0.11133;ADD
T;5879956;Icons and symbols;TWW;Teal void rune strip - alt B;38;61;2;Void,Runic;0.89258,0.9668,0.39453,0.51367;ADD
T;2005084;Backgrounds and panels;BFA;Dark tentacle field;256;256;3;Void,Blood
T;1716135;Backgrounds and panels;BFA;Dark vines;512;512;3;Nature,Spooky
T;4898621;Backgrounds and panels;DF;Dark void streaks;512;512;3;Void,Shadow
T;3154184;Backgrounds and panels;SL;Dark wavy lines;512;512;3;Kyrian
A;Garr_InfoBoxMission-BackgroundTile;Backgrounds and panels;WOD;Dark wood planks;256;256;3;Wood
A;scoreboard-background-warfronts-darkshore-horde;Backgrounds and panels;BFA;Darkshore green vista;1022;602;3;Landscape,Fel,Nature
T;4196559;Backgrounds and panels;WOD;Darkshore panorama;1024;256;3;Nature,Moon
T;3232856;Backgrounds and panels;SL;Deep blue blots;256;256;3;Arcane,Void
T;3575791;Backgrounds and panels;SL;Deep blue streak tile;512;512;3;Arcane,Water
T;2102831;Backgrounds and panels;BFA;Deep blue tile;512;512;3;Arcane
T;3051709;Backgrounds and panels;SL;Deep blue void tile;256;256;3;Void
T;1826053;Backgrounds and panels;BFA;Deep indigo backdrop;256;256;3;Void,Shadow
T;5049452;Backgrounds and panels;DF;Deep purple swirl;512;512;3;Void
T;2484183;Backgrounds and panels;BFA;Deep water;512;512;3;Water
T;3982255;Backgrounds and panels;SL;Dirt;256;256;3;Earth
A;StreamCinematic-WOD-Large-Up;Backgrounds and panels;WOD;Draenor cinematic;246;135;3;Horde,Metal
T;4878190;Backgrounds and panels;DF;Dragon Isles art;256;128;3;Dragon,Nature
A;StreamCinematic-Dragonflight-Large-Up;Backgrounds and panels;DF;Dragonflight cinematic;246;135;3;Dragon
A;UI-Frame-Dragonflight-BackgroundTile;Backgrounds and panels;DF;Dragonflight frame tile;256;256;3;Dragon
A;StreamCinematic-Dragonflight2-Large-Up;Backgrounds and panels;DF;Dragonflight sky cinematic;246;135;3;Dragon,Holy
A;dragonflight-scenario-TrackerHeader;Backgrounds and panels;DF;Dragonflight tracker header;243;77;3;Dragonflight
T;4196560;Backgrounds and panels;WOD;Drustvar panorama;1024;256;3;Spooky,Nature
T;6875172;Backgrounds and panels;MID;Durotar initiative backdrop;2048;1024;3;Horde,Earth
T;4196561;Backgrounds and panels;WOD;Durotar panorama;1024;256;3;Horde,Earth
A;EmberCourtScenario-TrackerHeader;Backgrounds and panels;SL;Ember Court red header;243;77;3;Venthyr,Blood
A;ClassHall_Follower-EquipmentBG;Backgrounds and panels;LEG;Equipment slot back;78;78;3;ClassHall
A;islands-queue-card-crestfall;Backgrounds and panels;SL;Faded island map card;412;268;3;Map,Naval
A;islands-queue-card-crestfall-dragon;Backgrounds and panels;SL;Faded island map card;412;268;3;Map,Naval
A;islands-queue-card-crestfall-orc;Backgrounds and panels;SL;Faded island map card;412;268;3;Map,Naval
A;islands-queue-card-crestfall-pirates;Backgrounds and panels;SL;Faded island map card;412;268;3;Map,Naval
A;evergreen-weeklyrewards-category-pvp;Backgrounds and panels;TWW;Faded PvP art;421;152;3;Blood
A;evergreen-weeklyrewards-category-raids;Backgrounds and panels;TWW;Faded raid art;405;172;3;Fire,Dragon
T;3511282;Backgrounds and panels;SL;Faint blue lines;512;512;3;NightFae
T;3308427;Backgrounds and panels;SL;Faint sigil wash;256;256;3;Neutral
T;3208949;Backgrounds and panels;SL;Faint smoke;256;256;3;Venthyr
T;3307012;Backgrounds and panels;SL;Faint smoke;256;256;3;Venthyr
T;3081584;Backgrounds and panels;SL;Faint white ring;1024;1024;3;Kyrian
T;3177010;Backgrounds and panels;SL;Faint teal orb;1024;1024;3;Kyrian
T;3311419;Backgrounds and panels;SL;Faint white shard burst;1024;1024;3;Venthyr
T;3525414;Backgrounds and panels;SL;Blue five-point flourish;1024;1024;3;NightFae
T;3641125;Backgrounds and panels;SL;Faint wash;256;256;3;Necrolord
T;3698714;Backgrounds and panels;SL;Faint wash;512;512;3;Kyrian
T;3698718;Backgrounds and panels;SL;Faint blue rune ring;512;512;3;Kyrian
T;3952781;Backgrounds and panels;SL;Faint wash;256;256;3;Venthyr
T;3521961;Backgrounds and panels;SL;Faint wavy lines;256;256;3;Necrolord
T;3521949;Backgrounds and panels;SL;Faint web;256;256;3;Necrolord
A;RecruitAFriend_Toast_Fancy;Backgrounds and panels;DF;Fancy parchment toast;274;95;3;Parchment,Gold
A;Legionfall_CommandCenter_UnderAttack;Backgrounds and panels;LEG;Fel assault vignette;187;81;3;Fel,Landscape
A;Legionfall_MageTower_UnderAttack;Backgrounds and panels;LEG;Fel assault vignette;187;81;3;Fel,Landscape
A;Legionfall_NetherDisruptor_UnderAttack;Backgrounds and panels;LEG;Fel assault vignette;187;81;3;Fel,Landscape
T;1733913;Backgrounds and panels;BFA;Fel flame wall;256;256;3;Fel
T;5679767;Backgrounds and panels;TWW;Fel green cloud;256;256;3;Fel
T;1720161;Backgrounds and panels;BFA;Fel moss;512;512;3;Fel
T;1889622;Backgrounds and panels;BFA;Fire drips;256;256;3;Fire
T;2842180;Backgrounds and panels;BFA;Fire marble;256;256;3;Fire
T;4697874;Backgrounds and panels;DF;Fire wisps tile;256;256;3;Fire
T;1718226;Backgrounds and panels;BFA;Frost cell tile;256;256;3;Frost
T;1669222;Backgrounds and panels;BFA;Frost flame wall;256;256;3;Frost
T;2199925;Backgrounds and panels;BFA;Frost grey stone;512;512;3;Frost,Stone
T;4196564;Backgrounds and panels;WOD;Frostfire panorama;1024;256;3;Frost
T;4196567;Backgrounds and panels;WOD;Frostfire sea panorama;1024;256;3;Water
T;4196565;Backgrounds and panels;WOD;Frostfire sea sky;1024;256;3;Frost,Water
T;4196562;Backgrounds and panels;WOD;Frostfire sky strip;1024;256;3;Frost
T;4558892;Backgrounds and panels;DF;Frosty cloud;256;256;3;Frost
A;Garr_InfoBox-BackgroundTile;Backgrounds and panels;WOD;Garrison wood tile;256;256;3;Wood
T;5665899;Backgrounds and panels;TWW;Gold cloudy tile;256;256;3;Gold
T;1632960;Backgrounds and panels;LEG;Gold cracks;512;512;3;Gold
T;1730060;Backgrounds and panels;BFA;Gold energy frame;256;256;3;Gold,Holy
T;1495649;Backgrounds and panels;LEG;Gold energy veins;256;256;3;Gold,Storm
T;4556324;Backgrounds and panels;DF;Gold energy veins;512;512;3;Gold,Storm
T;1868695;Backgrounds and panels;BFA;Gold flame wall;256;256;3;Gold,Fire
T;1847314;Backgrounds and panels;BFA;Gold goo;256;256;3;Holy,Gold
A;CreditsScreen-Background-4;Backgrounds and panels;SL;Gold parchment;512;512;3;Holy
A;evergreen-weeklyrewards-reward-unlocked-fx-overlay;Backgrounds and panels;TWW;Gold plate;230;137;3;Gold
T;1102554;Backgrounds and panels;LEG;Glowing gold rune column;54;246;3;Holy,Gold;0.15234,0.36328,0,0.96094
T;1102554;Backgrounds and panels;LEG;Blue ribbon with red seal;66;142;3;Holy,Gold;0.49609,0.75391,0.44531,1
T;6871791;Backgrounds and panels;MID;Gold sand;256;256;3;Earth,Gold
T;1862459;Backgrounds and panels;BFA;Gold sand stripes;256;256;3;Earth,Gold
T;4661445;Backgrounds and panels;DF;Gold smoke cells;256;256;3;Gold
T;5649580;Backgrounds and panels;TWW;Golden light marble;512;512;3;Holy
T;4196570;Backgrounds and panels;WOD;Gorgrond panorama;1024;256;3;Earth
T;4196568;Backgrounds and panels;WOD;Gorgrond sky strip;1024;256;3;Shadow
T;7758148;Backgrounds and panels;MID;Grass;1024;1024;3;Nature
T;1777093;Backgrounds and panels;BFA;Grass tile;256;256;3;Nature
T;5198858;Backgrounds and panels;TWW;Green bubbles;256;256;3;Poison,Nature
T;1659424;Backgrounds and panels;BFA;Green drips;256;256;3;Fel
T;7137495;Backgrounds and panels;MID;Green energy blotches;256;256;3;Fel
T;6247662;Backgrounds and panels;MID;Green energy cloud;256;256;3;Fel,Nature
T;1711310;Backgrounds and panels;BFA;Green energy cracks;512;512;3;Nature,Water
T;8065806;Backgrounds and panels;MID;Green energy streaks;512;512;3;Fel
T;1709464;Backgrounds and panels;BFA;Green flames;512;512;3;Fel
T;1363163;Backgrounds and panels;LEG;Green honeycomb;1024;1024;3;Poison,Nature
T;2144049;Backgrounds and panels;BFA;Green lava veins;256;256;3;Nature,Fel
T;2843017;Backgrounds and panels;BFA;Green moss;256;256;3;Nature
T;5198971;Backgrounds and panels;TWW;Green moss;512;512;3;Nature
T;1716133;Backgrounds and panels;BFA;Green ooze;512;512;3;Fel,Nature
T;7872911;Backgrounds and panels;MID;Green scale tile;512;512;3;Nature
T;6226079;Backgrounds and panels;MID;Green smoke;256;256;3;Nature
T;1037406;Backgrounds and panels;WOD;Green sparkle night;512;1024;3;Nature,Celestial;;ADD
T;5945948;Backgrounds and panels;MID;Green stripes;256;256;3;Nature
T;5248622;Backgrounds and panels;TWW;Green veins;256;256;3;Nature,Fel
T;5384608;Backgrounds and panels;TWW;Grey cloud tile;256;256;3;Neutral
T;4876473;Backgrounds and panels;DF;Grey cracked stone tile;256;256;3;Stone
A;AdventureMap_TileBg;Backgrounds and panels;LEG;Grey map parchment tile;512;512;3;Parchment,Stone
T;2495183;Backgrounds and panels;BFA;Grey moonwell stone;512;512;3;Stone,NightElf
T;1465865;Backgrounds and panels;LEG;Grey pyroclastic cloud;512;512;3;Smoke,Neutral
T;5207558;Backgrounds and panels;TWW;Grey smoke marble;512;512;3;Smoke,Neutral
T;3235753;Backgrounds and panels;SL;Grey wavy lines;512;512;3;Venthyr,Neutral
T;3081574;Backgrounds and panels;SL;Grove cloud;128;128;3;Kyrian,Smoke
T;4878191;Backgrounds and panels;DF;Halls of Infusion art;256;128;3;Water
T;4196571;Backgrounds and panels;WOD;Highmountain panorama;1024;256;3;Nature
T;4196572;Backgrounds and panels;WOD;Hillsbrad panorama;1024;256;3;Nature
T;5274156;Backgrounds and panels;TWW;Honey scroll;512;512;3;Gold
T;4196609;Backgrounds and panels;WOD;Horde town panorama;1024;256;3;Horde
T;6769501;Backgrounds and panels;MID;Horrific vision eye art;256;128;3;Void,Fire
T;7349192;Backgrounds and panels;MID;Housing cottage answer art;512;256;3;Housing,Nature
T;7480063;Backgrounds and panels;MID;Ice crack lines;512;512;3;Frost,Crystal
T;2831318;Backgrounds and panels;BFA;Ice crackle;256;256;3;Frost
T;1108287;Backgrounds and panels;LEG;Inverse white smoke;256;256;3;Neutral,Smoke
T;7513801;Backgrounds and panels;MID;Iridescent starfield;256;256;3;Celestial,Arcane
A;scoreboard-background-islands-alliance;Backgrounds and panels;BFA;Island alliance vista;1022;602;3;Landscape,Alliance
A;scoreboard-background-islands-horde;Backgrounds and panels;BFA;Island horde vista;1022;602;3;Landscape,Horde
A;UI-EJ-Dragonflight;Backgrounds and panels;DF;Journal Dragonflight backdrop;786;425;3;Dragon
A;ChallengeMode-KeystoneFrame;Backgrounds and panels;LEG;Keystone dark panel;398;548;3;Stone,Gold
A;UI-Frame-Kyrian-BackgroundTile;Backgrounds and panels;SL;Kyrian background tile;256;256;3;Kyrian
A;QuestLogBackground;Backgrounds and panels;WOD;Leather book cover;287;510;3;Parchment,Leather
A;guildfinder-card;Backgrounds and panels;BFA;Leather guild card;178;264;3;Leather
A;QuestDetails-RewardsOverlay;Backgrounds and panels;WOD;Leather rewards overlay;287;275;3;Leather
A;AdventureMapQuest-RewardsPanel;Backgrounds and panels;LEG;Leather rewards panel;285;185;3;Leather
A;StreamCinematic-Legion-Large-Up;Backgrounds and panels;LEG;Legion cinematic;246;135;3;Alliance,Metal
T;4196573;Backgrounds and panels;LEG;Legion panorama;1024;256;3;Fel,Shadow
A;QuestBG-Legionfall;Backgrounds and panels;LEG;Legionfall quest parchment;299;407;3;Parchment,Legion
A;StreamCinematic-LK-Large-Up;Backgrounds and panels;TWW;Lich King cinematic;246;135;3;Frost,Undead
T;4878192;Backgrounds and panels;DF;Lifepools art;256;128;3;Fire
T;7303934;Backgrounds and panels;MID;Light streaks;512;512;3;Holy
T;5550897;Backgrounds and panels;TWW;Liquid ribbons;256;256;3;Neutral
A;Campaign-QuestLog-LoreBackground;Backgrounds and panels;SL;Lore parchment panel;307;510;3;Parchment
A;ui-frame-necrolordschoice-cardparchment-zhcn;Backgrounds and panels;SL;Maldraxxus choice card art;252;464;3;Necrolord,Plague
A;ui-frame-necrolordschoice-scrollingbg-zhcn;Backgrounds and panels;SL;Maldraxxus painted vista;1026;577;3;Necrolord,Plague
A;UI-Frame-Marine-BackgroundTile;Backgrounds and panels;BFA;Marine frame tile;256;256;3;KulTiran
A;UI-Frame-Marine-CardParchment;Backgrounds and panels;BFA;Marine parchment card;254;439;3;Parchment,Water
T;3622022;Backgrounds and panels;SL;Maw dark center;512;512;3;Shadow
T;3622797;Backgrounds and panels;SL;Maw dark disc;512;512;3;Shadow
T;942235;Backgrounds and panels;WOD;Meteor lava with rocks;512;512;3;Fire,Molten
A;StreamCinematic-Midnight-Large-Up;Backgrounds and panels;MID;Midnight cinematic;246;134;3;Void,Arcane
A;ui-frame-midnight-backgroundtile;Backgrounds and panels;MID;Midnight frame tile;256;256;3;Midnight
A;StreamCinematic-Midnight3-Large;Backgrounds and panels;MID;Midnight light cinematic;246;135;3;Holy,Gold
A;midnight-scenario-frame;Backgrounds and panels;MID;Midnight scenario frame;249;76;3;Void
A;StreamCinematic-Midnight2-Large;Backgrounds and panels;MID;Midnight void swirl;246;135;3;Void,Arcane
A;Adventure_MissionParchment;Backgrounds and panels;WOD;Mission parchment tile;256;256;3;Parchment
T;1261938;Backgrounds and panels;LEG;Molten bark;512;1024;3;Fire,Molten
T;6315975;Backgrounds and panels;TWW;Molten rock;256;256;3;Fire,Earth
T;1511239;Backgrounds and panels;LEG;Mossy bark;512;512;3;Nature,Wood
T;1346471;Backgrounds and panels;LEG;Mossy toxic;256;256;3;Nature,Poison
A;weeklyrewards-background-mythic;Backgrounds and panels;SL;Mythic rewards banner;326;131;3;Shadow
T;4196576;Backgrounds and panels;WOD;Nagrand panorama;1024;256;3;Earth
T;4196574;Backgrounds and panels;WOD;Nagrand purple sky;1024;256;3;Celestial,Arcane
A;CreditsScreen-Background-10;Backgrounds and panels;TWW;Navy parchment;512;512;3;Neutral
T;4196580;Backgrounds and panels;WOD;Nazmir panorama;1024;256;3;Troll,Nature
T;3166273;Backgrounds and panels;SL;Near empty;1024;1024;3;Kyrian
T;3311421;Backgrounds and panels;SL;Faint red shard burst;1024;1024;3;Venthyr
T;3536059;Backgrounds and panels;SL;Faint teal swirl ring;1024;1024;3;Necrolord
T;3571739;Backgrounds and panels;SL;Faint vine flourish;1024;1024;3;NightFae
T;3571751;Backgrounds and panels;SL;Near empty;1024;1024;3;NightFae
T;3572399;Backgrounds and panels;SL;Faint spiral filigree ring;1024;1024;3;NightFae
T;3595330;Backgrounds and panels;SL;Faint winged filigree;1024;1024;3;NightFae
T;4035546;Backgrounds and panels;SL;Faint swirl filigree ring;1024;1024;3;NightFae
A;UI-Frame-Necrolord-BackgroundTile;Backgrounds and panels;SL;Necrolord background tile;256;256;3;Necrolord
T;4878193;Backgrounds and panels;DF;Neltharus art;256;128;3;Fire,Molten
A;UI-Frame-Neutral-BackgroundTile;Backgrounds and panels;BFA;Neutral plank tile;256;256;3;Wood
A;UI-Frame-NightFae-BackgroundTile;Backgrounds and panels;SL;Night Fae background tile;256;256;3;NightFae,Celestial
T;1385979;Backgrounds and panels;LEG;Nightborne corruption scroll;512;512;3;Arcane,Nightborne
T;6769502;Backgrounds and panels;MID;Nightfall answer art;256;128;3;Shadow
T;4878194;Backgrounds and panels;DF;Nokhud art;256;128;3;Nature
T;4196581;Backgrounds and panels;WOD;Northern Barrens panorama;1024;256;3;Nature
A;ChromieTime-Portrait-Large-WrathoftheLichKing;Backgrounds and panels;SL;Northrend map;489;254;3;Map,Parchment
A;Garr_WoodFrame-BackgroundTile;Backgrounds and panels;WOD;Olive wood planks;256;256;3;Wood
T;4272526;Backgrounds and panels;DF;Orange cloud;256;256;3;Fire
T;1709462;Backgrounds and panels;BFA;Orange flames;512;512;3;Fire
T;5665891;Backgrounds and panels;TWW;Orange flames tile;256;256;3;Fire
T;5465344;Backgrounds and panels;TWW;Orange honey cells;512;512;3;Fire,Gold
A;loottoast-bg-questrewardupgrade;Backgrounds and panels;WOD;Orange loot toast;276;96;3;Fire,Gold
A;loottoast-camp;Backgrounds and panels;WOD;Orange loot toast;271;85;3;Fire,Gold
T;6382457;Backgrounds and panels;MID;Orange red blotches;512;512;3;Fire
T;1862468;Backgrounds and panels;BFA;Orange sand;256;256;3;Desert
A;org_councilroom;Backgrounds and panels;MID;Orgrimmar room;162;162;3;Horde,Interior
A;org_displayroom;Backgrounds and panels;MID;Orgrimmar room;162;162;3;Horde,Interior
A;org_stonepitRoom;Backgrounds and panels;MID;Orgrimmar room;162;162;3;Horde,Interior
A;org_theaterRoom;Backgrounds and panels;MID;Orgrimmar room;162;162;3;Horde,Interior
A;UI-Frame-Oribos-BackgroundTile;Backgrounds and panels;SL;Oribos frame tile;256;256;3;Shadowlands
A;loottoast-oribos;Backgrounds and panels;SL;Oribos loot toast;276;96;3;Oribos,Blood
A;ChromieTime-Portrait-Large-BurningCrusade;Backgrounds and panels;SL;Outland map;489;254;3;Map,Parchment
T;1280507;Backgrounds and panels;LEG;Painterly cloud;512;512;3;Smoke,Neutral
T;7118708;Backgrounds and panels;MID;Pale frost streaks;256;256;3;Frost
T;1601642;Backgrounds and panels;LEG;Pale gold ice shard;512;512;3;Holy
T;7552320;Backgrounds and panels;MID;Pale gold mist;512;512;3;Holy,Gold
A;StreamCinematic-MOP-Large-Up;Backgrounds and panels;PRE;Pandaria cinematic;246;135;3;Eastern
A;RecruitAFriend_ClaimPane_Parchment;Backgrounds and panels;DF;Parchment claim bar;325;94;3;Parchment
A;ClassTrial-End-Frame;Backgrounds and panels;LEG;Parchment end frame;563;345;3;Parchment
A;RecruitAFriend_Splash_Parchment;Backgrounds and panels;DF;Parchment splash;335;335;3;Parchment
T;1329983;Backgrounds and panels;LEG;Parchment swirl strip;256;128;3;Parchment
T;950117;Backgrounds and panels;WOD;Parchment taxi map;512;512;3;Parchment
A;_AllianceFrame_Title-Tile;Backgrounds and panels;BFA;Parchment title strip;128;57;3;Parchment
A;AlliedRace-UnlockingFrame-Background;Backgrounds and panels;BFA;Parchment unlock panel;680;583;3;Parchment
T;4637454;Backgrounds and panels;DF;Pastel energy marble;256;256;3;Arcane
T;1757776;Backgrounds and panels;BFA;Pastel energy veil;512;512;3;Arcane,Void
T;6930621;Backgrounds and panels;SL;Pink blue marble;256;256;3;Arcane
T;6794722;Backgrounds and panels;MID;Pink cell veins;256;256;3;Arcane
T;4637456;Backgrounds and panels;DF;Pink cloud;256;256;3;Arcane
T;6731244;Backgrounds and panels;MID;Pink cloud;512;512;3;Arcane
T;6006713;Backgrounds and panels;MID;Pink cyan cells;256;256;3;Arcane
T;3025756;Backgrounds and panels;SL;Pink energy veins;256;256;3;Arcane,Blood
T;3061974;Backgrounds and panels;SL;Pink lightning cloud;256;256;3;Arcane,Storm
T;6372309;Backgrounds and panels;MID;Pink speckle;256;256;3;Arcane,Blood
T;6100370;Backgrounds and panels;MID;Pink streaks;256;256;3;Arcane
T;6100367;Backgrounds and panels;MID;Pink wisps;512;512;3;Arcane
T;3922389;Backgrounds and panels;SL;Pitted cavern;512;512;3;Spooky,Earth
T;2054096;Backgrounds and panels;BFA;Pitted stone;512;512;3;Earth
T;1385941;Backgrounds and panels;LEG;Plain brown rock;512;512;3;Earth,Stone
A;plunderstorm-scenariotracker-active;Backgrounds and panels;TWW;Plunderstorm tracker plaque;263;91;3;Plunderstorm,Parchment
A;plunderstorm-scenariotracker-waiting;Backgrounds and panels;TWW;Plunderstorm tracker plaque;263;91;3;Plunderstorm,Parchment
A;Soulbinds_Portrait_Background;Backgrounds and panels;SL;Portrait background;113;150;3;Soulbind
T;7513802;Backgrounds and panels;MID;Prismatic light;1024;1024;3;Holy,Arcane
T;930325;Backgrounds and panels;WOD;Puffy grey cloud;512;512;3;Smoke,Neutral
T;7940144;Backgrounds and panels;MID;Puffy smoke tile;512;512;3;Neutral
T;1601653;Backgrounds and panels;LEG;Purple chalk;512;512;3;Arcane
T;3014306;Backgrounds and panels;SL;Purple crushing grasp art;512;256;3;Void,Naval
T;1415603;Backgrounds and panels;LEG;Purple crystal mosaic;512;512;3;Arcane,Crystal
T;4299159;Backgrounds and panels;DF;Purple fire cloud;512;512;3;Arcane,Void
T;4687039;Backgrounds and panels;DF;Purple goo;128;128;3;Void
T;5041546;Backgrounds and panels;DF;Purple ink;512;512;3;Void
T;5738811;Backgrounds and panels;TWW;Purple lightning veins;256;256;3;Arcane,Storm
T;6006720;Backgrounds and panels;MID;Purple marble;256;256;3;Arcane
T;6778239;Backgrounds and panels;MID;Purple marble;256;256;3;Void
T;1383852;Backgrounds and panels;LEG;Purple nebula strip;512;256;3;Arcane,Void
A;CreditsScreen-Background-11;Backgrounds and panels;MID;Purple parchment;512;512;3;Arcane
T;1118197;Backgrounds and panels;LEG;Purple poison cloud;256;256;3;Plague,Arcane
T;7136079;Backgrounds and panels;MID;Purple ripples;256;256;3;Void
T;2132644;Backgrounds and panels;BFA;Purple shards field;256;256;3;Void
T;1723096;Backgrounds and panels;BFA;Purple sparkle field;512;512;3;Arcane,Celestial
T;6020482;Backgrounds and panels;MID;Purple streaks;256;256;3;Arcane
T;7455515;Backgrounds and panels;MID;Purple swirl tile;128;128;3;Void
T;2499890;Backgrounds and panels;BFA;Purple veins;256;256;3;Arcane
A;weeklyrewards-background-pvp;Backgrounds and panels;SL;PvP rewards banner;326;131;3;Horde,Alliance
A;pvptalents-background;Backgrounds and panels;WOD;PvP talent column;131;379;3;Leather
A;QuestDetailsBackgrounds;Backgrounds and panels;WOD;Quest details parchment;287;464;3;Parchment
A;AdventureMapQuest-QuestPane;Backgrounds and panels;LEG;Quest pane parchment;351;438;3;Parchment
A;QuestBG-1027;Backgrounds and panels;DF;Quest parchment 1027;299;407;3;Parchment,Spooky
T;796599;Backgrounds and panels;WOD;Quicksand;256;256;3;Desert
A;weeklyrewards-background-raid;Backgrounds and panels;SL;Raid rewards banner;326;131;3;Fire
T;4512188;Backgrounds and panels;DF;Rainbow aurora;256;256;3;Arcane
T;5936804;Backgrounds and panels;TWW;Red bark;512;512;3;Wood
T;2126960;Backgrounds and panels;BFA;Red crackle smoke;512;512;3;Blood,Storm
T;1612626;Backgrounds and panels;LEG;Red crackle veins;256;256;3;Blood,Storm
T;1728294;Backgrounds and panels;BFA;Red cracks;512;512;3;Blood
T;5916721;Backgrounds and panels;TWW;Red crystal texture;512;512;3;Blood
T;1355374;Backgrounds and panels;LEG;Red drip wash;512;512;3;Blood
T;2030533;Backgrounds and panels;BFA;Red eye spots;256;256;3;Blood,Void
T;6371059;Backgrounds and panels;TWW;Red marble;256;256;3;Blood
T;3232858;Backgrounds and panels;SL;Red orange smear;256;256;3;Fire
T;6129837;Backgrounds and panels;MID;Red rock grain;512;512;3;Earth
T;7750912;Backgrounds and panels;MID;Red smoke;256;256;3;Blood
T;2203960;Backgrounds and panels;BFA;Red splatter;256;256;3;Blood
T;1728296;Backgrounds and panels;BFA;Red wispy energy;256;256;3;Blood;;ADD
A;CovenantSanctum-Renown-FinalToast-Kyrian;Backgrounds and panels;SL;Renown Final Toast Kyrian;415;136;3;Kyrian
A;CovenantSanctum-Renown-FinalToast-Necrolord;Backgrounds and panels;SL;Renown Final Toast Necrolord;415;136;3;Necrolord
A;CovenantSanctum-Renown-FinalToast-Nightfae;Backgrounds and panels;SL;Renown Final Toast Nightfae;415;136;3;NightFae
A;CovenantSanctum-Renown-FinalToast-Venthyr;Backgrounds and panels;SL;Renown Final Toast Venthyr;415;136;3;Venthyr
A;UI-Journeys-Renown-Highlight-Bar;Backgrounds and panels;SL;Renown highlight panel;256;164;3;Earth
A;CovenantSanctum-Renown-Toast-Hover;Backgrounds and panels;SL;Renown Toast Hover;415;136;3;Shadowlands
A;CovenantSanctum-Renown-Toast-Kyrian;Backgrounds and panels;SL;Renown Toast Kyrian;415;136;3;Kyrian
A;CovenantSanctum-Renown-Toast-Necrolord;Backgrounds and panels;SL;Renown Toast Necrolord;415;136;3;Necrolord
A;CovenantSanctum-Renown-Toast-Nightfae;Backgrounds and panels;SL;Renown Toast Nightfae;415;136;3;NightFae
A;CovenantSanctum-Renown-Toast-Venthyr;Backgrounds and panels;SL;Renown Toast Venthyr;415;136;3;Venthyr
T;1024601;Backgrounds and panels;WOD;Rock wall;128;128;3;Earth
T;7012543;Backgrounds and panels;MID;Rocky stones;512;512;3;Earth,Void
T;3737095;Borders and frames;SL;Runecarving flyout - 15 slot panel;217;139;2;Runecarving,Shadowlands;0,0.84766,0,0.54297
T;3737095;Borders and frames;SL;Runecarving flyout - 3 slot panel;135;56;2;Runecarving,Shadowlands;0,0.52734,0.55078,0.76953
T;3737095;Borders and frames;SL;Runecarving flyout - single slot;54;56;2;Runecarving,Shadowlands;0.63672,0.84766,0.55078,0.76953
T;3737095;Borders and frames;SL;Runecarving flyout - bar;217;42;2;Runecarving,Shadowlands;0,0.84766,0.78516,0.94922
A;runecarving-menu-power-background;Backgrounds and panels;SL;Runecarving panel;300;368;3;Shadowlands,Runic
A;runecarving-menu-reagent-background;Backgrounds and panels;SL;Runecarving panel;77;243;3;Shadowlands,Runic
A;runecarving-upgrade-slot-background;Backgrounds and panels;SL;Runecarving panel;74;62;3;Shadowlands,Runic
T;3737096;Borders and frames;SL;Runecarving upgrade flyout - 15 slot panel;217;139;2;Runecarving,Shadowlands,Gold;0,0.84766,0,0.54297
T;3737096;Borders and frames;SL;Runecarving upgrade flyout - 3 slot panel;135;56;2;Runecarving,Shadowlands,Gold;0,0.52734,0.55078,0.76953
T;3737096;Borders and frames;SL;Runecarving upgrade flyout - single slot;54;56;2;Runecarving,Shadowlands,Gold;0.63672,0.84766,0.55078,0.76953
T;3737096;Borders and frames;SL;Runecarving upgrade flyout - bar;217;42;2;Runecarving,Shadowlands,Gold;0,0.84766,0.78516,0.94922
T;1346475;Backgrounds and panels;LEG;Rusty stone;256;256;3;Earth,Fire
T;5841181;Backgrounds and panels;TWW;Sand ripples;256;256;3;Earth
T;4078618;Backgrounds and panels;SL;Sand waves;256;256;3;Earth
T;5274197;Backgrounds and panels;TWW;Sandstone holes;512;512;3;Earth
A;ScenarioTrackerToast;Backgrounds and panels;WOD;Scenario toast;243;77;3;Fire
T;1793202;Backgrounds and panels;BFA;Sha cloud marble;512;512;3;Neutral,Pandaren
T;1622191;Backgrounds and panels;LEG;Shadow flame tile;128;128;3;Shadow,Void
A;StreamCinematic-Shadowlands-Large-Up;Backgrounds and panels;SL;Shadowlands cinematic;246;135;3;Shadow
T;4196585;Backgrounds and panels;WOD;Shadowmoon night sky;1024;256;3;Shadow,Moon
T;4196587;Backgrounds and panels;WOD;Shadowmoon panorama;1024;256;3;Shadow,Moon
T;4196584;Backgrounds and panels;WOD;Shadowmoon sea panorama;1024;256;3;Water,Shadow
T;1616732;Backgrounds and panels;LEG;Sigil of silence wisps;128;128;3;Frost
T;4196588;Backgrounds and panels;WOD;Silverpine panorama;1024;256;3;Spooky,Nature
A;house-drawing-stone-bg;Backgrounds and panels;MID;Sketch stone panel;600;400;3;Stone,Housing
A;adventureguide-pane-small;Backgrounds and panels;LEG;Small parchment;344;161;3;Parchment
A;themed-scenario-challenge-flyout-2x;Backgrounds and panels;MID;Smoky flyout;450;147;3;Shadow
T;2925075;Backgrounds and panels;SL;Soft arcane veil;256;256;3;Arcane
T;968224;Backgrounds and panels;WOD;Soft snow cloud;512;512;3;Frost,Smoke
T;6226142;Backgrounds and panels;MID;Soft white smoke tile;256;256;3;Neutral
A;Soulbinds_Background_NoConduits;Backgrounds and panels;SL;Soulbinds side panel;318;876;3;Soulbind,Shadow
T;4196589;Backgrounds and panels;WOD;Southern Barrens panorama;1024;256;3;Earth
T;1723402;Backgrounds and panels;BFA;Sparkly frost;256;256;3;Frost,Celestial
T;4196592;Backgrounds and panels;WOD;Spires of Arak panorama;1024;256;3;Earth
T;4196590;Backgrounds and panels;WOD;Spires sunset sky;1024;256;3;Gold
T;6196552;Backgrounds and panels;MID;Spirit grove strip;512;512;3;Nature,Holy
A;splash-703-right;Backgrounds and panels;LEG;Splash wardrobe vignette;510;584;3;Parchment,Arcane
A;Full_Layout_Fall_Prefab_L01;Backgrounds and panels;MID;Stained glass hall;162;162;3;Interior,Fire
T;5738817;Backgrounds and panels;TWW;Starfield;256;256;3;Celestial
T;6692543;Backgrounds and panels;MID;Starfield dense;512;512;3;Celestial
T;4196593;Backgrounds and panels;WOD;Stormheim panorama;1024;256;3;Storm,Frost
T;4196594;Backgrounds and panels;WOD;Stormsong panorama;1024;256;3;Nature,Naval
T;4272530;Backgrounds and panels;DF;Stylized orange flames;256;256;3;Fire
T;4196595;Backgrounds and panels;LEG;Suramar panorama;1024;256;3;Nightborne,Arcane
T;4196598;Backgrounds and panels;WOD;Talador panorama;1024;256;3;Arcane,Nature
T;4196596;Backgrounds and panels;WOD;Talador pink sky;1024;256;3;Arcane
A;newplayerchat-signup-background;Backgrounds and panels;SL;Tall parchment;329;582;3;Parchment
A;LoadingScreen-BottomFill;Backgrounds and panels;SL;Tan parchment fill;1127;643;3;Parchment
T;4196599;Backgrounds and panels;WOD;Tanaan fel sky;1024;256;3;Fel
T;4196601;Backgrounds and panels;WOD;Tanaan panorama;1024;256;3;Fel,Nature
T;4196602;Backgrounds and panels;WOD;Tanaan sea sky;1024;256;3;Gold
T;1716966;Backgrounds and panels;BFA;Teal chaos wisps;128;128;3;Frost,Shadow
T;1716967;Backgrounds and panels;BFA;Teal crackle;512;512;3;Water,Frost
T;1729854;Backgrounds and panels;BFA;Teal cracks;256;256;3;Frost
T;3852511;Backgrounds and panels;SL;Teal cracks;256;256;3;Water,Storm
T;2500001;Backgrounds and panels;BFA;Teal drips;256;256;3;Water
T;2563963;Backgrounds and panels;BFA;Teal ghost water;128;128;3;Water,Spooky
T;6242088;Backgrounds and panels;MID;Teal green cloud;256;256;3;Nature,Water
T;4219075;Backgrounds and panels;DF;Teal green marble;256;256;3;Water,Nature
T;2406882;Backgrounds and panels;BFA;Teal lightning cells;256;256;3;Storm,Frost
T;6310605;Backgrounds and panels;MID;Teal pink marble;256;256;3;Arcane
T;2446055;Backgrounds and panels;BFA;Teal shard lines;256;256;3;Frost,Crystal
T;1369454;Backgrounds and panels;LEG;Teal stone mosaic;1024;1024;3;Water,Earth
T;7117774;Backgrounds and panels;MID;Teal veins;256;256;3;Water
T;3154188;Backgrounds and panels;SL;Teal wash;512;512;3;Kyrian
T;6389051;Backgrounds and panels;MID;Teal water;256;256;3;Water,Nature
T;4196605;Backgrounds and panels;WOD;Tiragarde panorama;1024;256;3;Naval
A;jailerstower-animapowerlist-bottombg;Backgrounds and panels;SL;Torghast list panel;210;78;3;Maw,Metal
A;jailerstower-animapowerlist-medium;Backgrounds and panels;SL;Torghast list panel;210;110;3;Maw,Metal
A;jailerstower-animapowerlist-small;Backgrounds and panels;SL;Torghast list panel;210;81;3;Maw,Metal
A;jailerstower-animapowerlist-topbg;Backgrounds and panels;SL;Torghast list panel;210;81;3;Maw,Metal
A;!jailerstower-animapowerlist-tile;Backgrounds and panels;SL;Torghast list tile;210;16;3;Maw
A;jailerstower-wayfinder-tierbackground-mortregar;Backgrounds and panels;SL;Torghast round vignette dim;91;91;3;Maw
T;4878196;Backgrounds and panels;DF;Uldaman hall interior;140;128;2;Titan,Interior,Landscape;0.01953,0.56641,0,1
T;4878196;Backgrounds and panels;DF;Uldaman doorway with brazier;109;128;2;Titan,Interior,Landscape;0.5625,0.98828,0,1
T;4196615;Backgrounds and panels;WOD;Val'sharah panorama;1024;256;3;Nature,Spooky
T;4878197;Backgrounds and panels;DF;Vault of Incarnates art;256;128;3;Storm
A;UI-Frame-Venthyr-BackgroundTile;Backgrounds and panels;SL;Venthyr background tile;256;256;3;Venthyr
T;3187430;Backgrounds and panels;BFA;Void blast - blue;257;256;3;Void;0,0.50195,0,1
T;3187430;Backgrounds and panels;BFA;Void blast - red;257;256;3;Void;0.49805,1,0,1
T;3308407;Backgrounds and panels;SL;Void flesh;256;256;3;Void
T;2126804;Backgrounds and panels;BFA;Void holes;128;128;3;Void
T;4196616;Backgrounds and panels;WOD;Vol'dun desert panorama;1024;256;3;Earth
A;StreamCinematic-WarWithin2-Large-Up;Backgrounds and panels;TWW;War Within 2 cinematic;246;135;3;Earth
A;ui-frame-thewarwithin-cardparchment;Backgrounds and panels;TWW;War Within card;254;439;3;Earth
A;ui-frame-thewarwithin-cardparchmentwider;Backgrounds and panels;TWW;War Within card panel;515;438;3;KhazAlgar,Parchment
A;StreamCinematic-WarWithin-Large-Up;Backgrounds and panels;TWW;War Within cinematic;246;135;3;Earth
A;ui-frame-thewarwithin-backgroundtile;Backgrounds and panels;TWW;War Within frame tile;256;256;3;KhazAlgar
A;scoreboard-background-warfronts-alliance;Backgrounds and panels;BFA;Warfront alliance vista;1022;602;3;Landscape,Alliance
A;scoreboard-background-warfronts-horde;Backgrounds and panels;BFA;Warfront horde vista;1022;602;3;Landscape,Horde
T;2388507;Backgrounds and panels;BFA;Water caustics;256;256;3;Water
T;6872237;Backgrounds and panels;MID;Wave pattern;256;256;3;Neutral
T;3154254;Backgrounds and panels;SL;Web strands;512;512;3;Earth,Nerubian
T;1611711;Backgrounds and panels;LEG;White caustic net;256;256;3;Water,Neutral
T;922696;Backgrounds and panels;WOD;White cloud;256;256;3;Smoke,Neutral
T;1990286;Backgrounds and panels;BFA;White cloud ring;128;128;3;Neutral
T;2466574;Backgrounds and panels;BFA;White clouds;1024;1024;3;Neutral
T;1445478;Backgrounds and panels;LEG;White electric liquid;256;256;3;Neutral
T;5422440;Backgrounds and panels;TWW;White energy scroll;256;256;3;Neutral
T;4688626;Backgrounds and panels;DF;White fire;512;512;3;Holy
T;2747126;Backgrounds and panels;BFA;White flames tile;256;256;3;Neutral
T;1694417;Backgrounds and panels;LEG;White fur tile;1024;1024;3;Neutral
T;1368889;Backgrounds and panels;LEG;White sharp fire;256;256;3;Neutral,Fire
T;1108285;Backgrounds and panels;LEG;White smoke veins;256;256;3;Neutral,Smoke
T;6717600;Backgrounds and panels;MID;White smoke wave;512;512;3;Smoke,Neutral
T;4219043;Backgrounds and panels;DF;White starfield;256;256;3;Celestial
T;894170;Backgrounds and panels;WOD;White tar wash;256;256;3;Neutral,Smoke
T;4254136;Backgrounds and panels;DF;White tendrils;256;256;3;Neutral
T;5387785;Backgrounds and panels;TWW;White veins tile;256;256;3;Neutral
T;4220144;Backgrounds and panels;DF;White water caustics;512;512;3;Water
T;6351581;Backgrounds and panels;MID;White water foam;256;256;3;Water,Neutral
T;902190;Backgrounds and panels;WOD;White water texture;128;128;3;Neutral,Water
T;5662330;Backgrounds and panels;TWW;White wave lines;256;256;3;Water,Neutral
T;1693509;Backgrounds and panels;BFA;White wispy curse;256;256;3;Smoke,Neutral
T;5185115;Backgrounds and panels;TWW;Wood grain;1024;1024;3;Wood
T;5211432;Backgrounds and panels;TWW;Wood grain;512;512;3;Earth,Tribal
T;6382441;Backgrounds and panels;TWW;Wood grain vertical;128;128;3;Wood
T;4082842;Backgrounds and panels;SL;Wood planks;512;512;3;Wood
A;PetToast-background;Backgrounds and panels;LEG;Wood toast;276;98;3;Wood
T;1389171;Backgrounds and panels;LEG;Yellow green cells;128;128;3;Fel,Nature
T;1398972;Backgrounds and panels;LEG;Yellow green chaos;256;256;3;Fel
T;4196617;Backgrounds and panels;WOD;Zuldazar panorama;1024;256;3;Troll,Nature
A;talents-heroclass-demonhunter-aldrachireaver;Icons and symbols;TWW;Aldrachi Reaver emblem;200;200;1;DemonHunter,Void
A;pvpqueue-sidebar-honorbar-badge-alliance;Icons and symbols;BFA;Alliance lion badge;118;138;1;Alliance,Gold
T;1032520;Icons and symbols;WOD;Alliance lion banner;256;256;1;Alliance;0,1,0,1
A;AllianceEmblem;Icons and symbols;BFA;Alliance lion crest;110;110;1;Alliance,Gold
A;Quest-Alliance-WaxSeal;Icons and symbols;LEG;Alliance wax seal;97;90;1;Alliance
A;talents-heroclass-demonhunter-annihilator;Icons and symbols;TWW;Annihilator emblem;200;200;1;DemonHunter,Void,Arcane
T;5100630;Icons and symbols;TWW;Arcane glyph 1;225;204;2;Runic,Arcane;0.2666,0.48633,0.01562,0.21484
T;5100630;Icons and symbols;TWW;Arcane glyph 2;189;148;2;Runic,Arcane;0.79199,0.97656,0.04004,0.18457
T;5100630;Icons and symbols;TWW;Arcane glyph 3;192;164;2;Runic,Arcane;0.01562,0.20312,0.05859,0.21875
T;5100630;Icons and symbols;TWW;Arcane glyph 4;213;133;2;Runic,Arcane;0.52441,0.73242,0.06543,0.19531
T;5100630;Icons and symbols;TWW;Arcane glyph 5;232;181;2;Runic,Arcane;0.54004,0.7666,0.27344,0.4502
T;5100630;Icons and symbols;TWW;Arcane glyph 6;173;181;2;Runic,Arcane;0.8252,0.99414,0.29004,0.4668
T;5100630;Icons and symbols;TWW;Arcane glyph 7;196;129;2;Runic,Arcane;0.25879,0.4502,0.32715,0.45312
T;5100630;Icons and symbols;TWW;Arcane glyph 8;207;149;2;Runic,Arcane;0.01465,0.2168,0.33594,0.48145
T;5100630;Icons and symbols;TWW;Arcane glyph 9;244;259;2;Runic,Arcane;0.24609,0.48438,0.50488,0.75781
T;5100630;Icons and symbols;TWW;Arcane glyph 10;227;225;2;Runic,Arcane;0.00293,0.22461,0.54395,0.76367
T;5100630;Icons and symbols;TWW;Arcane glyph 11;201;184;2;Runic,Arcane;0.5498,0.74609,0.54883,0.72852
T;5100630;Icons and symbols;TWW;Arcane glyph 12;153;155;2;Runic,Arcane;0.81152,0.96094,0.55859,0.70996
T;5100630;Icons and symbols;TWW;Arcane glyph 14;184;197;2;Runic,Arcane;0.8125,0.99219,0.78027,0.97266
T;5100630;Icons and symbols;TWW;Arcane glyph 15;199;199;2;Runic,Arcane;0.55957,0.75391,0.78516,0.97949
T;5100630;Icons and symbols;TWW;Arcane glyph 16;183;168;2;Runic,Arcane;0.28711,0.46582,0.79297,0.95703
T;5100630;Icons and symbols;TWW;Arcane glyph 17;196;128;2;Runic,Arcane;0.02832,0.21973,0.86523,0.99023
A;talents-heroclass-priest-archon;Icons and symbols;TWW;Archon emblem;200;200;1;Priest,Holy,Void
T;5456667;Icons and symbols;TWW;Autumn leaf sigil;512;512;1;Holy,Nature
A;Azerite-CenterTrait-On;Icons and symbols;BFA;Azerite orb;130;130;1;Azerite,Fire,Water
A;talents-heroclass-evoker-chronowarden;Icons and symbols;DF;Chronowarden emblem;200;200;1;Evoker,Gold,Dragon
A;talents-heroclass-warrior-colossus;Icons and symbols;TWW;Colossus emblem;200;200;1;Warrior,Fire,Earth
A;talents-heroclass-monk-conduitofthecelestials;Icons and symbols;TWW;Conduit of the Celestials emblem;200;200;1;Monk,Eastern,Celestial
A;bfa-threats-cornereye;Icons and symbols;BFA;Corrupted eye;242;220;1;Void,Spooky
T;5738829;Icons and symbols;TWW;Crescent moon;512;512;1;Celestial
T;3604409;Icons and symbols;SL;Cyan flame sigil;512;512;1;NightFae
T;3641042;Icons and symbols;SL;Cyan leaf sigil;512;512;1;NightFae,Nature
T;3604391;Icons and symbols;SL;Cyan snowflake sigil;512;512;1;NightFae,Frost
A;AlliedRace-Crest-DarkIronDwarf;Icons and symbols;BFA;Dark Iron crest;64;64;1;DarkIron,Fire
A;talents-heroclass-hunter-darkranger;Icons and symbols;TWW;Dark Ranger emblem;200;200;1;Hunter,Shadow
A;ClassHall-Circle-DeathKnight;Icons and symbols;LEG;Death Knight class hall crest;90;88;1;DeathKnight,Frost,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-DeathKnight;Icons and symbols;TWW;Death Knight class icon;120;120;1;DeathKnight
A;talents-animations-class-deathknight;Icons and symbols;SL;Death Knight gold crest;461;461;1;DeathKnight,Gold
A;talents-heroclass-deathknight-deathbringer;Icons and symbols;TWW;Deathbringer hero emblem;200;200;1;DeathKnight,Frost,Blood
A;talents-heroclass-rogue-deathstalker;Icons and symbols;TWW;Deathstalker emblem;200;200;1;Rogue,Shadow,Moon
A;ClassHall-Circle-DemonHunter;Icons and symbols;LEG;Demon Hunter class hall crest;90;88;1;DemonHunter,Fel,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-DemonHunter;Icons and symbols;TWW;Demon Hunter class icon;120;120;1;DemonHunter,Fel
A;classicon-demonhunter;Icons and symbols;BFA;Demon Hunter crest;128;128;1;DemonHunter,Fel
A;talents-animations-class-demonhunter;Icons and symbols;SL;Demon Hunter gold crest;461;461;1;DemonHunter,Gold
T;975868;Icons and symbols;WOD;Demonic rune - triangle;106;63;2;Demonic,Runic,Fel;0,0.82812,0.00781,0.5
T;975868;Icons and symbols;WOD;Demonic rune - hook;47;51;2;Demonic,Runic;0.03906,0.40625,0.50781,0.90625
T;975868;Icons and symbols;WOD;Demonic rune - curl;52;56;2;Demonic,Runic;0.59375,1,0.5625,1
A;talents-heroclass-warlock-diabolist;Icons and symbols;TWW;Diabolist emblem;200;200;1;Warlock,Fel
A;ClassHall-Circle-Druid;Icons and symbols;LEG;Druid class hall crest;90;88;1;Druid,Nature,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Druid;Icons and symbols;TWW;Druid class icon;120;120;1;Druid,Nature
A;classicon-druid;Icons and symbols;BFA;Druid crest;128;128;1;Druid,Nature
A;talents-animations-class-druid;Icons and symbols;SL;Druid gold crest;461;461;1;Druid,Gold
A;talents-heroclass-druid-druidoftheclaw;Icons and symbols;TWW;Druid of the Claw emblem;200;200;1;Druid,Nature
A;AlliedRace-Crest-Earthen;Icons and symbols;TWW;Earthen crest;64;64;1;Earthen
T;979911;Icons and symbols;WOD;Eclipse moon;128;128;1;Celestial
T;979912;Icons and symbols;WOD;Eclipse sun;128;128;1;Celestial,Holy
A;talents-heroclass-druid-eluneschosen;Icons and symbols;TWW;Elune's Chosen emblem;200;200;1;Druid,Celestial,Moon
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Evoker;Icons and symbols;DF;Evoker class icon;120;120;1;Evoker,Dragon
A;classicon-evoker;Icons and symbols;DF;Evoker crest;128;128;1;Evoker,Dragon
A;talents-animations-class-evoker;Icons and symbols;DF;Evoker gold crest;461;461;1;Evoker,Gold
A;talents-heroclass-shaman-farseer;Icons and symbols;TWW;Farseer emblem;200;200;1;Shaman,Arcane
A;talents-heroclass-rogue-fatebound;Icons and symbols;TWW;Fatebound emblem;200;200;1;Rogue,Gold
T;1122769;Icons and symbols;LEG;Fel rune;256;256;1;Fel,Demonic
A;talents-heroclass-demonhunter-felscarred;Icons and symbols;TWW;Fel-Scarred emblem;200;200;1;DemonHunter,Fel
A;talents-heroclass-demonhunter-felscarred2;Icons and symbols;TWW;Fel-Scarred emblem alt;200;200;1;DemonHunter,Arcane
A;talents-heroclass-evoker-flameshaper;Icons and symbols;DF;Flameshaper emblem;200;200;1;Evoker,Fire,Dragon
A;countdown-swords;Icons and symbols;BFA;Flaming crossed swords;256;256;1;Fire,Blood
T;7670663;Icons and symbols;MID;Forlorn sigil;1024;1024;1;Shadow,Tribal
A;talents-heroclass-mage-frostfire;Icons and symbols;TWW;Frostfire emblem;200;200;1;Mage,Fire,Frost
T;1329889;Icons and symbols;LEG;Full moon;64;64;1;Celestial
T;6225602;Icons and symbols;MID;Galaxy swirl orb;512;512;1;Celestial,Arcane
T;5790057;Icons and symbols;TWW;Gold premonition glyph;512;512;1;Holy,Gold
T;2510390;Icons and symbols;BFA;Gold sun medallion;512;512;1;Holy,Gold
T;4556334;Icons and symbols;DF;Golden embossed emblem;256;256;1;Gold,Holy
A;AlliedRace-Crest-Haranir;Icons and symbols;BFA;Haranir crest;64;64;1;Haranir,Nature
A;talents-heroclass-warlock-hellcaller;Icons and symbols;TWW;Hellcaller emblem;200;200;1;Warlock,Fel
A;talents-heroclass-paladin-heraldofthesun;Icons and symbols;TWW;Herald of the Sun emblem;200;200;1;Paladin,Holy
A;AlliedRace-Crest-Highmountain;Icons and symbols;BFA;Highmountain crest;64;64;1;Tribal
T;1032527;Icons and symbols;WOD;Horde banner;256;256;1;Horde;0,1,0,1
A;HordeEmblem;Icons and symbols;BFA;Horde crest;110;110;1;Horde,Blood
A;Quest-Horde-WaxSeal;Icons and symbols;LEG;Horde wax seal;97;90;1;Horde,Blood
T;3604412;Icons and symbols;SL;Hourglass sigil;512;512;1;NightFae
A;ClassHall-Circle-Hunter;Icons and symbols;LEG;Hunter class hall crest;90;88;1;Hunter,Nature,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Hunter;Icons and symbols;TWW;Hunter class icon;120;120;1;Hunter
A;talents-animations-class-hunter;Icons and symbols;SL;Hunter gold crest;461;461;1;Hunter,Gold
A;talents-heroclass-druid-keeperofthegrove;Icons and symbols;TWW;Keeper of the Grove emblem;200;200;1;Druid,Nature
A;AlliedRace-Crest-Kultiran;Icons and symbols;BFA;Kul Tiran crest;64;64;1;Naval
T;3154731;Icons and symbols;SL;Kyrian crest;256;256;1;Kyrian
A;CovenantChoice-Celebration-KyrianSigil;Icons and symbols;SL;Kyrian sigil;59;93;1;Kyrian
A;ShadowlandsMissionsLandingPage-Background-Kyrian;Icons and symbols;SL;Kyrian sigil watermark;201;232;1;Kyrian,Covenant
A;Quest-Legionfall-WaxSeal;Icons and symbols;LEG;Legionfall wax seal;96;90;1;Fel,Arcane
A;AlliedRace-Crest-Lightforge;Icons and symbols;BFA;Lightforged crest;64;64;1;Holy
A;talents-heroclass-paladin-lightsmith;Icons and symbols;TWW;Lightsmith emblem;200;200;1;Paladin,Holy,Gold
T;1467427;Icons and symbols;LEG;Lunar Shadowmoon rune A;128;128;1;Arakkoa,Celestial
A;ClassHall-Circle-Mage;Icons and symbols;LEG;Mage class hall crest;90;88;1;Mage,Arcane,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Mage;Icons and symbols;TWW;Mage class icon;120;120;1;Mage,Fire,Arcane
A;talents-animations-class-mage;Icons and symbols;SL;Mage gold crest;461;461;1;Mage,Gold
T;1237706;Icons and symbols;LEG;Magenta skull;256;256;1;Spooky,Arcane
A;AlliedRace-Crest-Magharorc;Icons and symbols;BFA;Maghar crest;64;64;1;Orc,Tribal
A;talents-heroclass-monk-masterofharmony;Icons and symbols;TWW;Master of Harmony emblem;200;200;1;Monk,Eastern
A;AlliedRace-Crest-Mechagnome;Icons and symbols;BFA;Mechagnome crest;64;64;1;Tech
A;ClassHall-Circle-Monk;Icons and symbols;LEG;Monk class hall crest;90;88;1;Monk,Eastern,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Monk;Icons and symbols;TWW;Monk class icon;120;120;1;Monk,Eastern
A;talents-animations-class-monk;Icons and symbols;SL;Monk gold crest;461;461;1;Monk,Gold
T;1014636;Icons and symbols;WOD;Moon raid marker;64;64;1;Celestial
A;talents-heroclass-warrior-mountainthane;Icons and symbols;TWW;Mountain Thane emblem;200;200;1;Warrior,Storm
A;Nzoth-charactersheet-icon;Icons and symbols;BFA;N'Zoth eye tentacle;61;106;1;Void,Spooky
T;3536052;Icons and symbols;SL;Necrolord banner;128;256;1;Necrolord
A;CovenantChoice-Celebration-NecrolordSigil;Icons and symbols;SL;Necrolord sigil;77;95;1;Necrolord
A;ShadowlandsMissionsLandingPage-Background-Necrolord;Icons and symbols;SL;Necrolord sigil watermark;201;232;1;Necrolord,Covenant
A;CovenantChoice-Celebration-NightFaeSigil;Icons and symbols;SL;Night Fae sigil;79;80;1;NightFae
A;ShadowlandsMissionsLandingPage-Background-NightFae;Icons and symbols;SL;Night Fae sigil watermark;201;232;1;NightFae,Covenant
A;AlliedRace-Crest-Nightborne;Icons and symbols;BFA;Nightborne crest;64;64;1;Nightborne,Arcane
T;1357898;Icons and symbols;LEG;Nightborne symbol 1;29;64;2;Nightborne,Runic,Arcane;0.01562,0.46875,0,0.5
T;1357898;Icons and symbols;LEG;Nightborne symbol 2;27;31;2;Nightborne,Runic,Arcane;0.53125,0.95312,0,0.24219
T;1357898;Icons and symbols;LEG;Nightborne symbol 3;32;96;2;Nightborne,Runic,Arcane;0.5,1,0.24219,0.99219
T;1357898;Icons and symbols;LEG;Nightborne symbol 4;28;65;2;Nightborne,Runic,Arcane;0,0.4375,0.49219,1
A;talents-heroclass-priest-oracle;Icons and symbols;TWW;Oracle emblem;200;200;1;Priest,Holy
T;1595065;Icons and symbols;LEG;Orange Horde banner;256;256;1;Horde
T;6105157;Icons and symbols;MID;Ornate snowflake sigil;512;512;1;Frost
A;talents-heroclass-hunter-packleader;Icons and symbols;TWW;Pack Leader emblem;200;200;1;Hunter,Nature
A;ClassHall-Circle-Paladin;Icons and symbols;LEG;Paladin class hall crest;90;88;1;Paladin,Holy,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Paladin;Icons and symbols;TWW;Paladin class icon;120;120;1;Paladin,Holy
A;talents-animations-class-paladin;Icons and symbols;SL;Paladin gold crest;461;461;1;Paladin,Gold
T;1713168;Icons and symbols;BFA;Prestige gold crown;128;128;1;Gold,Regal
T;1597399;Icons and symbols;LEG;Prestige gold eagle;128;128;1;Gold,Regal
A;ClassHall-Circle-Priest;Icons and symbols;LEG;Priest class hall crest;90;88;1;Priest,Holy,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Priest;Icons and symbols;TWW;Priest class icon;120;120;1;Priest,Holy
A;classicon-priest;Icons and symbols;BFA;Priest crest;128;128;1;Priest,Holy
A;talents-animations-class-priest;Icons and symbols;SL;Priest gold crest;461;461;1;Priest,Gold
T;2124573;Icons and symbols;BFA;Ranked gladiator crest large;512;512;1;Gold,Fire
T;1125485;Icons and symbols;LEG;Red fel rune;256;256;1;Fire,Demonic
A;pvpqueue-sidebar-honorbar-badge-horde;Icons and symbols;BFA;Red Horde badge;118;138;1;Horde,Blood
A;CovenantSanctum-Resevoir-Full-Kyrian;Icons and symbols;SL;Reservoir Full Kyrian;344;336;1;Kyrian
A;CovenantSanctum-Resevoir-Full-Necrolord;Icons and symbols;SL;Reservoir Full Necrolord;344;336;1;Necrolord
A;CovenantSanctum-Resevoir-Full-Nightfae;Icons and symbols;SL;Reservoir Full Nightfae;344;336;1;NightFae
A;CovenantSanctum-Resevoir-Full-Venthyr;Icons and symbols;SL;Reservoir Full Venthyr;344;336;1;Venthyr
A;covenantsanctum-resevoir-full-venthyr-zhcn2;Icons and symbols;SL;Reservoir full venthyr;344;336;1;Venthyr
A;talents-heroclass-deathknight-rideroftheapocalypse;Icons and symbols;TWW;Rider of the Apocalypse emblem;200;200;1;DeathKnight,Spooky
A;ClassHall-Circle-Rogue;Icons and symbols;LEG;Rogue class hall crest;90;88;1;Rogue,Shadow,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Rogue;Icons and symbols;TWW;Rogue class icon;120;120;1;Rogue,Poison
A;talents-animations-class-rogue;Icons and symbols;SL;Rogue gold crest;461;461;1;Rogue,Gold
T;7470002;Icons and symbols;MID;Rune banner sigil;512;1024;1;Holy,Runic
A;talents-heroclass-deathknight-sanlayn;Icons and symbols;TWW;San'layn hero emblem;200;200;1;DeathKnight,Blood
A;talents-heroclass-evoker-scalecommander;Icons and symbols;DF;Scalecommander emblem;200;200;1;Evoker,Dragon
A;talents-heroclass-hunter-sentinel;Icons and symbols;TWW;Sentinel emblem;200;200;1;Hunter,Celestial
A;talents-heroclass-monk-shadopan;Icons and symbols;TWW;Shado-Pan emblem;200;200;1;Monk,Eastern
T;1467469;Icons and symbols;LEG;Shadowmoon rune B;128;128;1;Arakkoa,Shadow
T;1467470;Icons and symbols;LEG;Shadowmoon rune C;128;128;1;Arakkoa,Shadow
T;1467428;Icons and symbols;LEG;Shadowmoon single rune;128;128;1;Arakkoa,Shadow
A;ClassHall-Circle-Shaman;Icons and symbols;LEG;Shaman class hall crest;90;88;1;Shaman,Earth,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Shaman;Icons and symbols;TWW;Shaman class icon;120;120;1;Shaman,Tribal,Fire
A;classicon-shaman;Icons and symbols;BFA;Shaman crest;128;128;1;Shaman,Tribal
A;talents-animations-class-shaman;Icons and symbols;SL;Shaman gold crest;461;461;1;Shaman,Gold
T;6333150;Icons and symbols;MID;Shield crest;512;512;1;Neutral;0,1,0,1
T;1015842;Icons and symbols;WOD;Skull raid marker;64;64;1;Spooky
A;talents-heroclass-warrior-slayer;Icons and symbols;TWW;Slayer emblem;200;200;1;Warrior,Fire
A;talents-heroclass-warlock-soulharvester;Icons and symbols;TWW;Soul Harvester emblem;200;200;1;Warlock,Shadow
A;talents-heroclass-mage-spellslinger;Icons and symbols;TWW;Spellslinger emblem;200;200;1;Mage,Arcane
T;5456687;Icons and symbols;TWW;Spring sigil;512;512;1;Holy,Nature
A;talents-heroclass-shaman-stormbringer;Icons and symbols;TWW;Stormbringer emblem;200;200;1;Shaman,Storm
A;talents-heroclass-mage-sunfury;Icons and symbols;TWW;Sunfury phoenix emblem;200;200;1;Mage,Fire
T;6941317;Icons and symbols;MID;Surrender to flame sigil;512;512;1;Fire,Blood
A;talents-heroclass-paladin-templar;Icons and symbols;TWW;Templar emblem;200;200;1;Paladin,Holy,Gold
A;talents-heroclass-shaman-totemic;Icons and symbols;TWW;Totemic emblem;200;200;1;Shaman,Tribal,Nature
A;talents-heroclass-rogue-trickster;Icons and symbols;TWW;Trickster emblem;200;200;1;Rogue,Fire
A;CovenantChoice-Celebration-VenthyrSigil;Icons and symbols;SL;Venthyr sigil;68;90;1;Venthyr
A;ShadowlandsMissionsLandingPage-Background-Venthyr;Icons and symbols;SL;Venthyr sigil watermark;201;232;1;Venthyr,Covenant
A;AlliedRace-Crest-Voidelf;Icons and symbols;BFA;Void Elf crest;64;64;1;Void
A;talents-heroclass-priest-voidweaver;Icons and symbols;TWW;Voidweaver emblem;200;200;1;Priest,Void
A;AlliedRace-Crest-Vulpera;Icons and symbols;BFA;Vulpera crest;64;64;1;Tribal
A;ClassHall-Circle-Warlock;Icons and symbols;LEG;Warlock class hall crest;90;88;1;Warlock,Fel,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Warlock;Icons and symbols;TWW;Warlock class icon;120;120;1;Warlock,Shadow
A;talents-animations-class-warlock;Icons and symbols;SL;Warlock gold crest;461;461;1;Warlock,Gold
A;ClassHall-Circle-Warrior;Icons and symbols;LEG;Warrior class hall crest;90;88;1;Warrior,ClassHall
A;UI-HUD-UnitFrame-Player-Portrait-ClassIcon-Warrior;Icons and symbols;TWW;Warrior class icon;120;120;1;Warrior
A;talents-animations-class-warrior;Icons and symbols;SL;Warrior gold crest;461;461;1;Warrior,Gold
A;talents-heroclass-druid-wildstalker;Icons and symbols;TWW;Wildstalker emblem;200;200;1;Druid,Nature
A;majorfactions_icons_light512;Icons and symbols;MID;Winged light emblem;128;128;1;Holy,Gold
T;1373165;Icons and symbols;LEG;Winged sun rune;128;128;1;Holy,Kyrian
T;5456644;Icons and symbols;TWW;Winter flower sigil;512;512;1;Holy,Frost
A;AlliedRace-Crest-Zandalari;Icons and symbols;BFA;Zandalari crest;64;64;1;Troll,Gold
T;1112666;Icons and symbols;LEG;Aegis shield;256;256;2;Shadow,Metal
T;7702712;Icons and symbols;MID;Aether rune stone;256;256;2;Arcane,Runic
A;ElementalStorm-Boss-Air;Icons and symbols;LEG;Air storm skull;128;128;2;Storm,Spooky
T;1013193;Icons and symbols;WOD;Alliance arena banner;403;227;2;Alliance,PvP;0.16797,0.95508,0.0625,0.50586
A;objectivewidget-icon-left;Icons and symbols;BFA;Alliance lion crest;34;41;2;Alliance
A;pvpqueue-chest-alliance-collect;Icons and symbols;BFA;Alliance PvP chest;374;304;2;Alliance,Gold
A;QuestPortraitIcon-Alliance;Icons and symbols;LEG;Alliance quest crest;77;88;2;Alliance,Gold
A;AllianceAssaultsMapBanner;Icons and symbols;LEG;Alliance shield and swords;64;64;2;Alliance
A;talenttree-alliance-cornerlogo;Icons and symbols;WOD;Alliance shield crest;82;92;2;Alliance,Gold
A;GarrMission-AllianceChest;Icons and symbols;WOD;Alliance treasure chest;209;155;2;Alliance,Gold
T;1030821;Icons and symbols;WOD;Arakkoa archaeology crest;256;512;2;Tribal,Earth
T;968766;Icons and symbols;WOD;Arakkoa rune - hook;43;52;2;Arakkoa,Runic;0.54688,0.88281,0.03125,0.4375
T;968766;Icons and symbols;WOD;Arakkoa rune - slash;50;53;2;Arakkoa,Runic;0.07031,0.46094,0.04688,0.46094
T;968766;Icons and symbols;WOD;Arakkoa rune - swirl;56;54;2;Arakkoa,Runic;0.03906,0.47656,0.55469,0.97656
T;968766;Icons and symbols;WOD;Arakkoa rune - claw;50;51;2;Arakkoa,Runic;0.55469,0.94531,0.54688,0.94531
A;Mage-ArcaneCharge;Icons and symbols;LEG;Arcane charge orb;39;39;2;Arcane,Mage
A;Mage-ArcaneCharge-Rune;Icons and symbols;LEG;Arcane charge rune circle;46;45;2;Arcane,Runic,Mage;;ADD
A;Artifacts-MageArcane-FinalIcon;Icons and symbols;LEG;Arcane Mage artifact icon;86;86;2;Mage,Arcane,Artifact
T;1116761;Icons and symbols;LEG;Arcane rune glyph 1;512;512;2;Runic,Arcane;;ADD
T;1116762;Icons and symbols;LEG;Arcane rune glyph 2;512;512;2;Runic,Arcane;;ADD
T;1116763;Icons and symbols;LEG;Arcane rune glyph 3;512;512;2;Runic,Arcane;;ADD
T;1116764;Icons and symbols;LEG;Arcane rune glyph trio 1;218;249;2;Runic,Arcane;0.03125,0.45703,0.03906,0.52539;ADD
T;1116764;Icons and symbols;LEG;Arcane rune glyph trio 2;218;263;2;Runic,Arcane;0.48438,0.91016,0.0293,0.54297;ADD
T;1116764;Icons and symbols;LEG;Arcane rune glyph trio 3;202;221;2;Runic,Arcane;0.22656,0.62109,0.53711,0.96875;ADD
A;Soulbinds_Tree_Conduit_Icon_Attack;Icons and symbols;SL;Attack conduit icon;52;62;2;Arcane,Soulbind
T;2981997;Icons and symbols;BFA;Azerite anchor emblem;256;256;2;Naval,Gold
A;Azerite-CenterTrait-Off;Icons and symbols;BFA;Azerite orb dim;130;130;2;Azerite
A;bag-main;Icons and symbols;DF;Backpack icon;96;96;2;Leather,Gold
T;2818012;Icons and symbols;BFA;Bat silhouettes (still);112;54;2;Spooky;0.26758,0.48633,0.06055,0.16602
T;7702715;Icons and symbols;MID;Bat-winged potion;256;256;2;Shadow,Arcane
T;6941308;Icons and symbols;MID;Bear glyph;512;512;2;Nature
T;1339789;Icons and symbols;LEG;Bear paw outline;64;64;2;Nature,Neutral
T;6692541;Icons and symbols;MID;Moth silhouettes (still);85;77;2;Nature,Neutral;0.54297,0.70898,0.02344,0.17383
A;Lightlink-blackinside;Icons and symbols;LEG;Black and gold claw;74;91;2;Holy,Shadow
A;Darklink-blackinside;Icons and symbols;LEG;Black shadow claw;66;84;2;Shadow,Void
T;1717668;Icons and symbols;BFA;Black skull;64;64;2;Spooky
A;Mobile-FirstAid;Icons and symbols;WOD;Blood drop badge;128;128;2;Blood,Painted
A;DK-Blood-Rune-Ready;Icons and symbols;LEG;Blood rune;32;32;2;DeathKnight,Blood
T;4422375;Icons and symbols;DF;Blood well portal;128;128;2;Blood
A;raceicon128-bloodelf-female;Icons and symbols;BFA;Bloodelf female portrait;128;128;2;BloodElf
A;raceicon128-bloodelf-male;Icons and symbols;BFA;Bloodelf male portrait;128;128;2;BloodElf
T;5757671;Icons and symbols;TWW;Blue crystal orb;512;512;2;Arcane,Crystal
T;5757672;Icons and symbols;TWW;Blue gem emblem;512;512;2;Arcane
A;mythicplus-greatvault-collect;Icons and symbols;BFA;Blue glowing vault lock;390;344;2;Arcane,Frost
A;heartofazeroth-slot-minor-unlearned-3;Icons and symbols;BFA;Blue orb with orbit rings;200;200;2;Celestial,Azerite;;ADD
T;1020529;Icons and symbols;WOD;Blue planet;64;64;2;Celestial,Water
T;7412681;Icons and symbols;MID;Blue rune - hooked;96;87;2;Runic,Frost;0.0332,0.2207,0.00391,0.17383
T;7412681;Glows and sparks;MID;Frost mist band;257;440;2;Frost,Smoke;0.49805,1,0.0625,0.92188
T;7412681;Icons and symbols;MID;Blue rune - T;84;119;2;Runic,Frost;0.04297,0.20703,0.16211,0.39453
T;7412681;Icons and symbols;MID;Blue rune - cross;114;83;2;Runic,Frost;0.01953,0.24219,0.4082,0.57031
T;7412681;Icons and symbols;MID;Blue rune - ring A;83;78;2;Runic,Frost;0.04883,0.21094,0.58203,0.73438
T;7412681;Icons and symbols;MID;Blue rune - ring B;55;107;2;Runic,Frost;0.04102,0.14844,0.73438,0.94336
T;7412681;Icons and symbols;MID;Blue rune - ring C;38;86;2;Runic,Frost;0.12109,0.19531,0.82422,0.99219
T;5142739;Icons and symbols;TWW;Blue swirl emblem;256;256;2;Water,Arcane
A;pvpqueue-chest-greatvault-collect;Icons and symbols;SL;Blue vault lock glow;312;300;2;Arcane,Frost
T;1379073;Icons and symbols;LEG;Bone - ribcage;61;61;2;Undead,Spooky;0.52344,1,0.01562,0.49219
T;1379073;Icons and symbols;LEG;Bone - long bone;61;25;3;Undead,Spooky;0.00781,0.48438,0.14062,0.33594
T;1379073;Icons and symbols;LEG;Bone - forearm;56;58;3;Undead,Spooky;0.53125,0.96875,0.51562,0.96875
A;BossBanner-SkullCircle;Icons and symbols;WOD;Boss skull disc;44;44;2;Undead,Spooky
A;BfAMission-Icon-DeepSea;Icons and symbols;BFA;Bronze anglerfish medal;80;80;2;Naval,Metal
A;BfAMission-Icon-HUB;Icons and symbols;BFA;Bronze compass medal;80;80;2;Naval,Metal
A;BfAMission-Icon-Normal;Icons and symbols;BFA;Bronze crossed swords medal;80;80;2;Naval,Metal
T;7702713;Icons and symbols;MID;Bronze dragon hearthstone;256;256;2;Bronze,Gold
A;BfAMission-Icon-Stealth;Icons and symbols;BFA;Bronze hooded medal;80;80;2;Naval,Metal
A;BfAMission-Icon-LongCampaign;Icons and symbols;BFA;Bronze map medal;80;80;2;Naval,Metal
A;challenges-medal-bronze;Icons and symbols;TWW;Bronze sword medal;220;220;2;Metal
A;BfAMission-Icon-Treasure;Icons and symbols;BFA;Bronze treasure medal;80;80;2;Naval,Metal
A;BfAMission-Icon-QuickStrike;Icons and symbols;BFA;Bronze winged boot medal;80;80;2;Naval,Metal
T;7702710;Icons and symbols;MID;Bubbling cauldron icon;256;256;2;Plague,Nature
A;AutoQuest-Badge-Campaign;Icons and symbols;LEG;Campaign quest badge;128;128;2;Gold
A;majorfactions_icons_candle512;Icons and symbols;TWW;Candle gear emblem;512;512;2;Fire,Earthen
A;ui-candle-headerorb;Icons and symbols;SL;Candle header orb;182;220;2;Fire,Earth
A;UI-Centaur-HeaderOrb;Icons and symbols;DF;Centaur header orb;182;220;2;Nature,Tribal
A;MajorFactions_Icons_Centaur512;Icons and symbols;DF;Centaur shield emblem;512;512;2;Tribal
T;1307364;Icons and symbols;LEG;Glowing rune - cyan;48;62;2;Runic,Vrykul,Frost;0.01953,0.20703,0.17188,0.65625
T;1307364;Icons and symbols;LEG;Glowing rune - gold;34;60;2;Runic,Vrykul,Gold;0.42188,0.55469,0.19531,0.66406
T;1307364;Icons and symbols;LEG;Glowing rune - green;38;62;2;Runic,Vrykul,Nature;0.61719,0.76562,0.1875,0.67188
T;1307364;Icons and symbols;LEG;Glowing rune - orange;44;54;2;Runic,Vrykul,Fire;0.23438,0.40625,0.20312,0.625
T;1307364;Icons and symbols;LEG;Glowing rune - pink;27;54;2;Runic,Vrykul,Arcane;0.82031,0.92578,0.21875,0.64062
T;7469907;Icons and symbols;MID;Compass rune sigil;512;512;2;Holy,Runic
T;2397743;Icons and symbols;BFA;Consecration hammer emblem;128;128;2;Paladin,Holy,Fire
T;1037419;Icons and symbols;WOD;Crisp snowflake;64;64;2;Frost
A;majorfactions_icons_plunderstorm512;Icons and symbols;DF;Crossed sabers emblem;512;512;2;Plunderstorm,Naval
A;plunderstorm-landingpagebutton-down;Icons and symbols;TWW;Crossed sabers medallion;100;100;2;Plunderstorm,Naval
A;Mobile-CombatBadgeIcon;Icons and symbols;WOD;Crossed swords badge;128;128;2;Gold,Painted
T;3604400;Icons and symbols;SL;Cyan reticle sigil;512;512;2;NightFae
T;1080970;Icons and symbols;WOD;Cyan sigil;64;64;2;Fel,Frost
T;6383121;Icons and symbols;MID;Cyan sigil glyph;1024;1024;2;Frost,Arcane
A;Mobile-MechanicIcon-Disorienting;Icons and symbols;WOD;Cyclone;128;128;2;Storm,Painted
A;threatindicator-cold;Icons and symbols;MID;Dark crystal;81;120;2;Earth,Crystal
A;Rune-01-dark;Icons and symbols;LEG;Dark rune 01;75;77;2;Runic,DeathKnight,Shadow
A;Rune-02-dark;Icons and symbols;LEG;Dark rune 02;75;77;2;Runic,DeathKnight,Shadow
A;Rune-03-dark;Icons and symbols;LEG;Dark rune 03;75;77;2;Runic,DeathKnight,Shadow
A;Rune-04-dark;Icons and symbols;LEG;Dark rune 04;75;77;2;Runic,DeathKnight,Shadow
A;Rune-06-dark;Icons and symbols;LEG;Dark rune 06;75;77;2;Runic,DeathKnight,Shadow
A;Rune-07-dark;Icons and symbols;LEG;Dark rune 07;75;77;2;Runic,DeathKnight,Shadow
A;Rune-08-dark;Icons and symbols;LEG;Dark rune 08;75;77;2;Runic,DeathKnight,Shadow
A;Rune-09-dark;Icons and symbols;LEG;Dark rune 09;75;77;2;Runic,DeathKnight,Shadow
A;Rune-11-dark;Icons and symbols;LEG;Dark rune 11;75;77;2;Runic,DeathKnight,Shadow
A;raceicon128-darkirondwarf-female;Icons and symbols;BFA;Darkirondwarf female portrait;128;128;2;DarkIron
A;raceicon128-darkirondwarf-male;Icons and symbols;BFA;Darkirondwarf male portrait;128;128;2;DarkIron
A;classicon-deathknight;Icons and symbols;BFA;Death Knight class art icon;128;128;2;DeathKnight,Frost
A;DK-Base-Rune-Ready;Icons and symbols;LEG;Death knight rune base;32;32;2;DeathKnight,Runic
T;1264945;Icons and symbols;LEG;Death knight rune - one;28;38;2;DeathKnight,Runic,Frost;0.40625,0.51562,0.04297,0.19141
T;1264945;Icons and symbols;LEG;Death knight rune - two;36;32;2;DeathKnight,Runic,Frost;0.78906,0.92969,0.66797,0.79297
T;1264945;Icons and symbols;LEG;Death knight rune - three;30;35;2;DeathKnight,Runic,Frost;0.07812,0.19531,0.67578,0.8125
A;ClassTrial-DeathKnight-Ring;Icons and symbols;LEG;Death Knight trial ring;188;188;2;DeathKnight,Metal
A;DeathIcon;Icons and symbols;BFA;Death skull;64;128;2;Spooky,Undead
A;UI-LFG-RoleIcon-Decline;Icons and symbols;TWW;Decline role icon;256;256;2;Blood
A;majorfactions_icons_delve512;Icons and symbols;MID;Delve door emblem;128;128;2;Fire,Stone
A;Artifacts-DemonHunter-FinalIcon;Icons and symbols;LEG;Demon Hunter artifact icon;86;86;2;DemonHunter,Fel,Artifact
T;6237784;Icons and symbols;MID;Demon mask outline;256;256;2;Demonic,Blood
T;5201379;Icons and symbols;DF;Diamond eye glyph;128;128;2;Neutral
T;6727974;Icons and symbols;MID;Diamond sigil;512;512;2;Arcane
T;1628240;Icons and symbols;LEG;Dotted Alliance crest;512;512;2;Alliance
T;1628262;Icons and symbols;LEG;Dotted Horde crest;512;512;2;Horde
A;UI-LFG-RoleIcon-DPS;Icons and symbols;TWW;DPS role icon;256;256;2;Blood,Metal
A;raceicon128-draenei-female;Icons and symbols;BFA;Draenei female portrait;128;128;2;Draenei
A;raceicon128-draenei-male;Icons and symbols;BFA;Draenei male portrait;128;128;2;Draenei
T;1030822;Icons and symbols;WOD;Draenor orc archaeology crest;256;512;2;Tribal,Earth
T;6941304;Icons and symbols;MID;Dragonhawk glyph;512;512;2;Nature
A;MajorFactions_Icons_Dream512;Icons and symbols;DF;Dream seedling emblem;512;512;2;Nature,Water
A;dreamsurge_hub-icon;Icons and symbols;LEG;Dreamsurge emblem;64;64;2;Nature,Celestial
A;charactercreate-druidform-aquatic;Icons and symbols;BFA;Druid Aquatic form;64;64;2;Druid,Nature
A;Artifacts-Druid-FinalIcon;Icons and symbols;LEG;Druid artifact icon;86;86;2;Druid,Nature,Celestial,Artifact
A;charactercreate-druidform-bear;Icons and symbols;BFA;Druid Bear form;64;64;2;Druid,Nature
A;charactercreate-druidform-cat;Icons and symbols;BFA;Druid Cat form;64;64;2;Druid,Nature
A;charactercreate-druidform-flight;Icons and symbols;BFA;Druid Flight form;64;64;2;Druid,Nature
A;charactercreate-druidform-moonkin;Icons and symbols;BFA;Druid Moonkin form;64;64;2;Druid,Nature
A;charactercreate-druidform-travel;Icons and symbols;BFA;Druid Travel form;64;64;2;Druid,Nature
A;charactercreate-druidform-treant;Icons and symbols;BFA;Druid Treant form;64;64;2;Druid,Nature
A;raceicon128-dwarf-female;Icons and symbols;BFA;Dwarf female portrait;128;128;2;Dwarf
A;raceicon128-dwarf-male;Icons and symbols;BFA;Dwarf male portrait;128;128;2;Dwarf
T;6941310;Icons and symbols;MID;Eagle glyph;512;512;2;Nature
A;ElementalStorm-Boss-Earth;Icons and symbols;LEG;Earth storm skull;128;128;2;Earth,Spooky
A;raceicon128-earthen-female;Icons and symbols;TWW;Earthen female portrait;128;128;2;Earthen
A;raceicon128-earthen-male;Icons and symbols;TWW;Earthen male portrait;128;128;2;Earthen
T;4556345;Icons and symbols;DF;Embossed stone emblem;256;256;2;Earth,Neutral
A;UI-Dream-Headerorb;Icons and symbols;DF;Emerald dream orb;182;220;2;Nature,Dream
A;MajorFactions_Icons_Expedition512;Icons and symbols;DF;Expedition shield emblem;512;512;2;Blood,Gold
T;876374;Icons and symbols;WOD;Fear skull;256;256;2;Spooky,Shadow
T;1278333;Icons and symbols;LEG;Fel bat silhouettes 1;161;92;2;Spooky,Fel;0.08789,0.40234,0.10156,0.28125
T;1278333;Icons and symbols;LEG;Fel bat silhouettes 2;244;56;2;Spooky,Fel;0.50977,0.98633,0.18164,0.29102
T;1278333;Icons and symbols;LEG;Fel bat silhouettes 3;82;119;2;Spooky,Fel;0.66016,0.82031,0.55078,0.7832
T;1278333;Icons and symbols;LEG;Fel bat silhouettes 4;164;101;2;Spooky,Fel;0.08789,0.4082,0.58789,0.78516
T;7702708;Icons and symbols;MID;Fel portal icon;256;256;2;Fel
T;978961;Icons and symbols;WOD;Fiery bear paw;64;64;2;Nature,Fire
A;Fyrakk-Flying-Icon;Icons and symbols;LEG;Fire dragon emblem;104;104;2;Fire,Dragon
A;ElementalStorm-Boss-Fire;Icons and symbols;LEG;Fire storm skull;128;128;2;Fire,Spooky
A;ProgLan-w-1;Icons and symbols;DF;First Ones glyph;19;32;2;Progenitor,Runic
A;ProgLan-w-10;Icons and symbols;DF;First Ones glyph;39;32;2;Progenitor,Runic
A;ProgLan-w-11;Icons and symbols;DF;First Ones glyph;40;32;2;Progenitor,Runic
A;ProgLan-w-12;Icons and symbols;DF;First Ones glyph;32;32;2;Progenitor,Runic
A;ProgLan-w-13;Icons and symbols;DF;First Ones glyph;38;32;2;Progenitor,Runic
A;ProgLan-w-14;Icons and symbols;DF;First Ones glyph;34;32;2;Progenitor,Runic
A;ProgLan-w-15;Icons and symbols;DF;First Ones glyph;37;32;2;Progenitor,Runic
A;ProgLan-w-16;Icons and symbols;DF;First Ones glyph;26;32;2;Progenitor,Runic
A;ProgLan-w-17;Icons and symbols;DF;First Ones glyph;41;32;2;Progenitor,Runic
A;ProgLan-w-18;Icons and symbols;DF;First Ones glyph;34;32;2;Progenitor,Runic
A;ProgLan-w-19;Icons and symbols;DF;First Ones glyph;43;32;2;Progenitor,Runic
A;ProgLan-w-2;Icons and symbols;DF;First Ones glyph;35;32;2;Progenitor,Runic
A;ProgLan-w-20;Icons and symbols;DF;First Ones glyph;28;32;2;Progenitor,Runic
A;ProgLan-w-21;Icons and symbols;DF;First Ones glyph;29;32;2;Progenitor,Runic
A;ProgLan-w-22;Icons and symbols;DF;First Ones glyph;24;32;2;Progenitor,Runic
A;ProgLan-w-23;Icons and symbols;DF;First Ones glyph;40;32;2;Progenitor,Runic
A;ProgLan-w-24;Icons and symbols;DF;First Ones glyph;37;32;2;Progenitor,Runic
A;ProgLan-w-25;Icons and symbols;DF;First Ones glyph;42;32;2;Progenitor,Runic
A;ProgLan-w-26;Icons and symbols;DF;First Ones glyph;28;32;2;Progenitor,Runic
A;ProgLan-w-27;Icons and symbols;DF;First Ones glyph;31;32;2;Progenitor,Runic
A;ProgLan-w-28;Icons and symbols;DF;First Ones glyph;34;32;2;Progenitor,Runic
A;ProgLan-w-29;Icons and symbols;DF;First Ones glyph;23;32;2;Progenitor,Runic
A;ProgLan-w-3;Icons and symbols;DF;First Ones glyph;35;32;2;Progenitor,Runic
A;ProgLan-w-30;Icons and symbols;DF;First Ones glyph;36;32;2;Progenitor,Runic
A;ProgLan-w-31;Icons and symbols;DF;First Ones glyph;32;32;2;Progenitor,Runic
A;ProgLan-w-32;Icons and symbols;DF;First Ones glyph;37;32;2;Progenitor,Runic
A;ProgLan-w-33;Icons and symbols;DF;First Ones glyph;32;32;2;Progenitor,Runic
A;ProgLan-w-34;Icons and symbols;DF;First Ones glyph;41;32;2;Progenitor,Runic
A;ProgLan-w-35;Icons and symbols;DF;First Ones glyph;32;32;2;Progenitor,Runic
A;ProgLan-w-36;Icons and symbols;DF;First Ones glyph;39;32;2;Progenitor,Runic
A;ProgLan-w-4;Icons and symbols;DF;First Ones glyph;38;32;2;Progenitor,Runic
A;ProgLan-w-5;Icons and symbols;DF;First Ones glyph;38;32;2;Progenitor,Runic
A;ProgLan-w-6;Icons and symbols;DF;First Ones glyph;36;32;2;Progenitor,Runic
A;ProgLan-w-7;Icons and symbols;DF;First Ones glyph;39;32;2;Progenitor,Runic
A;ProgLan-w-8;Icons and symbols;DF;First Ones glyph;37;32;2;Progenitor,Runic
A;ProgLan-w-9;Icons and symbols;DF;First Ones glyph;39;32;2;Progenitor,Runic
T;1016756;Icons and symbols;WOD;Fist outline;128;128;2;Holy
A;majorfactions_icons_flame512;Icons and symbols;TWW;Flame emblem;512;512;2;Fire,Metal
T;6358216;Icons and symbols;MID;Flame symbol;256;256;2;Fire
A;Fyrakk-Flying-Flame;Icons and symbols;TWW;Flaming dragon emblem;103;104;2;Fire,Dragon
A;Artifacts-DeathKnightFrost-FinalIcon;Icons and symbols;LEG;Frost Death Knight artifact icon;86;86;2;DeathKnight,Frost,Artifact
A;DK-Frost-Rune-Ready;Icons and symbols;LEG;Frost rune;32;32;2;DeathKnight,Frost
T;2067417;Icons and symbols;BFA;Frostwolf clan emblem;128;128;2;Orc,Frost,Tribal
A;furblan-b-1;Icons and symbols;DF;Furbolg rune 1;32;32;2;Runic,Tribal,Nature
A;furblan-b-10;Icons and symbols;DF;Furbolg rune 10;32;32;2;Runic,Tribal,Nature
A;furblan-b-11;Icons and symbols;DF;Furbolg rune 11;32;32;2;Runic,Tribal,Nature
A;furblan-b-12;Icons and symbols;DF;Furbolg rune 12;32;32;2;Runic,Tribal,Nature
A;furblan-b-13;Icons and symbols;DF;Furbolg rune 13;32;32;2;Runic,Tribal,Nature
A;furblan-b-14;Icons and symbols;DF;Furbolg rune 14;32;32;2;Runic,Tribal,Nature
A;furblan-b-15;Icons and symbols;DF;Furbolg rune 15;32;32;2;Runic,Tribal,Nature
A;furblan-b-16;Icons and symbols;DF;Furbolg rune 16;32;32;2;Runic,Tribal,Nature
A;furblan-b-17;Icons and symbols;DF;Furbolg rune 17;32;32;2;Runic,Tribal,Nature
A;furblan-b-18;Icons and symbols;DF;Furbolg rune 18;32;32;2;Runic,Tribal,Nature
A;furblan-b-19;Icons and symbols;DF;Furbolg rune 19;32;32;2;Runic,Tribal,Nature
A;furblan-b-2;Icons and symbols;DF;Furbolg rune 2;32;32;2;Runic,Tribal,Nature
A;furblan-b-20;Icons and symbols;DF;Furbolg rune 20;32;32;2;Runic,Tribal,Nature
A;furblan-b-21;Icons and symbols;DF;Furbolg rune 21;32;32;2;Runic,Tribal,Nature
A;furblan-b-22;Icons and symbols;DF;Furbolg rune 22;32;32;2;Runic,Tribal,Nature
A;furblan-b-23;Icons and symbols;DF;Furbolg rune 23;32;32;2;Runic,Tribal,Nature
A;furblan-b-24;Icons and symbols;DF;Furbolg rune 24;32;32;2;Runic,Tribal,Nature
A;furblan-b-25;Icons and symbols;DF;Furbolg rune 25;32;32;2;Runic,Tribal,Nature
A;furblan-b-26;Icons and symbols;DF;Furbolg rune 26;32;32;2;Runic,Tribal,Nature
A;furblan-b-27;Icons and symbols;DF;Furbolg rune 27;32;32;2;Runic,Tribal,Nature
A;furblan-b-28;Icons and symbols;DF;Furbolg rune 28;32;32;2;Runic,Tribal,Nature
A;furblan-b-29;Icons and symbols;DF;Furbolg rune 29;32;32;2;Runic,Tribal,Nature
A;furblan-b-3;Icons and symbols;DF;Furbolg rune 3;32;32;2;Runic,Tribal,Nature
A;furblan-b-30;Icons and symbols;DF;Furbolg rune 30;32;32;2;Runic,Tribal,Nature
A;furblan-b-31;Icons and symbols;DF;Furbolg rune 31;32;32;2;Runic,Tribal,Nature
A;furblan-b-32;Icons and symbols;DF;Furbolg rune 32;32;32;2;Runic,Tribal,Nature
A;furblan-b-33;Icons and symbols;DF;Furbolg rune 33;32;32;2;Runic,Tribal,Nature
A;furblan-b-34;Icons and symbols;DF;Furbolg rune 34;32;32;2;Runic,Tribal,Nature
A;furblan-b-35;Icons and symbols;DF;Furbolg rune 35;32;32;2;Runic,Tribal,Nature
A;furblan-b-36;Icons and symbols;DF;Furbolg rune 36;32;32;2;Runic,Tribal,Nature
A;furblan-b-4;Icons and symbols;DF;Furbolg rune 4;32;32;2;Runic,Tribal,Nature
A;furblan-b-5;Icons and symbols;DF;Furbolg rune 5;32;32;2;Runic,Tribal,Nature
A;furblan-b-6;Icons and symbols;DF;Furbolg rune 6;32;32;2;Runic,Tribal,Nature
A;furblan-b-7;Icons and symbols;DF;Furbolg rune 7;32;32;2;Runic,Tribal,Nature
A;furblan-b-8;Icons and symbols;DF;Furbolg rune 8;32;32;2;Runic,Tribal,Nature
A;furblan-b-9;Icons and symbols;DF;Furbolg rune 9;32;32;2;Runic,Tribal,Nature
A;furblan-w-1;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-10;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-11;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-12;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-13;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-14;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-15;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-16;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-17;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-18;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-19;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-2;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-20;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-21;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-22;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-23;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-24;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-25;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-26;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-27;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-28;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-29;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-3;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-30;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-31;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-32;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-33;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-34;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-35;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-36;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-4;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-5;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-6;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-7;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-8;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;furblan-w-9;Icons and symbols;DF;Furbolg rune glyph;32;32;2;Tribal,Runic
A;UI-LFG-RoleIcon-Generic;Icons and symbols;TWW;Generic role shield;256;256;2;Metal
T;1098294;Icons and symbols;WOD;Gift of the naaru fel sigil;64;64;2;Fel,Holy
A;ui-hud-wowlabs-actionbar-levelnumber-levelup;Icons and symbols;TWW;Glowing cream orb;108;108;2;Holy,Gold
T;985349;Icons and symbols;WOD;Glowing crescent moon;128;128;2;Celestial,Moon
A;jailerstower-score-gem-anim-flash;Icons and symbols;SL;Glowing cyan crystal;60;80;2;Crystal,Frost
T;2388542;Icons and symbols;BFA;Glowing fish;128;128;2;Water,Arcane
A;Rune-01-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;Rune-02-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;Rune-03-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;Rune-04-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;Rune-05-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;Rune-06-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;Rune-07-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;Rune-08-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;Rune-09-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;Rune-10-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;Rune-11-light;Icons and symbols;LEG;Glowing gold rune;75;77;2;Holy,Runic
A;talents-animations-heroclass-backplate-intro-glow;Icons and symbols;SL;Glowing node tree;198;282;2;Arcane,Runic
A;talents-animations-heroclass-backplate-intro-glow-expanded;Icons and symbols;SL;Glowing node tree wide;252;282;2;Arcane,Runic
A;solos-icon-bubble-active;Icons and symbols;TWW;Glowing orb badge;256;256;2;Nature,Arcane
A;heartofazeroth-animation-rune1;Icons and symbols;SL;Glowing titan rune;290;290;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune10;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune11;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune12;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune13;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune14;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune15;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune16;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune2;Icons and symbols;SL;Glowing titan rune;286;286;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune3;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune4;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune5;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune6;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune7;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune8;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;heartofazeroth-animation-rune9;Icons and symbols;SL;Glowing titan rune;300;300;2;Titan,Runic,Gold;;ADD
A;trios-icon-bubble-active;Icons and symbols;TWW;Glowing trio badge;256;256;2;Nature,Arcane
A;Rune-01-purple;Icons and symbols;LEG;Glowing violet rune;75;77;2;Arcane,Runic
A;Rune-02-purple;Icons and symbols;LEG;Glowing violet rune;75;77;2;Arcane,Runic
A;Rune-03-purple;Icons and symbols;LEG;Glowing violet rune;75;77;2;Arcane,Runic
A;Rune-04-purple;Icons and symbols;LEG;Glowing violet rune;75;77;2;Arcane,Runic
A;Rune-05-purple;Icons and symbols;LEG;Glowing violet rune;75;77;2;Arcane,Runic
A;Rune-06-purple;Icons and symbols;LEG;Glowing violet rune;75;77;2;Arcane,Runic
T;2458595;Icons and symbols;BFA;Gnome engineering icon - spring chevrons;160;122;2;Gnome,Tech,Painted;0.33789,0.65039,0.00781,0.48438
T;2458595;Icons and symbols;BFA;Gnome engineering icon - chicken;167;122;2;Gnome,Tech,Painted;0.67383,1,0.02734,0.50391
T;2458595;Icons and symbols;BFA;Gnome engineering icon - goggle helm;154;114;2;Gnome,Tech,Painted;0.01172,0.3125,0.03125,0.47656
T;2458595;Icons and symbols;BFA;Gnome engineering icon - wrench;168;129;2;Gnome,Tech,Painted;0.00391,0.33203,0.49609,1
T;2458595;Icons and symbols;BFA;Gnome engineering icon - gear;166;129;2;Gnome,Tech,Painted;0.3418,0.66602,0.49219,0.99609
T;2458595;Icons and symbols;BFA;Gnome engineering icon - skull bot;163;118;2;Gnome,Tech,Painted;0.67578,0.99414,0.52734,0.98828
A;raceicon128-gnome-female;Icons and symbols;BFA;Gnome female portrait;128;128;2;Gnome
T;2458593;Icons and symbols;BFA;Gnome icon outline - screw;172;129;3;Gnome,Tech;0,0.33594,0,0.50391
T;2458593;Icons and symbols;BFA;Gnome icon outline - wrench;172;129;3;Gnome,Tech;0,0.33594,0.49609,1
T;2458593;Icons and symbols;BFA;Gnome icon outline - spring;173;129;3;Gnome,Tech;0.33203,0.66992,0,0.50391
T;2458593;Icons and symbols;BFA;Gnome icon outline - gear;173;129;3;Gnome,Tech;0.33203,0.66992,0.49609,1
T;2458593;Icons and symbols;BFA;Gnome icon outline - chicken;172;129;3;Gnome,Tech;0.66406,1,0,0.50391
T;2458593;Icons and symbols;BFA;Gnome icon outline - skull;172;129;3;Gnome,Tech;0.66406,1,0.49609,1
A;raceicon128-gnome-male;Icons and symbols;BFA;Gnome male portrait;128;128;2;Gnome
A;raceicon128-goblin-female;Icons and symbols;BFA;Goblin female portrait;128;128;2;Goblin
A;raceicon128-goblin-male;Icons and symbols;BFA;Goblin male portrait;128;128;2;Goblin
A;ShipMissionIcon-Training-Map;Icons and symbols;WOD;Gold anchor;64;64;2;Naval,Gold
T;916274;Icons and symbols;WOD;Gold coin;128;128;2;Gold
A;ShipMissionIcon-Bonus-Map;Icons and symbols;WOD;Gold compass star;64;64;2;Naval,Gold
A;Mobile-BonusIcon;Icons and symbols;WOD;Gold compass star badge;128;128;2;Gold,Painted
T;1016758;Icons and symbols;WOD;Gold crown outline;128;128;2;Holy,Gold
A;dragonriding-barbershop-icon-category-body1selected;Icons and symbols;DF;Gold dragon medallion;156;158;2;Dragon,Gold
A;dragonriding-barbershop-icon-category-body2selected;Icons and symbols;DF;Gold dragon medallion;156;158;2;Dragon,Gold
A;nameplates-icon-elite-gold;Icons and symbols;LEG;Gold elite dragon;80;80;2;Dragon,Gold
T;5790033;Icons and symbols;TWW;Gold glyph;512;512;2;Holy,Gold
T;5790045;Icons and symbols;TWW;Gold glyph;512;512;2;Holy,Gold
T;5790029;Icons and symbols;TWW;Gold glyph (still);49;32;2;Holy,Gold;0.83594,0.93164,0.31836,0.38086
A;UI-Achievement-Shield-NoPoints;Icons and symbols;SL;Gold lion shield;60;56;2;Gold
T;6225395;Icons and symbols;MID;Gold medallion ring;128;128;2;Gold
A;UI-HUD-RotationHelper-Active-2x;Icons and symbols;MID;Gold rotation arrow;128;128;2;Gold
A;challenges-medal-gold;Icons and symbols;TWW;Gold shield medal;220;220;2;Gold
A;vignettekillboss;Icons and symbols;LEG;Gold skull vignette;64;64;2;Spooky,Gold
A;Customization_Fixture_Node_Hover;Icons and symbols;MID;Gold spiral node;102;102;2;Gold,Arcane
A;Crosshair_WildPet_128;Icons and symbols;MID;Gold spiral paw;128;128;2;Nature,Tribal,Gold
T;7758223;Icons and symbols;MID;Gold star (still);51;55;2;Holy,Gold;0.13867,0.23828,0.00195,0.10938
A;greatVault-whole-normal;Icons and symbols;MID;Gold vault crest;105;108;2;Gold
A;gficon-chest-evergreen-greatvault-collect;Icons and symbols;TWW;Gold vault lock;257;226;2;Gold,Metal
A;UI-Achievement-Shield-1;Icons and symbols;SL;Gold winged shield;63;56;2;Gold
A;Lightlink-active;Icons and symbols;LEG;Golden light claw;67;85;2;Holy
A;groupfinder-eye-frame;Icons and symbols;DF;Green cat eye;52;52;2;Nature,Druid
A;Soulbinds_Collection_Charge_Pending;Icons and symbols;SL;Green charge gem;52;52;2;Soulbind,Nature,Crystal
T;1503331;Icons and symbols;LEG;Green flame glyph;1024;1024;2;Fel
A;ui-ej-icon-empoweredraid-large;Icons and symbols;SL;Green gem badge;66;64;2;Crystal,Nature
A;UI-eventpoi-ulatekmajor-2x;Icons and symbols;TWW;Green serpent emblem;62;62;2;Nature,Serpent
A;Mobile-MechanicIcon-Lethal;Icons and symbols;WOD;Green skull;128;128;2;Fel,Spooky,Painted
A;Crosshair_WildPetCapturable_128;Icons and symbols;MID;Green spiral paw;128;128;2;Nature,Tribal
T;6251894;Icons and symbols;MID;Green swirl orb;512;512;2;Nature,Poison
A;raceicon128-haranir-female;Icons and symbols;BFA;Haranir female portrait;128;128;2;Haranir
A;raceicon128-haranir-male;Icons and symbols;BFA;Haranir male portrait;128;128;2;Haranir
A;Prey-HauntedBrazier;Icons and symbols;LEG;Haunted brazier;64;64;2;Fel,Spooky
A;UI-LFG-RoleIcon-Healer;Icons and symbols;TWW;Healer role icon;256;256;2;Nature,Holy
A;AzeriteArmor-CharacterInfo-Neck;Icons and symbols;BFA;Heart of Azeroth neck;92;84;2;Azerite,Gold
T;1559135;Icons and symbols;LEG;Red heart;28;28;2;Festive;0.03125,0.46875,0.03125,0.46875
T;1559135;Icons and symbols;LEG;Dark red heart;28;28;2;Festive;0.53125,0.96875,0.03125,0.46875
T;1559135;Icons and symbols;LEG;Pink heart;28;28;2;Festive;0.03125,0.46875,0.53125,0.96875
T;1559135;Icons and symbols;LEG;Pale pink heart;28;28;2;Festive;0.53125,0.96875,0.53125,0.96875
A;raceicon128-highmountain-female;Icons and symbols;BFA;Highmountain female portrait;128;128;2;Highmountain
A;raceicon128-highmountain-male;Icons and symbols;BFA;Highmountain male portrait;128;128;2;Highmountain
T;1397435;Glows and sparks;LEG;Holy glyph streak;42;25;3;Holy,Artifact;0.10156,0.42969,0.01562,0.21094
T;986937;Icons and symbols;WOD;Holy rune strip;128;256;2;Holy
T;1013206;Icons and symbols;WOD;Horde arena banner;367;214;2;Horde,PvP;0.20703,0.92383,0.05469,0.47266
A;objectivewidget-icon-right;Icons and symbols;BFA;Horde crest;34;41;2;Horde
A;talenttree-horde-cornerlogo;Icons and symbols;WOD;Horde crest;88;101;2;Horde
A;charactercreate-icon-horde;Icons and symbols;LEG;Horde emblem;184;200;2;Horde
A;pvpqueue-chest-horde-collect;Icons and symbols;BFA;Horde PvP chest;374;304;2;Horde,Gold
A;QuestPortraitIcon-Horde;Icons and symbols;LEG;Horde quest crest;84;96;2;Horde,Blood
A;HordeAssaultsMapBanner;Icons and symbols;LEG;Horde shield and swords;64;64;2;Horde
A;GarrMission-HordeChest;Icons and symbols;WOD;Horde treasure chest;209;155;2;Horde
A;raceicon128-human-female;Icons and symbols;BFA;Human female portrait;128;128;2;Human
A;raceicon128-human-male;Icons and symbols;BFA;Human male portrait;128;128;2;Human
A;Artifacts-Hunter-FinalIcon;Icons and symbols;LEG;Hunter artifact icon;86;86;2;Hunter,Nature,Artifact
A;classicon-hunter;Icons and symbols;BFA;Hunter class art icon;128;128;2;Hunter
T;1355459;Icons and symbols;LEG;Illidari glyph;128;256;2;Fel,Demonic
A;ui-Karesh-headerorb;Icons and symbols;SL;K'aresh orb;182;220;2;Void,Arcane
A;majorfactions_icons_Karesh512;Icons and symbols;TWW;Karesh emblem;512;512;2;Arcane,Gold
A;ChallengeMode-KeystoneSlotBG;Icons and symbols;LEG;Keystone hourglass socket;114;114;2;Arcane,Runic
A;raceicon128-kultiran-female;Icons and symbols;BFA;Kultiran female portrait;128;128;2;KulTiran
A;raceicon128-kultiran-male;Icons and symbols;BFA;Kultiran male portrait;128;128;2;KulTiran
A;AnimaChannel-Bar-Kyrian-Gem;Icons and symbols;SL;Kyrian anima gem;24;24;2;Kyrian
A;KyrianAssaults-64x64;Icons and symbols;SL;Kyrian assault crossed spears;64;64;2;Kyrian
A;animachannel-icon-kyrian-map;Icons and symbols;SL;Kyrian map sigil;32;32;2;Kyrian
A;SanctumUpgrades-Kyrian-32x32;Icons and symbols;SL;Kyrian sanctum sigil;32;32;2;Kyrian
A;CovenantChoice-Offering-Sigil-Kyrian;Icons and symbols;SL;Kyrian sigil;55;91;2;Kyrian
A;CovenantChoice-Panel-Sigil-Kyrian;Icons and symbols;SL;Kyrian sigil;73;96;2;Kyrian
A;category-icons_featured_inactive;Icons and symbols;MID;Large crown medallion;128;128;2;Gold
T;2067349;Icons and symbols;BFA;Laughing Skull clan emblem;128;128;2;Orc,Spooky,Tribal
T;7513800;Icons and symbols;MID;Lavender four point star;256;256;2;Holy,Celestial
A;UI-LFG-RoleIcon-Leader;Icons and symbols;TWW;Leader flag icon;256;256;2;Nature
T;1016754;Icons and symbols;WOD;Libram outline;128;128;2;Holy,Arcane
A;raceicon128-lightforged-female;Icons and symbols;BFA;Lightforged female portrait;128;128;2;Lightforged
A;raceicon128-lightforged-male;Icons and symbols;BFA;Lightforged male portrait;128;128;2;Lightforged
T;6358210;Icons and symbols;MID;Lightning bolt symbol;256;256;2;Lightning
A;DruidEclipse-LunarMoon;Icons and symbols;WOD;Lunar crescent moon;42;45;2;Celestial,Druid
T;1467467;Icons and symbols;LEG;Lunar Shadowmoon rune B;128;128;2;Arakkoa,Celestial
T;1467468;Icons and symbols;LEG;Lunar Shadowmoon rune C;128;128;2;Arakkoa,Celestial
T;6941312;Icons and symbols;MID;Lynx glyph;512;512;2;Nature
A;classicon-mage;Icons and symbols;BFA;Mage class art icon;128;128;2;Mage,Fire
A;raceicon128-magharorc-female;Icons and symbols;BFA;Magharorc female portrait;128;128;2;Maghar
A;raceicon128-magharorc-male;Icons and symbols;BFA;Magharorc male portrait;128;128;2;Maghar
A;majorfactions_icons_ManaforgeVandals512;Icons and symbols;TWW;Manaforge emblem;512;512;2;Arcane,Void
T;839112;Icons and symbols;WOD;Mantid archaeology crest;256;512;2;Tribal,Earth
T;900978;Icons and symbols;WOD;Mantid rune;256;256;2;Eastern,Neutral
T;6043567;Icons and symbols;MID;Mark of power diamond;512;512;2;Arcane,Runic
A;raceicon128-mechagnome-female;Icons and symbols;BFA;Mechagnome female portrait;128;128;2;Mechagnome
A;raceicon128-mechagnome-male;Icons and symbols;BFA;Mechagnome male portrait;128;128;2;Mechagnome
T;1503334;Icons and symbols;LEG;Misery glyph;1024;1024;2;Shadow
A;Artifacts-Monk-FinalIcon;Icons and symbols;LEG;Monk artifact icon;86;86;2;Monk,Eastern,Artifact
A;classicon-monk;Icons and symbols;BFA;Monk class art icon;128;128;2;Monk,Eastern
T;2480169;Icons and symbols;BFA;Monk rune glyph;128;128;2;Eastern,Runic
T;2480170;Icons and symbols;BFA;Monk rune 1;55;58;2;Monk,Pandaren,Runic;0,0.10742,0.28125,0.73438
T;2480170;Icons and symbols;BFA;Monk rune 2;47;60;2;Monk,Pandaren,Runic;0.13867,0.23047,0.23438,0.70312
T;2480170;Icons and symbols;BFA;Monk rune 3;52;58;2;Monk,Pandaren,Runic;0.25586,0.35742,0.25781,0.71094
T;2480170;Icons and symbols;BFA;Monk rune 4;44;55;2;Monk,Pandaren,Runic;0.40234,0.48828,0.25,0.67969
T;2480170;Icons and symbols;BFA;Monk rune 5;48;56;2;Monk,Pandaren,Runic;0.51953,0.61328,0.26562,0.70312
T;2480170;Icons and symbols;BFA;Monk rune 6;57;44;2;Monk,Pandaren,Runic;0.64062,0.75195,0.28125,0.625
T;2480170;Icons and symbols;BFA;Monk rune 7;45;56;2;Monk,Pandaren,Runic;0.77148,0.85938,0.24219,0.67969
T;2480170;Icons and symbols;BFA;Monk rune 8;55;72;2;Monk,Pandaren,Runic;0.89258,1,0.29688,0.85938
T;2480168;Icons and symbols;BFA;Monk wall rune 1;49;47;2;Monk,Pandaren,Runic;0.04688,0.42969,0.03906,0.40625
T;2480168;Icons and symbols;BFA;Monk wall rune 2;53;52;2;Monk,Pandaren,Runic;0.52344,0.9375,0.03906,0.44531
T;2480168;Icons and symbols;BFA;Monk wall rune 3;54;55;2;Monk,Pandaren,Runic;0.05469,0.47656,0.5,0.92969
T;2480168;Icons and symbols;BFA;Monk wall rune 4;51;50;2;Monk,Pandaren,Runic;0.53906,0.9375,0.52344,0.91406
T;1413126;Icons and symbols;LEG;Music note - eighth note;80;110;3;Festive,Neutral;0.09375,0.40625,0.03516,0.46484
T;1413126;Icons and symbols;LEG;Music note - half note;47;111;3;Festive,Neutral;0.59375,0.77734,0.03125,0.46484
T;1413126;Icons and symbols;LEG;Music note - beamed notes;110;112;3;Festive,Neutral;0.52734,0.95703,0.53516,0.97266
T;1413126;Icons and symbols;LEG;Music note - flat;51;94;3;Festive,Neutral;0.14844,0.34766,0.57031,0.9375
T;3733305;Icons and symbols;SL;Silver music note - beamed notes;198;244;2;Festive,Metal;0.04102,0.42773,0.01367,0.49023
T;3733305;Icons and symbols;SL;Silver music note - eighth note;155;199;2;Festive,Metal;0.60352,0.90625,0.07617,0.46484
T;3733305;Icons and symbols;SL;Silver music note - treble clef;162;232;2;Festive,Metal;0.55859,0.875,0.50391,0.95703
T;3733305;Icons and symbols;SL;Silver music note - eighth note tall;147;212;2;Festive,Metal;0.10352,0.39062,0.54883,0.96289
T;5355918;Icons and symbols;TWW;Soft music note - quarter note;66;88;3;Festive,Neutral;0.125,0.38281,0.08203,0.42578
T;5355918;Icons and symbols;TWW;Soft music note - half note;62;87;3;Festive,Neutral;0.66406,0.90625,0.08203,0.42188
T;5355918;Icons and symbols;TWW;Soft music note - beamed notes;88;87;3;Festive,Neutral;0.58203,0.92578,0.58203,0.92188
T;5355918;Icons and symbols;TWW;Soft music note - flat;62;76;3;Festive,Neutral;0.12891,0.37109,0.60156,0.89844
A;poi-nzothvision;Icons and symbols;BFA;N'Zoth vision eye;68;68;2;Void,Spooky
A;AnimaChannel-Bar-Necrolord-Gem;Icons and symbols;SL;Necrolord anima gem;24;24;2;Necrolord
A;NecrolordAssaults-64x64;Icons and symbols;SL;Necrolord assault emblem;64;64;2;Necrolord
A;animachannel-icon-necrolord-map;Icons and symbols;SL;Necrolord map sigil;32;32;2;Necrolord
A;SanctumUpgrades-Necrolord-32x32;Icons and symbols;SL;Necrolord sanctum sigil;32;32;2;Necrolord
A;CovenantChoice-Offering-Sigil-Necrolord;Icons and symbols;SL;Necrolord sigil;70;85;2;Necrolord
A;CovenantChoice-Panel-Sigil-Necrolords;Icons and symbols;SL;Necrolord sigil;73;96;2;Necrolord
A;MajorFactions_Icons_Niffen512;Icons and symbols;DF;Niffen pot emblem;512;512;2;Earth
A;AnimaChannel-Bar-NightFae-Gem;Icons and symbols;SL;Night Fae anima gem;24;24;2;NightFae
A;NightFaeAssaults-64x64;Icons and symbols;SL;Night Fae assault emblem;64;64;2;NightFae
A;animachannel-icon-nightfae-map;Icons and symbols;SL;Night Fae map sigil;32;32;2;NightFae
A;SanctumUpgrades-NightFae-32x32;Icons and symbols;SL;Night Fae sanctum sigil;32;32;2;NightFae
A;CovenantChoice-Offering-Sigil-NightFae;Icons and symbols;SL;Night Fae sigil;69;70;2;NightFae
A;CovenantChoice-Panel-Sigil-NightFae;Icons and symbols;SL;Night Fae sigil;73;96;2;NightFae
A;raceicon128-nightborne-female;Icons and symbols;BFA;Nightborne female portrait;128;128;2;Nightborne
A;raceicon128-nightborne-male;Icons and symbols;BFA;Nightborne male portrait;128;128;2;Nightborne
A;raceicon128-nightelf-female;Icons and symbols;BFA;Nightelf female portrait;128;128;2;NightElf
A;raceicon128-nightelf-male;Icons and symbols;BFA;Nightelf male portrait;128;128;2;NightElf
A;majorfactions_icons_Nightfall512;Icons and symbols;TWW;Nightfall emblem;512;512;2;Void,Metal
T;1030823;Icons and symbols;WOD;Ogre archaeology crest;256;512;2;Tribal,Earth
A;greatVault-slotFill;Icons and symbols;TWW;Opal octagon gem;80;80;2;Crystal,Arcane
T;1014634;Icons and symbols;WOD;Orange raid marker;64;64;2;Neutral
T;7653506;Icons and symbols;MID;Orange swirl knot;512;512;2;Fire,Nature
A;raceicon128-orc-female;Icons and symbols;BFA;Orc female portrait;128;128;2;Orc
A;raceicon128-orc-male;Icons and symbols;BFA;Orc male portrait;128;128;2;Orc
A;majorfactions_icons_origin512;Icons and symbols;MID;Origin emblem;128;128;2;Titan,Earth
A;Artifacts-Paladin-FinalIcon;Icons and symbols;LEG;Paladin artifact icon;86;86;2;Paladin,Holy,Artifact
A;classicon-paladin;Icons and symbols;BFA;Paladin class art icon;128;128;2;Paladin,Holy
A;ClassTrial-Paladin-Ring;Icons and symbols;LEG;Paladin trial ring;188;188;2;Paladin,Metal
T;4699144;Icons and symbols;DF;Pale moon disc;256;256;2;Celestial,Frost
A;raceicon128-pandaren-female;Icons and symbols;BFA;Pandaren female portrait;128;128;2;Pandaren
A;raceicon128-pandaren-male;Icons and symbols;BFA;Pandaren male portrait;128;128;2;Pandaren
T;2981995;Icons and symbols;BFA;Phoenix emblem;256;256;2;Fire,Phoenix
A;islands-queue-difficultyselector-2;Icons and symbols;BFA;Pirate skull badge;60;60;2;Naval,Spooky
A;ui-plunderstorm-headerorb;Icons and symbols;DF;Plunderstorm orb;182;220;2;Water,Naval
T;1713173;Icons and symbols;BFA;Prestige amethyst crest;128;128;2;Arcane,Crystal
T;1713158;Icons and symbols;BFA;Prestige blade shield;128;128;2;Gold,Blood
T;1713166;Icons and symbols;BFA;Prestige bronze crown;128;128;2;Earth,Regal
T;1713162;Icons and symbols;BFA;Prestige bronze fist;128;128;2;Earth
T;1597397;Icons and symbols;LEG;Prestige bronze wings;128;128;2;Angelic,Earth
T;1713159;Icons and symbols;BFA;Prestige chevron shield;128;128;2;Gold,Metal
T;1375576;Icons and symbols;LEG;Prestige crossed swords;128;128;2;Gold,Metal
T;1713169;Icons and symbols;BFA;Prestige crystal crown;128;128;2;Frost,Regal
T;1375574;Icons and symbols;LEG;Prestige dagger emblem;128;128;2;Metal
T;1375575;Icons and symbols;LEG;Prestige dagger shield;128;128;2;Metal
T;1597394;Icons and symbols;LEG;Prestige dragon head;128;128;2;Holy
T;1713172;Icons and symbols;BFA;Prestige emerald crest;128;128;2;Nature,Crystal
T;1713160;Icons and symbols;BFA;Prestige gold chevron;128;128;2;Gold
T;1713164;Icons and symbols;BFA;Prestige gold fist;128;128;2;Gold
T;1551557;Icons and symbols;LEG;Prestige gold helm;128;128;2;Gold
T;1551556;Icons and symbols;LEG;Prestige gold horned helm;128;128;2;Gold
T;1551555;Icons and symbols;LEG;Prestige horned helm;128;128;2;Gold
T;1597392;Icons and symbols;LEG;Prestige lion;128;128;2;Gold
T;1713161;Icons and symbols;BFA;Prestige ornate shield;128;128;2;Gold,Holy
T;1597388;Icons and symbols;LEG;Prestige ram;128;128;2;Earth
T;1597386;Icons and symbols;LEG;Prestige raven;128;128;2;Shadow
T;1713170;Icons and symbols;BFA;Prestige ruby crest;128;128;2;Blood,Crystal
T;1713171;Icons and symbols;BFA;Prestige sapphire crest;128;128;2;Arcane,Crystal
T;1713167;Icons and symbols;BFA;Prestige silver crown;128;128;2;Metal,Regal
T;1713163;Icons and symbols;BFA;Prestige silver fist;128;128;2;Metal
T;1551554;Icons and symbols;LEG;Prestige silver helm;128;128;2;Metal
T;1597398;Icons and symbols;LEG;Prestige silver wings;128;128;2;Angelic,Metal
T;1713165;Icons and symbols;BFA;Prestige stone fist;128;128;2;Holy
T;1375577;Icons and symbols;LEG;Prestige sword shield;128;128;2;Gold,Blood
T;1597400;Icons and symbols;LEG;Prestige white eagle;128;128;2;Holy,Regal
T;1567394;Icons and symbols;LEG;Prestige white helm;128;128;2;Holy
T;1597390;Icons and symbols;LEG;Prestige wolf;128;128;2;Frost
A;UI-prey-Scoutingmap;Icons and symbols;MID;Prey red crystal;65;82;2;Blood,Crystal
A;Artifacts-Priest-FinalIcon;Icons and symbols;LEG;Priest artifact icon;86;86;2;Priest,Holy,Artifact
A;mythicplus-dragonflight-greatvault-collect;Icons and symbols;DF;Prismatic vault lock;390;344;2;Arcane,Gold
A;ProgLan-b-1;Icons and symbols;DF;Progenitor glyph 1;19;32;2;Runic,Progenitor
A;ProgLan-b-10;Icons and symbols;DF;Progenitor glyph 10;39;32;2;Runic,Progenitor
A;ProgLan-b-11;Icons and symbols;DF;Progenitor glyph 11;40;32;2;Runic,Progenitor
A;ProgLan-b-12;Icons and symbols;DF;Progenitor glyph 12;32;32;2;Runic,Progenitor
A;ProgLan-b-13;Icons and symbols;DF;Progenitor glyph 13;38;32;2;Runic,Progenitor
A;ProgLan-b-14;Icons and symbols;DF;Progenitor glyph 14;34;32;2;Runic,Progenitor
A;ProgLan-b-15;Icons and symbols;DF;Progenitor glyph 15;37;32;2;Runic,Progenitor
A;ProgLan-b-16;Icons and symbols;DF;Progenitor glyph 16;26;32;2;Runic,Progenitor
A;ProgLan-b-17;Icons and symbols;DF;Progenitor glyph 17;41;32;2;Runic,Progenitor
A;ProgLan-b-18;Icons and symbols;DF;Progenitor glyph 18;34;32;2;Runic,Progenitor
A;ProgLan-b-19;Icons and symbols;DF;Progenitor glyph 19;43;32;2;Runic,Progenitor
A;ProgLan-b-2;Icons and symbols;DF;Progenitor glyph 2;35;32;2;Runic,Progenitor
A;ProgLan-b-20;Icons and symbols;DF;Progenitor glyph 20;28;32;2;Runic,Progenitor
A;ProgLan-b-21;Icons and symbols;DF;Progenitor glyph 21;29;32;2;Runic,Progenitor
A;ProgLan-b-22;Icons and symbols;DF;Progenitor glyph 22;24;32;2;Runic,Progenitor
A;ProgLan-b-23;Icons and symbols;DF;Progenitor glyph 23;40;32;2;Runic,Progenitor
A;ProgLan-b-24;Icons and symbols;DF;Progenitor glyph 24;37;32;2;Runic,Progenitor
A;ProgLan-b-25;Icons and symbols;DF;Progenitor glyph 25;42;32;2;Runic,Progenitor
A;ProgLan-b-26;Icons and symbols;DF;Progenitor glyph 26;28;32;2;Runic,Progenitor
A;ProgLan-b-27;Icons and symbols;DF;Progenitor glyph 27;31;32;2;Runic,Progenitor
A;ProgLan-b-28;Icons and symbols;DF;Progenitor glyph 28;34;32;2;Runic,Progenitor
A;ProgLan-b-29;Icons and symbols;DF;Progenitor glyph 29;23;32;2;Runic,Progenitor
A;ProgLan-b-3;Icons and symbols;DF;Progenitor glyph 3;35;32;2;Runic,Progenitor
A;ProgLan-b-30;Icons and symbols;DF;Progenitor glyph 30;36;32;2;Runic,Progenitor
A;ProgLan-b-31;Icons and symbols;DF;Progenitor glyph 31;32;32;2;Runic,Progenitor
A;ProgLan-b-32;Icons and symbols;DF;Progenitor glyph 32;37;32;2;Runic,Progenitor
A;ProgLan-b-33;Icons and symbols;DF;Progenitor glyph 33;32;32;2;Runic,Progenitor
A;ProgLan-b-34;Icons and symbols;DF;Progenitor glyph 34;41;32;2;Runic,Progenitor
A;ProgLan-b-35;Icons and symbols;DF;Progenitor glyph 35;32;32;2;Runic,Progenitor
A;ProgLan-b-36;Icons and symbols;DF;Progenitor glyph 36;39;32;2;Runic,Progenitor
A;ProgLan-b-4;Icons and symbols;DF;Progenitor glyph 4;38;32;2;Runic,Progenitor
A;ProgLan-b-5;Icons and symbols;DF;Progenitor glyph 5;38;32;2;Runic,Progenitor
A;ProgLan-b-6;Icons and symbols;DF;Progenitor glyph 6;36;32;2;Runic,Progenitor
A;ProgLan-b-7;Icons and symbols;DF;Progenitor glyph 7;39;32;2;Runic,Progenitor
A;ProgLan-b-8;Icons and symbols;DF;Progenitor glyph 8;37;32;2;Runic,Progenitor
A;ProgLan-b-9;Icons and symbols;DF;Progenitor glyph 9;39;32;2;Runic,Progenitor
A;Soulbinds_Tree_Conduit_Icon_Protect;Icons and symbols;SL;Protect conduit icon;52;62;2;Arcane,Soulbind
T;6358218;Icons and symbols;MID;Purple bomb symbol;256;256;2;Shadow,Festive
T;7702711;Icons and symbols;MID;Purple brazier icon;256;256;2;Void,Arcane
T;1362761;Icons and symbols;LEG;Purple death knight rune 1;28;38;2;DeathKnight,Shadow,Runic;0.40625,0.51562,0.04297,0.19141
T;1362761;Icons and symbols;LEG;Purple death knight rune 2;36;32;2;DeathKnight,Shadow,Runic;0.78906,0.92969,0.66797,0.79297
T;1362761;Icons and symbols;LEG;Purple death knight rune 3;30;35;2;DeathKnight,Shadow,Runic;0.07812,0.19531,0.67578,0.8125
A;Mobile-MechanicIcon-Curse;Icons and symbols;WOD;Purple flame curse;128;128;2;Arcane,Shadow,Painted
A;majorfactions_icons_RitualSites512;Icons and symbols;MID;Purple rune emblem;128;128;2;Arcane
A;Darklink-active;Icons and symbols;LEG;Purple shadow claw;66;84;2;Shadow,Void
T;6358224;Icons and symbols;MID;Purple spiral symbol;256;256;2;Arcane
A;ui-hud-wowlabs-actionbar-levelnumber-default;Icons and symbols;TWW;Purple swirl orb;108;108;2;Void,Arcane
T;978574;Icons and symbols;WOD;Quartered shield;128;128;2;Neutral
A;UI-LFG-RoleIcon-RangedDPS;Icons and symbols;TWW;Ranged DPS icon;256;256;2;Fire
T;2023043;Icons and symbols;BFA;Ranked bronze sword;256;256;2;Earth
T;2023051;Icons and symbols;BFA;Ranked diamond shield;256;256;2;Frost,Arcane
T;2023053;Icons and symbols;BFA;Ranked elite shield;256;256;2;Arcane,Void
T;2023055;Icons and symbols;BFA;Ranked gladiator shield;256;256;2;Gold,Fire
T;2023047;Icons and symbols;BFA;Ranked gold sword;256;256;2;Gold
T;2023049;Icons and symbols;BFA;Ranked platinum sword;256;256;2;Frost
T;2023045;Icons and symbols;BFA;Ranked silver sword;256;256;2;Metal
A;UI-LFG-RoleIcon-Ready;Icons and symbols;TWW;Ready check icon;256;256;2;Nature
A;threatindicator-hot;Icons and symbols;MID;Red crystal;81;120;2;Fire,Crystal,Blood
A;majorfactions_icons_prey512;Icons and symbols;MID;Red crystal emblem;128;128;2;Crystal,Blood
A;UI-Expedition-HeaderOrb;Icons and symbols;DF;Red expedition orb;182;220;2;Blood,Arcane
T;3209590;Icons and symbols;BFA;Red eye of N'Zoth;512;512;2;Void,Blood
T;5161719;Icons and symbols;TWW;Red gem;128;128;2;Crystal,Blood
T;7508036;Icons and symbols;MID;Bright red heart;28;28;2;Festive,Blood;0.03125,0.46875,0.03125,0.46875
T;7508036;Icons and symbols;MID;Dark red heart;28;28;2;Festive,Blood;0.53125,0.96875,0.03125,0.46875
T;7508036;Icons and symbols;MID;Red heart;28;28;2;Festive,Blood;0.03125,0.46875,0.53125,0.96875
T;7508036;Icons and symbols;MID;Coral heart;28;28;2;Festive,Blood;0.53125,0.96875,0.53125,0.96875
A;plunderstorm-map-iconRed;Icons and symbols;MID;Red pirate skull;85;85;2;Plunderstorm,Blood
A;plunderstorm-map-iconRedSelected;Icons and symbols;MID;Red pirate skull;85;85;2;Plunderstorm,Blood
A;majorfactions_icons_root512;Icons and symbols;MID;Red root emblem;128;128;2;Fire,Blood
T;1065597;Icons and symbols;WOD;Red skull mark;128;128;2;Spooky,Blood
T;1244641;Icons and symbols;LEG;Red Un'Goro crystal;128;256;2;Crystal,Blood
A;majorfactions_icons_rocket512;Icons and symbols;TWW;Rocket emblem;512;512;2;Goblin,Fire
A;Artifacts-Rogue-FinalIcon;Icons and symbols;LEG;Rogue artifact icon;86;86;2;Rogue,Shadow,Artifact
A;classicon-rogue;Icons and symbols;BFA;Rogue class art icon;128;128;2;Rogue,Nature
T;1389446;Icons and symbols;LEG;Rogue dice glyph - compass;140;139;2;Rogue,Naval;0.04102,0.31445,0.05469,0.32617
T;1389446;Icons and symbols;LEG;Rogue dice glyph - crossed swords;129;130;2;Rogue,Naval;0.37695,0.62891,0.06836,0.32227
T;1389446;Icons and symbols;LEG;Rogue dice glyph - skull;115;98;2;Rogue,Naval;0.7168,0.94141,0.09766,0.28906
T;1389446;Icons and symbols;LEG;Rogue dice glyph - gold coins;127;131;2;Rogue,Naval;0.72461,0.97266,0.38672,0.64258
T;1389446;Icons and symbols;LEG;Rogue dice glyph - shark fin;142;106;2;Rogue,Naval;0.36719,0.64453,0.4043,0.61133
T;1389446;Icons and symbols;LEG;Rogue dice glyph - treasure chest;125;132;2;Rogue,Naval;0.39062,0.63477,0.69336,0.95117
T;1267003;Icons and symbols;LEG;Dice face - chest;130;129;2;Neutral;0.375,0.62891,0,0.25195
T;1267003;Icons and symbols;LEG;Dice face - mermaid;130;130;2;Neutral;0.375,0.62891,0.24805,0.50195
T;1267003;Icons and symbols;LEG;Dice face - sword;130;123;2;Neutral;0.375,0.62891,0.49805,0.73828
T;1267003;Icons and symbols;LEG;Dice face - kraken;113;123;2;Neutral;0,0.2207,0.37891,0.61914
T;1267003;Icons and symbols;LEG;Dice face - scroll;123;130;2;Neutral;0.125,0.36523,0.73438,0.98828
T;1267003;Icons and symbols;LEG;Dice face - anchor;130;130;2;Neutral;0.375,0.62891,0.73438,0.98828
T;1267003;Icons and symbols;LEG;Dice face - cannon;127;130;2;Neutral;0.62305,0.87109,0.73438,0.98828
T;7469905;Icons and symbols;MID;Rune banner sigil small;512;1024;2;Holy,Runic
T;7469958;Icons and symbols;MID;Rune banner sigil wrath;512;1024;2;Fire,Runic
A;plunderstorm-pvpqueue-catergory-icon;Icons and symbols;TWW;Sabers emblem teal;104;104;2;Plunderstorm,Naval
T;1016751;Icons and symbols;WOD;Seal rune outline;256;256;2;Holy
T;999727;Icons and symbols;WOD;Sha cloud swirl 1;58;59;2;Eastern,Smoke;0.01562,0.46875,0.01562,0.47656
T;999727;Icons and symbols;WOD;Sha cloud swirl 2;59;60;2;Eastern,Smoke;0.51562,0.97656,0.02344,0.49219
T;999727;Icons and symbols;WOD;Sha cloud swirl 3;60;57;2;Eastern,Smoke;0.01562,0.48438,0.53906,0.98438
T;999727;Icons and symbols;WOD;Sha cloud swirl 4;58;57;2;Eastern,Smoke;0.53125,0.98438,0.53125,0.97656
T;1397436;Glows and sparks;LEG;Shadow glyph streak;42;25;3;Shadow,Artifact;0.10156,0.42969,0.01562,0.21094
A;Artifacts-PriestShadow-FinalIcon;Icons and symbols;LEG;Shadow Priest artifact icon;86;86;2;Priest,Shadow,Void,Artifact
T;948192;Icons and symbols;WOD;Shadowmoon rune 1;105;113;2;Shadow,Orc,Runic;0.05078,0.46094,0.02344,0.46484
T;948192;Icons and symbols;WOD;Shadowmoon rune 2;78;104;2;Shadow,Orc,Runic;0.58984,0.89453,0.04688,0.45312
T;948192;Icons and symbols;WOD;Shadowmoon rune 3;79;104;2;Shadow,Orc,Runic;0.09375,0.40234,0.53906,0.94531
A;Artifacts-Shaman-FinalIcon;Icons and symbols;LEG;Shaman artifact icon;86;86;2;Shaman,Water,Earth,Artifact
T;1503316;Icons and symbols;LEG;Sigil of chains glyph;256;256;2;Fel,Gold
T;1503343;Icons and symbols;LEG;Silence glyph;1024;1024;2;Frost
T;1503344;Icons and symbols;LEG;Silence glyph white;256;256;2;Neutral
A;challenges-medal-silver;Icons and symbols;TWW;Silver axe medal;220;220;2;Metal
T;2981993;Icons and symbols;BFA;Silver crest emblem;256;256;2;Frost,Metal
A;nameplates-icon-elite-silver;Icons and symbols;LEG;Silver elite dragon;80;80;2;Dragon,Metal
A;greatVault-dis-start;Icons and symbols;TWW;Silver keyhole octagon;129;129;2;Metal
T;6358220;Icons and symbols;MID;Sketched skull;256;256;2;Spooky
A;Adventures-EndCombat-Fail;Icons and symbols;WOD;Skull and crossed blades;181;153;2;Spooky,Shadow
T;984566;Icons and symbols;WOD;Skull (still);72;84;2;Spooky;0.77344,0.91406,0.0332,0.19727
A;majorfactions_icons_sky512;Icons and symbols;MID;Sky orb emblem;128;128;2;Arcane,Metal
T;1503319;Icons and symbols;LEG;Small sigil of chains;512;512;2;Gold,Fel
T;5607399;Icons and symbols;TWW;Snowflake star;512;512;2;Frost
A;DruidEclipse-SolarSun;Icons and symbols;WOD;Solar sun;43;45;2;Celestial,Druid,Holy
T;1360272;Icons and symbols;LEG;Spittle drop;64;64;2;Blood,Fire
A;heartofazeroth-slot-major-background;Icons and symbols;BFA;Starry orb socket;142;106;2;Azerite,Celestial
A;majorfactions_icons_storm512;Icons and symbols;TWW;Storm hammer emblem;512;512;2;Earthen,Gold
A;ui-storm-headerorb;Icons and symbols;SL;Storm orb;182;220;2;Storm,Arcane
T;5456652;Icons and symbols;TWW;Summer sigil;512;512;2;Holy
T;6941321;Icons and symbols;MID;Surrender to hunt sigil;512;512;2;Shadow
T;6941319;Icons and symbols;MID;Surrender to victory sigil;512;512;2;Fire
T;6941314;Icons and symbols;MID;Surrender to war sigil;512;512;2;Nature
T;1016760;Icons and symbols;WOD;Sword outline;128;128;2;Holy
A;UI-LFG-RoleIcon-Tank;Icons and symbols;TWW;Tank role icon;256;256;2;Metal,Arcane
A;raceicon128-tauren-female;Icons and symbols;BFA;Tauren female portrait;128;128;2;Tauren
A;raceicon128-tauren-male;Icons and symbols;BFA;Tauren male portrait;128;128;2;Tauren
T;774561;Icons and symbols;WOD;Toon cloud swirl;64;64;2;Neutral,Smoke
A;jailerstower-wayfinder-tierbackground-twistingcorridors;Icons and symbols;SL;Torghast corridors emblem;91;91;2;Maw
A;talenttree-torghast-logo;Icons and symbols;SL;Torghast logo;61;61;2;Torghast
A;poi-torghast;Icons and symbols;SL;Torghast skull;58;62;2;Maw,Spooky
A;Mobile-TreasureIcon;Icons and symbols;WOD;Treasure badge;128;128;2;Gold,Painted
A;raceicon128-troll-female;Icons and symbols;BFA;Troll female portrait;128;128;2;Troll
A;raceicon128-troll-male;Icons and symbols;BFA;Troll male portrait;128;128;2;Troll
A;MajorFactions_Icons_Tuskarr512;Icons and symbols;DF;Tuskarr emblem;512;512;2;Water,Tribal
A;raceicon128-undead-female;Icons and symbols;BFA;Undead female portrait;128;128;2;Undead
A;raceicon128-undead-male;Icons and symbols;BFA;Undead male portrait;128;128;2;Undead
A;DK-Unholy-Rune-Ready;Icons and symbols;LEG;Unholy rune;32;32;2;DeathKnight,Plague
A;Soulbinds_Tree_Conduit_Icon_Utility;Icons and symbols;SL;Utility conduit icon;52;62;2;Arcane,Soulbind
A;MajorFactions_Icons_Valdrakken512;Icons and symbols;DF;Valdrakken emblem;512;512;2;Dragonflight,Gold
A;UI-Valdrakken-HeaderOrb;Icons and symbols;DF;Valdrakken orb;182;220;2;Dragon,Arcane
A;AnimaChannel-Bar-Venthyr-Gem;Icons and symbols;SL;Venthyr anima gem;24;24;2;Venthyr
A;VenthyrAssaults-64x64;Icons and symbols;SL;Venthyr assault emblem;64;64;2;Venthyr,Fire
A;animachannel-icon-venthyr-map;Icons and symbols;SL;Venthyr map sigil;32;32;2;Venthyr
A;SanctumUpgrades-Venthyr-32x32;Icons and symbols;SL;Venthyr sanctum sigil;32;32;2;Venthyr
A;CovenantChoice-Offering-Sigil-Venthyr;Icons and symbols;SL;Venthyr sigil;63;86;2;Venthyr
A;CovenantChoice-Panel-Sigil-Venthyr;Icons and symbols;SL;Venthyr sigil;73;96;2;Venthyr
T;1664883;Icons and symbols;BFA;Violet music note - beamed notes;46;56;2;Festive,Arcane;0.05469,0.41406,0.02344,0.46094
T;1664883;Icons and symbols;BFA;Violet music note - eighth note;37;48;2;Festive,Arcane;0.60938,0.89844,0.07812,0.45312
T;1664883;Icons and symbols;BFA;Violet music note - treble clef;37;54;2;Festive,Arcane;0.57812,0.86719,0.51562,0.9375
T;1664883;Icons and symbols;BFA;Violet music note - eighth note tall;32;50;2;Festive,Arcane;0.14062,0.39062,0.55469,0.94531
T;2831350;Icons and symbols;BFA;Void eye;128;128;2;Void,Fire
T;6692909;Icons and symbols;MID;Void eye;128;128;2;Void,Arcane
A;raceicon128-voidelf-female;Icons and symbols;BFA;Voidelf female portrait;128;128;2;VoidElf
A;raceicon128-voidelf-male;Icons and symbols;BFA;Voidelf male portrait;128;128;2;VoidElf
A;raceicon128-vulpera-female;Icons and symbols;BFA;Vulpera female portrait;128;128;2;Vulpera
A;raceicon128-vulpera-male;Icons and symbols;BFA;Vulpera male portrait;128;128;2;Vulpera
T;2062934;Icons and symbols;BFA;Warfront Alliance icon;128;128;2;Alliance
T;2062936;Icons and symbols;BFA;Warfront Alliance icon;128;128;2;Alliance
T;2062938;Icons and symbols;BFA;Warfront Alliance icon;128;128;2;Alliance
T;2062959;Icons and symbols;BFA;Warfront Alliance icon;128;128;2;Alliance
T;2062963;Icons and symbols;BFA;Warfront Alliance icon;128;128;2;Alliance
T;2062965;Icons and symbols;BFA;Warfront Alliance icon;128;128;2;Alliance
T;2062967;Icons and symbols;BFA;Warfront Alliance icon;128;128;2;Alliance
T;2063638;Icons and symbols;BFA;Warfront Alliance icon;128;128;2;Alliance
T;1907782;Icons and symbols;BFA;Warfront Horde icon;128;128;2;Horde
T;1907784;Icons and symbols;BFA;Warfront Horde icon;128;128;2;Horde
T;1907786;Icons and symbols;BFA;Warfront Horde icon;128;128;2;Horde
T;1907788;Icons and symbols;BFA;Warfront Horde icon;128;128;2;Horde
T;1907790;Icons and symbols;BFA;Warfront Horde icon;128;128;2;Horde
T;1907792;Icons and symbols;BFA;Warfront Horde icon;128;128;2;Horde
T;1907794;Icons and symbols;BFA;Warfront Horde icon;128;128;2;Horde
T;1907796;Icons and symbols;BFA;Warfront Horde icon;128;128;2;Horde
A;Artifacts-Warlock-FinalIcon;Icons and symbols;LEG;Warlock artifact icon;86;86;2;Warlock,Fel,Shadow,Artifact
A;classicon-warlock;Icons and symbols;BFA;Warlock class art icon;128;128;2;Warlock,Fel
A;Artifacts-Warrior-FinalIcon;Icons and symbols;LEG;Warrior artifact icon;86;86;2;Warrior,Earth,Artifact
A;classicon-warrior;Icons and symbols;BFA;Warrior class art icon;128;128;2;Warrior
A;ClassTrial-Warrior-Ring;Icons and symbols;LEG;Warrior trial ring;188;188;2;Warrior,Metal
A;ElementalStorm-Boss-Water;Icons and symbols;LEG;Water storm skull;128;128;2;Frost,Water
A;majorfactions_icons_web512;Icons and symbols;TWW;Web emblem;512;512;2;Nerubian,Void
A;ui-web-headerorb;Icons and symbols;SL;Web orb;182;220;2;Blood,Nerubian
T;1715231;Icons and symbols;BFA;White music note - beamed notes;45;56;3;Festive,Neutral;0.0625,0.41406,0.02344,0.46094
T;1715231;Icons and symbols;BFA;White music note - eighth note;37;47;3;Festive,Neutral;0.60938,0.89844,0.08594,0.45312
T;1715231;Icons and symbols;BFA;White music note - treble clef;37;53;3;Festive,Neutral;0.57812,0.86719,0.51562,0.92969
T;1715231;Icons and symbols;BFA;White music note - eighth note tall;31;50;3;Festive,Neutral;0.14062,0.38281,0.55469,0.94531
T;4627523;Icons and symbols;DF;White rune glyph;512;512;2;Neutral
T;7477715;Icons and symbols;MID;Winged spirit silhouette;1024;1024;2;Holy,Angelic,Celestial
A;raceicon128-worgen-female;Icons and symbols;BFA;Worgen female portrait;128;128;2;Worgen
A;raceicon128-worgen-male;Icons and symbols;BFA;Worgen male portrait;128;128;2;Worgen
A;raceicon128-zandalari-female;Icons and symbols;BFA;Zandalari female portrait;128;128;2;Zandalari
A;raceicon128-zandalari-male;Icons and symbols;BFA;Zandalari male portrait;128;128;2;Zandalari
A;majorfactions_icons_zuljarra512;Icons and symbols;MID;Zul'jarra emblem;128;128;2;Troll,Tribal
A;UI-EventPoi-abundancebountiful-2x;Icons and symbols;TWW;Abundance glyph;64;64;3;Gold
A;ElementalStorm-Lesser-Air;Icons and symbols;LEG;Air storm mark;64;64;3;Storm
A;ShipMissionIcon-Legendary-Map;Icons and symbols;WOD;Alert shield;64;64;3;Neutral
A;poi-alliance;Icons and symbols;LEG;Alliance crest pin;32;32;3;Alliance
A;TaxiNode_Continent_Alliance;Icons and symbols;LEG;Alliance flight node;64;64;3;Alliance
A;GarrMission_ClassIcon-Alliance;Icons and symbols;WOD;Alliance icon;55;49;3;Alliance
A;bfa-landingbutton-alliance-down;Icons and symbols;BFA;Alliance shield small;46;51;3;Alliance
A;ShipMissionIcon-SiegeA-Map;Icons and symbols;WOD;Alliance siege marker;64;64;3;Alliance
A;LegionMissionIcon-ZoneSupportAlliance-MapBadge;Icons and symbols;LEG;Alliance zone badge;34;34;3;Alliance
A;UF-RogueCP-BG-Anima;Icons and symbols;SL;Anima combo point;40;40;3;Rogue,Covenant
A;UF-RogueCP-BG-Anima-Dis;Icons and symbols;SL;Anima combo point off;40;40;3;Rogue,Covenant
A;AnimaChannel-Icon-Device;Icons and symbols;SL;Anima device icon;52;53;3;Neutral
A;animadiversion-icon;Icons and symbols;SL;Anima diversion icon;32;32;3;Shadowlands
A;jailerstower-animapowerlist-defense;Icons and symbols;SL;Anima power defense icon;21;18;3;Maw
A;jailerstower-animapowerlist-offense;Icons and symbols;SL;Anima power offense icon;22;20;3;Maw
A;jailerstower-animapowerlist-rank;Icons and symbols;SL;Anima power rank icon;23;23;3;Maw
A;jailerstower-animapowerlist-utility;Icons and symbols;SL;Anima power utility icon;19;23;3;Maw
A;TeleportationNetwork-Ardenweald-32x32;Icons and symbols;SL;Ardenweald teleport sigil;32;32;3;NightFae
A;FlightMaster_Argus-TaxiNode_Neutral;Icons and symbols;LEG;Argus gold node;42;36;3;Lightforged,Holy
A;GarrMission_ClassIcon-ArgussianReach;Icons and symbols;LEG;ArgussianReach icon;55;49;3;Fel
T;1579533;Icons and symbols;LEG;Armament upgrade icon;64;64;3;Artifact,ClassHall
T;1579534;Icons and symbols;LEG;Armament upgrade icon;64;64;3;Artifact,ClassHall
T;1579535;Icons and symbols;LEG;Armament upgrade icon;64;64;3;Artifact,ClassHall
T;1579536;Icons and symbols;LEG;Armament upgrade icon;64;64;3;Artifact,ClassHall
A;GarrMission_ClassIcon-ArmyoftheLight;Icons and symbols;WOD;ArmyoftheLight icon;55;49;3;Holy
A;QuestArtifact;Icons and symbols;LEG;Artifact quest marker;32;32;3;Legion
A;ArtifactQuest;Icons and symbols;LEG;Artifact quest orb;32;32;3;Legion,Arcane
A;QuestArtifactTurnin;Icons and symbols;LEG;Artifact quest turn in;32;32;3;Legion
A;AzeriteArmor-CharacterInfo-Border;Icons and symbols;BFA;Azerite armor badge;57;46;3;Azerite,Gold
A;AzeriteReady;Icons and symbols;BFA;Azerite crystal shard;32;32;3;Azerite,Crystal
A;Azerite-Center-TraitPlug-Rune1;Icons and symbols;BFA;Azerite rune plug;89;89;3;Titan,Earth
A;Azerite-Center-TraitBG;Icons and symbols;BFA;Azerite trait disc;89;89;3;Azerite
A;azsharawards-state1-zone1-cap;Icons and symbols;BFA;Azshara ward rune;60;59;3;Naga
A;FlightMaster_Bastion-Taxi_Frame_Yellow;Icons and symbols;SL;Bastion gold hex node;38;38;3;Kyrian
A;TeleportationNetwork-32x32;Icons and symbols;LEG;Bastion teleport sigil;32;32;3;Kyrian
A;icons_64x64_bleed;Icons and symbols;MID;Bleed drop;64;64;3;Blood
A;tournamentarena-flag-large-blue;Icons and symbols;BFA;Blue flag;128;64;3;Alliance
A;talents-search-notonactionbar;Icons and symbols;DF;Blue glowing gauntlet;126;126;3;Arcane
A;ShipMission_ShipFollower-Lock-Rare;Icons and symbols;WOD;Blue lock;48;61;3;Neutral
A;icons_16x16_magic;Icons and symbols;MID;Blue magic swirl;32;32;3;Arcane
A;dragonriding_vigor_fillfull;Icons and symbols;DF;Blue orb;72;72;3;Frost
A;heartofazeroth-slot-minor-unactivated-rune;Icons and symbols;BFA;Blue titan glyph;92;98;3;Titan,Frost
A;QuestBonusObjective;Icons and symbols;LEG;Bonus objective star;64;64;3;Gold
A;bountiful-icon;Icons and symbols;TWW;Bountiful coin;61;61;3;Gold
A;warfront_asset_horde_elemental_spirit;Icons and symbols;BFA;Bristling power icon;64;64;3;Fire
T;5225875;Icons and symbols;LEG;Broken Isles cup;128;128;3;Fel
A;warfront_asset_horde_call_of_the_storm;Icons and symbols;BFA;Call of the storm icon;64;64;3;Storm
A;CampCollection-icon-camp;Icons and symbols;MID;Camp tent icon;62;62;3;Neutral
A;UI-CastingBar-Shield;Icons and symbols;DF;Cast shield;54;64;3;Neutral
A;Soulbinds_Collection_Charge_Active;Icons and symbols;SL;Charge gem active;52;52;3;Soulbind,Crystal
A;Soulbinds_Collection_Charge_Inactive;Icons and symbols;SL;Charge gem inactive;52;52;3;Soulbind
A;unitframeicon-chromietime;Icons and symbols;SL;Chromie hourglass;58;62;3;Bronze
A;ClassHall-CombatIcon-Desaturated;Icons and symbols;LEG;Class hall mission icon;64;64;3;ClassHall
A;ClassHall-LegendaryIcon-Desaturated;Icons and symbols;LEG;Class hall mission icon;64;64;3;ClassHall
A;ClassHall-QuestIcon-Desaturated;Icons and symbols;LEG;Class hall mission icon;64;64;3;ClassHall
A;ClassHall-TreasureIcon-Desaturated;Icons and symbols;LEG;Class hall mission icon;64;64;3;ClassHall
A;ferocity-icon-small;Icons and symbols;TWW;Claw marks;50;50;3;Blood
A;ClassHall-BonusIcon-Desaturated;Icons and symbols;LEG;Compass bonus icon;64;64;3;ClassHall,Metal
T;1140616;Icons and symbols;LEG;Conquest currency;64;64;3;Gold
A;Nzoth-inventory-icon;Icons and symbols;BFA;Corrupted eye corner;64;64;3;Void
A;islands-queue-difficultyselector-4;Icons and symbols;BFA;Crossed blades badge;60;60;3;Naval,Gold
A;ShipMissionIcon-Combat-Map;Icons and symbols;WOD;Crossed gold swords;64;64;3;Gold
A;pvptalents-warmode-swords;Icons and symbols;WOD;Crossed gold swords;46;43;3;Gold,PvP
A;Mobile-MechanicIcon-Powerful;Icons and symbols;WOD;Crossed swords;128;128;3;Painted
A;ui-eventpoi-pvp-banner-2x;Icons and symbols;MID;Crossed swords;64;64;3;Metal
A;ScenariosIcon;Icons and symbols;WOD;Crossed swords banner;48;47;3;PvP,Fire
A;icons_64x64_curse;Icons and symbols;MID;Curse mark;64;64;3;Shadow
T;2058582;Icons and symbols;BFA;Dark Iron dwarf portrait;64;64;3;DarkIron,Fire
T;2058584;Icons and symbols;BFA;Dark Iron dwarf portrait;64;64;3;DarkIron,Fire
A;greatVault-centerPlate-dis;Icons and symbols;MID;Dark keyhole plate;74;77;3;Metal
A;icons_64x64_deadly;Icons and symbols;MID;Deadly skull;64;64;3;Spooky,Blood
A;GarrMission_ClassIcon-DeathKnight-Blood;Icons and symbols;WOD;Death Knight Blood icon;55;49;3;DeathKnight,Blood
A;GarrMission_ClassIcon-DeathKnight-Frost;Icons and symbols;WOD;Death Knight Frost icon;55;49;3;DeathKnight,Frost
A;map-icon-deathknightclasshall;Icons and symbols;LEG;Death Knight hall map icon;64;64;3;DeathKnight,ClassHall
A;GarrMission_ClassIcon-DeathKnight;Icons and symbols;WOD;Death Knight icon;55;49;3;DeathKnight
A;ClassOverlay-Rune;Icons and symbols;LEG;Death knight rune pip;25;28;3;DeathKnight,Frost
A;GarrMission_ClassIcon-DeathKnight-Unholy;Icons and symbols;WOD;Death Knight Unholy icon;55;49;3;DeathKnight,Undead
A;delves-bountiful;Icons and symbols;TWW;Delve door icon;64;64;3;Fire,Stone
A;GarrMission_ClassIcon-DemonHunter-Havoc;Icons and symbols;WOD;Demon Hunter Havoc icon;55;49;3;DemonHunter,Fel
A;GarrMission_ClassIcon-DemonHunter-Outcast;Icons and symbols;WOD;Demon Hunter Outcast icon;55;49;3;DemonHunter,Fel
A;GarrMission_ClassIcon-DemonHunter-Vengeance;Icons and symbols;WOD;Demon Hunter Vengeance icon;55;49;3;DemonHunter,Fel
A;DemonShip;Icons and symbols;LEG;Demon ship;31;56;3;Fel
A;icons_64x64_disease;Icons and symbols;MID;Disease skull;64;64;3;Nature,Spooky
T;5174649;Icons and symbols;TWW;Dracthyr portrait;64;64;3;Dracthyr,Dragon
T;1030617;Icons and symbols;WOD;Draenor orc crest small;128;128;3;Horde,Metal
A;auctionhouse-itemicon-empty;Icons and symbols;SL;Dragon emblem slot;100;100;3;Dragon
A;GarrMission_ClassIcon-Druid-Balance;Icons and symbols;WOD;Druid Balance icon;55;49;3;Druid,Celestial
A;GarrMission_ClassIcon-Druid-Feral;Icons and symbols;WOD;Druid Feral icon;55;49;3;Druid,Nature
A;GarrMission_ClassIcon-Druid-Guardian;Icons and symbols;WOD;Druid Guardian icon;55;49;3;Druid
A;GarrMission_ClassIcon-Druid;Icons and symbols;WOD;Druid icon;55;49;3;Druid
A;GarrMission_ClassIcon-Druid-Restoration;Icons and symbols;WOD;Druid Restoration icon;55;49;3;Druid,Nature
A;DungeonSkull;Icons and symbols;LEG;Dungeon skull;32;32;3;Spooky,Undead
A;squad_size_duos;Icons and symbols;TWW;Duo icon;64;64;3;Neutral
A;ElementalStorm-Lesser-Earth;Icons and symbols;LEG;Earth storm mark;64;64;3;Earth
A;VignetteKillElite;Icons and symbols;LEG;Elite star vignette;64;64;3;Dragon
A;SpecDial_Pip_Empty;Icons and symbols;DF;Empty pip;38;60;3;Titan
A;Warlock-Bar-EmptyShards;Icons and symbols;LEG;Empty soul shards;133;29;3;Warlock,Shadow
A;icons_64x64_enrage;Icons and symbols;MID;Enrage mask;64;64;3;Blood
A;DemonInvasion4;Icons and symbols;LEG;Fel invasion icon;32;32;3;Fel
A;charactercreate-warlockpet-felhunter;Icons and symbols;BFA;Felhunter portrait;64;64;3;Warlock,Fel
A;warfront_asset_horde_demolisher;Icons and symbols;BFA;Fire boulder icon;64;64;3;Fire
A;dreamsurge_fire-portal-icon;Icons and symbols;LEG;Fire portal icon;64;64;3;Fire
A;ElementalStorm-Lesser-Fire;Icons and symbols;LEG;Fire storm mark;64;64;3;Fire
A;ui-flame-headerorb;Icons and symbols;SL;Flame header orb;182;220;3;Earth
A;Fyrakk-Head-Icon;Icons and symbols;LEG;Fyrakk head;80;80;3;Fire,Dragon,Shadow
T;4696956;Icons and symbols;DF;Gem pip (still);52;74;3;Profession,Arcane,Crystal;0.0542,0.07959,0.49902,0.53516
A;jailerstower-skull-3;Icons and symbols;SL;Ghostly blue skull;36;44;3;Maw,Spooky
A;GarrMission-NeutralChest;Icons and symbols;LEG;Gilded chest;209;155;3;Gold
A;completiondialog-twwpact-pact-icon;Icons and symbols;MID;Glowing blue alert;82;82;3;Arcane
A;majorfactions_icons_stars512;Icons and symbols;TWW;Goblin emblem;512;512;3;Goblin
A;glues-characterSelect-icon-faction-alliance-selected;Icons and symbols;TWW;Gold Alliance lion;43;56;3;Alliance,Gold
A;category-icons_large-lights_active;Icons and symbols;MID;Gold brazier medallion;64;64;3;Fire,Gold
A;category-icons_lighting_active;Icons and symbols;MID;Gold candelabra medallion;64;64;3;Spooky,Gold
A;common-icon-checkmark-yellow;Icons and symbols;SL;Gold check;256;256;3;Gold
A;Coin-Gold;Icons and symbols;BFA;Gold coin;20;20;3;Gold
T;918928;Icons and symbols;WOD;Gold coin flip 1;65;128;3;Gold;0,0.50781,0,1
T;918928;Icons and symbols;WOD;Gold coin flip 2;64;128;3;Gold;0.5,1,0,1
A;plunderstorm-icon-plunderCoins;Icons and symbols;TWW;Gold coins;65;65;3;Gold
A;plunderstorm-icon-plunderCoins-big;Icons and symbols;TWW;Gold coins;70;70;3;Gold
A;GO-icon-Lead-Applied;Icons and symbols;TWW;Gold crown;40;40;3;Holy,Gold
A;plunderstorm-glues-icon-leader;Icons and symbols;TWW;Gold crown;64;64;3;Gold
A;category-icons_featured_active;Icons and symbols;MID;Gold crown medallion;64;64;3;Gold
A;dragonriding-barbershop-icon-category-headselected;Icons and symbols;DF;Gold dragon skull medallion;156;158;3;Dragon,Gold
A;keyflameon-32x32;Icons and symbols;LEG;Gold flame crystal;32;32;3;Holy,Crystal
A;talents-search-notonactionbarhidden;Icons and symbols;DF;Gold glowing gauntlet;126;126;3;Gold
A;glues-characterSelect-icon-faction-horde-selected;Icons and symbols;TWW;Gold Horde emblem;43;56;3;Horde,Gold
A;category-icons_mounts_active;Icons and symbols;MID;Gold horseshoe medallion;64;64;3;Gold
A;category-icons_ambient-light_active;Icons and symbols;MID;Gold moon and star medallion;64;64;3;Celestial,Gold
A;category-icons_pets_active;Icons and symbols;MID;Gold paw medallion;64;64;3;Nature,Gold
A;Professions-ChatIcon-Quality-12-Tier2;Icons and symbols;MID;Gold pentagon gem;34;34;3;Gold,Holy
A;plunderstorm-nameplates-icon-2;Icons and symbols;TWW;Gold player marker;76;76;3;Gold
A;honorsystem-icon-prestige-1;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;honorsystem-icon-prestige-10;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;honorsystem-icon-prestige-11;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;honorsystem-icon-prestige-2;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;honorsystem-icon-prestige-3;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;honorsystem-icon-prestige-4;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;honorsystem-icon-prestige-5;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;honorsystem-icon-prestige-6;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;honorsystem-icon-prestige-7;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;honorsystem-icon-prestige-8;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;honorsystem-icon-prestige-9;Icons and symbols;LEG;Gold prestige emblem;128;128;3;Gold,PvP
A;UI-LFG-PendingMark;Icons and symbols;TWW;Gold question mark;200;200;3;Gold
T;5371028;Icons and symbols;TWW;Gold scarab icon;64;64;3;Gold,Titan
A;plunderstorm-map-iconYellow;Icons and symbols;MID;Gold skull and bones;85;85;3;Plunderstorm,Gold
A;plunderstorm-map-iconYellow-hover;Icons and symbols;MID;Gold skull and bones;85;85;3;Plunderstorm,Gold
A;plunderstorm-map-iconYellowSelected;Icons and symbols;MID;Gold skull and bones;85;85;3;Plunderstorm,Gold
A;category-icons_vines_active;Icons and symbols;MID;Gold sprout medallion;64;64;3;Nature,Gold
A;auctionhouse-icon-favorite;Icons and symbols;SL;Gold star;40;36;3;Holy
A;Bonus-Objective-Star;Icons and symbols;LEG;Gold star burst badge;32;32;3;Holy,Gold
A;category-icons_wall-lights_active;Icons and symbols;MID;Gold torch medallion;64;64;3;Fire,Gold
A;category-icons_large-foliage_active;Icons and symbols;MID;Gold tree medallion;64;64;3;Nature,Gold
A;azsharawards-state2-zone1-cap;Icons and symbols;BFA;Gold ward rune;60;59;3;Naga,Gold
A;Taxi_Frame_Yellow;Icons and symbols;LEG;Gold winged boot;74;74;3;Gold
A;common-icon-checkmark;Icons and symbols;SL;Green check;256;256;3;Nature
A;orderhalltalents-done-checkmark;Icons and symbols;LEG;Green check;40;35;3;Nature
A;UI-LFG-ReadyMark;Icons and symbols;TWW;Green check mark;200;200;3;Nature
A;groupfinder-eye-single;Icons and symbols;DF;Green dragon eye;44;44;3;Fel,Dragon
A;warfront_asset_alliance_elemental_spirit;Icons and symbols;BFA;Green elemental spirit icon;64;64;3;Nature,Elemental
A;Ping_Wheel_Icon_Assist;Icons and symbols;TWW;Green flag;76;76;3;Nature
A;heartofazeroth-node-on;Icons and symbols;BFA;Green gem diamond node;38;48;3;Azerite,Nature
T;4872270;Icons and symbols;DF;Green gem pip (still);52;74;3;Profession,Nature,Crystal;0.0542,0.07959,0.49902,0.53516
A;Professions_Specialization_Lock_Glow;Icons and symbols;DF;Green glowing lock;64;80;3;Nature
A;FlightMaster_ProgenitorObelisk-Taxi_Frame_Green;Icons and symbols;DF;Green obelisk crystal;40;40;3;Progenitor
A;Mobile-Pets;Icons and symbols;WOD;Green paw;128;128;3;Nature,Painted
A;Raid;Icons and symbols;LEG;Green raid swirl;50;50;3;Nature
A;plunderstorm-map-iconGreen;Icons and symbols;MID;Green skull;85;85;3;Plunderstorm,Nature
A;plunderstorm-map-iconGreen-pressed;Icons and symbols;MID;Green skull;85;85;3;Plunderstorm,Nature
A;plunderstorm-map-iconGreenSelected;Icons and symbols;MID;Green skull;85;85;3;Plunderstorm,Nature
A;Taxi_Frame_Green;Icons and symbols;LEG;Green winged boot;74;74;3;Nature
A;SpellIcon-256x256-RepairAllGuild;Icons and symbols;TWW;Guild repair anvil;72;72;3;Profession,Horde
T;8198477;Icons and symbols;MID;Heart outline;256;256;3;Holy,Neutral
T;1860091;Icons and symbols;BFA;Highmountain tauren portrait;64;64;3;Tauren,Nature
T;1860095;Icons and symbols;BFA;Highmountain tauren portrait;64;64;3;Tauren,Nature
T;1140617;Icons and symbols;LEG;Honor currency;64;64;3;Metal
A;poi-horde;Icons and symbols;LEG;Horde crest pin;32;32;3;Horde
A;bfa-landingbutton-horde-down;Icons and symbols;BFA;Horde diamond small;45;51;3;Horde
A;TaxiNode_Continent_Horde;Icons and symbols;LEG;Horde flight node;64;64;3;Horde
A;GarrMission_ClassIcon-Horde;Icons and symbols;WOD;Horde icon;55;49;3;Horde
A;warfront_asset_horde_shaman;Icons and symbols;BFA;Horde shaman wolf icon;64;64;3;Shaman,Horde
A;ShipMissionIcon-SiegeH-Map;Icons and symbols;WOD;Horde siege banner;64;64;3;Horde
A;LegionMissionIcon-ZoneSupportHorde-MapBadge;Icons and symbols;LEG;Horde zone badge;34;34;3;Horde
A;UI-EventPoi-horrificvision;Icons and symbols;TWW;Horrific vision eye;32;32;3;OldGod,Void
A;Mobile-MechanicIcon-Slowing;Icons and symbols;WOD;Hourglass;128;128;3;Painted
A;GarrMission_ClassIcon-Hunter-BeastMastery;Icons and symbols;WOD;Hunter BeastMastery icon;55;49;3;Hunter
A;GarrMission_ClassIcon-Hunter;Icons and symbols;WOD;Hunter icon;55;49;3;Hunter
A;GarrMission_ClassIcon-Hunter-Marksmanship;Icons and symbols;WOD;Hunter Marksmanship icon;55;49;3;Hunter
A;GarrMission_ClassIcon-Hunter-Survival;Icons and symbols;WOD;Hunter Survival icon;55;49;3;Hunter
T;1501206;Icons and symbols;LEG;Ice shard;64;64;3;Frost
A;charactercreate-warlockpet-imp;Icons and symbols;BFA;Imp portrait;64;64;3;Warlock,Fel
A;Vehicle-Mogu;Icons and symbols;LEG;Jade mogu head;32;32;3;Pandaren,Titan
A;GarrMission_ClassIcon-Karazhan;Icons and symbols;WOD;Karazhan icon;55;49;3;Arcane
A;ChallengeMode-Chest;Icons and symbols;WOD;Keystone chest;175;130;3;Gold
T;2829670;Icons and symbols;BFA;Kul Tiran portrait;64;64;3;Human,Naval
T;2829672;Icons and symbols;BFA;Kul Tiran portrait;64;64;3;Human,Naval
A;AnimaChannel-Icon-Kyrian-Normal;Icons and symbols;SL;Kyrian anima icon;37;45;3;Kyrian
A;AnimaChannel-Icon-Kyrian-Ready;Icons and symbols;SL;Kyrian anima icon;37;45;3;Kyrian
A;AnimaChannel-Icon-Kyrian-Reinforce;Icons and symbols;SL;Kyrian anima icon;37;45;3;Kyrian
A;AnimaChannel-Icon-Kyrian-Select;Icons and symbols;SL;Kyrian anima icon;37;45;3;Kyrian
A;KyrianAssaultsQuest-32x32;Icons and symbols;SL;Kyrian assault quest icon;32;32;3;Kyrian
A;CovenantChoice-Offering-Portrait-Kyrian-Kleia;Icons and symbols;SL;Kyrian leader portrait;90;114;3;Kyrian
A;CovenantChoice-Offering-Portrait-Kyrian-Mikanikos;Icons and symbols;SL;Kyrian leader portrait;90;114;3;Kyrian
A;CovenantChoice-Offering-Portrait-Kyrian-Pelagos;Icons and symbols;SL;Kyrian leader portrait;90;114;3;Kyrian
A;LegionfallMapBanner;Icons and symbols;LEG;Legionfall shield;64;64;3;Fel,Legion
T;1860092;Icons and symbols;BFA;Lightforged portrait;64;64;3;Draenei,Holy
T;1860096;Icons and symbols;BFA;Lightforged portrait;64;64;3;Draenei,Holy
A;Soulbinds_Portrait_Lock;Icons and symbols;SL;Lock;63;76;3;Soulbind
T;2058583;Icons and symbols;BFA;Mag'har orc portrait;64;64;3;Orc,Horde
T;2058585;Icons and symbols;BFA;Mag'har orc portrait;64;64;3;Orc,Horde
A;GarrMission_ClassIcon-Mage-Arcane;Icons and symbols;WOD;Mage Arcane icon;55;49;3;Mage,Arcane
A;GarrMission_ClassIcon-Mage-Fire;Icons and symbols;WOD;Mage Fire icon;55;49;3;Mage,Fire
A;GarrMission_ClassIcon-Mage-Frost;Icons and symbols;WOD;Mage Frost icon;55;49;3;Mage,Frost
A;GarrMission_ClassIcon-Mage;Icons and symbols;WOD;Mage icon;55;49;3;Mage
A;icons_64x64_magic;Icons and symbols;MID;Magic swirl;64;64;3;Arcane
A;TeleportationNetwork-Maldraxxus-32x32;Icons and symbols;SL;Maldraxxus teleport sigil;32;32;3;Necrolord
T;839111;Icons and symbols;WOD;Mantid crest small;128;128;3;Tribal
T;3193888;Icons and symbols;SL;Mechagnome portrait;64;64;3;Gnome,Tech
T;3193890;Icons and symbols;SL;Mechagnome portrait;64;64;3;Gnome,Tech
A;GarrMission_ClassIcon-Monk-Brewmaster;Icons and symbols;WOD;Monk Brewmaster icon;55;49;3;Monk
A;GarrMission_ClassIcon-Monk;Icons and symbols;WOD;Monk icon;55;49;3;Monk
A;MonkUI-LightOrb;Icons and symbols;WOD;Monk light orb;21;21;3;Monk
A;GarrMission_ClassIcon-Monk-Mistweaver;Icons and symbols;WOD;Monk Mistweaver icon;55;49;3;Monk
A;GarrMission_ClassIcon-Monk-Windwalker;Icons and symbols;WOD;Monk Windwalker icon;55;49;3;Monk
T;7787444;Icons and symbols;MID;Moonwell disc scene;256;256;3;Water,Arcane
T;7702714;Icons and symbols;MID;Murloc egg;256;256;3;Water
A;icons_16x16_mythic;Icons and symbols;MID;Mythic fanged skull;32;32;3;Spooky,Blood
A;worldquest-icon-nzoth;Icons and symbols;BFA;N Zoth eye;32;32;3;OldGod,Void
A;AnimaChannel-Icon-Necrolord-Normal;Icons and symbols;SL;Necrolord anima icon;35;49;3;Necrolord
A;AnimaChannel-Icon-Necrolord-Ready;Icons and symbols;SL;Necrolord anima icon;35;49;3;Necrolord
A;AnimaChannel-Icon-Necrolord-Reinforce;Icons and symbols;SL;Necrolord anima icon;35;49;3;Necrolord
A;AnimaChannel-Icon-Necrolord-Select;Icons and symbols;SL;Necrolord anima icon;35;49;3;Necrolord
A;NecrolordAssaultsQuest-32x32;Icons and symbols;SL;Necrolord assault icon;32;32;3;Necrolord
A;CovenantChoice-Offering-Portrait-Necrolord-Emeni;Icons and symbols;SL;Necrolord leader portrait;90;114;3;Necrolord
A;CovenantChoice-Offering-Portrait-Necrolord-Heirmir;Icons and symbols;SL;Necrolord leader portrait;90;114;3;Necrolord
A;CovenantChoice-Offering-Portrait-Necrolord-Marileth;Icons and symbols;SL;Necrolord leader portrait;90;114;3;Necrolord
A;TaxiNode_Continent_Neutral;Icons and symbols;LEG;Neutral flight node;64;64;3;Gold
A;AnimaChannel-Icon-NightFae-Normal;Icons and symbols;SL;Night Fae anima icon;35;51;3;NightFae
A;AnimaChannel-Icon-NightFae-Ready;Icons and symbols;SL;Night Fae anima icon;35;51;3;NightFae
A;AnimaChannel-Icon-NightFae-Reinforce;Icons and symbols;SL;Night Fae anima icon;35;51;3;NightFae
A;AnimaChannel-Icon-NightFae-Select;Icons and symbols;SL;Night Fae anima icon;35;51;3;NightFae
A;NightFaeAssaultsQuest-32x32;Icons and symbols;SL;Night Fae assault icon;32;32;3;NightFae
A;CovenantChoice-Offering-Portrait-Nightfae-Dreamweaver;Icons and symbols;SL;Night Fae leader portrait;90;114;3;NightFae
A;CovenantChoice-Offering-Portrait-Nightfae-Korayn;Icons and symbols;SL;Night Fae leader portrait;90;114;3;NightFae
A;CovenantChoice-Offering-Portrait-Nightfae-Niya;Icons and symbols;SL;Night Fae leader portrait;90;114;3;NightFae
T;1860093;Icons and symbols;BFA;Nightborne portrait;64;64;3;Nightborne,Arcane
T;1860097;Icons and symbols;BFA;Nightborne portrait;64;64;3;Nightborne,Arcane
A;ui-nightfall-headerorb;Icons and symbols;SL;Nightfall orb;182;220;3;Earth
A;ShipMissionIcon-Oil-Map;Icons and symbols;WOD;Oil barrel;64;64;3;Naval
A;worldquest-Capstone-Banner;Icons and symbols;LEG;Orange capstone banner;64;64;3;Fire
A;Professions-ChatIcon-Quality-Tier5-Cap;Icons and symbols;DF;Orange pentagon gem;63;61;3;Crystal,Fire
A;Professions-Icon-Quality-Tier5;Icons and symbols;DF;Orange pentagon gem;50;50;3;Crystal,Fire
A;plunderstorm-nameplates-icon-3;Icons and symbols;TWW;Orange player marker;76;76;3;Fire
A;icons_16x16_disease;Icons and symbols;MID;Orange skull;32;32;3;Fire,Spooky
A;Ping_Wheel_Icon_Attack;Icons and symbols;TWW;Orange sword;76;76;3;Fire
A;legionmission-map-orderhall-deathknight;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-demonhunter;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-druid;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-hunter;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-mage;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-monk;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-paladin;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-priest;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-rogue;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-shaman;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-warlock;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;legionmission-map-orderhall-warrior;Icons and symbols;LEG;Order hall map card;99;66;3;ClassHall,Map
A;overworld-active-64x64;Icons and symbols;LEG;Overworld gate;64;64;3;Titan,Frost
A;Azerite-Trait-Padlock;Icons and symbols;BFA;Padlock;63;76;3;Neutral
A;Mobile-Alchemy;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Archeology;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Blacksmithing;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Cooking;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Enchanting;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Enginnering;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Fishing;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Herbalism;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Inscription;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Jewelcrafting;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Leatherworking;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Mining;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Skinning;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;Mobile-Tailoring;Icons and symbols;WOD;Painted profession icon;128;128;3;Painted
A;GarrMission_ClassIcon-Paladin-Holy;Icons and symbols;WOD;Paladin Holy icon;55;49;3;Paladin,Holy
A;GarrMission_ClassIcon-Paladin;Icons and symbols;WOD;Paladin icon;55;49;3;Paladin
A;GarrMission_ClassIcon-Paladin-Protection;Icons and symbols;WOD;Paladin Protection icon;55;49;3;Paladin
A;GarrMission_ClassIcon-Paladin-Retribution;Icons and symbols;WOD;Paladin Retribution icon;55;49;3;Paladin
A;dragonriding_vigor_fill;Icons and symbols;DF;Pale orb;72;72;3;Neutral
A;PathofAscension-32x32;Icons and symbols;LEG;Path of Ascension bell;32;32;3;Kyrian
A;tenacity-icon-small;Icons and symbols;TWW;Paw print;50;50;3;Nature,Tribal
T;7428814;Icons and symbols;MID;Paw print;128;128;3;Nature
A;Soulbinds_Collection_Conduit_Pending;Icons and symbols;SL;Pending dots;40;20;3;Soulbind
A;UI-LFG-RoleIcon-Pending;Icons and symbols;TWW;Pending role icon;256;256;3;Gold
T;4696956;Icons and symbols;DF;Pip (still);36;55;3;Profession,Crystal;0.01367,0.03125,0.68066,0.70752
A;icons_64x64_poison;Icons and symbols;MID;Poison drop;64;64;3;Nature
A;titleprestige-ember;Icons and symbols;LEG;Prestige ember medallion;27;31;3;Holy,Gold
A;GarrMission_ClassIcon-Priest-Discipline;Icons and symbols;WOD;Priest Discipline icon;55;49;3;Priest
A;GarrMission_ClassIcon-Priest-Holy;Icons and symbols;WOD;Priest Holy icon;55;49;3;Priest,Holy
A;GarrMission_ClassIcon-Priest;Icons and symbols;WOD;Priest icon;55;49;3;Priest
A;GarrMission_ClassIcon-Priest-Shadow;Icons and symbols;WOD;Priest Shadow icon;55;49;3;Priest,Shadow
A;FlightMaster_Progenitor-Taxi_Frame_Yellow;Icons and symbols;DF;Progenitor gold node;40;40;3;Progenitor
A;PhotosensitivityWarning-questbang-icon;Icons and symbols;TWW;Purple alert;64;72;3;Arcane
A;icons_16x16_curse;Icons and symbols;MID;Purple curse sigil;32;32;3;Shadow,Warlock
A;ShipMission_ShipFollower-Lock-Epic;Icons and symbols;WOD;Purple lock;48;61;3;Arcane
A;completiondialog-twwpact-rumor-icon;Icons and symbols;MID;Purple spider glyph;58;58;3;Void,Nerubian
A;notoriety-32x32;Icons and symbols;LEG;Purple spider medallion;45;45;3;Nerubian
T;6074803;Icons and symbols;TWW;Purple treasure chest;64;64;3;Arcane
A;Mobile-LegendaryQuestIcon;Icons and symbols;WOD;Quest alert badge;128;128;3;Gold,Painted
A;Mobile-QuestIcon;Icons and symbols;WOD;Quest alert badge;128;128;3;Gold,Painted
A;UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare;Icons and symbols;DF;Rare boss gold sigil;26;26;3;Gold,Dragon
A;nameplates-icon-rareelite;Icons and symbols;LEG;Rare elite star;80;80;3;Gold
A;UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Star;Icons and symbols;DF;Rare star badge;26;26;3;Celestial
A;UI-QuestPoiRecurring-QuestNumber-SuperTracked;Icons and symbols;TWW;Recurring quest icon;64;64;3;Gold
A;completiondialog-midnightcampaign-prey-icon;Icons and symbols;MID;Red crystal icon;46;59;3;Blood,Crystal
A;Professions-ChatIcon-Quality-Tier5;Icons and symbols;DF;Red faceted gem;34;34;3;Fire
A;tournamentarena-flag-large-red;Icons and symbols;BFA;Red flag;128;64;3;Horde
T;6009037;Icons and symbols;TWW;Red heart;64;64;3;Blood
A;worldquest-Prey-Crystal;Icons and symbols;LEG;Red prey crystal;32;32;3;Blood,Crystal
A;sniper_shot-icon;Icons and symbols;BFA;Red skull badge;64;64;3;Spooky
A;Ping_Wheel_Icon_Warning;Icons and symbols;TWW;Red warning;76;76;3;Blood
A;common-icon-redx;Icons and symbols;SL;Red X;256;256;3;Blood
A;UI-LFG-DeclineMark;Icons and symbols;TWW;Red X mark;200;200;3;Blood
A;talents-search-relatedmatch;Icons and symbols;DF;Related match glow;126;126;3;Arcane
A;CovenantSanctum-Renown-Checkmark;Icons and symbols;SL;Renown checkmark;28;26;3;Shadowlands
A;CovenantSanctum-Renown-Checkmark-Large;Icons and symbols;SL;Renown Checkmark Large;46;41;3;Shadowlands
A;renown-Karesh;Icons and symbols;SL;Renown faction badge;36;36;3;Gold
A;renown-candle;Icons and symbols;SL;Renown faction badge;36;36;3;Gold
A;renown-flame;Icons and symbols;SL;Renown faction badge;36;36;3;Gold
A;renown-manaforge;Icons and symbols;SL;Renown faction badge;36;36;3;Gold
A;renown-nightfall;Icons and symbols;SL;Renown faction badge;36;36;3;Gold
A;renown-rocket;Icons and symbols;SL;Renown faction badge;36;36;3;Gold
A;renown-storm;Icons and symbols;SL;Renown faction badge;36;36;3;Gold
A;renown-web;Icons and symbols;SL;Renown faction badge;36;36;3;Gold
A;covenantsanctum-renown-icon-available-kyrian;Icons and symbols;SL;renown icon available kyrian;47;47;3;Kyrian
A;covenantsanctum-renown-icon-available-necrolord;Icons and symbols;SL;renown icon available necrolord;47;47;3;Necrolord
A;covenantsanctum-renown-icon-available-nightfae;Icons and symbols;SL;renown icon available nightfae;47;47;3;NightFae
A;covenantsanctum-renown-icon-available-venthyr;Icons and symbols;SL;renown icon available venthyr;47;47;3;Venthyr
A;SpellIcon-256x256-RepairAll;Icons and symbols;TWW;Repair all anvil;72;72;3;Profession,Metal
A;SpellIcon-256x256-Repair;Icons and symbols;TWW;Repair hammer;72;72;3;Profession,Metal
T;4659635;Icons and symbols;DF;Rest Zzz (still);42;44;3;Neutral;0.5918,0.67383,0.14062,0.22656
A;TeleportationNetwork-Revendreth-32x32;Icons and symbols;SL;Revendreth teleport sigil;32;32;3;Venthyr
A;ui-rocket-headerorb;Icons and symbols;SL;Rocket orb;182;220;3;Goblin
A;GarrMission_ClassIcon-Rogue-Assassination;Icons and symbols;WOD;Rogue Assassination icon;55;49;3;Rogue
A;GarrMission_ClassIcon-Rogue;Icons and symbols;WOD;Rogue icon;55;49;3;Rogue
A;GarrMission_ClassIcon-Rogue-Outlaw;Icons and symbols;WOD;Rogue Outlaw icon;55;49;3;Rogue
A;GarrMission_ClassIcon-Rogue-Subtlety;Icons and symbols;WOD;Rogue Subtlety icon;55;49;3;Rogue
A;communities-icon-invitemail;Icons and symbols;BFA;Sealed letter;114;110;3;Parchment
A;talents-search-exactmatch;Icons and symbols;DF;Search target glow;126;126;3;Arcane
A;SpellIcon-256x256-SellJunk;Icons and symbols;TWW;Sell junk bag;72;72;3;Gold
A;GarrMission_ClassIcon-Shaman-Elemental;Icons and symbols;WOD;Shaman Elemental icon;55;49;3;Shaman,Earth
A;GarrMission_ClassIcon-Shaman-Enhancement;Icons and symbols;WOD;Shaman Enhancement icon;55;49;3;Shaman
A;GarrMission_ClassIcon-Shaman;Icons and symbols;WOD;Shaman icon;55;49;3;Shaman
A;GarrMission_ClassIcon-Shaman-Restoration;Icons and symbols;WOD;Shaman Restoration icon;55;49;3;Shaman,Nature
A;StoryHeader-CheevoIcon;Icons and symbols;WOD;Shield badge;50;43;3;Gold
A;ShipMissionIcon-SiegeIHA-Map;Icons and symbols;WOD;Siege tower icon;64;64;3;Naval
A;ShipMissionIcon-SiegeIHH-Map;Icons and symbols;WOD;Siege tower icon;64;64;3;Naval
A;skull_bones-icon;Icons and symbols;BFA;Skull and bones;64;64;3;Spooky
A;islands-queue-difficultyselector-1;Icons and symbols;BFA;Skull badge;60;60;3;Naval,Spooky
A;AllianceSymbol;Icons and symbols;LEG;Small Alliance emblem;32;32;3;Alliance
A;alliance_icon_and_flag-icon;Icons and symbols;BFA;Small Alliance shield;64;64;3;Alliance
A;delves-scenario-flag;Icons and symbols;TWW;Small bronze pennant;34;39;3;Delves
A;groupfinder-icon-class-deathknight;Icons and symbols;WOD;Small deathknight class disc;29;29;3;DeathKnight
A;groupfinder-icon-class-demonhunter;Icons and symbols;WOD;Small demonhunter class disc;29;29;3;DemonHunter
A;groupfinder-icon-class-druid;Icons and symbols;WOD;Small druid class disc;29;29;3;Druid
A;groupfinder-icon-class-evoker;Icons and symbols;DF;Small evoker class disc;29;29;3;Evoker
A;AzeriteArmor-Notification-Neck;Icons and symbols;BFA;Small Heart of Azeroth;66;70;3;Azerite,Gold
A;HordeSymbol;Icons and symbols;LEG;Small Horde emblem;32;32;3;Horde
A;groupfinder-icon-class-hunter;Icons and symbols;WOD;Small hunter class disc;29;29;3;Hunter
A;groupfinder-icon-class-mage;Icons and symbols;WOD;Small mage class disc;29;29;3;Mage
A;groupfinder-icon-class-monk;Icons and symbols;WOD;Small monk class disc;29;29;3;Monk
A;groupfinder-icon-class-paladin;Icons and symbols;WOD;Small paladin class disc;29;29;3;Paladin
A;groupfinder-icon-class-priest;Icons and symbols;WOD;Small priest class disc;29;29;3;Priest
A;groupfinder-icon-class-rogue;Icons and symbols;WOD;Small rogue class disc;29;29;3;Rogue
A;groupfinder-icon-class-shaman;Icons and symbols;WOD;Small shaman class disc;29;29;3;Shaman
A;groupfinder-icon-class-warlock;Icons and symbols;WOD;Small warlock class disc;29;29;3;Warlock
A;groupfinder-icon-class-warrior;Icons and symbols;WOD;Small warrior class disc;29;29;3;Warrior
A;squad_size_solo;Icons and symbols;TWW;Solo icon;64;64;3;Neutral
A;nameplate-WarlockShard-Glow;Icons and symbols;LEG;Soul shard glow;26;23;3;Warlock,Shadow
A;nameplate-WarlockShard-On;Icons and symbols;LEG;Soul shard pip;17;17;3;Warlock,Shadow
A;UF-SoulShard-FX-HolderGlow;Icons and symbols;DF;Soul shard shape;27;33;3;Warlock
A;Soulbinds_Collection_Charge_Dialog;Icons and symbols;SL;Soulbind charge;24;24;3;Shadowlands
A;Soulbind-32x32;Icons and symbols;SL;Soulbind diamond;32;32;3;Shadowlands
A;speech-bubbles-2x;Icons and symbols;MID;Speech bubbles;77;65;3;Neutral
A;worldquest-Capstone-questmarker-epic-Toast;Icons and symbols;LEG;Star ribbon badge;64;64;3;Gold
A;Bonus-ToastBanner;Icons and symbols;WOD;Star shield banner;36;44;3;Alliance
A;gficon-chest-evergreen-greatvault-complete;Icons and symbols;TWW;Steel vault lock;257;226;3;Metal
A;charactercreate-warlockpet-sayaad-succubus;Icons and symbols;BFA;Succubus portrait;64;64;3;Warlock,Fel
A;ScoreDivider;Icons and symbols;BFA;Sword and shield;64;128;3;Metal
A;TankBadge;Icons and symbols;BFA;Tank badge;64;64;3;Neutral
A;warfront_asset_horde_bristling_power;Icons and symbols;BFA;Teal elemental spirit icon;64;64;3;Frost,Elemental
A;Professions-ChatIcon-Quality-Tier4;Icons and symbols;DF;Teal gem cluster;34;34;3;Frost,Arcane
A;Professions-Icon-Quality-Tier4;Icons and symbols;DF;Teal gem cluster;50;50;3;Crystal,Frost
A;DungeonStoneCheckpoint;Icons and symbols;LEG;Teal rune stone;64;64;3;Runic,Frost
A;GarrMission_ClassIcon-Technician;Icons and symbols;WOD;Technician icon;55;49;3;Tech
T;1342538;Icons and symbols;LEG;Three gold stars;64;32;3;Gold
T;7233803;Icons and symbols;MID;Tick icon;64;64;3;Frost
A;SpellIcon-64x64-Currency-TitanConsole;Icons and symbols;WOD;Titan console coin;64;64;3;Titan,Gold
A;Icon-Death;Icons and symbols;SL;Tombstone;128;128;3;Spooky
A;Tormentors-Boss;Icons and symbols;LEG;Tormentor skull ring;43;43;3;Maw,Spooky
A;transmog-icon-UI;Icons and symbols;MID;Transmog icon;56;56;3;Arcane
A;BonusLoot-Chest;Icons and symbols;WOD;Treasure chest;78;78;3;Gold
A;ShipMissionIcon-Treasure-Map;Icons and symbols;WOD;Treasure chest;64;64;3;Gold
A;squad_size_trios;Icons and symbols;TWW;Trio icon;64;64;3;Neutral
A;plunderstorm-icon-trophy;Icons and symbols;TWW;Trophy;65;65;3;Gold
T;7702709;Icons and symbols;MID;Tuskarr harpoon icon;256;256;3;Frost,Tribal
A;UI-EventPoi-twilightascension;Icons and symbols;TWW;Twilight dragon sigil;32;32;3;Shadow,Dragon
A;AnimaChannel-Icon-Venthyr-Normal;Icons and symbols;SL;Venthyr anima icon;33;49;3;Venthyr
A;AnimaChannel-Icon-Venthyr-Ready;Icons and symbols;SL;Venthyr anima icon;33;49;3;Venthyr
A;AnimaChannel-Icon-Venthyr-Reinforce;Icons and symbols;SL;Venthyr anima icon;33;49;3;Venthyr
A;AnimaChannel-Icon-Venthyr-Select;Icons and symbols;SL;Venthyr anima icon;33;49;3;Venthyr
A;VenthyrAssaultsQuest-32x32;Icons and symbols;SL;Venthyr assault icon;32;32;3;Venthyr
A;CovenantChoice-Offering-Portrait-Venthyr-Draven;Icons and symbols;SL;Venthyr leader portrait;90;114;3;Venthyr
A;CovenantChoice-Offering-Portrait-Venthyr-Nadjia;Icons and symbols;SL;Venthyr leader portrait;90;114;3;Venthyr
A;CovenantChoice-Offering-Portrait-Venthyr-Theotar;Icons and symbols;SL;Venthyr leader portrait;90;114;3;Venthyr
A;FlightMaster_VindicaarArgus-TaxiNode_Neutral;Icons and symbols;LEG;Vindicaar bronze plate;91;107;3;Draenei,Metal
T;1860094;Icons and symbols;BFA;Void elf portrait;64;64;3;VoidElf,Void
T;1860098;Icons and symbols;BFA;Void elf portrait;64;64;3;VoidElf,Void
A;UI-EventPoi-stormarionassault;Icons and symbols;TWW;Void storm swirl sigil;32;32;3;Void,Arcane
A;GarrMission_ClassIcon-Voidscarred;Icons and symbols;WOD;Voidscarred icon;55;49;3;Void
A;charactercreate-warlockpet-voidwalker;Icons and symbols;BFA;Voidwalker portrait;64;64;3;Warlock,Fel
T;3193889;Icons and symbols;SL;Vulpera portrait;64;64;3;Vulpera
T;3193891;Icons and symbols;SL;Vulpera portrait;64;64;3;Vulpera
A;GarrMission_ClassIcon-Warlock-Affliction;Icons and symbols;WOD;Warlock Affliction icon;55;49;3;Warlock,Shadow
A;charactercreate-warlockpet-darkglare;Icons and symbols;BFA;Warlock demon portrait;64;64;3;Warlock,Fel
A;charactercreate-warlockpet-doomguard;Icons and symbols;BFA;Warlock demon portrait;64;64;3;Warlock,Fel
A;charactercreate-warlockpet-felguard;Icons and symbols;BFA;Warlock demon portrait;64;64;3;Warlock,Fel
A;charactercreate-warlockpet-infernal;Icons and symbols;BFA;Warlock demon portrait;64;64;3;Warlock,Fel
A;charactercreate-warlockpet-sayaad-incubus;Icons and symbols;BFA;Warlock demon portrait;64;64;3;Warlock,Fel
A;charactercreate-warlockpet-sayaad-succubusincubus;Icons and symbols;BFA;Warlock demon portrait;64;64;3;Warlock,Fel
A;charactercreate-warlockpet-tyrant;Icons and symbols;BFA;Warlock demon portrait;64;64;3;Warlock,Fel
A;GarrMission_ClassIcon-Warlock-Demonology;Icons and symbols;WOD;Warlock Demonology icon;55;49;3;Warlock,Fel
A;GarrMission_ClassIcon-Warlock-Destruction;Icons and symbols;WOD;Warlock Destruction icon;55;49;3;Warlock,Fire
A;GarrMission_ClassIcon-Warlock;Icons and symbols;WOD;Warlock icon;55;49;3;Warlock
A;GarrMission_ClassIcon-Warrior-Arms;Icons and symbols;WOD;Warrior Arms icon;55;49;3;Warrior
A;GarrMission_ClassIcon-Warrior-Fury;Icons and symbols;WOD;Warrior Fury icon;55;49;3;Warrior
A;GarrMission_ClassIcon-Warrior;Icons and symbols;WOD;Warrior icon;55;49;3;Warrior
A;GarrMission_ClassIcon-Warrior-Protection;Icons and symbols;WOD;Warrior Protection icon;55;49;3;Warrior
A;ElementalStorm-Lesser-Water;Icons and symbols;LEG;Water storm mark;64;64;3;Water
A;worldquest-icon-boss;Icons and symbols;LEG;White boss skull;32;32;3;Spooky,Undead
A;Rare-Elite-Star;Icons and symbols;LEG;White four point star;32;32;3;Celestial,Neutral
A;UI-Flightpoint-Discovery-Toast-Frame;Icons and symbols;TWW;Winged flight badge;80;39;3;Gold
A;128-Store-Main;Icons and symbols;SL;WoW logo coin;64;64;3;Gold
T;2829671;Icons and symbols;BFA;Zandalari portrait;64;64;3;Troll,Tribal
T;2829673;Icons and symbols;BFA;Zandalari portrait;64;64;3;Troll,Tribal
A;UI-Journeys-Delve-Button;Buttons;TWW;Delve cave button;374;164;2;Earth,Delves
A;dragonflight-landingbutton-down;Buttons;DF;Dragon emblem button;100;100;2;Dragonflight,Dragon
T;4746624;Buttons;DF;Dragonflight landing button - gold ring;94;94;2;Dragonflight,Gold;0.01562,0.38281,0.01172,0.37891
T;4746624;Buttons;DF;Dragonflight landing button - silver ring;95;96;2;Dragonflight,Metal;0.41406,0.78516,0.01172,0.38672
T;4746624;Buttons;DF;Dragonflight landing button - dragon medallion;95;96;1;Dragonflight,Dragon;0.41406,0.78516,0.41016,0.78516
T;4746624;Buttons;DF;Dragonflight landing button - red dragon medallion;95;95;1;Dragonflight,Dragon;0.01562,0.38672,0.41406,0.78516
A;plunderstorm-menu-cannon-selected;Buttons;MID;Gold cannon button;160;160;2;Plunderstorm,Gold
A;plunderstorm-menu-cannon-selected-hover;Buttons;MID;Gold cannon button;160;160;2;Plunderstorm,Gold
A;UI-Frame-CypherChoice-HideButton;Buttons;DF;Gold diamond button;203;54;2;Gold,Titan
A;plunderstorm-glues-queueselector-duo-selected;Buttons;TWW;Gold glowing party mode button;152;152;2;Plunderstorm,Gold
A;plunderstorm-glues-queueselector-solo-selected;Buttons;TWW;Gold glowing party mode button;152;152;2;Plunderstorm,Gold
A;plunderstorm-glues-queueselector-training-selected;Buttons;TWW;Gold glowing party mode button;152;152;2;Plunderstorm,Gold
A;plunderstorm-glues-queueselector-trio-selected;Buttons;TWW;Gold glowing party mode button;152;152;2;Plunderstorm,Gold
A;128-GoldRedButton-Left;Buttons;SL;Gold rimmed ruby button;114;128;2;Gold,Store
A;128-GoldRedButton-Right;Buttons;SL;Gold rimmed ruby button;292;128;2;Gold,Store
A;_128-GoldRedButton-Center;Buttons;SL;Gold rimmed ruby button;64;128;2;Gold,Store
A;plunderstorm-menu-swords-selected;Buttons;MID;Gold sabers button;160;160;2;Plunderstorm,Gold
A;plunderstorm-menu-swords-selected-hover;Buttons;MID;Gold sabers button;160;160;2;Plunderstorm,Gold
A;shadowlands-landingbutton-kyrian-down;Buttons;SL;Kyrian landing button;65;65;2;Kyrian,Covenant
A;shadowlands-landingbutton-kyrian-glow;Buttons;SL;Kyrian landing button;65;65;2;Kyrian,Covenant
A;shadowlands-landingbutton-kyrian-highlight;Buttons;SL;Kyrian landing button;65;65;2;Kyrian,Covenant
A;shadowlands-landingbutton-kyrian-up;Buttons;SL;Kyrian landing button;65;65;2;Kyrian,Covenant
A;midnight-landingbutton-down;Buttons;MID;Midnight orb button;100;100;2;Midnight,Void
A;shadowlands-landingbutton-necrolord-down;Buttons;SL;Necrolord landing button;65;65;2;Necrolord,Covenant
A;shadowlands-landingbutton-necrolord-glow;Buttons;SL;Necrolord landing button;65;65;2;Necrolord,Covenant
A;shadowlands-landingbutton-necrolord-highlight;Buttons;SL;Necrolord landing button;65;65;2;Necrolord,Covenant
A;shadowlands-landingbutton-necrolord-up;Buttons;SL;Necrolord landing button;65;65;2;Necrolord,Covenant
A;shadowlands-landingbutton-NightFae-down;Buttons;SL;Night Fae landing button;65;65;2;NightFae,Covenant
A;shadowlands-landingbutton-NightFae-glow;Buttons;SL;Night Fae landing button;65;65;2;NightFae,Covenant
A;shadowlands-landingbutton-NightFae-highlight;Buttons;SL;Night Fae landing button;65;65;2;NightFae,Covenant
A;shadowlands-landingbutton-NightFae-up;Buttons;SL;Night Fae landing button;65;65;2;NightFae,Covenant
A;plunderstorm-menu-swords;Buttons;MID;Silver sabers button;160;160;2;Plunderstorm,Metal
A;plunderstorm-menu-swords-hover;Buttons;MID;Silver sabers button;160;160;2;Plunderstorm,Metal
A;shadowlands-landingpage-soulbindsbutton-draven;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-dreamweaver;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-emeni;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-heirmir;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-kleia;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-korayn;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-marileth;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-mikanikos;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-nadjia;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-niya;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-pelagos;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingpage-soulbindsbutton-theotar;Buttons;SL;Soulbind portrait button;482;126;2;Covenant,Gold
A;shadowlands-landingbutton-venthyr-down;Buttons;SL;Venthyr landing button;65;65;2;Venthyr,Covenant
A;shadowlands-landingbutton-venthyr-glow;Buttons;SL;Venthyr landing button;65;65;2;Venthyr,Covenant
A;shadowlands-landingbutton-venthyr-highlight;Buttons;SL;Venthyr landing button;65;65;2;Venthyr,Covenant
A;shadowlands-landingbutton-venthyr-up;Buttons;SL;Venthyr landing button;65;65;2;Venthyr,Covenant
A;warwithin-landingbutton-down;Buttons;LEG;War Within landing button;100;100;2;Earth,Earthen
A;128-RedButton-ArrowDown;Buttons;LEG;128-RedButton-ArrowDown;128;128;3;Store
A;128-RedButton-Exit-Pressed;Buttons;LEG;128-RedButton-Exit-Pressed;128;128;3;Store
A;128-RedButton-Plus-Pressed;Buttons;LEG;128-RedButton-Plus-Pressed;128;128;3;Store
A;UI-HUD-MicroMenu-Achievements-Mouseover;Buttons;DF;Achievements micro button;64;82;3;Gold
A;UI-HUD-MicroMenu-AdventureGuide-Mouseover;Buttons;DF;Adventure guide micro button;64;82;3;Spooky
A;pvpqueue-button-casual-highlight;Buttons;BFA;Blue glowing button;365;68;3;Frost
A;pvptalents-list-background-mouseover;Buttons;WOD;Blue list highlight;147;40;3;Frost
A;Soulbinds_Collection_CategoryHeader_Collapse;Buttons;SL;Collapse minus;38;38;3;Soulbind
A;UI-HUD-MicroMenu-Collections-Mouseover;Buttons;DF;Collections micro button;64;82;3;Arcane
A;dragonflight-landingpage-renownbutton-centaur;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-centaur-hover;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-dream;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-dream-hover;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-expedition;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-expedition-hover;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-locked;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-niffen;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-niffen-hover;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-tuskarr;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-tuskarr-hover;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-valdrakken;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;dragonflight-landingpage-renownbutton-valdrakken-hover;Buttons;DF;Dragonflight renown button;508;160;3;Dragonflight
A;Soulbinds_Collection_CategoryHeader_Expand;Buttons;SL;Expand plus;38;38;3;Soulbind
A;UI-HUD-MicroMenu-GameMenu-Mouseover;Buttons;DF;Game menu micro button;64;82;3;Blood
A;plunderstorm-menu-customize-selected;Buttons;MID;Gold customize button;84;84;3;Plunderstorm,Gold
A;plunderstorm-menu-customize-selected-hover;Buttons;MID;Gold customize button;84;84;3;Plunderstorm,Gold
A;pvpqueue-button-casual-selected;Buttons;BFA;Gold glowing button;365;68;3;Gold
A;pvptalents-list-background-selected;Buttons;WOD;Gold list highlight;147;40;3;Gold
A;glues-characterSelect-card-selected;Buttons;TWW;Gold selected card;342;122;3;Gold
A;plunderstorm-menu-shop-selected;Buttons;MID;Gold shop button;84;84;3;Plunderstorm,Gold
A;plunderstorm-menu-shop-selected-hover;Buttons;MID;Gold shop button;84;84;3;Plunderstorm,Gold
A;talents-node-pvp-green;Buttons;DF;Green plus node;116;104;3;Nature
A;UI-HUD-MicroMenu-Groupfinder-Mouseover;Buttons;DF;Group finder micro button;64;82;3;Nature
A;UI-HUD-MicroMenu-GuildCommunities-GuildColor-Mouseover;Buttons;DF;Guild banner micro button;64;82;3;Neutral
A;UI-HUD-MicroMenu-Housing-Mouseover;Buttons;MID;Housing micro button;64;82;3;Housing
A;orderhall-commandbar-mapbutton-down;Buttons;LEG;Order hall map button down;27;27;3;Legion,Gold
A;orderhall-commandbar-mapbutton-up;Buttons;LEG;Order hall map button up;27;27;3;Legion,Gold
A;UI-Journeys-Prey-Button;Buttons;MID;Prey button;374;164;3;Shadow
A;UI-HUD-MicroMenu-Professions-Down;Buttons;DF;Professions micro button;64;82;3;Profession
A;UI-HUD-MicroMenu-Questlog-Mouseover;Buttons;DF;Quest log micro button;64;82;3;Gold
A;splash-bigbutton;Buttons;WOD;Red big button;356;99;3;Fire
T;949700;Buttons;WOD;Red gold button;128;32;3;Blood,Gold
A;128-RedButton-UP;Buttons;MID;Red stone button;470;128;3;Store
A;UI-Journeys-Renown-Button;Buttons;SL;Renown button;374;112;3;Earth
A;UI-Journeys-Renown-Button-pressed;Buttons;SL;Renown button pressed;374;112;3;Earth
A;UI-HUD-MicroMenu-Shop-Mouseover;Buttons;DF;Shop micro button;64;82;3;Gold
A;plunderstorm-menu-cannon;Buttons;MID;Silver cannon button;160;160;3;Plunderstorm,Metal
A;plunderstorm-menu-cannon-hover;Buttons;MID;Silver cannon button;160;160;3;Plunderstorm,Metal
A;plunderstorm-menu-customize;Buttons;MID;Silver customize button;84;84;3;Plunderstorm,Metal
A;plunderstorm-menu-customize-hover;Buttons;MID;Silver customize button;84;84;3;Plunderstorm,Metal
A;plunderstorm-glues-queueselector-duo;Buttons;TWW;Silver party mode button;152;152;3;Plunderstorm,Metal
A;plunderstorm-glues-queueselector-solo;Buttons;TWW;Silver party mode button;152;152;3;Plunderstorm,Metal
A;plunderstorm-glues-queueselector-training;Buttons;TWW;Silver party mode button;152;152;3;Plunderstorm,Metal
A;plunderstorm-glues-queueselector-trio;Buttons;TWW;Silver party mode button;152;152;3;Plunderstorm,Metal
A;plunderstorm-menu-shop;Buttons;MID;Silver shop button;84;84;3;Plunderstorm,Metal
A;plunderstorm-menu-shop-hover;Buttons;MID;Silver shop button;84;84;3;Plunderstorm,Metal
A;UI-HUD-MicroMenu-SpellbookAbilities-Mouseover;Buttons;DF;Spellbook micro button;64;82;3;Arcane
A;SpellBook-SkillLineTab;Buttons;DF;Spellbook tab;40;58;3;Neutral
A;orderhalltalents-choice-background;Buttons;LEG;Talent choice bar;163;59;3;ClassHall
A;orderhalltalents-choice-background-on;Buttons;LEG;Talent choice bar;163;59;3;ClassHall
A;UI-HUD-MicroMenu-SpecTalents-Mouseover;Buttons;DF;Talents micro button;64;82;3;Blood
A;timerunning-glues-active-event;Buttons;TWW;Timerunning event button;446;150;3;Bronze
A;jailerstower-animapowerbutton-highlight;Buttons;SL;Torghast power button;253;50;3;Maw
A;jailerstower-animapowerbutton-normal;Buttons;SL;Torghast power button;253;50;3;Maw
A;jailerstower-animapowerbutton-normalpressed;Buttons;SL;Torghast power button;253;50;3;Maw
A;jailerstower-animapowerbutton-pressed;Buttons;SL;Torghast power button;268;50;3;Maw
A;jailerstower-animapowerbutton-pressed-highlight;Buttons;SL;Torghast power button;268;50;3;Maw
A;Soulbinds_Tree_Undo;Buttons;SL;Undo arrow;36;34;3;Gold,Soulbind
A;dragonriding_sgvigor_fillfull;Masks and shapes;DF;Cyan diamond;72;100;2;Frost,Water
A;heartofazeroth-orb-glass;Masks and shapes;BFA;Dark glass orb;440;440;2;Shadow
T;4732064;Masks and shapes;SL;Activation grid (still);524;524;3;Neutral;0.07568,0.33154,0.09277,0.34863
A;AnimaChannel-Line-Mask;Masks and shapes;SL;Anima line mask;64;64;3;Neutral
A;AnimaChannel-Line-Reinforce-Mask;Masks and shapes;SL;Anima line mask;64;64;3;Neutral
T;7151152;Masks and shapes;MID;Arch mask;128;128;3;Neutral
A;lemixArtifact-node-choice-shadow;Masks and shapes;LEG;Artifact node choice shadow;76;76;3;Artifact,Metal
A;lemixArtifact-node-choiceflyout-circle-shadow;Masks and shapes;LEG;Artifact node choiceflyout circle shadow;154;154;3;Artifact,Metal
A;lemixArtifact-node-choiceflyout-square-shadow;Masks and shapes;LEG;Artifact node choiceflyout square shadow;158;158;3;Artifact,Metal
A;lemixArtifact-node-circle-shadow;Masks and shapes;LEG;Artifact node circle shadow;76;76;3;Artifact,Metal
A;lemixArtifact-node-square-shadow;Masks and shapes;LEG;Artifact node square shadow;78;78;3;Artifact,Metal
A;Artifacts-BG-Shadow;Masks and shapes;LEG;Artifact vignette shadow;896;615;3;Neutral
A;guildfinder-card-guildbanner-background;Masks and shapes;BFA;Banner shape;246;168;3;Neutral
T;3535775;Masks and shapes;SL;Black porthole vignette;512;512;3;Neutral
T;2123262;Masks and shapes;BFA;Blob mask;256;256;3;Neutral
T;4883948;Masks and shapes;TWW;Blobby mask;256;256;3;Neutral
T;3642189;Masks and shapes;SL;Branching root mask;512;512;3;Nature,Neutral
A;charactercreate-customize-palette;Masks and shapes;LEG;Brush stroke mask;84;20;3;Neutral
A;charactercreate-customize-palette-half;Masks and shapes;LEG;Brush stroke mask;84;20;3;Neutral
T;7262880;Masks and shapes;MID;Camera vignette;64;64;3;Neutral
A;UI-Frame-Oribos-CardShadowMask;Masks and shapes;SL;Card shadow mask;1024;1024;3;Neutral
A;Cast_Standard_BarMask;Masks and shapes;DF;Cast bar mask;420;24;3;Neutral
T;7755246;Masks and shapes;MID;Cell lines mask;256;256;3;Neutral
T;1346468;Masks and shapes;LEG;Cell outline mask;512;512;3;Neutral
T;1716961;Masks and shapes;BFA;Center bar gradient;128;128;3;Neutral
A;Soulbinds_Collection_Charge_Shadow;Masks and shapes;SL;Charge shadow line;243;14;3;Neutral
A;Soulbinds_Collection_Charge_Slot;Masks and shapes;SL;Charge slot;52;52;3;Neutral
A;wowlabs_minimapvoid-circle_corners;Masks and shapes;TWW;Circle cutout mask;1000;1000;3;Neutral
T;1630842;Masks and shapes;LEG;Circle cutout mask;256;256;3;Neutral
T;130924;Masks and shapes;PRE;Circle mask;128;128;3;Neutral
A;!ClassHall_InfoBoxMission-Left;Masks and shapes;LEG;Class hall side shadow;135;256;3;ClassHall
T;5413432;Masks and shapes;TWW;Clean thin ring;256;256;3;Neutral
A;talents-animations-clouds;Masks and shapes;SL;Cloud mask;1612;774;3;Neutral
T;2067364;Masks and shapes;BFA;Cloud shape - round;227;235;3;Neutral,Smoke;0.04492,0.48828,0.02344,0.48242
T;2067364;Masks and shapes;BFA;Cloud shape - lobed;234;237;3;Neutral,Smoke;0.52539,0.98242,0.02148,0.48438
A;orderhall-commandbar-iconmask;Masks and shapes;LEG;Command bar icon mask;57;23;3;ClassHall
T;3554704;Masks and shapes;SL;Covenant choice mask;512;1024;3;Neutral
T;894232;Masks and shapes;WOD;Crack mask;1024;1024;3;Neutral,Earth
T;4578752;Masks and shapes;DF;Crescent shape;128;128;3;Neutral
T;1715200;Masks and shapes;BFA;Crystal ball orb;256;256;3;Arcane
T;7441453;Masks and shapes;MID;Crystal shard silhouette;128;128;3;Crystal
A;CovenantSanctum-Currency-Shadow;Masks and shapes;SL;Currency shadow;316;26;3;Neutral
T;5224155;Masks and shapes;TWW;Dark metal sphere;128;128;3;Metal
A;pvptalents-warmode-orb;Masks and shapes;WOD;Dark orb;80;84;3;Shadow
A;common-radiobutton-circle;Masks and shapes;SL;Dark orb in ring;116;116;3;Metal
T;7954141;Masks and shapes;MID;Dark orb with rim;512;512;3;Void
T;1687943;Masks and shapes;BFA;Dark rimmed orb;256;256;3;Shadow
A;dragonriding_sgvigor_mask;Masks and shapes;DF;Diamond mask;128;128;3;Neutral
T;5207555;Masks and shapes;TWW;Diamond shape;256;256;3;Neutral
T;1131646;Masks and shapes;LEG;Dissolve edge;256;256;3;Neutral
A;Fyrakk_Head_Glow;Masks and shapes;TWW;Dragon head glow shape;80;80;3;Dragon
T;3056107;Masks and shapes;SL;Eat away circles (still);61;61;3;Neutral;0.00781,0.24609,0.00781,0.24609
A;spec-animations-mask-filigree-activate;Masks and shapes;SL;Filigree activate mask;2048;1024;3;Neutral
T;1616734;Masks and shapes;LEG;Flame edge gradient;128;128;3;Neutral
T;1394330;Masks and shapes;LEG;Fog edge;512;512;3;Smoke,Neutral
T;7444051;Masks and shapes;MID;Four-point star shape;2048;2048;3;Neutral
T;2842582;Masks and shapes;BFA;Glass crack pattern;256;256;3;Crystal,Neutral
A;plunderstorm-map-zoneGreen;Masks and shapes;MID;Green dashed disc;183;183;3;Nature
A;plunderstorm-map-zoneGreen-hover;Masks and shapes;MID;Green dashed disc;183;183;3;Nature
A;common-mask-semicircle-left;Masks and shapes;TWW;Half circle mask;256;256;3;Neutral
A;common-mask-circle;Masks and shapes;TWW;Hard circle mask;256;256;3;Neutral
T;5552705;Masks and shapes;TWW;Hard edge gradient;128;128;3;Neutral
T;5045936;Masks and shapes;DF;Hard gradient;256;256;3;Neutral
T;1886546;Masks and shapes;BFA;Hard white caustics;256;256;3;Neutral
A;Artifacts-HeaderBG;Masks and shapes;LEG;Header shadow;720;118;3;Neutral
T;803620;Masks and shapes;WOD;Hero circle ring;256;256;3;Neutral
T;4093816;Masks and shapes;SL;Hex grid;512;512;3;Neutral,Titan
T;1502512;Masks and shapes;LEG;Inverted vignette;256;256;3;Neutral
A;Soulbinds_Portrait_NewLabel_Shadow;Masks and shapes;SL;Label shadow;100;34;3;Neutral
T;4620391;Borders and frames;DF;Narrow cone outline - right;267;915;2;Regal,Neutral;0.50391,0.76465,0.03809,0.93164
T;4620391;Borders and frames;DF;Narrow cone outline - left;266;914;2;Regal,Neutral;0.23438,0.49414,0.03906,0.93164
T;1601650;Masks and shapes;LEG;Noise mask;512;512;3;Neutral
A;Soulbinds_Collection_Conduit_Mask;Masks and shapes;SL;Octagon mask;64;64;3;Neutral
A;ui-journeys-delve-rewardicon-octagon-Mask;Masks and shapes;TWW;Octagon mask;64;64;3;Neutral
A;Soulbinds_Collection_Conduit_PendingAnimation_Mask;Masks and shapes;SL;Octagon outline mask;64;64;3;Neutral
A;Soulbinds_Collection_Conduit_Enhanced_Mask;Masks and shapes;SL;Octagon ring mask;128;128;3;Neutral
A;Soulbinds_Collection_Conduit_Shadow;Masks and shapes;SL;Octagon shadow;56;56;3;Neutral
T;6727977;Masks and shapes;MID;Pentagon outline;512;512;3;Neutral
A;talents-node-choice-sheenmask;Masks and shapes;SL;Pointed octagon outline;128;128;3;Neutral
A;housing-layout-room-orb-ring-rays-mask-2x;Masks and shapes;MID;Ray ring mask;256;256;3;Neutral
A;plunderstorm-map-zoneRed;Masks and shapes;MID;Red dashed disc;183;183;3;Blood
A;plunderstorm-map-zoneRed-hover;Masks and shapes;MID;Red dashed disc;183;183;3;Blood
A;CovenantSanctum-Renown-Background-Shadow;Masks and shapes;SL;Renown Background Shadow;715;296;3;Shadowlands
A;UI-Journeys-Delve-renown-Circle-pit;Masks and shapes;TWW;Renown circle pit;102;102;3;Neutral
A;CovenantSanctum-Renown-Hexagon-Mask;Masks and shapes;SL;Renown Hexagon Mask;64;64;3;Shadowlands
A;CovenantSanctum-Renown-Scroll-Mask;Masks and shapes;SL;Renown Scroll Mask;1024;128;3;Shadowlands
T;7725423;Masks and shapes;SL;Renown scroll mask;1024;1024;3;Neutral
A;CovenantSanctum-Reservoir-Shadow;Masks and shapes;SL;Reservoir Shadow;344;336;3;Shadowlands
A;Soulbinds_BackgroundFX_Mask;Masks and shapes;SL;Ring burst mask;1024;1024;3;Neutral
T;6372209;Masks and shapes;TWW;Ring cutout mask;256;256;3;Neutral
T;7633274;Masks and shapes;MID;Round vignette mask;256;256;3;Neutral
A;common-iconmask;Masks and shapes;BFA;Rounded square icon mask;64;64;3;Neutral
A;UI-HUD-CoolDownManager-Mask;Masks and shapes;MID;Rounded square mask;64;64;3;Neutral
T;4541187;Masks and shapes;DF;Rounded square vignette;512;512;3;Neutral
A;runecarving-kyrian-32x32-mask;Masks and shapes;SL;Rune carving mask;32;32;3;Kyrian,Runic
A;runecarving-necrolord-32x32-mask;Masks and shapes;SL;Rune carving mask;32;32;3;Necrolord,Runic
A;runecarving-nightfae-32x32-mask;Masks and shapes;SL;Rune carving mask;32;32;3;NightFae,Runic
A;runecarving-venthyr-32x32-mask;Masks and shapes;SL;Rune carving mask;32;32;3;Venthyr,Runic
T;3948781;Masks and shapes;SL;Sanctum reservoir mask;1024;1024;3;Neutral
T;2741613;Masks and shapes;BFA;Scalloped edge frame mask;256;256;3;Neutral
A;combattimeline-fx-highlight-fx;Masks and shapes;MID;Shaded sphere gradient;108;108;3;Neutral
A;Soulbinds_Collection_Shadow;Masks and shapes;SL;Shadow line;242;16;3;Neutral
T;1628241;Masks and shapes;LEG;Shard lines mask;512;512;3;Neutral
A;communities-guildbanner-background;Masks and shapes;BFA;Shield shape;74;69;3;Neutral
T;1344285;Masks and shapes;LEG;Soft circle mask;538;560;3;Neutral;0.1123,0.375,0.11572,0.38916
T;1344285;Masks and shapes;LEG;Circle mask with flecks;722;628;3;Neutral,Runic;0.5752,0.92773,0.10156,0.4082
T;3259774;Masks and shapes;SL;Smoke cell mask;256;256;3;Neutral
T;5371785;Masks and shapes;TWW;Smoke clouds;512;512;3;Neutral
T;4063113;Masks and shapes;SL;Smoky dark ring;128;128;3;Shadow
T;1706020;Masks and shapes;BFA;Soft blob - round;68;79;3;Neutral,Smoke;0.03516,0.30078,0.01562,0.32422
T;1706020;Masks and shapes;BFA;Soft blob - bowl;76;58;3;Neutral,Smoke;0.6875,0.98438,0.42969,0.65625
T;1706020;Masks and shapes;BFA;Soft blob - bent;76;77;3;Neutral,Smoke;0.67578,0.97266,0.68359,0.98438
T;982919;Masks and shapes;WOD;Soft disc mask;256;256;3;Neutral
A;CircleMaskScalable;Masks and shapes;SL;Soft edge circle mask;64;64;3;Neutral
A;CovenantChoice-Celebration-Background;Masks and shapes;SL;Soft oval shadow;414;260;3;Neutral
A;motion-sickness-darkening-circle;Masks and shapes;DF;Soft radial vignette;1080;1080;3;Neutral
T;4687041;Masks and shapes;DF;Soft ring mask;128;128;3;Neutral
T;4572199;Masks and shapes;DF;Soft ring vignette;256;256;3;Neutral
A;!Soulbinds_ShadowVertical;Masks and shapes;SL;Soft vertical shadow;68;16;3;Neutral
T;1706778;Masks and shapes;BFA;Soft white ring;256;256;3;Neutral
T;4497805;Masks and shapes;DF;Soft white ring;256;256;3;Neutral
A;CovenantChoice-Offering-Soulbinds-Background;Masks and shapes;SL;Soulbind card back;90;114;3;Neutral
T;3447641;Masks and shapes;SL;Soulbind link mask;64;64;3;Neutral
A;_Soulbinds_ShadowHorizontal;Masks and shapes;SL;Soulbind shadow strip;16;68;3;Shadow
T;3387972;Masks and shapes;SL;Soulbinds mask;128;128;3;Soulbind,Neutral
T;3921749;Masks and shapes;SL;Soulbinds mask - left edge;202;878;3;Soulbind,Neutral;0,0.19727,0,0.85742
T;3921749;Masks and shapes;SL;Soulbinds mask - right edge;395;878;3;Soulbind,Neutral;0.4834,0.86914,0,0.85742
T;3921750;Masks and shapes;SL;Soulbinds mask;256;16;3;Soulbind,Neutral
T;3921751;Masks and shapes;SL;Soulbinds mask;1024;1024;3;Soulbind,Neutral
T;3921752;Masks and shapes;SL;Soulbinds mask;1024;1024;3;Soulbind,Neutral
T;3922472;Backgrounds and panels;SL;Soulbinds rune panel - side strip;202;877;2;Soulbind,Shadowlands,Runic;0,0.19727,0,0.85645
T;3922472;Backgrounds and panels;SL;Soulbinds rune panel - main;395;877;2;Soulbind,Shadowlands,Runic;0.4834,0.86914,0,0.85645
A;talents-animations-mask-specart-mid;Masks and shapes;SL;Spec art mask mid;2048;1024;3;Neutral
A;SquareMask;Masks and shapes;DF;Square mask;64;64;3;Neutral
T;1968456;Masks and shapes;BFA;Starburst ring shape;512;512;3;Neutral
T;1667955;Masks and shapes;BFA;Starburst shape;256;256;3;Neutral
T;4726163;Masks and shapes;SL;Talent animation mask (still);44;44;3;Neutral;0.0752,0.09668,0.18457,0.22754
A;talents-animations-mask-filigree-activate;Masks and shapes;SL;Talent animation mask;2048;1024;3;Neutral
A;talents-animations-mask-full;Masks and shapes;SL;Talent animation mask;1024;1024;3;Neutral
A;talents-animations-mask-heroclass-backplatefull;Masks and shapes;SL;Talent animation mask;256;512;3;Neutral
A;talents-animations-mask-heroclass-backplatefull-expanded;Masks and shapes;SL;Talent animation mask;308;512;3;Neutral
A;talents-animations-mask-heroclass-ring;Masks and shapes;SL;Talent animation mask;128;128;3;Neutral
A;talents-animations-mask-specart;Masks and shapes;SL;Talent animation mask;2048;1024;3;Neutral
A;AnimaChannel-Reinforce-TextShadow;Masks and shapes;SL;Text shadow;312;40;3;Neutral
A;house-upgrade-radial-bar-mask;Masks and shapes;MID;Thick arc ring mask;128;128;3;Neutral
T;1940556;Masks and shapes;BFA;Thick dark ring;1024;1024;3;Azerite
T;1720808;Masks and shapes;BFA;Thick white ring;256;256;3;Neutral
T;1503317;Masks and shapes;LEG;Thin circle;256;256;3;Neutral
T;937041;Masks and shapes;WOD;Thin crescent;128;128;3;Neutral
A;CovenantChoice-Celebration-ToastBG;Masks and shapes;SL;Toast shadow;275;77;3;Neutral
A;jailerstower-animapowerlist-dropdown-closedbg;Masks and shapes;SL;Torghast dropdown shadow;190;79;3;Maw
A;jailerstower-animapowerlist-dropdown-openbg;Masks and shapes;SL;Torghast dropdown shadow;190;79;3;Maw
A;housing-item-toast-framesheen-mask;Masks and shapes;MID;Torn scroll shape mask;620;211;3;Parchment
A;Unit_BarMask;Masks and shapes;TWW;Unit bar mask;128;16;3;Neutral
A;Artifacts-Retiring-Gradient;Masks and shapes;LEG;Vertical gradient;1;334;3;Neutral
T;5041547;Masks and shapes;DF;Wave edge mask;512;512;3;Neutral
T;3521966;Masks and shapes;SL;White blob - ragged;76;117;3;Neutral;0.01562,0.3125,0.03125,0.48828
T;3521966;Masks and shapes;SL;White blob - oval;71;99;3;Neutral;0.51172,0.78906,0.05078,0.4375
T;3515171;Masks and shapes;SL;White caustic cells;512;512;3;Kyrian,Neutral
T;2062922;Masks and shapes;BFA;White cell pattern;128;128;3;Neutral
T;3505786;Masks and shapes;SL;White cloud puff;128;128;3;Neutral
A;azsharawards-fullglow;Masks and shapes;BFA;White disc;60;59;3;Neutral
T;7701531;Masks and shapes;MID;White disc;256;256;3;Neutral
T;7701670;Masks and shapes;MID;White disc;512;512;3;Neutral
T;3190458;Masks and shapes;SL;White edge fade;256;256;3;Kyrian,Neutral
A;glues-characterSelect-GS-TopHUD-right;Masks and shapes;MID;White fade gradient;220;43;3;Neutral
T;3571735;Masks and shapes;SL;White fill;512;512;3;NightFae,Neutral
T;5202966;Masks and shapes;TWW;White gradient;256;256;3;Neutral
T;5340710;Masks and shapes;TWW;Petal shape - heart;83;95;3;Nature,Neutral;0.08594,0.41016,0.05469,0.42578
T;5340710;Masks and shapes;TWW;Petal shape - leaf;88;98;3;Nature,Neutral;0.57031,0.91406,0.05859,0.44141
T;5340710;Masks and shapes;TWW;Petal shape - wide;93;80;3;Nature,Neutral;0.06641,0.42969,0.58984,0.90234
T;4493335;Masks and shapes;DF;White ring;256;256;3;Neutral
T;1616743;Masks and shapes;LEG;White to black gradient;128;128;3;Neutral
T;4620392;Borders and frames;DF;Wide cone outline - left;469;618;2;Regal,Neutral;0.00391,0.46191,0.22461,0.82812
T;4620392;Borders and frames;DF;Wide cone outline - right;469;619;2;Regal,Neutral;0.53711,0.99512,0.22363,0.82812
T;4620392;Ornaments;DF;Wide cone outline - top cap;71;39;3;Regal,Neutral;0.46582,0.53516,0.15137,0.18945
T;4580534;Masks and shapes;DF;Wind tile;512;512;3;Neutral
T;5753739;Masks and shapes;DF;Wing chevron shape;512;512;3;Neutral
T;6218318;Masks and shapes;TWW;Worm pattern mask;256;256;3;Neutral
A;plunderstorm-map-zoneYellow;Masks and shapes;MID;Yellow dashed disc;183;183;3;Gold
A;plunderstorm-map-zoneYellow-hover;Masks and shapes;MID;Yellow dashed disc;183;183;3;Gold
T;1278186;Arrows and markers;LEG;Blue chevron streak;256;256;2;Frost,Arcane
T;1616124;Arrows and markers;LEG;Crosshair brackets;512;512;2;Neutral
T;1278345;Arrows and markers;LEG;Fel chevron streak;256;256;2;Fel
T;1278346;Arrows and markers;LEG;Fire chevron streak;256;256;2;Fire
T;7367619;Arrows and markers;MID;Gold arrow bolt;256;128;2;Holy,Gold
T;1113694;Arrows and markers;LEG;Gold chevron impact;256;256;2;Holy,Gold
T;1728550;Arrows and markers;BFA;Gold chevrons;512;512;2;Gold,Fire
T;1854551;Arrows and markers;BFA;Head target chevron;256;256;2;Neutral
T;1545179;Arrows and markers;LEG;Pink arrow;128;32;2;Arcane
T;1560398;Arrows and markers;LEG;Red arrow;128;32;2;Fire
T;1601925;Arrows and markers;LEG;Target crosshair;256;256;2;Neutral
T;1733530;Arrows and markers;BFA;Target reticle;256;256;2;Neutral
T;1545187;Arrows and markers;LEG;White arrow outline;128;32;2;Neutral
A;Professions_Specialization_Pip_Preview_Blacksmithing;Arrows and markers;DF;Amber gem pip;22;30;3;Holy,Crystal
A;jailerstower-animapowerlist-dropdown-closed;Arrows and markers;SL;Anima power dropdown closed;9;14;3;Maw
A;jailerstower-animapowerlist-dropdown-open;Arrows and markers;SL;Anima power dropdown open;14;9;3;Maw
T;7518128;Arrows and markers;MID;Arrow;256;256;3;Neutral
A;Soulbinds_Collection_Scrollbar_Arrow_Down;Arrows and markers;SL;Arrow down;40;34;3;Soulbind
T;1466892;Arrows and markers;LEG;White arrow - thick;77;491;3;Neutral;0.10156,0.40234,0.02539,0.98438
T;1466892;Arrows and markers;LEG;White arrow - thin;75;490;3;Neutral;0.54688,0.83984,0.02734,0.98438
T;2109773;Arrows and markers;BFA;White arrow streak;119;34;3;Neutral;0.04688,0.97656,0.0625,0.19531
T;2109773;Arrows and markers;BFA;White arrow streak - wide;108;42;3;Neutral;0.125,0.96875,0.80469,0.96875
A;Soulbinds_Collection_Scrollbar_Arrow_Up;Arrows and markers;SL;Arrow up;40;34;3;Soulbind
A;UF-DKRunes-Blood-SkullActive;Arrows and markers;DF;Blood rune skull pip;16;17;3;DeathKnight,Blood
A;Ping_Wheel_Icon_OnMyWay;Arrows and markers;TWW;Blue down arrow;76;76;3;Frost
A;UF-RogueCP-Icon-Blue;Arrows and markers;DF;Blue orb pip;28;29;3;Arcane,Rogue
A;CaveUnderground-Down;Arrows and markers;LEG;Cave entrance marker;96;96;3;Earth
A;UF-Chi-Icon;Arrows and markers;DF;Chi orb pip;14;15;3;Monk
T;5757682;Borders and frames;TWW;Rune compass bracket left;74;160;2;Runic,Arcane;0.01562,0.30469,0.18359,0.80859
T;5757682;Borders and frames;TWW;Rune compass bracket right;75;158;2;Runic,Arcane;0.67969,0.97266,0.20312,0.82031
A;Soulbinds_Tree_Conduit_Arrows;Arrows and markers;SL;Conduit corner arrows;100;100;3;Arcane,Soulbind
A;Soulbinds_Tree_ActivateFX_DiamondArrows;Arrows and markers;SL;Diamond corner arrows;389;380;3;Arcane,Soulbind
A;UF-Essence-Icon-Active;Arrows and markers;DF;Essence gem pip;24;24;3;Evoker,Dragon
A;UF-DKRunes-Frost-SkullActive;Arrows and markers;DF;Frost rune skull pip;16;17;3;DeathKnight,Frost
A;delves-dashboard-bar-diamond-complete-glow;Arrows and markers;TWW;Glowing amber diamond pip;40;40;3;Fire,Delves
A;gearupdate-arrow-bullet-point;Arrows and markers;TWW;Gold arrow bullet;74;76;3;Gold
A;wowlabs-spectatecycling-arrowleft;Arrows and markers;TWW;Gold arrow left;58;55;3;Gold
A;wowlabs-spectatecycling-arrowright;Arrows and markers;TWW;Gold arrow right;58;55;3;Gold
A;NPE_ArrowDown;Arrows and markers;WOD;Gold chevron arrow;64;64;3;Gold
A;NPE_ArrowLeft;Arrows and markers;WOD;Gold chevron arrow;64;64;3;Gold
A;NPE_ArrowRight;Arrows and markers;WOD;Gold chevron arrow;64;64;3;Gold
A;NPE_ArrowUp;Arrows and markers;WOD;Gold chevron arrow;64;64;3;Gold
T;5891941;Arrows and markers;TWW;Gold chevron (still);38;47;3;Gold;0.00684,0.04395,0.01562,0.10742
T;1360815;Arrows and markers;LEG;Gold choice arrows 1;18;25;3;Gold;0.5918,0.62695,0.24219,0.29102
T;1360815;Arrows and markers;LEG;Gold choice arrows 2;18;25;3;Gold;0.64844,0.68359,0.24219,0.29102
A;TargetCrosshairs;Arrows and markers;BFA;Gold crosshair;128;128;3;Gold
A;crosshair_crosshairs_128;Arrows and markers;MID;Gold crosshair;128;128;3;Gold
A;Crosshair_MapPinCursor_128;Arrows and markers;MID;Gold diamond marker;128;128;3;Gold
A;delves-dashboard-bar-diamond-complete;Arrows and markers;TWW;Gold diamond pip;40;40;3;Gold,Delves
A;UI-HUD-MicroMenu-StreamDLYellow-Up;Arrows and markers;DF;Gold down arrow;64;82;3;Gold
A;Crosshair_UI-Cursor-Move_128;Arrows and markers;MID;Gold four way arrows;128;128;3;Gold
A;plunderstorm-pickup-arrow;Arrows and markers;TWW;Gold glow chevron;42;74;3;Gold
A;ClassOverlay-HolyPower3on;Arrows and markers;LEG;Gold holy power diamond;32;24;3;Holy,Paladin
A;ClassOverlay-HolyPower1on;Arrows and markers;LEG;Gold holy power swirl;32;22;3;Holy,Paladin
A;UF-HolyPower-Rune1-Active;Arrows and markers;DF;Gold holy rune pip 1;23;23;3;Holy,Paladin,Runic
A;UF-HolyPower-Rune2-Active;Arrows and markers;DF;Gold holy rune pip 2;24;22;3;Holy,Paladin,Runic
A;UF-HolyPower-Rune3-Active;Arrows and markers;DF;Gold holy rune pip 3;23;21;3;Holy,Paladin,Runic
A;UF-HolyPower-Rune4-Active;Arrows and markers;DF;Gold holy rune pip 4;21;22;3;Holy,Paladin,Runic
A;UF-HolyPower-Rune5-Active;Arrows and markers;DF;Gold holy rune pip 5;22;23;3;Holy,Paladin,Runic
A;common-icon-backarrow;Arrows and markers;SL;Gold left arrow;256;256;3;Gold
A;plunderstorm-glues-logoarrow;Arrows and markers;TWW;Gold logo arrow;128;126;3;Gold
A;Azerite-PointingArrow;Arrows and markers;BFA;Gold pointing chevron;62;44;3;Gold
A;common-icon-forwardarrow;Arrows and markers;SL;Gold right arrow;256;256;3;Gold
A;ClassOverlay-ComboPoint-Kyrian;Arrows and markers;SL;Kyrian combo point;20;21;3;Kyrian
A;ComboPoints-PointBg-Kyrian;Arrows and markers;SL;Kyrian combo point bg;20;21;3;Kyrian
A;ComboPoints-ComboPoint-Kyrian;Arrows and markers;SL;Kyrian combo point gem;20;21;3;Kyrian
A;ClassOverlay-ComboPoint-Off-Kyrian;Arrows and markers;SL;Kyrian combo point off;20;21;3;Kyrian
A;NPE_ArrowDownGlow;Arrows and markers;WOD;Orange glowing chevron;64;64;3;Fire
A;NPE_ArrowLeftGlow;Arrows and markers;WOD;Orange glowing chevron;64;64;3;Fire
A;NPE_ArrowRightGlow;Arrows and markers;WOD;Orange glowing chevron;64;64;3;Fire
A;NPE_ArrowUpGlow;Arrows and markers;WOD;Orange glowing chevron;64;64;3;Fire
A;orderhalltalents-prerequisite-arrow;Arrows and markers;LEG;Order hall talent arrow;31;23;3;Legion,Gold
A;transmog-gearSlot-transmogrified-HL;Arrows and markers;MID;Purple corner brackets;68;68;3;Arcane
A;Professions_Specialization_Pip_Preview_Alchemy;Arrows and markers;DF;Purple gem pip;23;30;3;Arcane,Crystal
A;Soulbinds_Tree_ActivateArrow;Arrows and markers;SL;Red chevron;56;34;3;Venthyr,Soulbind
A;charactercreate-icon-requiredarrow;Arrows and markers;LEG;Red down marker;80;66;3;Blood
A;ClassOverlay-ComboPoint;Arrows and markers;LEG;Red gem pip;20;20;3;Fire,Blood
T;2129810;Arrows and markers;BFA;Red marker;128;128;3;Blood
A;UF-RogueCP-Icon-Red;Arrows and markers;DF;Red orb pip;28;29;3;Blood,Rogue
A;Adventures-Target-Indicator;Arrows and markers;WOD;Red target marker;53;56;3;Blood
A;CovenantSanctum-Renown-Arrow;Arrows and markers;SL;Renown Arrow;48;67;3;Shadowlands
A;CovenantSanctum-Renown-Arrow-Depressed;Arrows and markers;SL;Renown Arrow Depressed;48;67;3;Shadowlands
A;CovenantSanctum-Renown-Arrow-Disabled;Arrows and markers;SL;Renown Arrow Disabled;48;67;3;Shadowlands
A;CovenantSanctum-Renown-Arrow-Hover;Arrows and markers;SL;Renown Arrow Hover;48;67;3;Shadowlands
A;CovenantSanctum-Renown-DoubleArrow;Arrows and markers;SL;Renown Double Arrow;48;67;3;Shadowlands
A;CovenantSanctum-Renown-DoubleArrow-Depressed;Arrows and markers;SL;Renown Double Arrow Depressed;48;67;3;Shadowlands
A;CovenantSanctum-Renown-DoubleArrow-Disabled;Arrows and markers;SL;Renown Double Arrow Disabled;48;67;3;Shadowlands
A;CovenantSanctum-Renown-DoubleArrow-Hover;Arrows and markers;SL;Renown Double Arrow Hover;48;67;3;Shadowlands
T;3641363;Arrows and markers;SL;Revendreth target bat wings;256;256;3;Venthyr
A;runecarving-icon-arrow-open;Arrows and markers;SL;Runecarving arrow;35;24;3;Shadowlands,Runic
A;CovenantSanctum-Upgrade-Icon-Available;Arrows and markers;SL;Sanctum upgrade arrow;28;32;3;Shadowlands
A;Soulbinds_Tree_Conduit_Arrows_Socketed;Arrows and markers;SL;Small corner arrows;66;66;3;Arcane,Soulbind
T;1728552;Arrows and markers;BFA;Tan stripes;512;512;3;Gold
A;Professions_Specialization_Pip_Preview_Inscription;Arrows and markers;DF;Teal gem pip;23;30;3;Nature,Crystal
A;UF-DKRunes-Unholy-SkullActive;Arrows and markers;DF;Unholy rune skull pip;16;17;3;DeathKnight,Plague
A;UF-SoulShard-Inc7;Arrows and markers;DF;Violet soul shard pip;23;29;3;Warlock,Shadow
T;971833;Arrows and markers;WOD;White arrow;256;128;3;Neutral
T;1598301;Arrows and markers;LEG;White chevron arrow - short;93;91;3;Neutral;0.57031,0.75195,0.13477,0.3125
T;1598301;Arrows and markers;LEG;White chevron arrow - long;125;57;3;Neutral;0.50586,0.75,0.67773,0.78906
A;transmog-gearSlot-transmogrified-Frame-Glw;Arrows and markers;MID;White corner brackets;58;58;3;Neutral
A;UI-Journeys-Delve-Arrow-Big-Left-hover;Arrows and markers;TWW;Yellow arrow;50;80;3;Gold
T;6310608;Spell effects;MID;Arcane rune circle;512;512;1;Arcane,Runic
T;978539;Spell effects;WOD;Arcane rune circle;512;512;1;Arcane,Runic
T;6214911;Spell effects;MID;Arcane sigil circle;512;512;1;Arcane,Runic
T;2510377;Spell effects;BFA;Arcane sphere runes;256;256;1;Arcane,Runic
T;2929205;Spell effects;BFA;Arcane triangle rune circle;512;512;1;Arcane,Runic;;ADD
T;1414308;Spell effects;LEG;Artifact rune circle;1024;1024;1;Arcane
T;1757780;Spell effects;LEG;Artifact rune ring with core;512;512;1;Arcane
T;4478840;Spell effects;DF;Blue dragon rune - hexagram circle;252;252;1;Dragonflight,Runic,Arcane;0.50586,0.99805,0.50586,0.99805
T;4478840;Spell effects;DF;Blue dragon rune - broken circle;241;246;1;Dragonflight,Runic,Arcane;0.01562,0.48633,0.51172,0.99219
T;4478840;Spell effects;DF;Blue dragon rune - triangle;171;157;2;Dragonflight,Runic,Arcane;0.57031,0.9043,0.04492,0.35156
T;4478840;Spell effects;DF;Blue dragon rune - small circle;78;78;2;Dragonflight,Runic,Arcane;0.17383,0.32617,0.17383,0.32617
A;Soulbinds_Tree_ActivateFX_Ring;Spell effects;SL;Blue energy ring;511;476;1;Arcane,Soulbind;;ADD
T;1728556;Spell effects;BFA;Bright blue vortex;512;512;1;Water,Frost
T;6439665;Spell effects;MID;Colored arcane rune ring;512;512;1;Arcane,Runic
A;talents-animations-orb-activated;Spell effects;SL;Constellation orb ring;600;600;1;Celestial,Arcane;;ADD
T;4325654;Spell effects;DF;Cyan rune circle;256;256;1;Arcane,Runic
T;6383127;Spell effects;MID;Cyan sigil ring;1024;1024;1;Frost,Arcane
T;1603903;Spell effects;LEG;Death knight rune ring;1024;1024;1;Shadow,Frost
T;5170622;Spell effects;TWW;Elysian decree sigil;1024;1024;1;Kyrian,Holy
T;1558865;Spell effects;LEG;Eye rune circle;512;512;1;Arcane,Runic
T;966141;Spell effects;WOD;Fel rune ring;256;256;1;Fel,Demonic
T;1378574;Spell effects;LEG;Fel travel sigil ring;512;512;1;Fel,Runic
T;1064316;Spell effects;WOD;Fire rune circle;512;512;1;Fire,Runic
T;966140;Spell effects;WOD;Fire rune ring;256;256;1;Fire,Holy
T;6080047;Spell effects;MID;Rune circle - glyph ring;129;124;1;Arcane,Runic;0,0.50391,0.00781,0.49219
T;6080047;Spell effects;MID;Rune circle - diamond;124;124;2;Arcane,Runic;0.50781,0.99219,0.00781,0.49219
T;6080047;Spell effects;MID;Rune circle - three arcs;124;124;2;Arcane,Runic;0.00781,0.49219,0.50781,0.99219
T;6080047;Spell effects;MID;Rune circle - four petals;124;124;2;Arcane,Runic;0.50781,0.99219,0.50781,0.99219
T;3009832;Spell effects;SL;Glyph rune circle;256;256;1;Arcane,Runic
T;4226555;Spell effects;DF;Glyph rune ring;256;256;1;Arcane
T;6870594;Spell effects;MID;Glyph rune ring;1024;1024;1;Arcane,Runic
A;Artifacts-Anim-CrackedGround;Spell effects;LEG;Golden cracked ground burst;510;510;1;Holy,Earth;;ADD
T;1373167;Spell effects;LEG;Golden rune ring;128;128;1;Holy,Gold
T;838764;Spell effects;WOD;Green fire rune circle;256;256;1;Runic,Fel;;ADD
T;1334025;Spell effects;LEG;Hellfire rune square;256;256;1;Fel,Demonic;;ADD
T;6211946;Spell effects;MID;Hexagram rune circle;512;512;1;Arcane
T;1467608;Spell effects;LEG;Hostile sigil of chains;1024;1024;1;Fel,Fire
T;1467610;Spell effects;LEG;Hostile sigil of flame;1024;1024;1;Fel,Fire
T;1467612;Spell effects;LEG;Hostile sigil of misery;1024;1024;1;Shadow,Fire
T;1467614;Spell effects;LEG;Hostile sigil of silence;1024;1024;1;Frost,Fire
T;2530384;Spell effects;BFA;Jaina rune target circle;512;512;1;Arcane,Frost,Runic
T;3090543;Spell effects;SL;Kyrian arcane rune ring;256;256;1;Kyrian,Arcane
T;3698716;Spell effects;SL;Kyrian knotwork sigil;512;512;1;Kyrian
A;!CovenantSanctum-Reservoir-Idle-Kyrian-Strands;Spell effects;SL;Kyrian lightning strands;512;512;1;Kyrian,Frost,Arcane
T;6067162;Spell effects;MID;Mass teleport rune circle;512;512;1;Arcane
T;880055;Spell effects;WOD;Monk glyph ring;256;256;1;Eastern,Gold
T;6310328;Spell effects;MID;Pastel galaxy swirl;512;512;1;Arcane,Celestial
T;5345012;Spell effects;TWW;Purple arcane sphere;2048;2048;1;Arcane,Void
T;1710847;Spell effects;BFA;Purple rune circle;256;256;1;Arcane
T;1706326;Spell effects;BFA;Rune ring with glyphs;256;256;1;Arcane,Neutral
T;979078;Spell effects;WOD;Shadowmoon void rune circle;512;512;1;Void,Runic
T;979080;Spell effects;WOD;Shadowmoon void sigil;512;512;1;Void,Runic
T;1344284;Spell effects;LEG;Sigil of chains;1024;1024;1;Fel,Gold
T;1344287;Spell effects;LEG;Sigil of flame;1024;1024;1;Fel
T;1344289;Spell effects;LEG;Sigil of misery;1024;1024;1;Shadow,Arcane
T;1344291;Spell effects;LEG;Sigil of silence;1024;1024;1;Frost,Arcane
A;Soulbinds_Link_Spirits;Spell effects;SL;Spirit link ghost;256;1024;1;Spooky,Soulbind,Shadow;;ADD
T;978550;Spell effects;WOD;Square rune circle;512;512;1;Arcane,Runic
T;982944;Spell effects;WOD;Star rune circle;512;512;1;Arcane,Runic
T;5757637;Spell effects;TWW;Teleport rune circle;256;256;1;Arcane,Frost
T;5478690;Spell effects;TWW;Triangle rune circle;256;256;1;Arcane
T;6119766;Spell effects;MID;Triangle rune circle;512;512;1;Arcane,Runic
T;1417700;Spell effects;LEG;Violet hellfire rune square;256;256;1;Shadow,Demonic;;ADD
T;1040256;Spell effects;WOD;Void vortex disc;512;512;1;Void,Arcane
T;773251;Spell effects;WOD;Voodoo rune ring;256;256;1;Voodoo,Fire
T;773252;Spell effects;WOD;Voodoo rune ring outer;256;256;1;Voodoo,Shadow
T;4895296;Spell effects;DF;White arcane rune circle;512;512;1;Arcane,Runic
T;6728031;Spell effects;MID;White magic circle sigil;256;256;1;Arcane,Runic
T;944538;Spell effects;WOD;White rune ring;256;256;1;Arcane,Neutral
T;983674;Spell effects;WOD;White rune ring;256;256;1;Holy,Neutral
T;6653638;Spell effects;MID;White sigil of spite;1024;1024;1;Frost,Neutral
T;5795825;Spell effects;TWW;Ancestral ring;512;512;2;Spirit
T;7467132;Icons and symbols;MID;Arcane glyph - square;40;58;2;Arcane,Runic;0.29297,0.44922,0.17969,0.40625
T;7467132;Icons and symbols;MID;Arcane glyph - tall;34;44;2;Arcane,Runic;0.56641,0.69922,0.22266,0.39453
T;7467132;Icons and symbols;MID;Arcane glyph - hook;35;42;2;Arcane,Runic;0.12891,0.26562,0.36719,0.53125
T;7467132;Icons and symbols;MID;Arcane glyph - arrow;38;46;2;Arcane,Runic;0.72266,0.87109,0.36328,0.54297
T;7467132;Icons and symbols;MID;Arcane glyph - triangle frame;97;91;2;Arcane,Runic;0.31641,0.69531,0.48828,0.84375
T;6703422;Spell effects;MID;Arcane lightning;256;256;2;Arcane,Storm
T;1361240;Spell effects;LEG;Arcane meteor flames 1;63;62;2;Arcane;0.69531,0.94141,0.05859,0.30078
T;1361240;Spell effects;LEG;Arcane meteor flames 2;21;24;2;Arcane;0.07031,0.15234,0.13281,0.22656
T;1361240;Spell effects;LEG;Arcane meteor flames 3;32;50;2;Arcane;0.17578,0.30078,0.23047,0.42578
T;950912;Spell effects;WOD;Arcane ribbon streaks;128;64;2;Arcane,Prismatic
T;1536605;Spell effects;LEG;Arcane shard veins;512;512;2;Arcane
T;1712554;Spell effects;BFA;Arcane spiked ring;128;128;2;Arcane
T;1699214;Spell effects;BFA;Arcane tendrils;256;256;2;Arcane
T;1414313;Spell effects;LEG;Artifact rune ring piece;229;224;2;Artifact,Runic;0.52344,0.9707,0.01367,0.45117
T;1414313;Spell effects;LEG;Artifact rune arc;195;196;2;Artifact,Runic;0.06641,0.44727,0.06836,0.45117
T;1414313;Spell effects;LEG;Artifact rune fragment - curved;103;130;2;Artifact,Runic;0.73633,0.9375,0.55469,0.80859
T;1414313;Spell effects;LEG;Artifact rune fragment - small;79;96;3;Artifact,Runic;0.55859,0.71289,0.56445,0.75195
T;1414313;Spell effects;LEG;Artifact rune arc - small;123;112;3;Artifact,Runic;0.12109,0.36133,0.6582,0.87695
T;1414313;Spell effects;LEG;Artifact rune fragment - band;154;69;3;Artifact,Runic;0.57812,0.87891,0.80078,0.93555
T;1041959;Spell effects;WOD;Blood goo;256;256;2;Blood
T;4876501;Spell effects;DF;Blood rune (still);20;27;2;DeathKnight,Blood,Runic;0.19727,0.23633,0.04297,0.14844
T;937567;Spell effects;WOD;Blood splat;256;256;2;Blood
T;1240495;Spell effects;LEG;Blood splats;256;256;2;Blood
T;970568;Spell effects;WOD;Blood splatter radial;256;256;2;Blood
T;2036902;Spell effects;BFA;Blood vortex;512;512;2;Blood
A;animachannel-link-anima-kyrian;Spell effects;SL;Blue anima wisp;128;512;2;Kyrian,Frost;;ADD
A;Azerite-CenterBG-ChannelGlowBar-Filling;Spell effects;BFA;Blue chain glow;143;584;2;Azerite,Arcane
T;7474268;Spell effects;MID;Blue claw marks;512;512;2;Arcane
T;6225211;Spell effects;MID;Blue crack burst;512;512;2;Lightning,Earth
T;7353487;Spell effects;MID;Blue crescent moon;256;256;2;Celestial,Frost
T;7112349;Spell effects;MID;Blue crystal column;512;1024;2;Arcane,Crystal
T;2493172;Spell effects;BFA;Blue energy wave;256;256;2;Frost,Storm
T;1599851;Spell effects;LEG;Blue ghost spirit;256;256;2;Spooky,NightElf;;ADD
T;5757669;Spell effects;TWW;Blue gothic portal;512;512;2;Arcane
A;Soulbinds_Tree_ActivateFX;Spell effects;SL;Blue lattice column;700;1518;2;Arcane,Soulbind,Crystal
T;797477;Spell effects;WOD;Blue lightning crack;256;256;2;Storm,Frost;;ADD
T;1006700;Spell effects;WOD;Blue lightning bolt;218;512;2;Lightning,Storm;0.0293,0.45508,0,1
T;1006700;Spell effects;WOD;Blue lightning beam;185;512;2;Lightning,Storm;0.54492,0.90625,0,1
T;1269899;Spell effects;LEG;Blue lightning strip;256;84;2;Lightning,Storm;0,1,0.04688,0.21094
T;1269899;Spell effects;LEG;Blue lightning strip - jagged;256;77;2;Lightning,Storm;0,1,0.80273,0.95312
T;1728890;Spell effects;LEG;Blue lightning stripe;256;512;2;Arcane,Lightning
T;3188088;Spell effects;SL;Blue ring;1024;1024;2;Kyrian
T;3515176;Spell effects;SL;Blue ring;256;256;2;NightFae
T;2030119;Spell effects;BFA;Blue rock shards;256;256;2;Frost,Arcane
A;ChallengeMode-Runes-BackgroundBurst;Spell effects;LEG;Blue rune burst;300;301;2;Arcane,Frost
T;1315176;Spell effects;LEG;Blue rune circle;256;256;2;Arcane,Frost
T;4662895;Spell effects;DF;Blue rune column - wide;87;501;2;Runic,Frost;0.05469,0.22461,0.00781,0.98633
T;4662895;Spell effects;DF;Blue rune column - pale;77;386;2;Runic,Frost;0.57422,0.72461,0.2168,0.9707
T;4662895;Spell effects;DF;Blue rune column - thin;82;367;2;Runic,Frost;0.34961,0.50977,0.24219,0.95898
T;4662895;Spell effects;DF;Blue rune glyph - swirl;97;101;2;Runic,Frost;0.76562,0.95508,0.02539,0.22266
T;4662895;Spell effects;DF;Blue rune glyph - hook;97;99;2;Runic,Frost;0.76758,0.95703,0.27539,0.46875
T;4662895;Spell effects;DF;Blue rune glyph - fork;101;107;2;Runic,Frost;0.77148,0.96875,0.51562,0.72461
T;4662895;Spell effects;DF;Blue rune glyph - knot;95;100;2;Runic,Frost;0.76758,0.95312,0.76758,0.96289
A;ChallengeMode-Runes-Shockwave;Spell effects;LEG;Blue rune shockwave;206;209;2;Arcane,Frost
T;6383089;Spell effects;MID;Blue shard - wide;184;163;2;Crystal,Frost;0.03125,0.39062,0.05664,0.375
T;6383089;Spell effects;MID;Blue shard - tall;115;203;2;Crystal,Frost;0.71289,0.9375,0.57422,0.9707
T;1322293;Spell effects;LEG;Blue smokefire puff;128;128;2;Frost,Smoke
T;6653700;Spell effects;MID;Blue spirit flames;256;256;2;Spirit,Frost
A;PowerSwirlAnimation-Whirls-Soulbinds;Spell effects;SL;Blue swirl;149;105;2;Frost,Water
T;1321799;Spell effects;LEG;Blue tentacle glow - wide;84;128;3;Void,Arcane;0.10156,0.42969,0,1
T;1321799;Spell effects;LEG;Blue tentacle glow - thin;49;128;3;Void,Arcane;0.67578,0.86719,0,1;ADD
T;1728555;Spell effects;BFA;Blue vortex;512;512;2;Water,Frost
T;1237598;Spell effects;LEG;Blue weapon trail;256;256;2;Arcane,Frost
T;6255026;Spell effects;MID;Blue-pink crescent;256;256;2;Arcane,Celestial
T;5243913;Spell effects;TWW;Bright fel splat;128;128;2;Fel
T;6251895;Spell effects;MID;Bright green swirl;512;512;2;Nature
T;6870709;Spell effects;SL;Broken rune ring;512;512;2;Arcane,Runic
T;5155280;Spell effects;DF;Bronze spiral;512;512;2;Earth,Dragon
T;7456442;Spell effects;MID;Compass star rune ring;512;512;2;Holy,Runic
T;1659437;Spell effects;BFA;Consecration ring;1024;1024;2;Holy,Fire
T;5755612;Spell effects;TWW;Corner swoop (still);197;239;2;Bronze,Gold;0.22168,0.31787,0.12646,0.24316
T;1512929;Spell effects;LEG;Corruption streak;128;64;2;Arcane,Void
T;5155427;Spell effects;DF;Cracked earth burst;512;512;2;Earth,Fire
T;6310602;Spell effects;MID;Cut rune sigil ring;256;256;2;Arcane,Runic
T;1934190;Spell effects;BFA;Cyan lightning bolt;28;124;3;Lightning,Storm;0.32031,0.53906,0.00781,0.97656
T;1934190;Spell effects;BFA;Cyan lightning bolt - zigzag;44;124;3;Lightning,Storm;0.58594,0.92969,0.02344,0.99219
T;5369961;Spell effects;TWW;Cyan orb;512;512;2;Water,Arcane
T;7474264;Spell effects;MID;Cyan spiked ring;256;256;2;Frost,Arcane
T;3511258;Spell effects;SL;Cyan tendrils;512;512;2;NightFae
T;3525421;Spell effects;SL;Cyan tendrils;256;256;2;NightFae,Water
T;3622138;Spell effects;SL;Cyan tendrils;512;512;2;NightFae
T;3154183;Spell effects;SL;Cyan wisp;256;256;2;Kyrian,Water
T;1558866;Spell effects;LEG;Cyan wisp arcs;256;256;2;Arcane,Frost
T;1273157;Spell effects;LEG;Cyan-pink wisp arcs;256;256;2;Arcane,Prismatic
T;929292;Spell effects;WOD;Dark crack burst;256;256;2;Shadow,Earth
T;1315177;Spell effects;LEG;Dark rune circle;256;256;2;Shadow
T;1030368;Spell effects;WOD;Dark vortex;256;256;2;Shadow
T;1601243;Spell effects;LEG;Death and decay rune ring;1024;1024;2;Shadow
T;2565345;Spell effects;BFA;Death spirit wisp;128;256;2;Spooky,Troll
A;animachannel-link-anima-nightfae;Spell effects;SL;Deep blue anima wisp;128;512;2;NightFae,Arcane;;ADD
T;1044136;Spell effects;WOD;Demon rune circle;64;64;2;Runic,Fel,Warlock;;ADD
A;UI-LFG-RoleIcon-DPS-Background;Spell effects;TWW;DPS claw slash backdrop;512;512;2;Blood,Fire
T;2404811;Spell effects;BFA;Earth burst ring;256;256;2;Earth,Fire
T;4234728;Spell effects;DF;Efflorescence blossoms 1;549;851;2;Nature;0.02148,0.55762,0.01758,0.84863;ADD
T;4234728;Spell effects;DF;Efflorescence blossoms 2;461;875;2;Nature;0.52148,0.97168,0.01855,0.87305;ADD
T;1519550;Spell effects;LEG;Efflorescence ring;1024;1024;2;Nature
T;1355384;Spell effects;LEG;Electric shard veins;512;512;2;Lightning
T;1112589;Spell effects;BFA;Empowered seal runes;256;256;2;Arcane,Shadow
T;1112587;Spell effects;BFA;Empowered seal runes alt;256;256;2;Arcane,Shadow
T;4272496;Spell effects;DF;Explosion burst;256;256;2;Fire
T;5788958;Spell effects;DF;Explosion burst;256;256;2;Fire
T;4637451;Spell effects;DF;Faint arcane rune ring;512;512;2;Arcane
T;1777671;Spell effects;LEG;Faint artifact rune ring;512;512;2;Arcane
T;4627227;Spell effects;DF;Faint evoker rune ring;512;512;2;Arcane,Runic
T;3090551;Spell effects;SL;Faint Kyrian fire ring;256;256;2;Kyrian,Fire
T;3090545;Spell effects;SL;Faint Kyrian rune ring;256;256;2;Kyrian,Arcane
T;6382808;Spell effects;SL;Faint pink rune ring;512;512;2;Arcane,Runic
T;2022377;Spell effects;BFA;Feathered ice ring;256;256;2;Frost,Smoke
T;1080485;Spell effects;WOD;Fel burst disc;256;256;2;Fel
T;2144047;Spell effects;BFA;Fel comic burst;256;256;2;Fel
T;2174820;Spell effects;BFA;Fel drip;256;256;2;Fel
T;1377709;Spell effects;LEG;Fel energy burst;128;128;2;Fel;;ADD
T;7702716;Spell effects;MID;Fel fire;256;256;2;Fel
T;838747;Spell effects;WOD;Fel ground crack burst;256;256;2;Fel;;ADD
T;1378577;Spell effects;LEG;Fel lightning 1;51;54;2;Fel,Lightning;0.02734,0.22656,0.09375,0.9375
T;1378577;Spell effects;LEG;Fel lightning 2;57;58;2;Fel,Lightning;0.25781,0.48047,0.0625,0.96875
T;1378577;Spell effects;LEG;Fel lightning 3;54;59;2;Fel,Lightning;0.51953,0.73047,0.0625,0.98438
T;1715261;Spell effects;BFA;Fel lightning bolt;52;239;2;Fel,Lightning;0.78125,0.98438,0.03516,0.96875
T;1715261;Glows and sparks;BFA;Fel soft glow;79;145;3;Fel;0.14062,0.44922,0.23047,0.79688
T;1237415;Spell effects;LEG;Fel lightning bolt;512;512;2;Fel,Storm
T;1471365;Spell effects;LEG;Fel soul cleave streak;128;64;2;Fel
T;1026992;Spell effects;WOD;Fel spiky ring;256;256;2;Fel
T;1115021;Spell effects;LEG;Fel swirl;512;512;2;Fel
T;1387203;Spell effects;LEG;Fel weapon trail;256;256;2;Fel
T;1709338;Spell effects;BFA;Fel wreath ring;256;256;2;Fel
T;902192;Spell effects;WOD;Fiery shockwave arcs;256;256;2;Fire
T;4956908;Spell effects;DF;Fire beam;256;128;2;Fire
T;903986;Spell effects;WOD;Fire breath streaks 1;59;56;2;Fire;0.02344,0.48438,0.02344,0.46094
T;903986;Spell effects;WOD;Fire breath streaks 2;54;58;2;Fire;0.51562,0.9375,0.03125,0.48438
T;903986;Spell effects;WOD;Fire breath streaks 3;57;55;2;Fire;0.03125,0.47656,0.54688,0.97656
T;903986;Spell effects;WOD;Fire breath streaks 4;57;56;2;Fire;0.52344,0.96875,0.53125,0.96875
T;1080482;Spell effects;WOD;Fire burst disc;256;256;2;Fire
T;6355584;Spell effects;MID;Fire column glow;512;512;2;Fire,Holy
T;1455125;Spell effects;LEG;Fire flakes;256;256;2;Fire
T;1720812;Spell effects;BFA;Fire lightning bolt;52;239;2;Fire,Lightning;0.78125,0.98438,0.03516,0.96875
T;1720812;Glows and sparks;BFA;Red soft glow;79;145;3;Fire;0.14062,0.44922,0.23047,0.79688
T;1721760;Spell effects;BFA;Fire rock shards;512;512;2;Fire,Earth
T;4544689;Spell effects;DF;Fire vortex square;512;512;2;Fire,Molten
T;984065;Spell effects;WOD;Fire weapon trail;256;256;2;Fire
T;1576953;Spell effects;LEG;Fire wreath ring;256;256;2;Fire
T;4696499;Spell effects;DF;Flame shapes;512;512;2;Fire
A;Soulbinds_Tree_ActivateFX_Runes1;Spell effects;SL;Floating blue runes;146;476;2;Arcane,Soulbind,Runic
A;Soulbinds_Tree_ActivateFX_Runes2;Spell effects;SL;Floating blue runes tall;128;600;2;Arcane,Soulbind,Runic
T;7113219;Spell effects;MID;Thin rune circle - hexagon;226;226;2;Runic,Arcane;0.5293,0.9707,0.0293,0.4707
T;7113219;Spell effects;MID;Thin rune circle - pentagon;217;216;2;Runic,Arcane;0.03711,0.46094,0.03906,0.46094
T;7113219;Spell effects;MID;Thin rune circle - moons;223;224;2;Runic,Arcane;0.02539,0.46094,0.53906,0.97656
T;7113219;Spell effects;MID;Thin rune circle - octagon;216;216;2;Runic,Arcane;0.53906,0.96094,0.53906,0.96094
T;4662894;Spell effects;DF;Frost crescent ring;512;512;2;Frost
T;7034754;Spell effects;MID;Frost glyph ring;2048;2048;2;Frost
T;1510521;Spell effects;LEG;Frost goo;256;256;2;Frost
T;2490953;Spell effects;BFA;Frost rune burst;512;512;2;Frost,Runic
T;4876501;Spell effects;DF;Frost rune (still);20;27;2;DeathKnight,Frost,Runic;0.67383,0.71289,0.04297,0.14844
T;2543265;Spell effects;BFA;Frost rune star;512;512;2;Frost,Runic
T;4500313;Spell effects;DF;Frost shard vortex;256;256;2;Frost
T;1112510;Spell effects;LEG;Frost trap ice disc;1024;1024;2;Frost
T;1147492;Spell effects;LEG;Frost weapon trail;256;256;2;Frost
T;1372788;Spell effects;LEG;Frostbite ring;512;512;2;Frost
T;2388007;Spell effects;BFA;Ghost wisp;128;256;2;Spooky
T;7442552;Icons and symbols;MID;White glyph - eye;40;56;2;Runic,Arcane;0.29297,0.44922,0.06641,0.28516
T;7442552;Icons and symbols;MID;White glyph - IF;34;45;2;Runic,Arcane;0.56641,0.69922,0.13281,0.30859
T;7442552;Icons and symbols;MID;White glyph - loop;48;53;2;Runic,Arcane;0.125,0.3125,0.27734,0.48438
T;7442552;Icons and symbols;MID;White glyph - hook;38;45;2;Runic,Arcane;0.72266,0.87109,0.27734,0.45312
T;7442552;Spell effects;MID;Glyph pentagon sigil;131;140;2;Runic,Arcane;0.24219,0.75391,0.44141,0.98828
T;5689340;Spell effects;TWW;Gold flame streaks;512;512;2;Gold,Holy
T;877365;Spell effects;WOD;Gold ground cracks;256;256;2;Earth,Holy
A;BossBanner-RedLightning;Spell effects;WOD;Gold lightning;122;118;2;Holy,Gold
T;5706219;Spell effects;TWW;Gold lightning burst;1024;1024;2;Holy,Lightning
T;2012317;Spell effects;BFA;Gold lightning chain 1;256;61;2;Holy,Lightning;0,1,0.00391,0.24219
T;2012317;Spell effects;BFA;Gold lightning chain 2;256;62;2;Holy,Lightning;0,1,0.25391,0.49609
T;2012317;Spell effects;BFA;Gold lightning chain 3;256;63;2;Holy,Lightning;0,1,0.5,0.74609
T;2012317;Spell effects;BFA;Gold lightning chain 4;256;54;2;Holy,Lightning;0,1,0.75781,0.96875
T;5548540;Spell effects;TWW;Gold lightning cracks;256;256;2;Holy,Gold
A;UI-Frame-CypherChoice-FX-LineGlow;Spell effects;DF;Gold line glow;239;512;2;Gold,Titan
T;797908;Spell effects;WOD;Gold splash burst;512;512;2;Holy;;ADD
T;999975;Spell effects;WOD;Gold tendril streaks 1;85;128;2;Holy,Lightning;0.10156,0.43359,0,1
T;999975;Spell effects;WOD;Gold tendril streaks 2;51;128;2;Holy,Lightning;0.67188,0.87109,0,1;ADD
T;1147498;Spell effects;LEG;Gold weapon trail;256;256;2;Holy,Gold
T;1616365;Spell effects;LEG;Gold-blue triple twirl;256;256;2;Gold,Water
T;5363213;Spell effects;TWW;Golden flame crown;512;512;2;Fire,Holy
A;Cast_Standard_GlowLine;Spell effects;DF;Golden swirl streaks;483;244;2;Holy,Gold;;ADD
A;UI-Frame-CypherChoice-FX-Wisps;Spell effects;DF;Golden wisps;232;384;2;Gold,Titan;;ADD
A;animachannel-link-anima-necrolord;Spell effects;SL;Green anima wisp;128;512;2;Necrolord,Nature;;ADD
T;4295956;Spell effects;DF;Green flame column;128;128;2;Fel,Nature
T;1115017;Spell effects;LEG;Green lightning;256;128;2;Lightning,Nature
T;944890;Spell effects;WOD;Green lightning beam;256;128;2;Fel,Lightning
T;1611719;Spell effects;LEG;Green lightning bolt;128;128;2;Nature,Storm;;ADD
T;1117072;Spell effects;LEG;Green liquid splat;1024;1024;2;Fel,Poison
T;6851274;Spell effects;MID;Green orb in web;512;512;2;Fel,Nature
T;1089048;Spell effects;WOD;Green radial splatter;256;256;2;Nature,Poison
T;1868687;Spell effects;BFA;Green ribbon;256;128;2;Fel
T;6247680;Spell effects;MID;Green rune orb;512;512;2;Nature
T;5945935;Spell effects;MID;Green rune ring;256;256;2;Nature,Runic
T;5550868;Spell effects;TWW;Green spiral;512;512;2;Nature
T;6247684;Spell effects;MID;Green spiral ring;512;512;2;Nature,Runic
T;1777095;Spell effects;BFA;Green spirit smoke;256;256;2;Nature,Smoke
T;6035759;Spell effects;MID;Green streaks;256;256;2;Nature
T;1733522;Spell effects;BFA;Green swirl ribbon;512;512;2;Fel,Nature
T;943420;Spell effects;WOD;Green whirl;256;256;2;Nature,Fel
T;1560389;Spell effects;LEG;Green-orange comet;256;64;2;Fel,Fire
T;5170623;Spell effects;TWW;Grey sigil of spite;1024;1024;2;Shadow,Neutral
A;UI-LFG-RoleIcon-Healer-Background;Spell effects;TWW;Healer leaf backdrop;512;512;2;Nature
T;6736362;Spell effects;MID;Heptagram circle;512;512;2;Arcane,Runic
A;talents-animations-heroclass-backgroundrunes;Spell effects;SL;Hero talent rune field;828;399;2;Arcane,Runic;;ADD
T;6020503;Spell effects;MID;Hologram rune ring - hub fragment;229;231;2;Runic,Titan;0.52344,0.9707,0.01367,0.46484
T;6020503;Spell effects;MID;Hologram rune ring - band fragment;195;196;2;Runic,Titan;0.06641,0.44727,0.06836,0.45117
T;6020503;Spell effects;MID;Hologram rune ring - small fragment;103;130;3;Runic,Titan;0.73633,0.9375,0.55469,0.80859
T;1040939;Spell effects;WOD;Holy projection circle;512;512;2;Holy
T;4719247;Spell effects;DF;Holy rune 1 (still);24;28;2;Paladin,Holy,Runic;0.32422,0.37109,0.44531,0.5
T;4719247;Spell effects;DF;Holy rune 2 (still);25;28;2;Paladin,Holy,Runic;0.43359,0.48242,0.02539,0.08008
T;4719247;Spell effects;DF;Holy rune 3 (still);25;25;2;Paladin,Holy,Runic;0.00391,0.05273,0.46875,0.51758
T;4719247;Spell effects;DF;Holy rune 4 (still);23;27;2;Paladin,Holy,Runic;0.71094,0.75586,0.02734,0.08008
T;4719247;Spell effects;DF;Holy rune 5 (still);23;28;2;Paladin,Holy,Runic;0.11133,0.15625,0.0293,0.08398
T;1062609;Spell effects;WOD;Ice cracks;512;512;2;Frost
T;2140513;Spell effects;BFA;Ice crystal shell;128;128;2;Frost,Crystal
T;1108286;Spell effects;LEG;Ice chunk - wide;124;124;2;Frost,Crystal;0.01172,0.49609,0.01172,0.49609
T;1108286;Spell effects;LEG;Ice shard - long;110;111;2;Frost,Crystal;0.53516,0.96484,0.52734,0.96094
T;1108286;Spell effects;LEG;Ice chunk - round;98;114;2;Frost,Crystal;0.07422,0.45703,0.53906,0.98438
T;797923;Spell effects;WOD;Ice splash burst;512;512;2;Frost;;ADD
T;1347689;Spell effects;LEG;Icy ring;256;256;2;Frost
T;1100326;Spell effects;LEG;Icy shockwave ring;128;128;2;Frost,Neutral
T;4397297;Spell effects;DF;Icy spiked ring;256;256;2;Frost
T;3511248;Spell effects;SL;Indigo wisps;256;256;2;NightFae
T;1612606;Spell effects;LEG;Infernal comet red;256;512;2;Fire
T;1465867;Spell effects;LEG;Infernal comet tiger;256;512;2;Fel,Fire
T;3090555;Spell effects;SL;Kyrian fire rune ring;256;256;2;Kyrian,Fire
T;1318631;Spell effects;LEG;Lava crack line;128;1024;2;Molten,Fire
T;3087416;Spell effects;SL;Lava crack orb;256;256;2;Fire,Molten
T;5359715;Spell effects;TWW;Lava crack ring;256;256;2;Fire,Molten
T;4390883;Spell effects;DF;Lava flame column;256;256;2;Fire
T;1355457;Spell effects;LEG;Lava shard veins;512;512;2;Molten,Fire
T;1377712;Spell effects;LEG;Fel rune ring - star;274;280;1;Legion,Fel,Demonic;0,0.26758,0,0.27344;ADD
T;1377712;Spell effects;LEG;Fel rune ring - glyphs;269;270;1;Legion,Fel,Demonic;0.28809,0.55078,0.00977,0.27344
T;1377712;Spell effects;LEG;Fel horn arc;456;519;1;Legion,Fel,Demonic;0.55469,1,0,0.50684
T;1377712;Spell effects;LEG;Fel orb - green;71;73;1;Legion,Fel,Demonic;0.35645,0.42578,0.27637,0.34766;ADD
T;1377712;Spell effects;LEG;Fel orb - amber;73;73;1;Legion,Fel,Demonic;0.42773,0.49902,0.27637,0.34766;ADD
T;1377712;Spell effects;LEG;Fel orb - pale;73;73;1;Legion,Fel,Demonic;0.50098,0.57227,0.27637,0.34766;ADD
T;1377712;Spell effects;LEG;Fel sigil - small amber;59;61;1;Legion,Fel,Demonic;0.4375,0.49512,0.35449,0.41406;ADD
T;1377712;Spell effects;LEG;Fel rune column;236;417;1;Legion,Fel,Demonic;0.00977,0.24023,0.30469,0.71191;ADD
T;1377712;Spell effects;LEG;Fel flame glyph;104;173;1;Legion,Fel,Demonic;0.25488,0.35645,0.27637,0.44531;ADD
T;1377712;Spell effects;LEG;Fel rune cluster;184;184;1;Legion,Fel,Demonic;0.24902,0.42871,0.52637,0.70605;ADD
T;1377712;Spell effects;LEG;Fel line;1024;28;1;Legion,Fel,Demonic;0,1,0.73047,0.75781;ADD
T;1377712;Spell effects;LEG;Fel rune band;1024;181;1;Legion,Fel,Demonic;0,1,0.76562,0.94238;ADD
T;797559;Spell effects;WOD;Lightning beam;256;128;2;Lightning
T;5422448;Spell effects;TWW;Lightning burst;512;512;2;Lightning
T;5319142;Spell effects;TWW;Lightning circle (still);269;409;2;Storm;0.01367,0.14502,0.27539,0.4751
T;797476;Spell effects;WOD;Lightning crack burst;256;256;2;Lightning
T;1311357;Spell effects;LEG;Magenta shockwave ring;128;128;2;Blood,Arcane
T;1471369;Spell effects;LEG;Mana soul cleave streak;128;64;2;Arcane,Frost
T;984946;Spell effects;WOD;Ogre rune ring;512;512;2;Earth,Runic
T;929290;Spell effects;WOD;Orange crack burst;256;256;2;Fire,Earth
T;7414794;Spell effects;MID;Orange flame pillar;256;256;2;Fire;;ADD
T;4627536;Spell effects;DF;Orange spiked ring;256;256;2;Fire
T;1026994;Spell effects;WOD;Orange spiky ring;256;256;2;Fire
T;797906;Spell effects;WOD;Orange splash burst;512;512;2;Fire;;ADD
T;1503337;Spell effects;LEG;Outward sigil of misery;256;256;2;Shadow,Neutral
T;6729109;Spell effects;MID;Pink rune ring;504;503;2;Arcane,Runic;0.01562,1,0.021,0.2666
T;6729109;Icons and symbols;MID;Pink glyph - slash square;196;187;2;Arcane,Runic;0.53125,0.91406,0.30078,0.39209
T;6729109;Icons and symbols;MID;Pink glyph - square and circle;244;395;2;Arcane,Runic;0.01172,0.48828,0.30664,0.49951
T;6729109;Icons and symbols;MID;Pink glyph - circle slash;214;207;2;Arcane,Runic;0.52148,0.93945,0.40137,0.50244
T;6729109;Spell effects;MID;Pink triangle sigil;269;290;1;Arcane,Runic;0.23828,0.76367,0.55566,0.69727
T;6729109;Icons and symbols;MID;Pink glyph - triangle in circle;129;125;2;Arcane,Runic;0.37305,0.625,0.73975,0.80078
T;6729109;Icons and symbols;MID;Pink rune - hook;58;64;3;Arcane,Runic;0.70312,0.81641,0.82324,0.85449
T;6729109;Icons and symbols;MID;Pink rune - wave;50;46;3;Arcane,Runic;0.56836,0.66602,0.82812,0.85059
T;6729109;Icons and symbols;MID;Pink rune - coil;50;57;3;Arcane,Runic;0.30273,0.40039,0.82861,0.85645
T;6729109;Icons and symbols;MID;Pink rune - loop;42;47;3;Arcane,Runic;0.45703,0.53906,0.82959,0.85254
T;6729109;Icons and symbols;MID;Pink rune - cross;50;48;3;Arcane,Runic;0.1582,0.25586,0.83203,0.85547
T;6729109;Spell effects;MID;Pink rune text - tapering;141;155;2;Arcane,Runic;0.59961,0.875,0.86182,0.9375
T;6729109;Spell effects;MID;Pink rune text - block;123;132;2;Arcane,Runic;0.11523,0.35547,0.87939,0.94385
T;6729109;Spell effects;MID;Pink rune text - chevron;129;78;2;Arcane,Runic;0.60938,0.86133,0.93799,0.97607
T;947314;Spell effects;WOD;Poison cloud streak;128;64;2;Poison
T;5503231;Spell effects;TWW;Primordial wave ring;256;256;2;Water,Fire
T;1530596;Spell effects;LEG;Purple goo;256;256;2;Shadow
T;1498809;Spell effects;LEG;Purple radial wave;128;128;2;Arcane
T;1805189;Spell effects;BFA;Purple ribbon;1024;512;2;Void,Arcane
T;6870600;Spell effects;MID;Purple rising flames;512;512;2;Void,Arcane
T;5757674;Spell effects;TWW;Void rune bar - upper;245;118;2;Void,Runic;0.24414,0.72266,0.00586,0.23633;ADD
T;5757674;Spell effects;TWW;Void rune bar - lower;245;130;2;Void,Runic;0.24414,0.72266,0.49414,0.74805;ADD
T;5757674;Icons and symbols;TWW;Void eye glyph;68;94;2;Void,Shadow;0.80859,0.94141,0.76953,0.95312;ADD
T;1392386;Spell effects;LEG;Purple shadow splat;256;256;2;Shadow
T;5456801;Spell effects;TWW;Purple spiked ring;256;256;2;Shadow
T;1237519;Spell effects;LEG;Purple splash burst;512;512;2;Arcane;;ADD
T;803409;Spell effects;WOD;Purple tar splatter;256;256;2;Shadow,Void
T;877041;Spell effects;WOD;Purple toon smoke 1;115;115;2;Arcane;0.03906,0.48828,0.03125,0.48047
T;877041;Spell effects;WOD;Purple toon smoke 2;92;100;2;Arcane;0.57031,0.92969,0.05469,0.44531
T;877041;Spell effects;WOD;Purple toon smoke 3;110;124;2;Arcane;0.55469,0.98438,0.46484,0.94922
T;877041;Spell effects;WOD;Purple toon smoke 4;103;89;2;Arcane;0.04688,0.44922,0.57031,0.91797
T;5869158;Spell effects;TWW;Purple void sphere;512;512;2;Void,Arcane
A;ArtifactsFX-Whirls-Purple;Spell effects;LEG;Purple whirls;76;76;2;Arcane
A;animachannel-link-anima-Venthyr-zhCN;Spell effects;SL;Red anima wisp;128;512;2;Venthyr,Blood;;ADD
A;animachannel-link-anima-venthyr;Spell effects;SL;Red anima wisp;128;512;2;Venthyr,Blood;;ADD
T;6226140;Spell effects;MID;Red claw marks;512;512;2;Blood
A;Start-VersusSplash;Spell effects;WOD;Red claw slashes;217;212;2;Blood,Fire
T;1560393;Spell effects;LEG;Red claw swipes;256;128;2;Blood
T;1778143;Spell effects;LEG;Red dark burst;256;256;2;Blood,Shadow
T;1381687;Spell effects;LEG;Red lightning bolt;233;512;2;Fire,Lightning,Blood;0.01562,0.4707,0,1
T;1381687;Spell effects;LEG;Red glow column;193;512;2;Fire,Blood;0.53906,0.91602,0,1
T;1391599;Spell effects;LEG;Red lightning;256;128;2;Lightning,Blood
T;1381689;Spell effects;LEG;Red nightmare crackle;256;256;2;Blood,Storm;;ADD
T;6006481;Spell effects;MID;Red rift orb;512;512;2;Blood
T;2741617;Spell effects;BFA;Red rune ring;512;512;2;Blood
T;2175450;Spell effects;BFA;Red rune ring set;128;128;2;Runic,Fire,Warlock;;ADD
T;1778212;Spell effects;LEG;Red shadow stripe;256;512;2;Blood,Shadow
T;1602397;Spell effects;LEG;Red spiky ring;256;256;2;Blood,Fire
T;1371278;Spell effects;LEG;Red swirl;512;512;2;Blood
T;3307745;Spell effects;SL;Red thorn lines;256;256;2;Venthyr,Blood
T;2817454;Spell effects;BFA;Red void hole;256;256;2;Fire,Void
T;7034752;Spell effects;MID;Remorseless winter runes;2048;2048;2;Frost
A;CovenantSanctum-Renown-Anima-Kyrian;Spell effects;SL;Renown Anima Kyrian;706;155;2;Kyrian
A;CovenantSanctum-Renown-Anima-Necrolord;Spell effects;SL;Renown Anima Necrolord;706;155;2;Necrolord
A;CovenantSanctum-Renown-Anima-Nightfae;Spell effects;SL;Renown Anima Nightfae;706;155;2;NightFae
A;CovenantSanctum-Renown-Anima-Venthyr;Spell effects;SL;Renown Anima Venthyr;706;155;2;Venthyr
A;covenantsanctum-renown-anima-venthyr-zhcn;Spell effects;SL;renown anima venthyr;706;155;2;Venthyr
A;CovenantSanctum-Reservoir-Idle-Necrolord-Pulse;Spell effects;SL;Reservoir Idle Necrolord Pulse;256;256;2;Necrolord
A;CovenantSanctum-Reservoir-Idle-Necrolord-Veins;Spell effects;SL;Reservoir Idle Necrolord Veins;256;256;2;Necrolord
A;CovenantSanctum-Reservoir-Idle-NightFae-Spiral1;Spell effects;SL;Reservoir Idle Night Fae Spiral1;256;256;2;NightFae
A;CovenantSanctum-Reservoir-Idle-NightFae-Spiral2;Spell effects;SL;Reservoir Idle Night Fae Spiral2;256;256;2;NightFae
A;CovenantSanctum-Reservoir-Idle-NightFae-Spiral3;Spell effects;SL;Reservoir Idle Night Fae Spiral3;256;256;2;NightFae
T;6871792;Spell effects;MID;Rose swirl;256;256;2;Neutral,Nature
T;1659410;Spell effects;BFA;Rough white ring;1024;1024;2;Smoke,Neutral
T;6870708;Spell effects;SL;Rune ring;512;512;2;Arcane,Runic
T;1399831;Spell effects;LEG;Scepter of Sargeras trail;256;256;2;Shadow,Arcane
T;4558792;Spell effects;DF;Scorching plume;512;512;2;Fire
T;1674995;Spell effects;BFA;Shadow portal holes 1;111;112;2;Shadow,Void;0.52344,0.95703,0.01953,0.45703
T;1674995;Spell effects;BFA;Shadow portal holes 2;109;108;2;Shadow,Void;0.04297,0.46875,0.03125,0.45312
T;1674995;Spell effects;BFA;Shadow portal holes 3;111;102;2;Shadow,Void;0.03125,0.46484,0.55078,0.94922
T;1674995;Spell effects;BFA;Shadow portal holes 4;112;106;2;Shadow,Void;0.53906,0.97656,0.53125,0.94531
T;1612595;Spell effects;LEG;Shadowflame puff;128;128;2;Shadow,Fire
T;979042;Spell effects;WOD;Shadowmoon rune circle;512;512;2;Void,Runic
T;6735898;Spell effects;MID;Shattered glass;512;512;2;Frost,Crystal
A;Azerite-CenterBG-ChannelGlowBar-Effect;Spell effects;BFA;Silver smoke swirl;128;128;2;Azerite,Arcane;;ADD
A;AzeriteFX-Whirls;Spell effects;BFA;Smoke spiral;149;105;2;Neutral
A;PowerSwirlAnimation-Whirls;Spell effects;SL;Smoke swirl;149;105;2;Neutral
T;942238;Spell effects;WOD;Smokefire puff;128;128;2;Fire,Smoke
T;955829;Spell effects;WOD;Solar twirl;512;512;2;Holy,Fire
T;1447047;Spell effects;LEG;Soul cleave streak;128;64;2;Shadow
T;4715163;Spell effects;DF;Soul (still);33;41;2;Warlock,Shadow,Spooky;0.26953,0.33398,0.03516,0.19531
T;4715163;Spell effects;DF;Soul shard deplete (still);20;25;2;Warlock,Shadow;0.7207,0.75977,0.47266,0.57031
T;1259902;Spell effects;LEG;Spiked fire ring;256;256;2;Fire,Blood
T;1030360;Spell effects;WOD;Spiral vortex;512;512;2;Neutral
T;1280594;Spell effects;LEG;Stormstrike lightning trail;256;256;2;Lightning
T;1384412;Spell effects;LEG;Purple glow ring;99;100;2;Nightborne,Arcane;0.01172,0.39844,0,0.39062;ADD
T;1384412;Spell effects;LEG;Purple glow ring - left half;49;100;2;Nightborne,Arcane;0.42188,0.61328,0,0.39062;ADD
T;1384412;Spell effects;LEG;Purple glow ring - right half;49;100;2;Nightborne,Arcane;0.61719,0.80859,0,0.39062;ADD
T;1384412;Bars and fills;LEG;Purple gradient;46;100;3;Nightborne,Arcane;0.82031,1,0,0.39062
T;1384412;Spell effects;LEG;Purple glow arcs and line A;59;97;2;Nightborne,Arcane;0.03125,0.26172,0.41406,0.79297;ADD
T;1384412;Spell effects;LEG;Purple glow arcs and line B;17;150;2;Nightborne,Arcane;0.3125,0.37891,0.40625,0.99219;ADD
T;1384412;Spell effects;LEG;Purple glow arcs and line C;60;52;2;Nightborne,Arcane;0.03125,0.26562,0.78906,0.99219;ADD
T;1384412;Icons and symbols;LEG;Suramar shield runes - set 1 A;39;55;2;Nightborne,Runic;0.42188,0.57422,0.40625,0.62109;ADD
T;1384412;Icons and symbols;LEG;Suramar shield runes - set 1 B;42;49;2;Nightborne,Runic;0.43359,0.59766,0.61328,0.80469;ADD
T;1384412;Icons and symbols;LEG;Suramar shield runes - set 1 C;38;46;2;Nightborne,Runic;0.42578,0.57422,0.80859,0.98828;ADD
T;1384412;Icons and symbols;LEG;Suramar shield runes - set 2 A;47;48;2;Nightborne,Runic;0.61719,0.80078,0.40625,0.59375;ADD
T;1384412;Icons and symbols;LEG;Suramar shield runes - set 2 B;36;50;2;Nightborne,Runic;0.66016,0.80078,0.60547,0.80078;ADD
T;1384412;Icons and symbols;LEG;Suramar shield runes - set 2 C;37;46;2;Nightborne,Runic;0.625,0.76953,0.80078,0.98047;ADD
T;1384412;Icons and symbols;LEG;Suramar shield runes - set 3 A;43;44;2;Nightborne,Runic;0.82031,0.98828,0.42969,0.60156;ADD
T;1384412;Icons and symbols;LEG;Suramar shield runes - set 3 B;41;51;2;Nightborne,Runic;0.82031,0.98047,0.60156,0.80078;ADD
T;5550870;Spell effects;TWW;Swirl ring;512;512;2;Storm
A;ArtifactsFX-Whirls;Spell effects;LEG;Swirling whirls;76;76;2;Neutral,Fire
A;ArtifactsFX-Whirls-Neutral;Spell effects;LEG;Swirling whirls;67;76;2;Neutral,Fire
A;UI-LFG-RoleIcon-Tank-Background;Spell effects;TWW;Tank shield backdrop;512;512;2;Metal,Frost
T;5936805;Spell effects;TWW;Teal lightning bolt;512;512;2;Nature,Lightning
T;4637443;Spell effects;DF;Thin rune circle;512;512;2;Arcane
T;6225627;Spell effects;MID;Thin rune circle;512;512;2;Arcane
T;7034753;Spell effects;MID;Thin winter rune circle;2048;2048;2;Frost
T;5274232;Spell effects;TWW;Thorn ring;512;512;2;Nature
T;4533350;Spell effects;DF;Thorned red ring;512;512;2;Fire,Dragon
T;4381250;Spell effects;DF;Tidal spikes;256;256;2;Water,Frost
T;1723061;Spell effects;LEG;Titan ground crack;512;512;2;Titan,Frost
T;1725206;Spell effects;LEG;Titan light pillar;256;256;2;Holy,Titan
A;ui-frame-genericplayerchoice-titanlines-glow;Spell effects;TWW;Titan lines glow;295;512;2;Titan,Gold
T;3028322;Spell effects;SL;Toxic fumes;512;128;2;Poison,Fel
T;4876501;Spell effects;DF;Unholy rune (still);20;27;2;DeathKnight,Plague,Runic;0.91211,0.95117,0.04297,0.14844
A;!CovenantSanctum-Reservoir-Idle-Venthyr-Strands;Spell effects;SL;Venthyr shadow strands;512;512;2;Venthyr,Shadow
A;_CovenantSanctum-Reservoir-Idle-Venthyr-Strands2;Spell effects;SL;Venthyr shadow strands;512;512;2;Venthyr,Shadow
T;6197863;Spell effects;MID;Vertical lightning bolt;128;512;2;Lightning
T;5738821;Spell effects;TWW;Violet flame pillar;256;256;2;Arcane;;ADD
T;1147494;Spell effects;LEG;Violet weapon trail;256;256;2;Shadow
T;7414792;Spell effects;MID;Void core on cracked stone;512;512;2;Void
T;6104963;Spell effects;MID;Void crack;512;1024;2;Void,Shadow
T;2125648;Spell effects;BFA;Void cracks;256;256;2;Void
T;2817455;Spell effects;BFA;Void eye burst;512;512;2;Void,Fire
T;7323782;Spell effects;MID;Void flame drips;512;512;2;Void,Arcane
T;1503332;Spell effects;LEG;Void goo;256;256;2;Void
T;7787447;Spell effects;MID;Void hole with cracks;512;512;2;Void
T;2123258;Spell effects;BFA;Void hot trail;256;256;2;Void,Arcane
T;3070854;Spell effects;SL;Void tendril cluster;256;512;2;Void,Shadow
T;1713538;Spell effects;BFA;Void tendril field;512;512;2;Void
T;3308409;Spell effects;SL;Void tentacles;512;512;2;Void,Water
T;7701669;Spell effects;MID;Void umbra orb;512;512;2;Void,Shadow
A;NavalMap-CircleGlowTrails;Spell effects;WOD;White circular glow trails;255;255;2;Neutral,Arcane;;ADD
T;796539;Spell effects;WOD;White lightning tree;512;512;2;Lightning,Neutral
T;3260465;Spell effects;SL;White spirit wings;128;128;2;Spooky,Holy
T;2499874;Spell effects;BFA;White swirl;256;256;2;Neutral
T;3487835;Spell effects;SL;White swirl lines;256;256;2;Venthyr,Neutral
T;3580871;Spell effects;SL;White swirl vortex;512;512;2;Neutral,Storm
T;1134056;Spell effects;LEG;Wispy spiral ring;256;256;2;Neutral
T;1624802;Spell effects;LEG;Yellow comic burst;256;256;2;Holy,Lightning
T;1303246;Spell effects;LEG;Yellow lightning;256;128;2;Lightning,Holy
T;7713999;Spell effects;MID;Yellow lightning burst;256;256;2;Lightning,Holy
T;774555;Spell effects;WOD;Yellow tentacle glow;256;256;2;Void,OldGod;;ADD
T;5045210;Spell effects;DF;Arcane shock (still);25;25;3;Arcane,Mage;0.41211,0.46094,0.0625,0.16016
T;6043556;Spell effects;MID;Arcane wisps;512;512;3;Arcane
A;animachannel-link-anima-black;Spell effects;SL;Black anima wisp;128;512;3;Shadow
T;7701530;Spell effects;MID;Black hole orb;256;256;3;Void
T;796535;Spell effects;WOD;Black lightning branch;512;512;3;Shadow,Storm
T;1907778;Spell effects;BFA;Black lightning web;256;256;3;Shadow
T;1278143;Spell effects;LEG;Black smoke puff;204;208;3;Smoke,Shadow;0.04688,0.44531,0.04102,0.44727
T;1278143;Spell effects;LEG;Black smoke puff - wide;213;206;3;Smoke,Shadow;0.51953,0.93555,0.53125,0.93359
T;1379072;Spell effects;LEG;Blood ring;128;128;3;Blood
T;797167;Spell effects;WOD;Blood spatter;256;256;3;Blood
T;2120758;Spell effects;BFA;Blood tumor cells;512;512;3;Blood;;ADD
T;4493333;Spell effects;DF;Blue bracket arcs;512;512;3;Frost
T;4902602;Spell effects;DF;Blue combo slash (still);50;53;3;Rogue,Frost;0.43555,0.48438,0.01758,0.06934
T;6181861;Spell effects;MID;Blue comet;256;128;3;Frost
T;797927;Spell effects;WOD;Blue crackle burst;512;512;3;Storm,Frost;;ADD
T;7967627;Spell effects;MID;Blue energy wisps 1;108;118;3;Arcane,Storm;0.03516,0.45703,0.01562,0.47656
T;7967627;Spell effects;MID;Blue energy wisps 2;93;118;3;Arcane,Storm;0.59375,0.95703,0.01562,0.47656
T;7967627;Spell effects;MID;Blue energy wisps 3;106;120;3;Arcane,Storm;0.04688,0.46094,0.51562,0.98438
T;7967627;Spell effects;MID;Blue energy wisps 4;115;118;3;Arcane,Storm;0.51172,0.96094,0.51562,0.97656
T;5656645;Spell effects;TWW;Blue flame;256;256;3;Frost,Arcane
T;2976003;Spell effects;BFA;Blue flame edge;128;128;3;Frost,Arcane
T;1847774;Spell effects;BFA;Blue flame edges;256;256;3;Frost,Arcane
T;3025758;Spell effects;SL;Blue glyph ring;256;256;3;Frost,Arcane
T;4090238;Spell effects;SL;Blue lightning;128;128;3;Storm,Frost
T;1941047;Spell effects;BFA;Blue lightning bolt;128;512;3;Frost,Storm
T;6225073;Spell effects;MID;Blue lightning (still);95;195;3;Storm;0.5293,0.71484,0.07812,0.45898
T;6735671;Spell effects;MID;Blue lightning vein - long;512;285;2;Lightning,Storm;0,1,0.42188,0.97852
T;6735671;Spell effects;MID;Blue lightning vein - short;243;136;2;Lightning,Storm;0,0.47461,0.09961,0.36523
T;1799923;Spell effects;BFA;Blue ribbon;512;256;3;Frost,Shadow
T;1706018;Spell effects;BFA;Blue spark burst 1;102;105;3;Frost;0.04688,0.44531,0.03906,0.44922
T;1706018;Spell effects;BFA;Blue spark burst 2;107;99;3;Frost;0.52344,0.94141,0.05078,0.4375
T;1706018;Spell effects;BFA;Blue spark burst 3;107;104;3;Frost;0.51953,0.9375,0.53125,0.9375
T;1706018;Spell effects;BFA;Blue spark burst 4;102;94;3;Frost;0.04297,0.44141,0.57031,0.9375
T;3180259;Spell effects;SL;Blue strand;256;256;3;Kyrian
T;2916946;Spell effects;BFA;Blue streaks;256;256;3;Frost
T;3578485;Spell effects;SL;Blue streaks;256;256;3;NightFae
T;3578488;Spell effects;SL;Blue swoosh;256;256;3;NightFae
T;796154;Spell effects;WOD;Blue lightning bolt - forked;202;246;2;Lightning,Storm;0.08203,0.47656,0.01367,0.49414;ADD
T;796154;Spell effects;WOD;Blue lightning bolt - branching;202;206;2;Lightning,Storm;0.08203,0.47656,0.58789,0.99023;ADD
T;2030528;Spell effects;BFA;Blue void flame puff;128;128;3;Void,Arcane
T;1980939;Spell effects;BFA;Blue water streaks;256;256;3;Water,Frost;;ADD
T;1954169;Spell effects;BFA;Blue web crackle;512;512;3;Frost,Storm
T;4624321;Spell effects;DF;Blue wind streak;256;128;3;Frost,Storm
T;4904837;Spell effects;DF;Bright fire beam;256;256;3;Fire,Holy
T;4550246;Spell effects;DF;Bronze breath arc;256;256;3;Bronze
T;4547787;Spell effects;DF;Bronze time wisps;512;512;3;Bronze
T;5371769;Spell effects;TWW;Brushy white ring;512;512;3;Neutral
T;4744156;Spell effects;DF;Chi wind (still);27;22;3;Monk,Eastern;0.46094,0.56641,0.05469,0.14062
T;4883273;Spell effects;DF;Claw slash (still);22;26;3;Druid,Blood;0.41406,0.5,0.04297,0.14453
T;7154843;Spell effects;SL;Colored wisp - crossing arcs;279;294;3;Arcane,Prismatic;0.54883,0.82129,0.0459,0.33301
T;7154843;Spell effects;SL;Colored wisp - S curve;377;248;3;Arcane,Prismatic;0.03809,0.40625,0.59961,0.8418
T;7154843;Spell effects;SL;Colored wisp - twin arcs;248;404;3;Arcane,Prismatic;0.60254,0.84473,0.51758,0.91211
T;2820823;Spell effects;BFA;Cosmic flicker veins;256;256;3;Arcane,Celestial
T;6860500;Spell effects;MID;Crescent slash;512;512;3;Neutral
T;7117780;Spell effects;MID;Cyan beam;256;256;3;Frost
T;1954597;Spell effects;BFA;Cyan energy loop;256;256;3;Frost,Storm
T;1893771;Spell effects;BFA;Cyan witch smoke;256;256;3;Frost,Arcane;;ADD
T;2000389;Spell effects;BFA;Cyan zigzag lightning 1;256;61;3;Storm,Frost;0,1,0.00391,0.24219
T;2000389;Spell effects;BFA;Cyan zigzag lightning 2;256;62;3;Storm,Frost;0,1,0.25391,0.49609
T;2000389;Spell effects;BFA;Cyan zigzag lightning 3;256;63;3;Storm,Frost;0,1,0.5,0.74609
T;2000389;Spell effects;BFA;Cyan zigzag lightning 4;256;54;3;Storm,Frost;0,1,0.75781,0.96875
T;1140324;Spell effects;LEG;Dark crack decal;1024;1024;3;Earth
T;4741767;Spell effects;DF;Dark purple streaks;512;512;3;Void
T;3096697;Spell effects;SL;Dark shard - wide;105;98;3;Shadow,Void;0.03516,0.44531,0.01562,0.39844
T;3096697;Spell effects;SL;Dark shard - star;69;83;3;Shadow,Void;0.64453,0.91406,0.07422,0.39844
A;eyeofthejailer-state0-transitionglow2;Spell effects;SL;Dark smoke puff;111;118;3;Shadow,Maw
T;4631562;Spell effects;DF;Essence fill (still);20;13;3;Evoker,Arcane;0.16211,0.20117,0.5,0.55078
T;3059023;Spell effects;SL;Blue wisp arc - crossed;206;70;3;Frost,Arcane;0.07812,0.88281,0.06641,0.20312
T;3059023;Spell effects;SL;Blue wisp arc - swoop;173;82;3;Frost,Arcane;0.15625,0.83203,0.58008,0.74023
T;3187529;Spell effects;SL;Faint blue ring;1024;1024;3;Kyrian
T;3154729;Spell effects;SL;Faint Kyrian frost ring;256;256;3;Kyrian,Frost
T;3187541;Spell effects;SL;Faint ring;1024;1024;3;Kyrian
T;3511247;Spell effects;SL;Faint ring;1024;1024;3;NightFae
T;6043557;Spell effects;MID;Faint rune ring;512;512;3;Arcane,Runic
T;4391877;Spell effects;DF;Faint sigil ring;256;256;3;Neutral
T;7880168;Spell effects;SL;Faint soulbind wisp;64;128;3;Kyrian,Spirit
T;3187535;Spell effects;SL;Faint spiked ring;1024;1024;3;Kyrian
T;3595332;Spell effects;SL;Faint wisp;1024;1024;3;NightFae
T;1693092;Spell effects;BFA;Feathered white ring;512;512;3;Neutral
T;5554690;Spell effects;TWW;Fel flame strip;128;128;3;Fel
T;1377713;Spell effects;LEG;Fel lightning bolt;256;1024;3;Fel
T;1674675;Spell effects;BFA;Fel lightning strip 1;121;112;3;Fel,Storm;0.25781,0.49414,0.01562,0.89062
T;1674675;Spell effects;BFA;Fel lightning strip 2;125;95;3;Fel,Storm;0.50195,0.74609,0.01562,0.75781
T;1674675;Spell effects;BFA;Fel lightning strip 3;95;79;3;Fel,Storm;0.75781,0.94336,0.02344,0.64062
T;1674675;Spell effects;BFA;Fel lightning strip 4;116;110;3;Fel,Storm;0.01562,0.24219,0.11719,0.97656
T;1674675;Spell effects;BFA;Fel lightning strip 5;27;32;3;Fel,Storm;0.9375,0.99023,0.34375,0.59375
T;1716132;Spell effects;BFA;Fel spark burst 1;102;105;3;Fel;0.04688,0.44531,0.03906,0.44922
T;1716132;Spell effects;BFA;Fel spark burst 2;107;99;3;Fel;0.52344,0.94141,0.05078,0.4375
T;1716132;Spell effects;BFA;Fel spark burst 3;107;104;3;Fel;0.51953,0.9375,0.53125,0.9375
T;1716132;Spell effects;BFA;Fel spark burst 4;102;94;3;Fel;0.04297,0.44141,0.57031,0.9375
T;1674658;Spell effects;BFA;Fel spark (still);101;114;3;Fel;0.02148,0.21875,0.01172,0.23438
T;5243777;Spell effects;TWW;Fel streak;256;128;3;Fel
T;5170358;Spell effects;TWW;Fel wisps;256;256;3;Fel
A;Fyrakk_Exolode_FX;Spell effects;TWW;Fire burst;65;71;3;Fire
T;6389568;Spell effects;TWW;Fire comet;256;256;3;Fire,Gold
T;2147148;Spell effects;BFA;Fire flare;256;256;3;Fire
T;5305510;Spell effects;TWW;Fire flicker tile;256;256;3;Fire
T;1612637;Spell effects;LEG;Fire lightning bolt;256;1024;3;Fire
T;2470969;Spell effects;BFA;Fire ribbon;256;128;3;Fire
T;1706015;Spell effects;BFA;Fire spark burst 1;104;105;3;Fire;0.04297,0.44922,0.03906,0.44922
T;1706015;Spell effects;BFA;Fire spark burst 2;108;98;3;Fire;0.51953,0.94141,0.05078,0.43359
T;1706015;Spell effects;BFA;Fire spark burst 3;108;105;3;Fire;0.51562,0.9375,0.52734,0.9375
T;1706015;Spell effects;BFA;Fire spark burst 4;103;95;3;Fire;0.03906,0.44141,0.57031,0.94141
T;4715190;Spell effects;DF;Fire streak;256;128;3;Fire
T;6234917;Spell effects;MID;Fire streaks 1;217;50;3;Fire;0.14062,0.98828,0.02734,0.22266
T;6234917;Spell effects;MID;Fire streaks 2;234;46;3;Fire;0.05078,0.96484,0.28125,0.46094
T;6234917;Spell effects;MID;Fire streaks 3;201;47;3;Fire;0.03516,0.82031,0.53906,0.72266
T;6234917;Spell effects;MID;Fire streaks 4;167;47;3;Fire;0.02344,0.67578,0.77734,0.96094
T;1612618;Spell effects;LEG;Fireball;128;64;3;Fire
T;1612640;Spell effects;LEG;Fireball;256;128;3;Fire
T;7566969;Spell effects;MID;Flowing lines;512;512;3;Neutral
T;3308413;Spell effects;SL;Frost bolt;128;128;3;Frost
T;2490952;Icons and symbols;BFA;Frost glyph - hook;102;140;2;Frost,Runic;0.14453,0.34375,0.09766,0.37109
T;2490952;Icons and symbols;BFA;Frost glyph - wave;186;96;2;Frost,Runic;0.55664,0.91992,0.13867,0.32617
T;2490952;Icons and symbols;BFA;Frost glyph - curl;107;148;2;Frost,Runic;0.6582,0.86719,0.5918,0.88086
T;2490952;Icons and symbols;BFA;Frost glyph - swoosh;133;83;2;Frost,Runic;0.08984,0.34961,0.67578,0.83789
T;1599853;Spell effects;LEG;Ghost face - wail;79;125;2;Spooky,Spirit;0.07031,0.37891,0.00391,0.49219;ADD
T;1599853;Spell effects;LEG;Ghost face - scream;87;125;2;Spooky,Spirit;0.55469,0.89453,0.00391,0.49219;ADD
T;1737948;Glows and sparks;BFA;Blue soft orb;28;107;3;Arcane,Spirit;0.02344,0.24219,0.14844,0.98438;ADD
T;1737948;Spell effects;BFA;Ghostly blue wisp;68;107;2;Spirit,Arcane;0.41406,0.94531,0.14844,0.98438;ADD
T;1560071;Spell effects;LEG;Glass shard - plain;86;89;3;Crystal,Neutral;0.11719,0.45312,0.06641,0.41406;ADD
T;1560071;Spell effects;LEG;Glass shard - cracked;77;96;3;Crystal,Neutral;0.62109,0.92188,0.54688,0.92188;ADD
T;6941273;Spell effects;SL;Glassy ribbon;1024;512;3;Arcane,Frost
T;2397744;Spell effects;BFA;Gold beam;256;128;3;Gold,Holy
A;NavalMap-Alliance-Highlight;Spell effects;WOD;Gold coastline glow;449;351;3;Holy,Gold
T;1601641;Spell effects;LEG;Gold comet;256;128;3;Gold
T;1890078;Spell effects;BFA;Gold crackle strip;1024;256;3;Gold,Storm
T;7571003;Spell effects;MID;Gold fireball;256;128;3;Fire,Gold
T;5662846;Spell effects;TWW;Gold glowing cracks;256;256;3;Holy,Gold
T;1706240;Spell effects;BFA;Gold spark burst 1;104;105;3;Gold,Holy;0.04297,0.44922,0.03906,0.44922
T;1706240;Spell effects;BFA;Gold spark burst 2;108;98;3;Gold,Holy;0.51953,0.94141,0.05078,0.43359
T;1706240;Spell effects;BFA;Gold spark burst 3;108;105;3;Gold,Holy;0.51562,0.9375,0.52734,0.9375
T;1706240;Spell effects;BFA;Gold spark burst 4;103;95;3;Gold,Holy;0.03906,0.44141,0.57031,0.94141
T;1889610;Spell effects;BFA;Gold streaks 1;233;101;3;Fire,Gold;0.06641,0.97656,0.02344,0.41797
T;1889610;Spell effects;BFA;Gold streaks 2;205;107;3;Fire,Gold;0.16797,0.96875,0.52344,0.94141
T;2318849;Spell effects;BFA;Gold streaks 1;229;26;3;Gold,Fire;0.06641,0.96094,0.07812,0.17969
T;2318849;Spell effects;BFA;Gold streaks 2;238;35;3;Gold,Fire;0.02734,0.95703,0.30469,0.44141
T;2318849;Spell effects;BFA;Gold streaks 3;241;36;3;Gold,Fire;0.01562,0.95703,0.55469,0.69531
T;2318849;Spell effects;BFA;Gold streaks 4;228;36;3;Gold,Fire;0.04688,0.9375,0.80859,0.94922
T;2151557;Spell effects;BFA;Gold web burst;512;512;3;Gold,Storm
T;1711156;Spell effects;BFA;Gold web crackle;512;512;3;Gold,Storm
T;2469219;Spell effects;BFA;Gold web crackle;256;256;3;Gold,Storm
T;4393212;Spell effects;DF;Golden fire wisps;256;256;3;Gold,Fire
T;6247682;Spell effects;MID;Gray swirl;512;512;3;Neutral
T;6851266;Spell effects;MID;Green bolt;128;128;3;Fel
T;1623893;Spell effects;LEG;Green comet;256;128;3;Fel
T;1716476;Spell effects;BFA;Green comet streak;256;128;3;Fel
T;5493108;Spell effects;TWW;Green crystal wave;256;256;3;Nature,Crystal
T;1087287;Spell effects;WOD;Green deathfire burst;256;256;3;Fel;;ADD
T;5688748;Spell effects;TWW;Green flame strip;256;256;3;Fel,Nature
T;1560382;Spell effects;LEG;Green magic cloud;256;256;3;Nature
T;5551949;Spell effects;TWW;Green ring glyphs (still);71;70;3;Nature,Runic;0.55664,0.69531,0.05273,0.18945
T;1026991;Spell effects;WOD;Green spiral ring;256;256;3;Nature;;ADD
T;3521946;Spell effects;SL;Green streak;256;128;3;Necrolord
T;3521952;Spell effects;SL;Green streak;256;128;3;Necrolord
T;3641127;Spell effects;SL;Green swoosh;256;256;3;Necrolord
T;6851276;Spell effects;MID;Green wisps;256;256;3;Fel
T;878924;Spell effects;WOD;Grey twirl;512;512;3;Neutral
T;4956913;Spell effects;DF;Hellbeam streak;256;128;3;Fire,Blood
T;2486685;Spell effects;BFA;Ice beam;256;256;3;Frost
T;3511279;Spell effects;SL;Indigo wisps;512;512;3;NightFae
A;Priest-InsanityOverlay;Spell effects;LEG;Insanity purple wisp;55;36;3;Void
T;2490950;Spell effects;BFA;Jaina swirl ring;512;512;3;Frost,Arcane
T;5425311;Spell effects;TWW;Light radial wisps 1;353;254;3;Holy;0.01172,0.70117,0,0.49609
T;5425311;Spell effects;TWW;Light radial wisps 2;183;246;3;Holy;0.64062,0.99805,0.00781,0.48828
T;5425311;Spell effects;TWW;Light radial wisps 3;255;226;3;Holy;0.50195,1,0.5293,0.9707
T;5425311;Spell effects;TWW;Light radial wisps 4;246;225;3;Holy;0.00391,0.48438,0.54883,0.98828
T;5503264;Spell effects;TWW;Light streams;256;256;3;Holy
A;plunderstorm-stormbar-BGRight;Spell effects;TWW;Lightning cell;56;56;3;Frost,Storm
A;wowlabs_minimapvoid-ring-single_lighting_1;Spell effects;TWW;Lightning crackle ring;1000;1000;3;Storm
T;5319151;Spell effects;TWW;Lightning strike (still);291;108;3;Storm;0.00684,0.29102,0.28516,0.33789
T;4505534;Spell effects;DF;Lightning veins;128;128;3;Storm
T;7648984;Spell effects;MID;Liquid splash;256;256;3;Neutral
T;5409076;Spell effects;TWW;Mana heart rings (still);227;227;3;Holy,Gold;0.01465,0.23633,0.0293,0.47266
T;1719593;Spell effects;BFA;Orange comet streak;256;128;3;Fire
A;UI-CooldownManager-PandemicFX-Bar;Spell effects;MID;Orange splat;380;380;3;Fire
T;5911389;Spell effects;TWW;Orange zigzag;256;128;3;Fire,Storm
T;6100373;Spell effects;MID;Pink beam;256;128;3;Arcane
T;6703413;Spell effects;MID;Pink beam bar;256;128;3;Arcane
T;4215710;Spell effects;DF;Pink blue flame strip;256;256;3;Arcane,Frost
A;Fyrakk_Flame_Trail;Spell effects;TWW;Pink flame trail;52;161;3;Fire,Dragon
T;6794715;Spell effects;MID;Pink lightning - short;243;136;2;Arcane,Lightning;0,0.47461,0.09961,0.36523
T;6794715;Spell effects;MID;Pink lightning - forked;199;169;2;Arcane,Lightning;0.61133,1,0.07227,0.40234
T;6794715;Spell effects;MID;Pink lightning - long;512;285;2;Arcane,Lightning;0,1,0.42188,0.97852
T;1712347;Spell effects;BFA;Pink lightning bolt;64;256;3;Arcane
T;6438160;Spell effects;MID;Pink lightning bolt;128;512;3;Arcane,Storm
T;6043552;Spell effects;MID;Pink stream;256;256;3;Arcane
T;1733526;Spell effects;BFA;Plain thin ring;256;256;3;Neutral
T;1601652;Spell effects;LEG;Purple comet;256;128;3;Arcane
T;1716480;Spell effects;BFA;Purple comet;256;128;3;Arcane
T;6181857;Spell effects;MID;Purple comet;256;128;3;Arcane,Void
A;Insanity-DrippyPurple1;Spell effects;LEG;Purple insanity drip;49;33;3;Void
A;Insanity-DrippyPurple2;Spell effects;LEG;Purple insanity drip;49;29;3;Void
T;3061971;Spell effects;SL;Purple lightning beam;512;256;3;Arcane,Storm
T;2510369;Spell effects;BFA;Purple lightning cloud;256;256;3;Arcane,Storm
T;4741763;Spell effects;DF;Purple shield wall;512;512;3;Void,Arcane
T;1762999;Spell effects;BFA;Purple spark burst 1;104;105;3;Arcane;0.04297,0.44922,0.03906,0.44922
T;1762999;Spell effects;BFA;Purple spark burst 2;108;98;3;Arcane;0.51953,0.94141,0.05078,0.43359
T;1762999;Spell effects;BFA;Purple spark burst 3;108;105;3;Arcane;0.51562,0.9375,0.52734,0.9375
T;1762999;Spell effects;BFA;Purple spark burst 4;103;95;3;Arcane;0.03906,0.44141,0.57031,0.94141
T;3070852;Spell effects;SL;Purple tendrils;256;256;3;Arcane
T;6310144;Spell effects;MID;Purple tendrils;512;512;3;Arcane,Storm
T;2395657;Spell effects;BFA;Radial ground cracks;512;512;3;Earth
T;6020790;Spell effects;MID;Rainbow crescent;256;128;3;Arcane
T;1259903;Spell effects;LEG;Ray shockwave ring;256;256;3;Neutral
T;1385933;Spell effects;LEG;Red claw slashes;256;256;3;Nature,Blood
T;4902602;Spell effects;DF;Red combo slash (still);48;51;3;Rogue,Blood;0.35254,0.39941,0.27246,0.32227
T;1778135;Spell effects;LEG;Red energy strings;256;256;3;Blood;;ADD
T;4390755;Spell effects;DF;Red flame block;512;512;3;Fire,Blood
T;7638940;Spell effects;MID;Red flame strip;512;512;3;Fire,Blood
T;2175444;Spell effects;BFA;Red shadow mist;256;256;3;Fire,Shadow
T;3235745;Spell effects;SL;Red streak;256;128;3;Venthyr
T;3235749;Spell effects;SL;Red streak;256;128;3;Venthyr
T;3288087;Spell effects;SL;Red streak;256;128;3;Venthyr
T;4272524;Spell effects;DF;Red swirl;256;256;3;Fire,Blood
T;3307747;Spell effects;SL;Red swoosh;256;256;3;Venthyr
T;3487839;Spell effects;SL;Red-black streak;256;128;3;Venthyr
T;3396183;Spell effects;SL;Smoke ring;256;256;3;Necrolord
T;3556470;Spell effects;SL;Smoke ring 1;42;37;3;Necrolord;0.25391,0.41797,0.0625,0.20703
T;3556470;Spell effects;SL;Smoke ring 2;94;90;3;Necrolord;0.55859,0.92578,0.08203,0.43359
T;3556470;Spell effects;SL;Smoke ring 3;29;40;3;Necrolord;0.06641,0.17969,0.13281,0.28906
T;3556470;Spell effects;SL;Smoke ring 4;68;38;3;Necrolord;0.07812,0.34375,0.30078,0.44922
T;3556470;Spell effects;SL;Smoke ring 5;89;95;3;Necrolord;0.06641,0.41406,0.55469,0.92578
T;3556470;Spell effects;SL;Smoke ring 6;88;97;3;Necrolord;0.58594,0.92969,0.54297,0.92188
T;4876472;Spell effects;DF;Smoke ring;256;256;3;Shadow
T;5635868;Spell effects;TWW;Smoke ring;256;256;3;Neutral
T;5546991;Spell effects;TWW;Smoke rose ring;256;256;3;Smoke,Neutral
T;5727904;Spell effects;TWW;Smoke swirl;1024;1024;3;Neutral
T;5544906;Spell effects;TWW;Smoke tendrils;1024;1024;3;Neutral
T;7515613;Spell effects;MID;Smoke wisps 1;108;105;3;Neutral;0.5625,0.98438,0.04297,0.45312
T;7515613;Spell effects;MID;Smoke wisps 2;95;102;3;Neutral;0.13281,0.50391,0.06641,0.46484
T;7515613;Spell effects;MID;Smoke wisps 3;106;102;3;Neutral;0.05078,0.46484,0.56641,0.96484
T;7515613;Spell effects;MID;Smoke wisps 4;111;99;3;Neutral;0.54688,0.98047,0.58984,0.97656
T;1711161;Spell effects;BFA;Soft smoke puffs 1;114;117;3;Neutral;0.02734,0.47266,0.03125,0.48828;ADD
T;1711161;Spell effects;BFA;Soft smoke puffs 2;117;117;3;Neutral;0.51562,0.97266,0.03125,0.48828;ADD
T;1711161;Spell effects;BFA;Soft smoke puffs 3;114;108;3;Neutral;0.02734,0.47266,0.51172,0.93359;ADD
T;1711161;Spell effects;BFA;Soft smoke puffs 4;117;108;3;Neutral;0.51562,0.97266,0.51172,0.93359;ADD
T;7880172;Spell effects;SL;Soulbind arc;256;256;3;Kyrian,Spirit
T;7880167;Spell effects;SL;Soulbind teal wisps;256;256;3;Kyrian,Spirit
T;7259239;Spell effects;MID;Spiky light arc;512;256;3;Holy
T;1601199;Spell effects;LEG;Spiky white burst;256;256;3;Neutral
T;4697878;Spell effects;DF;Spiky white burst;256;256;3;Neutral
T;7608706;Spell effects;MID;Spiky white ring;256;256;3;Neutral
T;1084467;Spell effects;WOD;Spiral rings;256;256;3;Neutral
T;1893765;Spell effects;BFA;Spirit burst;512;512;3;Neutral,Spooky
T;5274179;Spell effects;TWW;Stylized tan flames;512;512;3;Earth
T;1541423;Spell effects;LEG;Teal crystal spike;256;256;3;Crystal,Frost
T;2574116;Spell effects;BFA;Teal flame edge;128;128;3;Nature,Water
T;1471367;Spell effects;LEG;Teal incense smoke;128;128;3;Frost,Spooky
T;3521984;Spell effects;SL;Teal streak;256;128;3;Necrolord
T;5871886;Spell effects;TWW;Teal wisps;256;128;3;Nature
T;7136984;Spell effects;SL;Thin white wisp - double curve;279;294;3;Neutral,Smoke;0.54883,0.82129,0.0459,0.33301
T;7136984;Spell effects;SL;Thin white wisp - S curve;251;306;3;Neutral,Smoke;0.10547,0.35059,0.07617,0.375
T;7136984;Spell effects;SL;Thin white wisp - long sweep;377;248;3;Neutral,Smoke;0.03809,0.40625,0.59961,0.8418
T;7139321;Spell effects;SL;Pale ribbon wisp - hook;217;245;3;Spirit;0.58594,0.79785,0.06836,0.30762
T;7139321;Spell effects;SL;Pale ribbon wisp - torn;242;241;3;Spirit;0.0918,0.32812,0.60449,0.83984
T;6856844;Spell effects;MID;Titan console lightning 1;78;74;3;Storm,Titan;0.00586,0.1582,0.01172,0.30078
T;6856844;Spell effects;MID;Titan console lightning 2;81;78;3;Storm,Titan;0.1582,0.31641,0,0.30469
T;6856844;Spell effects;MID;Titan console lightning 3;160;157;3;Storm,Titan;0.31641,0.62891,0.00781,0.62109
T;6856844;Spell effects;MID;Titan console lightning 4;84;80;3;Storm,Titan;0.4668,0.63086,0,0.3125
T;6856844;Spell effects;MID;Titan console lightning 5;82;78;3;Storm,Titan;0,0.16016,0.3125,0.61719
T;6856844;Spell effects;MID;Titan console lightning 6;21;20;3;Storm,Titan;0.19531,0.23633,0.44141,0.51953
T;6856844;Spell effects;MID;Titan console lightning 7;38;48;3;Storm,Titan;0.24219,0.31641,0.43359,0.62109
T;6856844;Spell effects;MID;Titan console lightning 8;26;22;3;Storm,Titan;0.42188,0.47266,0.52734,0.61328
T;7488547;Ornaments;MID;Void feather - broad;175;178;3;Void,Shadow;0.07031,0.41211,0.05078,0.39844
T;7488547;Ornaments;MID;Void feather - slim;214;80;3;Void,Shadow;0.54883,0.9668,0.125,0.28125
T;3184448;Spell effects;BFA;Void spiral;256;256;3;Void
T;2817459;Spell effects;BFA;Void tear streaks;128;128;3;Void
T;892476;Spell effects;WOD;Water bubble ring;256;256;3;Water
T;4397277;Spell effects;DF;Water ring splash;256;256;3;Water
T;5409098;Spell effects;TWW;Wavy energy strands;256;256;3;Neutral,Storm
T;1093456;Spell effects;WOD;Whirlwind arc;256;256;3;Fire
T;1355568;Spell effects;LEG;Whirlwind arc red;256;256;3;Fire,Blood
T;1611708;Spell effects;LEG;Whirlwind arc violet;256;256;3;Shadow
T;803896;Spell effects;WOD;White arc wave;256;256;3;Neutral
T;1729550;Spell effects;LEG;White cleave slash;512;512;3;Neutral
T;2123264;Spell effects;BFA;White comet;256;128;3;Neutral
T;2480174;Spell effects;BFA;White comet;256;128;3;Neutral
T;1778012;Spell effects;BFA;White comet streak;512;128;3;Neutral
T;6383090;Spell effects;MID;White flame wisps;256;256;3;Neutral
T;1699213;Spell effects;BFA;White flash shapes 1;115;234;3;Neutral;0.02344,0.24805,0.01758,0.47461
T;1699213;Spell effects;BFA;White flash shapes 2;126;218;3;Neutral;0.52344,0.76953,0.0332,0.45898
T;1699213;Spell effects;BFA;White flash shapes 3;108;227;3;Neutral;0.5332,0.74414,0.52539,0.96875
T;1699213;Spell effects;BFA;White flash shapes 4;130;201;3;Neutral;0.01562,0.26953,0.56836,0.96094
T;2388513;Spell effects;BFA;White lightning bolt;128;512;3;Storm,Frost
T;1116807;Bars and fills;LEG;White lightning strand - thin;256;63;3;Lightning,Neutral;0,1,0.01562,0.26172;ADD
T;1116807;Bars and fills;LEG;White lightning strand - double;256;56;3;Lightning,Neutral;0,1,0.32812,0.54688;ADD
T;1116807;Bars and fills;LEG;White lightning strand - thick;256;98;3;Lightning,Neutral;0,1,0.60156,0.98438;ADD
T;2022294;Spell effects;BFA;White lightning tile;128;128;3;Storm
T;6703418;Spell effects;MID;White rising flames;512;512;3;Holy
T;959097;Spell effects;WOD;White shockwave arcs;128;128;3;Neutral
T;2406378;Spell effects;BFA;White spirit flame;128;256;3;Holy
T;1525568;Spell effects;LEG;White surf;512;512;3;Water,Neutral
A;UI-HUD-RotationHelper-Active-FX-Mask-2x;Spell effects;MID;White swirl arc;128;128;3;Neutral,Arcane
T;2495178;Spell effects;BFA;White swirl lines;512;512;3;Neutral
T;2490954;Spell effects;BFA;White swirl ribbon;512;512;3;Neutral
T;7323779;Spell effects;MID;White vortex swirl;256;256;3;Neutral
T;1559754;Spell effects;LEG;White wind dashes;256;256;3;Storm;;ADD
T;1000650;Spell effects;WOD;White wisp arcs;256;256;3;Neutral
T;3511244;Spell effects;SL;White wisps;256;256;3;NightFae
T;959099;Spell effects;WOD;Wind streaks;256;256;3;Neutral
T;915931;Spell effects;WOD;Wind swirl ring;256;256;3;Storm
T;7467146;Spell effects;MID;Yellow lightning circle (still);136;206;3;Storm,Gold;0.0127,0.14551,0.27441,0.47559
T;774557;Spell effects;WOD;Yellow tentacle glow thin;256;256;3;Void,OldGod;;ADD
T;1385938;Ornaments;LEG;Apotheosis golden wing;512;512;1;Gold,Angelic
A;Relic-Arcane-TraitBG;Ornaments;LEG;Arcane relic ring;120;120;1;Arcane,Artifact
A;lemixArtifact-node-infinite;Ornaments;LEG;Artifact node infinite;103;103;1;Artifact,Metal
T;979604;Ornaments;WOD;Maple leaf - red and gold;63;60;3;Nature;0,0.49219,0.01562,0.48438
T;979604;Ornaments;WOD;Maple leaf - green;64;128;3;Nature;0.5,1,0,1
T;4493332;Ornaments;DF;Barrier rosette filigree;1024;1024;1;Arcane,Neutral
T;1592486;Ornaments;LEG;Blizzard rune mandala;512;512;1;Frost,Runic,Mage;;ADD
A;Relic-Blood-TraitBG;Ornaments;LEG;Blood relic ring;120;120;1;Blood,Artifact
A;BossBanner-TopFillagree;Ornaments;WOD;Boss skull spike crest;176;74;1;Spooky,Blood
T;1589532;Ornaments;LEG;Fel demon horns;512;512;1;Fel,Demonic
A;Relic-Fel-TraitBG;Ornaments;LEG;Fel relic ring;120;120;1;Fel,Artifact
A;Relic-Fire-TraitBG;Ornaments;LEG;Fire relic ring;120;120;1;Fire,Artifact
T;5738857;Ornaments;TWW;Blue-violet blossom;56;58;1;Nature;0.03125,0.46875,0.02344,0.47656
T;5738857;Ornaments;TWW;Lavender blossom;60;59;1;Nature;0.50781,0.97656,0.02344,0.48438
T;5738857;Ornaments;TWW;Yellow star blossom;54;54;1;Nature;0.03125,0.45312,0.53906,0.96094
T;5738857;Ornaments;TWW;Blue blossom;57;59;1;Nature;0.52344,0.96875,0.52344,0.98438
T;1400790;Ornaments;LEG;Pale blue blossom;57;65;2;Nature;0.17578,0.28711,0,0.12695
T;1400790;Ornaments;LEG;Yellow dandelion;90;96;2;Nature,Holy;0.39062,0.56641,0.01562,0.20312
T;1400790;Ornaments;LEG;Grass tuft;118;166;3;Nature;0.75586,0.98633,0.01367,0.33789
T;1400790;Ornaments;LEG;Blue blossom;63;64;2;Nature;0.08984,0.21289,0.1875,0.3125
T;1400790;Ornaments;LEG;Green flowering plant;235;297;2;Nature;0.1582,0.61719,0.21484,0.79492
T;1400790;Ornaments;LEG;Lavender blossom;67;62;2;Nature,Arcane;0.16992,0.30078,0.41992,0.54102
T;1400790;Ornaments;LEG;Blue flower stalk;107;249;2;Nature;0.78906,0.99805,0.51367,1
T;1400790;Ornaments;LEG;Purple pansy;90;94;2;Nature,Arcane;0.37891,0.55469,0.79883,0.98242
T;1400790;Ornaments;LEG;Blue star flower;77;73;2;Nature,Frost;0.00781,0.1582,0.84766,0.99023
A;Relic-Frost-TraitBG;Ornaments;LEG;Frost relic ring;120;120;1;Frost,Artifact
A;ChallengeMode-Runes-GlowSmall;Ornaments;LEG;Glowing rune ring;261;260;1;Arcane,Runic
A;ChallengeMode-Runes-GlowLarge;Ornaments;LEG;Glowing rune ring large;392;391;1;Arcane,Runic
A;Adventure-Mission-Gold-Dragon;Ornaments;WOD;Gold dragon ring;97;93;1;Dragon,Gold
A;parchmentpopup-filigree;Ornaments;BFA;Gold filigree corner swirl;185;152;1;Gold
T;7579007;Ornaments;MID;Gold filigree scroll;128;512;1;Holy,Gold
A;Artifacts-CrestRune-Gold;Ornaments;LEG;Gold rune crest circle;203;204;1;Arcane,Gold
T;4505563;Ornaments;DF;Golden fern curl;512;512;1;Nature,Gold,Dream
T;4505563;Ornaments;DF;Golden fern leaf;94;306;1;Nature,Gold,Dream;0.80469,0.98828,0,0.59766
T;1032627;Ornaments;WOD;Golden guardian wing;512;256;1;Holy,Kyrian
T;6701060;Ornaments;MID;Golden thorn branch;490;89;2;Nature,Gold;0.01562,0.97266,0.00879,0.0957
T;6701060;Ornaments;MID;Golden leaf cluster;323;309;2;Nature,Gold;0.00391,0.63477,0.21094,0.5127
T;6701060;Ornaments;MID;Golden leaf - upright;152;319;2;Nature,Gold;0.00586,0.30273,0.53223,0.84375
T;6701060;Ornaments;MID;Golden leaf - sideways;265;108;2;Nature,Gold;0.05078,0.56836,0.86719,0.97266
A;titleprestige-wings;Ornaments;LEG;Golden wings;277;327;1;Gold,Angelic
A;UI-HUD-ActionBar-Gryphon-Left;Ornaments;DF;Gryphon left;178;167;1;Alliance,Metal
A;UI-HUD-ActionBar-Gryphon-Right;Ornaments;DF;Gryphon right;178;167;1;Alliance,Metal
A;Relic-Holy-TraitBG;Ornaments;LEG;Holy relic ring;120;120;1;Holy,Artifact
A;Relic-Iron-TraitBG;Ornaments;LEG;Iron relic ring;120;120;1;Metal,Artifact
A;ChallengeMode-RuneBG;Ornaments;LEG;Keystone rune circle;710;710;1;Runic,Neutral
T;3717870;Ornaments;SL;Kyrian wing;256;128;1;Kyrian
A;Relic-Life-TraitBG;Ornaments;LEG;Life relic ring;120;120;1;Nature,Artifact
A;hud-MainMenuBar-gryphon;Ornaments;BFA;Main bar stone gryphon;128;76;1;Dragon,Stone
T;7758158;Ornaments;MID;Pink lily;53;54;3;Nature,Painted;0.04688,0.46094,0.07031,0.49219
T;7758158;Ornaments;MID;Pink blossom;49;49;3;Nature,Painted;0.54688,0.92969,0.09375,0.47656
T;7758158;Ornaments;MID;Orange lily;53;54;3;Nature,Painted;0.04688,0.46094,0.55469,0.97656
T;7758158;Ornaments;MID;Orange blossom;49;49;3;Nature,Painted;0.54688,0.92969,0.57812,0.96094
T;1368952;Ornaments;LEG;Paladin warding rune ring;256;256;1;Runic,Holy,Paladin,Arcane;;ADD
A;runecarving-frame;Ornaments;SL;Runecarving chained rune circle;448;454;1;Shadowlands,Runic
A;runecarving-frame-center-lit;Ornaments;SL;Runecarving chained rune circle;448;454;1;Shadowlands,Runic
A;runecarving-frame-runes;Ornaments;SL;Runecarving chained rune circle;448;454;1;Shadowlands,Runic
A;runecarving-frame-runes-lit;Ornaments;SL;Runecarving chained rune circle;448;454;1;Shadowlands,Runic
A;runecarving-frame-upgrade-center-lit;Ornaments;SL;Runecarving chained rune circle;448;454;1;Shadowlands,Runic
T;999864;Ornaments;WOD;Runic script ring;256;256;1;Runic,Arcane;;ADD
A;Relic-Shadow-TraitBG;Ornaments;LEG;Shadow relic ring;120;120;1;Shadow,Void,Artifact
A;Dragonflight-DragonHeadLeft;Ornaments;DF;Silver dragon head;160;74;1;Dragonflight,Dragon
A;Dragonflight-DragonHeadRight;Ornaments;DF;Silver dragon head;160;74;1;Dragonflight,Dragon
A;CovenantChoice-Celebration-Content-Soulbind;Ornaments;SL;Soulbind blue glyph diamond;140;138;1;Kyrian,Arcane
A;ChallengeMode-Runes-Small;Ornaments;LEG;Teal rune ring;248;248;1;Arcane,Runic
A;ChallengeMode-Runes-Large;Ornaments;LEG;Teal rune ring large;381;381;1;Arcane,Runic
A;Azerite-TitanBG-GearRank2;Ornaments;BFA;Titan gear ring;500;500;1;Titan,Stone
A;heartofazeroth-orb-activated;Ornaments;BFA;Titan rune orb;800;800;1;Titan,Arcane,Runic;;ADD
T;1252243;Ornaments;LEG;Void tentacles 1;69;25;1;Void,Spooky;0,0.26953,0.67969,0.77734
T;1252243;Ornaments;LEG;Void tentacles 2;63;32;1;Void,Spooky;0.26562,0.51172,0.67969,0.80469
A;Relic-Water-TraitBG;Ornaments;LEG;Water relic ring;120;120;1;Water,Artifact
A;Relic-Wind-TraitBG;Ornaments;LEG;Wind relic ring;120;120;1;Storm,Artifact
T;7498575;Ornaments;MID;Winged crest ornament;1024;1024;1;Holy,Angelic
A;UI-HUD-ActionBar-Wyvern-Left;Ornaments;DF;Wyvern left;178;167;1;Horde,Metal
A;UI-HUD-ActionBar-Wyvern-Right;Ornaments;DF;Wyvern right;178;167;1;Horde,Metal
T;1723114;Ornaments;BFA;Alliance banner;108;522;2;Alliance,Horde;0,0.42188,0,0.50977
T;1723114;Ornaments;BFA;Horde banner;108;522;2;Alliance,Horde;0.41406,0.83594,0,0.50977
T;1064789;Ornaments;WOD;Alliance blue flag banner;512;512;2;Alliance
T;1332392;Ornaments;LEG;Alliance gold flag banner;512;512;2;Alliance,Gold
T;1332416;Ornaments;LEG;Alliance green flag banner;512;512;2;Alliance,Nature
A;warboard-header-alliance;Ornaments;BFA;Alliance lion header;708;210;2;Alliance,Gold
T;1595060;Ornaments;LEG;Alliance tree banner;256;256;2;Alliance,NightElf,Gold
A;UI-Frame-Alliance-Header;Ornaments;BFA;Alliance winged crest header;315;134;2;Alliance,Gold
A;Artifacts-MageArcane-BG-rune;Ornaments;LEG;Arcane Mage faded crest;204;204;2;Mage,Arcane,Artifact
T;1500070;Ornaments;LEG;Arcane wing;256;128;2;Arcane
A;lemixArtifact-node-infinite-disabled;Ornaments;LEG;Artifact node infinite disabled;103;103;2;Artifact,Metal
T;2751332;Ornaments;BFA;Autumn leaf;128;128;2;Nature
T;1273166;Ornaments;LEG;Autumn leaf - orange;204;178;3;Nature;0.55273,0.95117,0.07422,0.42188
T;1273166;Ornaments;LEG;Autumn leaf - bright veined;167;185;3;Nature;0.57227,0.89844,0.55859,0.91992
A;Azerite-CenterBG-3Ranks;Ornaments;BFA;Azerite chain pylon;354;520;2;Azerite,Titan
A;azsharawards-lines;Ornaments;BFA;Azshara ward lines;178;129;2;Naga,Water
A;UI-Achievement-Guild-Flag;Ornaments;SL;Banner shape;74;131;2;Neutral
T;5738855;Ornaments;TWW;Green succulent;61;59;3;Nature;0.00781,0.48438,0.02344,0.48438
T;5738855;Ornaments;TWW;Yellow leaf sprig;50;54;3;Nature;0.5625,0.95312,0.03906,0.46094
T;5738855;Ornaments;TWW;Blue flower sprig;50;58;3;Nature;0.05469,0.44531,0.50781,0.96094
T;5738855;Ornaments;TWW;Purple thistle sprig;51;60;3;Nature;0.55469,0.95312,0.51562,0.98438
T;5753741;Ornaments;DF;Black horned crest;512;512;2;Dragon,Shadow
T;1720810;Ornaments;BFA;Blizzard rune mandala v2;512;512;2;Frost,Runic,Mage;;ADD
T;7758161;Ornaments;MID;Tumbling blossom (still);51;55;2;Nature,Eastern;0.13867,0.23828,0.00195,0.10938
T;1454901;Ornaments;LEG;Blue faction banner;86;129;2;Pandaren,Alliance,Horde;0.16797,0.50391,0.22656,0.73047
T;1454901;Ornaments;LEG;Red faction banner;86;129;2;Pandaren,Alliance,Horde;0.49609,0.83203,0.22656,0.73047
T;4696762;Ornaments;DF;Blue crystal shard - wide;184;163;2;Crystal,Frost;0.03125,0.39062,0.05664,0.375
T;4696762;Ornaments;DF;Blue crystal shard - tall;115;203;2;Crystal,Frost;0.71289,0.9375,0.57422,0.9707
T;4696762;Ornaments;DF;Blue crystal shard - flat;177;109;2;Crystal,Frost;0.07422,0.41992,0.74219,0.95508
T;1571606;Ornaments;LEG;Blue gem stones (still);100;97;2;Crystal,Frost;0.29492,0.49023,0.06055,0.25
T;5493152;Ornaments;TWW;Bone - long;109;118;3;Undead,Spooky;0.56641,0.99219,0.01562,0.47656
T;5493152;Ornaments;TWW;Bone - claw shaped;114;94;3;Undead,Spooky;0.05078,0.49609,0.03125,0.39844
T;5493152;Ornaments;TWW;Bone - curved rib;106;116;3;Undead,Spooky;0.5625,0.97656,0.52344,0.97656
A;BossBanner-BottomFillagree;Ornaments;WOD;Boss banner bottom filigree;66;28;2;Spooky,Blood
A;BossBanner-LeftFillagree;Ornaments;WOD;Boss banner thorn wing;72;40;2;Spooky,Blood
A;BossBanner-RightFillagree;Ornaments;WOD;Boss banner thorn wing;72;40;2;Spooky,Blood
A;ui-hud-boss-dragon-center;Ornaments;MID;Boss dragon ornament;190;24;2;Dragon,Gold
A;islands-queue-prop-compass;Ornaments;BFA;Brass compass;300;297;2;Naval,Gold
A;collections-background-corner;Ornaments;WOD;Bronze corner bracket;90;67;2;Metal
A;Garr_InfoBoxBorder-FiligreeCorner;Ornaments;WOD;Bronze filigree corner;87;101;2;Wood,Metal
A;collections-background-filagree;Ornaments;WOD;Bronze filigree corner;151;109;2;Gold
A;dragonriding_sgvigor_decor_bronze;Ornaments;DF;Bronze vigor wing;117;151;2;Dragon,Metal
A;LoadingScreen-LeftInner;Ornaments;SL;Carved gold pillar;121;500;2;Gold,Wood
A;majorfaction-celebration-centaur;Ornaments;DF;Centaur faction crest bar;235;110;2;Dragonflight,Tribal
A;BattleBar-EndCap;Ornaments;WOD;Clawed bar endcap;127;125;2;Dragon
A;AdventureMap-combatally-clouds;Ornaments;LEG;Cloud stone ring;117;95;2;Stone,Eastern
A;heartofazeroth-animation-ring-constellation;Ornaments;SL;Constellation lines;600;600;2;Celestial
T;1586224;Ornaments;LEG;Coral sprig - teal;126;113;2;Water,Naga;0.50391,0.99609,0.54688,0.98828
T;1586224;Ornaments;LEG;Coral sprig - red;118;126;3;Water,Naga;0.50391,0.96484,0.00391,0.49609
T;1586224;Ornaments;LEG;Coral sprig - dark;109;113;3;Water,Shadow;0.02734,0.45312,0.04688,0.48828
T;1586224;Ornaments;LEG;Coral sprig - blue;96;123;3;Water,Naga;0.06641,0.44141,0.49609,0.97656
T;1379071;Ornaments;LEG;Red flame puff (still);51;53;2;Festive,Blood;0.63867,0.73828,0.13477,0.23828
T;3578472;Ornaments;SL;Dark antler shape;1024;1024;2;NightFae
T;7411597;Ornaments;MID;Dark crystal - lavender facet;471;500;2;Crystal,Shadow;0.02637,0.48633,0.00879,0.49707
T;7411597;Ornaments;MID;Dark crystal - wedge;482;460;2;Crystal,Shadow;0.5127,0.9834,0.02832,0.47754
T;7411597;Ornaments;MID;Dark crystal - tall;340;481;2;Crystal,Shadow;0.60742,0.93945,0.51465,0.98438
T;4505564;Ornaments;DF;Dark fern curl;512;512;1;Nature,Dream,Shadow
T;4505564;Ornaments;DF;Dark fern leaf;94;306;1;Nature,Dream,Shadow;0.80469,0.98828,0,0.59766
T;6701061;Ornaments;MID;Dark thorn branch;490;89;2;Nature,Shadow;0.01562,0.97266,0.00879,0.0957
T;6701061;Ornaments;MID;Dark leaf cluster;323;309;2;Nature,Shadow;0.00391,0.63477,0.21094,0.5127
T;6701061;Ornaments;MID;Dark leaf - upright;152;319;2;Nature,Shadow;0.00586,0.30273,0.53223,0.84375
T;6701061;Ornaments;MID;Dark leaf - sideways;265;108;2;Nature,Shadow;0.05078,0.56836,0.86719,0.97266
A;ChallengeMode-Runes-BackgroundCoverGlow;Ornaments;LEG;Dark rune disc;276;275;2;Arcane,Stone
A;dragonriding_sgvigor_decor_dark;Ornaments;DF;Dark vigor wing;117;151;2;Dragon,Shadow
A;legionmission-landingpage-background-deathknight;Ornaments;LEG;Death Knight embossed crest;229;184;2;DeathKnight,ClassHall
A;legionmission-landingpage-background-demonhunter;Ornaments;LEG;Demon Hunter embossed crest;230;236;2;DemonHunter,ClassHall
A;Artifacts-DemonHunter-BG-rune;Ornaments;LEG;Demon Hunter faded crest;270;270;2;DemonHunter,Fel,Artifact
A;plunderstorm-actionbar-topper-attack;Ornaments;TWW;Diamond sword topper;160;96;2;Plunderstorm,Metal
A;Fyrakk_Shadow;Ornaments;TWW;Dragon silhouette;104;81;2;Dragon,Shadow
T;4510300;Ornaments;DF;Dragon swirl ring;512;512;2;Dragon,Neutral
A;majorfaction-celebration-dream;Ornaments;DF;Dream faction crest bar;235;110;2;Nature,Dragonflight
A;legionmission-landingpage-background-druid;Ornaments;LEG;Druid embossed crest;230;219;2;Druid,ClassHall
A;Artifacts-Druid-BG-rune;Ornaments;LEG;Druid faded crest;220;220;2;Druid,Nature,Celestial,Artifact
A;majorfaction-celebration-expedition;Ornaments;DF;Expedition faction crest bar;235;110;2;Dragonflight
T;3590176;Ornaments;SL;Faint antler outline;256;256;2;NightFae
A;ChallengeMode-Runes-GlowBurstLarge;Ornaments;LEG;Faint rune ring;234;234;2;Arcane,Runic
T;1728524;Ornaments;BFA;Fairy wing outline;128;256;2;Nature,NightFae
T;5385871;Ornaments;TWW;Fern frond;404;179;2;Nature;0,0.78906,0.01172,0.36133
T;5385871;Ornaments;TWW;Grass tuft;180;261;3;Nature;0.05273,0.4043,0.48828,0.99805
T;5385871;Ornaments;TWW;Yellow flower sprig;123;285;2;Nature;0.52148,0.76172,0.4082,0.96484
A;themed-scenario-pattern-background-2x;Ornaments;MID;Filigree line;604;100;2;Gold,Regal
T;5738744;Ornaments;TWW;Leafy branch;70;101;2;Nature;0,0.27344,0,0.39453
T;5738744;Ornaments;TWW;Blue flower stalks;73;134;2;Nature;0.54297,0.82812,0.00781,0.53125
T;5738744;Ornaments;TWW;Periwinkle blossom;34;33;2;Nature,Arcane;0.46484,0.59766,0.44531,0.57422
T;5738744;Ornaments;TWW;Yellow blossom;32;32;2;Nature;0.28516,0.41016,0.51953,0.64453
T;5738744;Ornaments;TWW;Purple aster bunch;69;119;2;Nature,Arcane;0.67969,0.94922,0.52734,0.99219
T;5738744;Ornaments;TWW;Green succulent;70;70;2;Nature;0,0.27344,0.57031,0.84375
T;5738744;Ornaments;TWW;Pink daisy bunch;97;104;2;Nature,Festive;0.30469,0.68359,0.58594,0.99219
T;5738744;Ornaments;TWW;Magenta blossom;41;39;2;Nature,Arcane;0.00391,0.16406,0.84766,1
T;5738744;Ornaments;TWW;Pale blue blossom;36;36;2;Nature,Frost;0.19141,0.33203,0.85156,0.99219
T;5607410;Ornaments;TWW;Frost crystal shard - short;292;85;2;Frost,Crystal;0.05273,0.62305,0.04492,0.21094
T;5607410;Ornaments;TWW;Frost crystal shard - long;386;85;2;Frost,Crystal;0.00977,0.76367,0.54492,0.71094
A;Artifacts-DeathKnightFrost-BG-Rune;Ornaments;LEG;Frost Death Knight faded crest;204;204;2;DeathKnight,Frost,Artifact
T;1706017;Ornaments;BFA;Frost petal;128;128;2;Frost
T;4214291;Ornaments;DF;Geometric line web;512;512;2;Neutral
T;2458591;Ornaments;BFA;White gem;27;33;2;Gnome,Tech;0.01562,0.12109,0.46875,0.59766
T;2458591;Ornaments;BFA;Red gem;49;50;2;Gnome,Tech;0.12891,0.32031,0.40234,0.59766
T;2458591;Ornaments;BFA;Yellow gem;49;48;2;Gnome,Tech;0.35938,0.55078,0.5,0.6875
T;2458591;Ornaments;BFA;Green gem;50;49;2;Gnome,Tech;0.41016,0.60547,0.71094,0.90234
T;2458591;Ornaments;BFA;Purple gem;47;49;2;Gnome,Tech;0.81641,1,0.63281,0.82422
T;2458591;Ornaments;BFA;Blue gem;49;47;2;Gnome,Tech;0.80859,1,0.81641,1
T;2458591;Ornaments;BFA;Gnome gear;97;105;2;Gnome,Tech;0,0.37891,0.58984,1
T;2458591;Ornaments;BFA;Gnome hex nut;73;70;2;Gnome,Tech;0.16797,0.45312,0.00781,0.28125
T;4576967;Ornaments;DF;Gold bracket arcs;512;512;2;Gold
T;4078622;Ornaments;SL;Gold crescent arc;256;256;2;Holy,Gold
T;1601644;Ornaments;LEG;Gold crystal - point;124;124;2;Gold,Crystal,Holy;0.01172,0.49609,0.01172,0.49609
T;1601644;Ornaments;LEG;Gold crystal - cluster;98;114;2;Gold,Crystal,Holy;0.07422,0.45703,0.53906,0.98438
A;Talent-BottomLeftCurlies;Ornaments;WOD;Gold curly corner;65;55;2;Gold,Regal
A;Talent-BottomRightCurlies;Ornaments;WOD;Gold curly corner;65;55;2;Gold,Regal
A;Talent-TopLeftCurlies;Ornaments;WOD;Gold curly corner;63;55;2;Gold,Regal
A;Talent-TopRightCurlies;Ornaments;WOD;Gold curly corner;64;55;2;Gold,Regal
A;Dragonflight-GoldDetailBottom;Ornaments;DF;Gold dragon crest detail;120;33;2;Dragonflight,Gold
A;Dragonflight-GoldDetailTop;Ornaments;DF;Gold dragon crest detail;180;57;2;Dragonflight,Gold
A;Artifacts-PerkRing-GoldMedal;Ornaments;LEG;Gold dragon medal ring;88;88;2;Dragon,Gold
A;themed-scenario-filigree-bottom-2x;Ornaments;MID;Gold filigree bottom;68;24;2;Gold,Regal
A;GarrMission_RewardsBorder-Corner;Ornaments;WOD;Gold filigree corner;64;64;2;Gold
A;UI-Achievement-Guild-Filigree-Left;Ornaments;SL;Gold filigree left;53;53;2;Gold,Regal
A;Evergreen-toast-celebration-test;Ornaments;MID;Gold filigree medallion;275;98;2;Gold
A;UI-Achievement-Guild-Filigree-Right;Ornaments;SL;Gold filigree right;53;53;2;Gold,Regal
A;themed-scenario-filigree-top-2x;Ornaments;MID;Gold filigree top;100;30;2;Gold,Regal
T;5306955;Ornaments;TWW;Gold gem bracket left;131;238;2;Gold,Stone;0.05664,0.3125,0.30078,0.76562
T;5306955;Ornaments;TWW;Gold gem orb;164;164;2;Gold,Stone;0.34766,0.66797,0.37305,0.69336
T;5306955;Ornaments;TWW;Gold gem bracket right;131;238;2;Gold,Stone;0.70312,0.95898,0.30078,0.76562
T;5790075;Ornaments;TWW;Gold glyph column - left;31;252;2;Titan,Runic,Gold;0.32031,0.38086,0.24805,0.74023
T;5790075;Ornaments;TWW;Gold glyph column - middle;28;244;2;Titan,Runic,Gold;0.51953,0.57422,0.26172,0.73828
T;5790075;Ornaments;TWW;Gold glyph column - right;31;225;2;Titan,Runic,Gold;0.69727,0.75781,0.26367,0.70312
A;evergreen-weeklyrewards-frame-topdecor;Ornaments;TWW;Gold keyhole crest;229;103;2;Gold,Metal
T;4078639;Ornaments;SL;Gold lattice orb;128;128;2;Gold,Titan
A;mythicplus-chest-gold;Ornaments;BFA;Gold M+ chest;438;268;2;Gold
A;plunderstorm-decalbottom;Ornaments;TWW;Gold scroll decal;120;45;2;Plunderstorm,Gold
A;mythicplus-chest-collect;Ornaments;BFA;Gold vault chest;500;349;2;Gold
A;plunderstorm-wavesleft;Ornaments;TWW;Gold wave scroll;118;56;2;Plunderstorm,Gold
A;plunderstorm-wavesright;Ornaments;TWW;Gold wave scroll;118;56;2;Plunderstorm,Gold
A;titleprestige-wreath;Ornaments;LEG;Gold wreath;262;153;2;Gold,Regal
T;7261519;Ornaments;MID;Gold-veined vine;512;512;2;Nature
T;2098303;Ornaments;BFA;Golden wing;256;128;2;Gold,Angelic
A;titleprestige-wings2;Ornaments;LEG;Golden wings alt;277;327;2;Gold,Angelic
A;charactercreate-banner-bottom;Ornaments;LEG;Gray cloth banner;200;64;2;Neutral
A;charactercreate-banner-middle;Ornaments;LEG;Gray cloth banner;200;194;2;Neutral
A;charactercreate-banner-top;Ornaments;LEG;Gray cloth banner;200;49;2;Neutral
T;1568902;Ornaments;LEG;Gray moon sphere;512;512;2;Moon,Earth
T;2165748;Ornaments;BFA;Green eagle wing;256;128;2;Nature,Angelic
T;1273167;Ornaments;LEG;Leaf - autumn orange;87;83;3;Nature;0.0625,0.40234,0.07812,0.40234
T;1273167;Ornaments;LEG;Leaf - green;120;125;3;Nature;0.02344,0.49219,0.50391,0.99219
T;4212594;Ornaments;DF;Leaf - lime;64;72;3;Nature;0.72266,0.97266,0.03516,0.31641
T;4212594;Ornaments;DF;Leaf - lime long;90;71;3;Nature;0.59375,0.94531,0.67578,0.95312
A;housing-dashboard-foliage-header-left;Ornaments;MID;Hanging vine;42;80;2;Nature
T;1389494;Ornaments;LEG;Hawk feather - brown;129;117;2;Nature,Hunter;0.00391,0.50781,0.01172,0.46875
T;1389494;Ornaments;LEG;Hawk feather - dark;66;105;2;Nature,Hunter;0.5625,0.82031,0.51172,0.92188
A;UI-Frame-Horde-Header;Ornaments;BFA;Horde spiked header;459;119;2;Horde,Fire
A;warboard-header-horde;Ornaments;BFA;Horde spiked header;638;240;2;Horde,Fire
A;HordeFrame-Header;Ornaments;BFA;Horde spiked header crest;415;119;2;Horde,Blood
A;legionmission-landingpage-background-hunter;Ornaments;LEG;Hunter embossed crest;225;228;2;Hunter,ClassHall
A;Artifacts-Hunter-BG-rune;Ornaments;LEG;Hunter faded crest;210;210;2;Hunter,Nature,Artifact
T;1598555;Ornaments;LEG;Ice chunk;81;100;3;Frost,Crystal;0.07422,0.23242,0.04102,0.23633
T;1598555;Ornaments;LEG;Ice chunk - jagged;96;88;3;Frost,Crystal;0.80273,0.99023,0.05469,0.22656
T;2495119;Ornaments;BFA;Ice shard - long;374;80;2;Frost,Crystal;0.25977,0.99023,0.03711,0.19336
T;2495119;Ornaments;BFA;Ice shard - short;305;78;2;Frost,Crystal;0.36523,0.96094,0.55273,0.70508
T;877903;Ornaments;WOD;Ice tiger wing shards;256;256;2;Eastern,Frost
A;Talent-Separator;Ornaments;WOD;Iron separator knot;68;50;2;Metal
T;5475909;Ornaments;TWW;Jade chain arc;1024;1024;2;Nature,Eastern
T;877895;Ornaments;WOD;Jade dragon wing;256;256;2;Eastern,Nature
T;2490944;Ornaments;BFA;Jaina rune circle;512;512;2;Runic,Frost
A;majorfaction-celebration-Karesh;Ornaments;TWW;Karesh faction crest bar;242;95;2;Arcane,Gold
A;CovenantChoice-Celebration-Kyrian-DetailLine;Ornaments;SL;Kyrian cloudy line;362;67;2;Kyrian,Frost
A;CovenantChoice-Celebration-KyrianCloudyLine;Ornaments;SL;Kyrian cloudy line;362;67;2;Kyrian,Frost
A;Adventures-EndCombat-Kyrian;Ornaments;SL;Kyrian winged crest;500;232;2;Kyrian
T;7497307;Ornaments;MID;Lavender crystal cluster - wide;201;203;2;Crystal,Arcane;0.03906,0.43164,0.0625,0.45898
T;7497307;Ornaments;MID;Lavender crystal cluster - tall;152;215;2;Crystal,Arcane;0.60547,0.90234,0.56641,0.98633
T;7465370;Ornaments;MID;Lavender crystal - slab;216;224;2;Crystal,Arcane;0.05664,0.47852,0.05273,0.49023
T;7465370;Ornaments;MID;Lavender crystal - rounded;201;194;2;Crystal,Arcane;0.54102,0.93359,0.08789,0.4668
T;6694623;Ornaments;MID;Tumbling leaf (still);97;53;2;Nature;0.2832,0.47266,0.01953,0.22656
T;6694826;Ornaments;MID;Leaf cluster;108;130;3;Nature;0.03125,0.45312,0.03125,0.53906
T;6694826;Ornaments;MID;Fern fronds;78;69;3;Nature;0.50781,0.8125,0.07812,0.34766
T;6694826;Ornaments;MID;Yellow bud;37;44;3;Nature;0.82031,0.96484,0.35156,0.52344
T;6694826;Ornaments;MID;Single leaf;46;56;3;Nature;0.51953,0.69922,0.5625,0.78125
T;6694826;Ornaments;MID;Grass tuft;61;47;3;Nature;0.02344,0.26172,0.80078,0.98438
T;5344017;Ornaments;TWW;Leafy branch;172;128;2;Nature;0.24219,0.57812,0.00195,0.25195
T;5344017;Ornaments;TWW;Clover leaves;59;58;3;Nature;0.09961,0.21484,0.02148,0.13477
T;5344017;Ornaments;TWW;Thin twig A;109;123;3;Nature;0.76562,0.97852,0.02148,0.26172
T;5344017;Ornaments;TWW;Thin twig B;42;26;3;Nature;0.80469,0.88672,0.18945,0.24023
T;5344017;Ornaments;TWW;Leafy sapling with curl;177;282;2;Nature,Dream;0.4707,0.81641,0.06445,0.61523
T;5344017;Ornaments;TWW;Leafy branch - long;219;132;2;Nature;0.02344,0.45117,0.26758,0.52539
T;5344017;Ornaments;TWW;Yellow blossom;48;46;3;Nature;0.87305,0.9668,0.30078,0.39062
T;5344017;Ornaments;TWW;Leafy sprig;79;178;3;Nature;0.0293,0.18359,0.60352,0.95117
T;5344017;Ornaments;TWW;Leaf cluster;112;105;3;Nature;0.32227,0.54102,0.60352,0.80859
T;5344017;Ornaments;TWW;Fiddlehead curl;35;156;3;Nature;0.7793,0.84766,0.66602,0.9707
T;5344017;Ornaments;TWW;Vine with curl;223;78;2;Nature,Dream;0.29688,0.73242,0.81445,0.9668
T;5333634;Ornaments;TWW;Leafy branch - large;295;509;2;Nature;0.02539,0.60156,0.00586,1
T;5333634;Ornaments;TWW;Leafy branch - teal;173;278;2;Nature,Dream;0.60938,0.94727,0.05273,0.5957
T;5333634;Ornaments;TWW;Vine with curl;223;78;3;Nature,Dream;0.51367,0.94922,0.81445,0.9668
A;decor-abilitybar-bookend-left;Ornaments;MID;Leafy wood bookend;118;118;2;Wood,Nature
A;decor-abilitybar-bookend-right;Ornaments;MID;Leafy wood bookend;118;118;2;Wood,Nature
A;housing-dashboard-filigree-corner-BL;Ornaments;MID;Leafy wood corner;66;50;2;Nature,Wood
A;housing-dashboard-filigree-corner-BR;Ornaments;MID;Leafy wood corner;66;50;2;Nature,Wood
T;7385970;Ornaments;MID;Light quill - white;257;512;2;Kyrian,Arcane;0,0.50195,0,1
T;7385970;Ornaments;MID;Light quill - blue;257;512;2;Kyrian,Arcane;0.49805,1,0,1
T;1668473;Ornaments;BFA;Lightforged bulwark pieces;1024;1024;2;Holy,Gold,Draenei
A;legionmission-landingpage-background-mage;Ornaments;LEG;Mage embossed crest;230;203;2;Mage,ClassHall
A;UI-CharacterCreate-Metal-Finery-Corner;Ornaments;LEG;Metal finery corner;56;49;2;Metal
A;legionmission-landingpage-background-monk;Ornaments;LEG;Monk embossed crest;221;249;2;Monk,ClassHall
A;Artifacts-Monk-BG-rune;Ornaments;LEG;Monk faded crest;226;226;2;Monk,Eastern,Artifact
A;Nzoth-tooltip-topper;Ornaments;BFA;N'Zoth eye topper;95;27;2;Void,Spooky
A;NzothScenario-TitleBG;Ornaments;BFA;N'Zoth title crest;660;272;2;Void,Spooky
A;Adventures-EndCombat-Necrolord;Ornaments;SL;Necrolord crest bar;500;232;2;Necrolord
A;CovenantChoice-Celebration-Necrolord-DetailLine;Ornaments;SL;Necrolord detail line;362;67;2;Necrolord,Nature
A;CovenantChoice-Celebration-NightFae-DetailLine;Ornaments;SL;Night Fae cloudy line;362;67;2;NightFae,Arcane
A;CovenantChoice-Celebration-NightFaeCloudyLine;Ornaments;SL;Night Fae cloudy line;362;67;2;NightFae,Arcane
A;Adventures-EndCombat-NightFae;Ornaments;SL;Night Fae crest bar;500;232;2;NightFae
T;1780651;Ornaments;BFA;Nightborne spellbook - open;175;128;2;Nightborne,Parchment;0,0.68359,0,1
T;1780651;Ornaments;BFA;Nightborne spellbook - cover;70;110;2;Nightborne,Parchment;0.70312,0.97656,0.07031,0.92969
A;secretsofazeroth-OhnahraStatue;Ornaments;TWW;Ohn'ahra statue;241;265;2;Stone,Tribal
A;AftLevelup-FiligreeLeft;Ornaments;LEG;Orange cloud filigree;138;34;2;Eastern,Fire
A;AftLevelup-FiligreeRight;Ornaments;LEG;Orange cloud filigree;138;34;2;Eastern,Fire
T;947303;Ornaments;WOD;Orange leaf - broad;204;178;3;Nature;0.55273,0.95117,0.07422,0.42188
T;947303;Ornaments;WOD;Orange leaf - veined;167;185;3;Nature,Fire;0.57227,0.89844,0.55859,0.91992
A;ui-hud-wowlabs-actionbar-bookend-left;Ornaments;TWW;Ornate bookend left;152;80;2;Arcane,Gold
A;ui-hud-wowlabs-actionbar-bookend-right;Ornaments;TWW;Ornate bookend right;152;80;2;Arcane,Gold
A;SpecDial_Outer_Top;Ornaments;DF;Ornate dial top ring;338;338;2;Titan,Gold
T;5321495;Ornaments;TWW;Bark strip;118;512;2;Nature,Dream;0,0.23047,0,1
T;5321495;Ornaments;TWW;Blue tulip bud;78;155;2;Nature,Dream;0.2207,0.37305,0.01367,0.31641
T;5321495;Ornaments;TWW;Green leaf cap;108;55;2;Nature,Dream;0.20312,0.41406,0.32617,0.43359
T;5321495;Ornaments;TWW;Teal glass orb;120;189;2;Nature,Dream;0.18945,0.42383,0.43164,0.80078
T;5321495;Ornaments;TWW;Teal octagon;106;103;2;Nature,Dream;0.20312,0.41016,0.79883,1
T;5321495;Ornaments;TWW;Calla stalk;48;247;2;Nature,Dream;0.4082,0.50195,0,0.48242
T;5321495;Ornaments;TWW;Big green leaf;164;512;2;Nature,Dream;0.42578,0.74609,0,1
T;5321495;Ornaments;TWW;Pale bell flower;233;224;2;Nature,Dream;0.54297,0.99805,0.55859,0.99609
T;5321495;Ornaments;TWW;Long green leaf;117;349;2;Nature,Dream;0.76953,0.99805,0,0.68164
T;5321495;Ornaments;TWW;Small green leaf;68;116;2;Nature,Dream;0.86719,1,0,0.22656
T;5738735;Ornaments;TWW;Purple blossom;131;133;2;Nature,Arcane;0.15234,0.66406,0.02344,0.54297
T;5738735;Ornaments;TWW;Blue flower stem;105;196;2;Nature;0.55859,0.96875,0.21094,0.97656
A;legionmission-landingpage-background-paladin;Ornaments;LEG;Paladin embossed crest;200;250;2;Paladin,ClassHall
A;Artifacts-Paladin-BG-rune;Ornaments;LEG;Paladin faded crest;204;204;2;Paladin,Holy,Artifact
T;1380438;Ornaments;LEG;Paladin thorns sphere;512;512;2;Holy,Gold
A;UI-Frame-Alliance-Ribbon;Ornaments;BFA;Parchment ribbon;281;84;2;Parchment
A;GarrMission_RewardsBanner;Ornaments;WOD;Parchment ribbon banner;233;70;2;Parchment
T;6006737;Ornaments;MID;Pastel crystal;256;256;2;Arcane,Crystal
A;ChallengeMode-Runes-LineGlow;Ornaments;LEG;Pentagon line glow;242;228;2;Arcane
T;7758160;Ornaments;MID;Petal (still);39;36;2;Nature;0.6582,0.73438,0.16211,0.23242
T;1353418;Ornaments;LEG;Phoenix wing;256;128;2;Fire,Holy
A;majorfaction-celebration-plunderstorm;Ornaments;DF;Plunderstorm crest bar;235;110;2;Plunderstorm,Gold
A;plunderstorm-toast-finish-matchend;Ornaments;TWW;Plunderstorm toast crest;548;222;2;Plunderstorm,Gold
T;1597396;Ornaments;LEG;Prestige wing;128;128;2;Angelic,Holy
A;legionmission-landingpage-background-priest;Ornaments;LEG;Priest embossed crest;230;190;2;Priest,ClassHall
A;Artifacts-Priest-BG-rune;Ornaments;LEG;Priest faded crest;246;246;2;Priest,Holy,Artifact
T;1601654;Ornaments;LEG;Purple crystal - point;124;124;2;Crystal,Arcane;0.01172,0.49609,0.01172,0.49609
T;1601654;Ornaments;LEG;Purple crystal - chunk;98;114;2;Crystal,Arcane;0.07422,0.45703,0.53906,0.98438
A;dragonflight-landingpage-talentbutton;Ornaments;DF;Red dragon card;400;476;2;Dragon,Fire
T;1865798;Ornaments;BFA;Red feather;128;64;2;Fire,Phoenix
T;5404505;Ornaments;TWW;Purple ribbon panel;413;96;2;Festive;0,0.80664,0,0.1875
T;5404505;Ornaments;TWW;Pink ribbon banner;511;119;2;Festive;0,0.99805,0.1875,0.41992
T;5404505;Ornaments;TWW;Red rose bloom;88;88;2;Festive;0.80859,0.98047,0.01367,0.18555
T;5404505;Ornaments;TWW;Red rose;91;91;2;Festive;0.52148,0.69922,0.42578,0.60352
T;5404505;Ornaments;TWW;Red rose - open;91;91;2;Festive;0.71289,0.89062,0.45312,0.63086
T;5404505;Ornaments;TWW;Striped heart;315;298;2;Festive;0,0.61523,0.41797,1
T;5404505;Ornaments;TWW;Purple ribbon pillar;134;172;2;Festive;0.61133,0.87305,0.66406,1
A;Relicforge-Topdecoration;Ornaments;LEG;Relic forge top decoration;261;50;2;Gold,Arcane
A;CovenantSanctum-RenownLevel-Border-Kyrian;Ornaments;SL;Renown Level Border Kyrian;360;110;2;Kyrian
A;CovenantSanctum-RenownLevel-Border-Necrolord;Ornaments;SL;Renown Level Border Necrolord;360;110;2;Necrolord
A;CovenantSanctum-RenownLevel-Border-Nightfae;Ornaments;SL;Renown Level Border Nightfae;360;110;2;NightFae
A;CovenantSanctum-RenownLevel-Border-Venthyr;Ornaments;SL;Renown Level Border Venthyr;360;110;2;Venthyr
A;CovenantSanctum-RenownLevel-Border-Venthyr-zhcn;Ornaments;SL;Renown Level Border Venthyr;360;110;2;Venthyr
A;CovenantSanctum-Reservoir-Idle-Kyrian-Glass;Ornaments;SL;Reservoir Idle Kyrian Glass;256;256;2;Kyrian
A;CovenantSanctum-Reservoir-Idle-Necrolord-Glass;Ornaments;SL;Reservoir Idle Necrolord Glass;256;256;2;Necrolord
A;CovenantSanctum-Reservoir-Idle-NightFae-Glass;Ornaments;SL;Reservoir Idle Night Fae Glass;256;256;2;NightFae
A;CovenantSanctum-Reservoir-Idle-Venthyr-Glass;Ornaments;SL;Reservoir Idle Venthyr Glass;256;256;2;Venthyr
T;6435792;Ornaments;MID;Rock disc - large;81;83;2;Earth;0.17188,0.80469,0,0.64844
T;6435792;Ornaments;MID;Rock disc - small left;52;57;2;Earth;0.00781,0.41406,0.36719,0.8125
T;6435792;Ornaments;MID;Rock disc - small right;52;52;2;Earth;0.58594,0.99219,0.5625,0.96875
A;legionmission-landingpage-background-rogue;Ornaments;LEG;Rogue embossed crest;231;211;2;Rogue,ClassHall
A;Artifacts-Rogue-BG-rune;Ornaments;LEG;Rogue faded crest;204;204;2;Rogue,Shadow,Artifact
A;Artifacts-PriestShadow-BG-rune;Ornaments;LEG;Shadow Priest faded crest;246;246;2;Priest,Shadow,Void,Artifact
A;legionmission-landingpage-background-shaman;Ornaments;LEG;Shaman embossed crest;209;250;2;Shaman,ClassHall
A;Artifacts-Shaman-BG-rune;Ornaments;LEG;Shaman faded crest;204;204;2;Shaman,Water,Earth,Artifact
T;3603421;Ornaments;SL;Silver compass disc;256;256;2;Neutral
A;Adventure-Mission-Silver-Dragon;Ornaments;WOD;Silver dragon ring;97;93;2;Dragon,Metal
A;Banner-BgFiligree;Ornaments;WOD;Silver filigree banner;249;31;2;Metal
A;AlliedRace-UnlockingFrame-RaceBanner;Ornaments;BFA;Silver hanging banner;130;584;2;Metal
A;mythicplus-chest-silver;Ornaments;BFA;Silver M+ chest;438;268;2;Metal
A;dragonriding_sgvigor_decor_silver;Ornaments;DF;Silver vigor wing;117;151;2;Dragon,Metal
T;1373147;Ornaments;LEG;Single bone;128;128;2;Spooky
T;1267006;Ornaments;LEG;Skull pile;256;256;2;Spooky
A;Adventures-Ring-Gold-Dragon;Ornaments;WOD;Small gold dragon ring;70;68;2;Dragon,Gold
T;1081846;Ornaments;WOD;Solar stormcrow feathers;512;512;2;Fire,Holy
A;BossBanner-SkullSpikes;Ornaments;WOD;Spiked black orb;50;66;2;Spooky,Shadow
A;titleprestige-starcrown;Ornaments;LEG;Star crown;122;41;2;Gold
A;_transmog-preview-QuestPortrait-Divider_noname;Ornaments;LEG;Stone swirl divider;128;44;2;Stone
T;4510295;Ornaments;DF;Swirl curl glyphs (still);58;72;2;Dragon,Neutral;0.85254,0.90918,0.14355,0.21387
A;plunderstorm-toast-swords;Ornaments;TWW;Swords winged crest;234;105;2;Plunderstorm,Gold
T;5321560;Ornaments;TWW;Teal star flower;189;192;1;Nature,Dream;0.61523,0.98438,0.01562,0.39062
T;5321560;Ornaments;TWW;Teal star flower - large;219;218;1;Nature,Dream;0.29492,0.72266,0.30859,0.73438
T;5321560;Ornaments;TWW;Leafy stalk with bud A;59;65;2;Nature,Dream;0.14844,0.26367,0.01562,0.14258
T;5321560;Ornaments;TWW;Leafy stalk with bud B;100;276;2;Nature,Dream;0.03906,0.23438,0.08398,0.62305
T;5321560;Ornaments;TWW;Leafy stalk with bud C;15;28;2;Nature,Dream;0.23633,0.26562,0.19141,0.24609
T;5321560;Ornaments;TWW;Teal bud;53;71;2;Nature,Dream;0.35547,0.45898,0.02148,0.16016
T;5321560;Ornaments;TWW;Leaf rosette;73;75;3;Nature,Dream;0.47852,0.62109,0.14844,0.29492
T;5321560;Ornaments;TWW;Blue bud;59;58;3;Nature,Frost;0.33594,0.45117,0.19336,0.30664
T;5321560;Ornaments;TWW;Yellow bud;32;39;3;Nature,Gold;0.73047,0.79297,0.46875,0.54492
A;ChallengeMode-Runes-InnerCircleGlow;Ornaments;LEG;Teal rune compass circle;211;209;2;Arcane,Runic
A;Azerite-TitanBG-LightsRank2;Ornaments;BFA;Titan circuit lines;500;500;2;Titan,Azerite
A;Azerite-TitanBG-LightsRank3;Ornaments;BFA;Titan circuit ring;750;750;2;Titan,Azerite
A;ui-frame-genericplayerchoice-titanlines-mask;Ornaments;TWW;Titan constellation lines;256;256;2;Titan,Celestial
A;Azerite-TitanBG-GearRank2-Front;Ornaments;BFA;Titan gear disc;401;403;2;Titan,Stone
A;Azerite-TitanBG-GearRank3;Ornaments;BFA;Titan gear ring large;750;750;2;Titan,Stone
A;Azerite-TitanBG-GearRank4;Ornaments;BFA;Titan gear ring large;1000;1000;2;Titan,Stone
A;Azerite-TitanBG-GearRank5;Ornaments;BFA;Titan gear ring large;1250;1250;2;Titan,Stone
A;SpecDial_Center_OuterRingTitanLine;Ornaments;DF;Titan line ring;118;118;2;Titan,Gold
A;SpecDial_Outer_TitanLines;Ornaments;DF;Titan lines outer ring;276;276;2;Titan,Gold
A;jailerstower-scorebar-BorderLeft;Ornaments;SL;Torghast spear bar end;119;71;2;Maw,Metal
A;jailerstower-scorebar-BorderRight;Ornaments;SL;Torghast spear bar end;144;71;2;Maw,Metal
T;1511238;Ornaments;LEG;Tree foliage;512;512;2;Nature
T;4731570;Ornaments;DF;Tribal swirl;256;256;2;Void,Neutral
T;1823809;Ornaments;BFA;Troll charm - red diamond;96;142;2;Troll,Tribal,Voodoo;0.24219,0.42969,0.01562,0.29297
T;1823809;Ornaments;BFA;Troll charm - red mask;122;145;2;Troll,Tribal,Voodoo;0.10742,0.3457,0.23242,0.51562
T;1823809;Ornaments;BFA;Troll charm - purple pendant;83;311;2;Troll,Tribal,Voodoo;0.29492,0.45703,0.35938,0.9668
T;1823809;Ornaments;BFA;Troll charm - purple mask;165;168;2;Troll,Tribal,Voodoo;0.66211,0.98438,0.00781,0.33594
A;SecretsofAzeroth-TuskarrMonument;Ornaments;TWW;Tuskarr monument;241;265;2;Stone,Tribal
A;majorfaction-celebration-valdrakken;Ornaments;DF;Valdrakken faction crest bar;235;110;2;Dragonflight,Gold
A;Adventures-EndCombat-Venthyr;Ornaments;SL;Venthyr crest bar;500;232;2;Venthyr
A;adventures-endcombat-venthyr-zhcn;Ornaments;SL;Venthyr crest bar;500;232;2;Venthyr
A;CovenantChoice-Celebration-Venthyr-DetailLine;Ornaments;SL;Venthyr detail line;362;67;2;Venthyr,Blood
A;covenantchoice-celebration-venthyr-detailline-zhcn;Ornaments;SL;Venthyr detail line;362;67;2;Venthyr,Blood
T;3571754;Ornaments;SL;Vine filigree;1024;1024;2;NightFae,Nature
T;3578497;Ornaments;SL;Vine filigree;1024;1024;2;NightFae,Nature
T;3571741;Ornaments;SL;Vine filigree arc;1024;1024;2;NightFae,Nature
T;1612980;Ornaments;LEG;Violet demon horns;512;512;2;Shadow,Demonic
T;4758882;Ornaments;DF;Violet feather - blue;91;193;2;Shadow,Arcane;0.08984,0.44531,0.10547,0.85938
T;4758882;Ornaments;DF;Violet feather - crimson;91;194;2;Shadow,Blood;0.55859,0.91406,0.10156,0.85938
A;bfa-threats-cornereye-background;Ornaments;BFA;Void tentacle corner eye;242;220;2;Void,OldGod
A;ui-frame-thewarwithin-embellishmentbottom;Ornaments;TWW;War Within embellishment;186;29;2;Earth,Earthen
A;ui-frame-thewarwithin-embellishmentleft;Ornaments;TWW;War Within embellishment;91;52;2;Earth,Earthen
A;ui-frame-thewarwithin-embellishmentright;Ornaments;TWW;War Within embellishment;91;52;2;Earth,Earthen
A;ui-frame-thewarwithin-embellishmenttop;Ornaments;TWW;War Within embellishment;186;29;2;Earth,Earthen
A;legionmission-landingpage-background-warlock;Ornaments;LEG;Warlock embossed crest;230;184;2;Warlock,ClassHall
A;Artifacts-Warlock-BG-rune;Ornaments;LEG;Warlock faded crest;204;204;2;Warlock,Fel,Shadow,Artifact
A;legionmission-landingpage-background-warrior;Ornaments;LEG;Warrior embossed crest;181;253;2;Warrior,ClassHall
A;Artifacts-Warrior-BG-rune;Ornaments;LEG;Warrior faded crest;280;280;2;Warrior,Earth,Artifact
T;1017685;Ornaments;WOD;White feather;128;128;2;Kyrian,Neutral
A;Evergreen-toast-celebration-mask;Ornaments;MID;White filigree flourish;512;512;2;Neutral
T;4237661;Ornaments;DF;White filigree lattice;512;512;2;Neutral
T;6871858;Ornaments;MID;White flower outline;256;256;2;Nature
T;1632965;Ornaments;LEG;White wing;512;1024;2;Holy,Kyrian
A;titleprestige-wings-white;Ornaments;LEG;White wings;277;327;2;Angelic,Holy
A;titleprestige-wings2-white;Ornaments;LEG;White wings alt;277;327;2;Angelic,Holy
T;5351548;Ornaments;TWW;Wing petal - pink;1024;675;2;NightFae,Nature;0,1,0,0.32959
T;5351548;Ornaments;TWW;Wing petal - lilac;1024;649;2;NightFae,Nature;0,1,0.32861,0.64551
T;5351548;Ornaments;TWW;Wing petal - blue;1024;728;2;NightFae,Nature;0,1,0.64453,1
T;7477718;Ornaments;MID;Winged sigil line art;1024;1024;2;Void,Angelic
A;UI-World-Quest-filigree;Ornaments;TWW;World quest filigree;49;19;2;Gold
A;AzeriteTooltip-Topper;Ornaments;BFA;Azerite tooltip topper;95;27;3;Azerite,Gold
T;5098771;Ornaments;DF;Blue gem - faceted;83;91;3;Crystal,Arcane;0.60156,0.92578,0.5625,0.91797
T;5098771;Ornaments;DF;Blue gem - flat;98;72;3;Crystal,Arcane;0.05078,0.43359,0.10547,0.38672
A;UI-Frame-BossPortrait-Devider-Left;Ornaments;TWW;Boss frame trim piece;48;74;3;Metal
A;UI-Frame-BossPortrait-Devider-right;Ornaments;TWW;Boss frame trim piece;48;74;3;Metal
A;UI-Frame-BossPortrait-Topframe-Left;Ornaments;TWW;Boss frame trim piece;37;65;3;Metal
A;UI-Frame-BossPortrait-Topframe-Right;Ornaments;TWW;Boss frame trim piece;37;65;3;Metal
A;UI-Frame-BossPortrait-Devider;Ornaments;TWW;Boss portrait divider;400;74;3;Metal
T;1063615;Ornaments;WOD;Boulder - round;61;59;3;Earth,Stone;0.51562,0.99219,0.01562,0.47656
T;1063615;Ornaments;WOD;Boulder - flat;60;60;3;Earth,Stone;0,0.46875,0.52344,0.99219
T;6226076;Ornaments;MID;Twig branch - forked;81;113;3;Nature,Wood;0.59766,0.91406,0.03516,0.47656
T;6226076;Ornaments;MID;Twig branch - split;103;92;3;Nature,Wood;0.55859,0.96094,0.62109,0.98047
T;4281030;Ornaments;DF;Bubble;57;63;3;Water;0.03906,0.48438,0,0.98438
A;ClassHall_ParchmentHeader-End;Ornaments;LEG;Class hall header end;40;41;3;ClassHall,Gold
A;ClassHall_ParchmentHeader-End-2;Ornaments;LEG;Class hall header end;40;41;3;ClassHall,Gold
A;ClassHall_ParchmentHeaderSelect-End;Ornaments;LEG;Class hall header end;40;41;3;ClassHall,Gold
A;ClassHall_ParchmentHeaderSelect-End-2;Ornaments;LEG;Class hall header end;40;41;3;ClassHall,Gold
T;5738718;Ornaments;TWW;Leaf - purple;71;48;3;Nature,Arcane;0.05078,0.32812,0.03516,0.22266
T;5738718;Ornaments;TWW;Leaf - green;90;39;3;Nature;0.57812,0.92969,0.03906,0.19141
T;5738718;Ornaments;TWW;Leaf - teal;67;56;3;Nature,Frost;0.08203,0.34375,0.54297,0.76172
A;plunderstorm-glues-tutorial-swords;Ornaments;TWW;Crossed sabers outline;142;121;3;Plunderstorm,Gold
T;4329999;Ornaments;DF;Dark crystal shard - wide;181;126;3;Crystal,Shadow;0.59961,0.95312,0.08789,0.33398
T;4329999;Ornaments;DF;Dark crystal shard - long;166;160;3;Crystal,Shadow;0.08984,0.41406,0.60547,0.91797
A;NavalMap-SmallBonusCircle;Ornaments;WOD;Dotted gold circle;132;132;3;Gold
A;dragonflight-score-topper;Ornaments;DF;Dragonflight score topper;467;71;3;Dragonflight,Gold
A;dragonflight-scenario-TitleBG;Ornaments;DF;Dragonflight title crest;467;141;3;Dragonflight,Gold
T;5829364;Ornaments;DF;Dragonriding glyph stone;256;256;3;Titan,Earth
T;2471011;Ornaments;BFA;Encrypted dotted glyph;256;256;3;Runic
T;2471012;Ornaments;BFA;Encrypted dotted glyph;256;256;3;Runic
T;2471014;Ornaments;BFA;Encrypted dotted glyph;256;256;3;Runic
T;2471016;Ornaments;BFA;Encrypted dotted glyph;256;256;3;Runic
T;2471019;Ornaments;BFA;Encrypted dotted glyph;256;256;3;Runic
T;2471020;Ornaments;BFA;Encrypted dotted glyph;256;256;3;Runic
T;2471021;Ornaments;BFA;Encrypted dotted glyph;256;256;3;Runic
T;2471022;Ornaments;BFA;Encrypted dotted glyph;256;256;3;Runic
A;bonusobjectives-title-icon;Ornaments;LEG;Faded crossed swords;155;150;3;Neutral
T;3698712;Ornaments;SL;Faint ornate star;512;512;3;Kyrian
A;ui-hud-wowlabs-actionbar-offense-cap;Ornaments;TWW;Gem cap line;148;36;3;Arcane
A;auctionhouse-ui-loadingspinner;Ornaments;SL;Gold arc;290;290;3;Gold
T;2053904;Ornaments;BFA;Square gold coin;94;114;3;Gold;0.45752,0.50342,0.64844,0.87109
T;2053904;Ornaments;BFA;Octagonal gold coin;104;112;3;Gold;0.50684,0.55762,0.7207,0.93945
T;2053904;Ornaments;BFA;Round gold coin;127;124;3;Gold;0.54443,0.60645,0.64258,0.88477
A;spellbook-item-petautocast-corners;Ornaments;TWW;Gold corner brackets;90;90;3;Gold
A;GarrMission_EncounterBar-Elite;Ornaments;WOD;Gold elite dragon;75;67;3;Dragon,Gold
T;7488118;Ornaments;MID;Gold feather - angled;175;178;2;Gold,Angelic;0.07031,0.41211,0.05078,0.39844
T;7488118;Ornaments;MID;Gold feather - level;214;80;2;Gold,Angelic;0.54883,0.9668,0.125,0.28125
A;Garr_TownHallBanner_LevelFiligree;Ornaments;WOD;Gold filigree banner;88;38;3;Gold
A;Evergreen-toast-celebration-bottomline;Ornaments;MID;Gold filigree line;275;43;3;Gold
A;PetJournal-BattleSlotTitle-Left;Ornaments;WOD;Gold flourish left;40;40;3;Gold
A;PetJournal-BattleSlotTitle-Right;Ornaments;WOD;Gold flourish right;40;40;3;Gold
A;themed-scenario-line-top-glowing-2x;Ornaments;MID;Gold glowing line;700;12;3;Gold
A;recruitafriend_V3_iwatermark_big;Ornaments;DF;Gold horn watermark;115;90;3;Gold
T;1663896;Ornaments;BFA;Gold nugget - large;128;168;3;Gold,Earth;0,1,0,0.65625
T;1663896;Ornaments;BFA;Gold nugget - small;41;38;3;Gold,Earth;0.52344,0.84375,0.67188,0.82031
A;Legionfall_Banner;Ornaments;LEG;Gold ribbon banner;252;39;3;Gold
T;2747014;Ornaments;BFA;Golden straw strand;114;121;3;Nature,Gold;0.53516,0.98047,0.01562,0.48828
T;2747014;Ornaments;BFA;Golden straw strands - pair;118;119;3;Nature,Gold;0.51953,0.98047,0.53125,0.99609
A;plunderstorm-toast-bottomDecal;Ornaments;TWW;Gold toast decal;73;29;3;Gold
A;plunderstorm-scenariotracker-active-decoration;Ornaments;TWW;Gold wave decal small;90;53;3;Plunderstorm,Gold
A;dragonriding_vigor_decor;Ornaments;DF;Gold wing;93;117;3;Gold
A;GarrLanding-InvasionBadge;Ornaments;WOD;Gold winged badge;280;67;3;Gold
A;housing-celebrationtoast-leaf-bottom04;Ornaments;MID;Golden leaf;29;20;3;Nature,Housing
A;housing-celebrationtoast-leaf-top01;Ornaments;MID;Golden leaf long;28;14;3;Nature,Housing
A;UI-World-Quest-golden-line;Ornaments;TWW;Golden line;350;5;3;Gold
T;6872233;Ornaments;MID;Green crystal;256;256;3;Nature,Crystal
T;5875457;Ornaments;TWW;Green leaf;128;128;3;Nature
A;housing-bulletingboard-list-bg;Ornaments;MID;Green leaf sprig;32;42;3;Nature,Housing
T;1719596;Ornaments;BFA;Leafy plant - tall;293;505;2;Nature;0.0293,0.60156,0.01367,1
T;1719596;Ornaments;BFA;Leafy vine plant;187;287;2;Nature;0.62305,0.98828,0.03711,0.59766
T;1719596;Ornaments;BFA;Curly vine;215;81;3;Nature;0.54297,0.96289,0.79883,0.95703
A;housing-dashboard-tasks-listitem-flag;Ornaments;MID;Green pennant;68;69;3;Nature
A;islands-queue-titlesign;Ornaments;BFA;Island title sign;283;82;3;Naval
A;shadowlands-landingpage-callingsdecor-kyrian;Ornaments;SL;Kyrian callings decor;169;42;3;Kyrian,Covenant
A;UI-Frame-Kyrian-Ribbon;Ornaments;SL;Kyrian ribbon;281;84;3;Kyrian,Parchment
A;UI-Frame-Kyrian-Subtitle;Ornaments;SL;Kyrian subtitle;207;30;3;Kyrian
A;kyrian-scenario-TitleBG;Ornaments;SL;Kyrian title crest;467;141;3;Kyrian
T;4212603;Ornaments;DF;Leaf litter (still);97;53;3;Nature;0.2832,0.47266,0.01953,0.22656
A;Maw-tooltip-topper;Ornaments;SL;Maw tooltip topper;95;27;3;Maw
A;midnight-score-topper;Ornaments;MID;Midnight score topper;467;71;3;Midnight,Void
A;midnight-scenario-titlebg;Ornaments;MID;Midnight title crest;319;126;3;Midnight,Void
A;shadowlands-landingpage-callingsdecor-necrolord;Ornaments;SL;Necrolord callings decor;169;42;3;Necrolord,Covenant
A;UI-Frame-Necrolord-Ribbon;Ornaments;SL;Necrolord ribbon;281;84;3;Necrolord,Parchment
A;UI-Frame-Necrolord-Subtitle;Ornaments;SL;Necrolord subtitle;207;30;3;Necrolord
A;shadowlands-landingpage-callingsdecor-nightfae;Ornaments;SL;Night Fae callings decor;169;42;3;NightFae,Covenant
A;UI-Frame-NightFae-Ribbon;Ornaments;SL;Night Fae ribbon;281;84;3;NightFae,Parchment
A;UI-Frame-NightFae-Subtitle;Ornaments;SL;Night Fae subtitle;207;30;3;NightFae
A;islands-queue-card-namescroll;Ornaments;BFA;Parchment name scroll;198;58;3;Parchment
A;AllianceFrame_Title-End;Ornaments;BFA;Parchment scroll end;78;61;3;Parchment
T;1519557;Ornaments;LEG;Pink petals (still);18;18;3;Nature;0.77344,0.84375,0.00391,0.07422
T;6891934;Ornaments;MID;Pink ring pattern (still);48;60;3;Arcane;0.39453,0.48828,0,0.11719
A;plunderstorm-actionbar-topper-offensive;Ornaments;TWW;Plunderstorm thin topper;708;96;3;Plunderstorm,Gold
T;1865796;Ornaments;BFA;Red feather - long;120;45;2;Phoenix,Fire;0.01172,0.48047,0.21484,0.39062
T;1865796;Ornaments;BFA;Red feather;108;40;2;Phoenix,Fire;0.54688,0.96875,0.125,0.28125
A;UI-Journeys-Renown-divider;Ornaments;SL;Renown divider;733;16;3;Neutral
T;7967038;Ornaments;MID;Ring dot pattern (still);42;57;3;Neutral;0.52344,0.60547,0.00391,0.11523
T;2395667;Ornaments;BFA;Rock chunk - tall;179;226;3;Earth,Stone;0.06836,0.41797,0.03516,0.47656
T;2395667;Ornaments;BFA;Rock chunk - flat;206;150;3;Earth,Stone;0.06641,0.46875,0.63867,0.93164
T;2458550;Ornaments;BFA;Rock chunk - layered;152;212;3;Earth,Stone;0.11133,0.4082,0.04883,0.46289
T;2458550;Ornaments;BFA;Rock chunk - wedge;181;124;3;Earth,Stone;0.08789,0.44141,0.66797,0.91016
T;3722816;Ornaments;SL;Rock - flat;98;72;3;Earth,Stone;0.05078,0.43359,0.10547,0.38672
T;3722816;Ornaments;SL;Rock - round;81;90;3;Earth,Stone;0.60547,0.92188,0.5625,0.91406
T;3636389;Ornaments;SL;Runecarver tooltip ornament;128;32;3;Runecarving,Shadow
A;ScenarioTrackerToast-FinalFiligree;Ornaments;WOD;Scenario final filigree;235;69;3;Gold
T;797169;Ornaments;WOD;Screaming ghost face;128;128;3;Spooky,Shadow
A;UI-Achievement-Guild-Flag-Short;Ornaments;SL;Short banner shape;65;68;3;Neutral
T;6029065;Ornaments;MID;Silver gem setting;128;128;3;Crystal,Neutral
A;QuestLog-frame-filigree;Ornaments;TWW;Small filigree crest;48;19;3;Gold
A;Banner-SmallFiligree;Ornaments;WOD;Small gold filigree;61;19;3;Gold
A;honorsystem-prestige-smallwreath;Ornaments;LEG;Small gold wreath;89;53;3;Gold
A;housing-decorative-foliage-right;Ornaments;MID;Small vine sprig;20;38;3;Nature,Housing
A;spellbook-background-evergreen-ribbon;Ornaments;TWW;Spellbook ribbon;102;557;3;Parchment
T;1563103;Ornaments;LEG;Stone shell;512;512;3;Earth
A;bonusobjectives-title-icon-honor;Ornaments;LEG;Swords and laurel;244;181;3;Neutral
T;2576971;Ornaments;BFA;Teal crown ring;256;256;3;Water,Frost
T;1725689;Ornaments;BFA;Teal crystal plate;256;256;3;Water,Crystal
T;2159766;Masks and shapes;BFA;Torn cloth mask - wide;101;118;3;Neutral;0.05078,0.44531,0.01172,0.47266
T;2159766;Masks and shapes;BFA;Torn cloth mask - flag;103;117;3;Neutral;0.54297,0.94531,0.51562,0.97266
A;thewarwithin-scenario-trackertoast-final-filigree;Ornaments;MID;Tracker toast filigree;483;138;3;Earth
T;2109775;Ornaments;BFA;Tumor blob;512;512;3;Blood,Plague
A;shadowlands-landingpage-callingsdecor-venthyr;Ornaments;SL;Venthyr callings decor;169;42;3;Venthyr,Covenant
A;UI-Frame-Venthyr-Ribbon;Ornaments;SL;Venthyr ribbon;281;84;3;Venthyr,Parchment
A;BattleHUD-Versus;Ornaments;WOD;Versus frame;155;65;3;Gold
T;3572400;Ornaments;SL;Dark crack web;1024;1024;3;NightFae,Nature
T;4898622;Ornaments;DF;Void shard - starry;108;150;2;Void,Celestial;0.28711,0.49805,0,0.29297
T;4898622;Ornaments;DF;Void shard - large;104;184;2;Void,Celestial;0.4707,0.67383,0.33008,0.68945
T;4898622;Ornaments;DF;Void shard - tall;90;137;2;Void,Celestial;0.60352,0.7793,0.72461,0.99219
A;ui-frame-thewarwithin-ribbon;Ornaments;TWW;War Within ribbon;281;84;3;Earth
A;house-chest-corbel-topright;Ornaments;MID;Wood corbel;146;96;3;Wood
A;decor-abilitybar-divider;Ornaments;MID;Wood divider;20;92;3;Wood
A;housing-dashboard-filigree-corner-TL;Ornaments;MID;Wood filigree corner;54;42;3;Wood
A;housing-dashboard-filigree-corner-TR;Ornaments;MID;Wood filigree corner;54;42;3;Wood
T;1053205;Fonts and numbers;WOD;Alliance alt power number 0;17;22;2;Alliance,Gold;0,0.13281,0.07812,0.42188
T;1053205;Fonts and numbers;WOD;Alliance alt power number 1;11;23;2;Alliance,Gold;0.14062,0.22656,0.0625,0.42188
T;1053205;Fonts and numbers;WOD;Alliance alt power number 2;17;22;2;Alliance,Gold;0.25,0.38281,0.07812,0.42188
T;1053205;Fonts and numbers;WOD;Alliance alt power number 3;16;22;2;Alliance,Gold;0.375,0.5,0.07812,0.42188
T;1053205;Fonts and numbers;WOD;Alliance alt power number 4;18;22;2;Alliance,Gold;0.49219,0.63281,0.07812,0.42188
T;1053205;Fonts and numbers;WOD;Alliance alt power number 5;16;22;2;Alliance,Gold;0.625,0.75,0.07812,0.42188
T;1053205;Fonts and numbers;WOD;Alliance alt power number 6;18;22;2;Alliance,Gold;0.74219,0.88281,0.07812,0.42188
T;1053205;Fonts and numbers;WOD;Alliance alt power number 7;16;22;2;Alliance,Gold;0.875,1,0.07812,0.42188
T;1053205;Fonts and numbers;WOD;Alliance alt power number 8;17;22;2;Alliance,Gold;0,0.13281,0.57812,0.92188
T;1053205;Fonts and numbers;WOD;Alliance alt power number 9;18;22;2;Alliance,Gold;0.11719,0.25781,0.57812,0.92188
T;1053205;Fonts and numbers;WOD;Alliance alt power number slash;15;24;2;Alliance,Gold;0.25781,0.375,0.5625,0.9375
A;services-number-1;Fonts and numbers;LEG;Gold numeral;71;79;2;Gold
A;services-number-2;Fonts and numbers;LEG;Gold numeral;71;79;2;Gold
A;services-number-3;Fonts and numbers;LEG;Gold numeral;71;79;2;Gold
A;services-number-4;Fonts and numbers;LEG;Gold numeral;71;79;2;Gold
A;services-number-6;Fonts and numbers;LEG;Gold numeral;71;79;2;Gold
A;services-number-7;Fonts and numbers;LEG;Gold numeral;71;79;2;Gold
A;services-number-8;Fonts and numbers;LEG;Gold numeral;71;79;2;Gold
A;services-number-9;Fonts and numbers;LEG;Gold numeral;71;79;2;Gold
A;VAS-number-1;Fonts and numbers;TWW;Gold numeral 1;36;36;2;Gold
A;VAS-number-2;Fonts and numbers;TWW;Gold numeral 2;36;36;2;Gold
A;VAS-number-3;Fonts and numbers;TWW;Gold numeral 3;36;36;2;Gold
A;VAS-number-4;Fonts and numbers;TWW;Gold numeral 4;36;36;2;Gold
A;VAS-number-5;Fonts and numbers;TWW;Gold numeral 5;36;36;2;Gold
T;999632;Fonts and numbers;WOD;Gold runic script strip;128;128;2;Runic,Holy
T;985509;Fonts and numbers;WOD;Horde alt power number 0;17;23;2;Horde;0,0.13281,0.0625,0.42188
T;985509;Fonts and numbers;WOD;Horde alt power number 1;12;23;2;Horde;0.14062,0.23438,0.0625,0.42188
T;985509;Fonts and numbers;WOD;Horde alt power number 2;17;22;2;Horde;0.25,0.38281,0.07812,0.42188
T;985509;Fonts and numbers;WOD;Horde alt power number 3;16;22;2;Horde;0.375,0.5,0.07812,0.42188
T;985509;Fonts and numbers;WOD;Horde alt power number 4;18;22;2;Horde;0.49219,0.63281,0.07812,0.42188
T;985509;Fonts and numbers;WOD;Horde alt power number 5;16;22;2;Horde;0.625,0.75,0.07812,0.42188
T;985509;Fonts and numbers;WOD;Horde alt power number 6;18;22;2;Horde;0.74219,0.88281,0.07812,0.42188
T;985509;Fonts and numbers;WOD;Horde alt power number 7;16;22;2;Horde;0.875,1,0.07812,0.42188
T;985509;Fonts and numbers;WOD;Horde alt power number 8;17;23;2;Horde;0,0.13281,0.5625,0.92188
T;985509;Fonts and numbers;WOD;Horde alt power number 9;18;23;2;Horde;0.11719,0.25781,0.5625,0.92188
T;985509;Fonts and numbers;WOD;Horde alt power number slash;15;24;2;Horde;0.25781,0.375,0.5625,0.9375
T;985511;Fonts and numbers;WOD;Material counter number 0;17;23;2;Earth;0,0.13281,0.0625,0.42188
T;985511;Fonts and numbers;WOD;Material counter number 1;12;23;2;Earth;0.14062,0.23438,0.0625,0.42188
T;985511;Fonts and numbers;WOD;Material counter number 2;17;22;2;Earth;0.25,0.38281,0.07812,0.42188
T;985511;Fonts and numbers;WOD;Material counter number 3;16;22;2;Earth;0.375,0.5,0.07812,0.42188
T;985511;Fonts and numbers;WOD;Material counter number 4;18;22;2;Earth;0.49219,0.63281,0.07812,0.42188
T;985511;Fonts and numbers;WOD;Material counter number 5;16;22;2;Earth;0.625,0.75,0.07812,0.42188
T;985511;Fonts and numbers;WOD;Material counter number 6;18;22;2;Earth;0.74219,0.88281,0.07812,0.42188
T;985511;Fonts and numbers;WOD;Material counter number 7;16;22;2;Earth;0.875,1,0.07812,0.42188
T;985511;Fonts and numbers;WOD;Material counter number 8;17;23;2;Earth;0,0.13281,0.5625,0.92188
T;985511;Fonts and numbers;WOD;Material counter number 9;18;23;2;Earth;0.11719,0.25781,0.5625,0.92188
T;985511;Fonts and numbers;WOD;Material counter number slash;15;24;2;Earth;0.25781,0.375,0.5625,0.9375
T;796707;Fonts and numbers;WOD;Mogu gold counter number 0;17;23;2;Gold,Eastern;0,0.13281,0.0625,0.42188
T;796707;Fonts and numbers;WOD;Mogu gold counter number 1;12;23;2;Gold,Eastern;0.14062,0.23438,0.0625,0.42188
T;796707;Fonts and numbers;WOD;Mogu gold counter number 2;16;23;2;Gold,Eastern;0.25,0.375,0.0625,0.42188
T;796707;Fonts and numbers;WOD;Mogu gold counter number 3;16;23;2;Gold,Eastern;0.375,0.5,0.0625,0.42188
T;796707;Fonts and numbers;WOD;Mogu gold counter number 4;18;22;2;Gold,Eastern;0.49219,0.63281,0.07812,0.42188
T;796707;Fonts and numbers;WOD;Mogu gold counter number 5;16;22;2;Gold,Eastern;0.625,0.75,0.07812,0.42188
T;796707;Fonts and numbers;WOD;Mogu gold counter number 6;18;23;2;Gold,Eastern;0.74219,0.88281,0.0625,0.42188
T;796707;Fonts and numbers;WOD;Mogu gold counter number 7;16;22;2;Gold,Eastern;0.875,1,0.07812,0.42188
T;796707;Fonts and numbers;WOD;Mogu gold counter number 8;17;23;2;Gold,Eastern;0,0.13281,0.5625,0.92188
T;796707;Fonts and numbers;WOD;Mogu gold counter number 9;18;23;2;Gold,Eastern;0.11719,0.25781,0.5625,0.92188
T;796707;Fonts and numbers;WOD;Mogu gold counter number slash;15;24;2;Gold,Eastern;0.25781,0.375,0.5625,0.9375
T;927630;Fonts and numbers;WOD;Ogre counter number 0;17;21;2;Earth,Fire;0,0.13281,0.09375,0.42188
T;927630;Fonts and numbers;WOD;Ogre counter number 2;15;21;2;Earth,Fire;0.25,0.36719,0.09375,0.42188
T;927630;Fonts and numbers;WOD;Ogre counter number 3;15;21;2;Earth,Fire;0.38281,0.5,0.09375,0.42188
T;927630;Fonts and numbers;WOD;Ogre counter number 4;16;20;2;Earth,Fire;0.5,0.625,0.09375,0.40625
T;927630;Fonts and numbers;WOD;Ogre counter number 5;16;21;2;Earth,Fire;0.625,0.75,0.09375,0.42188
T;927630;Fonts and numbers;WOD;Ogre counter number 7;15;20;2;Earth,Fire;0.88281,1,0.09375,0.40625
T;927630;Fonts and numbers;WOD;Ogre counter number 1;13;19;2;Earth,Fire;0.13281,0.23438,0.10938,0.40625
T;927630;Fonts and numbers;WOD;Ogre counter number 6;18;20;2;Earth,Fire;0.74219,0.88281,0.10938,0.42188
T;927630;Fonts and numbers;WOD;Ogre counter number 8;17;21;2;Earth,Fire;0.00000,0.12890,0.59375,0.92188
T;927630;Fonts and numbers;WOD;Ogre counter number 9;17;21;2;Earth,Fire;0.12890,0.25781,0.59375,0.92188
T;927630;Fonts and numbers;WOD;Ogre counter number slash;15;23;2;Earth,Fire;0.25,0.36719,0.5625,0.92188
T;927630;Fonts and numbers;WOD;Ogre counter number 0 (alt);18;21;2;Earth,Fire;0.36719,0.50781,0.59375,0.92188
T;6237782;Fonts and numbers;MID;Slot machine seven;256;256;2;Festive
T;900977;Fonts and numbers;WOD;Teal runic script strip;128;128;2;Runic,Frost
A;Soulbind_Portrait_Draven;Other;SL;Draven portrait;603;558;2;Venthyr,Soulbind
A;Soulbind_Portrait_Dreamweaver;Other;SL;Dreamweaver portrait;603;558;2;NightFae,Soulbind
A;Soulbind_Portrait_Emeni;Other;SL;Emeni portrait;629;558;2;Necrolord,Soulbind
A;Soulbind_Portrait_Heirmir;Other;SL;Heirmir portrait;572;558;2;Necrolord,Soulbind
A;Soulbind_Portrait_Kleia;Other;SL;Kleia portrait;603;558;2;Kyrian,Soulbind
A;Soulbind_Portrait_Korayn;Other;SL;Korayn portrait;603;558;2;NightFae,Soulbind
T;1237489;Other;LEG;Lions gate portal vignette;256;256;2;Alliance
A;Soulbind_Portrait_Marileth;Other;SL;Marileth portrait;572;558;2;Necrolord,Soulbind
A;Soulbind_Portrait_Mikanikos;Other;SL;Mikanikos portrait;578;558;2;Kyrian,Soulbind
A;Soulbind_Portrait_Nadjia;Other;SL;Nadjia portrait;629;558;2;Venthyr,Soulbind
A;Soulbind_Portrait_Niya;Other;SL;Niya portrait;578;558;2;NightFae,Soulbind
A;Soulbind_Portrait_Pelagos;Other;SL;Pelagos portrait;578;558;2;Kyrian,Soulbind
T;1068322;Other;WOD;Stormshield portal vignette;256;256;2;Alliance
T;1406103;Other;LEG;Suramar city vignette;256;256;2;Nightborne
T;1406130;Other;LEG;Suramar crescent vignette;256;256;2;Nightborne,Celestial
T;1406081;Other;LEG;Suramar portal vignette;256;256;2;Nightborne
A;Soulbind_Portrait_Theotar;Other;SL;Theotar portrait;608;558;2;Venthyr,Soulbind
T;1068324;Other;WOD;Warspear portal vignette;256;256;2;Horde
A;Ships_DreadnaughtA-Portrait;Other;WOD;Alliance dreadnaught;152;128;3;Naval,Alliance
A;Ships_GalleonA-Portrait;Other;WOD;Alliance galleon;152;128;3;Naval,Alliance
A;Ships_SubmarineA-Portrait;Other;WOD;Alliance submarine;152;128;3;Naval,Tech
A;Ships_CarrierA-Portrait;Other;WOD;Carrier ship;152;128;3;Naval,Tech
A;Ships_Dreadnaught-Portrait;Other;WOD;Dreadnaught ship;152;128;3;Naval,Horde
A;Ships_CargoShip-Portrait;Other;WOD;Gold cargo ship;152;128;3;Naval,Gold
A;Ships_DreadnaughtH-Portrait;Other;WOD;Horde dreadnaught;152;128;3;Naval,Horde,Shadow
A;Ships_GalleonH-Portrait;Other;WOD;Horde galleon;152;128;3;Naval,Horde
A;Ships_SubmarineH-Portrait;Other;WOD;Horde submarine;152;128;3;Naval,Tech
A;Ships_Carrier-Portrait;Other;WOD;Iron carrier ship;152;128;3;Naval,Tech
A;Ships_TroopTransport-Portrait;Other;WOD;Troop transport;152;128;3;Naval
]]
