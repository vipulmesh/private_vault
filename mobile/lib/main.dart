import 'package:flutter/material.dart';

import 'core/network/api_client.dart';
import 'core/storage/token_store.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/auth_screen.dart';
import 'features/files/data/file_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tokenStore = TokenStore();
  final apiClient = ApiClient(tokenStore);
  final authRepository = AuthRepository(apiClient, tokenStore);
  final fileRepository = FileRepository(apiClient);

  runApp(PrivateVaultApp(
    authRepository: authRepository,
    fileRepository: fileRepository,
  ));
}

class PrivateVaultApp extends StatelessWidget {
  const PrivateVaultApp({
    super.key,
    required this.authRepository,
    required this.fileRepository,
  });

  final AuthRepository authRepository;
  final FileRepository fileRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PrivateVault',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4F46E5),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8FC),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedBorder(),
        ),
      ),
      home: AuthGate(
        authRepository: authRepository,
        fileRepository: fileRepository,
      ),
    );
  }
}

class RoundedBorder extends RoundedRectangleBorder {
  RoundedBorder() : super(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: const Color(0xFFE8EAF1)),
        );
}
