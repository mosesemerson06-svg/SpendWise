import 'dart:async';
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  final Widget child;

  const SplashScreen({
    super.key,
    required this.child,
  });

  @override
  State<SplashScreen> createState() =>
      _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {

  late AnimationController controller;
  late Animation<double> animation;
  late Timer timer;

  bool finished = false;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    animation = CurvedAnimation(
      parent: controller,
      curve: Curves.easeOut,
    );

    controller.forward();

    timer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          finished = true;
        });
      }
    });
  }

  @override
  void dispose() {
    timer.cancel();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    if (finished) {
      return widget.child;
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color(0xFF29183F),
              Color(0xFF10101C),
              Color(0xFF10101C),
            ],
          ),
        ),

        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(
                      begin: 0.65,
                      end: 1.0,
                    ).animate(animation),

                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [

                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF512DA8),
                                Color(0xFF9565DC),
                              ],
                            ),
                            borderRadius:
                                BorderRadius.circular(30),

                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x665E35B1),
                                blurRadius: 40,
                                spreadRadius: 5,
                              ),
                            ],
                          ),

                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            size: 65,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 30),

                        const Text(
                          'SpendWise',
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 10),

                        const Text(
                          'Smart spending. Better living.',
                          style: TextStyle(
                            color: Color(0xFFB69CFF),
                            fontSize: 15,
                          ),
                        ),

                        const SizedBox(height: 40),

                        const SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Color(0xFFB69CFF),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const Positioned(
                bottom: 30,
                left: 0,
                right: 0,

                child: Column(
                  children: [
                    Text(
                      'PERSONAL EXPENSE TRACKER',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 2,
                        color: Colors.white54,
                      ),
                    ),

                    SizedBox(height: 8),

                    Text(
                      'Version 1.0',
                      style: TextStyle(
                        color: Color(0xFFB69CFF),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}