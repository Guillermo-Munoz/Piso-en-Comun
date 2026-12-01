import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/glow.dart';
import 'brand_header.dart';

/// First screen without a session: the app's welcome and one action,
/// "Inicio", that opens the login.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            children: [
              const Expanded(
                child: Center(
                  child: SingleChildScrollView(child: BrandHeader()),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: GlowButton(
                  onPressed: () => context.push('/login'),
                  icon: Icons.arrow_forward,
                  label: 'Inicio',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
