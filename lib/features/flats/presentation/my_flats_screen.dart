import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// "Mis pisos". Phase 3 adds the flat list, archived flats and creation.
class MyFlatsScreen extends StatelessWidget {
  const MyFlatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis pisos'),
        actions: [
          IconButton(
            tooltip: 'Perfil',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Todavía no participas en ningún piso.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
