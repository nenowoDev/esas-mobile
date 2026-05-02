import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/active_ride/active_ride_bloc.dart';

class RtmpStreamButton extends StatelessWidget {
  final VoidCallback onStartStream;

  final VoidCallback onStopStream;

  const RtmpStreamButton({
    super.key,
    required this.onStartStream,
    required this.onStopStream,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ActiveRideBloc, ActiveRideState>(
      buildWhen: (prev, curr) =>
          prev.isStreaming != curr.isStreaming ||
          prev.rtmpUrl != curr.rtmpUrl,
      builder: (context, state) {
        final hasUrl = state.rtmpUrl != null;
        final isStreaming = state.isStreaming;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: isStreaming
                ? Colors.red.shade600
                : hasUrl
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: !hasUrl
                  ? null
                  : isStreaming
                  ? () {
                      context
                          .read<ActiveRideBloc>()
                          .add(const ActiveRideStreamStopPressed());
                      onStopStream();
                    }
                  : () {
                      context
                          .read<ActiveRideBloc>()
                          .add(const ActiveRideStreamStartPressed());
                      onStartStream();
                    },
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isStreaming)
                      _LiveDot()
                    else
                      Icon(
                        Icons.videocam_rounded,
                        size: 18,
                        color: hasUrl
                            ? Theme.of(context).colorScheme.onPrimaryContainer
                            : Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                      ),
                    const SizedBox(width: 8),
                    Text(
                      isStreaming
                          ? 'LIVE — Tap to stop'
                          : hasUrl
                          ? 'Go Live'
                          : 'Stream unavailable',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isStreaming
                            ? Colors.white
                            : hasUrl
                            ? Theme.of(
                                context,
                              ).colorScheme.onPrimaryContainer
                            : Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LiveDot extends StatefulWidget {
  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 10,
        height: 10,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
