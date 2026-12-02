import 'package:flutter/material.dart';
import '../models/practitioner_models.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';
import '../ui/format_helpers.dart';
import '../ui/shadcn_ui.dart';

class ServicesScreen extends StatefulWidget {
  final PortalState state;

  const ServicesScreen({super.key, required this.state});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  Future<void> _openEditor({ServiceItem? existing, int? index}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final priceCtrl = TextEditingController(text: existing != null ? '${existing.price}' : '');
    final durCtrl = TextEditingController(text: existing != null ? '${existing.durationMinutes}' : '30');
    final catCtrl = TextEditingController(text: existing?.category ?? 'Consultation');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final s = ShadThemeData.of(context);

    final saved = await showModalBottomSheet<ServiceItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: s.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Add Service' : 'Edit Service',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: s.textPrimary),
                ),
                const SizedBox(height: 16),
                ShadInput(label: 'Service Title *', controller: titleCtrl, hint: 'e.g. Initial Consultation'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ShadInput(
                        label: 'Price (${currencySymbol(widget.state.profile?.currency ?? widget.state.displayCurrency).trim()})',
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ShadInput(
                        label: 'Duration (mins)',
                        controller: durCtrl,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ShadInput(label: 'Category', controller: catCtrl),
                const SizedBox(height: 12),
                ShadInput(label: 'Description', controller: descCtrl, maxLines: 3),
                const SizedBox(height: 18),
                ShadButton(
                  label: 'Save Service',
                  fullWidth: true,
                  onPressed: () {
                    final t = titleCtrl.text.trim();
                    if (t.isEmpty) return;
                    Navigator.pop(
                      ctx,
                      ServiceItem(
                        id: existing?.id ?? 'srv-${DateTime.now().millisecondsSinceEpoch}',
                        title: t,
                        description:
                            descCtrl.text.trim().isEmpty ? 'Professional session.' : descCtrl.text.trim(),
                        price: double.tryParse(priceCtrl.text.trim()) ?? 0,
                        durationMinutes: int.tryParse(durCtrl.text.trim()) ?? 30,
                        category: catCtrl.text.trim().isEmpty ? 'Standard' : catCtrl.text.trim(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    titleCtrl.dispose();
    priceCtrl.dispose();
    durCtrl.dispose();
    catCtrl.dispose();
    descCtrl.dispose();

    if (saved == null) return;

    final list = [...(widget.state.profile?.services ?? const <ServiceItem>[])];
    if (index != null) {
      list[index] = saved;
    } else {
      list.add(saved);
    }

    try {
      await widget.state.updateProfile({'services': list.map((e) => e.toJson()).toList()});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Services updated!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _deleteService(int index) async {
    final list = [...(widget.state.profile?.services ?? const <ServiceItem>[])];
    list.removeAt(index);
    try {
      await widget.state.updateProfile({'services': list.map((e) => e.toJson()).toList()});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Service removed.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ShadThemeData.of(context);
    final profile = widget.state.profile;
    final services = profile?.services ?? const <ServiceItem>[];
    final maxServices = profile?.capabilities.maxServices ?? 5;
    final atLimit = services.length >= maxServices;
    final usageRatio = maxServices > 0 ? (services.length / maxServices).clamp(0.0, 1.0) : 0.0;

    return AppPageContainer(
      children: [
        FadeSlideIn(
          index: 0,
          child: ShadCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ShadIconBox(icon: Icons.medical_services_rounded, color: s.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Services & Pricing',
                              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: s.textPrimary)),
                          Text('${services.length} of $maxServices slots used',
                              style: TextStyle(fontSize: 12, color: s.textMuted)),
                        ],
                      ),
                    ),
                    ShadButton(
                      label: atLimit ? 'Limit' : 'Add',
                      icon: atLimit ? Icons.lock_outline : Icons.add,
                      compact: true,
                      variant: atLimit ? ShadButtonVariant.outline : ShadButtonVariant.primary,
                      onPressed: atLimit
                          ? () => ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Service limit ($maxServices) reached for your ${profile?.plan ?? 'basic'} plan.',
                                  ),
                                ),
                              )
                          : () => _openEditor(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: usageRatio,
                    minHeight: 6,
                    backgroundColor: s.muted,
                    valueColor: AlwaysStoppedAnimation(atLimit ? s.warning : s.accent),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (services.isEmpty)
          ShadCard(
            padding: const EdgeInsets.all(32),
            child: Column(
              children: [
                ShadIconBox(icon: Icons.work_outline_rounded, size: 46, color: s.textMuted),
                const SizedBox(height: 12),
                Text('No services added yet',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: s.textPrimary)),
                const SizedBox(height: 4),
                Text('Tap "Add" above to publish your first bookable service.',
                    style: TextStyle(fontSize: 12.5, color: s.textMuted)),
              ],
            ),
          )
        else
          for (var i = 0; i < services.length; i++)
            FadeSlideIn(
              index: i + 1,
              child: ShadCard(
                margin: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShadIconBox(icon: Icons.spa_outlined, color: s.accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(services[i].title,
                                  style:
                                      TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: s.textPrimary)),
                              const SizedBox(height: 3),
                              Text(
                                services[i].description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12.5, color: s.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        ShadBadge(
                          text: formatCurrency(
                            services[i].price,
                            profile?.currency ?? widget.state.displayCurrency,
                          ),
                          tone: ShadBadgeTone.accent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: s.border),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        ShadBadge(text: '${services[i].durationMinutes} min'),
                        const SizedBox(width: 6),
                        ShadBadge(text: services[i].category),
                        const Spacer(),
                        ShadButton(
                          label: 'Edit',
                          variant: ShadButtonVariant.outline,
                          compact: true,
                          onPressed: () => _openEditor(existing: services[i], index: i),
                        ),
                        const SizedBox(width: 6),
                        ShadButton(
                          label: 'Delete',
                          variant: ShadButtonVariant.ghost,
                          compact: true,
                          onPressed: () => _deleteService(i),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
