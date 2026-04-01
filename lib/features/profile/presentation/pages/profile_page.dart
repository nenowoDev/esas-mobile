import 'package:esas_mobile/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:esas_mobile/shared/domain/entities/user.dart';
import 'package:esas_mobile/shared/domain/entities/address_profile.dart';
import 'package:esas_mobile/shared/domain/entities/location.dart' as domain_loc;
import '../widgets/map_picker_dialog.dart';

class ProfilePage extends StatefulWidget {
  final String userId;

  const ProfilePage({super.key, required this.userId});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _labelController;
  late TextEditingController _addressController;

  late TextEditingController _vehicleNoController;
  late TextEditingController _modelController;
  late TextEditingController _colorController;
  late TextEditingController _seatController;

  bool _isInitialized = false;
  User? _currentUser;

  LatLng _selectedLatLng = const LatLng(3.1390, 101.6869);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _labelController = TextEditingController(text: 'Home Address');
    _addressController = TextEditingController();
    _vehicleNoController = TextEditingController();
    _modelController = TextEditingController();
    _colorController = TextEditingController();
    _seatController = TextEditingController();

    context.read<ProfileBloc>().add(LoadUserProfileEvent(widget.userId));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _labelController.dispose();
    _addressController.dispose();
    _vehicleNoController.dispose();
    _modelController.dispose();
    _colorController.dispose();
    _seatController.dispose();
    super.dispose();
  }

  void _initializeControllers(User user) {
    _currentUser = user;
    _nameController.text = user.displayName;
    _phoneController.text = user.phone;

    final saved = user.savedHomeAddress;
    if (saved != null) {
      _labelController.text = saved.label;
      _addressController.text = saved.fullAddress;
      _selectedLatLng = LatLng(
        saved.location.latitude,
        saved.location.longitude,
      );
    } else {
      _labelController.text = _defaultAddressLabel(user.displayName);
    }

    final v = user.vehicleInfo;
    if (v != null) {
      _vehicleNoController.text = v.vehicleNo;
      _modelController.text = v.model;
      _colorController.text = v.color;
      _seatController.text = v.seatCapacity.toString();
    }
    _isInitialized = true;
  }

  String _defaultAddressLabel(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? 'My Address' : "$trimmed's Address";
  }

  Future<void> _openMapPopup() async {
    debugPrint("=== [PROFILE PAGE] Opening Map Popup modal... ===");

    final PlaceSuggestion? pickedPlace = await Navigator.of(context)
        .push<PlaceSuggestion>(
          MaterialPageRoute<PlaceSuggestion>(
            fullscreenDialog: true,
            builder: (context) =>
                MapPickerDialog(initialPosition: _selectedLatLng),
          ),
        );

    if (pickedPlace != null) {
      debugPrint("=== [PROFILE PAGE] Caught propagated data! ===");
      debugPrint(
        "Propagating to field view controller: ${pickedPlace.description}",
      );

      setState(() {
        _selectedLatLng = pickedPlace.coordinates;

        _addressController.text = pickedPlace.description;

        if (pickedPlace.description.toLowerCase().contains('school')) {
          _labelController.text = 'School Address';
        } else if (_labelController.text.trim().isEmpty) {
          _labelController.text = _defaultAddressLabel(
            _currentUser?.displayName ?? '',
          );
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
      ),
      body: BlocConsumer<ProfileBloc, ProfileState>(
        listener: (context, state) {
          if (state is ProfileLoaded) {
            if (!_isInitialized) {
              setState(() {
                _initializeControllers(state.user);
              });
            }
          } else if (state is ProfileActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.green,
              ),
            );
            context.read<ProfileBloc>().add(
              LoadUserProfileEvent(widget.userId),
            );
            setState(() => _isInitialized = false);
          } else if (state is ProfileError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is ProfileLoading && !_isInitialized) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_currentUser == null) {
            return const Center(child: Text('Preparing profile data...'));
          }

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProfileHeader(_currentUser!),
                      const SizedBox(height: 24),
                      const Text(
                        'Personal Information',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Divider(),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Display Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) => value == null || value.isEmpty
                            ? 'Name cannot be empty'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _phoneController,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.phone,
                        validator: (value) => value == null || value.isEmpty
                            ? 'Phone number cannot be empty'
                            : null,
                      ),
                      const SizedBox(height: 24),

                      if (_currentUser!.role == UserRole.guardian &&
                          _currentUser!.guardianRole == GuardianRole.parent) ...[
                        const Text(
                          'Guardian Location Settings',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(),
                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _labelController,
                          decoration: const InputDecoration(
                            labelText: 'Address Type / Label',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Label tag cannot be empty'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        TextFormField(
                          controller: _addressController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Full Destination Address',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Address text field cannot be empty'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            side: BorderSide(color: Colors.grey.shade300),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  color: Colors.redAccent,
                                  size: 36,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Selected Coordinates:',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Lat: ${_selectedLatLng.latitude.toStringAsFixed(5)}, Lng: ${_selectedLatLng.longitude.toStringAsFixed(5)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _openMapPopup,
                                  icon: const Icon(Icons.map, size: 16),
                                  label: const Text('Open Map'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _saveHomeAddress,
                          icon: const Icon(Icons.home_work),
                          label: const Text('Save Address Configuration'),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            backgroundColor: Colors.blueAccent,
                            foregroundColor: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 32),
                      ],

                      if (_currentUser!.role == UserRole.driver) ...[
                        const Text(
                          'Vehicle Information',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Divider(),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _vehicleNoController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Vehicle Plate No.',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Plate number cannot be empty'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _modelController,
                          decoration: const InputDecoration(
                            labelText: 'Model',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Model cannot be empty'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _colorController,
                          decoration: const InputDecoration(
                            labelText: 'Color',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Color cannot be empty'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _seatController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Seat Capacity',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) {
                            final n = int.tryParse((v ?? '').trim());
                            return (n == null || n <= 0)
                                ? 'Enter a valid seat count'
                                : null;
                          },
                        ),
                        const SizedBox(height: 32),
                      ],

                      ElevatedButton(
                        onPressed: _updateProfileFields,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size.fromHeight(50),
                        ),
                        child: const Text(
                          'Save Personal Profile Changes',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (state is ProfileLoading)
                Container(
                  color: Colors.black12,
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProfileHeader(User user) {
    return Center(
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: Colors.blue.shade100,
            child: Text(
              user.displayName.isNotEmpty
                  ? user.displayName.substring(0, 1).toUpperCase()
                  : 'U',
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            user.email,
            style: const TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Chip(
            label: Text(
              user.role == UserRole.guardian
                  ? 'Guardian (${user.guardianRole?.name.toUpperCase()})'
                  : user.role.name.toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.blue.shade50,
          ),
        ],
      ),
    );
  }

  void _updateProfileFields() {
    if (_formKey.currentState!.validate() && _currentUser != null) {
      VehicleInfo? vehicle = _currentUser!.vehicleInfo;
      if (_currentUser!.role == UserRole.driver) {
        vehicle = VehicleInfo(
          vehicleNo: _vehicleNoController.text.trim(),
          model: _modelController.text.trim(),
          color: _colorController.text.trim(),
          seatCapacity: int.tryParse(_seatController.text.trim()) ??
              (_currentUser!.vehicleInfo?.seatCapacity ?? 4),
        );
      }

      final updatedUser = User(
        id: _currentUser!.id,
        role: _currentUser!.role,
        guardianRole: _currentUser!.guardianRole,
        status: _currentUser!.status,
        displayName: _nameController.text.trim(),
        email: _currentUser!.email,
        phone: _phoneController.text.trim(),
        createdAt: _currentUser!.createdAt,
        vehicleInfo: vehicle,
        isAvailable: _currentUser!.isAvailable,
        activeRideId: _currentUser!.activeRideId,
        currentLocation: _currentUser!.currentLocation,
      );
      context.read<ProfileBloc>().add(
        UpdateGenericProfileFieldsEvent(updatedUser),
      );
    }
  }

  void _saveHomeAddress() {
    if (_addressController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please write an address value before attempting to save.',
          ),
        ),
      );
      return;
    }

    if (_currentUser != null) {
      final homeAddressPayload = AddressProfile(
        id: 'home_${_currentUser!.id}',
        label: _labelController.text.trim().isEmpty
            ? _defaultAddressLabel(_currentUser!.displayName)
            : _labelController.text.trim(),
        fullAddress: _addressController.text.trim(),
        location: domain_loc.Location(
          latitude: _selectedLatLng.latitude,
          longitude: _selectedLatLng.longitude,
        ),
        parentId: _currentUser!.id,
      );

      context.read<ProfileBloc>().add(
        SaveParentHomeAddressEvent(
          parentId: _currentUser!.id,
          homeAddress: homeAddressPayload,
        ),
      );
    }
  }
}
