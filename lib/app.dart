import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'features/auth/auth_repository.dart';
import 'features/auth/cubit/auth_cubit.dart';
import 'features/auth/pages/login_page.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthCubit(AuthRepository()),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Русская сказка 2.0',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF315D50),
          ),
          scaffoldBackgroundColor: const Color(0xFFF8F8F5),
          fontFamily: 'Roboto',
        ),
        home: const LoginPage(),
      ),
    );
  }
}