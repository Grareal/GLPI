import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/survivor_audio_service.dart';
import '../game/survivor_game_defs.dart';
import '../services/performance_service.dart';
import '../themes/app_colors.dart';

class SurvivorGameScreen extends StatefulWidget {
  const SurvivorGameScreen({super.key});

  @override
  State<SurvivorGameScreen> createState() => _SurvivorGameScreenState();
}

enum _RunPhase { briefing, playing, paused, levelUp, gameOver, victory }

enum _PickupKind { experience, coin, powerCore }

class _SurvivorGameScreenState extends State<SurvivorGameScreen>
    with SingleTickerProviderStateMixin {
  static const _coinsKey = 'survivor_meta_coins';
  static const _bestSecondsKey = 'survivor_meta_best_seconds';
  static const _lifetimeKillsKey = 'survivor_meta_lifetime_kills';
  static const _runsPlayedKey = 'survivor_meta_runs_played';
  static const _unlockedCharactersKey = 'survivor_meta_unlocked_characters';

  static const double _playerVisualRadius = 20;
  static const double _playerHitboxRadius = 13;
  static const double _projectileHitboxRadius = 11;
  static const double _orbitalDistance = 58;
  static const double _orbitalHitRadius = 10;
  static const double _spawnMargin = 96;
  static const double _renderMargin = 140;
  static const double _projectileCullMargin = 240;

  final Random _random = Random();
  final SurvivorAudioService _audio = SurvivorAudioService();
  final List<_Enemy> _enemies = [];
  final List<_Projectile> _playerProjectiles = [];
  final List<_Projectile> _enemyProjectiles = [];
  final List<_PickupOrb> _pickups = [];
  final List<_FloatingText> _floatingTexts = [];
  final List<_TurretNode> _turrets = [];
  final List<_ExplosionPulse> _pulses = [];
  final Set<int> _bossMilestonesTriggered = <int>{};
  final Map<SurvivorUpgradeId, int> _upgradeStacks = {};
  final Map<SurvivorPowerCoreId, int> _powerCoreStacks = {};
  final Map<SurvivorPowerCoreId, int> _powerCoreTier = {};
  final Map<SurvivorPowerCoreId, double> _powerCoreTimers = {};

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
  double _moveSoundAccumulator = 0;
  double _guardPulseAccumulator = 0;
  double _frameAccumulator = 0;
  double _briefingPulse = 0;
  double _briefingFrameAccumulator = 0;
  double _coinMultiplier = 1;
  double _incomingDamageMultiplier = 1;
  int _extraProjectiles = 0;
  int _pierceBonus = 0;
  int _orbitalCount = 0;
  bool _chainSpark = false;
  bool _infernalRounds = false;
  bool _frostPulse = false;
  bool _bossActive = false;
  bool _awaitingArenaCenter = false;
  bool _assetsPrecached = false;
  bool _usingGameplaySystemUi = false;

  int _metaCoins = 180;
  int _bestSeconds = 0;
  int _lifetimeKills = 0;
  int _runsPlayed = 0;
  Set<SurvivorCharacterId> _unlockedCharacters = {};
  List<SurvivorUpgradeDef> _pendingUpgradeChoices = [];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _loadMetaProgress();
    _configureSystemUi();
    _ticker.start();
    unawaited(_audio.startMusic());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_assetsPrecached) return;
    _assetsPrecached = true;

    for (final map in survivorMaps) {
      _safePrecacheImage(map.backgroundAsset);
    }
    for (final character in survivorCharacters) {
      _safePrecacheImage(character.spriteAsset);
    }
    for (final enemy in survivorEnemies) {
      _safePrecacheImage(enemy.spriteAsset);
    }
    for (final power in survivorPowerCores) {
      _safePrecacheImage(power.spriteAsset);
    }
    _safePrecacheImage('assets/game/sprites/pickup_xp.png');
    _safePrecacheImage('assets/game/sprites/pickup_coin.png');
    _safePrecacheImage('assets/game/sprites/turret_node.png');
  }

  @override
  void dispose() {
    _ticker.dispose();
    unawaited(_audio.dispose());
    _restoreSystemUi();
    super.dispose();
  }

  Future<void> _configureSystemUi() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<void> _restoreSystemUi() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  Future<void> _setGameplaySystemUi(bool gameplay) async {
    if (_usingGameplaySystemUi == gameplay) return;
    _usingGameplaySystemUi = gameplay;
    await SystemChrome.setEnabledSystemUIMode(
      gameplay ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  Offset get _viewportCenter =>
      Offset(_arenaSize.width / 2, _arenaSize.height / 2);

  Offset get _cameraOffset {
    if (_arenaSize == Size.zero) return Offset.zero;
    return _playerPosition - _viewportCenter;
  }

  Rect get _worldViewport {
    if (_arenaSize == Size.zero) return Rect.zero;
    return _cameraOffset & _arenaSize;
  }

  Rect _worldViewportWithMargin(double margin) {
    final viewport = _worldViewport;
    return Rect.fromLTWH(
      viewport.left - margin,
      viewport.top - margin,
      viewport.width + (margin * 2),
      viewport.height + (margin * 2),
    );
  }

  Offset _worldToScreen(Offset worldPosition) => worldPosition - _cameraOffset;

  Offset _screenToWorld(Offset screenPosition) =>
      screenPosition + _cameraOffset;

  bool _isWorldVisible(Offset worldPosition, {double margin = 0}) {
    if (_arenaSize == Size.zero) return false;
    return _worldViewportWithMargin(margin).contains(worldPosition);
  }

  double _worldCullDistance({double multiplier = 2.0, double minimum = 1200}) {
    return max<double>(
      minimum,
      max(_arenaSize.width, _arenaSize.height) * multiplier,
    );
  }

  bool _isFarFromPlayer(
    Offset worldPosition, {
    double multiplier = 2.0,
    double minimum = 1200,
  }) {
    final limit = _worldCullDistance(multiplier: multiplier, minimum: minimum);
    return (worldPosition - _playerPosition).distance > limit;
  }

  void _safePrecacheImage(String assetPath) {
    unawaited(
      precacheImage(AssetImage(assetPath), context).catchError((Object _) {}),
    );
  }

  Future<void> _loadMetaProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final unlockedIds = prefs.getStringList(_unlockedCharactersKey) ?? [];
    final unlocked = unlockedIds
        .map(
          (id) => SurvivorCharacterId.values.firstWhere(
            (value) => value.name == id,
            orElse: () => SurvivorCharacterId.gunslinger,
          ),
        )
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
    final rawDelta = min<double>(
      0.033,
      max<double>(0.0, (elapsed - _lastElapsed).inMicroseconds / 1000000),
    );

    if (_phase != _RunPhase.playing) {
      _briefingFrameAccumulator += rawDelta;
      if (_phase == _RunPhase.briefing && _briefingFrameAccumulator >= 1 / 24) {
        _briefingFrameAccumulator = 0;
        if (mounted) {
          setState(() {
            _briefingPulse = elapsed.inMilliseconds / 1000;
          });
        }
      }
      _lastElapsed = elapsed;
      _frameAccumulator = 0;
      return;
    }

    _lastElapsed = elapsed;
    if (rawDelta <= 0 || _arenaSize == Size.zero) return;

    _frameAccumulator += rawDelta;
    final targetStep = PerformanceService.instance.highRefreshEnabled.value
        ? (1 / 120)
        : (1 / 60);
    if (_frameAccumulator < targetStep) return;
    final deltaSeconds = min<double>(0.033, _frameAccumulator);
    _frameAccumulator = 0;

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
    _moveSoundAccumulator = 0;
    _guardPulseAccumulator = 0;
    _frameAccumulator = 0;
    _coinMultiplier = 1;
    _incomingDamageMultiplier = 1;
    _extraProjectiles = 0;
    _pierceBonus = 0;
    _orbitalCount = 0;
    _chainSpark = false;
    _infernalRounds = false;
    _frostPulse = false;
    _bossActive = false;
    _pendingUpgradeChoices = [];
    _upgradeStacks.clear();
    _powerCoreStacks.clear();
    _powerCoreTier.clear();
    _powerCoreTimers.clear();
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

    switch (_selectedCharacter.id) {
      case SurvivorCharacterId.gunslinger:
        _critChance = 0.14;
        break;
      case SurvivorCharacterId.warlock:
        _baseDamage += 4;
        break;
      case SurvivorCharacterId.engineer:
        _chainSpark = true;
        break;
      case SurvivorCharacterId.berserker:
        _lifeSteal = 0.06;
        _maxHp += 18;
        _currentHp = _maxHp;
        break;
    }

    _playerPosition = Offset.zero;
    _awaitingArenaCenter = false;

    _runsPlayed += 1;
    unawaited(_audio.resumeMusic());
    _persistMetaProgress();
    if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  void _updateGameplay(double dt) {
    _elapsedTime += dt;
    _displaySeconds = _elapsedTime.floor();
    _wave = 1 + (_displaySeconds ~/ 25);
    _contactGrace = max<double>(0.0, _contactGrace - dt);
    _dashCooldown = max<double>(0.0, _dashCooldown - dt);
    _abilityCooldown = max<double>(0.0, _abilityCooldown - dt);
    _dashInvulnerable = max<double>(0.0, _dashInvulnerable - dt);
    _berserkTime = max<double>(0.0, _berserkTime - dt);

    _updatePowerCores(dt);
    _movePlayer(dt);
    _spawnEnemies(dt);
    _spawnBossMilestones();
    _autoFire(dt);
    _updateEnemies(dt);
    _updateOrbitals();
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
    if (_arenaSize == Size.zero) return;

    final hasInput = _moveInput.distanceSquared > 0.001;
    if (hasInput) {
      _lastMoveVector = _moveInput;
      _moveSoundAccumulator += dt;
      if (_moveSoundAccumulator >= 0.24) {
        _moveSoundAccumulator = 0;
        unawaited(_audio.playMove());
      }
    } else {
      _moveSoundAccumulator = 0;
    }

    final speedMultiplier = (_berserkTime > 0 ? 1.16 : 1) * _fluxMoveBonus;
    final velocity =
        _moveInput *
        (_baseMoveSpeed * _moveSpeedMultiplier * speedMultiplier * dt);
    _playerPosition += velocity;
  }

  void _spawnEnemies(double dt) {
    if (_enemies.length >= _maxConcurrentEnemies) {
      _spawnAccumulator = 0;
      return;
    }
    final intensity = 1 + (_displaySeconds / 34);
    final interval = _selectedMode.id == SurvivorModeId.bossRush
        ? max(0.20, 0.58 - (intensity * 0.02))
        : max(0.24, 0.86 - (intensity * 0.03));

    _spawnAccumulator += dt;
    while (_spawnAccumulator >= interval) {
      _spawnAccumulator -= interval;
      final packSize = min(4 + (_wave ~/ 3), 10);
      final totalToSpawn = _selectedMode.id == SurvivorModeId.bossRush
          ? max(2, packSize ~/ 2)
          : packSize;
      for (var i = 0; i < totalToSpawn; i++) {
        if (_enemies.length >= _maxConcurrentEnemies) break;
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
      survivorEnemies.firstWhere(
        (enemy) => enemy.id == SurvivorEnemyId.crawler,
      ),
      survivorEnemies.firstWhere(
        (enemy) => enemy.id == SurvivorEnemyId.striker,
      ),
      if (_displaySeconds >= 25)
        survivorEnemies.firstWhere(
          (enemy) => enemy.id == SurvivorEnemyId.brute,
        ),
      if (_displaySeconds >= 45)
        survivorEnemies.firstWhere(
          (enemy) => enemy.id == SurvivorEnemyId.spitter,
        ),
      if (_displaySeconds >= 70)
        survivorEnemies.firstWhere(
          (enemy) => enemy.id == SurvivorEnemyId.splitter,
        ),
      if (_displaySeconds >= 105)
        survivorEnemies.firstWhere(
          (enemy) => enemy.id == SurvivorEnemyId.phantom,
        ),
      if (_displaySeconds >= 135)
        survivorEnemies.firstWhere(
          (enemy) => enemy.id == SurvivorEnemyId.leaper,
        ),
      if (_displaySeconds >= 165)
        survivorEnemies.firstWhere(
          (enemy) => enemy.id == SurvivorEnemyId.warden,
        ),
    ];

    final totalWeight = available.fold<double>(
      0,
      (sum, enemy) => sum + enemy.spawnWeight,
    );
    var roll = _random.nextDouble() * totalWeight;
    for (final enemy in available) {
      roll -= enemy.spawnWeight;
      if (roll <= 0) return enemy;
    }
    return available.last;
  }

  Offset _spawnPositionAroundArena() {
    final viewport = _worldViewportWithMargin(_spawnMargin);
    final side = _random.nextInt(4);
    switch (side) {
      case 0:
        return Offset(
          viewport.left,
          viewport.top + (_random.nextDouble() * viewport.height),
        );
      case 1:
        return Offset(
          viewport.right,
          viewport.top + (_random.nextDouble() * viewport.height),
        );
      case 2:
        return Offset(
          viewport.left + (_random.nextDouble() * viewport.width),
          viewport.top,
        );
      default:
        return Offset(
          viewport.left + (_random.nextDouble() * viewport.width),
          viewport.bottom,
        );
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
      if (_displaySeconds >= milestone &&
          !_bossMilestonesTriggered.contains(milestone)) {
        _bossMilestonesTriggered.add(milestone);
        final boss = survivorEnemies.firstWhere(
          (enemy) => enemy.id == SurvivorEnemyId.boss,
        );
        _spawnEnemy(forceDef: boss, elite: true);
        _floatingTexts.add(
          _FloatingText(
            position: _screenToWorld(
              Offset(
                _arenaSize.width / 2,
                max<double>(78, _arenaSize.height * 0.14),
              ),
            ),
            label: milestone == bossMilestones.last
                ? 'JEFE FINAL'
                : 'MINI JEFE',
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
    final fireCooldown =
        _baseFireCooldown /
        _fireRateMultiplier /
        (_berserkTime > 0 ? 1.22 : 1) /
        _fluxFireBonus;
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
    final direction = targetPosition - _playerPosition;
    if (direction.distanceSquared == 0) return;

    final angle = atan2(direction.dy, direction.dx);
    final projectileCount = _baseProjectileCount + _extraProjectiles;
    final spread = _baseSpread + ((projectileCount - 1) * 0.04);
    final damageMultiplier = _damageMultiplier * _damageCoreBonus;
    final fusedDamageCore = _isPowerCoreActive(
      SurvivorPowerCoreId.damage,
      minTier: 2,
    );

    for (var index = 0; index < projectileCount; index++) {
      final offset = projectileCount == 1
          ? 0.0
          : (index - ((projectileCount - 1) / 2)) * spread;
      final projectileAngle = angle + offset;
      final speed =
          _baseProjectileSpeed *
          (_selectedCharacter.id == SurvivorCharacterId.warlock ? 0.86 : 1);
      final velocity =
          Offset(cos(projectileAngle), sin(projectileAngle)) * speed;
      final crit = _random.nextDouble() < _critChance;
      _playerProjectiles.add(
        _Projectile(
          position: _playerPosition,
          velocity: velocity,
          radius: _selectedCharacter.id == SurvivorCharacterId.warlock ? 9 : 6,
          damage: _baseDamage * damageMultiplier * (crit ? 1.9 : 1),
          ttl: _selectedCharacter.id == SurvivorCharacterId.berserker
              ? 0.65
              : 1.15,
          color: _selectedCharacter.primaryColor,
          fromPlayer: true,
          pierce: _pierceBonus + (fusedDamageCore ? 1 : 0),
          crit: crit,
          burn: _infernalRounds || fusedDamageCore,
          freeze: false,
        ),
      );
    }

    unawaited(_audio.playShoot());
  }

  void _updateEnemies(double dt) {
    for (final enemy in _enemies) {
      enemy.shootCooldown = max<double>(0.0, enemy.shootCooldown - dt);
      enemy.burnTime = max<double>(0.0, enemy.burnTime - dt);
      enemy.freezeTime = max<double>(0.0, enemy.freezeTime - dt);
      enemy.teleportCooldown = max<double>(0.0, enemy.teleportCooldown - dt);

      if (enemy.burnTime > 0) {
        enemy.health -= 10 * dt;
      }

      final toPlayer = _playerPosition - enemy.position;
      final distance = toPlayer.distance;
      if (distance > 0.001) {
        var speed =
            enemy.def.speed *
            (enemy.elite ? 1.12 : 1) *
            (1 + (_displaySeconds / 320));
        if (enemy.freezeTime > 0) {
          speed *= 0.36;
        }

        if (enemy.def.teleports &&
            enemy.teleportCooldown <= 0 &&
            distance < 180) {
          enemy.position =
              _playerPosition +
              Offset(
                cos(_random.nextDouble() * pi * 2) *
                    (120 + _random.nextDouble() * 50),
                sin(_random.nextDouble() * pi * 2) *
                    (120 + _random.nextDouble() * 50),
              );
          enemy.teleportCooldown = 4.5;
        }

        if (enemy.def.ranged && !enemy.def.isBoss && distance < 220) {
          enemy.position -= (toPlayer / distance) * speed * 0.28 * dt;
          if (enemy.def.id == SurvivorEnemyId.warden) {
            enemy.position -= (toPlayer / distance) * speed * 0.18 * dt;
          }
          if (enemy.shootCooldown <= 0) {
            if (enemy.def.id == SurvivorEnemyId.warden) {
              enemy.shootCooldown = 2.2;
              for (final spread in const [-0.24, 0.0, 0.24]) {
                _spawnEnemyProjectile(
                  enemy,
                  target: _playerPosition,
                  spread: spread,
                );
              }
            } else {
              enemy.shootCooldown = 1.7;
              _spawnEnemyProjectile(
                enemy,
                target: _playerPosition,
                spread: 0.10,
              );
            }
          }
        } else if (enemy.def.id == SurvivorEnemyId.leaper) {
          enemy.position += (toPlayer / distance) * speed * dt;
          if (distance < 180 && enemy.teleportCooldown <= 0) {
            enemy.position += (toPlayer / max(distance, 1)) * 84;
            enemy.teleportCooldown = 2.8;
            _floatingTexts.add(
              _FloatingText(
                position: enemy.position,
                label: 'SALTO',
                color: enemy.def.color,
                ttl: 0.55,
                size: 12,
              ),
            );
          }
        } else if (enemy.def.isBoss) {
          final orbitAngle = atan2(toPlayer.dy, toPlayer.dx) + pi / 2;
          final orbitTarget =
              _playerPosition + Offset(cos(orbitAngle), sin(orbitAngle)) * 180;
          final bossDirection = orbitTarget - enemy.position;
          if (bossDirection.distance > 1) {
            enemy.position +=
                bossDirection / bossDirection.distance * speed * 0.55 * dt;
          }

          if (enemy.shootCooldown <= 0) {
            enemy.shootCooldown = 1.25;
            for (var i = -2; i <= 2; i++) {
              _spawnEnemyProjectile(
                enemy,
                target: _playerPosition,
                spread: i * 0.12,
              );
            }
          }
        } else {
          enemy.position += (toPlayer / distance) * speed * dt;
        }
      }

      final collisionDistance = enemy.def.radius + _playerHitboxRadius;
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
      if (enemy.health > 0) {
        if (!enemy.def.isBoss &&
            _isFarFromPlayer(enemy.position, multiplier: 2.15, minimum: 1450)) {
          return true;
        }
        return false;
      }
      _handleEnemyDefeat(enemy);
      return true;
    });
  }

  void _updateOrbitals() {
    if (_orbitalCount <= 0 || _enemies.isEmpty) return;

    final orbitDamage =
        (8 + (_orbitalCount * 2)) * _damageMultiplier * _damageCoreBonus;
    for (final blade in _orbitalPositions()) {
      for (final enemy in _enemies) {
        final hitDistance = enemy.def.radius + _orbitalHitRadius;
        if ((enemy.position - blade).distance <= hitDistance) {
          enemy.health -= orbitDamage * 0.06;
          if (_isPowerCoreActive(SurvivorPowerCoreId.guard, minTier: 2)) {
            enemy.freezeTime = max(enemy.freezeTime, 0.14);
          }
        }
      }
    }
  }

  List<Offset> _orbitalPositions() {
    if (_orbitalCount <= 0) return const <Offset>[];
    final positions = <Offset>[];
    final radius =
        _orbitalDistance + (_orbitalCount - 2).clamp(0, 8).toDouble() * 2;
    for (var index = 0; index < _orbitalCount; index++) {
      final angle = (_elapsedTime * 2.8) + ((pi * 2 / _orbitalCount) * index);
      positions.add(
        Offset(
          _playerPosition.dx + cos(angle) * radius,
          _playerPosition.dy + sin(angle) * radius,
        ),
      );
    }
    return positions;
  }

  void _spawnEnemyProjectile(
    _Enemy enemy, {
    required Offset target,
    double spread = 0,
  }) {
    final direction = target - enemy.position;
    if (direction.distanceSquared == 0) return;
    final angle = atan2(direction.dy, direction.dx) + spread;
    _enemyProjectiles.add(
      _Projectile(
        position: enemy.position,
        velocity:
            Offset(cos(angle), sin(angle)) * (enemy.def.isBoss ? 260 : 220),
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

  void _updateProjectiles(
    List<_Projectile> projectiles,
    double dt, {
    required bool fromPlayer,
  }) {
    final toRemove = <_Projectile>{};
    for (final projectile in projectiles) {
      projectile.position += projectile.velocity * dt;
      projectile.ttl -= dt;
      if (projectile.ttl <= 0 ||
          !_isWorldVisible(
            projectile.position,
            margin: _projectileCullMargin,
          )) {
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
              _triggerChainSpark(
                from: enemy,
                baseDamage: projectile.damage * 0.45,
              );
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
          (projectile.position - _playerPosition).distance <=
              projectile.radius + _projectileHitboxRadius) {
        _applyDamage(projectile.damage);
        if (projectile.burn) {
          _floatingTexts.add(
            _FloatingText(
              position: _playerPosition,
              label: 'Burn',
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
              damage: _baseDamage * 0.75 * _damageMultiplier * _damageCoreBonus,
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
            (enemy.position - pulse.position).distance <=
                pulse.radius + enemy.def.radius) {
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
      final attractionRadius = orb.isPowerCore
          ? _magnetRadius + 36
          : _magnetRadius;
      if (distance < attractionRadius) {
        orb.position +=
            (toPlayer / max(distance, 1)) *
            min(260, 110 + attractionRadius) *
            dt;
      }
      if (distance < 18) {
        collected.add(orb);
        switch (orb.kind) {
          case _PickupKind.coin:
            final gained = max<int>(1, (orb.amount * _coinMultiplier).round());
            _runCoins += gained;
            _metaCoins += gained;
            unawaited(_audio.playPickup());
            break;
          case _PickupKind.experience:
            _gainExperience(orb.amount);
            unawaited(_audio.playPickup());
            break;
          case _PickupKind.powerCore:
            _collectPowerCore(orb.powerCoreId!);
            break;
        }
      }
    }
    _pickups.removeWhere((orb) {
      if (collected.contains(orb)) return true;
      if (orb.isPowerCore) {
        return _isFarFromPlayer(orb.position, multiplier: 3.0, minimum: 1900);
      }
      return _isFarFromPlayer(orb.position, multiplier: 2.45, minimum: 1600);
    });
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
      case SurvivorUpgradeId.salvageLink:
        _coinMultiplier *= 1.35;
        _magnetRadius += 26;
        break;
      case SurvivorUpgradeId.kineticPlating:
        _incomingDamageMultiplier *= 0.88;
        _maxHp += 12;
        _currentHp = min(_maxHp, _currentHp + 10);
        break;
    }
    _phase = _RunPhase.playing;
  }

  SurvivorPowerCoreDef _powerCoreDef(SurvivorPowerCoreId id) {
    return survivorPowerCores.firstWhere((item) => item.id == id);
  }

  int _powerCoreStack(SurvivorPowerCoreId id) => _powerCoreStacks[id] ?? 0;
  int _powerCoreTierValue(SurvivorPowerCoreId id) => _powerCoreTier[id] ?? 0;
  double _powerCoreTimeLeft(SurvivorPowerCoreId id) =>
      _powerCoreTimers[id] ?? 0;

  bool _isPowerCoreActive(SurvivorPowerCoreId id, {int minTier = 1}) {
    return _powerCoreTierValue(id) >= minTier && _powerCoreTimeLeft(id) > 0;
  }

  double get _damageCoreBonus {
    if (_isPowerCoreActive(SurvivorPowerCoreId.damage, minTier: 2)) return 1.70;
    if (_isPowerCoreActive(SurvivorPowerCoreId.damage)) return 1.28;
    return 1;
  }

  double get _fluxMoveBonus {
    if (_isPowerCoreActive(SurvivorPowerCoreId.flux, minTier: 2)) return 1.40;
    if (_isPowerCoreActive(SurvivorPowerCoreId.flux)) return 1.18;
    return 1;
  }

  double get _fluxFireBonus {
    if (_isPowerCoreActive(SurvivorPowerCoreId.flux, minTier: 2)) return 1.32;
    if (_isPowerCoreActive(SurvivorPowerCoreId.flux)) return 1.14;
    return 1;
  }

  double get _guardDamageReduction {
    if (_isPowerCoreActive(SurvivorPowerCoreId.guard, minTier: 2)) return 0.52;
    if (_isPowerCoreActive(SurvivorPowerCoreId.guard)) return 0.76;
    return 1;
  }

  void _updatePowerCores(double dt) {
    for (final core in SurvivorPowerCoreId.values) {
      final timeLeft = _powerCoreTimeLeft(core);
      if (timeLeft <= 0) continue;

      final nextTime = max<double>(0.0, timeLeft - dt);
      if (nextTime == 0) {
        _powerCoreTier.remove(core);
        _powerCoreTimers.remove(core);
        _powerCoreStacks.remove(core);
        _floatingTexts.add(
          _FloatingText(
            position: _playerPosition + const Offset(0, -42),
            label: '${_powerCoreDef(core).name} off',
            color: Colors.white70,
            ttl: 0.7,
            size: 13,
          ),
        );
      } else {
        _powerCoreTimers[core] = nextTime;
      }
    }

    if (_isPowerCoreActive(SurvivorPowerCoreId.guard, minTier: 2)) {
      _guardPulseAccumulator += dt;
      if (_guardPulseAccumulator >= 1.85) {
        _guardPulseAccumulator = 0;
        _pulses.add(
          _ExplosionPulse(
            position: _playerPosition,
            radius: 38,
            ttl: 0.22,
            expansionRate: 180,
            color: _powerCoreDef(SurvivorPowerCoreId.guard).color,
            damage: 18 * _damageMultiplier * _damageCoreBonus,
            freeze: false,
          ),
        );
      }
    } else {
      _guardPulseAccumulator = 0;
    }
  }

  void _collectPowerCore(SurvivorPowerCoreId id) {
    final def = _powerCoreDef(id);
    final nextStack = _powerCoreStack(id) + 1;
    if (nextStack >= 3) {
      _powerCoreStacks[id] = 0;
      _powerCoreTier[id] = 2;
      _powerCoreTimers[id] = def.fusedDurationSeconds;
      _floatingTexts.add(
        _FloatingText(
          position: _playerPosition + const Offset(0, -54),
          label: def.fusedName,
          color: def.color,
          ttl: 1.0,
          size: 18,
        ),
      );
      HapticFeedback.mediumImpact();
      unawaited(_audio.playPowerup());
      return;
    }

    _powerCoreStacks[id] = nextStack;
    _powerCoreTier[id] = 1;
    _powerCoreTimers[id] = def.durationSeconds;
    _floatingTexts.add(
      _FloatingText(
        position: _playerPosition + const Offset(0, -48),
        label: '${def.name} $nextStack/3',
        color: def.color,
        ttl: 0.9,
        size: 15,
      ),
    );
    unawaited(_audio.playPickup());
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
        kind: _PickupKind.experience,
      ),
    );

    if (_random.nextDouble() < 0.34 || enemy.def.isBoss) {
      _pickups.add(
        _PickupOrb(
          position: enemy.position + const Offset(10, -8),
          amount: enemy.def.isBoss ? 12 : 4,
          color: const Color(0xFFFFD166),
          kind: _PickupKind.coin,
        ),
      );
    }

    if (_random.nextDouble() < (enemy.def.isBoss ? 1 : 0.12)) {
      final powerCore =
          survivorPowerCores[_random.nextInt(survivorPowerCores.length)];
      _pickups.add(
        _PickupOrb(
          position: enemy.position + const Offset(-14, 6),
          amount: 0,
          color: powerCore.color,
          kind: _PickupKind.powerCore,
          powerCoreId: powerCore.id,
        ),
      );
    }

    if (enemy.def.splitsOnDeath) {
      for (var i = 0; i < 2; i++) {
        final child = survivorEnemies.firstWhere(
          (item) => item.id == SurvivorEnemyId.crawler,
        );
        _enemies.add(
          _Enemy(
            def: child,
            position:
                enemy.position + Offset(i == 0 ? -12 : 12, i == 0 ? 8 : -8),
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

    final appliedDamage =
        amount * _guardDamageReduction * _incomingDamageMultiplier;
    _currentHp -= appliedDamage;
    _floatingTexts.add(
      _FloatingText(
        position: _playerPosition,
        label: '-${appliedDamage.round()}',
        color: Colors.redAccent,
        ttl: 0.7,
        size: 16,
      ),
    );
    HapticFeedback.lightImpact();
    unawaited(_audio.playHurt());
  }

  void _activateDash() {
    if (_phase != _RunPhase.playing || _dashCooldown > 0) return;

    final direction = _moveInput.distanceSquared > 0.01
        ? _moveInput
        : _lastMoveVector;
    final normalized = direction / max(direction.distance, 1);
    _playerPosition += normalized * 140;

    final fluxReduction =
        _isPowerCoreActive(SurvivorPowerCoreId.flux, minTier: 2) ? 0.78 : 1.0;
    _dashCooldown =
        max(
          1.4,
          3.2 - (_upgradeStacks[SurvivorUpgradeId.phaseDash] ?? 0) * 0.45,
        ) *
        fluxReduction;
    _dashInvulnerable =
        0.28 + ((_upgradeStacks[SurvivorUpgradeId.phaseDash] ?? 0) * 0.05);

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
    unawaited(_audio.playDash());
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
              damage: _baseDamage * 1.3 * _damageMultiplier * _damageCoreBonus,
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
            damage: 84 * _damageMultiplier * _damageCoreBonus,
            freeze: _frostPulse,
          ),
        );
        _abilityCooldown = 16;
        break;
      case SurvivorCharacterId.engineer:
        _turrets.add(
          _TurretNode(position: _playerPosition, ttl: 15, shotCooldown: 0),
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
            damage: 68 * _damageMultiplier * _damageCoreBonus,
            freeze: false,
          ),
        );
        _abilityCooldown = 15;
        break;
    }

    HapticFeedback.heavyImpact();
    unawaited(_audio.playPowerup());
  }

  void _togglePause() {
    if (_phase == _RunPhase.playing) {
      setState(() => _phase = _RunPhase.paused);
      unawaited(_audio.pauseMusic());
      return;
    }
    if (_phase == _RunPhase.paused) {
      setState(() => _phase = _RunPhase.playing);
      unawaited(_audio.resumeMusic());
    }
  }

  void _finishRun({required bool victory}) {
    _phase = victory ? _RunPhase.victory : _RunPhase.gameOver;
    _bestSeconds = max(_bestSeconds, _displaySeconds);
    _metaCoins += max(18, (_displaySeconds ~/ 6) + (_kills ~/ 3));
    _persistMetaProgress();
    if (!victory) {
      unawaited(_audio.playDeath());
    }
  }

  void _syncArenaSize(Size size) {
    if (_arenaSize == size) return;
    _arenaSize = size;

    if (_awaitingArenaCenter) {
      _playerPosition = Offset.zero;
      _awaitingArenaCenter = false;
    }
  }

  String _formatClock() {
    final total = _selectedMode.id == SurvivorModeId.endless
        ? _displaySeconds
        : max(0, _selectedMode.durationSeconds - _displaySeconds);
    final minutes = total ~/ 60;
    final seconds = total % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  int get _maxConcurrentEnemies {
    final smallestSide = min(_arenaSize.width, _arenaSize.height);
    if (smallestSide <= 430) return 26;
    if (smallestSide <= 700) return 34;
    return 46;
  }

  int get _maxRenderedEnemies {
    final smallestSide = min(_arenaSize.width, _arenaSize.height);
    if (smallestSide <= 430) return 18;
    if (smallestSide <= 700) return 24;
    return 32;
  }

  List<_Enemy> get _renderedEnemies {
    final visible =
        _enemies
            .where(
              (enemy) => _isWorldVisible(enemy.position, margin: _renderMargin),
            )
            .toList()
          ..sort(
            (a, b) => (a.position - _playerPosition).distanceSquared.compareTo(
              (b.position - _playerPosition).distanceSquared,
            ),
          );
    if (visible.length <= _maxRenderedEnemies) return visible;
    return visible.take(_maxRenderedEnemies).toList();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_setGameplaySystemUi(_phase != _RunPhase.briefing));
    });
    return Scaffold(
      backgroundColor: Colors.black,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        child: _phase == _RunPhase.briefing
            ? _buildBriefing()
            : _buildGameplaySurface(),
      ),
    );
  }

  Widget _buildBriefing() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mediaPadding = MediaQuery.paddingOf(context);
        final isPortrait = constraints.maxHeight >= constraints.maxWidth;
        final useDesktopShell =
            constraints.maxWidth >= 1360 && constraints.maxHeight >= 820;
        final useSplitLayout =
            useDesktopShell ||
            (!isPortrait &&
                constraints.maxWidth >= 980 &&
                constraints.maxHeight >= 560);
        final baseHorizontalPadding = constraints.maxWidth < 820 ? 14.0 : 20.0;
        final leftPadding = baseHorizontalPadding + mediaPadding.left;
        final rightPadding = baseHorizontalPadding + mediaPadding.right;
        final titleSize = constraints.maxWidth < 820 ? 28.0 : 36.0;
        final characterPanelHeight = useSplitLayout
            ? (isPortrait ? 400.0 : 250.0)
            : constraints.maxWidth < 560
            ? 360.0
            : constraints.maxWidth < 920
            ? 340.0
            : 360.0;
        final mapModePanelHeight = useSplitLayout
            ? (isPortrait ? 560.0 : 300.0)
            : constraints.maxWidth < 560
            ? 520.0
            : constraints.maxWidth < 920
            ? 500.0
            : 500.0;
        final desktopPanelsHeight = max<double>(
          660.0,
          constraints.maxHeight - 170.0,
        );

        final header = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Abyss Survivor',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: titleSize,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Roguelite de accion con controles tactiles, fusion de power-ups, jefes y progresion optimizada para movil.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: constraints.maxWidth < 820 ? 12.5 : 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            _buildMetaStrip(),
          ],
        );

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
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: 40 + (sin(_briefingPulse * 0.9) * 18),
                left: -40 + (cos(_briefingPulse * 0.7) * 24),
                child: IgnorePointer(
                  child: Container(
                    width: 190,
                    height: 190,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _selectedMap.accentColor.withValues(alpha: 0.30),
                          _selectedMap.accentColor.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 60 + (cos(_briefingPulse * 0.8) * 20),
                right: -30 + (sin(_briefingPulse * 0.55) * 22),
                child: IgnorePointer(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          _selectedMap.fogColor.withValues(alpha: 0.18),
                          _selectedMap.fogColor.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: 0.18,
                  child: Image.asset(
                    _selectedMap.backgroundAsset,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.none,
                    errorBuilder: (context, error, stackTrace) {
                      return ColoredBox(color: _selectedMap.backgroundBottom);
                    },
                  ),
                ),
              ),
              SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  leftPadding,
                  mediaPadding.top + 18,
                  rightPadding,
                  mediaPadding.bottom + 18,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        constraints.maxHeight - mediaPadding.vertical - 36,
                  ),
                  child: useSplitLayout
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            header,
                            const SizedBox(height: 18),
                            SizedBox(
                              height: useDesktopShell
                                  ? desktopPanelsHeight
                                  : max<double>(
                                      520.0,
                                      constraints.maxHeight - 180.0,
                                    ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: useDesktopShell ? 11 : 10,
                                    child: Column(
                                      children: [
                                        SizedBox(
                                          height: characterPanelHeight,
                                          child: _buildCharacterPanel(
                                            compact: !useDesktopShell,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Expanded(
                                          child: _buildMapAndModePanel(
                                            compact: true,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 18),
                                  Expanded(
                                    flex: useDesktopShell ? 7 : 8,
                                    child: _buildStartPanel(
                                      compact: !useDesktopShell,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            header,
                            const SizedBox(height: 18),
                            SizedBox(
                              height: characterPanelHeight,
                              child: _buildCharacterPanel(compact: true),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: mapModePanelHeight,
                              child: _buildMapAndModePanel(compact: true),
                            ),
                            const SizedBox(height: 16),
                            _buildStartPanel(compact: true),
                          ],
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetaStrip() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _MenuPill(
          icon: Icons.savings_rounded,
          label: 'Monedas',
          value: '$_metaCoins',
        ),
        _MenuPill(
          icon: Icons.timer_outlined,
          label: 'Mejor tiempo',
          value: '${_bestSeconds}s',
        ),
        _MenuPill(
          icon: Icons.close_rounded,
          label: 'Bajas',
          value: '$_lifetimeKills',
        ),
        _MenuPill(
          icon: Icons.rocket_launch_rounded,
          label: 'Partidas',
          value: '$_runsPlayed',
        ),
      ],
    );
  }

  Widget _buildCharacterPanel({bool compact = false}) {
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 18),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _PanelTitle(
            title: 'Operadores',
            subtitle:
                'Cada operador cambia el arma inicial, la pasiva y la habilidad activa.',
          ),
          const SizedBox(height: 14),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isVeryNarrow = constraints.maxWidth < 360;
                final maxExtent = compact
                    ? constraints.maxWidth > 920
                          ? 280.0
                          : constraints.maxWidth > 680
                          ? 320.0
                          : 420.0
                    : constraints.maxWidth > 960
                    ? 300.0
                    : constraints.maxWidth > 720
                    ? 340.0
                    : 420.0;
                return GridView.builder(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: maxExtent,
                    mainAxisExtent: isVeryNarrow
                        ? 112
                        : compact
                        ? 108
                        : 116,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  physics: const BouncingScrollPhysics(),
                  itemCount: survivorCharacters.length,
                  itemBuilder: (context, index) {
                    final character = survivorCharacters[index];
                    final unlocked = _unlockedCharacters.contains(character.id);
                    final selected = _selectedCharacter.id == character.id;
                    return _CharacterCard(
                      character: character,
                      unlocked: unlocked,
                      selected: selected,
                      onTap: () => _unlockCharacter(character),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapAndModePanel({bool compact = false}) {
    return Column(
      children: [
        Expanded(
          child: Container(
            padding: EdgeInsets.all(compact ? 16 : 18),
            decoration: _panelDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _PanelTitle(
                  title: 'Mapas',
                  subtitle:
                      'Cada arena tiene identidad propia y mejor lectura visual del combate.',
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
                    separatorBuilder: (context, index) =>
                        SizedBox(height: compact ? 10 : 12),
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
            padding: EdgeInsets.all(compact ? 16 : 18),
            decoration: _panelDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _PanelTitle(
                  title: 'Modos',
                  subtitle:
                      'Elige entre supervivencia, infinito o rush de jefes.',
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
                    separatorBuilder: (context, index) =>
                        SizedBox(height: compact ? 8 : 10),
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

  Widget _buildStartPanel({bool compact = false}) {
    final character = _selectedCharacter;
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = compact || constraints.maxWidth < 540;
        final panelPadding = narrow ? 18.0 : 22.0;
        final spriteSize = narrow ? 72.0 : 92.0;
        final titleSize = narrow ? 22.0 : 26.0;
        final showExtendedSections = !compact || constraints.maxHeight > 560;

        return Container(
          padding: EdgeInsets.all(panelPadding),
          decoration: _panelDecoration(accent: _selectedMap.accentColor),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (narrow)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PreviewSprite(
                        assetPath: character.spriteAsset,
                        width: spriteSize,
                        height: spriteSize,
                        tint: character.primaryColor,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        character.name,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: titleSize,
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
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              character.name,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: titleSize,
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
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      _PreviewSprite(
                        assetPath: character.spriteAsset,
                        width: spriteSize,
                        height: spriteSize,
                        tint: character.primaryColor,
                      ),
                    ],
                  ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: narrow
                        ? 1.9
                        : compact
                        ? 2.5
                        : 2.1,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          _selectedMap.backgroundAsset,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.none,
                          errorBuilder: (context, error, stackTrace) {
                            return DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    _selectedMap.backgroundTop,
                                    _selectedMap.backgroundBottom,
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.76),
                                Colors.black.withValues(alpha: 0.16),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: Text(
                              '${_selectedMap.name} | ${_selectedMode.title}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: narrow ? 14 : 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _InfoLine(label: 'Arma', value: character.weaponName),
                _InfoLine(label: 'Pasiva', value: character.passiveName),
                _InfoLine(label: 'Habilidad', value: character.abilityName),
                _InfoLine(label: 'Modo', value: _selectedMode.title),
                _InfoLine(label: 'Mapa', value: _selectedMap.name),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatChip(
                      label: 'HP',
                      value: character.baseHp.round().toString(),
                    ),
                    _StatChip(
                      label: 'Mov.',
                      value: character.baseMoveSpeed.round().toString(),
                    ),
                    _StatChip(
                      label: 'Daño',
                      value: character.baseDamage.round().toString(),
                    ),
                    _StatChip(
                      label: 'Cadencia',
                      value:
                          '${(1 / character.baseFireCooldown).toStringAsFixed(1)}/s',
                    ),
                  ],
                ),
                if (showExtendedSections) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: EdgeInsets.all(narrow ? 12 : 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nucleos de poder',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildPowerCoreLegend(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: EdgeInsets.all(narrow ? 12 : 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      'Controles: movimiento a la izquierda, dash y habilidad a la derecha, auto-disparo inteligente y HUD optimizado para combate movil.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.76),
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  Text(
                    'Reune 3 nucleos iguales para fusionarlos en un buff temporal mas fuerte.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _startRun,
                    style: FilledButton.styleFrom(
                      backgroundColor: _selectedMap.accentColor,
                      foregroundColor: Colors.black,
                      padding: EdgeInsets.symmetric(vertical: narrow ? 16 : 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(
                      narrow ? 'Entrar' : 'Iniciar partida',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPowerCoreLegend() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final targetWidth = availableWidth < 420
            ? availableWidth
            : availableWidth < 760
            ? (availableWidth - 10) / 2
            : 184.0;
        final cardWidth = targetWidth.clamp(148.0, 220.0).toDouble();

        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: survivorPowerCores.map((core) {
            return SizedBox(
              width: cardWidth,
              child: _PowerCoreCard(core: core),
            );
          }).toList(),
        );
      },
    );
  }

  BoxDecoration _panelDecoration({Color? accent}) {
    return BoxDecoration(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(
        color: (accent ?? Colors.white).withValues(
          alpha: accent == null ? 0.10 : 0.24,
        ),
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

        final mediaPadding = MediaQuery.paddingOf(context);
        final cameraOffset = _cameraOffset;
        final isPortrait = constraints.maxHeight > constraints.maxWidth;
        final compactHud =
            isPortrait ||
            constraints.maxWidth < 920 ||
            constraints.maxHeight < 540;
        final landscapeCompact = !isPortrait && compactHud;
        final ultraCompact =
            constraints.maxWidth < 430 || constraints.maxHeight < 430;
        final baseHorizontalInset = ultraCompact ? 10.0 : 18.0;
        final leftInset = baseHorizontalInset + mediaPadding.left;
        final rightInset = baseHorizontalInset + mediaPadding.right;
        final topInset = mediaPadding.top + (ultraCompact ? 8.0 : 12.0);
        final bottomInset = max<double>(18.0, mediaPadding.bottom + 12.0);
        final joystickSize = ultraCompact
            ? 78.0
            : compactHud
            ? (isPortrait ? 88.0 : 96.0)
            : 120.0;
        final dashSize = ultraCompact
            ? 48.0
            : compactHud
            ? 54.0
            : 62.0;
        final abilitySize = ultraCompact
            ? 60.0
            : compactHud
            ? 70.0
            : 82.0;
        final hudWidth = isPortrait
            ? constraints.maxWidth - leftInset - rightInset
            : min<double>(
                constraints.maxWidth * 0.66,
                landscapeCompact ? 520.0 : 620.0,
              );
        final backgroundParallax = Offset(
          (-cameraOffset.dx * 0.05).clamp(-28.0, 28.0).toDouble(),
          (-cameraOffset.dy * 0.05).clamp(-28.0, 28.0).toDouble(),
        );

        return Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Transform.translate(
                      offset: backgroundParallax,
                      child: OverflowBox(
                        maxWidth: constraints.maxWidth * 1.16,
                        maxHeight: constraints.maxHeight * 1.16,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                _selectedMap.backgroundTop,
                                _selectedMap.backgroundBottom,
                                Color.lerp(
                                      _selectedMap.backgroundBottom,
                                      Colors.black,
                                      0.35,
                                    ) ??
                                    _selectedMap.backgroundBottom,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    CustomPaint(
                      painter: _ArenaPainter(
                        map: _selectedMap,
                        elapsed: _elapsedTime,
                        enemies: _enemies,
                        pulses: _pulses,
                        cameraOffset: cameraOffset,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: RepaintBoundary(
                child: Stack(
                  children: [
                    for (final orb in _pickups)
                      if (_isWorldVisible(orb.position, margin: _renderMargin))
                        Positioned(
                          left: _worldToScreen(orb.position).dx - 12,
                          top: _worldToScreen(orb.position).dy - 12,
                          child: _PickupOrbView(orb: orb),
                        ),
                    for (final turret in _turrets)
                      if (_isWorldVisible(
                        turret.position,
                        margin: _renderMargin,
                      ))
                        Positioned(
                          left: _worldToScreen(turret.position).dx - 15,
                          top: _worldToScreen(turret.position).dy - 15,
                          child: const _TurretView(),
                        ),
                    for (final projectile in _playerProjectiles)
                      if (_isWorldVisible(
                        projectile.position,
                        margin: _renderMargin,
                      ))
                        Positioned(
                          left:
                              _worldToScreen(projectile.position).dx -
                              projectile.radius,
                          top:
                              _worldToScreen(projectile.position).dy -
                              projectile.radius,
                          child: _ProjectileView(projectile: projectile),
                        ),
                    for (final projectile in _enemyProjectiles)
                      if (_isWorldVisible(
                        projectile.position,
                        margin: _renderMargin,
                      ))
                        Positioned(
                          left:
                              _worldToScreen(projectile.position).dx -
                              projectile.radius,
                          top:
                              _worldToScreen(projectile.position).dy -
                              projectile.radius,
                          child: _ProjectileView(projectile: projectile),
                        ),
                    for (final enemy in _renderedEnemies)
                      if (_isWorldVisible(
                        enemy.position,
                        margin: enemy.def.radius + _renderMargin,
                      ))
                        Positioned(
                          left:
                              _worldToScreen(enemy.position).dx -
                              enemy.def.radius,
                          top:
                              _worldToScreen(enemy.position).dy -
                              enemy.def.radius -
                              12,
                          child: _EnemyView(enemy: enemy),
                        ),
                    for (final bladePosition in _orbitalPositions())
                      if (_isWorldVisible(bladePosition, margin: _renderMargin))
                        Positioned(
                          left: _worldToScreen(bladePosition).dx - 8,
                          top: _worldToScreen(bladePosition).dy - 8,
                          child: _OrbitalBlade(
                            color: _selectedCharacter.secondaryColor,
                          ),
                        ),
                    Positioned(
                      left:
                          _worldToScreen(_playerPosition).dx -
                          _playerVisualRadius,
                      top:
                          _worldToScreen(_playerPosition).dy -
                          _playerVisualRadius,
                      child: _PlayerView(
                        character: _selectedCharacter,
                        dashInvulnerable: _dashInvulnerable,
                        berserkTime: _berserkTime,
                      ),
                    ),
                    for (final text in _floatingTexts)
                      if (_isWorldVisible(text.position, margin: _renderMargin))
                        Positioned(
                          left: _worldToScreen(text.position).dx - 36,
                          top: _worldToScreen(text.position).dy - 18,
                          child: Opacity(
                            opacity: text.ttl.clamp(0.0, 1.0).toDouble(),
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
            ),
            Positioned(
              top: topInset,
              left: leftInset,
              child: SizedBox(
                width: hudWidth,
                child: _buildHud(
                  compact: compactHud,
                  portrait: isPortrait,
                  landscapeCompact: landscapeCompact,
                ),
              ),
            ),
            Positioned.fill(
              child: Row(
                children: [
                  Expanded(
                    child: _TouchMoveZone(
                      diameter: joystickSize,
                      bottomInset: bottomInset,
                      leftInset: leftInset,
                      onChanged: (value) => setState(() => _moveInput = value),
                    ),
                  ),
                  const Expanded(child: IgnorePointer()),
                ],
              ),
            ),
            Positioned(
              bottom: bottomInset,
              right: rightInset,
              child: Flex(
                direction: isPortrait ? Axis.vertical : Axis.horizontal,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _ActionCooldownButton(
                    icon: Icons.blur_on_rounded,
                    label: 'Impulso',
                    accent: const Color(0xFF80DEEA),
                    ready: _dashCooldown <= 0,
                    progress: _dashCooldown <= 0
                        ? 1
                        : 1 - min<double>(1, _dashCooldown / 3.2),
                    diameter: dashSize,
                    onTap: _activateDash,
                  ),
                  SizedBox(
                    width: isPortrait ? 0 : 16,
                    height: isPortrait ? 12 : 0,
                  ),
                  _ActionCooldownButton(
                    icon: Icons.auto_awesome_rounded,
                    label: _selectedCharacter.abilityName,
                    accent: _selectedCharacter.primaryColor,
                    ready: _abilityCooldown <= 0,
                    progress: _abilityCooldown <= 0
                        ? 1
                        : 1 - min<double>(1, _abilityCooldown / 18),
                    diameter: abilitySize,
                    onTap: _activateAbility,
                  ),
                ],
              ),
            ),
            if (_phase == _RunPhase.paused) _buildPauseOverlay(),
            if (_phase == _RunPhase.levelUp) _buildLevelUpOverlay(),
            if (_phase == _RunPhase.gameOver || _phase == _RunPhase.victory)
              _buildSummaryOverlay(),
          ],
        );
      },
    );
  }

  Widget _buildHud({
    required bool compact,
    required bool portrait,
    required bool landscapeCompact,
  }) {
    final hudPanelColor = Colors.black.withValues(alpha: 0.34);
    final hudBorderColor = Colors.white.withValues(alpha: 0.08);

    final statusButtons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () async {
            await _audio.toggleMute();
            if (mounted) {
              setState(() {});
            }
          },
          icon: Icon(
            _audio.isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            color: Colors.white70,
            size: compact ? 20 : 22,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        const SizedBox(width: 10),
        IconButton(
          onPressed: _togglePause,
          icon: Icon(
            Icons.pause_circle_filled_rounded,
            color: Colors.white,
            size: compact ? 24 : 28,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
      ],
    );

    final meterPanel = Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: hudPanelColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hudBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          compact
              ? Column(
                  children: [
                    _MeterBar(
                      label: 'HP',
                      value: _currentHp / max(_maxHp, 1),
                      fillColor: const Color(0xFFFF6B6B),
                      trailing: '${_currentHp.round()}/${_maxHp.round()}',
                      compact: true,
                    ),
                    const SizedBox(height: 8),
                    _MeterBar(
                      label: 'XP',
                      value: _experience / max(_experienceToNext, 1),
                      fillColor: const Color(0xFF64B5F6),
                      trailing: 'Nv. $_level',
                      compact: true,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: _MeterBar(
                        label: 'HP',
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
                        trailing: 'Nv. $_level',
                      ),
                    ),
                  ],
                ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _HudBadge(
                icon: Icons.flash_on_rounded,
                label: 'Oleada',
                value: '$_wave',
                compact: compact,
              ),
              _HudBadge(
                icon: Icons.auto_graph_rounded,
                label: 'Puntaje',
                value: '$_score',
                compact: compact,
              ),
              _HudBadge(
                icon: Icons.savings_rounded,
                label: 'Monedas',
                value: '$_runCoins',
                compact: compact,
              ),
              _HudBadge(
                icon: Icons.upgrade_rounded,
                label: 'Build',
                value: '${_upgradeStacks.length}',
                compact: compact,
              ),
            ],
          ),
          if (SurvivorPowerCoreId.values.any(
            (core) => _powerCoreStack(core) > 0 || _isPowerCoreActive(core),
          )) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: SurvivorPowerCoreId.values
                  .where(
                    (core) =>
                        _powerCoreStack(core) > 0 || _isPowerCoreActive(core),
                  )
                  .map(
                    (core) => _ActivePowerCoreBadge(
                      core: _powerCoreDef(core),
                      stack: _powerCoreStack(core),
                      tier: _powerCoreTierValue(core),
                      secondsLeft: _powerCoreTimeLeft(core),
                      compact: compact,
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );

    final sidePanel = Container(
      padding: EdgeInsets.fromLTRB(
        compact ? 12 : 16,
        compact ? 10 : 12,
        12,
        compact ? 10 : 12,
      ),
      decoration: BoxDecoration(
        color: hudPanelColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hudBorderColor),
      ),
      child: portrait
          ? Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatClock(),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                        ),
                      ),
                      Text(
                        _selectedMode.id == SurvivorModeId.endless
                            ? 'Infinito'
                            : 'Cuenta atras',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _selectedCharacter.weaponName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _selectedCharacter.secondaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                statusButtons,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                statusButtons,
                const SizedBox(height: 6),
                Text(
                  _formatClock(),
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: landscapeCompact ? 22 : 28,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  _selectedMode.id == SurvivorModeId.endless
                      ? 'Infinito'
                      : 'Cuenta atras',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.72)),
                ),
                const SizedBox(height: 8),
                Text(
                  _selectedCharacter.weaponName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _selectedCharacter.secondaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
    );

    if (portrait) {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: hudPanelColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: hudBorderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MeterBar(
              label: 'HP',
              value: _currentHp / max(_maxHp, 1),
              fillColor: const Color(0xFFFF6B6B),
              trailing: '${_currentHp.round()}/${_maxHp.round()}',
              compact: true,
            ),
            const SizedBox(height: 6),
            _MeterBar(
              label: 'XP',
              value: _experience / max(_experienceToNext, 1),
              fillColor: const Color(0xFF64B5F6),
              trailing: 'Nv. $_level',
              compact: true,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _HudBadge(
                  icon: Icons.flash_on_rounded,
                  label: 'Oleada',
                  value: '$_wave',
                  compact: true,
                ),
                _HudBadge(
                  icon: Icons.auto_graph_rounded,
                  label: 'Puntaje',
                  value: '$_score',
                  compact: true,
                ),
                _HudBadge(
                  icon: Icons.savings_rounded,
                  label: 'Monedas',
                  value: '$_runCoins',
                  compact: true,
                ),
                _HudBadge(
                  icon: Icons.upgrade_rounded,
                  label: 'Build',
                  value: '${_upgradeStacks.length}',
                  compact: true,
                ),
              ],
            ),
            if (SurvivorPowerCoreId.values.any(
              (core) => _powerCoreStack(core) > 0 || _isPowerCoreActive(core),
            )) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: SurvivorPowerCoreId.values
                    .where(
                      (core) =>
                          _powerCoreStack(core) > 0 || _isPowerCoreActive(core),
                    )
                    .map(
                      (core) => _ActivePowerCoreBadge(
                        core: _powerCoreDef(core),
                        stack: _powerCoreStack(core),
                        tier: _powerCoreTierValue(core),
                        secondsLeft: _powerCoreTimeLeft(core),
                        compact: true,
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatClock(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        _selectedMode.id == SurvivorModeId.endless
                            ? 'Infinito'
                            : 'Cuenta atras',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _selectedCharacter.weaponName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _selectedCharacter.secondaryColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                statusButtons,
              ],
            ),
          ],
        ),
      );
    }

    if (landscapeCompact) {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: hudPanelColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: hudBorderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _MeterBar(
                        label: 'HP',
                        value: _currentHp / max(_maxHp, 1),
                        fillColor: const Color(0xFFFF6B6B),
                        trailing: '${_currentHp.round()}/${_maxHp.round()}',
                        compact: true,
                      ),
                      const SizedBox(height: 6),
                      _MeterBar(
                        label: 'XP',
                        value: _experience / max(_experienceToNext, 1),
                        fillColor: const Color(0xFF64B5F6),
                        trailing: 'Nv. $_level',
                        compact: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 148),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      statusButtons,
                      const SizedBox(height: 2),
                      Text(
                        _formatClock(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        _selectedMode.id == SurvivorModeId.endless
                            ? 'Infinito'
                            : 'Cuenta atras',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _selectedCharacter.weaponName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _selectedCharacter.secondaryColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _HudBadge(
                  icon: Icons.flash_on_rounded,
                  label: 'Oleada',
                  value: '$_wave',
                  compact: true,
                ),
                _HudBadge(
                  icon: Icons.auto_graph_rounded,
                  label: 'Puntaje',
                  value: '$_score',
                  compact: true,
                ),
                _HudBadge(
                  icon: Icons.savings_rounded,
                  label: 'Monedas',
                  value: '$_runCoins',
                  compact: true,
                ),
                _HudBadge(
                  icon: Icons.upgrade_rounded,
                  label: 'Build',
                  value: '${_upgradeStacks.length}',
                  compact: true,
                ),
              ],
            ),
            if (SurvivorPowerCoreId.values.any(
              (core) => _powerCoreStack(core) > 0 || _isPowerCoreActive(core),
            )) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: SurvivorPowerCoreId.values
                    .where(
                      (core) =>
                          _powerCoreStack(core) > 0 || _isPowerCoreActive(core),
                    )
                    .map(
                      (core) => _ActivePowerCoreBadge(
                        core: _powerCoreDef(core),
                        stack: _powerCoreStack(core),
                        tier: _powerCoreTierValue(core),
                        secondsLeft: _powerCoreTimeLeft(core),
                        compact: true,
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      );
    }

    return Row(
      children: [
        Expanded(flex: 8, child: meterPanel),
        const SizedBox(width: 14),
        Expanded(flex: 3, child: sidePanel),
      ],
    );
  }

  Widget _buildPauseOverlay() {
    return _FullscreenOverlay(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1327),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Tactical pause',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Review your build, breathe, then dive back into the run.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  SizedBox(
                    width: 180,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Exit'),
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: FilledButton(
                      onPressed: _togglePause,
                      child: const Text('Continuar'),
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

  Widget _buildLevelUpOverlay() {
    return _FullscreenOverlay(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1327),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Level up',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose a build upgrade.',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.78)),
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, constraints) {
                  final useColumn = constraints.maxWidth < 720;
                  final availableWidth = constraints.maxWidth;
                  final children = _pendingUpgradeChoices
                      .map(
                        (upgrade) => SizedBox(
                          width: useColumn
                              ? double.infinity
                              : (availableWidth - 24) / 3,
                          child: _UpgradeCard(
                            upgrade: upgrade,
                            onTap: () => setState(() => _applyUpgrade(upgrade)),
                          ),
                        ),
                      )
                      .toList();

                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: children,
                  );
                },
              ),
            ],
          ),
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
            border: Border.all(
              color: _selectedCharacter.primaryColor.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                victory ? 'Victoria' : 'Fin de partida',
                style: TextStyle(
                  color: victory ? const Color(0xFFB2FF59) : Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                victory
                    ? 'You cleared the objective and locked in a real survivor build.'
                    : 'The run ended, but the meta layer keeps growing.',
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
                  _MenuPill(
                    icon: Icons.timer_outlined,
                    label: 'Time',
                    value: '${_displaySeconds}s',
                  ),
                  _MenuPill(
                    icon: Icons.close_rounded,
                    label: 'Bajas',
                    value: '$_kills',
                  ),
                  _MenuPill(
                    icon: Icons.savings_rounded,
                    label: 'Run coins',
                    value: '$_runCoins',
                  ),
                  _MenuPill(
                    icon: Icons.upgrade_rounded,
                    label: 'Build',
                    value: '${_upgradeStacks.length}',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: 180,
                    child: OutlinedButton(
                      onPressed: () {
                        _ticker.stop();
                        setState(() => _phase = _RunPhase.briefing);
                        unawaited(_audio.resumeMusic());
                      },
                      child: const Text('Back to menu'),
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: FilledButton(
                      onPressed: () {
                        setState(() {
                          _phase = _RunPhase.briefing;
                        });
                        _startRun();
                      },
                      child: const Text('Jugar de nuevo'),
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
    required this.kind,
    this.powerCoreId,
  });

  Offset position;
  final double amount;
  final Color color;
  final _PickupKind kind;
  final SurvivorPowerCoreId? powerCoreId;

  bool get isCoin => kind == _PickupKind.coin;
  bool get isPowerCore => kind == _PickupKind.powerCore;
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
    final compact = MediaQuery.sizeOf(context).width < 420;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 14,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: compact ? 14 : 16),
          SizedBox(width: compact ? 6 : 8),
          Text(
            '$label: $value',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: compact ? 12 : 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 420;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: compact ? 16 : 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          maxLines: compact ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.68),
            fontSize: compact ? 11 : 12,
          ),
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final compactCard = constraints.maxWidth < 230;
        final spriteSize = compactCard ? 40.0 : 48.0;
        final costChip = Container(
          margin: EdgeInsets.only(
            left: compactCard ? 0 : 8,
            top: compactCard ? 10 : 0,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '${character.unlockCost}c',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        );

        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            padding: EdgeInsets.all(compactCard ? 12 : 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [
                  character.primaryColor.withValues(
                    alpha: selected ? 0.92 : 0.46,
                  ),
                  character.secondaryColor.withValues(
                    alpha: selected ? 0.88 : 0.28,
                  ),
                ],
              ),
              border: Border.all(
                color: selected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.08),
                width: selected ? 2 : 1,
              ),
            ),
            child: compactCard
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _PreviewSprite(
                            assetPath: character.spriteAsset,
                            width: spriteSize,
                            height: spriteSize,
                            tint: character.primaryColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  character.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  unlocked
                                      ? character.weaponName
                                      : 'Toca para desbloquear',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (!unlocked)
                        Align(
                          alignment: Alignment.centerRight,
                          child: costChip,
                        ),
                    ],
                  )
                : Row(
                    children: [
                      _PreviewSprite(
                        assetPath: character.spriteAsset,
                        width: spriteSize,
                        height: spriteSize,
                        tint: character.primaryColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              character.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              unlocked
                                  ? character.weaponName
                                  : 'Toca para desbloquear',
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
                      if (!unlocked) costChip,
                    ],
                  ),
          ),
        );
      },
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 280;
        final imageSize = compact ? 46.0 : 54.0;

        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            padding: EdgeInsets.all(compact ? 10 : 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                colors: [map.backgroundTop, map.backgroundBottom],
              ),
              border: Border.all(
                color: selected
                    ? map.accentColor
                    : Colors.white.withValues(alpha: 0.08),
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    map.backgroundAsset,
                    width: imageSize,
                    height: imageSize,
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.none,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: imageSize,
                        height: imageSize,
                        color: map.backgroundBottom,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.terrain_rounded,
                          color: map.accentColor,
                          size: compact ? 20 : 24,
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(width: compact ? 10 : 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        map.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: compact ? 13 : 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        map.description,
                        maxLines: compact ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: compact ? 11 : 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 260;
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            padding: EdgeInsets.all(compact ? 12 : 14),
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primaryBlue.withValues(alpha: 0.28)
                  : Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? AppColors.primaryBlue
                    : Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mode.title,
                  maxLines: compact ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: compact ? 13 : 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  mode.subtitle,
                  maxLines: compact ? 3 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: compact ? 11 : 12,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PowerCoreCard extends StatelessWidget {
  const _PowerCoreCard({required this.core});

  final SurvivorPowerCoreDef core;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: core.color.withValues(alpha: 0.34)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _PreviewSprite(
                assetPath: core.spriteAsset,
                width: 34,
                height: 34,
                tint: core.color,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  core.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${core.description} ${core.durationSeconds.round()}s',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: 11,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Fusion x3: ${core.fusedName} ${core.fusedDurationSeconds.round()}s',
            style: TextStyle(
              color: core.color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 420;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: compact ? 78 : 92,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.66),
                fontSize: compact ? 11 : 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: compact ? 13 : 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 420;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 7 : 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: compact ? 11 : 12,
        ),
      ),
    );
  }
}

class _ArenaPainter extends CustomPainter {
  const _ArenaPainter({
    required this.map,
    required this.elapsed,
    required this.enemies,
    required this.pulses,
    required this.cameraOffset,
  });

  final SurvivorMapDef map;
  final double elapsed;
  final List<_Enemy> enemies;
  final List<_ExplosionPulse> pulses;
  final Offset cameraOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final viewport = cameraOffset & size;

    _paintBaseGlow(canvas, size);
    _paintWorldGrid(canvas, size);
    _paintMapDecorations(canvas, size, viewport);
    _paintAmbientParticles(canvas, size, viewport);

    final dangerPaint = Paint()..color = Colors.black.withValues(alpha: 0.18);
    for (final enemy in enemies.where((item) => item.def.isBoss)) {
      final screenPosition = enemy.position - cameraOffset;
      if (!_isVisible(screenPosition, size, enemy.def.radius + 46)) continue;
      canvas.drawCircle(screenPosition, enemy.def.radius + 38, dangerPaint);
    }

    for (final pulse in pulses) {
      final screenPosition = pulse.position - cameraOffset;
      if (!_isVisible(screenPosition, size, pulse.radius + 32)) continue;
      final pulsePaint = Paint()
        ..color = pulse.color.withValues(
          alpha: max<double>(0.0, pulse.ttl * 0.8),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(screenPosition, pulse.radius, pulsePaint);
    }

    final vignette = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.transparent,
          Colors.black.withValues(alpha: 0.22),
          Colors.black.withValues(alpha: 0.54),
        ],
        stops: const [0.45, 0.82, 1],
      ).createShader(rect);
    canvas.drawRect(rect, vignette);
  }

  void _paintBaseGlow(Canvas canvas, Size size) {
    final fogPaint = Paint()..color = map.fogColor.withValues(alpha: 0.08);
    final accentPaint = Paint()
      ..color = map.accentColor.withValues(alpha: 0.06);

    final glowA = Offset(
      size.width * 0.22 - ((cameraOffset.dx * 0.12) % 90),
      size.height * 0.24 - ((cameraOffset.dy * 0.08) % 70),
    );
    final glowB = Offset(
      size.width * 0.78 + ((cameraOffset.dx * 0.09) % 80),
      size.height * 0.72 + ((cameraOffset.dy * 0.12) % 80),
    );
    final glowC = Offset(
      size.width * 0.48 - ((cameraOffset.dx * 0.05) % 120),
      size.height * 0.46 + ((cameraOffset.dy * 0.06) % 90),
    );

    canvas.drawCircle(glowA, 130 + (sin(elapsed) * 16), fogPaint);
    canvas.drawCircle(glowB, 190 + (cos(elapsed * 0.8) * 20), fogPaint);
    canvas.drawCircle(glowC, 120 + (sin(elapsed * 0.55) * 14), accentPaint);
  }

  void _paintWorldGrid(Canvas canvas, Size size) {
    const spacing = 42.0;
    final minorGrid = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    final majorGrid = Paint()
      ..color = map.accentColor.withValues(alpha: 0.08)
      ..strokeWidth = 1.2;

    final startX = -(cameraOffset.dx % spacing);
    final startY = -(cameraOffset.dy % spacing);
    var xIndex = 0;
    for (var x = startX; x <= size.width + spacing; x += spacing) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        xIndex % 5 == 0 ? majorGrid : minorGrid,
      );
      xIndex += 1;
    }
    var yIndex = 0;
    for (var y = startY; y <= size.height + spacing; y += spacing) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        yIndex % 5 == 0 ? majorGrid : minorGrid,
      );
      yIndex += 1;
    }
  }

  void _paintAmbientParticles(Canvas canvas, Size size, Rect viewport) {
    return;
  }

  void _paintMapDecorations(Canvas canvas, Size size, Rect viewport) {
    const cellSize = 180.0;
    final minX = (viewport.left / cellSize).floor() - 1;
    final maxX = (viewport.right / cellSize).ceil() + 1;
    final minY = (viewport.top / cellSize).floor() - 1;
    final maxY = (viewport.bottom / cellSize).ceil() + 1;

    for (var cellX = minX; cellX <= maxX; cellX++) {
      for (var cellY = minY; cellY <= maxY; cellY++) {
        final density = _noise01(cellX, cellY, 5);
        if (density < 0.32) continue;

        final world = Offset(
          (cellX * cellSize) +
              (cellSize * (0.18 + (_noise01(cellX, cellY, 7) * 0.64))),
          (cellY * cellSize) +
              (cellSize * (0.16 + (_noise01(cellX, cellY, 11) * 0.66))),
        );
        final screen = world - cameraOffset;
        if (!_isVisible(screen, size, 110)) continue;

        switch (map.id) {
          case 'ruins-neon':
            _paintNeonRuinDecoration(canvas, screen, cellX, cellY, density);
            break;
          case 'forest-cursed':
            _paintForestDecoration(canvas, screen, cellX, cellY, density);
            break;
          case 'lab-fracture':
            _paintLabDecoration(canvas, screen, cellX, cellY, density);
            break;
        }
      }
    }
  }

  void _paintNeonRuinDecoration(
    Canvas canvas,
    Offset center,
    int cellX,
    int cellY,
    double density,
  ) {
    final slabWidth = 34 + (_noise01(cellX, cellY, 31) * 34);
    final slabHeight = 14 + (_noise01(cellX, cellY, 37) * 20);
    final angle = -0.42 + (_noise01(cellX, cellY, 41) * 0.84);
    final puddleRadius = 18 + (_noise01(cellX, cellY, 43) * 24);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: slabWidth, height: slabHeight),
      const Radius.circular(6),
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawRRect(
      rect,
      Paint()..color = Colors.white.withValues(alpha: 0.05 + (density * 0.08)),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..color = map.accentColor.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.restore();

    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(18 - (density * 12), 20 + (density * 18)),
        width: puddleRadius * 2.2,
        height: puddleRadius * 1.35,
      ),
      Paint()..color = map.fogColor.withValues(alpha: 0.10),
    );

    final cablePaint = Paint()
      ..color = map.accentColor.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final path = Path()
      ..moveTo(center.dx - 36, center.dy + 26)
      ..quadraticBezierTo(
        center.dx - 8,
        center.dy + 8,
        center.dx + 34,
        center.dy + 18,
      );
    canvas.drawPath(path, cablePaint);
  }

  void _paintForestDecoration(
    Canvas canvas,
    Offset center,
    int cellX,
    int cellY,
    double density,
  ) {
    canvas.drawCircle(
      center + Offset(-4 + (density * 10), 12),
      16 + (_noise01(cellX, cellY, 47) * 22),
      Paint()..color = map.fogColor.withValues(alpha: 0.10 + (density * 0.05)),
    );

    final rootPaint = Paint()
      ..color = map.accentColor.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final root = Path()
      ..moveTo(center.dx - 28, center.dy + 16)
      ..quadraticBezierTo(
        center.dx - 2,
        center.dy - 18,
        center.dx + 26,
        center.dy + 10,
      )
      ..quadraticBezierTo(
        center.dx + 8,
        center.dy + 4,
        center.dx + 14,
        center.dy + 28,
      );
    canvas.drawPath(root, rootPaint);

    final sporePaint = Paint()..color = Colors.white.withValues(alpha: 0.20);
    for (var i = 0; i < 4; i++) {
      final offset = Offset(
        -18 + (_noise01(cellX + i, cellY, 53) * 36),
        -18 + (_noise01(cellX, cellY + i, 59) * 34),
      );
      canvas.drawCircle(center + offset, 1.8, sporePaint);
    }

    final stonePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.16 + (density * 0.12));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center + const Offset(14, 24),
          width: 24 + (_noise01(cellX, cellY, 73) * 28),
          height: 12 + (_noise01(cellX, cellY, 79) * 10),
        ),
        const Radius.circular(8),
      ),
      stonePaint,
    );
  }

  void _paintLabDecoration(
    Canvas canvas,
    Offset center,
    int cellX,
    int cellY,
    double density,
  ) {
    final frame = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: 32 + (_noise01(cellX, cellY, 61) * 28),
        height: 24 + (_noise01(cellX, cellY, 67) * 16),
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      frame,
      Paint()..color = Colors.white.withValues(alpha: 0.05 + (density * 0.06)),
    );
    canvas.drawRRect(
      frame,
      Paint()
        ..color = map.accentColor.withValues(alpha: 0.18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    canvas.drawCircle(
      center + const Offset(18, -14),
      10 + (_noise01(cellX, cellY, 71) * 8),
      Paint()
        ..color = map.fogColor.withValues(alpha: 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final sparkPaint = Paint()
      ..color = map.accentColor.withValues(alpha: 0.30)
      ..strokeWidth = 1.4;
    canvas.drawLine(
      center + const Offset(-20, -6),
      center + const Offset(-8, -18),
      sparkPaint,
    );
    canvas.drawLine(
      center + const Offset(-14, -2),
      center + const Offset(-4, -12),
      sparkPaint,
    );

    final columnPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.14 + (density * 0.10));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center + const Offset(-22, 18),
          width: 18 + (_noise01(cellX, cellY, 83) * 12),
          height: 36 + (_noise01(cellX, cellY, 89) * 26),
        ),
        const Radius.circular(7),
      ),
      columnPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ArenaPainter oldDelegate) {
    return oldDelegate.elapsed != elapsed ||
        oldDelegate.enemies.length != enemies.length ||
        oldDelegate.pulses.length != pulses.length ||
        oldDelegate.map.id != map.id ||
        oldDelegate.cameraOffset != cameraOffset;
  }

  bool _isVisible(Offset position, Size size, double margin) {
    return position.dx >= -margin &&
        position.dx <= size.width + margin &&
        position.dy >= -margin &&
        position.dy <= size.height + margin;
  }

  int _hash(int x, int y, int seed) {
    final value = (x * 73856093) ^ (y * 19349663) ^ (seed * 83492791);
    return value & 0x7fffffff;
  }

  double _noise01(int x, int y, int seed) {
    return (_hash(x, y, seed) % 10000) / 10000;
  }
}

class _PickupOrbView extends StatelessWidget {
  const _PickupOrbView({required this.orb});

  final _PickupOrb orb;

  @override
  Widget build(BuildContext context) {
    if (orb.isPowerCore && orb.powerCoreId != null) {
      final def = survivorPowerCores.firstWhere(
        (item) => item.id == orb.powerCoreId,
      );
      return _PreviewSprite(
        assetPath: def.spriteAsset,
        width: 24,
        height: 24,
        tint: def.color,
      );
    }

    return _PreviewSprite(
      assetPath: orb.isCoin
          ? 'assets/game/sprites/pickup_coin.png'
          : 'assets/game/sprites/pickup_xp.png',
      width: orb.isCoin ? 22 : 18,
      height: orb.isCoin ? 22 : 18,
      tint: orb.color,
    );
  }
}

class _ProjectileView extends StatelessWidget {
  const _ProjectileView({required this.projectile});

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
  const _EnemyView({required this.enemy});

  final _Enemy enemy;

  @override
  Widget build(BuildContext context) {
    final boss = enemy.def.isBoss;
    final spriteSize = enemy.def.radius * 2.2;
    return SizedBox(
      width: spriteSize,
      height: spriteSize + (boss ? 18 : 12),
      child: Column(
        children: [
          _PreviewSprite(
            assetPath: enemy.def.spriteAsset,
            width: spriteSize,
            height: spriteSize,
            tint: enemy.elite ? Colors.white : enemy.def.color,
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
  });

  final SurvivorCharacterDef character;
  final double dashInvulnerable;
  final double berserkTime;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: dashInvulnerable > 0 ? 40 : 34,
            height: dashInvulnerable > 0 ? 40 : 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: character.primaryColor.withValues(
                    alpha: berserkTime > 0 ? 0.45 : 0.24,
                  ),
                  blurRadius: berserkTime > 0 ? 20 : 12,
                ),
              ],
            ),
          ),
          _PreviewSprite(
            assetPath: character.spriteAsset,
            width: 34,
            height: 34,
            tint: character.primaryColor,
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
    return const _PreviewSprite(
      assetPath: 'assets/game/sprites/turret_node.png',
      width: 30,
      height: 30,
      tint: Color(0xFF7DF9FF),
    );
  }
}

class _OrbitalBlade extends StatelessWidget {
  const _OrbitalBlade({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.92),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.40), blurRadius: 10),
        ],
      ),
    );
  }
}

