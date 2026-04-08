import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/index.dart';
import '../themes/app_colors.dart';
import '../widgets/index.dart';

class SecretGameScreen extends StatefulWidget {
  const SecretGameScreen({super.key});

  @override
  State<SecretGameScreen> createState() => _SecretGameScreenState();
}

class _SecretGameScreenState extends State<SecretGameScreen> {
  static const String _bestScoreKey = 'secret_game_best_score';
  static const String _happyBirdBestKey = 'happy_bird_best_score';
  static const String _jellySurvivorBestKey = 'jelly_survivor_best_score';

  final Random _random = Random();
  final List<_BugTarget> _targets = [];
  final List<_PipePair> _pipes = [];
  final List<_JellyEnemy> _jellyEnemies = [];
  final List<_DamagePopup> _damagePopups = [];

  Timer? _gameTimer;
  Timer? _spawnTimer;
  Timer? _birdLoopTimer;
  Timer? _pipeSpawnTimer;
  Timer? _survivalLoopTimer;
  Timer? _jellySpawnTimer;

  int _selectedMode = 0;

  int _timeLeft = 30;
  int _score = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _savedBestScore = 0;
  int _level = 1;
  int _targetsHit = 0;
  String _rewardLabel = 'Calentando motores';
  bool _isPlaying = false;

  double _birdY = 0.0;
  double _birdVelocity = 0.0;
  bool _birdAlive = false;
  int _birdScore = 0;
  int _birdBestScore = 0;
  int _birdLevel = 1;
  String _birdStatus = 'Toca la pantalla para mantener el vuelo.';
  double _birdCanvasWidth = 0;
  double _birdCanvasHeight = 0;

  double _survivorX = 0.0;
  double _survivorY = 0.0;
  int _survivalScore = 0;
  int _survivalBestScore = 0;
  int _survivalLevel = 1;
  int _survivalLives = 4;
  int _survivalSeconds = 0;
  String _survivalStatus = 'Arrastra para moverte y resiste la ola.';
  bool _survivalAlive = false;
  double _survivalWidth = 0;
  double _survivalHeight = 0;
  double _bladeAngle = 0;
  double _projectileAngle = 0;

  static const double _birdSize = 52;
  static const double _birdLeftFactor = 0.22;
  static const double _pipeWidthFactor = 0.18;
  static const double _collisionInset = 8;
  static const double _survivorSize = 30;
  static const double _orbitRadius = 64;
  static const int _survivalMaxLives = 4;

  @override
  void initState() {
    super.initState();
    _loadScores();
    if (AuthService.instance.isEasterEggUser) {
      _startBugGame();
    }
  }

