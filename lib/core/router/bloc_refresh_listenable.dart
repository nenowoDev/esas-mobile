import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BlocRefreshListenable<B extends BlocBase<S>, S> extends ChangeNotifier {
  final B bloc;
  late final StreamSubscription<S> _subscription;

  BlocRefreshListenable(this.bloc) {
    _subscription = bloc.stream.listen((_) => notifyListeners());
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
