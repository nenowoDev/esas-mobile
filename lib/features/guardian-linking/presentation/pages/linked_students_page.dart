import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import 'package:esas_mobile/shared/domain/entities/guardian_link.dart';
import '../blocs/guardian_linking_bloc.dart';

class LinkedStudentsPage extends StatefulWidget {
  final String parentId;

  const LinkedStudentsPage({super.key, required this.parentId});

  @override
  State<LinkedStudentsPage> createState() => _LinkedStudentsPageState();
}

class _LinkedStudentsPageState extends State<LinkedStudentsPage> {
  @override
  void initState() {
    super.initState();
    context.read<GuardianLinkingBloc>().add(
      WatchLinkedStudentsEvent(parentId: widget.parentId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Children',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.textDark,
          ),
        ),
        centerTitle: false,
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/link-children-wizard'),
        backgroundColor: AppTheme.primaryBlue,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Link Child',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: BlocListener<GuardianLinkingBloc, GuardianLinkingState>(
        listenWhen: (p, c) => p.actionStatus != c.actionStatus,
        listener: (context, state) {
          if (state.actionStatus == ActionStatus.success) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Action processed successfully.'),
                backgroundColor: Colors.green,
              ),
            );
          } else if (state.actionStatus == ActionStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  state.actionErrorMessage ?? 'An execution error occurred.',
                ),
                backgroundColor: AppTheme.functionalError,
              ),
            );
          }
        },
        child: BlocBuilder<GuardianLinkingBloc, GuardianLinkingState>(
          builder: (context, state) {
            final allLinks = [...state.approvedStudents, ...state.pendingStudents, ...state.rejectedStudents];

            if (state.isStreaming && allLinks.isEmpty) {
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryBlue),
              );
            }

            if (allLinks.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 72,
                        color: AppTheme.textMuted.withValues(alpha: .4),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No Linked Children Found',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Link your child using their unique code to start tracking active rides and live monitoring.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: allLinks.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final link = allLinks[index];
                return _StudentCard(link: link, parentId: widget.parentId);
              },
            );
          },
        ),
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  final GuardianLink link;
  final String parentId;

  const _StudentCard({required this.link, required this.parentId});

  @override
  Widget build(BuildContext context) {
    final student = link.studentSnapshot;
    
    final isPending = link.status == LinkStatus.pending;
    final isRejected = link.status == LinkStatus.rejected;
    
    Color badgeColor = Colors.green.withValues(alpha: 0.1);
    Color textColor = Colors.green;
    String statusLabel = 'Approved';
    
    if (isPending) {
      badgeColor = Colors.orange.withValues(alpha: 0.1);
      textColor = Colors.orange.shade800;
      statusLabel = 'Pending Admin';
    } else if (isRejected) {
      badgeColor = Colors.red.withValues(alpha: 0.1);
      textColor = Colors.red;
      statusLabel = 'Rejected';
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.1),
          child: const Icon(Icons.school, color: AppTheme.primaryBlue),
        ),
        title: Row(
          children: [
            Text(
              student.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
                fontSize: 16,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  color: textColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            'Code: ${student.studentCode}',
            style: const TextStyle(
              color: AppTheme.textMuted,
              height: 1.3,
              fontSize: 13,
            ),
          ),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.link_off, color: AppTheme.functionalError),
          tooltip: 'Remove Link',
          onPressed: () => _showUnlinkConfirmation(context),
        ),
      ),
    );
  }

  void _showUnlinkConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Remove Student Link?',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to remove link profile association with ${link.studentSnapshot.name}? This will instantly drop operational access constraints.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.functionalError,
              minimumSize: const Size(80, 40),
            ),
            onPressed: () {
              context.read<GuardianLinkingBloc>().add(
                RemoveLinkEvent(
                  studentId: link.studentId,
                  parentId: parentId,
                ),
              );
              Navigator.pop(dialogContext);
            },
            child: const Text('Remove', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
