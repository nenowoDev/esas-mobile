import 'package:flutter/material.dart';

class DriverPendingPage extends StatelessWidget {
  const DriverPendingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PopScope(
      canPop: false,
      child: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              "Your Driver Application is under review.\nAn administrator will verify your credentials shortly.",
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
