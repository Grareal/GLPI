import 'package:flutter/material.dart';

enum SurvivorModeId {
  standard,
  endless,
  bossRush,
}

enum SurvivorCharacterId {
  gunslinger,
  warlock,
  engineer,
  berserker,
}

enum SurvivorEnemyId {
  crawler,
  striker,
  brute,
  spitter,
  splitter,
  phantom,
  boss,
}

enum SurvivorUpgradeId {
  damageBoost,
  rapidFire,
  doubleShot,
  pierceRounds,
  critCircuit,
  orbitalBlades,
  magneticCore,
  vitality,
  phaseDash,
  chainSpark,
  infernalRounds,
  frostPulse,
}

enum SurvivorPowerCoreId {
  damage,
  flux,
  guard,
}

class SurvivorModeDef {
  const SurvivorModeDef({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.durationSeconds,
    required this.bossRush,
  });

  final SurvivorModeId id;
  final String title;
  final String subtitle;
  final int durationSeconds;
  final bool bossRush;
}

class SurvivorCharacterDef {
  const SurvivorCharacterDef({
    required this.id,
    required this.name,
    required this.weaponName,
    required this.passiveName,
    required this.abilityName,
    required this.description,
    required this.primaryColor,
    required this.secondaryColor,
    required this.baseHp,
    required this.baseMoveSpeed,
    required this.baseFireCooldown,
    required this.baseDamage,
    required this.baseProjectileSpeed,
    required this.baseProjectileCount,
    required this.baseSpread,
    required this.unlockCost,
    required this.defaultUnlocked,
    required this.spriteAsset,
  });

  final SurvivorCharacterId id;
  final String name;
  final String weaponName;
  final String passiveName;
  final String abilityName;
  final String description;
  final Color primaryColor;
  final Color secondaryColor;
  final double baseHp;
  final double baseMoveSpeed;
  final double baseFireCooldown;
  final double baseDamage;
  final double baseProjectileSpeed;
  final int baseProjectileCount;
  final double baseSpread;
  final int unlockCost;
  final bool defaultUnlocked;
  final String spriteAsset;
}

class SurvivorMapDef {
  const SurvivorMapDef({
    required this.id,
    required this.name,
    required this.description,
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.fogColor,
    required this.accentColor,
    required this.backgroundAsset,
  });

  final String id;
  final String name;
  final String description;
  final Color backgroundTop;
  final Color backgroundBottom;
  final Color fogColor;
  final Color accentColor;
  final String backgroundAsset;
}

class SurvivorEnemyDef {
  const SurvivorEnemyDef({
    required this.id,
    required this.name,
    required this.color,
    required this.baseHealth,
    required this.speed,
    required this.radius,
    required this.contactDamage,
    required this.experienceDrop,
    required this.spawnWeight,
    required this.ranged,
    required this.splitsOnDeath,
    required this.teleports,
    required this.isBoss,
    required this.spriteAsset,
  });

  final SurvivorEnemyId id;
  final String name;
  final Color color;
  final double baseHealth;
  final double speed;
  final double radius;
  final double contactDamage;
  final double experienceDrop;
  final double spawnWeight;
  final bool ranged;
  final bool splitsOnDeath;
  final bool teleports;
  final bool isBoss;
  final String spriteAsset;
}

class SurvivorUpgradeDef {
  const SurvivorUpgradeDef({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.rarityLabel,
  });

  final SurvivorUpgradeId id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final String rarityLabel;
}

class SurvivorPowerCoreDef {
  const SurvivorPowerCoreDef({
    required this.id,
    required this.name,
    required this.description,
    required this.fusedName,
    required this.fusedDescription,
    required this.durationSeconds,
    required this.fusedDurationSeconds,
    required this.color,
    required this.spriteAsset,
  });

  final SurvivorPowerCoreId id;
  final String name;
  final String description;
  final String fusedName;
  final String fusedDescription;
  final double durationSeconds;
  final double fusedDurationSeconds;
  final Color color;
  final String spriteAsset;
}