class _TouchMoveZone extends StatefulWidget {
  const _TouchMoveZone({
    required this.diameter,
    required this.bottomInset,
    required this.leftInset,
    required this.onChanged,
  });

  final double diameter;
  final double bottomInset;
  final double leftInset;
  final ValueChanged<Offset> onChanged;

  @override
  State<_TouchMoveZone> createState() => _TouchMoveZoneState();
}

class _TouchMoveZoneState extends State<_TouchMoveZone> {
  Offset? _origin;
  Offset _drag = Offset.zero;

  void _update(Offset localPosition) {
    final origin = _origin ?? localPosition;
    final raw = localPosition - origin;
    final maxRadius = widget.diameter / 2.4;
    final distance = raw.distance;
    final clamped = distance > maxRadius ? raw / distance * maxRadius : raw;
    setState(() {
      _origin ??= localPosition;
      _drag = clamped;
    });
    widget.onChanged(clamped / maxRadius);
  }

  @override
  Widget build(BuildContext context) {
    final indicatorCenter =
        (_origin ??
            Offset(
              widget.leftInset + (widget.diameter / 2),
              MediaQuery.sizeOf(context).height -
                  widget.bottomInset -
                  (widget.diameter / 2),
            )) +
        _drag;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: (details) {
        setState(() {
          _origin = details.localPosition;
          _drag = Offset.zero;
        });
        widget.onChanged(Offset.zero);
      },
      onPanUpdate: (details) => _update(details.localPosition),
      onPanEnd: (_) {
        setState(() {
          _origin = null;
          _drag = Offset.zero;
        });
        widget.onChanged(Offset.zero);
      },
      onPanCancel: () {
        setState(() {
          _origin = null;
          _drag = Offset.zero;
        });
        widget.onChanged(Offset.zero);
      },
      child: Stack(
        children: [
          if (_origin != null) ...[
            Positioned(
              left: _origin!.dx - (widget.diameter / 2),
              top: _origin!.dy - (widget.diameter / 2),
              child: IgnorePointer(
                child: Container(
                  width: widget.diameter,
                  height: widget.diameter,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.10),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: indicatorCenter.dx - (widget.diameter * 0.18),
              top: indicatorCenter.dy - (widget.diameter * 0.18),
              child: IgnorePointer(
                child: Container(
                  width: widget.diameter * 0.36,
                  height: widget.diameter * 0.36,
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
            ),
          ],
        ],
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
    required this.diameter,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final bool ready;
  final double progress;
  final double diameter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final compact = diameter < 70;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: SizedBox(
            width: diameter,
            height: diameter,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress.clamp(0.0, 1.0).toDouble(),
                  strokeWidth: diameter > 76
                      ? 7
                      : compact
                      ? 5
                      : 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
                Center(
                  child: Container(
                    width: diameter - 18,
                    height: diameter - 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ready
                          ? accent.withValues(alpha: 0.18)
                          : Colors.black.withValues(alpha: 0.28),
                    ),
                    child: Icon(
                      icon,
                      color: ready ? Colors.white : Colors.white54,
                      size: diameter > 76
                          ? 32
                          : compact
                          ? 20
                          : 24,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: diameter + 22,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
            ),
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
    this.compact = false,
  });

  final String label;
  final double value;
  final Color fillColor;
  final String trailing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: compact ? 11 : 12,
              ),
            ),
            const Spacer(),
            Text(
              trailing,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: compact ? 11 : 12,
              ),
            ),
          ],
        ),
        SizedBox(height: compact ? 5 : 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0).toDouble(),
            minHeight: compact ? 8 : 10,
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
    this.compact = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final autoCompact = MediaQuery.sizeOf(context).width < 420;
    final useCompact = compact || autoCompact;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: useCompact ? 8 : 10,
        vertical: useCompact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: useCompact ? 12 : 14, color: Colors.white70),
          SizedBox(width: useCompact ? 5 : 6),
          Text(
            '$label: $value',
            style: TextStyle(
              color: Colors.white,
              fontSize: useCompact ? 11 : 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivePowerCoreBadge extends StatelessWidget {
  const _ActivePowerCoreBadge({
    required this.core,
    required this.stack,
    required this.tier,
    required this.secondsLeft,
    this.compact = false,
  });

  final SurvivorPowerCoreDef core;
  final int stack;
  final int tier;
  final double secondsLeft;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final activeLabel = tier >= 2 ? core.fusedName : core.name;
    final autoCompact = MediaQuery.sizeOf(context).width < 420;
    final useCompact = compact || autoCompact;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: useCompact ? 8 : 10,
        vertical: useCompact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: core.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: core.color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PreviewSprite(
            assetPath: core.spriteAsset,
            width: useCompact ? 16 : 18,
            height: useCompact ? 16 : 18,
            tint: core.color,
          ),
          SizedBox(width: useCompact ? 5 : 6),
          Text(
            '$activeLabel ${secondsLeft.ceil()}s ${stack > 0 ? '($stack/3)' : ''}',
            style: TextStyle(
              color: Colors.white,
              fontSize: useCompact ? 10 : 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpgradeCard extends StatelessWidget {
  const _UpgradeCard({required this.upgrade, required this.onTap});

  final SurvivorUpgradeDef upgrade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 260;
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            padding: EdgeInsets.all(compact ? 16 : 18),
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
                      width: compact ? 40 : 44,
                      height: compact ? 40 : 44,
                      decoration: BoxDecoration(
                        color: upgrade.color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        upgrade.icon,
                        color: Colors.white,
                        size: compact ? 20 : 24,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      upgrade.rarityLabel,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.76),
                        fontSize: compact ? 11 : 12,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 14 : 18),
                Text(
                  upgrade.name,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: compact ? 16 : 18,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  upgrade.description,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    height: 1.4,
                    fontSize: compact ? 12 : 13,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FullscreenOverlay extends StatelessWidget {
  const _FullscreenOverlay({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = size.width < 420 ? 14.0 : 22.0;
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.68),
        child: SafeArea(
          minimum: EdgeInsets.all(padding),
          child: Center(child: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }
}

class _PreviewSprite extends StatelessWidget {
  const _PreviewSprite({
    required this.assetPath,
    required this.width,
    required this.height,
    this.tint,
  });

  final String assetPath;
  final double width;
  final double height;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    Widget image = Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.none,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.image_not_supported_outlined,
            color: tint ?? Colors.white54,
            size: min(width, height) * 0.52,
          ),
        );
      },
    );

    if (tint != null) {
      image = ColorFiltered(
        colorFilter: ColorFilter.mode(tint!, BlendMode.modulate),
        child: image,
      );
    }

    return SizedBox(width: width, height: height, child: image);
  }
}
