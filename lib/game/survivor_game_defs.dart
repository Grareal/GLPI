import 'package:flutter/material.dart';

enum SurvivorModeId { standard, endless, bossRush }

enum SurvivorCharacterId { gunslinger, warlock, engineer, berserker }

enum SurvivorEnemyId {
  crawler,
  striker,
  brute,
  spitter,
  splitter,
  phantom,
  leaper,
  warden,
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
  salvageLink,
  kineticPlating,
}

enum SurvivorPowerCoreId { damage, flux, guard }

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
    title: 'Mision 08:00',
    subtitle: 'Sobrevive ocho minutos, mejora tu build y vence al jefe final.',
    durationSeconds: 480,
    bossRush: false,
  ),
  SurvivorModeDef(
    id: SurvivorModeId.endless,
    title: 'Supervivencia infinita',
    subtitle:
        'Las oleadas no se detienen. Persigue tu mejor tiempo y farmea recursos.',
    durationSeconds: 0,
    bossRush: false,
  ),
  SurvivorModeDef(
    id: SurvivorModeId.bossRush,
    title: 'Rush de jefes',
    subtitle: 'Mini-jefes consecutivos, menos descanso y mucha mas presion.',
    durationSeconds: 300,
    bossRush: true,
  ),
];

const survivorCharacters = <SurvivorCharacterDef>[
  SurvivorCharacterDef(
    id: SurvivorCharacterId.gunslinger,
    name: 'Pistolero veloz',
    weaponName: 'Pistolas gemelas',
    passiveName: 'Impulso critico',
    abilityName: 'Rafaga balistica',
    description:
        'Movimiento rapido, disparos precisos y un dash ideal para kitear.',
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
    name: 'Brujo del vacio',
    weaponName: 'Orbe del abismo',
    passiveName: 'Maldicion persistente',
    abilityName: 'Nova sombría',
    description: 'Disparos mas lentos, mucho daño y gran control de zona.',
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
    name: 'Ingeniera de arco',
    weaponName: 'Lanzador de bobina',
    passiveName: 'Drones calibrados',
    abilityName: 'Torreta Tesla',
    description: 'Rayos encadenados, gadgets de apoyo y control del mapa.',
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
    weaponName: 'Cuchillas de impacto',
    passiveName: 'Hambre de guerra',
    abilityName: 'Ruptura salvaje',
    description:
        'Presion cuerpo a cuerpo, robo de vida y daño explosivo a alto riesgo.',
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
    name: 'Ruinas neon',
    description: 'Bloques urbanos rotos, suelo humedo y neblina electrica.',
    backgroundTop: Color(0xFF0E1327),
    backgroundBottom: Color(0xFF1C233D),
    fogColor: Color(0xFF4DD0E1),
    accentColor: Color(0xFFF06292),
    backgroundAsset: 'assets/game/backgrounds/ruins_neon_bg.png',
  ),
  SurvivorMapDef(
    id: 'forest-cursed',
    name: 'Bosque maldito',
    description: 'Raices espectrales, niebla toxica y flora hostil brillante.',
    backgroundTop: Color(0xFF101B17),
    backgroundBottom: Color(0xFF203229),
    fogColor: Color(0xFF7CB342),
    accentColor: Color(0xFFB2FF59),
    backgroundAsset: 'assets/game/backgrounds/forest_cursed_bg.png',
  ),
  SurvivorMapDef(
    id: 'lab-fracture',
    name: 'Laboratorio fracturado',
    description: 'Corredores corroídos, reactores rotos y chispas constantes.',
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
    name: 'Rastrero',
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
    name: 'Asaltante',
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
    name: 'Bruto blindado',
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
    name: 'Escupidor toxico',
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
    name: 'Fantasma',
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
    id: SurvivorEnemyId.leaper,
    name: 'Saltador',
    color: Color(0xFFFFC857),
    baseHealth: 52,
    speed: 132,
    radius: 18,
    contactDamage: 18,
    experienceDrop: 20,
    spawnWeight: 0.45,
    ranged: false,
    splitsOnDeath: false,
    teleports: false,
    isBoss: false,
    spriteAsset: 'assets/game/sprites/enemy_striker.png',
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.warden,
    name: 'Guardian de pulso',
    color: Color(0xFF6EE7F9),
    baseHealth: 60,
    speed: 90,
    radius: 20,
    contactDamage: 15,
    experienceDrop: 24,
    spawnWeight: 0.38,
    ranged: true,
    splitsOnDeath: false,
    teleports: false,
    isBoss: false,
    spriteAsset: 'assets/game/sprites/enemy_spitter.png',
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.boss,
    name: 'Arconte de marea',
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
    name: 'Nucleo de daño',
    description: 'Rafaga breve con disparos mas pesados.',
    fusedName: 'Nucleo overdrive',
    fusedDescription:
        'Tres nucleos se fusionan en una subida brutal de daño y ruptura de armadura.',
    durationSeconds: 10,
    fusedDurationSeconds: 18,
    color: Color(0xFFFF8A65),
    spriteAsset: 'assets/game/sprites/power_damage.png',
  ),
  SurvivorPowerCoreDef(
    id: SurvivorPowerCoreId.flux,
    name: 'Nucleo de flujo',
    description: 'Muevete y dispara mas rapido durante un momento.',
    fusedName: 'Hiper flujo',
    fusedDescription:
        'Tres nucleos se fusionan en un estado de velocidad con menos presion de cooldown.',
    durationSeconds: 10,
    fusedDurationSeconds: 18,
    color: Color(0xFF64B5F6),
    spriteAsset: 'assets/game/sprites/power_flux.png',
  ),
  SurvivorPowerCoreDef(
    id: SurvivorPowerCoreId.guard,
    name: 'Nucleo de guardia',
    description: 'Mitigacion temporal y recoleccion mas segura.',
    fusedName: 'Nucleo aegis',
    fusedDescription:
        'Tres nucleos se fusionan en una defensa dura con pulso de retroceso.',
    durationSeconds: 12,
    fusedDurationSeconds: 20,
    color: Color(0xFF81C784),
    spriteAsset: 'assets/game/sprites/power_guard.png',
  ),
];

