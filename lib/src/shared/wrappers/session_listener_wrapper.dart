import 'dart:async';

import 'package:barakahrannaghor/src/imports/core_imports.dart';
import 'package:barakahrannaghor/src/imports/packages_imports.dart';
import 'package:barakahrannaghor/src/features/rannaghor/presentation/bloc/rannaghor_cubit.dart';

/// Handles:
/// 1. Removing the branded native splash once Firebase Auth is ready (or after a 3.5s safety fallback).
/// 2. Showing a warm Bangla branded loader if auth is still resolving after splash dismissal.
/// 3. Displaying a live Bangla offline banner whenever internet access drops.
class SessionListenerWrapper extends StatefulWidget {
  final Widget child;
  const SessionListenerWrapper({super.key, required this.child});

  @override
  State<SessionListenerWrapper> createState() => _SessionListenerWrapperState();
}

class _SessionListenerWrapperState extends State<SessionListenerWrapper> {
  StreamSubscription<InternetStatus>? _netSub;
  Timer? _splashFallbackTimer;
  bool _isOffline = false;
  bool _splashRemoved = false;

  @override
  void initState() {
    super.initState();

    // Safety fallback: never stay frozen on native splash even if device boots completely offline
    _splashFallbackTimer = Timer(const Duration(milliseconds: 3500), () {
      _removeSplashOnce();
    });

    final connection = InternetConnection();
    unawaited(
      connection.hasInternetAccess.then((hasNet) {
        if (mounted) setState(() => _isOffline = !hasNet);
      }),
    );

    _netSub = connection.onStatusChange.listen((status) {
      if (!mounted) return;
      final offline = status == InternetStatus.disconnected;
      if (offline != _isOffline) {
        setState(() => _isOffline = offline);
      }
    });
  }

  void _removeSplashOnce() {
    if (_splashRemoved) return;
    _splashRemoved = true;
    FlutterNativeSplash.remove();
  }

  @override
  void dispose() {
    _splashFallbackTimer?.cancel();
    _netSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RannaghorCubit, RannaghorState>(
      listenWhen: (prev, next) => !prev.authReady && next.authReady,
      listener: (context, state) => _removeSplashOnce(),
      buildWhen: (prev, next) => prev.authReady != next.authReady,
      builder: (context, state) {
        if (state.authReady) {
          _removeSplashOnce();
        }

        return Column(
          children: [
            if (_isOffline)
              Material(
                color: const Color(0xFFB91C1C),
                child: SafeArea(
                  bottom: false,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.wifi_off_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'ইন্টারনেট সংযোগ নেই — অফলাইন মোড (আগের তথ্য দেখা যাচ্ছে)',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(
              child: Stack(
                children: [
                  widget.child,
                  if (!state.authReady)
                    Positioned.fill(
                      child: Material(
                        color: const Color(0xFFFAF8F4),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 108,
                                height: 108,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x181C1917),
                                      blurRadius: 18,
                                      offset: Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(24),
                                  child: Image.asset(
                                    'assets/images/splash.png',
                                    width: 108,
                                    height: 108,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'বারাকাহ রান্নাঘর',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFC81E3A),
                                ),
                              ),
                              const SizedBox(height: 12),
                              const SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Color(0xFF117A37),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'তথ্য লোড হচ্ছে...',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF57534E),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