const survivorModes = <SurvivorModeDef>[
  SurvivorModeDef(
    id: SurvivorModeId.standard,
    title: 'Mission 08:00',
    subtitle: 'Survive eight minutes, scale your build, and beat the final boss.',
    durationSeconds: 480,
    bossRush: false,
  ),
  SurvivorModeDef(
    id: SurvivorModeId.endless,
    title: 'Endless survival',
    subtitle: 'Waves never stop. Chase your best time and farm resources.',
    durationSeconds: 0,
    bossRush: false,
  ),
  SurvivorModeDef(
    id: SurvivorModeId.bossRush,
    title: 'Boss Rush',
    subtitle: 'Back-to-back minibosses, less downtime, and harsher pressure.',
    durationSeconds: 300,
    bossRush: true,
  ),
];

const survivorCharacters = <SurvivorCharacterDef>[
  SurvivorCharacterDef(
    id: SurvivorCharacterId.gunslinger,
    name: 'Swift Gunslinger',
    weaponName: 'Twin Sidearm',
    passiveName: 'Critical momentum',
    abilityName: 'Bullet rush',
    description: 'Fast movement, sharp volleys, and a quick dash for aggressive kiting.',
    primaryColor: Color(0xFFFF6B6B),
    secondaryColor: Color(0xFFFFD6A5),
    baseHp: 110,
    baseMoveSpeed: 260,
    baseFireCooldown: 0.33,
    baseDamage: 16,
    baseProjectileSpeed: 520,
    baseProjectileCount: 1,
    baseSpread: 0.08,
    unlockCost: 0,
    defaultUnlocked: true,
    spriteAsset: 'assets/game/sprites/player_survivor.png',
  ),
  SurvivorCharacterDef(
    id: SurvivorCharacterId.warlock,
    name: 'Void Warlock',
    weaponName: 'Abyss orb',
    passiveName: 'Lingering curse',
    abilityName: 'Shadow nova',
    description: 'Slower shots, heavier damage, and strong area control.',
    primaryColor: Color(0xFF7B68EE),
    secondaryColor: Color(0xFF241B4E),
    baseHp: 135,
    baseMoveSpeed: 225,
    baseFireCooldown: 0.55,
    baseDamage: 28,
    baseProjectileSpeed: 380,
    baseProjectileCount: 1,
    baseSpread: 0.03,
    unlockCost: 180,
    defaultUnlocked: true,
    spriteAsset: 'assets/game/sprites/player_survivor.png',
  ),
  SurvivorCharacterDef(
    id: SurvivorCharacterId.engineer,
    name: 'Arc Engineer',
    weaponName: 'Coil launcher',
    passiveName: 'Calibrated drones',
    abilityName: 'Tesla turret',
    description: 'Chain lightning, support tools, and map control through gadgets.',
    primaryColor: Color(0xFF2EC4B6),
    secondaryColor: Color(0xFFCBF3F0),
    baseHp: 125,
    baseMoveSpeed: 235,
    baseFireCooldown: 0.42,
    baseDamage: 18,
    baseProjectileSpeed: 460,
    baseProjectileCount: 1,
    baseSpread: 0.06,
    unlockCost: 260,
    defaultUnlocked: false,
    spriteAsset: 'assets/game/sprites/player_survivor.png',
  ),
  SurvivorCharacterDef(
    id: SurvivorCharacterId.berserker,
    name: 'Berserker',
    weaponName: 'Impact blades',
    passiveName: 'War hunger',
    abilityName: 'Savage rupture',
    description: 'Close-range pressure, life steal, and explosive burst at high risk.',
    primaryColor: Color(0xFFFF9F1C),
    secondaryColor: Color(0xFF5A3211),
    baseHp: 165,
    baseMoveSpeed: 245,
    baseFireCooldown: 0.46,
    baseDamage: 20,
    baseProjectileSpeed: 340,
    baseProjectileCount: 2,
    baseSpread: 0.24,
    unlockCost: 340,
    defaultUnlocked: false,
    spriteAsset: 'assets/game/sprites/player_survivor.png',
  ),
];

