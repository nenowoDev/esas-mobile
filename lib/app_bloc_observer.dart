import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:developer' as developer;

class AppBlocObserver extends BlocObserver {
  @override
  void onChange(BlocBase bloc, Change change) {
    super.onChange(bloc, change);
    developer.log(
      '🔄 ${bloc.runtimeType} State Changed: ${change.currentState} ──► ${change.nextState}',
    );
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    developer.log('🚨 ${bloc.runtimeType} Threw an Error: $error');
    super.onError(bloc, error, stackTrace);
  }
}
