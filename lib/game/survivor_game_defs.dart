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
  });

  final String id;
  final String name;
  final String description;
  final Color backgroundTop;
  final Color backgroundBottom;
  final Color fogColor;
  final Color accentColor;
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

const survivorModes = <SurvivorModeDef>[
  SurvivorModeDef(
    id: SurvivorModeId.standard,
    title: 'Mision 08:00',
    subtitle: 'Sobrevive ocho minutos, escala tu build y derrota al jefe final.',
    durationSeconds: 480,
    bossRush: false,
  ),
  SurvivorModeDef(
    id: SurvivorModeId.endless,
    title: 'Supervivencia infinita',
    subtitle: 'Las oleadas no terminan. Rompe tu mejor tiempo y cosecha recursos.',
    durationSeconds: 0,
    bossRush: false,
  ),
  SurvivorModeDef(
    id: SurvivorModeId.bossRush,
    title: 'Boss Rush',
    subtitle: 'Minibosses seguidos, menos descanso y recompensas mas agresivas.',
    durationSeconds: 300,
    bossRush: true,
  ),
];

const survivorCharacters = <SurvivorCharacterDef>[
  SurvivorCharacterDef(
    id: SurvivorCharacterId.gunslinger,
    name: 'Pistolera Veloz',
    weaponName: 'Doble Sidearm',
    passiveName: 'Momentum crítico',
    abilityName: 'Rush de balas',
    description: 'Alta movilidad, disparos precisos y dash corto con ráfaga automática.',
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
  ),
  SurvivorCharacterDef(
    id: SurvivorCharacterId.warlock,
    name: 'Brujo Oscuro',
    weaponName: 'Orbe abisal',
    passiveName: 'Maldición residual',
    abilityName: 'Nova sombría',
    description: 'Golpes lentos pero devastadores, daño de área y control del mapa.',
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
  ),
  SurvivorCharacterDef(
    id: SurvivorCharacterId.engineer,
    name: 'Ingeniera Eléctrica',
    weaponName: 'Bobina Arc',
    passiveName: 'Drones calibrados',
    abilityName: 'Torre Tesla',
    description: 'Descargas en cadena, campo de apoyo y control por dispositivos.',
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
  ),
  SurvivorCharacterDef(
    id: SurvivorCharacterId.berserker,
    name: 'Berserker',
    weaponName: 'Cuchillas de impacto',
    passiveName: 'Sed de guerra',
    abilityName: 'Ruptura salvaje',
    description: 'Corto alcance, robo de vida y daño explosivo cuando arriesga el cuerpo.',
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
  ),
];

const survivorMaps = <SurvivorMapDef>[
  SurvivorMapDef(
    id: 'ruinas-neon',
    name: 'Ruinas Neón',
    description: 'Ciudad devastada con charcos lumínicos y polvo eléctrico.',
    backgroundTop: Color(0xFF0E1327),
    backgroundBottom: Color(0xFF1C233D),
    fogColor: Color(0xFF4DD0E1),
    accentColor: Color(0xFFF06292),
  ),
  SurvivorMapDef(
    id: 'bosque-maldito',
    name: 'Bosque Maldito',
    description: 'Vegetación espectral, niebla verde y raíces que respiran.',
    backgroundTop: Color(0xFF101B17),
    backgroundBottom: Color(0xFF203229),
    fogColor: Color(0xFF7CB342),
    accentColor: Color(0xFFB2FF59),
  ),
  SurvivorMapDef(
    id: 'laboratorio-fractura',
    name: 'Laboratorio Fractura',
    description: 'Pasillos corroídos, núcleos rotos y chispas permanentes.',
    backgroundTop: Color(0xFF15131F),
    backgroundBottom: Color(0xFF252235),
    fogColor: Color(0xFFFF8A65),
    accentColor: Color(0xFFFFD54F),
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
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.striker,
    name: 'Embestidor',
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
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.spitter,
    name: 'Escupidor tóxico',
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
  ),
  SurvivorEnemyDef(
    id: SurvivorEnemyId.boss,
    name: 'Arconte de la Marea',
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
  ),
];

const survivorUpgrades = <SurvivorUpgradeDef>[
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.damageBoost,
    name: 'Munición de impacto',
    description: '+18% de daño base y mayor contundencia visual.',
    icon: Icons.whatshot_rounded,
    color: Color(0xFFFF8A65),
    rarityLabel: 'Común',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.rapidFire,
    name: 'Cadencia turbo',
    description: '-14% al intervalo de disparo y mejora del game feel.',
    icon: Icons.bolt_rounded,
    color: Color(0xFFFFD54F),
    rarityLabel: 'Común',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.doubleShot,
    name: 'Disparo doble',
    description: '+1 proyectil por ráfaga y ángulo adicional.',
    icon: Icons.auto_awesome_motion_rounded,
    color: Color(0xFF64B5F6),
    rarityLabel: 'Raro',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.pierceRounds,
    name: 'Perforación',
    description: 'Las balas atraviesan enemigos y siguen viaje.',
    icon: Icons.adjust_rounded,
    color: Color(0xFFE57373),
    rarityLabel: 'Raro',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.critCircuit,
    name: 'Circuito crítico',
    description: '+15% crítico. Los críticos se sienten más violentos.',
    icon: Icons.flash_on_rounded,
    color: Color(0xFFCE93D8),
    rarityLabel: 'Épico',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.orbitalBlades,
    name: 'Cuchillas orbitales',
    description: 'Añade hojas giratorias que limpian el espacio cercano.',
    icon: Icons.cyclone_rounded,
    color: Color(0xFFF8E3CF),
    rarityLabel: 'Épico',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.magneticCore,
    name: 'Núcleo magnético',
    description: 'Las orbes de experiencia y oro llegan desde más lejos.',
    icon: Icons.radio_button_checked_rounded,
    color: Color(0xFF80CBC4),
    rarityLabel: 'Común',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.vitality,
    name: 'Vitalidad reactiva',
    description: '+28 vida máxima y una pequeña curación al instante.',
    icon: Icons.favorite_rounded,
    color: Color(0xFFF06292),
    rarityLabel: 'Común',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.phaseDash,
    name: 'Dash de fase',
    description: '-20% cooldown del dash y más tiempo intangible.',
    icon: Icons.offline_bolt_rounded,
    color: Color(0xFF90CAF9),
    rarityLabel: 'Raro',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.chainSpark,
    name: 'Rayo en cadena',
    description: 'Los impactos pueden saltar a enemigos cercanos.',
    icon: Icons.electric_bolt_rounded,
    color: Color(0xFF26C6DA),
    rarityLabel: 'Épico',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.infernalRounds,
    name: 'Rondas infernales',
    description: 'Añade quemadura y microexplosiones al contacto.',
    icon: Icons.local_fire_department_rounded,
    color: Color(0xFFFF7043),
    rarityLabel: 'Épico',
  ),
  SurvivorUpgradeDef(
    id: SurvivorUpgradeId.frostPulse,
    name: 'Pulso gélido',
    description: 'La habilidad activa congela enemigos y gana control del mapa.',
    icon: Icons.ac_unit_rounded,
    color: Color(0xFF81D4FA),
    rarityLabel: 'Raro',
  ),
];
