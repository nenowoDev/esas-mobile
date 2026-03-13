import 'package:esas_mobile/shared/domain/entities/user.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:get_it/get_it.dart'; 

import '../../features/auth/presentation/blocs/auth_bloc.dart';
import '../../features/booking-wizard/presentation/blocs/booking_wizard_bloc.dart';
import '../../features/booking-wizard/presentation/pages/booking_wizard_page.dart';

final List<RouteBase> bookingWizardRoutes = [
  GoRoute(
    path: '/book-ride',
    builder: (context, state) {
      final authState = context.read<AuthBloc>().state;

      if (authState is AuthAuthenticated) {

        final isTeacherUser = authState.user.guardianRole == GuardianRole.teacher; 

        return BlocProvider<BookingWizardBloc>(
          create: (context) => GetIt.I<BookingWizardBloc>()
            ..add(BookingWizardStarted(isTeacher: isTeacherUser)), 
          child: const BookingWizardPage(),
        );
      }

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    },
  ),
];
