import 'package:flutter/material.dart';
import 'package:fusion_fiesta_app/utils/helper.dart';
import 'package:fusion_fiesta_app/views/auth/auth_gate.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacityAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    // Start animation
    _controller.forward();

    // Navigate after animation completes
    Future.delayed(const Duration(milliseconds: 3500), () {
      if (mounted) {
        gotoAndRemove(const AuthGate(), context);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF6A1B9A),
              Color.fromARGB(212, 105, 27, 154),
              Color(0xFF6A1B9A),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Background decorative elements
            _buildBackgroundElements(),

            Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Opacity(
                    opacity: _opacityAnimation.value,
                    child: Transform.scale(
                      scale: _scaleAnimation.value,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Logo Container
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.15),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withOpacity(0.2),
                                  blurRadius: 20,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(26),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                              ),
                              child: Image.asset(
                                'assets/images/ff-logo-dark.png',
                                width: 50,
                                height: 50,
                              ),
                            ),
                          ),

                          const SizedBox(height: 32),

                          // App Name
                          Column(
                            children: [
                              Text(
                                'Fusion Fiesta',
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 1.5,
                                  shadows: [
                                    Shadow(
                                      blurRadius: 8,
                                      color: Colors.black.withOpacity(0.2),
                                      offset: const Offset(2, 2),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Your College Event Hub',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white.withOpacity(0.9),
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 40),

                          // Loading Indicator
                          Container(
                            width: 32,
                            height: 32,
                            padding: const EdgeInsets.all(6),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // Version Info
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  Text(
                    'Version 1.0.0',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 12,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Powered by MSG-Codenetics',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 10,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackgroundElements() {
    return Stack(
      children: [
        // Top right circle
        // Positioned(
        //   top: -50,
        //   right: -30,
        //   child: Container(
        //     width: 150,
        //     height: 150,
        //     decoration: BoxDecoration(
        //       shape: BoxShape.circle,
        //       color: Colors.white.withOpacity(0.05),
        //     ),
        //   ),
        // ),

        // Bottom left circle
        // Positioned(
        //   bottom: -60,
        //   left: -40,
        //   child: Container(
        //     width: 120,
        //     height: 120,
        //     decoration: BoxDecoration(
        //       shape: BoxShape.circle,
        //       color: Colors.white.withOpacity(0.03),
        //     ),
        //   ),
        // ),

        // Floating dots
        // Positioned(
        //   top: 100,
        //   left: 50,
        //   child: Container(
        //     width: 6,
        //     height: 6,
        //     decoration: BoxDecoration(
        //       shape: BoxShape.circle,
        //       color: Colors.white.withOpacity(0.3),
        //     ),
        //   ),
        // ),

        // Positioned(
        //   top: 200,
        //   right: 80,
        //   child: Container(
        //     width: 4,
        //     height: 4,
        //     decoration: BoxDecoration(
        //       shape: BoxShape.circle,
        //       color: Colors.white.withOpacity(0.2),
        //     ),
        //   ),
        // ),

        // Positioned(
        //   bottom: 150,
        //   left: 100,
        //   child: Container(
        //     width: 5,
        //     height: 5,
        //     decoration: BoxDecoration(
        //       shape: BoxShape.circle,
        //       color: Colors.white.withOpacity(0.25),
        //     ),
        //   ),
        // ),
      
      
      ],
    );
  }
}
