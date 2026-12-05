--A SgtBlackDeer's mod--

local DevilDaggers = RegisterMod("Devil Daggers", 1);
local Devil = Isaac.GetPlayerTypeByName("Devil", false);
local TaintedDevil = Isaac.GetPlayerTypeByName("Tainted Devil", true);
local ddbody = Isaac.GetCostumeIdByPath("gfx/characters/costume_body_devil.anm2");
local ddbodyblue = Isaac.GetCostumeIdByPath("gfx/characters/costume_body_devil_blue.anm2");
local dd = Isaac.GetCostumeIdByPath("gfx/characters/costume_devil.anm2");
local ddblue = Isaac.GetCostumeIdByPath("gfx/characters/costume_devil_blue.anm2");
local tddbody = Isaac.GetCostumeIdByPath("gfx/characters/costume_body_tainted_devil.anm2");
local tddbodyblue = Isaac.GetCostumeIdByPath("gfx/characters/costume_body_tainted_devil_blue.anm2");
local tdd = Isaac.GetCostumeIdByPath("gfx/characters/costume_tainted_devil.anm2");
local tddblue = Isaac.GetCostumeIdByPath("gfx/characters/costume_tainted_devil_blue.anm2");
local COLLECTIBLE_THE_DAGGER = Isaac.GetItemIdByName("The Dagger");
local COLLECTIBLE_THE_POWER = Isaac.GetItemIdByName("The Power");
local CHALLENGE_DEVIL_DAGGERS = Isaac.GetChallengeIdByName("Devil Daggers");
local HudPickups = Sprite();
HudPickups:Load("gfx/ui/hudpickups.anm2", true);
local HudNumbers = Sprite();
HudNumbers:Load("gfx/ui/hudnumbers.anm2",true);
local BECKON_WAVE_ANM2 = "gfx/beckon_wave.anm2";   --animation of the wave: same file as the one of the BeckonWave entry of entities2.xml
local BECKON_WAVE_ON_FLOOR = true;                 --true: the wave is an effect lying on the floor (under the entities); false: drawn on top of everything
local BeckonWaveSprite = Sprite();
BeckonWaveSprite:Load(BECKON_WAVE_ANM2, true);
BeckonWaveSprite:Play("Wave", true);
local SkullSoundState = {};
local SkullKillLastPlay = {};   --frame of the last death sound played, per sound   --per skull sound: when it was last (re)started
local BeckonWaves = {};   --fallback (drawn on top of everything): waves currently expanding { pos = world position, start = frame }
local BeckonWaveVariant = Isaac.GetEntityVariantByName("BeckonWave");
--The effect really is declared in entities2.xml when the game knows an entity of this name and it is an effect
--(the "not found" value of the lookup functions is 0 or -1 depending on the case, so the variant alone isn't a reliable test)
--A variant of 0 would be the one of a vanilla effect: the entry of entities2.xml needs its own variant number.
local BeckonWaveDeclared = (BECKON_WAVE_ON_FLOOR and Isaac.GetEntityTypeByName("BeckonWave") == EntityType.ENTITY_EFFECT and BeckonWaveVariant ~= nil and BeckonWaveVariant > 0);
Isaac.DebugString("[Devil Daggers] BeckonWave effect: declared=" .. tostring(BeckonWaveDeclared) .. ", variant=" .. tostring(BeckonWaveVariant));
local Sound = SFXManager();
local spiderlingpos = nil;
local appearNO = Vector(170,220);
local appearNE = Vector(970,220);
local appearSO = Vector(170,660);
local appearSE = Vector(920,660);
local VARIANT_CHANCE = 50;
local MUTED_CHANCE = 20;
local ULTRA_CHANCE = 10;
local centerroom = Vector(580,390);
local scaled = false;
local upgraded = false;
local ascended = false;
local timespid = 0;
local timesquid1 = 690;
local timesquid2 = 690;
local timesquid3 = 690;
local timelev = 300;
local timeorb = 75;
local spacing = 17;                 --max distance between two segments (Centipede, Ghostpede)
local LEVIATHAN_FIRST_BECKON = 405;   --13.5 s after its appearance
local LEVIATHAN_BECKON_INTERVAL = 600; --then every 20 s
local ORB_BECKON_INTERVAL = 75;        --The Orb beckons every 2.5 s...
local ORB_PAUSE_FRAMES = 30;           --...and its timer is frozen while it takes damage (and this many frames after the last hit)
local GEM_LIFETIME = 300;            --a gem lives 10 s (in frames)
local GEM_BLINK_FRAMES = 90;         --it blinks during its last 3 s...
local GEM_BLINK_SLOW = 6;            --...switching every 6 frames, then every 3 frames in the last 1.5 s
local GEM_BLINK_FAST = 3;
local GEM_DIM = Color(1, 1, 1, 0.2, 0, 0, 0);
local GEM_NORMAL = Color(1, 1, 1, 1, 0, 0, 0);
local SPIDER_COVER_DELAY = 30;       --a spider that has been hit covers itself once it hasn't been hit for 1 s
local SPIDER_COVERED_FRAMES = 60;    --it stays covered 2 s, whatever happens, then comes out again
local SPIDER_SWEEP_FRAMES = 30;      --time (1 s) to go from one side to the other while walking
local SPIDER_I_AMPLITUDE = 25;       --Spider I walks 25 px on each side of its spawn point
local SPIDER_II_AMPLITUDE = 12.5;    --Spider II: half of it
local EGG_HATCH_FRAMES = 300;        --an egg hatches 5 spiderlings after 10 s
local LEVIATHAN_INTRO_FRAMES = 255;   --on appearing, the Leviathan flashes red/black, is invulnerable and harmless for 5 s
local LEVIATHAN_PULL_RADIUS = 200;    --the Leviathan attracts the player when closer than this (pixels)
local LEVIATHAN_PULL_FORCE = 0.35;    --pull added to the player's velocity each frame at point blank (fades to 0 at the radius)
local BECKON_WAVE_FRAMES = 36;        --a beckon wave expands during 1.2 s...
local BECKON_WAVE_RADIUS = 520;       --...up to this radius (pixels) while fading out
local BECKON_WAVE_RING_RADIUS = 116;  --radius of the ring drawn in beckon_wave.png (pixels)
local ORB_HAS_WAVE = true;            --The Orb also sends a wave when it beckons
local SPIDER_SPAWN_SOUND_FRAMES = 180;  --assumed length of the spider spawn sounds (frames): killing the spider during this time stops its sound
local SKULL_SOUND_RESTART_FRAMES = 30;   --a skull sound is restarted when a new skull of its kind appears, at most once per second (0 = every skull)
local SPIDER_DEATH_FRAMES = 20;          --death animation of the spiders: 20 frames (0.67 s)...
local SPIDER_DEATH_DROP = 10;            --...during which they sink by 10 pixels (visual only), tinted red
local SPIDER_DEATH_RED = Color(1, 0.25, 0.25, 1, 0.55, 0, 0);
local ORB_HIDDEN = Color(1, 1, 1, 0, 0, 0, 0);
local ORB_MAX_WAIT_FRAMES = 150;      --The Orb waits for the end of the Leviathan's death animation, at most 5 s
local SKULL_KILL_SOUND_COOLDOWN = 3;   --minimum frames between two death sounds of the same kind (skulls dying together would be too loud)
local BECKON_SPEED = 7;
local BECKON_FLASH_FRAMES = 4;       --skulls called by a beckon alternate red / black every 4 frames
local BECKON_RED = Color(1, 0.25, 0.25, 1, 0.55, 0, 0);
local BECKON_BLACK = Color(0.15, 0.15, 0.15, 1, 0, 0, 0);
local SKULL_NORMAL_COLOR = Color(1, 1, 1, 1, 0, 0, 0);
local LEVIATHAN_BLINK_FAST = 3;      --while appearing, the Leviathan blinks like a gem: very fast at first (switch every 3 frames)...
local LEVIATHAN_BLINK_SLOW = 12;     --...then slower and slower (every 12 frames at the end of the intro)
local BECKON_RED_DIM = Color(1, 0.25, 0.25, 0.2, 0.55, 0, 0);
local BECKON_BLACK_DIM = Color(0.15, 0.15, 0.15, 0.2, 0, 0, 0);            --speed of the skulls flying to the Leviathan / The Orb after a beckon
local GIGAPEDE_SPACING = 11;        --max distance between two Gigapede segments (lower = tighter)
local wavesbegin = 0;
local start = 0;
local giorgh = 0;
local SkullQueue = {};          --skulls waiting to appear, one at a time
local SKULL_SPAWN_INTERVAL = 2; --frames between two skulls of a wave (30 frames = 1 second)
local GIGAPEDE_TRIO = 3;   --Gigapedes spawned at 259s in the original spawnset (lower it if the game lags)
local tablepos = { appearNO, appearNE, appearSO, appearSE };
local tableposthorn = { Vector(350,320), Vector(770,290), Vector(290,520), Vector(720,520) };

PickupVariant.GEMS = Isaac.GetEntityVariantByName("Gems");

SoundEffect.GettingGems = Isaac.GetSoundIdByName("getgems");
SoundEffect.GettingGemsPlus = Isaac.GetSoundIdByName("getgemsplus");
SoundEffect.Dies = Isaac.GetSoundIdByName("isdead");
SoundEffect.Debut = Isaac.GetSoundIdByName("debut");
SoundEffect.Shot = Isaac.GetSoundIdByName("shot");
SoundEffect.ShotPlus = Isaac.GetSoundIdByName("shotplus");
SoundEffect.Firing = Isaac.GetSoundIdByName("5fire");
SoundEffect.FiringPlus = Isaac.GetSoundIdByName("35fire");
SoundEffect.FiringPlusPlus = Isaac.GetSoundIdByName("75fire");
SoundEffect.levelup = Isaac.GetSoundIdByName("5levelup");
SoundEffect.levelupplus = Isaac.GetSoundIdByName("35levelup");
SoundEffect.levelupplusplus = Isaac.GetSoundIdByName("75levelup");
SoundEffect.idleskulli = Isaac.GetSoundIdByName("idleskull1");
SoundEffect.idleskullii = Isaac.GetSoundIdByName("idleskull2");
SoundEffect.idleskulliii = Isaac.GetSoundIdByName("idleskull3");
SoundEffect.idleskulliv = Isaac.GetSoundIdByName("idleskull4");
SoundEffect.idleskullimuted = Isaac.GetSoundIdByName("idleskull1muted");
SoundEffect.idleskulliimuted = Isaac.GetSoundIdByName("idleskull2muted");
SoundEffect.idleskulliiimuted = Isaac.GetSoundIdByName("idleskull3muted");
SoundEffect.idleskullivmuted = Isaac.GetSoundIdByName("idleskull4muted");
SoundEffect.spawnsquidi = Isaac.GetSoundIdByName("spawnsquid1");
SoundEffect.spawnsquidii = Isaac.GetSoundIdByName("spawnsquid2");
SoundEffect.spawnsquidiii = Isaac.GetSoundIdByName("spawnsquid3");
SoundEffect.idlesquidi = Isaac.GetSoundIdByName("idlesquid1");
SoundEffect.idlesquidii = Isaac.GetSoundIdByName("idlesquid2");
SoundEffect.idlesquidiii = Isaac.GetSoundIdByName("idlesquid3");
SoundEffect.wave1 = Isaac.GetSoundIdByName("spawnwave1");
SoundEffect.wave2 = Isaac.GetSoundIdByName("spawnwave2");
SoundEffect.wave3 = Isaac.GetSoundIdByName("spawnwave3");
SoundEffect.spawnegg = Isaac.GetSoundIdByName("spawnegg");
SoundEffect.spawnspideri = Isaac.GetSoundIdByName("spawnspider1");
SoundEffect.spawnspiderii = Isaac.GetSoundIdByName("spawnspider2");
SoundEffect.idlespideri = Isaac.GetSoundIdByName("idlespider1");
SoundEffect.idlespiderii = Isaac.GetSoundIdByName("idlespider2");
SoundEffect.eat1 = Isaac.GetSoundIdByName("eating1");
SoundEffect.eat2 = Isaac.GetSoundIdByName("eating2");
SoundEffect.idlecenti = Isaac.GetSoundIdByName("idlecenti");
SoundEffect.idlegiga = Isaac.GetSoundIdByName("idlegiga");
SoundEffect.idleghost = Isaac.GetSoundIdByName("idleghost");
SoundEffect.idlelev = Isaac.GetSoundIdByName("idlelev");
SoundEffect.spawnlev = Isaac.GetSoundIdByName("spawnlev");
SoundEffect.levmuted = Isaac.GetSoundIdByName("levmuted");
SoundEffect.levbeckon = Isaac.GetSoundIdByName("levbeckon");
SoundEffect.killleviathan = Isaac.GetSoundIdByName("killleviathan");
SoundEffect.levkill = Isaac.GetSoundIdByName("levkill");
SoundEffect.killspider = Isaac.GetSoundIdByName("killspider");
SoundEffect.killskull1 = Isaac.GetSoundIdByName("killskull1");
SoundEffect.killskull2 = Isaac.GetSoundIdByName("killskull2");
SoundEffect.killskull3 = Isaac.GetSoundIdByName("killskull3");
SoundEffect.killskull4 = Isaac.GetSoundIdByName("killskull4");


GEMS = {
    SUBTYPE_GEMS = 1
}

local Enemies = {
    ENTITY_SQUID = Isaac.GetEntityTypeByName("Squids"),
    ENTITY_SPIDER = Isaac.GetEntityTypeByName("Spiders"),
    ENTITY_EGG = Isaac.GetEntityTypeByName("Eggs"),
    ENTITY_LEVIATHAN = Isaac.GetEntityTypeByName("Leviathan")
}

local EnemyVariant = {
    EGGI = Isaac.GetEntityVariantByName("Egg I"),
    EGGII = Isaac.GetEntityVariantByName("Egg II"),
    SPIDERLING = Isaac.GetEntityVariantByName("Spiderling"),
    SQUIDI = Isaac.GetEntityVariantByName("Squid I"),
    SQUIDII = Isaac.GetEntityVariantByName("Squid II"),
    SQUIDIII = Isaac.GetEntityVariantByName("Squid III"),
    SPIDERI = Isaac.GetEntityVariantByName("Spider I"),
    SPIDERII = Isaac.GetEntityVariantByName("Spider II"),
    THORN = Isaac.GetEntityVariantByName("Thorn"),
    SKULLI = Isaac.GetEntityVariantByName("Skull I"),
    SKULLII = Isaac.GetEntityVariantByName("Skull II"),
    SKULLIII = Isaac.GetEntityVariantByName("Skull III"),
    SKULLIV = Isaac.GetEntityVariantByName("Skull IV"),
    SKULLItransmuted = Isaac.GetEntityVariantByName("Skull I muted"),
    SKULLIItransmuted = Isaac.GetEntityVariantByName("Skull II muted"),
    SKULLIIItransmuted = Isaac.GetEntityVariantByName("Skull III muted"),
    SKULLIVtransmuted = Isaac.GetEntityVariantByName("Skull IV muted"),
    CENTIPEDE = Isaac.GetEntityVariantByName("Centipede"),
    GIGAPEDE = Isaac.GetEntityVariantByName("Gigapede"),
    GHOSTPEDE = Isaac.GetEntityVariantByName("Ghostpede"),
    LEVIATHAN = Isaac.GetEntityVariantByName("Leviathan"),
    THEORB = Isaac.GetEntityVariantByName("The Orb")
}

--Beckon: every living skull at this moment is called by the Leviathan / The Orb--
local function IsBeckonableSkull(e)
    return (e.Type == EntityType.ENTITY_FLY_L2 and (e.Variant == EnemyVariant.SKULLI or e.Variant == EnemyVariant.SKULLIII or e.Variant == EnemyVariant.SKULLIV))
        or (e.Type == EntityType.ENTITY_MAGGOT and e.Variant == EnemyVariant.SKULLII);
end

--The wave is made of two effect entities (red outer ring, black inner ring) drawn on the floor, i.e. under every entity--
local BeckonWaveLogged = false;

local function SpawnBeckonWaveEffects(pos)
    for ring = 1, 2 do
        local effect = Isaac.Spawn(EntityType.ENTITY_EFFECT, BeckonWaveVariant, 0, pos, Vector(0,0), nil);

        if effect == nil then
            error("Isaac.Spawn returned nothing for the BeckonWave effect (type " .. tostring(EntityType.ENTITY_EFFECT) .. ", variant " .. tostring(BeckonWaveVariant) .. ")");
        end

        effect:AddEntityFlags(EntityFlag.FLAG_RENDER_FLOOR);
        effect:GetData().WaveRing = ring;
        effect:GetSprite():Play("Wave", true);
        effect:GetSprite().Scale = Vector(0.01, 0.01);

        if not BeckonWaveLogged then
            --Written once in log.txt: lets us check what the game really created--
            BeckonWaveLogged = true;
            local okFile, fileName = pcall(function() return effect:GetSprite():GetFilename(); end);
            Isaac.DebugString("[Devil Daggers] wave effect spawned: type=" .. tostring(effect.Type) .. ", variant=" .. tostring(effect.Variant) .. ", sprite file=" .. tostring(okFile and fileName or "unknown"));
        end
    end
end

local function Beckon(source)
    Sound:Play(SoundEffect.levbeckon, 1, 0, false, 1);

    --A red / black wave starts from the Leviathan (or The Orb)--
    if source ~= nil and (source.Variant ~= EnemyVariant.THEORB or ORB_HAS_WAVE) then
        local onFloor = false;

        if BeckonWaveDeclared then
            --Protected: whatever goes wrong with the effect must never break the Leviathan, we draw the wave on top instead--
            local ok, err = pcall(SpawnBeckonWaveEffects, source.Position);

            if ok then
                onFloor = true;
            else
                Isaac.DebugString("[Devil Daggers] wave effect error: " .. tostring(err));
            end
        end

        if not onFloor then
            table.insert(BeckonWaves, { pos = Vector(source.Position.X, source.Position.Y), start = Game():GetFrameCount() });
        end
    end

    for _, e in ipairs(Isaac.GetRoomEntities()) do
        if IsBeckonableSkull(e) and e:Exists() and not e:IsDead() then
            e:GetData().Beckoned = true;
        end
    end
end

--Death sound of The Orb: played one single time, whichever way its death is detected--
local function PlayOrbKillSound(orb)
    local data = orb:GetData();

    if not data.KillSoundPlayed then
        data.KillSoundPlayed = true;
        Sound:Play(SoundEffect.killleviathan, 1, 0, false, 1);
    end
end

--The spawn sound belongs to the spider: it is played by the spider itself after the delay (so it never plays if the spider
--died before), and it is stopped if the spider dies while the sound is playing--
local function SpawnSpider(variant, soundId, soundDelay, position)
    local spider = Isaac.Spawn(Enemies.ENTITY_SPIDER, variant, 0, position, Vector(0,0), nil);
    local data = spider:GetData();
    data.SpawnSound = soundId;
    data.SpawnSoundDelay = soundDelay;
    return spider;
end

--One looping sound per kind of skull (shared by all the skulls of this kind, never one sound per skull)--
local SKULL_SOUNDS = {
    { variant = EnemyVariant.SKULLI, sound = SoundEffect.idleskulli, delay = 30, anims = { "Idle" } },
    { variant = EnemyVariant.SKULLII, sound = SoundEffect.idleskullii, delay = 0, anims = { "Move Up", "Move Down", "Move Hori" } },
    { variant = EnemyVariant.SKULLIII, sound = SoundEffect.idleskulliii, delay = 0, anims = { "Idle" } },
    { variant = EnemyVariant.SKULLIV, sound = SoundEffect.idleskulliv, delay = 0, anims = { "Idle" } },
    { variant = EnemyVariant.SKULLItransmuted, sound = SoundEffect.idleskullimuted, delay = 0, anims = { "Idle" } },
    { variant = EnemyVariant.SKULLIItransmuted, sound = SoundEffect.idleskulliimuted, delay = 0, anims = { "Move Up", "Move Down", "Move Hori" } },
    { variant = EnemyVariant.SKULLIIItransmuted, sound = SoundEffect.idleskulliiimuted, delay = 0, anims = { "Idle" } },
    { variant = EnemyVariant.SKULLIVtransmuted, sound = SoundEffect.idleskullivmuted, delay = 0, anims = { "Idle" } },
};

--Death sound of each kind of skull (the transmuted ones use the sound of their normal version)--
local SKULL_KILL_SOUNDS = {
    [EnemyVariant.SKULLI] = SoundEffect.killskull1,
    [EnemyVariant.SKULLII] = SoundEffect.killskull2,
    [EnemyVariant.SKULLIII] = SoundEffect.killskull3,
    [EnemyVariant.SKULLIV] = SoundEffect.killskull4,
    [EnemyVariant.SKULLItransmuted] = SoundEffect.killskull1,
    [EnemyVariant.SKULLIItransmuted] = SoundEffect.killskull2,
    [EnemyVariant.SKULLIIItransmuted] = SoundEffect.killskull3,
    [EnemyVariant.SKULLIVtransmuted] = SoundEffect.killskull4,
};

local function SkullIsSounding(skull, info)
    if not skull:IsActiveEnemy() or skull:IsDead() then
        return false;
    end

    if skull:HasEntityFlags(EntityFlag.FLAG_FREEZE) or skull:HasEntityFlags(EntityFlag.FLAG_MIDAS_FREEZE) or skull:HasEntityFlags(EntityFlag.FLAG_ICE_FROZEN) or skull:HasEntityFlags(EntityFlag.FLAG_ICE) then
        return false;
    end

    local sprite = skull:GetSprite();

    for _, anim in ipairs(info.anims) do
        if sprite:IsPlaying(anim) then
            return true;
        end
    end

    return false;
end

local function PedeSpacing(variant)
    if variant == EnemyVariant.GIGAPEDE then
        return GIGAPEDE_SPACING;
    end

    return spacing;
end

local TearFlagsLocal = {
    FLAG_HOMING = TearFlags.TEAR_HOMING,
    FLAG_PERSISTENT = TearFlags.TEAR_PERSISTENT,
    FLAG_SPLIT = TearFlags.TEAR_SPLIT,
    FLAG_QUADSPLIT = TearFlags.TEAR_QUADSPLIT
}

local EntityFlagsLocal = {
    FLAG_FREEZE = 1<<5,
    FLAG_MIDAS_FREEZE = 1<<10,
    FLAG_ICE_FROZEN = 1<<49,
    FLAG_ICE = 1<<50
}

UILayout = {
    GEMS_FRAME = 17,
    GEMS_ICON = Vector(56, 68),
    GEMS_NUM = Vector(72, 72)
}

local gemsDropLuck = {
    BASE_CHANCE = 30,
    BR_CHANCE = 60,
	MAX_LUCK = 12
}

local homingTearsLuck = {
	BASE_CHANCE = 30,
    LOW_LUCK = 2,
    MID_LUCK = 4,
	MAX_LUCK = 6
}

local Daggersstats = { 
    DAMAGE = 1,
    FIREDELAY = 7,
    SPEED = 0.1,
    SHOTSPEED = 1.5,
    TEARHEIGHT = -3,
    LUCK = -1,
    FLYING = false,                                 
    TEARFLAG = TearFlagsLocal.FLAG_PERSISTENT
}

SpidState = {
    INIT = 0,
    CHOICE = 1,
    IDLE = 2,
    HIDDEN = 3
}

--External ID Desription--
if not __eidItemDescriptions then         
  __eidItemDescriptions = {};
end

if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
    __eidItemDescriptions[COLLECTIBLE_THE_DAGGER] = "Stats up, turn tears into daggers piercing dead enemies#Activates gems drop increasing firedelay at 10, 70 and 150";
    __eidItemDescriptions[COLLECTIBLE_THE_POWER] = "Shotgun type fire#Activates gems drop giving homing tears chance at 10, 70 and 150";
else
    __eidItemDescriptions[COLLECTIBLE_THE_DAGGER] = "Stats up, turn tears into daggers piercing dead enemies#Activates gems drop increasing firedelay at 5, 35 and 75";
    __eidItemDescriptions[COLLECTIBLE_THE_POWER] = "Shotgun type fire#Activates gems drop giving homing tears chance at 5, 35 and 75";
end

--New game starting items--
function DevilDaggers:onGameStart(savestate, fromSave)
    local player = Isaac.GetPlayer(0);
    SkullQueue = {};
    SkullSoundState = {};
    SkullKillLastPlay = {};
    BeckonWaves = {};
    local level = Game():GetLevel();
    
    player:GetData().Gems = 0;
    
    if (savestate == false and player:GetPlayerType() == Devil) or (savestate == false and player:GetPlayerType() == TaintedDevil) then
        player:AddCollectible(COLLECTIBLE_THE_DAGGER, 1, true);
    end
    
    if (savestate == false and player:GetPlayerType() == Devil) then
        player:SetPocketActiveItem(COLLECTIBLE_THE_POWER, ActiveSlot.SLOT_POCKET, false);
    end
    
    if savestate == false and Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        player:AddCollectible(COLLECTIBLE_THE_POWER, 1, true);
    end
    
    if (savestate == false and player:GetPlayerType() == Devil) or (savestate == false and player:GetPlayerType() == TaintedDevil) or (savestate == false and Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS) then
        
        Sound:Play(SoundEffect.Debut, 1, 120, false, 1);
        level:Update();
    end
    
    --Setting Devil Daggers challenge--
    if savestate == false and Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        Isaac.ExecuteCommand("stage 10a");
        Isaac.ExecuteCommand("goto d.222");
    end
end
 
--UI Layout for the numbers--
function RenderNumber(n, Position)
    if n == nil then
        n = 0;
    end
    
    if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        HudNumbers:SetFrame("Idle", math.floor(n/100));
        HudNumbers:RenderLayer(0, Position);
        HudNumbers:SetFrame("Idle", (math.floor(n / 10) % 10));
        HudNumbers:RenderLayer(0, Position + Vector(6, 0));
        HudNumbers:SetFrame("Idle", n % 10);
        HudNumbers:RenderLayer(0, Position + Vector(12, 0));
    else
        HudNumbers:SetFrame("Idle", math.floor(n/10));
        HudNumbers:RenderLayer(0, Position);
        HudNumbers:SetFrame("Idle", n % 10);
        HudNumbers:RenderLayer(0, Position + Vector(6, 0));
    end
end

--UI layout for the gems--
function DevilDaggers:BeckonWaveEffectUpdate(effect)
    local progress = effect.FrameCount / BECKON_WAVE_FRAMES;

    if progress >= 1 then
        effect:Remove();
        return;
    end

    local scale = (BECKON_WAVE_RADIUS * progress) / BECKON_WAVE_RING_RADIUS;
    local fade = 1 - progress;
    local sprite = effect:GetSprite();

    if effect:GetData().WaveRing == 2 then
        scale = scale * 0.8;
        sprite.Color = Color(0.1, 0.1, 0.1, fade, 0, 0, 0);   --black inner ring
    else
        sprite.Color = Color(1, 0.2, 0.2, fade, 0.6, 0, 0);   --red outer ring
    end

    sprite.Scale = Vector(scale, scale);
end

function DevilDaggers:RenderBeckonWaves()
    if #BeckonWaves == 0 then
        return;
    end

    local frame = Game():GetFrameCount();

    for i = #BeckonWaves, 1, -1 do
        local wave = BeckonWaves[i];
        local progress = (frame - wave.start) / BECKON_WAVE_FRAMES;

        if progress >= 1 or progress < 0 then
            table.remove(BeckonWaves, i);
        else
            local screenPos = Isaac.WorldToScreen(wave.pos);
            local fade = 1 - progress;
            local scale = (BECKON_WAVE_RADIUS * progress) / BECKON_WAVE_RING_RADIUS;

            --Red outer ring--
            BeckonWaveSprite.Scale = Vector(scale, scale);
            BeckonWaveSprite.Color = Color(1, 0.2, 0.2, fade, 0.6, 0, 0);
            BeckonWaveSprite:RenderLayer(0, screenPos);

            --Black inner ring--
            BeckonWaveSprite.Scale = Vector(scale * 0.8, scale * 0.8);
            BeckonWaveSprite.Color = Color(0.1, 0.1, 0.1, fade, 0, 0, 0);
            BeckonWaveSprite:RenderLayer(0, screenPos);
        end
    end
end

function DevilDaggers:onRender()
    local player = Isaac.GetPlayer(0);
    
    if player:HasCollectible(COLLECTIBLE_THE_DAGGER) == true or player:HasCollectible(COLLECTIBLE_THE_POWER) == true then
        
        HudPickups:SetFrame("Idle", UILayout.GEMS_FRAME);
        HudPickups:RenderLayer(0, UILayout.GEMS_ICON);
        RenderNumber(player:GetData().Gems, UILayout.GEMS_NUM);        
    end
end

--Using The Power item--
function DevilDaggers:onUseItem(collectibleType)
    local player = Isaac.GetPlayer(0);
    local position = player.Position;
    local velocity = Vector(0,0);
    local direction = player:GetHeadDirection();
	local fireDirection = player:GetFireDirection();
    
    if player:HasCollectible(COLLECTIBLE_THE_POWER) == true then
        
        --Detecting head direction for the shot--
        if fireDirection ~= -1 then
            direction = fireDirection;
        end
    
        if direction == Direction.DOWN then
            position = Vector(position.X, position.Y + 8);
            velocity = Vector(0, 13);
        elseif direction == Direction.UP then
            position = Vector(position.X, position.Y - 5);
            velocity = Vector(0, -13);
        elseif direction == Direction.LEFT then
            position = Vector(position.X - 5, position.Y - 10);
            velocity = Vector(-13, 0);
        elseif direction == Direction.RIGHT then
            position = Vector(position.X + 5, position.Y - 10);
            velocity = Vector(13, 0);
        end
        
        --Shotgun type fire, sounds and homing daggers spawn chance--
        if upgraded == false then
            Sound:Play(SoundEffect.Shot, 2, 0, false, 1);
        else
            Sound:Play(SoundEffect.ShotPlus, 2, 0, false, 1);
        end
        
       
        for i = 1, 5 do
            local tear = player:FireTear(position, velocity:Rotated(math.random(-15, 15)), true, true, false);
            local roll = math.random(100);
            local data = player:GetData();
            local chance = nil;

            --Ascended is checked first: upgraded stays true once ascended is reached--
            if ascended == true then
                chance = ((100 - homingTearsLuck.BASE_CHANCE) * player.Luck / homingTearsLuck.MAX_LUCK) + homingTearsLuck.BASE_CHANCE;
            elseif upgraded == true then
                chance = ((100 - homingTearsLuck.BASE_CHANCE) * player.Luck / homingTearsLuck.MID_LUCK) + homingTearsLuck.BASE_CHANCE;
            end

            --Homing tears cost one gem each, never go below zero--
            if chance ~= nil and (data.Gems or 0) > 0 and roll <= chance then
                tear.TearFlags = tear.TearFlags | TearFlagsLocal.FLAG_HOMING;
                tear.TearFlags = tear.TearFlags | TearFlagsLocal.FLAG_QUADSPLIT;
                data.Gems = data.Gems - 1;
            end
        end

        SaveState();
    end
end

--Save Gems number--
function SaveState()
    local player = Isaac.GetPlayer(0);
    local SaveData = "";
    
    if player:GetData().Gems < 10 then
        SaveData = SaveData .. "0";
    end
         
    SaveData = SaveData .. player:GetData().Gems;
    DevilDaggers:SaveData(SaveData);
end


--Stats are recalculated through the cache (direct edits of player.Damage are lost at the next evaluation)--
local function RefreshStats(player)
    player:AddCacheFlags(CacheFlag.CACHE_DAMAGE | CacheFlag.CACHE_FIREDELAY);
    player:EvaluateItems();
end

--Endless waves--
local WAVE_START = 13680;   --frame at which the endless waves begin
local WAVE_CYCLE = 1650;    --a new wave cycle starts every WAVE_CYCLE frames
local WAVE_EVENTS = {       --events of one cycle, by frame offset from the cycle start
    [0]    = { "Nest1", "Nest1" },
    [90]   = { "Nest2" },
    [180]  = { "Nest3" },
    [420]  = { "Boss" },
    [570]  = { "Spid2" },
    [600]  = { "Spid1" },
    [630]  = { "Spid1" },
    [930]  = { "Thorn" },
    [960]  = { "Thorn" },
    [990]  = { "Thorn" },
    [1140] = { "Spid1" },
    [1170] = { "Spid1" },
    [1320] = { "Nest1" },
    [1470] = { "Nest1" },
    [1710] = { "Nest1" }
}

function DevilDaggers:Wave(start, cycle)
    local events = WAVE_EVENTS[Game().TimeCounter - start];

    if events == nil then
        return;
    end

    for _, name in ipairs(events) do
        if name == "Boss" then
            --Gigapedes for the first two cycles, Ghostpedes afterwards--
            if cycle < 2 then
                DevilDaggers:Giga();
            else
                DevilDaggers:Ghost();
            end
        else
            DevilDaggers[name](DevilDaggers);
        end
    end
end

function DevilDaggers:onUpdate(player)
    local player = Isaac.GetPlayer(0);
    local roll = math.random(100);
    local controller = player.ControllerIndex;
    local game = Game();
    local spid = nil;
    local entities = Isaac.GetRoomEntities();   --one single list per frame, shared by every loop below
    local levi = nil;                           --Leviathan / The Orb, searched once instead of once per entity
    local mutedPlayedThisFrame = false;

    local leviathan = nil;                      --the Leviathan itself (The Orb doesn't attract the player)
    local ghostpede = false;                    --true while a Ghostpede is alive
    local leviathanBody = false;                --true while a Leviathan entity still exists (even dying)

    for _, e in ipairs(entities) do
        if e.Type == EntityType.ENTITY_LARRYJR and e.Variant == EnemyVariant.GHOSTPEDE and e:Exists() and not e:IsDead() then
            ghostpede = true;
        end

        if e.Type == Enemies.ENTITY_LEVIATHAN and e.Variant == EnemyVariant.LEVIATHAN and e:Exists() then
            leviathanBody = true;
        end

        if e.Type == Enemies.ENTITY_LEVIATHAN and e:Exists() and not e:GetData().Waiting then
            levi = levi or e;

            if leviathan == nil and e.Variant == EnemyVariant.LEVIATHAN and not e:IsDead() and e.FrameCount >= LEVIATHAN_INTRO_FRAMES then
                leviathan = e;
            end
        end
    end

    --The Orb shows up when the Leviathan's death animation is over--
    for _, e in ipairs(entities) do
        if e.Type == Enemies.ENTITY_LEVIATHAN and e.Variant == EnemyVariant.THEORB then
            local orbData = e:GetData();

            if orbData.Waiting and (not leviathanBody or e.FrameCount >= ORB_MAX_WAIT_FRAMES) then
                orbData.Waiting = nil;
                orbData.NextBeckon = e.FrameCount + ORB_BECKON_INTERVAL;
                e:GetSprite().Color = SKULL_NORMAL_COLOR;
                e.EntityCollisionClass = orbData.NormalCollision or e.EntityCollisionClass;
            end
        end
    end

    --The Leviathan gently pulls the player towards it when he is close: the closer, the stronger--
    if leviathan ~= nil then
        local toLeviathan = leviathan.Position - player.Position;
        local distance = toLeviathan:Length();

        if distance > 1 and distance < LEVIATHAN_PULL_RADIUS then
            local strength = LEVIATHAN_PULL_FORCE * (1 - distance / LEVIATHAN_PULL_RADIUS);
            player.Velocity = player.Velocity + toLeviathan:Normalized() * strength;
        end
    end
        
    if game:GetFrameCount() == 1 then
        player:GetData().Gems = 0;
        scaled = false;
        upgraded = false;
        ascended = false;
    elseif player.FrameCount == 1 and DevilDaggers:HasData() then
        local DevilData = DevilDaggers:LoadData();
        player:GetData().Gems = tonumber(DevilData) or 0;
    end
    
    for _, entpede in ipairs(entities) do
        if entpede.Parent == nil and (entpede.Variant == EnemyVariant.CENTIPEDE or entpede.Variant == EnemyVariant.GIGAPEDE or entpede.Variant == EnemyVariant.GHOSTPEDE) and entpede:Exists() then
            local seg = entpede.Child;
            local gap = PedeSpacing(entpede.Variant);
    
            while seg do
                if seg.Position:Distance(seg.Parent.Position) > gap then
                    seg.Position = seg.Parent.Position + (seg.Position - seg.Parent.Position):Normalized() * gap;
                end
        
                seg = seg.Child;
            end
        end
    end
    
    --Spawning gems when certain enemy dies in the challenge mode--
    if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
                
        for _, entity in ipairs(entities) do
            local data = entity:GetData();
            entity = entity:ToNPC();
            
            if entity and entity:IsActiveEnemy(true) then
                
                if entity:IsDead() and not data.Died then
                    data.Died = true;
                    
                    if entity.Variant == EnemyVariant.SKULLII or entity.Variant == EnemyVariant.SKULLIII or entity.Variant == EnemyVariant.SKULLIItransmuted or entity.Variant == EnemyVariant.SKULLIIItransmuted or entity.Type == Enemies.ENTITY_SPIDER or entity.Variant == EnemyVariant.SQUIDI then
                        Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, entity.Position, entity.Velocity, nil);
                    end
                    
                    if entity.Variant == EnemyVariant.CENTIPEDE or entity.Variant == EnemyVariant.GIGAPEDE or entity.Variant == EnemyVariant.GHOSTPEDE then
                        Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, entity.Position, entity.Velocity, nil);
                        entity:Remove();
                    end
                    
                    if entity.Variant == EnemyVariant.LEVIATHAN then
                        --The Orb takes its place, but stays invisible until the Leviathan's death animation is over--
                        local newOrb = Isaac.Spawn(Enemies.ENTITY_LEVIATHAN, EnemyVariant.THEORB, 0, centerroom, Vector(0,0), nil);
                        local newOrbData = newOrb:GetData();
                        newOrbData.Waiting = true;
                        newOrbData.NormalCollision = newOrb.EntityCollisionClass;
                        newOrb.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE;
                        newOrb:GetSprite().Color = ORB_HIDDEN;
                    end
                end
            end           
        end
    else
        --Spawning gems randomly when enemy dies--
        if (player:HasCollectible(COLLECTIBLE_THE_DAGGER) == true or player:HasCollectible(COLLECTIBLE_THE_POWER) == true) then
        
            for _, entity in ipairs(entities) do
                local data = entity:GetData();
                entity = entity:ToNPC();
            
                if entity and entity:IsActiveEnemy(true) then
                
                    if entity:IsDead() and not data.Died then
                        data.Died = true;
                        
                        if player:GetPlayerType() == Devil and player:HasCollectible(CollectibleType.COLLECTIBLE_BIRTHRIGHT) == true then
                            if roll <= ((100 - gemsDropLuck.BR_CHANCE) * player.Luck / gemsDropLuck.MAX_LUCK) + gemsDropLuck.BASE_CHANCE then

                                Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, entity.Position, entity.Velocity, nil);
                            end
                        else
                            if roll <= ((100 - gemsDropLuck.BASE_CHANCE) * player.Luck / gemsDropLuck.MAX_LUCK) + gemsDropLuck.BASE_CHANCE then

                                Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, entity.Position, entity.Velocity, nil);
                            end
                        end
                    elseif entity.ParentNPC then
                    
                        data.Died = true;
                    end
                end     
            end
        end
    end
    
    --The spider trying to eat gems--
    for _, entspid in ipairs(entities) do
        if (entspid.Variant == EnemyVariant.SPIDERI or entspid.Variant == EnemyVariant.SPIDERII) and entspid:IsActiveEnemy(true) and not entspid:GetData().Dying then
            spid = entspid:ToNPC();
        end
    end
    
    for _, entity in ipairs(entities) do
        
        if entity.Type == EntityType.ENTITY_PICKUP and entity.Variant == PickupVariant.GEMS and entity:GetData().Picked == nil then
            --Gems never push the player: they are only absorbed by the distance check below--
            entity.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE;

            --Gems blink during their last 3 seconds--
            local remaining = GEM_LIFETIME - entity.FrameCount;
            local pickup = entity:ToPickup();

            if pickup ~= nil and pickup.Timeout ~= nil and pickup.Timeout > 0 then
                remaining = pickup.Timeout;   --if the game counts the lifetime itself, follow it
            end

            if remaining <= 0 then
                --The gem's time is up: it disappears (marked as handled so nothing else uses it this frame)--
                entity:GetData().Picked = true;
                entity:Remove();
            elseif remaining <= GEM_BLINK_FRAMES then
                local period = GEM_BLINK_SLOW;

                if remaining <= GEM_BLINK_FRAMES / 2 then
                    period = GEM_BLINK_FAST;
                end

                if math.floor(remaining / period) % 2 == 0 then
                    entity:GetSprite().Color = GEM_DIM;
                else
                    entity:GetSprite().Color = GEM_NORMAL;
                end
            end

            if spid ~= nil and (spid.Variant == EnemyVariant.SPIDERI or spid.Variant == EnemyVariant.SPIDERII) and spid:IsActiveEnemy(true) and not spid:GetData().Dying and (spid:GetSprite():IsPlaying("Walk") or spid:GetSprite():IsPlaying("Uncover")) then
                entity.Velocity = (spid.Position - entity.Position):Normalized()*2;
            else
                --The gems move towards the player if he's not firing and the spiders are dead--
                if Input.IsActionPressed(ButtonAction.ACTION_SHOOTLEFT, controller) or Input.IsActionPressed(ButtonAction.ACTION_SHOOTRIGHT, controller) or Input.IsActionPressed(ButtonAction.ACTION_SHOOTDOWN, controller) or Input.IsActionPressed(ButtonAction.ACTION_SHOOTUP, controller) then  
                
                else
                    entity.Velocity = (player.Position - entity.Position):Normalized()*7;
                end
            end
            
            --Replacing gems by eggs--
            if spid ~= nil and entity:GetData().Picked == nil then
                if spid.Variant == EnemyVariant.SPIDERI then
                    if entity.Type == EntityType.ENTITY_PICKUP and (spid.Position - entity.Position):Length() < spid.Size + entity.Size then
                        Sound:Play(SoundEffect.eat1, 2, 0, false, 1);
                        entity:GetSprite():Play("Collect", true);
                        entity:Remove();
                        Isaac.Spawn(Enemies.ENTITY_EGG, EnemyVariant.EGGI, 0, spid.Position, Vector(0,0), nil);
                        Sound:Play(SoundEffect.spawnegg, 2, 0, false, 1);
                    end
                end
            
                if spid.Variant == EnemyVariant.SPIDERII then
                    if entity.Type == EntityType.ENTITY_PICKUP and (spid.Position - entity.Position):Length() < spid.Size + entity.Size then
                        Sound:Play(SoundEffect.eat2, 2, 0, false, 1);
                        entity:GetSprite():Play("Collect", true);
                        entity:Remove();
                        Isaac.Spawn(Enemies.ENTITY_EGG, EnemyVariant.EGGII, 0, spid.Position, Vector(0,0), nil);
                        Sound:Play(SoundEffect.spawnegg, 2, 0, false, 1);
                    end
                end
            end
        end
        
        --Eggs spawning spiderlings (each egg has its own timer)--
        if entity.Type == Enemies.ENTITY_EGG and (entity.Variant == EnemyVariant.EGGI or entity.Variant == EnemyVariant.EGGII) then
            local eggData = entity:GetData();
            eggData.HatchTimer = (eggData.HatchTimer or 0) + 1;

            if eggData.HatchTimer >= EGG_HATCH_FRAMES and entity:Exists() and not entity:IsDead() then
                local hatchPos = Isaac.GetFreeNearPosition(entity.Position, 0);
                entity:BloodExplode();
                entity:Kill();
                for i = 5, 1, -1 do
                    Isaac.Spawn(EntityType.ENTITY_SPIDER_L2, EnemyVariant.SPIDERLING, 0, hatchPos, Vector(0,0), nil);
                end
                entity:Remove();
            end
        end

        --Picking up gems with sound triggers--
        if entity.Type == EntityType.ENTITY_PICKUP and (entity.Position - player.Position):Length() < player.Size + entity.Size then

            if entity.Variant == PickupVariant.GEMS and entity:GetData().Picked == nil then
                
                entity.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE;
                entity:GetData().Picked = true;
                entity:GetSprite().Color = GEM_NORMAL;   --a gem that was blinking must be fully visible while collected
                entity:GetSprite():Play("Collect", true);
                
                if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
                    if entity.SubType == GEMS.SUBTYPE_GEMS then 
                        player:GetData().Gems = math.min(999, player:GetData().Gems + 1);
                    end
                else
                    if entity.SubType == GEMS.SUBTYPE_GEMS then 
                        player:GetData().Gems = math.min(99, player:GetData().Gems + 1);
                    end
                end
                
                if ascended == false then
                    
                    if upgraded == false then
                        Sound:Play(SoundEffect.GettingGems, 2, 0, false, 1);
                    else
                        Sound:Play(SoundEffect.GettingGemsPlus, 1, 0, false, 1);
                    end
                else
                    Sound:Play(SoundEffect.GettingGemsPlus, 1, 0, false, 1);
                end
                
                SaveState();
            end
        end
        
        if entity.Type == EntityType.ENTITY_PICKUP and entity.Variant == PickupVariant.GEMS and entity:GetData().Picked == true and entity:GetSprite():GetFrame() == 6 then
            entity:Remove();
        end
    end
    
    --Leveling up sound triggers and stats boosters--
    if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        
        if scaled == false then
            
            if player:GetData().Gems >= 10 then
                Sound:Play(SoundEffect.levelup, 1, 150, false, 1);
                player:AddNullCostume(dd);
                player:AddNullCostume(ddbody);
                scaled = true;
                RefreshStats(player);
            end
        end
        if upgraded == false then
                    
            if player:GetData().Gems >= 70 then
                Sound:Play(SoundEffect.levelupplus, 1, 150, false, 1);
                player:AddNullCostume(ddblue);
                player:AddNullCostume(ddbodyblue);
                upgraded = true;
                RefreshStats(player);
            end
        end
        if ascended == false then
            
            if player:GetData().Gems >= 150 then
                Sound:Play(SoundEffect.levelupplusplus, 1, 150, false, 1);
                ascended = true;
                RefreshStats(player);
            end
        end
    else
        if scaled == false then
            
            if player:GetData().Gems >= 5 then
                Sound:Play(SoundEffect.levelup, 1, 150, false, 1);
                scaled = true;
                RefreshStats(player);
            end
        end
        if upgraded == false then
                    
            if player:GetData().Gems >= 35 then
                Sound:Play(SoundEffect.levelupplus, 1, 150, false, 1);
                
                if player:GetPlayerType() == Devil then
                    player:AddNullCostume(ddblue);
                    player:AddNullCostume(ddbodyblue);
                end
                
                if player:GetPlayerType() == TaintedDevil then
                    player:AddNullCostume(tddblue);
                    player:AddNullCostume(tddbodyblue);
                end
                upgraded = true;
                RefreshStats(player);
            end
        end
        if ascended == false then
            
            if player:GetData().Gems >= 75 then
                Sound:Play(SoundEffect.levelupplusplus, 1, 150, false, 1);
                ascended = true;
                RefreshStats(player);
            end
        end
    end
    
    --Timer set for challenge, events and waves order--
    if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        
        if player:HasCollectible(COLLECTIBLE_THE_DAGGER) == false then
            game.TimeCounter = 0;
        end
        
        --Initial wave--

        if game.TimeCounter == 30 then
            DevilDaggers:Leviathan();
            game:ShakeScreen(100);
        end
        if game.TimeCounter == 90 then
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 420 then
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 570 then
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 720 then
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 1170 then
            DevilDaggers:Nest2();
            DevilDaggers:Spid1();
        end
        if game.TimeCounter == 1470 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 1920 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 2370 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 2820 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 3270 then
            DevilDaggers:Nest2();
        end
        if game.TimeCounter == 3420 then
            DevilDaggers:Centi();
        end
        if game.TimeCounter == 3570 then
            DevilDaggers:Spid1();
        end
        if game.TimeCounter == 4020 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 4320 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 4620 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 4920 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 5220 then
            DevilDaggers:Centi();
            DevilDaggers:Spid1();
            DevilDaggers:Spid1();
            DevilDaggers:Spid1();
        end
        if game.TimeCounter == 5520 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 5670 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 5820 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 5970 then
            DevilDaggers:Spid1();
            DevilDaggers:Spid1();
            DevilDaggers:Spid1();
        end
        if game.TimeCounter == 6870 then
            DevilDaggers:Nest1();
            DevilDaggers:Nest1();
            DevilDaggers:Nest1();
            DevilDaggers:Nest1();
            DevilDaggers:Nest1();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 7170 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest2();
            DevilDaggers:Nest2();
        end
        if game.TimeCounter == 7320 then
            DevilDaggers:Nest3();
        end
        if game.TimeCounter == 7770 then
            for i = 1, GIGAPEDE_TRIO do
                DevilDaggers:Giga();
            end
        end
        if game.TimeCounter == 8220 then
            DevilDaggers:Spid2();
            DevilDaggers:Spid1();
            DevilDaggers:Spid1();
        end
        if game.TimeCounter == 8670 then
            DevilDaggers:Spid2();
            DevilDaggers:Spid1();
            DevilDaggers:Spid1();
        end
        if game.TimeCounter == 9120 then
            DevilDaggers:Nest3();
            DevilDaggers:Nest3();
            DevilDaggers:Nest3();
        end
        if game.TimeCounter == 9900 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest2();
            DevilDaggers:Nest2();
        end
        if game.TimeCounter == 10500 then
            DevilDaggers:Leviathan();
            game:ShakeScreen(100);
        end
        if game.TimeCounter == 10950 then
            DevilDaggers:Nest1();
            DevilDaggers:Nest1();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 11100 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest2();
            DevilDaggers:Nest2();
        end
        if game.TimeCounter == 11250 then
            DevilDaggers:Nest3();
        end
        if game.TimeCounter == 11910 then
            DevilDaggers:Nest3();
        end
        if game.TimeCounter == 12000 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 12180 then
            DevilDaggers:Nest2();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 12330 then
            DevilDaggers:Giga();
        end
        if game.TimeCounter == 12510 then
            DevilDaggers:Spid1();
        end
        if game.TimeCounter == 12540 then
            DevilDaggers:Spid1();
        end
        if game.TimeCounter == 12570 then
            DevilDaggers:Spid2();
        end
        if game.TimeCounter == 12720 then
            DevilDaggers:Nest1();
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 12810 then
            DevilDaggers:Nest2();
        end
        if game.TimeCounter == 12900 then
            DevilDaggers:Nest3();
        end
        if game.TimeCounter == 13200 then
            DevilDaggers:Nest1();
        end
        if game.TimeCounter == 13230 then
            DevilDaggers:Nest2();
        end
        if game.TimeCounter == 13260 then
            DevilDaggers:Ghost();
        end
        if game.TimeCounter == 13410 then
            DevilDaggers:Thorn();
        end
        if game.TimeCounter == 13470 then
            DevilDaggers:Thorn();
        end
        if game.TimeCounter == 13530 then
            DevilDaggers:Thorn();
        end
        
        --Endless waves: a new cycle every WAVE_CYCLE frames, the previous cycle finishes its last events--
        if game.TimeCounter >= WAVE_START then
            local cycle = math.floor((game.TimeCounter - WAVE_START) / WAVE_CYCLE);

            for c = math.max(0, cycle - 1), cycle do
                DevilDaggers:Wave(WAVE_START + c * WAVE_CYCLE, c);
            end
        end

        for _, entity in ipairs(entities) do
            local data = entity:GetData();
            
            --The Ghostpede destroys the player's homing tears as long as it is alive--
            if ghostpede and entity.Type == EntityType.ENTITY_TEAR then
                local homingTear = entity:ToTear();

                if homingTear ~= nil and homingTear:HasTearFlags(TearFlagsLocal.FLAG_HOMING) then
                    homingTear:Remove();
                end
            end

            --Removing dagger's pedestal--
            if entity.Type == EntityType.ENTITY_PICKUP and entity.Variant == PickupVariant.PICKUP_COLLECTIBLE and entity.SubType == 0 then
                entity:Remove();
            end
            
            --Removing Larry's poop--
            if entity.Type == EntityType.ENTITY_POOP then
                entity:Remove();
            end
            
            --Squids drift towards the center and spray a skull wave every 20 seconds (the first one 3 seconds after appearing)--
            if entity and entity:IsActiveEnemy(true) then
                entity = entity:ToNPC();

                if not data.Died and entity.Type == Enemies.ENTITY_SQUID and (entity.Variant == EnemyVariant.SQUIDI or entity.Variant == EnemyVariant.SQUIDII or entity.Variant == EnemyVariant.SQUIDIII) then
                    entity.Velocity = (centerroom - entity.Position):Normalized()/3;
                    data.NextWave = data.NextWave or 90;

                    if entity.FrameCount >= data.NextWave then
                        data.NextWave = data.NextWave + 600;

                        if entity.Variant == EnemyVariant.SQUIDI then
                            DevilDaggers:Spawn1(entity.Position, data);
                        elseif entity.Variant == EnemyVariant.SQUIDII then
                            DevilDaggers:Spawn2(entity.Position, data);
                        else
                            DevilDaggers:Spawn3(entity.Position, data);
                        end
                    end
                end
            end

            --Skulls called by a beckon fly to the Leviathan / The Orb and become transmuted when they touch it--
            local skull = entity:ToNPC();
            local beckoned = false;

            if skull ~= nil and IsBeckonableSkull(skull) then
                local skullData = skull:GetData();

                if skullData.Beckoned then
                    if levi == nil then
                        skullData.Beckoned = nil;   --nobody to go to anymore
                        skull:GetSprite().Color = SKULL_NORMAL_COLOR;
                    else
                        beckoned = true;
                        skull.Target = levi;

                        --Called skulls flash red and black--
                        if math.floor(Game():GetFrameCount() / BECKON_FLASH_FRAMES) % 2 == 0 then
                            skull:GetSprite().Color = BECKON_RED;
                        else
                            skull:GetSprite().Color = BECKON_BLACK;
                        end
                        skull.Velocity = (levi.Position - skull.Position):Normalized() * BECKON_SPEED;

                        if (skull.Position - levi.Position):Length() < levi.Size + skull.Size then
                            if not mutedPlayedThisFrame then
                                Sound:Play(SoundEffect.levmuted, 1, 0, false, 1);
                                mutedPlayedThisFrame = true;
                            end

                            if skull.Variant == EnemyVariant.SKULLI then
                                Isaac.Spawn(EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLItransmuted, 0, levi.Position, Vector(0,0), nil);
                            elseif skull.Variant == EnemyVariant.SKULLII then
                                Isaac.Spawn(EntityType.ENTITY_MAGGOT, EnemyVariant.SKULLIItransmuted, 0, levi.Position, Vector(0,0), nil);
                            elseif skull.Variant == EnemyVariant.SKULLIII then
                                Isaac.Spawn(EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLIIItransmuted, 0, levi.Position, Vector(0,0), nil);
                            else
                                Isaac.Spawn(EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLIVtransmuted, 0, levi.Position, Vector(0,0), nil);
                            end

                            skull:Remove();
                        end
                    end
                end
            end

            if not beckoned and entity.Variant ~= nil and (entity.Variant == EnemyVariant.SKULLIII or entity.Variant == EnemyVariant.SKULLIV or entity.Variant == EnemyVariant.SKULLIIItransmuted or entity.Variant == EnemyVariant.SKULLIVtransmuted) then
                --Gotta go fast--
                entity.Velocity = (player.Position - entity.Position):Normalized()*5;
            end

            --The pedes slightly chase the player--
            if entity.Variant == EnemyVariant.CENTIPEDE or entity.Variant == EnemyVariant.GIGAPEDE or entity.Variant == EnemyVariant.GHOSTPEDE then
                entity.Velocity = (entity:GetPlayerTarget().Position - entity.Position):Normalized() + entity.Velocity;
            end
        end
    end
    
    --No red hearts for Devil--
	if player:GetPlayerType() == Devil then
		local red = player:GetMaxHearts();
        
		if red > 0 then 
			player:AddMaxHearts(-red);
            player:AddSoulHearts(red);
		end
	end
   
    --No hearts for Tainted Devil... Unless ?--
    if player:GetPlayerType() == TaintedDevil then
		local red = player:GetMaxHearts();
        local bone = player:GetBoneHearts();
        local soul = player:GetSoulHearts() - 1;
        
        if player:HasCollectible(CollectibleType.COLLECTIBLE_BIRTHRIGHT) == false then

            if red > 0 then 
                player:AddMaxHearts(-red);
            end
            if bone > 0 then 
                player:AddBoneHearts(-bone);
            end
            if soul > 1 then 
                player:AddSoulHearts(-soul);
            end
        else
            if red > 0 then 
                player:AddMaxHearts(-red);
                player:AddSoulHearts(red);
            end
        end
	end
