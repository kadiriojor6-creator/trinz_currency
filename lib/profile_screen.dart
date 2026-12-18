import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'api_service.dart';
import 'theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _fullName = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _country = TextEditingController();
  String _dob = '';
  Uint8List? _photo;
  bool _photoBusy = false;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
    _loadPhoto();
  }

  @override
  void dispose() {
    _fullName.dispose();
    _phone.dispose();
    _country.dispose();
    super.dispose();
  }

  void _fill(Map<String, dynamic> p) {
    _fullName.text = (p['full_name'] as String?) ?? '';
    _phone.text = (p['phone'] as String?) ?? '';
    _country.text = (p['country'] as String?) ?? '';
    _dob = (p['date_of_birth'] as String?) ?? '';
  }

  Future<void> _load() async {
    try {
      final data = await ApiService.instance.request('GET', '/profile');
      if (!mounted) return;
      setState(() {
        _fill(data['profile'] as Map<String, dynamic>);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Something went wrong. Please try again.';
        _loading = false;
      });
    }
  }

  Future<void> _loadPhoto() async {
    try {
      final data = await ApiService.instance.request('GET', '/profile/photo');
      if (data['has_photo'] == true) {
        final bytes = base64Decode(data['image_base64'] as String);
        if (!mounted) return;
        setState(() => _photo = bytes);
      }
    } catch (_) {
      // No picture yet, or storage is not ready. The letter circle stays.
    }
  }

  Future<void> _pickPhoto() async {
    if (_photoBusy) return;
    setState(() {
      _photoBusy = true;
      _error = null;
      _message = null;
    });
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 85,
      );
      if (picked == null) {
        if (mounted) setState(() => _photoBusy = false);
        return;
      }
      final bytes = await picked.readAsBytes();
      if (bytes.length > 1500000) {
        if (!mounted) return;
        setState(() {
          _photoBusy = false;
          _error = 'The picture is too big. Choose a smaller one.';
        });
        return;
      }
      await ApiService.instance.request(
        'POST',
        '/profile/photo',
        {'image_base64': base64Encode(bytes)},
      );
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _photoBusy = false;
        _message = 'Picture saved.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _photoBusy = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      final why = e.toString();
      setState(() {
        _photoBusy = false;
        _error = 'Could not choose the picture. Reason: ${why.length > 160 ? why.substring(0, 160) : why}';
      });
    }
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final latest = DateTime(now.year - 18, now.month, now.day);
    var initial = latest;
    final parsed = DateTime.tryParse(_dob);
    if (parsed != null && !parsed.isAfter(latest)) initial = parsed;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: latest,
      helpText: 'Date of birth',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dob = '${picked.year}-${_two(picked.month)}-${_two(picked.day)}';
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      final data = await ApiService.instance.request('POST', '/profile', {
        'full_name': _fullName.text.trim(),
        'date_of_birth': _dob,
        'phone': _phone.text.trim(),
        'country': _country.text.trim(),
      });
      if (!mounted) return;
      setState(() {
        _fill(data['profile'] as Map<String, dynamic>);
        _busy = false;
        _message = 'Profile saved.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  Widget _avatar(String initial) {
    final photo = _photo;
    return Center(
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _photoBusy ? null : _pickPhoto,
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            CircleAvatar(
              radius: 48,
              backgroundColor: TrinzColors.purple,
              backgroundImage: photo == null ? null : MemoryImage(photo),
              child: photo == null
                  ? Text(
                      initial,
                      style: const TextStyle(
                        color: TrinzColors.gold,
                        fontSize: 38,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
            CircleAvatar(
              radius: 16,
              backgroundColor: TrinzColors.gold,
              child: _photoBusy
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.camera_alt,
                      size: 18,
                      color: TrinzColors.darkBlue,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user.displayName;
    final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
    return Scaffold(
      appBar: AppBar(title: const Text('My profile')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _avatar(initial),
                          TextButton(
                            onPressed: _photoBusy ? null : _pickPhoto,
                            child: const Text('Choose picture'),
                          ),
                          Text(
                            name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.user.email,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 24),
                          TextField(
                            controller: _fullName,
                            maxLength: 100,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Full name',
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _pickDate,
                            icon: const Icon(Icons.cake),
                            label: Text(
                              _dob.isEmpty
                                  ? 'Date of birth (tap to choose)'
                                  : 'Date of birth: $_dob',
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: Text(
                              'You must be 18 or older.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Phone number',
                              helperText: 'Example: +2348012345678',
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _country,
                            maxLength: 60,
                            decoration: const InputDecoration(
                              labelText: 'Country',
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ],
                          if (_message != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _message!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.green),
                            ),
                          ],
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _busy ? null : _save,
                            child: _busy
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Save profile'),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Your date of birth and phone number are private. '
                            'Other users never see them. SIMULATED MONEY ONLY.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}