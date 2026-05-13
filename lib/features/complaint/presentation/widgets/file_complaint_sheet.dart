import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../shared/domain/entities/ride.dart';
import '../bloc/complaint_bloc.dart';

class FileComplaintSheet {
  static Future<void> show(
    BuildContext context, {
    required Ride ride,
    required String parentId,
    required String parentName,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider<ComplaintBloc>(
        create: (_) => GetIt.I<ComplaintBloc>(),
        child: _FileComplaintForm(
          ride: ride,
          parentId: parentId,
          parentName: parentName,
        ),
      ),
    );
  }
}

class _FileComplaintForm extends StatefulWidget {
  final Ride ride;
  final String parentId;
  final String parentName;

  const _FileComplaintForm({
    required this.ride,
    required this.parentId,
    required this.parentName,
  });

  @override
  State<_FileComplaintForm> createState() => _FileComplaintFormState();
}

class _FileComplaintFormState extends State<_FileComplaintForm> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    if (!_formKey.currentState!.validate()) return;
    context.read<ComplaintBloc>().add(
          ComplaintFormSubmitted(
            rideId: widget.ride.id,
            driverId: widget.ride.driverId,
            driverSnapshot: widget.ride.driverSnapshot,
            parentId: widget.parentId,
            parentName: widget.parentName,
            subject: _subjectController.text,
            description: _descriptionController.text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return BlocListener<ComplaintBloc, ComplaintState>(
      listenWhen: (p, c) => p.status != c.status,
      listener: (context, state) {
        if (state.status == ComplaintSubmitStatus.success) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Complaint submitted. Our team will review it.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (state.status == ComplaintSubmitStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage ?? 'Failed to submit complaint'),
              backgroundColor: cs.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'File a Complaint',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'About ${widget.ride.driverSnapshot.displayName} · '
                '${widget.ride.driverSnapshot.vehicleInfo.vehicleNo}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _subjectController,
                textInputAction: TextInputAction.next,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  hintText: 'e.g. Reckless driving',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Subject is required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                minLines: 4,
                maxLines: 8,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Describe what happened…',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Description is required'
                    : null,
              ),
              const SizedBox(height: 16),
              BlocBuilder<ComplaintBloc, ComplaintState>(
                builder: (context, state) {
                  final submitting =
                      state.status == ComplaintSubmitStatus.submitting;
                  return SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: submitting ? null : () => _submit(context),
                      icon: submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded),
                      label: Text(submitting ? 'Submitting…' : 'Submit Complaint'),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
