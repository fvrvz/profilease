import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/practitioner_models.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';
import '../ui/shadcn_ui.dart';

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
  bool _uploadingAvatar = false;
  bool _saving = false;
  bool _justSaved = false;

  static const _serviceModeOptions = <ShadSelectOption<String>>[
    ShadSelectOption(value: 'clinic', label: 'In-Clinic / Studio / Office'),
    ShadSelectOption(value: 'home-visit', label: 'Home Visits / Mobile Service'),
    ShadSelectOption(value: 'online', label: 'Online / Remote Only'),
    ShadSelectOption(value: 'hybrid', label: 'Hybrid (In-Person + Online)'),
  ];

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

  Future<void> _updateAvatar() async {
    final p = widget.state.profile;
    if (p == null) return;
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1024);
    if (file == null) return;

    setState(() => _uploadingAvatar = true);
    try {
      final url = await widget.state.api.uploadMedia(file.path, p.id, folder: 'avatar');
      if (url.isNotEmpty) {
        await widget.state.updateProfile({'avatarUrl': url});
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile photo updated!')));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  Future<void> _uploadGalleryPhoto() async {
    final p = widget.state.profile;
    if (p == null) return;
    final maxImages = p.capabilities.maxGalleryImages;
    final remaining = maxImages != null ? maxImages - p.gallery.length : null;
    if (remaining != null && remaining <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Photo gallery limit ($maxImages) reached for your ${p.plan} plan.')),
      );
      return;
    }

    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 85, maxWidth: 1600);
    if (files.isEmpty) return;

    final toUpload = (remaining != null && files.length > remaining) ? files.take(remaining).toList() : files;
    final truncated = remaining != null && files.length > remaining;

    setState(() => _uploading = true);
    try {
      final uploaded = <GalleryItem>[];
      for (final file in toUpload) {
        final url = await widget.state.api.uploadMedia(file.path, p.id, folder: 'gallery');
        if (url.isNotEmpty) {
          uploaded.add(
            GalleryItem(id: 'gal-${DateTime.now().millisecondsSinceEpoch}-${uploaded.length}', url: url),
          );
        }
      }
      if (uploaded.isNotEmpty) {
        final next = [...p.gallery, ...uploaded];
        await widget.state.updateProfile({'gallery': next.map((e) => e.toJson()).toList()});
        if (mounted) {
          final msg = truncated
              ? 'Uploaded ${uploaded.length} photo(s) (limit $maxImages reached for ${p.plan} plan).'
              : 'Added ${uploaded.length} photo(s) to gallery!';
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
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
    if (_saving) return;
    setState(() {
      _saving = true;
      _justSaved = false;
    });
    try {
      await widget.state.updateProfile({
        'name': _nameCtrl.text.trim(),
        'headline': _headlineCtrl.text.trim(),
        'bio': _bioCtrl.text.trim(),
        'location': _locationCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'googleReviewsUrl': _googleReviewCtrl.text.trim(),
        'serviceMode': _serviceMode,
      });
      if (mounted) {
        setState(() {
          _saving = false;
          _justSaved = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile details saved!')),
        );
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _justSaved = false);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final p = widget.state.profile;
    final gallery = p?.gallery ?? const <GalleryItem>[];
    final maxGal = p?.capabilities.maxGalleryImages;

    return AppPageContainer(
      children: [
        FadeSlideIn(
          index: 0,
          child: ShadCard(
            child: Row(
              children: [
                ShadAvatar(
                  imageUrl: p?.avatarUrl,
                  initials: (p?.name.isNotEmpty ?? false) ? p!.name[0].toUpperCase() : 'P',
                  size: 56,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Profile Photo',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: s.textPrimary)),
                      Text('Auto-optimized for fast loading',
                          style: TextStyle(fontSize: 12, color: s.textMuted)),
                    ],
                  ),
                ),
                ShadButton(
                  label: _uploadingAvatar ? 'Saving...' : 'Change',
                  icon: Icons.camera_alt_outlined,
                  variant: ShadButtonVariant.outline,
                  compact: true,
                  loading: _uploadingAvatar,
                  onPressed: _updateAvatar,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          index: 1,
          child: ShadCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Work & Studio Gallery',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: s.textPrimary)),
                          Text(
                            maxGal != null ? '${gallery.length} of $maxGal photos' : '${gallery.length} photos',
                            style: TextStyle(fontSize: 12, color: s.textMuted),
                          ),
                        ],
                      ),
                    ),
                    ShadButton(
                      label: _uploading ? 'Uploading...' : 'Add Photo',
                      icon: Icons.add_photo_alternate_outlined,
                      variant: ShadButtonVariant.outline,
                      compact: true,
                      loading: _uploading,
                      onPressed: _uploadGalleryPhoto,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (gallery.isEmpty)
                  Text('No gallery photos uploaded yet.', style: TextStyle(fontSize: 12.5, color: s.textMuted))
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
                            child: CachedNetworkImage(
                              imageUrl: item.url,
                              fit: BoxFit.cover,
                              placeholder: (_, _) => Container(color: s.bg),
                              errorWidget: (_, _, _) => Container(
                                color: s.bg,
                                alignment: Alignment.center,
                                child: Icon(Icons.broken_image_outlined, color: s.textMuted, size: 20),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => _removeGalleryPhoto(item.id),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                child: const Icon(Icons.close, size: 13, color: Colors.white),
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
        FadeSlideIn(
          index: 1,
          child: ShadCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Public Profile Details',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: s.textPrimary)),
                const SizedBox(height: 14),
                ShadInput(label: 'Business / Practitioner Name', controller: _nameCtrl),
                const SizedBox(height: 12),
                ShadInput(label: 'Headline / Specialty', controller: _headlineCtrl),
                const SizedBox(height: 12),
                ShadInput(label: 'About & Bio', controller: _bioCtrl, maxLines: 4),
                const SizedBox(height: 12),
                ShadInput(label: 'Address / Location', controller: _locationCtrl),
                const SizedBox(height: 12),
                ShadInput(label: 'Contact Phone / WhatsApp', controller: _phoneCtrl),
                const SizedBox(height: 12),
                ShadSelect<String>(
                  label: 'Service Mode',
                  value: _serviceModeOptions.any((o) => o.value == _serviceMode) ? _serviceMode : 'clinic',
                  options: _serviceModeOptions,
                  onChanged: (v) => setState(() => _serviceMode = v),
                ),
                const SizedBox(height: 12),
                ShadInput(label: 'Google Reviews Link', controller: _googleReviewCtrl),
                const SizedBox(height: 18),
                ShadButton(
                  label: _saving
                      ? 'Saving Changes...'
                      : (_justSaved ? 'Profile Saved' : 'Save Profile Changes'),
                  icon: _justSaved ? Icons.check_circle_outline : Icons.save_outlined,
                  fullWidth: true,
                  loading: _saving,
                  onPressed: _saving ? null : _saveProfile,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
