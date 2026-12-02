import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../models/service_provider.dart';
import '../../services/service_provider_service.dart';
import '../../services/storage_service.dart';
import '../../widgets/app_scaffold.dart';
import '../../widgets/snackbar_helper.dart';
import '../map_picker.dart';

class ProviderEditProfilePage extends StatefulWidget {
  final ServiceProvider provider;
  final bool isEmbedded;
  final ValueChanged<ServiceProvider>? onProfileUpdated;

  const ProviderEditProfilePage({
    super.key,
    required this.provider,
    this.isEmbedded = false,
    this.onProfileUpdated,
  });

  @override
  State<ProviderEditProfilePage> createState() => _ProviderEditProfilePageState();
}

class _ProviderEditProfilePageState extends State<ProviderEditProfilePage> {
  final ServiceProviderService _service = ServiceProviderService();
  final StorageService _storage = StorageService();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _businessNameController;
  late TextEditingController _descriptionController;
  late TextEditingController _addressController;
  late TextEditingController _cityController;
  late TextEditingController _phoneController;
  late TextEditingController _openingHoursController;

  late double _lat;
  late double _lon;
  late String _priceRange;
  late Set<String> _selectedFacilities;
  late List<String> _images;

  bool _saving = false;
  bool _uploadingPhoto = false;

  static const List<String> _facilityOptions = [
    'Free WiFi',
    'Swimming Pool',
    'Restaurant & Bar',
    'Free Breakfast',
    'Spa & Wellness',
    'Airport Shuttle',
    '4WD Vehicle',
    'English Speaking Guide',
    'Parking',
    'Traditional Coffee Ceremony',
    'Live Cultural Music',
  ];

  @override
  void initState() {
    super.initState();
    _businessNameController = TextEditingController(text: widget.provider.businessName);
    _descriptionController = TextEditingController(text: widget.provider.description);
    _addressController = TextEditingController(text: widget.provider.address);
    _cityController = TextEditingController(text: widget.provider.city);
    _phoneController = TextEditingController(text: widget.provider.phone);
    _openingHoursController = TextEditingController(text: widget.provider.openingHours);
    _lat = widget.provider.latitude;
    _lon = widget.provider.longitude;
    _priceRange = widget.provider.priceRange.isNotEmpty ? widget.provider.priceRange : r'$$';
    _selectedFacilities = widget.provider.facilities.toSet();
    _images = List<String>.from(widget.provider.images);
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _descriptionController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _phoneController.dispose();
    _openingHoursController.dispose();
    super.dispose();
  }

  Future<void> _uploadBusinessPhoto() async {
    try {
      final file = await _storage.pickImage();
      if (file == null) return;
      setState(() => _uploadingPhoto = true);
      final url = await _storage.uploadProviderPhoto(widget.provider.id, file);
      if (!mounted) return;
      setState(() {
        _images.add(url);
        _uploadingPhoto = false;
      });
      SnackbarHelper.show(context, 'Photo uploaded! Remember to tap Save Changes.');
    } catch (e) {
      if (mounted) {
        setState(() => _uploadingPhoto = false);
        SnackbarHelper.show(context, 'Photo upload failed: $e');
      }
    }
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => MapPickerPage(
          initialPosition: LatLng(_lat, _lon),
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        _lat = picked.latitude;
        _lon = picked.longitude;
      });
      SnackbarHelper.show(context, 'GPS location updated! Tap Save Changes to persist.');
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final updatedProvider = widget.provider.copyWith(
        businessName: _businessNameController.text.trim(),
        description: _descriptionController.text.trim(),
        address: _addressController.text.trim(),
        city: _cityController.text.trim(),
        phone: _phoneController.text.trim(),
        openingHours: _openingHoursController.text.trim(),
        latitude: _lat,
        longitude: _lon,
        priceRange: _priceRange,
        facilities: _selectedFacilities.toList(),
        images: _images,
      );

      await _service.updateServiceProvider(updatedProvider);
      widget.onProfileUpdated?.call(updatedProvider);

