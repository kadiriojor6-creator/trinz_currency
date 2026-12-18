import 'package:flutter/material.dart';

import 'auth_screen.dart';
import 'theme.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TrinzColors.darkBlue,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'ŦZ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: TrinzColors.gold,
                      fontSize: 72,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Trinz Currency',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: TrinzColors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'TZD',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: TrinzColors.gold, fontSize: 18),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: TrinzColors.gold),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'SIMULATED MONEY ONLY. This is a test version. '
                      'No real money, bank accounts or withdrawals.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: TrinzColors.white),
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: TrinzColors.gold,
                      foregroundColor: TrinzColors.darkBlue,
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AuthScreen(isRegister: true),
                        ),
                      );
                    },
                    child: const Text('Create account'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: TrinzColors.white,
                      side: const BorderSide(color: TrinzColors.white),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AuthScreen(isRegister: false),
                        ),
                      );
                    },
                    child: const Text('Log in'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}