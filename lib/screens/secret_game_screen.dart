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

  final Random _random = Random();
  final List<_BugTarget> _targets = [];
  final List<_PipePair> _pipes = [];

  Timer? _gameTimer;
  Timer? _spawnTimer;
  Timer? _birdLoopTimer;
  Timer? _pipeSpawnTimer;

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

  static const double _birdSize = 52;
  static const double _birdLeftFactor = 0.22;
  static const double _pipeWidthFactor = 0.18;
  static const double _collisionInset = 8;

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
    });
  }

  Future<void> _persistScores() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt(_bestScoreKey, _savedBestScore);
    await preferences.setInt(_happyBirdBestKey, _birdBestScore);
  }

  void _selectMode(int mode) {
    if (_selectedMode == mode) return;

    _stopAllGames();
    setState(() {
      _selectedMode = mode;
    });

    if (mode == 0) {
      _startBugGame();
    } else {
      _startBirdGame();
    }
  }

  void _stopAllGames() {
    _gameTimer?.cancel();
    _spawnTimer?.cancel();
    _birdLoopTimer?.cancel();
    _pipeSpawnTimer?.cancel();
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
                title: _selectedMode == 0 ? 'Caza bichos turbo' : 'Happy Bird',
                subtitle: _selectedMode == 0
                    ? 'Revienta objetivos antes de que escapen. Sube el combo y rompe tu propia marca.'
                    : 'Mantente volando entre tubos, suma puntos y conserva el ritmo.',
                icon: _selectedMode == 0
                    ? Icons.sports_esports_rounded
                    : Icons.flutter_dash_rounded,
              ),
              const SizedBox(height: 16),
              _buildModeSelector(),
              const SizedBox(height: 16),
              if (_selectedMode == 0) ...[
                _buildBugBadges(),
                const SizedBox(height: 20),
                _buildBugGameCard(),
              ] else ...[
                _buildBirdBadges(),
                const SizedBox(height: 20),
                _buildBirdGameCard(),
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