const survivorMaps = <SurvivorMapDef>[
  SurvivorMapDef(
    id: 'ruins-neon',
    name: 'Neon Ruins',
    description: 'Broken city blocks, wet floors, and electric haze.',
    backgroundTop: Color(0xFF0E1327),
    backgroundBottom: Color(0xFF1C233D),
    fogColor: Color(0xFF4DD0E1),
    accentColor: Color(0xFFF06292),
    backgroundAsset: 'assets/game/backgrounds/ruins_neon_bg.png',
  ),
  SurvivorMapDef(
    id: 'forest-cursed',
    name: 'Cursed Forest',
    description: 'Spectral roots, toxic fog, and hostile glowing growth.',
    backgroundTop: Color(0xFF101B17),
    backgroundBottom: Color(0xFF203229),
    fogColor: Color(0xFF7CB342),
    accentColor: Color(0xFFB2FF59),
    backgroundAsset: 'assets/game/backgrounds/forest_cursed_bg.png',
  ),
  SurvivorMapDef(
    id: 'lab-fracture',
    name: 'Fracture Lab',
    description: 'Corroded corridors, broken reactors, and constant sparks.',
    backgroundTop: Color(0xFF15131F),
    backgroundBottom: Color(0xFF252235),
    fogColor: Color(0xFFFF8A65),
    accentColor: Color(0xFFFFD54F),
    backgroundAsset: 'assets/game/backgrounds/lab_fracture_bg.png',
  ),
];

const survivorEnemies = <SurvivorEnemyDef>[
  SurvivorEnemyDef(
    id: SurvivorEnemyId.crawler,
    name: 'Crawler',
    color: Color(0xFF8EC9AF),
    baseHealth: 32,
    speed: 105,
    radius: 16,
    contactDamage: 10,
    experienceDrop: 10,
    spawnWeight: 1.5,
    ranged: false,
    splitsOnDeath: false,
    teleports: false,
    isBoss: false,
    spriteAsset: 'assets/game/sprites/enemy_crawler.png',
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.striker,
    name: 'Striker',
    color: Color(0xFFFF7A59),
    baseHealth: 26,
    speed: 160,
    radius: 14,
    contactDamage: 14,
    experienceDrop: 12,
    spawnWeight: 1.0,
    ranged: false,
    splitsOnDeath: false,
    teleports: false,
    isBoss: false,
    spriteAsset: 'assets/game/sprites/enemy_striker.png',
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.brute,
    name: 'Armored brute',
    color: Color(0xFF6D7A8C),
    baseHealth: 78,
    speed: 72,
    radius: 22,
    contactDamage: 18,
    experienceDrop: 18,
    spawnWeight: 0.7,
    ranged: false,
    splitsOnDeath: false,
    teleports: false,
    isBoss: false,
    spriteAsset: 'assets/game/sprites/enemy_brute.png',
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.spitter,
    name: 'Toxic spitter',
    color: Color(0xFFB2FF59),
    baseHealth: 36,
    speed: 88,
    radius: 17,
    contactDamage: 10,
    experienceDrop: 14,
    spawnWeight: 0.85,
    ranged: true,
    splitsOnDeath: false,
    teleports: false,
    isBoss: false,
    spriteAsset: 'assets/game/sprites/enemy_spitter.png',
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.splitter,
    name: 'Mitosis',
    color: Color(0xFF9C6ADE),
    baseHealth: 40,
    speed: 92,
    radius: 18,
    contactDamage: 12,
    experienceDrop: 16,
    spawnWeight: 0.65,
    ranged: false,
    splitsOnDeath: true,
    teleports: false,
    isBoss: false,
    spriteAsset: 'assets/game/sprites/enemy_splitter.png',
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.phantom,
    name: 'Phantom',
    color: Color(0xFF80DEEA),
    baseHealth: 44,
    speed: 124,
    radius: 16,
    contactDamage: 16,
    experienceDrop: 18,
    spawnWeight: 0.55,
    ranged: false,
    splitsOnDeath: false,
    teleports: true,
    isBoss: false,
    spriteAsset: 'assets/game/sprites/enemy_phantom.png',
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.boss,
    name: 'Tide Archon',
    color: Color(0xFFF8E3CF),
    baseHealth: 920,
    speed: 76,
    radius: 40,
    contactDamage: 24,
    experienceDrop: 120,
    spawnWeight: 0,
    ranged: true,
    splitsOnDeath: false,
    teleports: false,
    isBoss: true,
    spriteAsset: 'assets/game/sprites/enemy_boss.png',
  ),
];

