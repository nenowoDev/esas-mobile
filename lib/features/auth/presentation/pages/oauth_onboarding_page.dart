import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../blocs/auth_bloc.dart';

enum _OnboardRole { parent, teacher, driver }

class OauthOnboardingPage extends StatefulWidget {
  const OauthOnboardingPage({super.key});

  @override
  State<OauthOnboardingPage> createState() => _OauthOnboardingPageState();
}

class _OauthOnboardingPageState extends State<OauthOnboardingPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  final _vehicleNoController = TextEditingController();
  final _vehicleModelController = TextEditingController();
  final _vehicleColorController = TextEditingController();
  final _seatCapacityController = TextEditingController();

  _OnboardRole _role = _OnboardRole.parent;
  String _email = '';

  @override
  void initState() {
    super.initState();
    final fbUser = fb_auth.FirebaseAuth.instance.currentUser;
    _email = fbUser?.email ?? '';
    if ((fbUser?.displayName ?? '').isNotEmpty) {
      _nameController.text = fbUser!.displayName!;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _vehicleNoController.dispose();
    _vehicleModelController.dispose();
    _vehicleColorController.dispose();
    _seatCapacityController.dispose();
    super.dispose();
  }

  bool get _isDriver => _role == _OnboardRole.driver;

  UserRole get _resolvedRole =>
      _isDriver ? UserRole.driver : UserRole.guardian;

  GuardianRole? get _resolvedGuardianRole {
    switch (_role) {
      case _OnboardRole.parent:
        return GuardianRole.parent;
      case _OnboardRole.teacher:
        return GuardianRole.teacher;
      case _OnboardRole.driver:
        return null;
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    VehicleInfo? vehicleInfo;
    if (_isDriver) {
      vehicleInfo = VehicleInfo(
        vehicleNo: _vehicleNoController.text.trim(),
        model: _vehicleModelController.text.trim(),
        color: _vehicleColorController.text.trim(),
        seatCapacity: int.parse(_seatCapacityController.text.trim()),
      );
    }

    context.read<AuthBloc>().add(
      AuthCompleteOnboardingRequested(
        displayName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        role: _resolvedRole,
        guardianRole: _resolvedGuardianRole,
        vehicleInfo: vehicleInfo,
      ),
    );
  }

  void _cancel() {
    context.read<AuthBloc>().add(AuthLogoutRequested());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Your Profile'),
        automaticallyImplyLeading: false,
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthFailureState) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage),
                backgroundColor: theme.colorScheme.error,
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24.0),
                children: [
                  Text(
                    "You're signed in with Google",
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _email.isNotEmpty
                        ? "Finish setting up your account for $_email."
                        : "Finish setting up your account.",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),

                  Text(
                    "I am a",
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<_OnboardRole>(
                    segments: const [
                      ButtonSegment(
                        value: _OnboardRole.parent,
                        label: Text('Parent'),
                        icon: Icon(Icons.family_restroom),
                      ),
                      ButtonSegment(
                        value: _OnboardRole.teacher,
                        label: Text('Teacher'),
                        icon: Icon(Icons.school),
                      ),
                      ButtonSegment(
                        value: _OnboardRole.driver,
                        label: Text('Driver'),
                        icon: Icon(Icons.local_taxi),
                      ),
                    ],
                    selected: {_role},
                    onSelectionChanged: isLoading
                        ? null
                        : (sel) => setState(() => _role = sel.first),
                  ),
                  const SizedBox(height: 24),

                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Name required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone),
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Phone number required'
                        : null,
                  ),

                  if (_isDriver) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.0),
                      child: Divider(),
                    ),
                    Text(
                      "Vehicle Specification Info",
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _vehicleNoController,
                      decoration: const InputDecoration(
                        labelText: 'Plate Number',
                        prefixIcon: Icon(Icons.pin),
                      ),
                      validator: (v) => _isDriver && (v == null || v.isEmpty)
                          ? 'Plate info required'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _vehicleModelController,
                      decoration: const InputDecoration(
                        labelText: 'Car Model (e.g. Toyota Prius)',
                        prefixIcon: Icon(Icons.time_to_leave),
                      ),
                      validator: (v) => _isDriver && (v == null || v.isEmpty)
                          ? 'Model required'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _vehicleColorController,
                      decoration: const InputDecoration(
                        labelText: 'Color',
                        prefixIcon: Icon(Icons.color_lens),
                      ),
                      validator: (v) => _isDriver && (v == null || v.isEmpty)
                          ? 'Color required'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _seatCapacityController,
                      decoration: const InputDecoration(
                        labelText: 'Max Passenger Capacity',
                        prefixIcon: Icon(Icons.event_seat),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => _isDriver && int.tryParse(v ?? '') == null
                          ? 'Enter valid number'
                          : null,
                    ),
                  ],

                  const SizedBox(height: 40),

                  isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Create Account',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: isLoading ? null : _cancel,
                    child: const Text('Cancel and sign out'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
