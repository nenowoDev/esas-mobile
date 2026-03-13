import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/blocs/auth_bloc.dart';
import '../../features/complaint/presentation/bloc/my_complaints_bloc.dart';
import '../../features/complaint/presentation/pages/file_complaint_picker_page.dart';
import '../../features/complaint/presentation/pages/my_complaints_page.dart';
import '../../features/ride_management/domain/repositories/i_ride_history_repository.dart';
import '../../features/ride_management/presentation/bloc/ride_history/ride_history_bloc.dart';

final List<RouteBase> complaintRoutes = [
  GoRoute(
    path: '/file-complaint',
    builder: (context, state) {
      final authState = context.read<AuthBloc>().state;
      if (authState is! AuthAuthenticated) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }

      final user = authState.user;
      return BlocProvider<RideHistoryBloc>(
        create: (_) => GetIt.I<RideHistoryBloc>()
          ..add(RideHistoryStarted(
            uid: user.id,
            role: HistoryQueryRole.guardian,
          )),
        child: FileComplaintPickerPage(
          parentId: user.id,
          parentName: user.displayName,
        ),
      );
    },
  ),

  GoRoute(
    path: '/my-complaints',
    builder: (context, state) {
      final authState = context.read<AuthBloc>().state;
      if (authState is! AuthAuthenticated) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      }
      return BlocProvider<MyComplaintsBloc>(
        create: (_) => GetIt.I<MyComplaintsBloc>()
          ..add(MyComplaintsStarted(authState.user.id)),
        child: const MyComplaintsPage(),
      );
    },
  ),
];