const survivorUpgrades = <SurvivorUpgradeDef>[
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.damageBoost,
    name: 'Municion de impacto',
    description: '+18% de daño base y mas pegada por disparo.',
    icon: Icons.whatshot_rounded,
    color: Color(0xFFFF8A65),
    rarityLabel: 'Comun',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.rapidFire,
    name: 'Cadencia turbo',
    description: '-14% al intervalo de disparo y un ritmo mucho mas rapido.',
    icon: Icons.bolt_rounded,
    color: Color(0xFFFFD54F),
    rarityLabel: 'Comun',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.doubleShot,
    name: 'Doble disparo',
    description: '+1 proyectil por salva y mejor cobertura.',
    icon: Icons.auto_awesome_motion_rounded,
    color: Color(0xFF64B5F6),
    rarityLabel: 'Raro',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.pierceRounds,
    name: 'Balas perforantes',
    description: 'Los disparos atraviesan enemigos antes de desaparecer.',
    icon: Icons.adjust_rounded,
    color: Color(0xFFE57373),
    rarityLabel: 'Raro',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.critCircuit,
    name: 'Circuito critico',
    description: '+15% de probabilidad critica y picos de daño mas potentes.',
    icon: Icons.flash_on_rounded,
    color: Color(0xFFCE93D8),
    rarityLabel: 'Epico',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.orbitalBlades,
    name: 'Cuchillas orbitales',
    description: 'Agrega cuchillas giratorias para limpiar amenazas cercanas.',
    icon: Icons.cyclone_rounded,
    color: Color(0xFFF8E3CF),
    rarityLabel: 'Epico',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.magneticCore,
    name: 'Nucleo magnetico',
    description: 'La XP y las monedas se atraen desde mas lejos.',
    icon: Icons.radio_button_checked_rounded,
    color: Color(0xFF80CBC4),
    rarityLabel: 'Comun',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.vitality,
    name: 'Vitalidad reactiva',
    description:
        '+28 de vida maxima y una curacion rapida al recoger recursos.',
    icon: Icons.favorite_rounded,
    color: Color(0xFFF06292),
    rarityLabel: 'Comun',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.phaseDash,
    name: 'Dash de fase',
    description: 'Reduce el cooldown del dash y alarga la invulnerabilidad.',
    icon: Icons.offline_bolt_rounded,
    color: Color(0xFF90CAF9),
    rarityLabel: 'Raro',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.chainSpark,
    name: 'Chispa encadenada',
    description: 'Los impactos pueden saltar a objetivos cercanos.',
    icon: Icons.electric_bolt_rounded,
    color: Color(0xFF26C6DA),
    rarityLabel: 'Epico',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.infernalRounds,
    name: 'Rondas infernales',
    description: 'Agrega quemadura y micro explosiones a los disparos.',
    icon: Icons.local_fire_department_rounded,
    color: Color(0xFFFF7043),
    rarityLabel: 'Epico',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.frostPulse,
    name: 'Pulso helado',
    description: 'Tu habilidad activa congela enemigos y estabiliza la arena.',
    icon: Icons.ac_unit_rounded,
    color: Color(0xFF81D4FA),
    rarityLabel: 'Raro',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.salvageLink,
    name: 'Enlace de rescate',
    description: 'Mas monedas por recoleccion y mayor alcance magnetico.',
    icon: Icons.sell_rounded,
    color: Color(0xFFFFE082),
    rarityLabel: 'Comun',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.kineticPlating,
    name: 'Blindaje cinetico',
    description: 'Reduce daño recibido y endurece tu supervivencia.',
    icon: Icons.shield_moon_rounded,
    color: Color(0xFFA5D6A7),
    rarityLabel: 'Raro',
  ),
];
