import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/domain/entities/user.dart';
import '../blocs/booking_wizard_bloc.dart';

class BookingWizardPage extends StatelessWidget {
  const BookingWizardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BookingWizardBloc, BookingWizardState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage ||
          previous.isSubmissionSuccess != current.isSubmissionSuccess,
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
        if (state.isSubmissionSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ride seat successfully requested!'),
              backgroundColor: Colors.green,
            ),
          );
          context.pop();
        }
      },
      builder: (context, state) {
        return PopScope(
          canPop: state.currentStep == BookingWizardStep.chooseStudent,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            context.read<BookingWizardBloc>().add(BookingStepBackRequested());
          },
          child: Stack(
            children: [
              Scaffold(
                appBar: AppBar(
                  title: Text(
                    _resolveAppBarTitle(state.currentStep),
                    style: const TextStyle(color: Colors.white),
                  ),
                  backgroundColor: AppTheme.primaryBlue,
                  iconTheme: const IconThemeData(color: Colors.white),
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      if (state.currentStep ==
                          BookingWizardStep.chooseStudent) {
                        context.pop();
                      } else {
                        context.read<BookingWizardBloc>().add(
                          BookingStepBackRequested(),
                        );
                      }
                    },
                  ),
                ),
                body: SafeArea(
                  child: Column(
                    children: [
                      _buildStepProgressIndicator(state.currentStep),
                      const Divider(height: 1),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: _buildStepBody(context, state),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (state.isLoading)
                Container(
                  color: Colors.black26,
                  child: const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryBlue,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _resolveAppBarTitle(BookingWizardStep step) {
    switch (step) {
      case BookingWizardStep.chooseStudent:
        return 'Select Passenger';
      case BookingWizardStep.chooseAddress:
        return 'Select Address Profile';
      case BookingWizardStep.chooseRoute:
        return 'Configure Route';
      case BookingWizardStep.chooseDriver:
        return 'Select Pooling Vehicle';
      case BookingWizardStep.confirmSummary:
        return 'Confirm Booking Summary';
    }
  }

  Widget _buildStepProgressIndicator(BookingWizardStep currentStep) {
    final int currentStepIndex = currentStep.index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 24.0),
      child: Row(
        children: List.generate(5, (index) {
          final bool isCompleted = index < currentStepIndex;
          final bool isActive = index == currentStepIndex;

          return Expanded(
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isActive
                        ? AppTheme.primaryBlue
                        : isCompleted
                        ? Colors.green
                        : Colors.grey[300],
                  ),
                  child: Center(
                    child: isCompleted
                        ? const Icon(Icons.check, size: 16, color: Colors.white)
                        : Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: isActive || isCompleted
                                  ? Colors.white
                                  : Colors.grey[600],
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                  ),
                ),
                if (index <
                    4)
                  Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 8.0),
                      color: isCompleted ? Colors.green : Colors.grey[300],
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepBody(BuildContext context, BookingWizardState state) {
    switch (state.currentStep) {
      case BookingWizardStep.chooseStudent:
        return _buildStudentSelection(context, state);
      case BookingWizardStep.chooseAddress:
        return _buildAddressSelection(
          context,
          state,
        );
      case BookingWizardStep.chooseRoute:
        return _buildRouteSelection(context, state);
      case BookingWizardStep.chooseDriver:
        return _buildDriverSelection(context, state);
      case BookingWizardStep.confirmSummary:
        return _buildSummaryConfirmation(context, state);
    }
  }

  Widget _buildStudentSelection(
    BuildContext context,
    BookingWizardState state,
  ) {
    if (state.availableStudents.isEmpty && !state.isLoading) {
      return const Center(
        child: Text('No active student roster profiles linked.'),
      );
    }
    return ListView.builder(
      key: const ValueKey('chooseStudentView'),
      padding: const EdgeInsets.all(20.0),
      itemCount: state.availableStudents.length,
      itemBuilder: (context, index) {
        final student = state.availableStudents[index];

        final bool hasNoAddress = student.availableAddresses.isEmpty;
        final bool isDoubleBooked =
            student.activeRideId != null && student.activeRideId!.isNotEmpty;
        final bool isTileDisabled = isDoubleBooked || hasNoAddress;

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey[200]!),
          ),
          color: isTileDisabled ? Colors.grey[50] : Colors.white,
          elevation: 0,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              vertical: 8,
              horizontal: 16,
            ),
            enabled: !isTileDisabled,
            leading: CircleAvatar(
              backgroundColor: isTileDisabled
                  ? Colors.grey[300]
                  : AppTheme.accentYellow,
              child: Icon(
                Icons.face,
                color: isTileDisabled ? Colors.grey[500] : AppTheme.primaryBlue,
              ),
            ),
            title: Text(
              student.name,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isTileDisabled ? Colors.grey[400] : AppTheme.primaryBlue,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasNoAddress
                      ? '⚠️ No address profiles configured'
                      : '${student.availableAddresses.length} address profiles configured',
                  style: TextStyle(
                    color: hasNoAddress
                        ? Colors.red[400]
                        : (isDoubleBooked
                              ? Colors.grey[400]
                              : Colors.grey[600]),
                    fontWeight: hasNoAddress
                        ? FontWeight.w500
                        : FontWeight.normal,
                  ),
                ),
                if (isDoubleBooked) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 12,
                          color: Colors.orange.shade800,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Active Journey In Progress',
                          style: TextStyle(
                            color: Colors.orange.shade800,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            trailing: Icon(
              isDoubleBooked
                  ? Icons.lock_outline_rounded
                  : Icons.arrow_forward_ios_rounded,
              size: 16,
              color: isDoubleBooked ? Colors.grey[400] : AppTheme.primaryBlue,
            ),
            onTap: isDoubleBooked
                ? null
                : () => context.read<BookingWizardBloc>().add(
                    BookingStudentSelected(student),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildAddressSelection(
    BuildContext context,
    BookingWizardState state,
  ) {
    final student = state.selectedStudent;
    if (student == null || student.availableAddresses.isEmpty) {
      return const Center(
        child: Text('No addresses found for this student profile.'),
      );
    }

    return ListView.builder(
      key: const ValueKey('chooseAddressView'),
      padding: const EdgeInsets.all(20.0),
      itemCount: student.availableAddresses.length,
      itemBuilder: (context, index) {
        final address = student.availableAddresses[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey[200]!),
          ),
          elevation: 0,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              vertical: 12,
              horizontal: 16,
            ),
            leading: const CircleAvatar(
              backgroundColor: AppTheme.primaryBlue,
              child: Icon(Icons.location_on_outlined, color: Colors.white),
            ),
            title: Text(
              address.label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryBlue,
                fontSize: 16,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                address.fullAddress,
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppTheme.accentYellow,
            ),
            onTap: () {
              context.read<BookingWizardBloc>().add(
                BookingAddressSelected(address),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildRouteSelection(BuildContext context, BookingWizardState state) {
    final String selectedAddress =
        state.selectedAddress?.label ?? 'Selected Address';
    final double distance = state.distanceInKm;

    return Padding(
      key: const ValueKey('chooseRouteView'),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primaryBlue.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.primaryBlue.withValues(alpha: 0.15),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.map_outlined,
                  color: AppTheme.primaryBlue,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Calculated Route Distance',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${distance.toStringAsFixed(1)} km between Home & School',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          Text(
            'Select your direction:',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 12),

          _buildRouteOptionCard(
            context: context,
            title: 'Morning: Home to School',
            subtitle: 'Pickup from location: "$selectedAddress"',
            icon: Icons.wb_sunny_outlined,
            onTap: () => context.read<BookingWizardBloc>().add(
              const BookingRouteSelected('home'),
            ),
          ),
          const SizedBox(height: 16),

          _buildRouteOptionCard(
            context: context,
            title: 'Afternoon: School to Home',
            subtitle: 'Drop-off back safely to: "$selectedAddress"',
            icon: Icons.school_outlined,
            onTap: () => context.read<BookingWizardBloc>().add(
              const BookingRouteSelected('school'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteOptionCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Row(
          children: [
            Icon(icon, size: 40, color: AppTheme.accentYellow),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey[600], fontSize: 13),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildDriverSelection(BuildContext context, BookingWizardState state) {
    if (state.availableDrivers.isEmpty && !state.isLoading) {
      return const Center(
        child: Text('No matching drivers or pooling vehicles found.'),
      );
    }

    return ListView.builder(
      key: const ValueKey('chooseDriverView'),
      padding: const EdgeInsets.all(20.0),
      itemCount: state.availableDrivers.length,
      itemBuilder: (context, index) {
        final driver = state.availableDrivers[index];
        final vehicle =
            driver.vehicleInfo;

        final String vehicleDescription = vehicle != null
            ? '${vehicle.color} ${vehicle.model}'.trim()
            : 'Verified Shuttle Vehicle';

        final String licensePlate = vehicle?.vehicleNo ?? 'No Plate Configured';
        final int seatCapacity = vehicle?.seatCapacity ?? 0;

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.grey[200]!),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
          InkWell(
            onTap: () => context.read<BookingWizardBloc>().add(
              BookingDriverSelected(driver),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.primaryBlue.withValues(
                      alpha: 0.08,
                    ),
                    child: const Icon(
                      Icons
                          .directions_bus_filled_rounded,
                      color: AppTheme.primaryBlue,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          driver.displayName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppTheme.primaryBlue,
                          ),
                        ),
                        const SizedBox(height: 6),

                        Row(
                          children: [
                            Icon(
                              Icons.minor_crash_outlined,
                              size: 15,
                              color: Colors.grey[500],
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                vehicleDescription,
                                style: TextStyle(
                                  color: Colors.grey[700],
                                  fontWeight: FontWeight.w500,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),

                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.grey[300]!),
                              ),
                              child: Text(
                                licensePlate.toUpperCase(),
                                style: TextStyle(
                                  fontFamily: 'Courier',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  color: Colors.grey[800],
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            Icon(
                              Icons.groups_rounded,
                              size: 16,
                              color: Colors.grey[500],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$seatCapacity Seats Max',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const Align(
                    alignment: Alignment.center,
                    child: Padding(
                      padding: EdgeInsets.only(top: 14.0),
                      child: Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: AppTheme.accentYellow,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, thickness: 1, color: Colors.grey[200]),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () => _showDriverDetailsSheet(context, driver),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryBlue,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: const RoundedRectangleBorder(),
              ),
              icon: const Icon(Icons.badge_outlined, size: 18),
              label: const Text(
                'View more details',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
              ),
            ),
          ),
            ],
          ),
        );
      },
    );
  }

  /// UC012 — View Driver Details. Presentation-only: shows the full profile of
  /// a driver already loaded in `availableDrivers` (no extra fetch).
  void _showDriverDetailsSheet(BuildContext context, User driver) {
    final vehicle = driver.vehicleInfo;
    final bloc = context.read<BookingWizardBloc>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.08),
                      child: const Icon(
                        Icons.directions_bus_filled_rounded,
                        color: AppTheme.primaryBlue,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            driver.displayName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _DriverStatusChip(isAvailable: driver.isAvailable ?? false),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _DriverDetailRow(
                  icon: Icons.phone_rounded,
                  label: 'Phone',
                  value: driver.phone.isEmpty ? 'Not provided' : driver.phone,
                  onActionTap: driver.phone.isEmpty
                      ? null
                      : () => _dial(sheetContext, driver.phone),
                  actionIcon: Icons.call_rounded,
                ),
                _DriverDetailRow(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: driver.email.isEmpty ? 'Not provided' : driver.email,
                ),
                _DriverDetailRow(
                  icon: Icons.directions_car_filled_outlined,
                  label: 'Vehicle',
                  value: vehicle != null
                      ? '${vehicle.color} ${vehicle.model}'.trim()
                      : 'Not configured',
                ),
                _DriverDetailRow(
                  icon: Icons.confirmation_number_outlined,
                  label: 'Plate Number',
                  value: vehicle?.vehicleNo.toUpperCase() ?? 'Not configured',
                ),
                _DriverDetailRow(
                  icon: Icons.groups_rounded,
                  label: 'Seat Capacity',
                  value: vehicle != null ? '${vehicle.seatCapacity} seats' : 'Not configured',
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      bloc.add(BookingDriverSelected(driver));
                    },
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text(
                      'Choose this driver',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _dial(BuildContext context, String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No dialer app available.')),
      );
    }
  }

  Widget _buildSummaryConfirmation(
    BuildContext context,
    BookingWizardState state,
  ) {
    return Padding(
      key: const ValueKey('confirmSummaryView'),
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reservation Review',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                children: [
                  _buildSummaryRow(
                    'Student Rider:',
                    state.selectedStudent?.name ?? '',
                  ),
                  _buildSummaryRow(
                    'Target Location:',
                    state.selectedAddress?.label ??
                        '',
                  ),
                  _buildSummaryRow(
                    'Route Configuration:',
                    state.pickupType == 'home'
                        ? 'Home ➔ School'
                        : 'School ➔ Home',
                  ),
                  _buildSummaryRow(
                    'Assigned Driver:',
                    state.selectedDriver?.displayName ?? '',
                  ),
                  if (state.selectedDriver?.vehicleInfo != null)
                    _buildSummaryRow(
                      'Pooling Vehicle:',
                      '${state.selectedDriver!.vehicleInfo!.color} ${state.selectedDriver!.vehicleInfo!.model} (${state.selectedDriver!.vehicleInfo!.vehicleNo})',
                    ),
                  const Spacer(),
                  const Divider(),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Calculated Fare:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '\$${state.calculatedFare.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 22,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () =>
                  context.read<BookingWizardBloc>().add(BookingFormSubmitted()),
              child: const Text(
                'Confirm & Request Placement Seat',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryBlue,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Driver-details sheet helpers (UC012) ─────────────────────────────────────

class _DriverStatusChip extends StatelessWidget {
  final bool isAvailable;
  const _DriverStatusChip({required this.isAvailable});

  @override
  Widget build(BuildContext context) {
    final color = isAvailable ? Colors.green[700]! : Colors.grey[600]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAvailable ? Icons.check_circle_rounded : Icons.do_not_disturb_on_rounded,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            isAvailable ? 'Available' : 'Unavailable',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}

class _DriverDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onActionTap;
  final IconData? actionIcon;

  const _DriverDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onActionTap,
    this.actionIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey[500]),
          const SizedBox(width: 12),
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
          if (onActionTap != null && actionIcon != null)
            IconButton(
              onPressed: onActionTap,
              visualDensity: VisualDensity.compact,
              icon: Icon(actionIcon, size: 18, color: AppTheme.primaryBlue),
            ),
        ],
      ),
    );
  }
}