  @override
  void dispose() {
    _gameTimer?.cancel();
    _spawnTimer?.cancel();
    _birdLoopTimer?.cancel();
    _pipeSpawnTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadScores() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _savedBestScore = preferences.getInt(_bestScoreKey) ?? 0;
      _birdBestScore = preferences.getInt(_happyBirdBestKey) ?? 0;
      _survivalBestScore = preferences.getInt(_jellySurvivorBestKey) ?? 0;
    });
  }

  Future<void> _persistScores() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_bestScoreKey, _savedBestScore);
    await preferences.setInt(_happyBirdBestKey, _birdBestScore);
    await preferences.setInt(_jellySurvivorBestKey, _survivalBestScore);
  }

  void _selectMode(int mode) {
    if (_selectedMode == mode) return;

    _stopAllGames();
    setState(() {
      _selectedMode = mode;
    });

    if (mode == 0) {
      _startBugGame();
    } else if (mode == 1) {
      _startBirdGame();
    } else {
      _startSurvivalGame();
    }
  }

  void _stopAllGames() {
    _gameTimer?.cancel();
    _spawnTimer?.cancel();
    _birdLoopTimer?.cancel();
    _pipeSpawnTimer?.cancel();
    _survivalLoopTimer?.cancel();
    _jellySpawnTimer?.cancel();
  }

  void _startBugGame() {
    _stopAllGames();

    setState(() {
      _targets.clear();
      _timeLeft = 30;
      _score = 0;
      _combo = 0;
      _bestCombo = 0;
      _level = 1;
      _targetsHit = 0;
      _rewardLabel = 'Calentando motores';
      _isPlaying = true;
    });

    _spawnTimer = Timer.periodic(_spawnInterval, (_) {
      if (!mounted || !_isPlaying || _selectedMode != 0) return;
      _spawnTarget();
    });

    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _selectedMode != 0) return;

      if (_timeLeft <= 1) {
        timer.cancel();
        _spawnTimer?.cancel();
        setState(() {
          _timeLeft = 0;
          _isPlaying = false;
          _targets.clear();
        });
        _persistScores();
        return;
      }

      setState(() {
        _timeLeft -= 1;
      });
    });
  }

  void _spawnTarget() {
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    final target = _BugTarget(
      id: id,
      leftFactor: _random.nextDouble(),
      topFactor: _random.nextDouble(),
      icon: _random.nextBool() ? Icons.bug_report_rounded : Icons.adb_rounded,
      color: [
        const Color(0xFFFF7A59),
        const Color(0xFFE44D8C),
        const Color(0xFF26C6DA),
        const Color(0xFFF59E42),
        const Color(0xFF7B68A6),
      ][_random.nextInt(5)],
    );

    setState(() {
      _targets.add(target);
    });

    Timer(_targetLifetime, () {
      if (!mounted || !_isPlaying || _selectedMode != 0) return;
      final targetExists = _targets.any((item) => item.id == id);
      if (!targetExists) return;

      _targets.removeWhere((item) => item.id == id);
      setState(() {
        _combo = 0;
        _rewardLabel = 'Combo perdido, recuperalo';
      });
    });
  }

  void _hitTarget(String id) {
    if (!_isPlaying || _selectedMode != 0) return;

    setState(() {
      _targets.removeWhere((item) => item.id == id);
      _combo += 1;
      _targetsHit += 1;
      if (_combo > _bestCombo) {
        _bestCombo = _combo;
      }
      _score += 10 + (_combo * 2);
      if (_score > _savedBestScore) {
        _savedBestScore = _score;
      }
      _level = 1 + (_score ~/ 120);
      _rewardLabel = _combo >= 10
          ? 'Modo leyenda activado'
          : _combo >= 6
              ? 'Combo salvaje'
              : _combo >= 3
                  ? 'Racha encendida'
                  : 'Buen ritmo';
    });

    if (_targetsHit % 12 == 0) {
      setState(() {
        _timeLeft += 3;
        _rewardLabel = '+3 segundos de bonus';
      });
    }

    _restartSpawnTimerIfNeeded();
  }

  Duration get _spawnInterval {
    final milliseconds = max(240, 650 - ((_level - 1) * 55));
    return Duration(milliseconds: milliseconds);
  }

  Duration get _targetLifetime {
    final milliseconds = max(520, 1200 - ((_level - 1) * 80));
    return Duration(milliseconds: milliseconds);
  }

  void _restartSpawnTimerIfNeeded() {
    _spawnTimer?.cancel();
    _spawnTimer = Timer.periodic(_spawnInterval, (_) {
      if (!mounted || !_isPlaying || _selectedMode != 0) return;
      _spawnTarget();
    });
  }

  void _startBirdGame() {
    _stopAllGames();

    setState(() {
      _pipes.clear();
      _birdY = 0;
      _birdVelocity = 0;
      _birdAlive = true;
      _birdScore = 0;
      _birdLevel = 1;
      _birdStatus = 'Toca para mantener feliz al pajarito.';
    });

    _pipeSpawnTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (!mounted || !_birdAlive || _selectedMode != 1) return;
      _spawnPipe();
    });

    _birdLoopTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      if (!mounted || !_birdAlive || _selectedMode != 1) return;

      setState(() {
        _birdVelocity += 0.012 + (_birdLevel * 0.0007);
        _birdY += _birdVelocity;

        for (final pipe in _pipes) {
          pipe.x -= 0.018 + (_birdLevel * 0.0025);
          if (!pipe.passed && pipe.x < 0.22) {
            pipe.passed = true;
            _birdScore += 1;
            if (_birdScore > _birdBestScore) {
              _birdBestScore = _birdScore;
            }
            _birdLevel = 1 + (_birdScore ~/ 5);
            _birdStatus = _birdScore >= 15
                ? 'Vuelo legendario'
                : _birdScore >= 8
                    ? 'Racha aerea'
                    : 'Buen vuelo';
          }
        }

        _pipes.removeWhere((pipe) => pipe.x < -0.28);
      });

      if (_birdY > 0.92 || _birdY < -0.92 || _birdHitsPipe()) {
        _finishBirdGame();
      }
    });
  }

  void _spawnPipe() {
    final gapCenter = (_random.nextDouble() * 0.8) - 0.4;
    _pipes.add(
      _PipePair(
        x: 1.15,
        gapCenter: gapCenter,
        gapSize: max(0.38, 0.58 - (_birdLevel * 0.02)),
      ),
    );
    setState(() {});
  }

  void _flapBird() {
    if (_selectedMode != 1) return;
    if (!_birdAlive) {
      _startBirdGame();
      return;
    }

    setState(() {
      _birdVelocity = -0.11;
      _birdStatus = 'Aleteo perfecto';
    });
  }

  bool _birdHitsPipe() {
    if (_birdCanvasWidth <= 0 || _birdCanvasHeight <= 0) return false;

    final birdLeft = _birdCanvasWidth * _birdLeftFactor;
    final birdTop = ((_birdCanvasHeight - _birdSize) / 2) * (_birdY + 1);
    final birdRect = Rect.fromLTWH(
      birdLeft + _collisionInset,
      birdTop + _collisionInset,
      _birdSize - (_collisionInset * 2),
      _birdSize - (_collisionInset * 2),
    );

    for (final pipe in _pipes) {
      final pipeLeft = _birdCanvasWidth * pipe.x;
      final pipeWidth = _birdCanvasWidth * _pipeWidthFactor;
      final gapCenterY = ((pipe.gapCenter + 1) / 2) * _birdCanvasHeight;
      final gapHalf = (pipe.gapSize * _birdCanvasHeight) / 2;

      final topPipeRect = Rect.fromLTWH(
        pipeLeft,
        0,
        pipeWidth,
        max(0.0, gapCenterY - gapHalf),
      );
      final bottomPipeRect = Rect.fromLTWH(
        pipeLeft,
        gapCenterY + gapHalf,
        pipeWidth,
        max(0.0, _birdCanvasHeight - (gapCenterY + gapHalf)),
      );

      if (birdRect.overlaps(topPipeRect) || birdRect.overlaps(bottomPipeRect)) {
        return true;
      }
    }
    return false;
  }

  void _finishBirdGame() {
    _birdLoopTimer?.cancel();
    _pipeSpawnTimer?.cancel();

    setState(() {
      _birdAlive = false;
      _birdStatus = 'Golpeaste un tubo. Toca para reiniciar.';
    });
    _persistScores();
  }

  void _startSurvivalGame() {
    _stopAllGames();

    setState(() {
      _jellyEnemies.clear();
      _survivorX = 0;
      _survivorY = 0;
      _survivalScore = 0;
      _survivalLevel = 1;
      _survivalLives = _survivalMaxLives;
      _survivalSeconds = 0;
      _bladeAngle = 0;
      _projectileAngle = 0;
      _survivalAlive = true;
      _survivalStatus = 'Arrastra para esquivar y deja que las cuchillas limpien la ola.';
    });

    _restartJellySpawnTimer();

    _gameTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_survivalAlive || _selectedMode != 2) return;
      setState(() {
        _survivalSeconds += 1;
        _survivalScore += 5;
        _survivalLevel = 1 + (_survivalSeconds ~/ 12);
        if (_survivalScore > _survivalBestScore) {
          _survivalBestScore = _survivalScore;
        }
      });
      _restartJellySpawnTimer();
    });

    _survivalLoopTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      if (!mounted || !_survivalAlive || _selectedMode != 2) return;
      _tickSurvivalGame();
    });
  }

  void _spawnJellyEnemy() {
    final side = _random.nextInt(4);
    late double x;
    late double y;
    switch (side) {
      case 0:
        x = _random.nextDouble() * 2 - 1;
        y = -1.15;
        break;
      case 1:
        x = 1.15;
        y = _random.nextDouble() * 2 - 1;
        break;
      case 2:
        x = _random.nextDouble() * 2 - 1;
        y = 1.15;
        break;
      default:
        x = -1.15;
        y = _random.nextDouble() * 2 - 1;
    }

    setState(() {
      final packSize = 1 + (_survivalLevel ~/ 3);
      for (var i = 0; i < packSize; i++) {
        final spreadX = (_random.nextDouble() - 0.5) * 0.12;
        final spreadY = (_random.nextDouble() - 0.5) * 0.12;
        _jellyEnemies.add(
          _JellyEnemy(
            x: (x + spreadX).clamp(-1.2, 1.2),
            y: (y + spreadY).clamp(-1.2, 1.2),
            speed: 0.008 + (_survivalLevel * 0.00075) + (_random.nextDouble() * 0.003),
            size: 20 + _random.nextDouble() * 20,
          ),
        );
      }
    });
  }

  void _restartJellySpawnTimer() {
    _jellySpawnTimer?.cancel();
    final interval = max(280, 950 - ((_survivalLevel - 1) * 55));
    _jellySpawnTimer = Timer.periodic(Duration(milliseconds: interval), (_) {
      if (!mounted || !_survivalAlive || _selectedMode != 2) return;
      _spawnJellyEnemy();
    });
  }

  void _tickSurvivalGame() {
    setState(() {
      _bladeAngle += 0.09 + (_survivalLevel * 0.006);
      _projectileAngle += 0.06;

      for (final enemy in _jellyEnemies) {
        final dx = _survivorX - enemy.x;
        final dy = _survivorY - enemy.y;
        final distance = sqrt((dx * dx) + (dy * dy));
        if (distance == 0) continue;
        enemy.x += (dx / distance) * enemy.speed;
        enemy.y += (dy / distance) * enemy.speed;
        enemy.wobble += 0.08;
      }

      final orbitHits = <_JellyEnemy>{};
      for (final enemy in _jellyEnemies) {
        final dx = enemy.x - _survivorX;
        final dy = enemy.y - _survivorY;
        final distance = sqrt((dx * dx) + (dy * dy));
        final pixelDistance = distance * min(_survivalWidth, _survivalHeight) / 2;
        if (distance > 0.07 && pixelDistance <= _orbitRadius + (enemy.size / 2) - 6) {
          orbitHits.add(enemy);
          _survivalScore += 12;
          if (_survivalScore > _survivalBestScore) {
            _survivalBestScore = _survivalScore;
          }
          _spawnDamagePopup(enemy.x, enemy.y, '35');
          continue;
        }

        final projectileDistance = _distanceToProjectilePath(enemy.x, enemy.y);
        if (projectileDistance < 0.06) {
          orbitHits.add(enemy);
          _survivalScore += 18;
          if (_survivalScore > _survivalBestScore) {
            _survivalBestScore = _survivalScore;
          }
          _spawnDamagePopup(enemy.x, enemy.y, '52');
        }
      }

      _jellyEnemies.removeWhere((enemy) => orbitHits.contains(enemy));
      _jellyEnemies.removeWhere((enemy) => enemy.x.abs() > 1.4 || enemy.y.abs() > 1.4);
      for (final popup in _damagePopups) {
        popup.y -= 0.018;
        popup.opacity -= 0.03;
      }
      _damagePopups.removeWhere((popup) => popup.opacity <= 0);
    });

    final collisionEnemy = _jellyEnemies.any((enemy) {
      final dx = enemy.x - _survivorX;
      final dy = enemy.y - _survivorY;
      return sqrt((dx * dx) + (dy * dy)) < 0.08;
    });

    if (collisionEnemy) {
      _registerSurvivalHit();
    }
  }

  void _registerSurvivalHit() {
    if (!_survivalAlive) return;

    setState(() {
      _survivalLives -= 1;
      _jellyEnemies.clear();
      _survivalStatus = _survivalLives > 0
          ? 'Impacto recibido. Respira y recompone la zona.'
          : 'La marea te alcanzo.';
    });

    if (_survivalLives <= 0) {
      _finishSurvivalGame();
    }
  }

  void _finishSurvivalGame() {
    _survivalLoopTimer?.cancel();
    _jellySpawnTimer?.cancel();
    _gameTimer?.cancel();
    setState(() {
      _survivalAlive = false;
    });
    _persistScores();
  }

  void _moveSurvivor(Offset localPosition) {
    if (_selectedMode != 2 || !_survivalAlive || _survivalWidth <= 0 || _survivalHeight <= 0) {
      return;
    }

    final normalizedX = ((localPosition.dx / _survivalWidth) * 2) - 1;
    final normalizedY = ((localPosition.dy / _survivalHeight) * 2) - 1;

    setState(() {
      _survivorX = normalizedX.clamp(-0.9, 0.9);
      _survivorY = normalizedY.clamp(-0.9, 0.9);
      _survivalStatus = 'Mantente en movimiento.';
    });
  }

  void _spawnDamagePopup(double x, double y, String text) {
    _damagePopups.add(
      _DamagePopup(
        x: x,
        y: y,
        label: text,
      ),
    );
  }

  double _distanceToProjectilePath(double enemyX, double enemyY) {
    final angleA = _projectileAngle;
    final angleB = _projectileAngle + pi;
    final pointA = Offset(
      _survivorX + (cos(angleA) * 0.32),
      _survivorY + (sin(angleA) * 0.32),
    );
    final pointB = Offset(
      _survivorX + (cos(angleB) * 0.32),
      _survivorY + (sin(angleB) * 0.32),
    );
    final enemy = Offset(enemyX, enemyY);
    return min((enemy - pointA).distance, (enemy - pointB).distance);
  }

  @override
  Widget build(BuildContext context) {
    if (!AuthService.instance.isEasterEggUser) {
      return Scaffold(
        appBar: AppBar(title: const Text('Zona Arcade')),
        body: AnimatedBackground(
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Text(
                'Esta zona solo esta disponible para el usuario especial.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Zona Arcade'),
      ),
      body: AnimatedBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeroHeader(
                title: _selectedMode == 0
                    ? 'Caza bichos turbo'
                    : _selectedMode == 1
                        ? 'Happy Bird'
                        : 'Jelly Survivor',
                subtitle: _selectedMode == 0
                    ? 'Revienta objetivos antes de que escapen. Sube el combo y rompe tu propia marca.'
                    : _selectedMode == 1
                        ? 'Mantente volando entre tubos, suma puntos y conserva el ritmo.'
                        : 'Sobrevive a la marea, gira cuchillas alrededor y aguanta oleadas cada vez mas densas.',
                icon: _selectedMode == 0
                    ? Icons.sports_esports_rounded
                    : _selectedMode == 1
                        ? Icons.flutter_dash_rounded
                        : Icons.auto_awesome_motion_rounded,
              ),
              const SizedBox(height: 16),
              _buildModeSelector(),
              const SizedBox(height: 16),
              if (_selectedMode == 0) ...[
                _buildBugBadges(),
                const SizedBox(height: 20),
                _buildBugGameCard(),
              ] else if (_selectedMode == 1) ...[
                _buildBirdBadges(),
                const SizedBox(height: 20),
                _buildBirdGameCard(),
              ] else ...[
                _buildSurvivalBadges(),
                const SizedBox(height: 20),
                _buildSurvivalGameCard(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeSelector() {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeButton(
              title: 'Caza bichos',
              selected: _selectedMode == 0,
              onTap: () => _selectMode(0),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _ModeButton(
              title: 'Happy Bird',
              selected: _selectedMode == 1,
              onTap: () => _selectMode(1),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _ModeButton(
              title: 'Jelly Survivor',
              selected: _selectedMode == 2,
              onTap: () => _selectMode(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBugBadges() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _GameBadge(label: 'Puntos', value: '$_score', icon: Icons.stars_rounded),
        _GameBadge(label: 'Combo', value: 'x$_combo', icon: Icons.bolt_rounded),
        _GameBadge(label: 'Tiempo', value: '${_timeLeft}s', icon: Icons.timer_outlined),
        _GameBadge(label: 'Nivel', value: '$_level', icon: Icons.trending_up_rounded),
        _GameBadge(
          label: 'Record',
          value: '$_savedBestScore',
          icon: Icons.emoji_events_outlined,
        ),
      ],
    );
  }

  Widget _buildBugGameCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 
              Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.10,
            ),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _isPlaying
                      ? 'Toca los objetivos antes de que desaparezcan. Cada 12 aciertos ganas +3 segundos.'
                      : 'Ronda finalizada. Mejor combo: x$_bestCombo',
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _startBugGame,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(_isPlaying ? 'Reiniciar' : 'Jugar otra vez'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.primaryBlue.withValues(alpha: 0.16)
                  : AppColors.primaryBlue.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primaryBlue.withValues(alpha: 0.12)),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: AppColors.primaryBlue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _rewardLabel,
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxLeft = max(0.0, constraints.maxWidth - 76);
                final maxTop = max(0.0, constraints.maxHeight - 76);

                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: Theme.of(context).brightness == Brightness.dark
                          ? const [Color(0xFF111826), Color(0xFF0E243E)]
                          : const [Color(0xFFEAF5FF), Color(0xFFD6F4FF)],
                    ),
                    border: Border.all(
                      color: AppColors.primaryBlue.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Stack(
                    children: [
                      for (final target in _targets)
                        Positioned(
                          left: 18 + (target.leftFactor * maxLeft),
                          top: 18 + (target.topFactor * maxTop),
                          child: GestureDetector(
                            onTap: () => _hitTarget(target.id),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: target.color,
                                boxShadow: [
                                  BoxShadow(
                                    color: target.color.withValues(alpha: 0.35),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Icon(
                                target.icon,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                      if (!_isPlaying)
                        _CenterOverlay(
                          title: 'Ronda terminada',
                          subtitle: 'Puntaje final: $_score\nRecord guardado: $_savedBestScore',
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBirdBadges() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _GameBadge(label: 'Vuelo', value: '$_birdScore', icon: Icons.favorite_rounded),
        _GameBadge(label: 'Nivel', value: '$_birdLevel', icon: Icons.flight_takeoff_rounded),
        _GameBadge(
          label: 'Record',
          value: '$_birdBestScore',
          icon: Icons.emoji_events_outlined,
        ),
      ],
    );
  }

  Widget _buildBirdGameCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 
              Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.10,
            ),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _birdStatus,
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _startBirdGame,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(_birdAlive ? 'Reiniciar' : 'Jugar otra vez'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          AspectRatio(
            aspectRatio: 0.62,
            child: GestureDetector(
              onTap: _flapBird,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  _birdCanvasWidth = constraints.maxWidth;
                  _birdCanvasHeight = constraints.maxHeight;
                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF7BD7FF),
                          Color(0xFFCFF4FF),
                        ],
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _CloudPainter(),
                          ),
                        ),
                        for (final pipe in _pipes) ...[
                          _buildPipe(
                            constraints,
                            pipe,
                            isTop: true,
                          ),
                          _buildPipe(
                            constraints,
                            pipe,
                            isTop: false,
                          ),
                        ],
                        Positioned(
                          left: constraints.maxWidth * _birdLeftFactor,
                          top: ((constraints.maxHeight - _birdSize) / 2) * (_birdY + 1),
                          child: Transform.rotate(
                            angle: _birdVelocity * 2.8,
                            child: Container(
                              width: _birdSize,
                              height: _birdSize,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD54F),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.orange.withValues(alpha: 0.25),
                                    blurRadius: 14,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.flutter_dash_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          ),
                        ),
                        if (!_birdAlive)
                          _CenterOverlay(
                            title: 'Happy Bird',
                            subtitle:
                                'Puntaje: $_birdScore\nRecord guardado: $_birdBestScore\nToca para volver a jugar.',
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSurvivalBadges() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _GameBadge(label: 'Puntos', value: '$_survivalScore', icon: Icons.stars_rounded),
        _GameBadge(label: 'Nivel', value: '$_survivalLevel', icon: Icons.bolt_rounded),
        _GameBadge(label: 'Vidas', value: '$_survivalLives', icon: Icons.favorite_rounded),
        _GameBadge(label: 'Tiempo', value: '${_survivalSeconds}s', icon: Icons.timer_outlined),
        _GameBadge(
          label: 'Record',
          value: '$_survivalBestScore',
          icon: Icons.emoji_events_outlined,
        ),
      ],
    );
  }

  Widget _buildSurvivalGameCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.10,
            ),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _survivalStatus,
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium?.color,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _startSurvivalGame,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(_survivalAlive ? 'Reiniciar' : 'Jugar otra vez'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(
              builder: (context, constraints) {
                _survivalWidth = constraints.maxWidth;
                _survivalHeight = constraints.maxHeight;
                return GestureDetector(
                  onPanDown: (details) => _moveSurvivor(details.localPosition),
                  onPanUpdate: (details) => _moveSurvivor(details.localPosition),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF17111F),
                          Color(0xFF0D1222),
                        ],
                      ),
                      border: Border.all(
                        color: AppColors.primaryBlue.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _StarfieldPainter(
                              densityBoost: _survivalLevel,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 16,
                          left: 16,
                          right: 16,
                          child: _buildSurvivalHud(),
                        ),
                        for (final enemy in _jellyEnemies)
                          Positioned(
                            left: ((enemy.x + 1) / 2) * constraints.maxWidth - (enemy.size / 2),
                            top: ((enemy.y + 1) / 2) * constraints.maxHeight - (enemy.size / 2),
                            child: Transform.translate(
                              offset: Offset(0, sin(enemy.wobble) * 4),
                              child: SizedBox(
                                width: enemy.size,
                                height: enemy.size,
                                child: CustomPaint(
                                  painter: _JellyfishPainter(
                                    tint: const Color(0xFF8EC9AF),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ..._buildProjectileWidgets(constraints),
                        for (final popup in _damagePopups)
                          Positioned(
                            left: ((popup.x + 1) / 2) * constraints.maxWidth,
                            top: ((popup.y + 1) / 2) * constraints.maxHeight,
                            child: Opacity(
                              opacity: popup.opacity.clamp(0, 1),
                              child: Text(
                                popup.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          left: ((_survivorX + 1) / 2) * constraints.maxWidth - (_survivorSize / 2),
                          top: ((_survivorY + 1) / 2) * constraints.maxHeight - (_survivorSize / 2),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Transform.rotate(
                                angle: _bladeAngle,
                                child: SizedBox(
                                  width: _orbitRadius * 2,
                                  height: _orbitRadius * 2,
                                  child: CustomPaint(
                                    painter: _BladeOrbitPainter(),
                                  ),
                                ),
                              ),
                              Container(
                                width: _survivorSize,
                                height: _survivorSize,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8E3CF),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFF8E3CF).withValues(alpha: 0.24),
                                      blurRadius: 14,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.adb_rounded,
                                  color: Color(0xFF2F2740),
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!_survivalAlive)
                          _CenterOverlay(
                            title: 'Jelly Survivor',
                            subtitle:
                                'Supervivencia: ${_survivalSeconds}s\nPuntaje: $_survivalScore\nRecord: $_survivalBestScore',
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildProjectileWidgets(BoxConstraints constraints) {
    final widgets = <Widget>[];
    final projectileAngles = [_projectileAngle, _projectileAngle + pi];

    for (final angle in projectileAngles) {
      final x = _survivorX + (cos(angle) * 0.32);
      final y = _survivorY + (sin(angle) * 0.32);
      widgets.add(
        Positioned(
          left: ((x + 1) / 2) * constraints.maxWidth - 8,
          top: ((y + 1) / 2) * constraints.maxHeight - 8,
          child: Transform.rotate(
            angle: angle,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1E6),
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFF1E6).withValues(alpha: 0.36),
                    blurRadius: 10,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  Widget _buildSurvivalHud() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                children: List.generate(_survivalMaxLives, (index) {
                  final alive = index < _survivalLives;
                  return Icon(
                    Icons.favorite_rounded,
                    size: 22,
                    color: alive
                        ? const Color(0xFFFF5C8A)
                        : Colors.white.withValues(alpha: 0.18),
                  );
                }),
              ),
              const SizedBox(height: 10),
              Text(
                '${_jellyEnemies.length.toString().padLeft(3, '0')} / 999',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 11,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
        Column(
          children: [
            Text(
              'Level',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '$_survivalLevel',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatSurvivalClock(_survivalSeconds),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              Text(
                'Survive!',
                style: TextStyle(
                  color: const Color(0xFFB9D7C8).withValues(alpha: 0.92),
                  fontSize: 14,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatSurvivalClock(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  Widget _buildPipe(BoxConstraints constraints, _PipePair pipe, {required bool isTop}) {
    final left = constraints.maxWidth * pipe.x;
    final gapCenterY = ((pipe.gapCenter + 1) / 2) * constraints.maxHeight;
    final gapHalf = (pipe.gapSize * constraints.maxHeight) / 2;
    final pipeWidth = constraints.maxWidth * _pipeWidthFactor;

    final height = isTop
        ? max(0.0, gapCenterY - gapHalf)
        : max(0.0, constraints.maxHeight - (gapCenterY + gapHalf));
    final top = isTop ? 0.0 : gapCenterY + gapHalf;

    return Positioned(
      left: left,
      top: top,
      child: Container(
        width: pipeWidth,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFF2EC66D),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2EC66D).withValues(alpha: 0.22),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected
                ? Colors.white
                : Theme.of(context).textTheme.bodyMedium?.color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _GameBadge extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _GameBadge({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.primaryBlue.withValues(alpha: 0.18)
            : AppColors.primaryBlue.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: AppColors.primaryBlue.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primaryBlue),
          const SizedBox(width: 8),
          Text(
            '$label: $value',
            style: const TextStyle(
              color: AppColors.primaryBlue,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterOverlay extends StatelessWidget {
  final String title;
  final String subtitle;

  const _CenterOverlay({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 13,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _BugTarget {
  final String id;
  final double leftFactor;
  final double topFactor;
  final IconData icon;
  final Color color;

  const _BugTarget({
    required this.id,
    required this.leftFactor,
    required this.topFactor,
    required this.icon,
    required this.color,
  });
}

class _PipePair {
  double x;
  final double gapCenter;
  final double gapSize;
  bool passed;

  _PipePair({
    required this.x,
    required this.gapCenter,
    required this.gapSize,
  }) : passed = false;
}

class _JellyEnemy {
  double x;
  double y;
  final double speed;
  final double size;
  double wobble;

  _JellyEnemy({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
  }) : wobble = 0;
}

class _DamagePopup {
  double x;
  double y;
  double opacity;
  final String label;

  _DamagePopup({
    required this.x,
    required this.y,
    required this.label,
  }) : opacity = 1;
}

class _CloudPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.18);
    canvas.drawOval(
      Rect.fromLTWH(size.width * 0.10, size.height * 0.12, 90, 38),
      paint,
    );
    canvas.drawOval(
      Rect.fromLTWH(size.width * 0.62, size.height * 0.20, 110, 42),
      paint,
    );
    canvas.drawOval(
      Rect.fromLTWH(size.width * 0.22, size.height * 0.62, 100, 36),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StarfieldPainter extends CustomPainter {
  const _StarfieldPainter({
    required this.densityBoost,
  });

  final int densityBoost;

  @override
  void paint(Canvas canvas, Size size) {
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.28);
    final glowPaint = Paint()..color = const Color(0xFF8EC9AF).withValues(alpha: 0.10);
    final mistPaint = Paint()..color = const Color(0xFF5B8C7B).withValues(alpha: 0.12);

    final totalStars = 70 + (densityBoost * 10);
    for (var i = 0; i < totalStars; i++) {
      final dx = (i * 37 % 100) / 100 * size.width;
      final dy = (i * 53 % 100) / 100 * size.height;
      canvas.drawCircle(Offset(dx, dy), i % 4 == 0 ? 1.7 : 1.1, starPaint);
    }

    for (var i = 0; i < 18; i++) {
      final dx = (i * 23 % 100) / 100 * size.width;
      final dy = (i * 41 % 100) / 100 * size.height;
      final radius = 14 + ((i % 5) * 6);
      canvas.drawCircle(Offset(dx, dy), radius.toDouble(), mistPaint);
    }

    canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.82), 42, glowPaint);
    canvas.drawCircle(Offset(size.width * 0.84, size.height * 0.22), 34, glowPaint);
    canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.74), 56, glowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BladeOrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final bladePaint = Paint()..color = const Color(0xFFF8E3CF);
    final hubPaint = Paint()..color = Colors.white.withValues(alpha: 0.18);

    canvas.drawCircle(center, 10, hubPaint);

    for (var i = 0; i < 2; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * pi);

      final path = Path()
        ..moveTo(0, 0)
        ..arcToPoint(
          const Offset(48, -38),
          radius: const Radius.circular(52),
          clockwise: false,
        )
        ..lineTo(62, 0)
        ..arcToPoint(
          const Offset(48, 38),
          radius: const Radius.circular(52),
          clockwise: false,
        )
        ..close();

      canvas.drawPath(path, bladePaint);

      final cutPaint = Paint()
        ..color = const Color(0xFF2A2235)
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke;

      for (var notch = 0; notch < 6; notch++) {
        final angle = -0.55 + (notch * 0.22);
        final inner = Offset(cos(angle) * 26, sin(angle) * 26);
        final outer = Offset(cos(angle) * 44, sin(angle) * 44);
        canvas.drawLine(inner, outer, cutPaint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _JellyfishPainter extends CustomPainter {
  const _JellyfishPainter({
    required this.tint,
  });

  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final domePaint = Paint()..color = tint.withValues(alpha: 0.86);
    final tentaclePaint = Paint()
      ..color = tint.withValues(alpha: 0.48)
      ..strokeWidth = max(1.4, size.width * 0.07)
      ..strokeCap = StrokeCap.round;

    final domeRect = Rect.fromLTWH(
      size.width * 0.14,
      size.height * 0.08,
      size.width * 0.72,
      size.height * 0.48,
    );

    canvas.drawArc(domeRect, pi, pi, true, domePaint);

    final eyePaint = Paint()..color = Colors.white.withValues(alpha: 0.56);
    canvas.drawCircle(Offset(size.width * 0.38, size.height * 0.34), size.width * 0.05, eyePaint);
    canvas.drawCircle(Offset(size.width * 0.62, size.height * 0.34), size.width * 0.05, eyePaint);

    for (var i = 0; i < 5; i++) {
      final startX = size.width * (0.24 + (i * 0.12));
      final path = Path()
        ..moveTo(startX, size.height * 0.52)
        ..quadraticBezierTo(
          startX + (i.isEven ? -size.width * 0.06 : size.width * 0.06),
          size.height * 0.76,
          startX,
          size.height * 0.96,
        );
      canvas.drawPath(path, tentaclePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