end

--Adding Devil's costume--
function DevilDaggers:onPlayerInit(player)
    local player = Isaac.GetPlayer(0);
    
    player:GetData().Gems = 0;
    
    if player:GetPlayerType() == Devil then
        player:AddNullCostume(ddbody);
 	end
    
    if player:GetPlayerType() == TaintedDevil then
        player:AddNullCostume(tddbody);
 	end
    
    if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        player:AddBombs(-1);
    end
end


--Stats up from Dagger--
function Daggersstats:onCache(player, cacheFlag)
    local player = Isaac.GetPlayer(0);
    
    if player:HasCollectible(COLLECTIBLE_THE_DAGGER) == true then
       
        if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
            if cacheFlag == CacheFlag.CACHE_FIREDELAY then
                player.MaxFireDelay = 3;
            end
            if cacheFlag == CacheFlag.CACHE_DAMAGE then
                player.Damage = player.Damage - 2.5;
            end
        else
            if player:GetPlayerType() == TaintedDevil then
                if cacheFlag == CacheFlag.CACHE_FIREDELAY then
                    player.MaxFireDelay = Daggersstats.FIREDELAY;
                end
                if cacheFlag == CacheFlag.CACHE_DAMAGE then
                    player.Damage = player.Damage + Daggersstats.DAMAGE;
                end
            end
        end
        
        if cacheFlag == CacheFlag.CACHE_SHOTSPEED then
            player.ShotSpeed = Daggersstats.SHOTSPEED;
        end
        
        if cacheFlag == CacheFlag.CACHE_RANGE then
            player.TearHeight = player.TearHeight + Daggersstats.TEARHEIGHT;
        end
        
        if cacheFlag == CacheFlag.CACHE_SPEED then
            player.MoveSpeed = player.MoveSpeed + Daggersstats.SPEED;
        end
        
        if cacheFlag == CacheFlag.CACHE_LUCK then
            player.Luck = player.Luck + Daggersstats.LUCK;
        end
        
        if cacheFlag == CacheFlag.CACHE_FLYING and Daggersstats.FLYING then
            player.CanFly = true
        end
        
        if cacheFlag == CacheFlag.CACHE_TEARFLAG then
            player.TearFlags = player.TearFlags | Daggersstats.TEARFLAG;
        end
    end

    --Level tiers (gems thresholds), applied through the cache so they are never lost--
    if cacheFlag == CacheFlag.CACHE_DAMAGE then
        if scaled == true then
            player.Damage = player.Damage + 1;
        end
        if upgraded == true then
            player.Damage = player.Damage + 1;
        end
        if ascended == true then
            player.Damage = player.Damage + 2;
        end
    end

    if cacheFlag == CacheFlag.CACHE_FIREDELAY then
        if upgraded == true then
            player.MaxFireDelay = player.MaxFireDelay - 1;
        end
        if ascended == true then
            player.MaxFireDelay = player.MaxFireDelay - 2;
        end
    end
