import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/practitioner_models.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';

class GalleryProfileScreen extends StatefulWidget {
  final PortalState state;

  const GalleryProfileScreen({super.key, required this.state});

  @override
  State<GalleryProfileScreen> createState() => _GalleryProfileScreenState();
}

class _GalleryProfileScreenState extends State<GalleryProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _headlineCtrl;
  late TextEditingController _bioCtrl;
  late TextEditingController _locationCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _googleReviewCtrl;
  late String _serviceMode;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    final p = widget.state.profile;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _headlineCtrl = TextEditingController(text: p?.headline ?? '');
    _bioCtrl = TextEditingController(text: p?.bio ?? '');
    _locationCtrl = TextEditingController(text: p?.location ?? '');
    _phoneCtrl = TextEditingController(text: p?.phone ?? '');
    _googleReviewCtrl = TextEditingController(text: p?.googleReviewUrl ?? '');
    _serviceMode = p?.serviceMode ?? 'clinic';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _headlineCtrl.dispose();
    _bioCtrl.dispose();
    _locationCtrl.dispose();
    _phoneCtrl.dispose();
    _googleReviewCtrl.dispose();
    super.dispose();
  }

  Future<void> _uploadGalleryPhoto() async {
    final p = widget.state.profile;
    if (p == null) return;
    final maxImages = p.capabilities.maxGalleryImages;
    if (maxImages != null && p.gallery.length >= maxImages) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo gallery limit ($maxImages) reached for your ${p.plan} plan.')),
      );
      return;
    }

    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1600);
    if (file == null) return;

    setState(() => _uploading = true);
    try {
      final url = await widget.state.api.uploadMedia(file.path, p.id);
      if (url.isNotEmpty) {
        final next = [
          ...p.gallery,
          GalleryItem(id: 'gal-${DateTime.now().millisecondsSinceEpoch}', url: url),
        ];
        await widget.state.updateProfile({'gallery': next.map((e) => e.toJson()).toList()});
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo added to gallery!')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removeGalleryPhoto(String id) async {
    final p = widget.state.profile;
    if (p == null) return;
    final next = p.gallery.where((g) => g.id != id).toList();
    try {
      await widget.state.updateProfile({'gallery': next.map((e) => e.toJson()).toList()});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _saveProfile() async {
    try {
      await widget.state.updateProfile({
        'name': _nameCtrl.text.trim(),
        'headline': _headlineCtrl.text.trim(),
        'bio': _bioCtrl.text.trim(),
        'location': _locationCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'googleReviewUrl': _googleReviewCtrl.text.trim(),
        'serviceMode': _serviceMode,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile details saved!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final gallery = widget.state.profile?.gallery ?? const <GalleryItem>[];

    return AppPageContainer(
      children: [
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Work & Studio Gallery', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: _uploading ? null : _uploadGalleryPhoto,
                      icon: _uploading
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.add_photo_alternate_outlined, size: 18),
                      label: Text(_uploading ? 'Uploading...' : 'Add Photo'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (gallery.isEmpty)
                  Text('No gallery photos uploaded yet.', style: TextStyle(color: cs.onSurfaceVariant))
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: gallery.length,
                    itemBuilder: (_, idx) {
                      final item = gallery[idx];
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(item.url, fit: BoxFit.cover),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: InkWell(
                              onTap: () => _removeGalleryPhoto(item.id),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                child: const Icon(Icons.close, size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: cs.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Public Profile Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Business / Practitioner Name')),
                const SizedBox(height: 12),
                TextField(controller: _headlineCtrl, decoration: const InputDecoration(labelText: 'Headline / Specialty')),
                const SizedBox(height: 12),
                TextField(
                  controller: _bioCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'About & Bio'),
                ),
                const SizedBox(height: 12),
                TextField(controller: _locationCtrl, decoration: const InputDecoration(labelText: 'Address / Location')),
                const SizedBox(height: 12),
                TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Contact Phone / WhatsApp')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _serviceMode,
                  decoration: const InputDecoration(labelText: 'Service Mode'),
                  items: const [
                    DropdownMenuItem(value: 'clinic', child: Text('In-Clinic / Studio / Office')),
                    DropdownMenuItem(value: 'home-visit', child: Text('Home Visits / Mobile Service')),
                    DropdownMenuItem(value: 'online', child: Text('Online / Remote Only')),
                    DropdownMenuItem(value: 'hybrid', child: Text('Hybrid (In-Person + Online)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _serviceMode = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _googleReviewCtrl,
                  decoration: const InputDecoration(labelText: 'Google Reviews Link'),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: widget.state.isBusy ? null : _saveProfile,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save Profile Changes'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
