import 'package:flutter/material.dart';
import 'main.dart';
import 'profile_form_screen.dart';

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.sports_baseball, size: 80),
              const SizedBox(height: 16),
              Text('우리 야구단',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium),
              const Text('사회인야구 팀 관리', textAlign: TextAlign.center),
              const SizedBox(height: 48),
              FilledButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const JoinScreen())),
                child: const Text('초대 코드로 입장'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const ProfileFormScreen())),
                child: const Text('새 팀 만들기'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}