end


function DevilDaggers:Update()
    local player = Isaac.GetPlayer(0);
    local room = Game():GetRoom();
    
    --Slow motion effect (kinda) when leveling up--
    if Sound:IsPlaying(SoundEffect.levelup) == true or Sound:IsPlaying(SoundEffect.levelupplus) == true or Sound:IsPlaying(SoundEffect.levelupplusplus) == true then 
        room:SetBrokenWatchState(1);
    else
        room:SetBrokenWatchState(0);
    end
    
    --No hearts in the challenge--
    if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then 
        if player:HasCollectible(COLLECTIBLE_THE_DAGGER) == true then            
            player:AddMaxHearts(-1);
        end
    end
    
    --Fixing (kinda) player firedelay problems, I don't know how to deal with it--
    if player:HasCollectible(COLLECTIBLE_THE_DAGGER) == true then
        if player:HasCollectible(CollectibleType.COLLECTIBLE_SOY_MILK) == false then
            if player.MaxFireDelay > 5 then
                player.MaxFireDelay = player.MaxFireDelay - 2;
            end
        else
            player.MaxFireDelay = 1;
        end
    end
end


function DevilDaggers:PostUpdate()
    local player = Isaac.GetPlayer(0);
    local controller = player.ControllerIndex;
    
    --if Game():IsGreedMode() then
    --    if Game():GetFrameCount() == 1 and player:GetPlayerType() == Devil or Game():GetFrameCount() == 1 and player:GetPlayerType() == TaintedDevil then
    --        Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE, COLLECTIBLE_THE_DAGGER, Vector(320,340), Vector (0,0), nil);
    --    end
    --else
    --    if Game():GetFrameCount() == 1 and player:GetPlayerType() == Devil or Game():GetFrameCount() == 1 and player:GetPlayerType() == TaintedDevil then
    --        Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE, COLLECTIBLE_THE_DAGGER, Vector(320,280), Vector (0,0), nil);
    --    end
    --end
    
    --Spawning The Dagger item--
    if Game():GetFrameCount() == 1 and Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_COLLECTIBLE, COLLECTIBLE_THE_DAGGER, centerroom, Vector (0,0), nil);
    end
    
    --Death sound trigger, other sounds stop and timers reset--
    if (player:GetPlayerType() == Devil and player:GetSprite():IsFinished("Death") == true) or (player:GetPlayerType() == TaintedDevil and player:GetSprite():IsFinished("Death") == true) or (Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS and player:GetSprite():IsFinished("Death") == true) then
        Sound:Stop(SoundEffect.Firing);
        Sound:Stop(SoundEffect.FiringPlus);
        Sound:Stop(SoundEffect.FiringPlusPlus);
        Sound:Stop(SoundEffect.levelup);
        Sound:Stop(SoundEffect.levelupplus);
        Sound:Stop(SoundEffect.levelupplusplus);
        Sound:Stop(SoundEffect.idleskulli);
        Sound:Stop(SoundEffect.idleskullii);
        Sound:Stop(SoundEffect.idleskulliii);
        Sound:Stop(SoundEffect.idleskulliv);
        Sound:Stop(SoundEffect.idleskullimuted);
        Sound:Stop(SoundEffect.idleskulliimuted);
        Sound:Stop(SoundEffect.idleskulliiimuted);
        Sound:Stop(SoundEffect.idleskullivmuted);
        Sound:Stop(SoundEffect.spawnsquidi);
        Sound:Stop(SoundEffect.spawnsquidii);
        Sound:Stop(SoundEffect.spawnsquidiii);
        Sound:Stop(SoundEffect.idlesquidi);
        Sound:Stop(SoundEffect.idlesquidii);
        Sound:Stop(SoundEffect.idlesquidiii);
        Sound:Stop(SoundEffect.wave1);
        Sound:Stop(SoundEffect.wave2);
        Sound:Stop(SoundEffect.wave3);
        Sound:Stop(SoundEffect.spawnspideri);
        Sound:Stop(SoundEffect.spawnspiderii);
        Sound:Stop(SoundEffect.idlespideri);
        Sound:Stop(SoundEffect.idlespiderii);
        Sound:Stop(SoundEffect.idlecenti);
        Sound:Stop(SoundEffect.idlegiga);
        Sound:Stop(SoundEffect.idleghost);
        Sound:Stop(SoundEffect.idlelev);
        Sound:Stop(SoundEffect.spawnlev);
        Sound:Stop(SoundEffect.levmuted);
        Sound:Stop(SoundEffect.levbeckon);
        Sound:Stop(SoundEffect.levkill);
        Sound:Stop(SoundEffect.killleviathan);
        Sound:Play(SoundEffect.Dies, 1, 0, false, 1);
        timespid = 0;
        timesquid1 = 690;
        timesquid2 = 690;
        timesquid3 = 690;
        timelev = 300;
        timeorb = 75;
        wavesbegin = 0;
        start = 0;
        giorgh = 0;
        scaled = false;
        upgraded = false;
        ascended = false;
    end
    
    --Firing sound conditions--
    if player:HasCollectible(COLLECTIBLE_THE_DAGGER) == true or Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        
        if player:HasWeaponType(WeaponType.WEAPON_TEARS) then
            
            if Input.IsActionPressed(ButtonAction.ACTION_SHOOTLEFT, controller) or Input.IsActionPressed(ButtonAction.ACTION_SHOOTRIGHT, controller) or Input.IsActionPressed(ButtonAction.ACTION_SHOOTDOWN, controller) or Input.IsActionPressed(ButtonAction.ACTION_SHOOTUP, controller) then

                if ascended == true then
                    if Sound:IsPlaying(SoundEffect.FiringPlusPlus) then

                    else
                        Sound:Play(SoundEffect.FiringPlusPlus, 0.5, 0, true, 1);
                    end
                else
                    if upgraded == true then
                        if Sound:IsPlaying(SoundEffect.FiringPlus) then

                        else
                            Sound:Play(SoundEffect.FiringPlus, 0.5, 0, true, 1);
                        end
                    else
                        if Sound:IsPlaying(SoundEffect.Firing) then

                        else
                            Sound:Play(SoundEffect.Firing, 0.5, 0, true, 1);
                        end
                    end
                end
            else
                Sound:Stop(SoundEffect.Firing);
                Sound:Stop(SoundEffect.FiringPlus);
                Sound:Stop(SoundEffect.FiringPlusPlus);
            end
        end
    end
    
    --Playing enemy sounds (not really the best method but I'm not smart enough for something else)--
    for _, entity in pairs(Isaac.GetRoomEntities()) do
        
        if entity.Variant == EnemyVariant.SQUIDI then 
            if entity:IsActiveEnemy() then
                if Sound:IsPlaying(SoundEffect.idlesquidi) then

                else
                    Sound:Play(SoundEffect.idlesquidi, 1, 0, true, 1);
                end
            elseif entity:IsDead() then
                Sound:Stop(SoundEffect.idlesquidi);
            end
        end
        
        if entity.Variant == EnemyVariant.SQUIDII then 
            if entity:IsActiveEnemy() then
                if Sound:IsPlaying(SoundEffect.idlesquidii) then

                else
                    Sound:Play(SoundEffect.idlesquidii, 1, 0, true, 1);
                end
            elseif entity:IsDead() then
                Sound:Stop(SoundEffect.idlesquidii);
            end
        end
        
        if entity.Variant == EnemyVariant.SQUIDIII then 
            if entity:IsActiveEnemy() then
                if Sound:IsPlaying(SoundEffect.idlesquidiii) then

                else
                    Sound:Play(SoundEffect.idlesquidiii, 1, 0, true, 1);
                end
            elseif entity:IsDead() then
                Sound:Stop(SoundEffect.idlesquidiii);
            end
        end
        
        if entity.Variant == EnemyVariant.SPIDERI then
            if entity:IsDead() or entity:GetData().Dying then
                Sound:Stop(SoundEffect.idlespideri);
            else
                if entity:IsActiveEnemy() and entity:GetSprite():IsPlaying("Walk") then
                    if Sound:IsPlaying(SoundEffect.idlespideri) then

                    else
                        Sound:Play(SoundEffect.idlespideri, 1, 0, true, 1);
                    end
                elseif entity:IsActiveEnemy() and entity:GetSprite():IsPlaying("Covered") then
                    Sound:Stop(SoundEffect.idlespideri);
                end
            end
        end
        
        if entity.Variant == EnemyVariant.SPIDERII then
            if entity:IsDead() or entity:GetData().Dying then
                Sound:Stop(SoundEffect.idlespiderii);
            else
                if entity:IsActiveEnemy() and entity:GetSprite():IsPlaying("Walk") then
                    if Sound:IsPlaying(SoundEffect.idlespiderii) then

                    else
                        Sound:Play(SoundEffect.idlespiderii, 1, 0, true, 1);
                    end
                elseif entity:IsActiveEnemy() and entity:GetSprite():IsPlaying("Covered") then
                    Sound:Stop(SoundEffect.idlespiderii);
                end
            end
        end
        
        if entity.Variant == EnemyVariant.CENTIPEDE then 
            if entity:IsActiveEnemy() and entity:Exists() then
                if Sound:IsPlaying(SoundEffect.idlecenti) then

                else
                    Sound:Play(SoundEffect.idlecenti, 1, 0, true, 1);
                end
                Sound:Stop(SoundEffect.SOUND_PLOP);
            elseif entity:IsDead() then
                Sound:Stop(SoundEffect.idlecenti);
            end
        end
        if entity.Variant == EnemyVariant.GIGAPEDE then 
            if entity:IsActiveEnemy() and entity:Exists() then
                if Sound:IsPlaying(SoundEffect.idlegiga) then

                else
                    Sound:Play(SoundEffect.idlegiga, 1, 0, true, 1);
                end
                Sound:Stop(SoundEffect.SOUND_PLOP);
            elseif entity:IsDead() then
                Sound:Stop(SoundEffect.idlegiga);
            end
        end
        if entity.Variant == EnemyVariant.GHOSTPEDE then 
            if entity:IsActiveEnemy() and entity:Exists() then
                if Sound:IsPlaying(SoundEffect.idleghost) then

                else
                    Sound:Play(SoundEffect.idleghost, 1, 0, true, 1);
                end
                Sound:Stop(SoundEffect.SOUND_PLOP);
            elseif entity:IsDead() then
                Sound:Stop(SoundEffect.idleghost);
            end
        end
        if entity.Variant == EnemyVariant.LEVIATHAN then 
            if entity:IsActiveEnemy() and entity:Exists() then                    
                if Sound:IsPlaying(SoundEffect.idlelev) then

                else
                    Sound:Play(SoundEffect.idlelev, 1, 0, true, 1);
                end
                
                local levData = entity:GetData();

                if entity.FrameCount < LEVIATHAN_INTRO_FRAMES then
                    --Appearing: red/black flashing, no collision so it can't hurt a player standing in the center--
                    if levData.NormalCollision == nil then
                        levData.NormalCollision = entity.EntityCollisionClass;
                    end

                    entity.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE;

                    --Blinking (visible / almost transparent) with a rhythm that slows down along the intro--
                    if levData.BlinkVisible == nil then
                        levData.BlinkVisible = true;
                    end

                    levData.BlinkTimer = (levData.BlinkTimer or 0) + 1;

                    local blinkPeriod = math.floor(LEVIATHAN_BLINK_FAST + (LEVIATHAN_BLINK_SLOW - LEVIATHAN_BLINK_FAST) * entity.FrameCount / LEVIATHAN_INTRO_FRAMES);

                    if levData.BlinkTimer >= blinkPeriod then
                        levData.BlinkTimer = 0;
                        levData.BlinkVisible = not levData.BlinkVisible;
                    end

                    --...while the filter alternates red / black--
                    local red = math.floor(entity.FrameCount / BECKON_FLASH_FRAMES) % 2 == 0;

                    if levData.BlinkVisible then
                        entity:GetSprite().Color = red and BECKON_RED or BECKON_BLACK;
                    else
                        entity:GetSprite().Color = red and BECKON_RED_DIM or BECKON_BLACK_DIM;
                    end
                elseif not levData.IntroDone then
                    levData.IntroDone = true;
                    entity.EntityCollisionClass = levData.NormalCollision or entity.EntityCollisionClass;
                    entity:GetSprite().Color = SKULL_NORMAL_COLOR;
                end
                levData.NextBeckon = levData.NextBeckon or LEVIATHAN_FIRST_BECKON;

                if entity.FrameCount >= levData.NextBeckon then
                    Beckon(entity);
                    levData.NextBeckon = levData.NextBeckon + LEVIATHAN_BECKON_INTERVAL;
                end
            elseif entity:IsDead() then
                Sound:Stop(SoundEffect.idlelev);

                --Death sound played one single time--
                local levDeathData = entity:GetData();

                if not levDeathData.KillSoundPlayed then
                    levDeathData.KillSoundPlayed = true;
                    Sound:Play(SoundEffect.levkill, 1, 0, false, 1);
                end
            end
        end
        if entity.Variant == EnemyVariant.THEORB then
            local orbData = entity:GetData();
            orbData.NextBeckon = orbData.NextBeckon or ORB_BECKON_INTERVAL;

            if orbData.Waiting then
                --Still hidden: nothing happens yet--
            elseif entity:IsDead() then
                --Dead: no more beckon, and its death sound (once)--
                PlayOrbKillSound(entity);
            elseif orbData.HitFrame ~= nil and Game():GetFrameCount() - orbData.HitFrame < ORB_PAUSE_FRAMES then
                --The Orb is being hit: its beckon timer is paused--
                orbData.NextBeckon = orbData.NextBeckon + 1;
            elseif entity.FrameCount >= orbData.NextBeckon then
                Beckon(entity);
                orbData.NextBeckon = orbData.NextBeckon + ORB_BECKON_INTERVAL;
            end
        end
    end
end


function DevilDaggers:onFireTear(tear)
    local player = Isaac.GetPlayer(0);
    
    --Setting Dagger sprites conditions--
    if player:HasCollectible(COLLECTIBLE_THE_DAGGER) == true and not player:HasCollectible(CollectibleType.COLLECTIBLE_8_INCH_NAILS) then
        
        for _, entity in pairs(Isaac.GetRoomEntities()) do
            
            if entity.Type == EntityType.ENTITY_TEAR then
                local tear = entity:ToTear();
                local tearSprite = tear:GetSprite();
                local HeadDir = player.GetHeadDirection(player);
                
                if tear.Variant == TearVariant.BLUE or tear.Variant == TearVariant.BLOOD then
                    
                    tear:ChangeVariant(TearVariant.NAIL);
                    
                    if ascended == true then
                        tearSprite:ReplaceSpritesheet(0, "gfx/effects/daggertearsviolet.png");
                        tearSprite:LoadGraphics();
                    else
                        tearSprite:ReplaceSpritesheet(0, "gfx/effects/daggertears.png");
                        tearSprite:LoadGraphics();
                    end
                    
                    if (HeadDir == Direction.UP) then
                        tearSprite.Rotation = -90;
                    end
                    
                    if (HeadDir == Direction.DOWN) then
                        tearSprite.Rotation = 90;
                    end
                    
                    if (HeadDir == Direction.LEFT) then
                        tearSprite.Rotation = 180;
                    end
                end
                  
                if (tear:HasTearFlags(TearFlagsLocal.FLAG_HOMING) or player:HasCollectible(CollectibleType.COLLECTIBLE_SACRED_HEART) == true or player:HasCollectible(CollectibleType.COLLECTIBLE_GODHEAD) == true) and player:HasCollectible(CollectibleType.COLLECTIBLE_DEATHS_TOUCH) == false then
                    
                    if ascended == true then
                        tearSprite:ReplaceSpritesheet(0, "gfx/effects/daggertearshoming.png");
                        tearSprite:LoadGraphics();
                    else
                        tearSprite:ReplaceSpritesheet(0, "gfx/effects/daggertearsblue.png");
                        tearSprite:LoadGraphics();
                    end
                end
            end  
        end
    end
end


---New variants ans enemies with spawn setups---

function DevilDaggers:EggsUpdate(entityegg)
    local sprite = entityegg:GetSprite();

    --Eggs are fixed on the ground: shots can't push them--
    entityegg.Mass = 1000;
    entityegg.Velocity = Vector(0,0);
    
    if entityegg.State == nil then
        entityegg.State = NpcState.STATE_INIT;
    end
    
    if entityegg.State == NpcState.STATE_INIT then
        sprite:Play("Appear");
        if sprite:IsFinished("Appear") then
            entityegg.State = NpcState.STATE_IDLE;
        end
    end
    
    if entityegg.State == NpcState.STATE_IDLE then
        sprite:Play("Idle");
    end
end


function DevilDaggers:Eggsfunc(Egg)
    local EggData = Egg:GetData();
    local chance = math.random(100);
    
    if type(EggData) == "table" and EggData.EggInit == nil and Egg:IsActiveEnemy() then
        EggData.EggInit = true;
        
        if Egg.Variant == 0 then
            if chance >= 0 and chance < 70 then
                local NewEgg = Isaac.Spawn(Enemies.ENTITY_EGG, EnemyVariant.EGGI, 0, Egg.Position, Vector(0,0), nil);
                Sound:Play(SoundEffect.spawnegg, 1, 300, false, 1);
                Egg:Remove();
            elseif chance >= 70 and chance <= 100 then
                local NewEgg = Isaac.Spawn(Enemies.ENTITY_EGG, EnemyVariant.EGGII, 0, Egg.Position, Vector(0,0), nil);
                Sound:Play(SoundEffect.spawnegg, 1, 300, false, 1);
                Egg:Remove();
            end
        end
    end
end


function DevilDaggers:Spiderlingfunc(Spiderlvl2)
    local Spiderlvl2Data = Spiderlvl2:GetData();
    
    if type(Spiderlvl2Data) == "table" and Spiderlvl2Data.Spiderlvl2Init == nil and Spiderlvl2:IsActiveEnemy() then
        Spiderlvl2Data.Spiderlvl2Init = true;
        
        if Spiderlvl2.Variant == 0 and math.random(100) <= VARIANT_CHANCE then
            local NewSpiderlvl2 = Isaac.Spawn(EntityType.ENTITY_SPIDER_L2, EnemyVariant.SPIDERLING, 0, Spiderlvl2.Position, Vector(0,0), nil);
            Spiderlvl2:Remove();
        end
    end
end


function DevilDaggers:SquidsUpdate(entitysquid)
    local sprite = entitysquid:GetSprite();
    
    if entitysquid.State == nil then
        entitysquid.State = NpcState.STATE_INIT;
    end
    
    if entitysquid.State == NpcState.STATE_INIT then
        sprite:Play("HeartAppear");
        if sprite:IsFinished("HeartAppear") then
            entitysquid.State = NpcState.STATE_IDLE;
        end
    end
    
    if entitysquid.State == NpcState.STATE_IDLE then
        sprite:Play("HeartBeat");
    end
    
    if entitysquid.State == NpcState.STATE_DEATH then
        sprite:Play("Death");
    end
end


function DevilDaggers:onSquidDmg(TookDamage, DamageAmount, DamageFlag, DamageSource, DamageCountdownFrames)
    if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        local data = TookDamage:GetData();            
        local HPVal = TookDamage.HitPoints - DamageAmount;
        
        if TookDamage.Variant == EnemyVariant.SQUIDII then
                
            if HPVal <= 0 and not data.SquidReward1 then
                data.SquidReward1 = true;
                Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
            elseif HPVal <= 10 and not data.SquidReward2 then
                data.SquidReward2 = true;
                Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
            end
            
        elseif TookDamage.Variant == EnemyVariant.SQUIDIII then
                
            if HPVal <= 0 and not data.SquidReward1 then
                data.SquidReward1 = true;
                Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
            elseif HPVal <= 30 and not data.SquidReward2 then
                data.SquidReward2 = true;
                Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
            elseif HPVal <= 60 and not data.SquidReward3 then
                data.SquidReward3 = true;
                Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
            end
        end
    end
end
    

function DevilDaggers:Squidsfunc(Squid)
    local SquidData = Squid:GetData();
    local chance = math.random(100);
    
    if type(SquidData) == "table" and SquidData.SquidInit == nil and Squid:IsActiveEnemy() then
        SquidData.SquidInit = true;
        
        if Squid.Variant == 0 then
            if chance >= 0 and chance < 70 then
                local NewSquid = Isaac.Spawn(Enemies.ENTITY_SQUID, EnemyVariant.SQUIDI, 0, Squid.Position, Vector(0,0), nil);
                Sound:Play(SoundEffect.spawnsquidi, 1, 300, false, 1);
                Squid:Remove();
            elseif chance >= 70 and chance < 90 then
                local NewSquid = Isaac.Spawn(Enemies.ENTITY_SQUID, EnemyVariant.SQUIDII, 0, Squid.Position, Vector(0,0), nil);
                Sound:Play(SoundEffect.spawnsquidii, 1, 300, false, 1);
                Squid:Remove();
            elseif chance >= 90 and chance <= 100 then
                local NewSquid = Isaac.Spawn(Enemies.ENTITY_SQUID, EnemyVariant.SQUIDIII, 0, Squid.Position, Vector(0,0), nil);
                Sound:Play(SoundEffect.spawnsquidiii, 1, 300, false, 1);
                Squid:Remove();
            end
        end
    end
end


function DevilDaggers:PedesUpdate(entitypede)
    
    if entitypede.State == nil then
        entitypede.State = NpcState.STATE_IDLE;
    end
    
    if entitypede.State == NpcState.STATE_IDLE then
        entitypede.EntityCollisionClass = EntityCollisionClass.ENTCOLL_PLAYEROBJECTS;
    end
end


function DevilDaggers:Pedesfunc(Pede)
    local PedeData = Pede:GetData();
    local chance = math.random(100);
    
    if type(PedeData) == "table" and PedeData.PedeInit == nil and Pede:IsActiveEnemy() then
        PedeData.PedeInit = true;
        
        if Pede.Variant == 1 and Pede.Champion == 0 then
            if chance >= 0 and chance < 85 then
                for i = 10, 1, -1 do
                    local NewPede = Isaac.Spawn(EntityType.ENTITY_LARRYJR, EnemyVariant.CENTIPEDE, 0, Pede.Position, Vector(0,0), nil);
                    Pede:Remove();
                end
                
            elseif chance >= 85 and chance < 95 then
                for i = 10, 1, -1 do
                    local NewPede = Isaac.Spawn(EntityType.ENTITY_LARRYJR, EnemyVariant.GIGAPEDE, 0, Pede.Position, Vector(0,0), nil);
                    Pede:Remove();
                end
                Pede:Remove();
                
            elseif chance >= 95 and chance <= 100 then
                for i = 10, 1, -1 do
                    local NewPede = Isaac.Spawn(EntityType.ENTITY_LARRYJR, EnemyVariant.GHOSTPEDE, 0, Pede.Position, Vector(0,0), nil);
                    Pede:Remove();
                end
            end
        end
    end
end


function DevilDaggers:onPedeDmg(TookDamage, DamageAmount, DamageFlag, DamageSource, DamageCountdownFrames)
    
    if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        
        if DamageSource.Type ~= EntityType.ENTITY_LARRYJR then
            
            local parentchain = TookDamage.Parent;
            local childchain = TookDamage.Child;
        
            while parentchain do
                parentchain:TakeDamage(DamageAmount, DamageFlag, EntityRef(TookDamage), DamageCountdownFrames);
                parentchain = parentchain.Parent;
            end
        
            while childchain do
                childchain:TakeDamage(DamageAmount, DamageFlag, EntityRef(TookDamage), DamageCountdownFrames);
                childchain = childchain.Child;
            end
        end
    end
end


function DevilDaggers:SpidersUpdate(entityspider)
    local sprite = entityspider:GetSprite();
    local data = entityspider:GetData();
    local frame = Game():GetFrameCount();

    --Death animation: red filter, the sprite sinks a few pixels (SpriteOffset: the real position never changes, so it can't hurt
    --or block the player), no collision at all, then the spider really dies--
    if data.Dying then
        local progress = (frame - data.DyingStart) / SPIDER_DEATH_FRAMES;

        entityspider.Velocity = Vector(0, 0);
        entityspider.EntityCollisionClass = EntityCollisionClass.ENTCOLL_NONE;
        sprite.Color = SPIDER_DEATH_RED;
        entityspider.SpriteOffset = Vector(0, SPIDER_DEATH_DROP * math.min(progress, 1));

        if progress >= 1 and not data.DeathDone then
            data.DeathDone = true;
            entityspider:Kill();
        end

        return;
    end

    --Spiders only collide with the player and his tears, never with other enemies (spiders, skulls...)--
    entityspider.EntityCollisionClass = EntityCollisionClass.ENTCOLL_PLAYEROBJECTS;

    --Spawn sound, played by the spider itself once its delay is over (never if it died before)--
    if data.SpawnSound ~= nil and not data.SpawnSoundPlayed and not entityspider:IsDead() and entityspider.FrameCount >= data.SpawnSoundDelay then
        data.SpawnSoundPlayed = true;
        data.SpawnSoundFrame = frame;
        Sound:Play(data.SpawnSound, 1, 0, false, 1);
    end
    
    if entityspider.State == nil then
        entityspider.State = SpidState.INIT;
    end
    
    if entityspider.State == SpidState.INIT then
        data.Origin = data.Origin or Vector(entityspider.Position.X, entityspider.Position.Y);
        sprite:Play("Appear");
            
        if sprite:IsFinished("Appear") then
            entityspider.State = SpidState.IDLE;   --it always comes out after appearing
        end
    end
        
    if entityspider.State == SpidState.CHOICE or entityspider.State == SpidState.IDLE or entityspider.State == SpidState.HIDDEN then
        if entityspider.State == SpidState.HIDDEN then
            --Covered for 2 seconds whatever happens, then it comes out again (hits received meanwhile are forgotten)--
            if frame - (data.HiddenSince or frame) >= SPIDER_COVERED_FRAMES then
                data.Hit = nil;
                entityspider.State = SpidState.IDLE;
            end
        else
            --Always out, except after being hit: it covers itself once it hasn't been hit for 1 second--
            if data.Hit and frame - (data.LastHit or frame) >= SPIDER_COVER_DELAY then
                data.HiddenSince = frame;
                entityspider.State = SpidState.HIDDEN;
            else
                entityspider.State = SpidState.IDLE;
            end
        end
    end
    
    if entityspider.State == SpidState.IDLE then
        if sprite:IsPlaying("Walk") then
            --Walking from right to left around its spawn point (Spider II moves half as much)--
            local amplitude = SPIDER_I_AMPLITUDE;
            
            if entityspider.Variant == EnemyVariant.SPIDERII then
                amplitude = SPIDER_II_AMPLITUDE;
            end
            
            data.Origin = data.Origin or Vector(entityspider.Position.X, entityspider.Position.Y);
            data.Phase = (data.Phase or 0) + math.pi / SPIDER_SWEEP_FRAMES;
            entityspider.Position = Vector(data.Origin.X + amplitude * math.sin(data.Phase), data.Origin.Y);
            entityspider.Velocity = Vector(0, 0);
        else
            sprite:Play("Uncover");
            
            if sprite:IsFinished("Uncover") then
                sprite:Play("Walk", true);
            end  
        end
    end
    
    if entityspider.State == SpidState.HIDDEN then
        entityspider.Velocity = Vector(0, 0);
        
        if sprite:IsPlaying("Covered") then
            
        else
            sprite:Play("Cover");
            
            if sprite:IsFinished("Cover") then
                sprite:Play("Covered", true);
            end 
        end
    end
end


--A spider that gets hit will cover itself once it has not been hit for 1 second--
function DevilDaggers:onSpiderDmg(TookDamage, DamageAmount, DamageFlag, DamageSource, DamageCountdownFrames)
    if TookDamage.Variant == EnemyVariant.SPIDERI or TookDamage.Variant == EnemyVariant.SPIDERII then
        local data = TookDamage:GetData();

        --A dying spider can't be hurt any more, and covered spiders are invincible (a hit received while covered doesn't count)--
        if data.Dying or TookDamage.State == SpidState.HIDDEN then
            return false;
        end

        --Lethal hit: the spider plays its death animation first (red, sinking, harmless) and dies at the end of it--
        if TookDamage.HitPoints - DamageAmount <= 0 then
            data.Dying = true;
            data.DyingStart = Game():GetFrameCount();
            Sound:Play(SoundEffect.killspider, 1, 0, false, 1);

            if not data.Died then
                data.Died = true;   --the gem is dropped now, so the real death doesn't drop a second one
                Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, Vector(0,0), nil);
            end

            DevilDaggers:onSpiderDeath(TookDamage);   --its spawn sound stops with it
            return false;
        end

        data.Hit = true;
        data.LastHit = Game():GetFrameCount();
    end