const survivorPowerCores = <SurvivorPowerCoreDef>[
  SurvivorPowerCoreDef(
    id: SurvivorPowerCoreId.damage,
    name: 'Damage core',
    description: 'Short burst of heavier shots.',
    fusedName: 'Overdrive core',
    fusedDescription: 'Three cores fuse into a brutal damage surge and armor break.',
    durationSeconds: 10,
    fusedDurationSeconds: 18,
    color: Color(0xFFFF8A65),
    spriteAsset: 'assets/game/sprites/power_damage.png',
  ),
  SurvivorPowerCoreDef(
    id: SurvivorPowerCoreId.flux,
    name: 'Flux core',
    description: 'Move and fire faster for a short time.',
    fusedName: 'Hyper flux',
    fusedDescription: 'Three cores fuse into a speed state with lower cooldown pressure.',
    durationSeconds: 10,
    fusedDurationSeconds: 18,
    color: Color(0xFF64B5F6),
    spriteAsset: 'assets/game/sprites/power_flux.png',
  ),
  SurvivorPowerCoreDef(
    id: SurvivorPowerCoreId.guard,
    name: 'Guard core',
    description: 'Temporary mitigation and safer pickups.',
    fusedName: 'Aegis core',
    fusedDescription: 'Three cores fuse into a hard defensive shell with pulse knockback.',
    durationSeconds: 12,
    fusedDurationSeconds: 20,
    color: Color(0xFF81C784),
    spriteAsset: 'assets/game/sprites/power_guard.png',
  ),
];

const survivorUpgrades = <SurvivorUpgradeDef>[
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.damageBoost,
    name: 'Impact ammo',
    description: '+18% base damage and more punch per hit.',
    icon: Icons.whatshot_rounded,
    color: Color(0xFFFF8A65),
    rarityLabel: 'Common',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.rapidFire,
    name: 'Turbo cadence',
    description: '-14% shot interval and a snappier attack rhythm.',
    icon: Icons.bolt_rounded,
    color: Color(0xFFFFD54F),
    rarityLabel: 'Common',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.doubleShot,
    name: 'Double shot',
    description: '+1 projectile per volley and wider coverage.',
    icon: Icons.auto_awesome_motion_rounded,
    color: Color(0xFF64B5F6),
    rarityLabel: 'Rare',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.pierceRounds,
    name: 'Piercing rounds',
    description: 'Shots punch through enemies before vanishing.',
    icon: Icons.adjust_rounded,
    color: Color(0xFFE57373),
    rarityLabel: 'Rare',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.critCircuit,
    name: 'Critical circuit',
    description: '+15% crit chance and louder burst windows.',
    icon: Icons.flash_on_rounded,
    color: Color(0xFFCE93D8),
    rarityLabel: 'Epic',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.orbitalBlades,
    name: 'Orbital blades',
    description: 'Adds rotating blades that clear nearby threats.',
    icon: Icons.cyclone_rounded,
    color: Color(0xFFF8E3CF),
    rarityLabel: 'Epic',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.magneticCore,
    name: 'Magnetic core',
    description: 'XP and coins pull in from a wider radius.',
    icon: Icons.radio_button_checked_rounded,
    color: Color(0xFF80CBC4),
    rarityLabel: 'Common',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.vitality,
    name: 'Reactive vitality',
    description: '+28 max HP and a quick heal on pickup.',
    icon: Icons.favorite_rounded,
    color: Color(0xFFF06292),
    rarityLabel: 'Common',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.phaseDash,
    name: 'Phase dash',
    description: 'Lower dash cooldown and longer invulnerability.',
    icon: Icons.offline_bolt_rounded,
    color: Color(0xFF90CAF9),
    rarityLabel: 'Rare',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.chainSpark,
    name: 'Chain spark',
    description: 'Hits can arc into nearby targets.',
    icon: Icons.electric_bolt_rounded,
    color: Color(0xFF26C6DA),
    rarityLabel: 'Epic',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.infernalRounds,
    name: 'Infernal rounds',
    description: 'Adds burn and micro explosions to shots.',
    icon: Icons.local_fire_department_rounded,
    color: Color(0xFFFF7043),
    rarityLabel: 'Epic',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.frostPulse,
    name: 'Frost pulse',
    description: 'Your active ability freezes enemies and stabilizes the arena.',
    icon: Icons.ac_unit_rounded,
    color: Color(0xFF81D4FA),
    rarityLabel: 'Rare',
  ),
];
