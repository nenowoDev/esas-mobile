import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import '../blocs/auth_bloc.dart';

class RegisterPage extends StatefulWidget {
  final String rolePath;

  const RegisterPage({super.key, required this.rolePath});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  final _vehicleNoController = TextEditingController();
  final _vehicleModelController = TextEditingController();
  final _vehicleColorController = TextEditingController();
  final _seatCapacityController = TextEditingController();

  UserRole get _resolvedRole {
    if (widget.rolePath == 'driver') return UserRole.driver;
    return UserRole.guardian;
  }

  GuardianRole? get _resolvedGuardianRole {
    if (widget.rolePath == 'parent') return GuardianRole.parent;
    if (widget.rolePath == 'teacher') return GuardianRole.teacher;
    return null;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _vehicleNoController.dispose();
    _vehicleModelController.dispose();
    _vehicleColorController.dispose();
    _seatCapacityController.dispose();
    super.dispose();
  }

  void _submitRegistration() {
    if (_formKey.currentState!.validate()) {
      VehicleInfo? vehicleInfo;

      if (_resolvedRole == UserRole.driver) {
        vehicleInfo = VehicleInfo(
          vehicleNo: _vehicleNoController.text.trim(),
          model: _vehicleModelController.text.trim(),
          color: _vehicleColorController.text.trim(),
          seatCapacity: int.parse(_seatCapacityController.text.trim()),
        );
      }

      context.read<AuthBloc>().add(
        AuthRegisterRequested(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
          displayName: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          role: _resolvedRole,
          guardianRole: _resolvedGuardianRole,
          vehicleInfo: vehicleInfo,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = _resolvedRole == UserRole.driver;

    return Scaffold(
      appBar: AppBar(
        title: Text('Register as ${widget.rolePath.toUpperCase()}'),
      ),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthFailureState) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          return SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24.0),
                children: [
                  Text(
                    "Create your Profile",
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),

                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (v) => v!.isEmpty ? 'Name required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.email),
                    ),
                    validator: (v) =>
                        v!.contains('@') ? null : 'Invalid email Address',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone),
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (v) =>
                        v!.isEmpty ? 'Phone number required' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock),
                    ),
                    obscureText: true,
                    validator: (v) => v!.length < 6
                        ? 'Password must be >= 6 characters'
                        : null,
                  ),

                  if (isDriver) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.0),
                      child: Divider(),
                    ),
                    Text(
                      "Vehicle Specification Info",
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
                      validator: (v) =>
                          isDriver && v!.isEmpty ? 'Plate info required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _vehicleModelController,
                      decoration: const InputDecoration(
                        labelText: 'Car Model (e.g. Toyota Prius)',
                        prefixIcon: Icon(Icons.time_to_leave),
                      ),
                      validator: (v) =>
                          isDriver && v!.isEmpty ? 'Model required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _vehicleColorController,
                      decoration: const InputDecoration(
                        labelText: 'Color',
                        prefixIcon: Icon(Icons.color_lens),
                      ),
                      validator: (v) =>
                          isDriver && v!.isEmpty ? 'Color required' : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _seatCapacityController,
                      decoration: const InputDecoration(
                        labelText: 'Max Passenger Capacity',
                        prefixIcon: Icon(Icons.event_seat),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) =>
                          isDriver && (int.tryParse(v ?? '') == null)
                          ? 'Enter valid number'
                          : null,
                    ),
                  ],

                  const SizedBox(height: 40),

                  state is AuthLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton(
                          onPressed: _submitRegistration,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Submit Application',
                            style: TextStyle(fontSize: 16),
                          ),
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