end

--A killed spider takes its spawn sound with it (unless another spider of the same kind is still emitting its own, since the sound is shared)--
function DevilDaggers:onSpiderDeath(npc)
    if npc.Variant ~= EnemyVariant.SPIDERI and npc.Variant ~= EnemyVariant.SPIDERII then
        return;
    end

    local data = npc:GetData();
    local frame = Game():GetFrameCount();

    if data.SpawnSoundPlayed and frame - data.SpawnSoundFrame < SPIDER_SPAWN_SOUND_FRAMES then
        for _, e in ipairs(Isaac.GetRoomEntities()) do
            if e.Type == Enemies.ENTITY_SPIDER and e.Variant == npc.Variant and e:Exists() and not e:IsDead() then
                local other = e:GetData();

                if other ~= data and not other.Dying and other.SpawnSoundPlayed and frame - other.SpawnSoundFrame < SPIDER_SPAWN_SOUND_FRAMES then
                    return;
                end
            end
        end

        Sound:Stop(data.SpawnSound);
    end
end

--A skull that gets killed plays the death sound of its kind (not when it's replaced by its transmuted version)--
function DevilDaggers:onSkullDeath(npc)
    local sound = SKULL_KILL_SOUNDS[npc.Variant];

    if sound == nil or sound == -1 then
        return;
    end

    local frame = Game():GetFrameCount();

    if frame - (SkullKillLastPlay[sound] or -1000) >= SKULL_KILL_SOUND_COOLDOWN then
        SkullKillLastPlay[sound] = frame;
        Sound:Play(sound, 1, 0, false, 1);
    end
end

function DevilDaggers:SkullSoundsUpdate()
    if Isaac.GetChallenge() ~= CHALLENGE_DEVIL_DAGGERS then
        return;
    end

    local frame = Game():GetFrameCount();
    local sounding = {};   --kinds of skulls that currently have at least one skull making its sound
    local fresh = {};      --kinds of skulls that have a new skull this frame

    for _, e in ipairs(Isaac.GetRoomEntities()) do
        if e.Type == EntityType.ENTITY_FLY_L2 or e.Type == EntityType.ENTITY_MAGGOT then
            for i, info in ipairs(SKULL_SOUNDS) do
                if e.Variant == info.variant then
                    if SkullIsSounding(e, info) then
                        sounding[i] = true;

                        local data = e:GetData();

                        if not data.SkullSoundSeen then
                            data.SkullSoundSeen = true;
                            fresh[i] = true;
                        end
                    end

                    break;
                end
            end
        end
    end

    for i, info in ipairs(SKULL_SOUNDS) do
        local state = SkullSoundState[i] or { restart = -10000, request = -10000 };
        SkullSoundState[i] = state;

        if sounding[i] then
            Sound:Stop(SoundEffect.SOUND_INSECT_SWARM_LOOP);

            if fresh[i] and frame - state.restart >= SKULL_SOUND_RESTART_FRAMES then
                --A new skull appeared: the sound starts again from the beginning (once per wave, not once per skull)--
                Sound:Stop(info.sound);
                Sound:Play(info.sound, 1, info.delay, true, 1);
                state.restart = frame;
                state.request = frame;
            elseif not Sound:IsPlaying(info.sound) and frame - state.request > info.delay + 2 then
                Sound:Play(info.sound, 1, info.delay, true, 1);
                state.request = frame;
            end
        elseif Sound:IsPlaying(info.sound) then
            --No skull of this kind is left (or none is moving): the sound stops, whatever happened to the others--
            Sound:Stop(info.sound);
        end
    end
end

function DevilDaggers:Spidersfunc(Spider)
    local SpiderData = Spider:GetData();
    local chance = math.random(100);
    
    if type(SpiderData) == "table" and SpiderData.SpiderInit == nil and Spider:IsActiveEnemy() then
        SpiderData.SpiderInit = true;
        
        if Spider.Variant == 0 then
            if chance >= 0 and chance < 80 then
                SpawnSpider(EnemyVariant.SPIDERI, SoundEffect.spawnspideri, 300, Spider.Position);
                Spider:Remove();
            elseif chance >= 80 and chance <= 100 then
                SpawnSpider(EnemyVariant.SPIDERII, SoundEffect.spawnspiderii, 300, Spider.Position);
                Spider:Remove();
            end
        end
    end
end


function DevilDaggers:Thornfunc(NerveEnding)
    local NerveEndingData = NerveEnding:GetData();
    
    if type(NerveEndingData) == "table" and NerveEndingData.NerveEndingInit == nil and NerveEnding:IsActiveEnemy() then
        NerveEndingData.NerveEndingInit = true;
        
        if NerveEnding.Variant == 0 and math.random(100) <= VARIANT_CHANCE then
            local NewNerveEnding = Isaac.Spawn(EntityType.ENTITY_NERVE_ENDING, EnemyVariant.THORN, 0, NerveEnding.Position, Vector(0,0), nil);
            NerveEnding:Remove();
        end
    end
end


function DevilDaggers:onLevDeath(npc)
    if npc.Variant == EnemyVariant.THEORB then
        PlayOrbKillSound(npc);
    end
end

function DevilDaggers:onLevDmg(TookDamage, DamageAmount, DamageFlag, DamageSource, DamageCountdownFrames)
    --The Orb can't be hurt while it is still hidden--
    if TookDamage:GetData().Waiting then
        return false;
    end

    --Invulnerable while it appears--
    if TookDamage.Type == Enemies.ENTITY_LEVIATHAN and TookDamage.Variant == EnemyVariant.LEVIATHAN and TookDamage.FrameCount < LEVIATHAN_INTRO_FRAMES then
        return false;
    end

    if TookDamage.Variant == EnemyVariant.THEORB then
        TookDamage:GetData().HitFrame = Game():GetFrameCount();
    end

    if TookDamage.Variant == EnemyVariant.LEVIATHAN then
        local data = TookDamage:GetData();            
        local HPVal = TookDamage.HitPoints - DamageAmount;
                
        if HPVal <= 0 and not data.LevReward1 then
            data.LevReward1 = true;
            Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
        elseif HPVal <= 250 and not data.LevReward2 then
            data.LevReward2 = true;
            Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
        elseif HPVal <= 500 and not data.LevReward3 then
            data.LevReward3 = true;
            Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
        elseif HPVal <= 750 and not data.LevReward4 then
            data.LevReward4 = true;
            Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
        elseif HPVal <= 1000 and not data.LevReward5 then
            data.LevReward5 = true;
            Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
        elseif HPVal <= 1250 and not data.LevReward6 then
            data.LevReward6 = true;
            Isaac.Spawn(EntityType.ENTITY_PICKUP, PickupVariant.GEMS, GEMS.SUBTYPE_GEMS, TookDamage.Position, TookDamage.Velocity, nil);
        end
    end
end


function DevilDaggers:Skullsfunc(Flylvl2)
    local chance = math.random(100);
    local Flylvl2Data = Flylvl2:GetData();
    
    if type(Flylvl2Data) == "table" and Flylvl2Data.Flylvl2Init == nil and Flylvl2:IsActiveEnemy() then
        Flylvl2Data.Flylvl2Init = true;
        
        if Flylvl2.Variant == 0 then
            if math.random(100) >= MUTED_CHANCE then
                if chance >= 50 and chance < 70 then
                    Isaac.Spawn(EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLI, 0, Flylvl2.Position, Vector(0,0), nil);
                    Flylvl2:Remove();
                elseif chance >= 70 and chance < 90 then
                    Isaac.Spawn(EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLIII, 0, Flylvl2.Position, Vector(0,0), nil);
                    Flylvl2:Remove();
                elseif chance >= 90 and chance <= 100 then
                    Isaac.Spawn(EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLIV, 0, Flylvl2.Position, Vector(0,0), nil);
                    Flylvl2:Remove();
                end
            else
                if chance >= 50 and chance < 70 then
                    Isaac.Spawn(EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLItransmuted, 0, Flylvl2.Position, Vector(0,0), nil);
                    Flylvl2:Remove();
                elseif chance >= 70 and chance < 90 then
                    Isaac.Spawn(EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLIIItransmuted, 0, Flylvl2.Position, Vector(0,0), nil);
                    Flylvl2:Remove();
                elseif chance >= 90 and chance <= 100 then
                    Isaac.Spawn(EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLIVtransmuted, 0, Flylvl2.Position, Vector(0,0), nil);
                    Flylvl2:Remove();
                end
            end
        end
    end
end


function DevilDaggers:Skulliifunc(Maggot)
    local MaggotData = Maggot:GetData();
    
    if type(MaggotData) == "table" and MaggotData.MaggotInit == nil and Maggot:IsActiveEnemy() then
        MaggotData.MaggotInit = true;
        
        if Maggot.Variant == 0 and math.random(100) <= VARIANT_CHANCE then
            Isaac.Spawn(EntityType.ENTITY_MAGGOT, EnemyVariant.SKULLII, 0, Maggot.Position, Vector(0,0), nil);
            
            if math.random(100) <= MUTED_CHANCE then
                Isaac.Spawn(EntityType.ENTITY_MAGGOT, EnemyVariant.SKULLIItransmuted, 0, Maggot.Position, Vector(0,0), nil);
            end
            
            Maggot:Remove();
        end
    end
end


function DevilDaggers:LevUpdate(entitylev)
    local sprite = entitylev:GetSprite();

    --The Leviathan and The Orb never move: skulls bumping into them can't push them away--
    entitylev.Mass = 10000;
    entitylev.Velocity = Vector(0, 0);
    entitylev.Position = centerroom;
    
    if entitylev.State == nil or entitylev.State == NpcState.STATE_INIT then
        entitylev.State = NpcState.STATE_IDLE;
    end
    
    if entitylev.State == NpcState.STATE_IDLE then
        sprite:Play("Idle");
    end
end

--Challenge room style params--
function DevilDaggers:UpdateRoom()
    local game = Game();
    local room = game:GetRoom();
    local player = Isaac.GetPlayer(0);
    local level = game:GetLevel();
    local shape = room:GetRoomShape();
	
    if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        
        local room = Game():GetRoom();
        
        for i = 1, (game:GetFrameCount() % 5 == 0) and room:GetGridSize() or 0 do
            local poop = room:GetGridEntity(i);
            
            if poop ~= nil then
                if poop:GetType() == GridEntityType.GRID_POOP then
                    poop:Destroy(true);
                    room:RemoveGridEntity(i, 0, false);
                end
            end
        end
        
        if player:HasCollectible(COLLECTIBLE_THE_DAGGER) then
            room:SetFloorColor(Color(0.8, 0.4, 0.1, 1, 0.3, 0.15, 0));
        else
            room:SetFloorColor(Color(1, 1, 1, 1, -100, -100, -75));
        end
        
        room:SetWallColor(Color(1, 1 ,1, 1, -100, -150, -200));
		    
		if game:GetFrameCount() % 5 == 0 and ((room.GetDoor(room, 0) ~= nil) or (room.GetDoor(room, 1) ~= nil) or (room.GetDoor(room, 3) ~= nil) or (room.GetDoor(room, 2) ~= nil)) then

			room.RemoveDoor(room, 0);
			room.RemoveDoor(room, 1);
			room.RemoveDoor(room, 2);
			room.RemoveDoor(room, 3);
        end
    else
        if Game():GetFrameCount() == 1 and player:GetPlayerType() == Devil then
            level:AddCurse(1);
        end
    end
end


---Enemies spawn functions---

--Skulls of a wave appear one at a time: the Skull I first, the big one last, all around their squid--
--src is the squid's data table: if the squid dies, the rest of its wave is dropped--
local function QueueSkulls(pos, bigType, bigVariant, smallCount, src)
    local p = Vector(pos.X, pos.Y);

    for i = 1, smallCount do
        table.insert(SkullQueue, { type = EntityType.ENTITY_FLY_L2, variant = EnemyVariant.SKULLI, pos = p, src = src });
    end

    table.insert(SkullQueue, { type = bigType, variant = bigVariant, pos = p, src = src });
end

function DevilDaggers:SkullQueueUpdate()
    if #SkullQueue == 0 or Game():GetFrameCount() % SKULL_SPAWN_INTERVAL ~= 0 then
        return;
    end

    while #SkullQueue > 0 do
        local skull = table.remove(SkullQueue, 1);

        if not (skull.src and skull.src.Died) then
            Isaac.Spawn(skull.type, skull.variant, 0, skull.pos, Vector(0,0), nil);
            return;
        end
    end
end

--Spawn point of an enemy: spawns happening on the same frame use different corners, opposite ones first--
local PickSpawnPoint;
do
    local lastFrame = -1;
    local pool = {};
    local lastCorner = nil;

    PickSpawnPoint = function()
        local frame = Game():GetFrameCount();

        if frame ~= lastFrame then
            lastFrame = frame;
            pool = {};
            lastCorner = nil;
        end

        if #pool == 0 then
            pool = { 1, 2, 3, 4 };
        end

        local index = nil;

        if lastCorner ~= nil then
            local opposite = 5 - lastCorner;   --corners are ordered NO, NE, SO, SE: 1<->4 and 2<->3

            for i, corner in ipairs(pool) do
                if corner == opposite then
                    index = i;
                    break;
                end
            end
        end

        index = index or math.random(#pool);
        lastCorner = table.remove(pool, index);

        return tablepos[lastCorner];
    end
end

function DevilDaggers:Nest1()
    Sound:Play(SoundEffect.spawnsquidi, 1, 180, false, 1);
    Isaac.Spawn(Enemies.ENTITY_SQUID, EnemyVariant.SQUIDI, 0, PickSpawnPoint(), Vector(0,0), nil);
end

function DevilDaggers:Nest2()
    Sound:Play(SoundEffect.spawnsquidii, 1, 300, false, 1);
    Isaac.Spawn(Enemies.ENTITY_SQUID, EnemyVariant.SQUIDII, 0, PickSpawnPoint(), Vector(0,0), nil);
end

function DevilDaggers:Nest3()
    Sound:Play(SoundEffect.spawnsquidiii, 1, 300, false, 1);
    Isaac.Spawn(Enemies.ENTITY_SQUID, EnemyVariant.SQUIDIII, 0, PickSpawnPoint(), Vector(0,0), nil);
end

function DevilDaggers:Spawn1(pos, src)
    if pos ~= nil then
        Sound:Play(SoundEffect.wave1, 1, 150, false, 1);
        QueueSkulls(pos, EntityType.ENTITY_MAGGOT, EnemyVariant.SKULLII, 10, src);
    end
end

function DevilDaggers:Spawn2(pos, src)
    if pos ~= nil then
        Sound:Play(SoundEffect.wave2, 1, 120, false, 1);
        QueueSkulls(pos, EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLIII, 10, src);
    end
end

function DevilDaggers:Spawn3(pos, src)
    if pos ~= nil then
        Sound:Play(SoundEffect.wave3, 1, 120, false, 1);
        QueueSkulls(pos, EntityType.ENTITY_FLY_L2, EnemyVariant.SKULLIV, 15, src);
    end
end

function DevilDaggers:Spid1()
    SpawnSpider(EnemyVariant.SPIDERI, SoundEffect.spawnspideri, 180, PickSpawnPoint());
end

function DevilDaggers:Spid2()
    SpawnSpider(EnemyVariant.SPIDERII, SoundEffect.spawnspiderii, 180, PickSpawnPoint());
end

function DevilDaggers:Centi()
    local pos = PickSpawnPoint();
    for i = 25, 1, -1 do
        Isaac.Spawn(EntityType.ENTITY_LARRYJR, EnemyVariant.CENTIPEDE, 0, pos, Vector(0,0), nil);
    end
end

function DevilDaggers:Giga()
    local pos = PickSpawnPoint();
    for i = 50, 1, -1 do
        Isaac.Spawn(EntityType.ENTITY_LARRYJR, EnemyVariant.GIGAPEDE, 0, pos, Vector(0,0), nil);
    end
end

--function DevilDaggers:Gigax3()
    --for i = 50, 0, -1 do
        --Isaac.Spawn(EntityType.ENTITY_LARRYJR, EnemyVariant.GIGAPEDE, 0, appearNO, Vector(0,0), nil);
    --end
    --for i = 50, 0, -1 do
        --Isaac.Spawn(EntityType.ENTITY_LARRYJR, EnemyVariant.GIGAPEDE, 0, appearNE, Vector(0,0), nil);
    --end
    --for i = 50, 0, -1 do
        --Isaac.Spawn(EntityType.ENTITY_LARRYJR, EnemyVariant.GIGAPEDE, 0, appearSO, Vector(0,0), nil);
    --end
--end

function DevilDaggers:Ghost()
    local pos = PickSpawnPoint();
    for i = 10, 1, -1 do
        Isaac.Spawn(EntityType.ENTITY_LARRYJR, EnemyVariant.GHOSTPEDE, 0, pos, Vector(0,0), nil);
    end
end

function DevilDaggers:Thorn()
    Isaac.Spawn(EntityType.ENTITY_NERVE_ENDING, EnemyVariant.THORN, 0, tableposthorn[math.random(1, #tableposthorn)], Vector(0,0), nil);
end

function DevilDaggers:Leviathan()
    Sound:Play(SoundEffect.spawnlev, 1, 0, false, 1);
    Isaac.Spawn(Enemies.ENTITY_LEVIATHAN, EnemyVariant.LEVIATHAN, 0, centerroom, Vector(0,0), nil);
end

function DevilDaggers:onExit()
    SkullQueue = {};
    SkullSoundState = {};
    SkullKillLastPlay = {};
    BeckonWaves = {};

    if Isaac.GetChallenge() == CHALLENGE_DEVIL_DAGGERS then
        local player = Isaac.GetPlayer(0);
        
        player:Kill();
    end
end


DevilDaggers:AddCallback(ModCallbacks.MC_POST_PLAYER_INIT, DevilDaggers.onPlayerInit);
DevilDaggers:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, Daggersstats.onCache);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_RENDER, DevilDaggers.onRender);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_GAME_STARTED, DevilDaggers.onGameStart);
DevilDaggers:AddCallback(ModCallbacks.MC_USE_ITEM, DevilDaggers.onUseItem, COLLECTIBLE_THE_POWER);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, DevilDaggers.onFireTear);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_PEFFECT_UPDATE, DevilDaggers.onUpdate);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.EggsUpdate, Enemies.ENTITY_EGG);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.Eggsfunc, Enemies.ENTITY_EGG);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.Spiderlingfunc, EntityType.ENTITY_SPIDER_L2);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.SquidsUpdate, Enemies.ENTITY_SQUID);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.Squidsfunc, Enemies.ENTITY_SQUID);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.SpidersUpdate, Enemies.ENTITY_SPIDER);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.Spidersfunc, Enemies.ENTITY_SPIDER);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.PedesUpdate, EntityType.ENTITY_LARRYJR);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.Pedesfunc, EntityType.ENTITY_LARRYJR);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.Thornfunc, EntityType.ENTITY_NERVE_ENDING);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.Skullsfunc, EntityType.ENTITY_FLY_L2);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.Skulliifunc, EntityType.ENTITY_MAGGOT);
DevilDaggers:AddCallback(ModCallbacks.MC_NPC_UPDATE, DevilDaggers.LevUpdate, Enemies.ENTITY_LEVIATHAN);
DevilDaggers:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, DevilDaggers.onPedeDmg, EntityType.ENTITY_LARRYJR);
DevilDaggers:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, DevilDaggers.onSquidDmg, Enemies.ENTITY_SQUID);
DevilDaggers:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, DevilDaggers.onLevDmg, Enemies.ENTITY_LEVIATHAN);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_NPC_DEATH, DevilDaggers.onLevDeath, Enemies.ENTITY_LEVIATHAN);
DevilDaggers:AddCallback(ModCallbacks.MC_ENTITY_TAKE_DMG, DevilDaggers.onSpiderDmg, Enemies.ENTITY_SPIDER);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_NPC_DEATH, DevilDaggers.onSpiderDeath, Enemies.ENTITY_SPIDER);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_NPC_DEATH, DevilDaggers.onSkullDeath, EntityType.ENTITY_FLY_L2);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_NPC_DEATH, DevilDaggers.onSkullDeath, EntityType.ENTITY_MAGGOT);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_UPDATE, DevilDaggers.PostUpdate);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_UPDATE, DevilDaggers.UpdateRoom);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_UPDATE, DevilDaggers.Update);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_UPDATE, DevilDaggers.SkullQueueUpdate);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_UPDATE, DevilDaggers.SkullSoundsUpdate);
DevilDaggers:AddCallback(ModCallbacks.MC_POST_RENDER, DevilDaggers.RenderBeckonWaves);
if BeckonWaveDeclared then
    DevilDaggers:AddCallback(ModCallbacks.MC_POST_EFFECT_UPDATE, DevilDaggers.BeckonWaveEffectUpdate, BeckonWaveVariant);
end
DevilDaggers:AddCallback(ModCallbacks.MC_PRE_GAME_EXIT, DevilDaggers.onExit);
