import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/survivor_game_defs.dart';
import '../themes/app_colors.dart';

class SurvivorGameScreen extends StatefulWidget {
  const SurvivorGameScreen({super.key});

  @override
  State<SurvivorGameScreen> createState() => _SurvivorGameScreenState();
}

enum _RunPhase {
  briefing,
  playing,
  paused,
  levelUp,
  gameOver,
  victory,
}

class _SurvivorGameScreenState extends State<SurvivorGameScreen>
    with SingleTickerProviderStateMixin {
  static const _coinsKey = 'survivor_meta_coins';
  static const _bestSecondsKey = 'survivor_meta_best_seconds';
  static const _lifetimeKillsKey = 'survivor_meta_lifetime_kills';
  static const _runsPlayedKey = 'survivor_meta_runs_played';
  static const _unlockedCharactersKey = 'survivor_meta_unlocked_characters';

  final Random _random = Random();
  final List<_Enemy> _enemies = [];
  final List<_Projectile> _playerProjectiles = [];
  final List<_Projectile> _enemyProjectiles = [];
  final List<_PickupOrb> _pickups = [];
  final List<_FloatingText> _floatingTexts = [];
  final List<_TurretNode> _turrets = [];
  final List<_ExplosionPulse> _pulses = [];
  final Set<int> _bossMilestonesTriggered = <int>{};

  late final Ticker _ticker;

  SurvivorModeDef _selectedMode = survivorModes.first;
  SurvivorCharacterDef _selectedCharacter = survivorCharacters.first;
  SurvivorMapDef _selectedMap = survivorMaps.first;
  _RunPhase _phase = _RunPhase.briefing;

  Size _arenaSize = Size.zero;
  Duration _lastElapsed = Duration.zero;
  Offset _moveInput = Offset.zero;
  Offset _lastMoveVector = const Offset(1, 0);
  Offset _playerPosition = Offset.zero;
  double _elapsedTime = 0;
  int _displaySeconds = 0;
  int _runCoins = 0;
  int _score = 0;
  int _kills = 0;
  int _level = 1;
  int _wave = 1;
  double _experience = 0;
  double _experienceToNext = 48;
  double _maxHp = 100;
  double _currentHp = 100;
  double _baseDamage = 12;
  double _baseMoveSpeed = 220;
  double _baseFireCooldown = 0.42;
  double _baseProjectileSpeed = 460;
  int _baseProjectileCount = 1;
  double _baseSpread = 0.08;
  double _damageMultiplier = 1;
  double _fireRateMultiplier = 1;
  double _moveSpeedMultiplier = 1;
  double _critChance = 0.08;
  double _lifeSteal = 0;
  double _magnetRadius = 94;
  double _dashCooldown = 0;
  double _abilityCooldown = 0;
  double _dashInvulnerable = 0;
  double _berserkTime = 0;
  double _spawnAccumulator = 0;
  double _playerShotAccumulator = 0;
  double _contactGrace = 0;
  int _extraProjectiles = 0;
  int _pierceBonus = 0;
  int _orbitalCount = 0;
  bool _chainSpark = false;
  bool _infernalRounds = false;
  bool _frostPulse = false;
  bool _bossActive = false;
  bool _awaitingArenaCenter = false;

  int _metaCoins = 180;
  int _bestSeconds = 0;
  int _lifetimeKills = 0;
  int _runsPlayed = 0;
  Set<SurvivorCharacterId> _unlockedCharacters = {};
  List<SurvivorUpgradeDef> _pendingUpgradeChoices = [];
  final Map<SurvivorUpgradeId, int> _upgradeStacks = {};

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _loadMetaProgress();
    _enterImmersiveLandscape();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _restoreSystemUi();
    super.dispose();
  }

  Future<void> _enterImmersiveLandscape() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _restoreSystemUi() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  Future<void> _loadMetaProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final unlockedIds = prefs.getStringList(_unlockedCharactersKey) ?? [];
    final unlocked = unlockedIds
        .map((id) => SurvivorCharacterId.values.firstWhere(
              (value) => value.name == id,
              orElse: () => SurvivorCharacterId.gunslinger,
            ))
        .toSet();
    for (final character in survivorCharacters) {
      if (character.defaultUnlocked) {
        unlocked.add(character.id);
      }
    }

    if (!mounted) return;
    setState(() {
      _metaCoins = prefs.getInt(_coinsKey) ?? 180;
      _bestSeconds = prefs.getInt(_bestSecondsKey) ?? 0;
      _lifetimeKills = prefs.getInt(_lifetimeKillsKey) ?? 0;
      _runsPlayed = prefs.getInt(_runsPlayedKey) ?? 0;
      _unlockedCharacters = unlocked;
      if (!_unlockedCharacters.contains(_selectedCharacter.id)) {
        _selectedCharacter = survivorCharacters.firstWhere(
          (character) => _unlockedCharacters.contains(character.id),
          orElse: () => survivorCharacters.first,
        );
      }
    });
  }

  Future<void> _persistMetaProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_coinsKey, _metaCoins);
    await prefs.setInt(_bestSecondsKey, _bestSeconds);
    await prefs.setInt(_lifetimeKillsKey, _lifetimeKills);
    await prefs.setInt(_runsPlayedKey, _runsPlayed);
    await prefs.setStringList(
      _unlockedCharactersKey,
      _unlockedCharacters.map((item) => item.name).toList(),
    );
  }

  void _unlockCharacter(SurvivorCharacterDef character) {
    if (_unlockedCharacters.contains(character.id)) {
      setState(() => _selectedCharacter = character);
      return;
    }
    if (_metaCoins < character.unlockCost) return;

    setState(() {
      _metaCoins -= character.unlockCost;
      _unlockedCharacters = {..._unlockedCharacters, character.id};
      _selectedCharacter = character;
    });
    _persistMetaProgress();
  }

  void _onTick(Duration elapsed) {
    if (_phase != _RunPhase.playing) {
      _lastElapsed = elapsed;
      return;
    }

    final deltaSeconds = ((elapsed - _lastElapsed).inMicroseconds / 1000000).clamp(0.0, 0.033);
    _lastElapsed = elapsed;
    if (deltaSeconds <= 0 || _arenaSize == Size.zero) return;

    setState(() {
      _updateGameplay(deltaSeconds);
    });
  }

  void _startRun() {
    if (_arenaSize == Size.zero) {
      _awaitingArenaCenter = true;
    }

    _enemies.clear();
    _playerProjectiles.clear();
    _enemyProjectiles.clear();
    _pickups.clear();
    _floatingTexts.clear();
    _turrets.clear();
    _pulses.clear();
    _bossMilestonesTriggered.clear();

    _phase = _RunPhase.playing;
    _lastElapsed = Duration.zero;
    _elapsedTime = 0;
    _displaySeconds = 0;
    _runCoins = 0;
    _score = 0;
    _kills = 0;
    _level = 1;
    _wave = 1;
    _experience = 0;
    _experienceToNext = 48;
    _damageMultiplier = 1;
    _fireRateMultiplier = 1;
    _moveSpeedMultiplier = 1;
    _critChance = 0.08;
    _lifeSteal = 0;
    _magnetRadius = 94;
    _dashCooldown = 0;
    _abilityCooldown = 0;
    _dashInvulnerable = 0;
    _berserkTime = 0;
    _spawnAccumulator = 0;
    _playerShotAccumulator = 0;
    _contactGrace = 0;
    _extraProjectiles = 0;
    _pierceBonus = 0;
    _orbitalCount = 0;
    _chainSpark = false;
    _infernalRounds = false;
    _frostPulse = false;
    _bossActive = false;
    _pendingUpgradeChoices = [];
    _upgradeStacks.clear();
    _moveInput = Offset.zero;
    _lastMoveVector = const Offset(1, 0);

    _maxHp = _selectedCharacter.baseHp;
    _currentHp = _maxHp;
    _baseDamage = _selectedCharacter.baseDamage;
    _baseMoveSpeed = _selectedCharacter.baseMoveSpeed;
    _baseFireCooldown = _selectedCharacter.baseFireCooldown;
    _baseProjectileSpeed = _selectedCharacter.baseProjectileSpeed;
    _baseProjectileCount = _selectedCharacter.baseProjectileCount;
    _baseSpread = _selectedCharacter.baseSpread;

    if (_selectedCharacter.id == SurvivorCharacterId.gunslinger) {
      _critChance = 0.14;
    } else if (_selectedCharacter.id == SurvivorCharacterId.warlock) {
      _baseDamage += 4;
    } else if (_selectedCharacter.id == SurvivorCharacterId.engineer) {
      _chainSpark = true;
    } else {
      _lifeSteal = 0.06;
      _maxHp += 18;
      _currentHp = _maxHp;
    }

    if (_arenaSize != Size.zero) {
      _playerPosition = Offset(_arenaSize.width / 2, _arenaSize.height / 2);
      _awaitingArenaCenter = false;
    } else {
      _playerPosition = Offset.zero;
    }

    _runsPlayed += 1;
    _persistMetaProgress();
    _ticker.start();
  }

  void _updateGameplay(double dt) {
    _elapsedTime += dt;
    _displaySeconds = _elapsedTime.floor();
    _wave = 1 + (_displaySeconds ~/ 25);
    _contactGrace = max(0, _contactGrace - dt);
    _dashCooldown = max(0, _dashCooldown - dt);
    _abilityCooldown = max(0, _abilityCooldown - dt);
    _dashInvulnerable = max(0, _dashInvulnerable - dt);
    _berserkTime = max(0, _berserkTime - dt);

    _movePlayer(dt);
    _spawnEnemies(dt);
    _spawnBossMilestones();
    _autoFire(dt);
    _updateEnemies(dt);
    _updateProjectiles(_playerProjectiles, dt, fromPlayer: true);
    _updateProjectiles(_enemyProjectiles, dt, fromPlayer: false);
    _updateTurrets(dt);
    _updatePulses(dt);
    _updatePickups(dt);
    _updateFloatingTexts(dt);

    if (_selectedMode.id != SurvivorModeId.endless &&
        !_bossActive &&
        _selectedMode.durationSeconds > 0 &&
        _displaySeconds >= _selectedMode.durationSeconds) {
      _finishRun(victory: true);
    }

    if (_currentHp <= 0) {
      _finishRun(victory: false);
    }
  }

  void _movePlayer(double dt) {
    if (_playerPosition == Offset.zero || _arenaSize == Size.zero) return;
    final hasInput = _moveInput.distanceSquared > 0.001;
    if (hasInput) {
      _lastMoveVector = _moveInput;
    }
    final speedMultiplier = _berserkTime > 0 ? 1.16 : 1;
    final velocity = _moveInput * (_baseMoveSpeed * _moveSpeedMultiplier * speedMultiplier * dt);
    _playerPosition = Offset(
      (_playerPosition.dx + velocity.dx).clamp(34, _arenaSize.width - 34).toDouble(),
      (_playerPosition.dy + velocity.dy).clamp(34, _arenaSize.height - 34).toDouble(),
    );
  }

  void _spawnEnemies(double dt) {
    final intensity = 1 + (_displaySeconds / 34);
    final interval = _selectedMode.id == SurvivorModeId.bossRush
        ? max(0.20, 0.58 - (intensity * 0.02))
        : max(0.24, 0.86 - (intensity * 0.03));

    _spawnAccumulator += dt;
    while (_spawnAccumulator >= interval) {
      _spawnAccumulator -= interval;
      final packSize = min(4 + (_wave ~/ 3), 10);
      final totalToSpawn = _selectedMode.id == SurvivorModeId.bossRush ? max(2, packSize ~/ 2) : packSize;
      for (var i = 0; i < totalToSpawn; i++) {
        _spawnEnemy();
      }
    }
  }

  void _spawnEnemy({SurvivorEnemyDef? forceDef, bool elite = false}) {
    if (_arenaSize == Size.zero) return;

    final def = forceDef ?? _pickEnemyDefinition();
    final spawnPosition = _spawnPositionAroundArena();
    final healthMultiplier = elite ? 1.9 : 1 + (_displaySeconds / 180);

    _enemies.add(
      _Enemy(
        def: def,
        position: spawnPosition,
        health: def.baseHealth * healthMultiplier,
        maxHealth: def.baseHealth * healthMultiplier,
        shootCooldown: def.ranged ? 1.4 + _random.nextDouble() : 0,
        elite: elite,
      ),
    );
    if (def.isBoss) {
      _bossActive = true;
    }
  }

  SurvivorEnemyDef _pickEnemyDefinition() {
    final available = <SurvivorEnemyDef>[
      survivorEnemies.firstWhere((enemy) => enemy.id == SurvivorEnemyId.crawler),
      survivorEnemies.firstWhere((enemy) => enemy.id == SurvivorEnemyId.striker),
      if (_displaySeconds >= 25)
        survivorEnemies.firstWhere((enemy) => enemy.id == SurvivorEnemyId.brute),
      if (_displaySeconds >= 45)
        survivorEnemies.firstWhere((enemy) => enemy.id == SurvivorEnemyId.spitter),
      if (_displaySeconds >= 70)
        survivorEnemies.firstWhere((enemy) => enemy.id == SurvivorEnemyId.splitter),
      if (_displaySeconds >= 105)
        survivorEnemies.firstWhere((enemy) => enemy.id == SurvivorEnemyId.phantom),
    ];

    final totalWeight = available.fold<double>(0, (sum, enemy) => sum + enemy.spawnWeight);
    var roll = _random.nextDouble() * totalWeight;
    for (final enemy in available) {
      roll -= enemy.spawnWeight;
      if (roll <= 0) return enemy;
    }
    return available.last;
  }

  Offset _spawnPositionAroundArena() {
    final side = _random.nextInt(4);
    switch (side) {
      case 0:
        return Offset(-36, _random.nextDouble() * _arenaSize.height);
      case 1:
        return Offset(_arenaSize.width + 36, _random.nextDouble() * _arenaSize.height);
      case 2:
        return Offset(_random.nextDouble() * _arenaSize.width, -36);
      default:
        return Offset(_random.nextDouble() * _arenaSize.width, _arenaSize.height + 36);
    }
  }

  void _spawnBossMilestones() {
    if (_arenaSize == Size.zero) return;

    final bossMilestones = _selectedMode.id == SurvivorModeId.bossRush
        ? <int>[35, 80, 140, 210]
        : _selectedMode.id == SurvivorModeId.endless
            ? <int>[90, 180, 270, 360]
            : <int>[120, 260, 420];

    for (final milestone in bossMilestones) {
      if (_displaySeconds >= milestone && !_bossMilestonesTriggered.contains(milestone)) {
        _bossMilestonesTriggered.add(milestone);
        final boss = survivorEnemies.firstWhere((enemy) => enemy.id == SurvivorEnemyId.boss);
        _spawnEnemy(forceDef: boss, elite: true);
        _floatingTexts.add(
          _FloatingText(
            position: Offset(_arenaSize.width / 2, 90),
            label: milestone == bossMilestones.last ? 'JEFE FINAL' : 'MINIBOSS',
            color: boss.color,
            ttl: 1.8,
            size: 24,
          ),
        );
        HapticFeedback.heavyImpact();
      }
    }
  }

  void _autoFire(double dt) {
    _playerShotAccumulator += dt;
    final fireCooldown = _baseFireCooldown / _fireRateMultiplier / (_berserkTime > 0 ? 1.22 : 1);
    if (_playerShotAccumulator < fireCooldown || _enemies.isEmpty) return;

    final target = _nearestEnemy();
    if (target == null) return;
    _playerShotAccumulator = 0;
    _shootPlayerVolley(target.position);
  }

  _Enemy? _nearestEnemy() {
    if (_enemies.isEmpty) return null;
    _Enemy? nearest;
    var nearestDistance = double.infinity;
    for (final enemy in _enemies) {
      final distance = (enemy.position - _playerPosition).distanceSquared;
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = enemy;
      }
    }
    return nearest;
  }

  void _shootPlayerVolley(Offset targetPosition) {
    final direction = (targetPosition - _playerPosition);
    if (direction.distanceSquared == 0) return;
    final angle = atan2(direction.dy, direction.dx);
    final projectileCount = _baseProjectileCount + _extraProjectiles;
    final spread = _baseSpread + ((projectileCount - 1) * 0.04);

    for (var index = 0; index < projectileCount; index++) {
      final offset = projectileCount == 1
          ? 0.0
          : (index - ((projectileCount - 1) / 2)) * spread;
      final projectileAngle = angle + offset;
      final speed = _baseProjectileSpeed * (_selectedCharacter.id == SurvivorCharacterId.warlock ? 0.86 : 1);
      final velocity = Offset(cos(projectileAngle), sin(projectileAngle)) * speed;
      final crit = _random.nextDouble() < _critChance;
      _playerProjectiles.add(
        _Projectile(
          position: _playerPosition,
          velocity: velocity,
          radius: _selectedCharacter.id == SurvivorCharacterId.warlock ? 9 : 6,
          damage: _baseDamage * _damageMultiplier * (crit ? 1.9 : 1),
          ttl: _selectedCharacter.id == SurvivorCharacterId.berserker ? 0.65 : 1.15,
          color: _selectedCharacter.primaryColor,
          fromPlayer: true,
          pierce: _pierceBonus,
          crit: crit,
          burn: _infernalRounds,
          freeze: false,
        ),
      );
    }
  }

  void _updateEnemies(double dt) {
    for (final enemy in _enemies) {
      enemy.shootCooldown = max(0, enemy.shootCooldown - dt);
      enemy.burnTime = max(0, enemy.burnTime - dt);
      enemy.freezeTime = max(0, enemy.freezeTime - dt);
      enemy.teleportCooldown = max(0, enemy.teleportCooldown - dt);

      if (enemy.burnTime > 0) {
        enemy.health -= 10 * dt;
      }

      final toPlayer = _playerPosition - enemy.position;
      final distance = toPlayer.distance;
      if (distance > 0.001) {
        var speed = enemy.def.speed * (enemy.elite ? 1.12 : 1) * (1 + (_displaySeconds / 320));
        if (enemy.freezeTime > 0) {
          speed *= 0.36;
        }

        if (enemy.def.teleports && enemy.teleportCooldown <= 0 && distance < 180) {
          enemy.position = _playerPosition +
              Offset(
                cos(_random.nextDouble() * pi * 2) * (120 + _random.nextDouble() * 50),
                sin(_random.nextDouble() * pi * 2) * (120 + _random.nextDouble() * 50),
              );
          enemy.teleportCooldown = 4.5;
        }

        if (enemy.def.ranged && !enemy.def.isBoss && distance < 220) {
          enemy.position -= (toPlayer / distance) * speed * 0.28 * dt;
          if (enemy.shootCooldown <= 0) {
            enemy.shootCooldown = 1.7;
            _spawnEnemyProjectile(enemy, target: _playerPosition, spread: 0.10);
          }
        } else if (enemy.def.isBoss) {
          final orbitAngle = atan2(toPlayer.dy, toPlayer.dx) + pi / 2;
          final orbitTarget = _playerPosition + Offset(cos(orbitAngle), sin(orbitAngle)) * 180;
          final bossDirection = orbitTarget - enemy.position;
          if (bossDirection.distance > 1) {
            enemy.position += bossDirection / bossDirection.distance * speed * 0.55 * dt;
          }

          if (enemy.shootCooldown <= 0) {
            enemy.shootCooldown = 1.25;
            for (var i = -2; i <= 2; i++) {
              _spawnEnemyProjectile(enemy, target: _playerPosition, spread: i * 0.12);
            }
          }
        } else {
          enemy.position += (toPlayer / distance) * speed * dt;
        }
      }

      final collisionDistance = enemy.def.radius + 18;
      if ((enemy.position - _playerPosition).distance <= collisionDistance &&
          _contactGrace <= 0 &&
          _dashInvulnerable <= 0) {
        _applyDamage(enemy.def.contactDamage);
        _contactGrace = 0.65;
        final push = enemy.position - _playerPosition;
        if (push.distance > 0) {
          final direction = push / push.distance;
          _playerPosition -= direction * 22;
        }
      }
    }

    _enemies.removeWhere((enemy) {
      if (enemy.health > 0) return false;
      _handleEnemyDefeat(enemy);
      return true;
    });
  }

  void _spawnEnemyProjectile(_Enemy enemy, {required Offset target, double spread = 0}) {
    final direction = target - enemy.position;
    if (direction.distanceSquared == 0) return;
    final angle = atan2(direction.dy, direction.dx) + spread;
    _enemyProjectiles.add(
      _Projectile(
        position: enemy.position,
        velocity: Offset(cos(angle), sin(angle)) * (enemy.def.isBoss ? 260 : 220),
        radius: enemy.def.isBoss ? 8 : 6,
        damage: enemy.def.isBoss ? 18 : 11,
        ttl: 3.4,
        color: enemy.def.color,
        fromPlayer: false,
        pierce: 0,
        crit: false,
        burn: enemy.def.id == SurvivorEnemyId.spitter,
        freeze: false,
      ),
    );
  }

  void _updateProjectiles(List<_Projectile> projectiles, double dt, {required bool fromPlayer}) {
    final toRemove = <_Projectile>{};
    for (final projectile in projectiles) {
      projectile.position += projectile.velocity * dt;
      projectile.ttl -= dt;
      if (projectile.ttl <= 0 ||
          projectile.position.dx < -60 ||
          projectile.position.dx > _arenaSize.width + 60 ||
          projectile.position.dy < -60 ||
          projectile.position.dy > _arenaSize.height + 60) {
        toRemove.add(projectile);
        continue;
      }

      if (fromPlayer) {
        for (final enemy in _enemies) {
          final hitDistance = enemy.def.radius + projectile.radius;
          if ((enemy.position - projectile.position).distance <= hitDistance) {
            enemy.health -= projectile.damage;
            if (projectile.burn) {
              enemy.burnTime = max(enemy.burnTime, 2.2);
            }
            _floatingTexts.add(
              _FloatingText(
                position: enemy.position,
                label: projectile.crit
                    ? 'CRIT ${projectile.damage.round()}'
                    : projectile.damage.round().toString(),
                color: projectile.crit ? Colors.amberAccent : Colors.white,
                ttl: 0.65,
                size: projectile.crit ? 16 : 13,
              ),
            );
            if (_chainSpark) {
              _triggerChainSpark(from: enemy, baseDamage: projectile.damage * 0.45);
            }
            if (projectile.pierce <= 0) {
              toRemove.add(projectile);
            } else {
              projectile.pierce -= 1;
            }
            break;
          }
        }
      } else if (_dashInvulnerable <= 0 &&
          (projectile.position - _playerPosition).distance <= projectile.radius + 16) {
        _applyDamage(projectile.damage);
        if (projectile.burn) {
          _floatingTexts.add(
            _FloatingText(
              position: _playerPosition,
              label: 'Quemadura',
              color: Colors.orangeAccent,
              ttl: 0.6,
              size: 14,
            ),
          );
        }
        toRemove.add(projectile);
      }
    }
    projectiles.removeWhere((projectile) => toRemove.contains(projectile));
  }

  void _updateTurrets(double dt) {
    if (_turrets.isEmpty) return;
    final toRemove = <_TurretNode>{};
    for (final turret in _turrets) {
      turret.ttl -= dt;
      turret.shotCooldown -= dt;
      if (turret.ttl <= 0) {
        toRemove.add(turret);
        continue;
      }
      final enemy = _nearestEnemyTo(turret.position);
      if (enemy != null && turret.shotCooldown <= 0) {
        turret.shotCooldown = 0.4;
        final direction = enemy.position - turret.position;
        if (direction.distance > 0) {
          final angle = atan2(direction.dy, direction.dx);
          _playerProjectiles.add(
            _Projectile(
              position: turret.position,
              velocity: Offset(cos(angle), sin(angle)) * 420,
              radius: 5,
              damage: _baseDamage * 0.75 * _damageMultiplier,
              ttl: 1.0,
              color: const Color(0xFF80DEEA),
              fromPlayer: true,
              pierce: 0,
              crit: false,
              burn: false,
              freeze: false,
            ),
          );
        }
      }
    }
    _turrets.removeWhere((turret) => toRemove.contains(turret));
  }

  _Enemy? _nearestEnemyTo(Offset origin) {
    if (_enemies.isEmpty) return null;
    _Enemy? nearest;
    var nearestDistance = double.infinity;
    for (final enemy in _enemies) {
      final distance = (enemy.position - origin).distanceSquared;
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = enemy;
      }
    }
    return nearest;
  }

  void _updatePulses(double dt) {
    final expired = <_ExplosionPulse>{};
    for (final pulse in _pulses) {
      pulse.ttl -= dt;
      pulse.radius += pulse.expansionRate * dt;
      for (final enemy in _enemies) {
        if (!pulse.hitIds.contains(enemy.uid) &&
            (enemy.position - pulse.position).distance <= pulse.radius + enemy.def.radius) {
          enemy.health -= pulse.damage;
          if (pulse.freeze) {
            enemy.freezeTime = max(enemy.freezeTime, 1.4);
          }
          pulse.hitIds.add(enemy.uid);
        }
      }
      if (pulse.ttl <= 0) {
        expired.add(pulse);
      }
    }
    _pulses.removeWhere((pulse) => expired.contains(pulse));
  }

  void _updatePickups(double dt) {
    final collected = <_PickupOrb>{};
    for (final orb in _pickups) {
      final toPlayer = _playerPosition - orb.position;
      final distance = toPlayer.distance;
      if (distance < _magnetRadius) {
        orb.position += (toPlayer / max(distance, 1)) * min(260, 110 + _magnetRadius) * dt;
      }
      if (distance < 18) {
        collected.add(orb);
        if (orb.isCoin) {
          _runCoins += orb.amount.round();
          _metaCoins += orb.amount.round();
        } else {
          _gainExperience(orb.amount);
        }
      }
    }
    _pickups.removeWhere((orb) => collected.contains(orb));
  }

  void _updateFloatingTexts(double dt) {
    for (final item in _floatingTexts) {
      item.ttl -= dt;
      item.position += const Offset(0, -26) * dt;
    }
    _floatingTexts.removeWhere((item) => item.ttl <= 0);
  }

  void _gainExperience(double amount) {
    _experience += amount;
    while (_experience >= _experienceToNext) {
      _experience -= _experienceToNext;
      _level += 1;
      _experienceToNext = 44 + (_level * 16);
      _phase = _RunPhase.levelUp;
      _pendingUpgradeChoices = _pickUpgradeChoices();
      HapticFeedback.mediumImpact();
      return;
    }
  }

  List<SurvivorUpgradeDef> _pickUpgradeChoices() {
    final list = [...survivorUpgrades]..shuffle(_random);
    return list.take(3).toList();
  }

  void _applyUpgrade(SurvivorUpgradeDef upgrade) {
    _upgradeStacks.update(upgrade.id, (value) => value + 1, ifAbsent: () => 1);
    switch (upgrade.id) {
      case SurvivorUpgradeId.damageBoost:
        _damageMultiplier *= 1.18;
        break;
      case SurvivorUpgradeId.rapidFire:
        _fireRateMultiplier *= 1.14;
        break;
      case SurvivorUpgradeId.doubleShot:
        _extraProjectiles += 1;
        break;
      case SurvivorUpgradeId.pierceRounds:
        _pierceBonus += 1;
        break;
      case SurvivorUpgradeId.critCircuit:
        _critChance += 0.15;
        break;
      case SurvivorUpgradeId.orbitalBlades:
        _orbitalCount += 2;
        break;
      case SurvivorUpgradeId.magneticCore:
        _magnetRadius += 42;
        break;
      case SurvivorUpgradeId.vitality:
        _maxHp += 28;
        _currentHp = min(_maxHp, _currentHp + 20);
        break;
      case SurvivorUpgradeId.phaseDash:
        _moveSpeedMultiplier *= 1.06;
        break;
      case SurvivorUpgradeId.chainSpark:
        _chainSpark = true;
        break;
      case SurvivorUpgradeId.infernalRounds:
        _infernalRounds = true;
        break;
      case SurvivorUpgradeId.frostPulse:
        _frostPulse = true;
        break;
    }
    _phase = _RunPhase.playing;
  }

  void _triggerChainSpark({required _Enemy from, required double baseDamage}) {
    if (_enemies.length < 2) return;
    _Enemy? secondaryTarget;
    var nearestDistance = double.infinity;
    for (final enemy in _enemies) {
      if (enemy.uid == from.uid) continue;
      final distance = (enemy.position - from.position).distanceSquared;
      if (distance < nearestDistance) {
        nearestDistance = distance;
        secondaryTarget = enemy;
      }
    }
    if (secondaryTarget == null) return;
    secondaryTarget.health -= baseDamage;
    _pulses.add(
      _ExplosionPulse(
        position: secondaryTarget.position,
        radius: 14,
        ttl: 0.12,
        expansionRate: 120,
        color: const Color(0xFF7DF9FF),
        damage: 0,
        freeze: false,
      ),
    );
  }

  void _handleEnemyDefeat(_Enemy enemy) {
    _kills += 1;
    _score += enemy.def.isBoss ? 900 : 60;
    _lifetimeKills += 1;

    if (enemy.def.isBoss) {
      _bossActive = false;
      _runCoins += 50;
      _metaCoins += 50;
    }

    if (_selectedCharacter.id == SurvivorCharacterId.berserker) {
      _currentHp = min(_maxHp, _currentHp + (_lifeSteal > 0 ? 3 : 1));
    }

    _pickups.add(
      _PickupOrb(
        position: enemy.position,
        amount: enemy.def.experienceDrop,
        color: const Color(0xFF80CBC4),
        isCoin: false,
      ),
    );
    if (_random.nextDouble() < 0.34 || enemy.def.isBoss) {
      _pickups.add(
        _PickupOrb(
          position: enemy.position + const Offset(10, -8),
          amount: enemy.def.isBoss ? 12 : 4,
          color: const Color(0xFFFFD166),
          isCoin: true,
        ),
      );
    }

    if (enemy.def.splitsOnDeath) {
      for (var i = 0; i < 2; i++) {
        final child = survivorEnemies.firstWhere((item) => item.id == SurvivorEnemyId.crawler);
        _enemies.add(
          _Enemy(
            def: child,
            position: enemy.position + Offset(i == 0 ? -12 : 12, i == 0 ? 8 : -8),
            health: child.baseHealth * 0.8,
            maxHealth: child.baseHealth * 0.8,
            shootCooldown: 0,
            elite: false,
          ),
        );
      }
    }
  }

  void _applyDamage(double amount) {
    if (_dashInvulnerable > 0) return;

    _currentHp -= amount;
    _floatingTexts.add(
      _FloatingText(
        position: _playerPosition,
        label: '-${amount.round()}',
        color: Colors.redAccent,
        ttl: 0.7,
        size: 16,
      ),
    );
    HapticFeedback.lightImpact();
  }

  void _activateDash() {
    if (_phase != _RunPhase.playing || _dashCooldown > 0) return;
    final direction = _moveInput.distanceSquared > 0.01 ? _moveInput : _lastMoveVector;
    final normalized = direction / max(direction.distance, 1);
    _playerPosition = Offset(
      (_playerPosition.dx + (normalized.dx * 140)).clamp(30, _arenaSize.width - 30).toDouble(),
      (_playerPosition.dy + (normalized.dy * 140)).clamp(30, _arenaSize.height - 30).toDouble(),
    );
    _dashCooldown = max(1.4, 3.2 - (_upgradeStacks[SurvivorUpgradeId.phaseDash] ?? 0) * 0.45);
    _dashInvulnerable = 0.28 + ((_upgradeStacks[SurvivorUpgradeId.phaseDash] ?? 0) * 0.05);
    _pulses.add(
      _ExplosionPulse(
        position: _playerPosition,
        radius: 26,
        ttl: 0.18,
        expansionRate: 220,
        color: _selectedCharacter.secondaryColor,
        damage: _selectedCharacter.id == SurvivorCharacterId.berserker ? 34 : 0,
        freeze: false,
      ),
    );
    HapticFeedback.mediumImpact();
  }

  void _activateAbility() {
    if (_phase != _RunPhase.playing || _abilityCooldown > 0) return;
    switch (_selectedCharacter.id) {
      case SurvivorCharacterId.gunslinger:
        for (var i = 0; i < 14; i++) {
          final angle = (pi * 2 / 14) * i;
          _playerProjectiles.add(
            _Projectile(
              position: _playerPosition,
              velocity: Offset(cos(angle), sin(angle)) * 480,
              radius: 6,
              damage: _baseDamage * 1.3 * _damageMultiplier,
              ttl: 0.9,
              color: _selectedCharacter.primaryColor,
              fromPlayer: true,
              pierce: 0,
              crit: false,
              burn: _infernalRounds,
              freeze: false,
            ),
          );
        }
        _berserkTime = max(_berserkTime, 3.2);
        _abilityCooldown = 14;
        break;
      case SurvivorCharacterId.warlock:
        _pulses.add(
          _ExplosionPulse(
            position: _playerPosition,
            radius: 40,
            ttl: 0.42,
            expansionRate: 320,
            color: const Color(0xFF7B68EE),
            damage: 84 * _damageMultiplier,
            freeze: _frostPulse,
          ),
        );
        _abilityCooldown = 16;
        break;
      case SurvivorCharacterId.engineer:
        _turrets.add(
          _TurretNode(
            position: _playerPosition,
            ttl: 15,
            shotCooldown: 0,
          ),
        );
        _abilityCooldown = 18;
        break;
      case SurvivorCharacterId.berserker:
        _berserkTime = 6;
        _currentHp = min(_maxHp, _currentHp + 18);
        _pulses.add(
          _ExplosionPulse(
            position: _playerPosition,
            radius: 36,
            ttl: 0.28,
            expansionRate: 220,
            color: const Color(0xFFFF9F1C),
            damage: 68 * _damageMultiplier,
            freeze: false,
          ),
        );
        _abilityCooldown = 15;
        break;
    }
    HapticFeedback.heavyImpact();
  }

  void _togglePause() {
    if (_phase == _RunPhase.playing) {
      setState(() => _phase = _RunPhase.paused);
      return;
    }
    if (_phase == _RunPhase.paused) {
      setState(() => _phase = _RunPhase.playing);
    }
  }

  void _finishRun({required bool victory}) {
    _ticker.stop();
    _phase = victory ? _RunPhase.victory : _RunPhase.gameOver;
    _bestSeconds = max(_bestSeconds, _displaySeconds);
    _metaCoins += max(18, (_displaySeconds ~/ 6) + (_kills ~/ 3));
    _persistMetaProgress();
  }

  void _syncArenaSize(Size size) {
    if (_arenaSize == size) return;
    final previous = _arenaSize;
    _arenaSize = size;

    if (_playerPosition == Offset.zero || _awaitingArenaCenter || previous == Size.zero) {
      _playerPosition = Offset(size.width / 2, size.height / 2);
      _awaitingArenaCenter = false;
      return;
    }

    final dxFactor = size.width / max(previous.width, 1);
    final dyFactor = size.height / max(previous.height, 1);
    _playerPosition = Offset(_playerPosition.dx * dxFactor, _playerPosition.dy * dyFactor);
  }

  String _formatClock() {
    final total = _selectedMode.id == SurvivorModeId.endless
        ? _displaySeconds
        : max(0, _selectedMode.durationSeconds - _displaySeconds);
    final minutes = total ~/ 60;
    final seconds = total % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: _phase == _RunPhase.briefing
              ? _buildBriefing()
              : _buildGameplaySurface(),
        ),
      ),
    );
  }

  Widget _buildBriefing() {
    return Container(
      key: const ValueKey('briefing'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _selectedMap.backgroundTop,
            _selectedMap.backgroundBottom,
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Row(
          children: [
            Expanded(
              flex: 11,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Abyss Survivor',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Base seria de un roguelite top-down para móvil: landscape, joystick, builds, jefes y meta progreso.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildMetaStrip(),
                  const SizedBox(height: 18),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(child: _buildCharacterPanel()),
                        const SizedBox(width: 16),
                        Expanded(child: _buildMapAndModePanel()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              flex: 7,
              child: _buildStartPanel(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaStrip() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _MenuPill(icon: Icons.savings_rounded, label: 'Monedas', value: '$_metaCoins'),
        _MenuPill(icon: Icons.timer_outlined, label: 'Mejor tiempo', value: '${_bestSeconds}s'),
        _MenuPill(icon: Icons.close_rounded, label: 'Kills', value: '$_lifetimeKills'),
        _MenuPill(icon: Icons.rocket_launch_rounded, label: 'Partidas', value: '$_runsPlayed'),
      ],
    );
  }

  Widget _buildCharacterPanel() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PanelTitle(
            title: 'Operadores',
            subtitle: 'Cada personaje cambia el arma inicial, pasiva y habilidad activa.',
          ),
          const SizedBox(height: 14),
          Expanded(
            child: GridView.count(
              crossAxisCount: 2,
              childAspectRatio: 1.6,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: survivorCharacters.map((character) {
                final unlocked = _unlockedCharacters.contains(character.id);
                final selected = _selectedCharacter.id == character.id;
                return _CharacterCard(
                  character: character,
                  unlocked: unlocked,
                  selected: selected,
                  onTap: () => _unlockCharacter(character),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapAndModePanel() {
    return Column(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: _panelDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _PanelTitle(
                  title: 'Escenarios',
                  subtitle: 'Identidad visual, atmósfera propia y lectura distinta del combate.',
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView.separated(
                    itemBuilder: (context, index) {
                      final map = survivorMaps[index];
                      return _MapCard(
                        map: map,
                        selected: map.id == _selectedMap.id,
                        onTap: () => setState(() => _selectedMap = map),
                      );
                    },
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemCount: survivorMaps.length,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: _panelDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _PanelTitle(
                  title: 'Modos',
                  subtitle: 'Estándar, infinito y boss rush listos para crecer.',
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView.separated(
                    itemBuilder: (context, index) {
                      final mode = survivorModes[index];
                      return _ModeCard(
                        mode: mode,
                        selected: mode.id == _selectedMode.id,
                        onTap: () => setState(() => _selectedMode = mode),
                      );
                    },
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemCount: survivorModes.length,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStartPanel() {
    final character = _selectedCharacter;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: _panelDecoration(
        accent: _selectedMap.accentColor,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            character.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            character.description,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          _InfoLine(label: 'Arma inicial', value: character.weaponName),
          _InfoLine(label: 'Pasiva', value: character.passiveName),
          _InfoLine(label: 'Habilidad', value: character.abilityName),
          _InfoLine(label: 'Modo', value: _selectedMode.title),
          _InfoLine(label: 'Mapa', value: _selectedMap.name),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatChip(label: 'Vida', value: character.baseHp.round().toString()),
              _StatChip(label: 'Mov.', value: character.baseMoveSpeed.round().toString()),
              _StatChip(label: 'Daño', value: character.baseDamage.round().toString()),
              _StatChip(label: 'Cadencia', value: '${(1 / character.baseFireCooldown).toStringAsFixed(1)}/s'),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Controles móviles',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Joystick virtual a la izquierda, dash y habilidad a la derecha, pausa arriba y disparo automático con objetivo inteligente.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.74),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _startRun,
              style: FilledButton.styleFrom(
                backgroundColor: _selectedMap.accentColor,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text(
                'Entrar al mapa',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _panelDecoration({Color? accent}) {
    return BoxDecoration(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(
        color: (accent ?? Colors.white).withValues(alpha: accent == null ? 0.10 : 0.24),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.18),
          blurRadius: 22,
          offset: const Offset(0, 10),
        ),
      ],
    );
  }

  Widget _buildGameplaySurface() {
    return LayoutBuilder(
      key: const ValueKey('gameplay'),
      builder: (context, constraints) {
        _syncArenaSize(constraints.biggest);

        return Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _ArenaPainter(
                  map: _selectedMap,
                  elapsed: _elapsedTime,
                  enemies: _enemies,
                  pickups: _pickups,
                  pulses: _pulses,
                ),
              ),
            ),
            Positioned.fill(
              child: Stack(
                children: [
                  for (final orb in _pickups)
                    Positioned(
                      left: orb.position.dx - 6,
                      top: orb.position.dy - 6,
                      child: _PickupOrbView(orb: orb),
                    ),
                  for (final turret in _turrets)
                    Positioned(
                      left: turret.position.dx - 14,
                      top: turret.position.dy - 14,
                      child: const _TurretView(),
                    ),
                  for (final projectile in _playerProjectiles)
                    Positioned(
                      left: projectile.position.dx - projectile.radius,
                      top: projectile.position.dy - projectile.radius,
                      child: _ProjectileView(projectile: projectile),
                    ),
                  for (final projectile in _enemyProjectiles)
                    Positioned(
                      left: projectile.position.dx - projectile.radius,
                      top: projectile.position.dy - projectile.radius,
                      child: _ProjectileView(projectile: projectile),
                    ),
                  for (final enemy in _enemies)
                    Positioned(
                      left: enemy.position.dx - enemy.def.radius,
                      top: enemy.position.dy - enemy.def.radius,
                      child: _EnemyView(enemy: enemy),
                    ),
                  Positioned(
                    left: _playerPosition.dx - 20,
                    top: _playerPosition.dy - 20,
                    child: _PlayerView(
                      character: _selectedCharacter,
                      dashInvulnerable: _dashInvulnerable,
                      berserkTime: _berserkTime,
                      orbitalCount: _orbitalCount,
                      elapsedTime: _elapsedTime,
                    ),
                  ),
                  for (final text in _floatingTexts)
                    Positioned(
                      left: text.position.dx - 28,
                      top: text.position.dy - 16,
                      child: Opacity(
                        opacity: text.ttl.clamp(0, 1),
                        child: Text(
                          text.label,
                          style: TextStyle(
                            color: text.color,
                            fontSize: text.size,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Positioned(
              top: 14,
              left: 18,
              right: 18,
              child: _buildHud(),
            ),
            Positioned(
              bottom: 18,
              left: 18,
              child: _VirtualJoystick(
                value: _moveInput,
                onChanged: (value) => setState(() => _moveInput = value),
              ),
            ),
            Positioned(
              bottom: 28,
              right: 18,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _ActionCooldownButton(
                    icon: Icons.blur_on_rounded,
                    label: 'Dash',
                    accent: const Color(0xFF80DEEA),
                    ready: _dashCooldown <= 0,
                    progress: _dashCooldown <= 0 ? 1 : 1 - min(1, _dashCooldown / 3.2),
                    onTap: _activateDash,
                  ),
                  const SizedBox(width: 16),
                  _ActionCooldownButton(
                    icon: Icons.auto_awesome_rounded,
                    label: _selectedCharacter.abilityName,
                    accent: _selectedCharacter.primaryColor,
                    ready: _abilityCooldown <= 0,
                    progress: _abilityCooldown <= 0 ? 1 : 1 - min(1, _abilityCooldown / 18),
                    large: true,
                    onTap: _activateAbility,
                  ),
                ],
              ),
            ),
            if (_phase == _RunPhase.paused) _buildPauseOverlay(),
            if (_phase == _RunPhase.levelUp) _buildLevelUpOverlay(),
            if (_phase == _RunPhase.gameOver || _phase == _RunPhase.victory) _buildSummaryOverlay(),
          ],
        );
      },
    );
  }

  Widget _buildHud() {
    return Row(
      children: [
        Expanded(
          flex: 8,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MeterBar(
                        label: 'Vida',
                        value: _currentHp / max(_maxHp, 1),
                        fillColor: const Color(0xFFFF6B6B),
                        trailing: '${_currentHp.round()}/${_maxHp.round()}',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MeterBar(
                        label: 'XP',
                        value: _experience / max(_experienceToNext, 1),
                        fillColor: const Color(0xFF64B5F6),
                        trailing: 'Nivel $_level',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HudBadge(icon: Icons.flash_on_rounded, label: 'Oleada', value: '$_wave'),
                    _HudBadge(icon: Icons.auto_graph_rounded, label: 'Puntaje', value: '$_score'),
                    _HudBadge(icon: Icons.savings_rounded, label: 'Monedas', value: '$_runCoins'),
                    _HudBadge(icon: Icons.upgrade_rounded, label: 'Build', value: '${_upgradeStacks.length} mejoras'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 3,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.34),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: _togglePause,
                  icon: const Icon(Icons.pause_circle_filled_rounded, color: Colors.white, size: 28),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(height: 6),
                Text(
                  _formatClock(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  _selectedMode.id == SurvivorModeId.endless ? 'Endless' : 'Cuenta regresiva',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _selectedCharacter.weaponName,
                  style: TextStyle(
                    color: _selectedCharacter.secondaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPauseOverlay() {
    return _FullscreenOverlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Pausa táctica',
            style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            'Revisa tu build, respira y vuelve al combate.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Salir'),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: _togglePause,
                child: const Text('Continuar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLevelUpOverlay() {
    return _FullscreenOverlay(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Subiste de nivel',
              style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Elige una mejora para definir tu build.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
            ),
            const SizedBox(height: 18),
            Row(
              children: _pendingUpgradeChoices.map((upgrade) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _UpgradeCard(
                      upgrade: upgrade,
                      onTap: () => setState(() => _applyUpgrade(upgrade)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryOverlay() {
    final victory = _phase == _RunPhase.victory;
    return _FullscreenOverlay(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1327),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _selectedCharacter.primaryColor.withValues(alpha: 0.25)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                victory ? 'Victoria' : 'Game Over',
                style: TextStyle(
                  color: victory ? const Color(0xFFB2FF59) : Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                victory
                    ? 'Completaste el objetivo y dejaste lista una build real del survivor.'
                    : 'La run terminó, pero la meta progresión sigue creciendo.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.76),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MenuPill(icon: Icons.timer_outlined, label: 'Tiempo', value: '${_displaySeconds}s'),
                  _MenuPill(icon: Icons.close_rounded, label: 'Kills', value: '$_kills'),
                  _MenuPill(icon: Icons.savings_rounded, label: 'Run coins', value: '$_runCoins'),
                  _MenuPill(icon: Icons.upgrade_rounded, label: 'Build', value: '${_upgradeStacks.length}'),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        _ticker.stop();
                        setState(() => _phase = _RunPhase.briefing);
                      },
                      child: const Text('Volver al menú'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _phase = _RunPhase.briefing;
                        });
                        _startRun();
                      },
                      child: const Text('Jugar otra vez'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Enemy {
  _Enemy({
    required this.def,
    required this.position,
    required this.health,
    required this.maxHealth,
    required this.shootCooldown,
    required this.elite,
  }) : uid = DateTime.now().microsecondsSinceEpoch + Random().nextInt(9999);

  final SurvivorEnemyDef def;
  final int uid;
  Offset position;
  double health;
  final double maxHealth;
  double shootCooldown;
  double burnTime = 0;
  double freezeTime = 0;
  double teleportCooldown = 0;
  final bool elite;
}

class _Projectile {
  _Projectile({
    required this.position,
    required this.velocity,
    required this.radius,
    required this.damage,
    required this.ttl,
    required this.color,
    required this.fromPlayer,
    required this.pierce,
    required this.crit,
    required this.burn,
    required this.freeze,
  });

  Offset position;
  final Offset velocity;
  final double radius;
  final double damage;
  double ttl;
  final Color color;
  final bool fromPlayer;
  int pierce;
  final bool crit;
  final bool burn;
  final bool freeze;
}

class _PickupOrb {
  _PickupOrb({
    required this.position,
    required this.amount,
    required this.color,
    required this.isCoin,
  });

  Offset position;
  final double amount;
  final Color color;
  final bool isCoin;
}

class _FloatingText {
  _FloatingText({
    required this.position,
    required this.label,
    required this.color,
    required this.ttl,
    required this.size,
  });

  Offset position;
  final String label;
  final Color color;
  double ttl;
  final double size;
}

class _TurretNode {
  _TurretNode({
    required this.position,
    required this.ttl,
    required this.shotCooldown,
  });

  final Offset position;
  double ttl;
  double shotCooldown;
}

class _ExplosionPulse {
  _ExplosionPulse({
    required this.position,
    required this.radius,
    required this.ttl,
    required this.expansionRate,
    required this.color,
    required this.damage,
    required this.freeze,
  });

  final Offset position;
  double radius;
  double ttl;
  final double expansionRate;
  final Color color;
  final double damage;
  final bool freeze;
  final Set<int> hitIds = <int>{};
}

class _MenuPill extends StatelessWidget {
  const _MenuPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Text(
            '$label: $value',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.68), fontSize: 12),
        ),
      ],
    );
  }
}

class _CharacterCard extends StatelessWidget {
  const _CharacterCard({
    required this.character,
    required this.unlocked,
    required this.selected,
    required this.onTap,
  });

  final SurvivorCharacterDef character;
  final bool unlocked;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              character.primaryColor.withValues(alpha: selected ? 0.92 : 0.46),
              character.secondaryColor.withValues(alpha: selected ? 0.88 : 0.28),
            ],
          ),
          border: Border.all(
            color: selected ? Colors.white : Colors.white.withValues(alpha: 0.08),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.person_pin_circle_rounded, color: Colors.white),
                ),
                const Spacer(),
                if (!unlocked)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${character.unlockCost}c',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              character.name,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              unlocked ? character.weaponName : 'Toca para desbloquear',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({
    required this.map,
    required this.selected,
    required this.onTap,
  });

  final SurvivorMapDef map;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: [map.backgroundTop, map.backgroundBottom],
          ),
          border: Border.all(
            color: selected ? map.accentColor : Colors.white.withValues(alpha: 0.08),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: map.accentColor.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.map_rounded, color: map.accentColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    map.name,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    map.description,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final SurvivorModeDef mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBlue.withValues(alpha: 0.28) : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.primaryBlue : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              mode.title,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              mode.subtitle,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
      ),
    );
  }
}

class _ArenaPainter extends CustomPainter {
  const _ArenaPainter({
    required this.map,
    required this.elapsed,
    required this.enemies,
    required this.pickups,
    required this.pulses,
  });

  final SurvivorMapDef map;
  final double elapsed;
  final List<_Enemy> enemies;
  final List<_PickupOrb> pickups;
  final List<_ExplosionPulse> pulses;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final backgroundPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          map.backgroundTop,
          map.backgroundBottom,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, backgroundPaint);

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    const spacing = 42.0;
    for (var x = 0.0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final fogPaint = Paint()..color = map.fogColor.withValues(alpha: 0.08);
    canvas.drawCircle(
      Offset(size.width * 0.18, size.height * 0.28),
      120 + (sin(elapsed) * 14),
      fogPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.8, size.height * 0.7),
      180 + (cos(elapsed * 0.8) * 18),
      fogPaint,
    );

    final particlePaint = Paint()..color = map.accentColor.withValues(alpha: 0.22);
    for (var index = 0; index < 28; index++) {
      final dx = ((index * 67) % 100) / 100 * size.width;
      final dy = ((index * 41) % 100) / 100 * size.height;
      canvas.drawCircle(Offset(dx, dy), index.isEven ? 1.8 : 1.2, particlePaint);
    }

    final dangerPaint = Paint()..color = Colors.black.withValues(alpha: 0.18);
    for (final enemy in enemies.where((item) => item.def.isBoss)) {
      canvas.drawCircle(enemy.position, enemy.def.radius + 38, dangerPaint);
    }

    for (final pulse in pulses) {
      final pulsePaint = Paint()
        ..color = pulse.color.withValues(alpha: max(0, pulse.ttl * 0.8))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(pulse.position, pulse.radius, pulsePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ArenaPainter oldDelegate) {
    return oldDelegate.elapsed != elapsed ||
        oldDelegate.enemies.length != enemies.length ||
        oldDelegate.pickups.length != pickups.length ||
        oldDelegate.pulses.length != pulses.length ||
        oldDelegate.map.id != map.id;
  }
}

class _PickupOrbView extends StatelessWidget {
  const _PickupOrbView({
    required this.orb,
  });

  final _PickupOrb orb;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: orb.isCoin ? 12 : 10,
      height: orb.isCoin ? 12 : 10,
      decoration: BoxDecoration(
        color: orb.color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: orb.color.withValues(alpha: 0.44),
            blurRadius: 10,
          ),
        ],
      ),
    );
  }
}

class _ProjectileView extends StatelessWidget {
  const _ProjectileView({
    required this.projectile,
  });

  final _Projectile projectile;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: projectile.radius * 2,
      height: projectile.radius * 2,
      decoration: BoxDecoration(
        color: projectile.color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: projectile.color.withValues(alpha: 0.4),
            blurRadius: 12,
          ),
        ],
      ),
    );
  }
}

class _EnemyView extends StatelessWidget {
  const _EnemyView({
    required this.enemy,
  });

  final _Enemy enemy;

  @override
  Widget build(BuildContext context) {
    final boss = enemy.def.isBoss;
    return SizedBox(
      width: enemy.def.radius * 2,
      height: enemy.def.radius * 2 + (boss ? 18 : 10),
      child: Column(
        children: [
          SizedBox(
            width: enemy.def.radius * 2,
            height: enemy.def.radius * 2,
            child: CustomPaint(
              painter: boss
                  ? _BossPainter(color: enemy.def.color, elite: enemy.elite)
                  : _EnemyPainter(color: enemy.def.color, elite: enemy.elite),
            ),
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 4,
              width: enemy.def.radius * 2,
              child: LinearProgressIndicator(
                value: enemy.health / max(enemy.maxHealth, 1),
                backgroundColor: Colors.white.withValues(alpha: 0.1),
                valueColor: AlwaysStoppedAnimation<Color>(
                  boss ? Colors.redAccent : enemy.def.color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerView extends StatelessWidget {
  const _PlayerView({
    required this.character,
    required this.dashInvulnerable,
    required this.berserkTime,
    required this.orbitalCount,
    required this.elapsedTime,
  });

  final SurvivorCharacterDef character;
  final double dashInvulnerable;
  final double berserkTime;
  final int orbitalCount;
  final double elapsedTime;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (orbitalCount > 0)
            Transform.rotate(
              angle: elapsedTime * 2.8,
              child: SizedBox(
                width: 76,
                height: 76,
                child: CustomPaint(
                  painter: _OrbitalPainter(
                    color: character.secondaryColor,
                    count: orbitalCount,
                  ),
                ),
              ),
            ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: dashInvulnerable > 0 ? 34 : 28,
            height: dashInvulnerable > 0 ? 34 : 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  character.primaryColor,
                  character.secondaryColor,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: character.primaryColor.withValues(alpha: berserkTime > 0 ? 0.45 : 0.24),
                  blurRadius: berserkTime > 0 ? 20 : 12,
                ),
              ],
            ),
            child: const Icon(Icons.flash_on_rounded, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }
}

class _TurretView extends StatelessWidget {
  const _TurretView();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF7DF9FF).withValues(alpha: 0.6)),
      ),
      child: const Icon(Icons.memory_rounded, size: 16, color: Color(0xFF7DF9FF)),
    );
  }
}

class _VirtualJoystick extends StatefulWidget {
  const _VirtualJoystick({
    required this.value,
    required this.onChanged,
  });

  final Offset value;
  final ValueChanged<Offset> onChanged;

  @override
  State<_VirtualJoystick> createState() => _VirtualJoystickState();
}

class _VirtualJoystickState extends State<_VirtualJoystick> {
  Offset _drag = Offset.zero;

  void _update(Offset localPosition, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final raw = localPosition - center;
    final maxRadius = size.width / 2.6;
    final distance = raw.distance;
    final clamped = distance > maxRadius ? raw / distance * maxRadius : raw;
    setState(() => _drag = clamped);
    widget.onChanged(clamped / maxRadius);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanStart: (details) => _update(details.localPosition, const Size(132, 132)),
      onPanUpdate: (details) => _update(details.localPosition, const Size(132, 132)),
      onPanEnd: (_) {
        setState(() => _drag = Offset.zero);
        widget.onChanged(Offset.zero);
      },
      child: Container(
        width: 132,
        height: 132,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.03),
              ),
            ),
            Transform.translate(
              offset: _drag,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryBlue.withValues(alpha: 0.85),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.32),
                      blurRadius: 12,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCooldownButton extends StatelessWidget {
  const _ActionCooldownButton({
    required this.icon,
    required this.label,
    required this.accent,
    required this.ready,
    required this.progress,
    required this.onTap,
    this.large = false,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final bool ready;
  final double progress;
  final VoidCallback onTap;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final size = large ? 88.0 : 66.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress.clamp(0, 1),
                  strokeWidth: 7,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
                Center(
                  child: Container(
                    width: size - 18,
                    height: size - 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ready ? accent.withValues(alpha: 0.18) : Colors.black.withValues(alpha: 0.28),
                    ),
                    child: Icon(icon, color: ready ? Colors.white : Colors.white54, size: large ? 32 : 24),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: large ? 110 : 82,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _MeterBar extends StatelessWidget {
  const _MeterBar({
    required this.label,
    required this.value,
    required this.fillColor,
    required this.trailing,
  });

  final String label;
  final double value;
  final Color fillColor;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 12)),
            const Spacer(),
            Text(trailing, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value.clamp(0, 1),
            minHeight: 10,
            backgroundColor: Colors.white.withValues(alpha: 0.09),
            valueColor: AlwaysStoppedAnimation<Color>(fillColor),
          ),
        ),
      ],
    );
  }
}

class _HudBadge extends StatelessWidget {
  const _HudBadge({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white70),
          const SizedBox(width: 6),
          Text(
            '$label: $value',
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _UpgradeCard extends StatelessWidget {
  const _UpgradeCard({
    required this.upgrade,
    required this.onTap,
  });

  final SurvivorUpgradeDef upgrade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Ink(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            colors: [
              upgrade.color.withValues(alpha: 0.38),
              const Color(0xFF0E1327),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: upgrade.color.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: upgrade.color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(upgrade.icon, color: Colors.white),
                ),
                const Spacer(),
                Text(
                  upgrade.rarityLabel,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.76)),
                ),
              ],
            ),
            const Spacer(),
            Text(
              upgrade.name,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              upgrade.description,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.78), height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullscreenOverlay extends StatelessWidget {
  const _FullscreenOverlay({
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.68),
        alignment: Alignment.center,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: child,
        ),
      ),
    );
  }
}

class _EnemyPainter extends CustomPainter {
  const _EnemyPainter({
    required this.color,
    required this.elite,
  });

  final Color color;
  final bool elite;

  @override
  void paint(Canvas canvas, Size size) {
    final bodyPaint = Paint()..color = color.withValues(alpha: elite ? 0.96 : 0.86);
    final eyePaint = Paint()..color = Colors.white.withValues(alpha: 0.75);
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width / 2, bodyPaint);
    canvas.drawCircle(Offset(size.width * 0.38, size.height * 0.42), size.width * 0.08, eyePaint);
    canvas.drawCircle(Offset(size.width * 0.62, size.height * 0.42), size.width * 0.08, eyePaint);
    if (elite) {
      final ringPaint = Paint()
        ..color = Colors.amber.withValues(alpha: 0.54)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width * 0.44, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _EnemyPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.elite != elite;
  }
}

class _BossPainter extends CustomPainter {
  const _BossPainter({
    required this.color,
    required this.elite,
  });

  final Color color;
  final bool elite;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..color = color.withValues(alpha: 0.92);
    final path = Path()
      ..moveTo(center.dx, size.height * 0.06)
      ..lineTo(size.width * 0.92, center.dy)
      ..lineTo(center.dx, size.height * 0.94)
      ..lineTo(size.width * 0.08, center.dy)
      ..close();
    canvas.drawPath(path, paint);
    final corePaint = Paint()..color = Colors.white.withValues(alpha: 0.22);
    canvas.drawCircle(center, size.width * 0.22, corePaint);

    if (elite) {
      final aura = Paint()
        ..color = const Color(0xFFFF6B6B).withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(center, size.width * 0.46, aura);
    }
  }

  @override
  bool shouldRepaint(covariant _BossPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.elite != elite;
  }
}

class _OrbitalPainter extends CustomPainter {
  const _OrbitalPainter({
    required this.color,
    required this.count,
  });

  final Color color;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.34;
    final bladePaint = Paint()..color = color.withValues(alpha: 0.88);
    for (var i = 0; i < count; i++) {
      final angle = (pi * 2 / count) * i;
      final point = Offset(center.dx + cos(angle) * radius, center.dy + sin(angle) * radius);
      canvas.drawCircle(point, 5, bladePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitalPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.count != count;
  }
}
