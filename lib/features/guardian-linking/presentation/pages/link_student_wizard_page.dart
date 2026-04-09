import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../features/auth/presentation/blocs/auth_bloc.dart';
import '../blocs/guardian_linking_bloc.dart';

class LinkStudentWizardPage extends StatefulWidget {
  const LinkStudentWizardPage({super.key});

  @override
  State<LinkStudentWizardPage> createState() => _LinkStudentWizardPageState();
}

class _LinkStudentWizardPageState extends State<LinkStudentWizardPage> {
  final TextEditingController _codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _onSearchSubmitted() {
    if (_formKey.currentState!.validate()) {
      context.read<GuardianLinkingBloc>().add(
        SearchStudentEvent(studentCode: _codeController.text.trim()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    String parentId = '';
    String parentName = '';

    if (authState is AuthAuthenticated) {
      parentId = authState.user.id;
      parentName = authState.user.displayName;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Link New Child',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: AppTheme.textDark,
            size: 20,
          ),
          onPressed: () => context.pop(),
        ),
      ),
      body: BlocListener<GuardianLinkingBloc, GuardianLinkingState>(
        listenWhen: (p, c) => p.actionStatus != c.actionStatus,
        listener: (context, state) {
          if (state.actionStatus == ActionStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Link request submitted successfully! Pending Admin approval.',
                ),
                backgroundColor: Colors.green,
              ),
            );
            context.pop();
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter Student Alphanumeric Code',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please request the student code directly from the school administration database registrar.',
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
              const SizedBox(height: 20),
              Form(
                key: _formKey,
                child: TextFormField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'e.g., STU12345',
                    suffixIcon: IconButton(
                      icon: const Icon(
                        Icons.search,
                        color: AppTheme.primaryBlue,
                      ),
                      onPressed: _onSearchSubmitted,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please input a tracking registration reference token.';
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) => _onSearchSubmitted(),
                ),
              ),
              const SizedBox(height: 24),

              BlocBuilder<GuardianLinkingBloc, GuardianLinkingState>(
                builder: (context, state) {
                  if (state.searchStatus == SearchStatus.loading) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 32.0),
                        child: CircularProgressIndicator(
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    );
                  }

                  if (state.searchStatus == SearchStatus.failure) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.functionalError.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.functionalError.withValues(
                            alpha: 0.3,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppTheme.functionalError,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              state.searchErrorMessage ??
                                  'Failed lookup verification execution parsing.',
                              style: const TextStyle(
                                color: AppTheme.functionalError,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (state.searchStatus == SearchStatus.success &&
                      state.searchedStudent != null) {
                    final student = state.searchedStudent!;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Child Match Profile Found',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.primaryBlue.withValues(
                                alpha: 0.2,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppTheme.primaryBlue
                                        .withValues(alpha: 0.1),
                                    child: const Icon(
                                      Icons.person,
                                      color: AppTheme.primaryBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          student.name,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Class: ${student.studentClass}',
                                          style: const TextStyle(
                                            color: AppTheme.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 32, thickness: 1),
                              state.actionStatus == ActionStatus.loading
                                  ? const Center(
                                      child: CircularProgressIndicator(
                                        color: AppTheme.primaryBlue,
                                      ),
                                    )
                                  : ElevatedButton(
                                      onPressed: () {
                                        context.read<GuardianLinkingBloc>().add(
                                          SubmitLinkRequestEvent(
                                            studentId: student.id,
                                            studentName: student.name,
                                            studentCode: student.studentCode,
                                            studentClass: student.studentClass,
                                            parentId: parentId,
                                            parentName: parentName,
                                          ),
                                        );
                                      },
                                      child: const Text(
                                        'Confirm & Link Subcollection Profile',
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
