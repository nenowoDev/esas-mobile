import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:get_it/get_it.dart';

import '../../features/auth/presentation/blocs/auth_bloc.dart';
import '../../features/guardian-linking/presentation/blocs/guardian_linking_bloc.dart';
import '../../features/guardian-linking/presentation/pages/linked_students_page.dart';
import '../../features/guardian-linking/presentation/pages/link_student_wizard_page.dart';

final List<RouteBase> guardianLinkingRoutes = [
  GoRoute(
    path: '/my-children',
    builder: (context, state) {
      final authState = context.read<AuthBloc>().state;

      if (authState is AuthAuthenticated) {
        return BlocProvider<GuardianLinkingBloc>(
          create: (context) => GetIt.I<GuardianLinkingBloc>(),
          child: LinkedStudentsPage(
            parentId: authState.user.id,
          ),
        );
      }

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    },
  ),

  GoRoute(
    path: '/link-children-wizard',
    builder: (context, state) {
      final authState = context.read<AuthBloc>().state;

      if (authState is AuthAuthenticated) {
        return BlocProvider<GuardianLinkingBloc>(
          create: (context) => GetIt.I<GuardianLinkingBloc>(),
          child: const LinkStudentWizardPage(),
        );
      }

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    },
  ),
];