      if (mounted) {
        SnackbarHelper.show(context, 'Business profile updated successfully!');
        if (!widget.isEmbedded && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.show(context, 'Error updating profile: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Header
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: Colors.teal.shade100,
                    child: Text(
                      widget.provider.typeIcon,
                      style: const TextStyle(fontSize: 44),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.provider.typeDisplayName,
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Business Gallery Photos
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Business Photos',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                OutlinedButton.icon(
                  icon: _uploadingPhoto
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.add_a_photo_outlined, size: 16),
                  label: Text(_uploadingPhoto ? 'Uploading...' : 'Add Photo'),
                  onPressed: _uploadingPhoto ? null : _uploadBusinessPhoto,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_images.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Text(
                  'No photos added yet. Upload real photos of your venue, rooms, dining, or vehicles so tourists trust your listing.',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
              )
            else
              SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _images.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            _images[idx],
                            width: 140,
                            height: 110,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 140,
                              height: 110,
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.broken_image),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: InkWell(
                            onTap: () => setState(() => _images.removeAt(idx)),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.black54,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.close, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            const SizedBox(height: 20),

            // Business Information
            const Text(
              'Business Information',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _businessNameController,
              decoration: const InputDecoration(
                labelText: 'Business Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.business),
              ),
              validator: (value) => value?.trim().isEmpty ?? true ? 'Business name is required' : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              validator: (value) => value?.trim().isEmpty ?? true ? 'Description is required' : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(
                labelText: 'Address',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_on),
              ),
              validator: (value) => value?.trim().isEmpty ?? true ? 'Address is required' : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _cityController,
              decoration: const InputDecoration(
                labelText: 'City',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_city),
              ),
              validator: (value) => value?.trim().isEmpty ?? true ? 'City is required' : null,
            ),
            const SizedBox(height: 14),

            // GPS Map Coordinate Picker
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: Colors.grey.shade400),
              ),
              leading: Icon(Icons.my_location, color: Colors.teal.shade700),
              title: const Text('Business GPS Pin', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              subtitle: Text('${_lat.toStringAsFixed(5)}, ${_lon.toStringAsFixed(5)}', style: const TextStyle(fontSize: 12)),
              trailing: TextButton(
                onPressed: _pickLocation,
                child: const Text('Update Pin'),
              ),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone Number',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              validator: (value) => value?.trim().isEmpty ?? true ? 'Phone number is required' : null,
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _openingHoursController,
              decoration: const InputDecoration(
                labelText: 'Opening Hours',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.access_time),
                hintText: 'e.g., 9:00 AM - 10:00 PM',
              ),
            ),
            const SizedBox(height: 14),

            DropdownButtonFormField<String>(
              initialValue: const [r'$', r'$$', r'$$$', r'$$$$'].contains(_priceRange) ? _priceRange : r'$$',
              decoration: const InputDecoration(
                labelText: 'Price Tier',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.sell_outlined),
              ),
              items: const [
                DropdownMenuItem(value: r'$', child: Text(r'$ — Budget Friendly')),
                DropdownMenuItem(value: r'$$', child: Text(r'$$ — Mid Range')),
                DropdownMenuItem(value: r'$$$', child: Text(r'$$$ — Upscale')),
                DropdownMenuItem(value: r'$$$$', child: Text(r'$$$$ — Luxury')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _priceRange = v);
              },
            ),
            const SizedBox(height: 18),

            const Text(
              'Facilities & Amenities',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _facilityOptions.map((fac) {
                final selected = _selectedFacilities.contains(fac);
                return FilterChip(
                  label: Text(fac, style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  onSelected: (on) {
                    setState(() {
                      if (on) {
                        _selectedFacilities.add(fac);
                      } else {
                        _selectedFacilities.remove(fac);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Current Status Display
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Rating: ${widget.provider.rating.toStringAsFixed(1)} (${widget.provider.reviewCount} reviews)',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.verified, color: Colors.blue, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Status: ${widget.provider.approvalStatus.toUpperCase()}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: widget.provider.isApproved ? Colors.green : Colors.orange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Save Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.isEmbedded) {
      return Scaffold(body: body);
    }

    return AppScaffold(
      title: 'Edit Profile',
      body: body,
    );
  }
}