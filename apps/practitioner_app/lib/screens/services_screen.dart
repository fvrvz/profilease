import 'package:flutter/material.dart';
import '../models/practitioner_models.dart';
import '../services/portal_state.dart';
import '../ui/app_theme.dart';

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

    final saved = await showModalBottomSheet<ServiceItem>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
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
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Service Title *')),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Price (${widget.state.profile?.currency ?? 'USD'})',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: durCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Duration (mins)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Category')),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  final t = titleCtrl.text.trim();
                  if (t.isEmpty) return;
                  Navigator.pop(
                    ctx,
                    ServiceItem(
                      id: existing?.id ?? 'srv-${DateTime.now().millisecondsSinceEpoch}',
                      title: t,
                      description: descCtrl.text.trim().isEmpty ? 'Professional session.' : descCtrl.text.trim(),
                      price: double.tryParse(priceCtrl.text.trim()) ?? 0,
                      durationMinutes: int.tryParse(durCtrl.text.trim()) ?? 30,
                      category: catCtrl.text.trim().isEmpty ? 'Standard' : catCtrl.text.trim(),
                    ),
                  );
                },
                child: const Text('Save Service'),
              ),
            ],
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
    final cs = Theme.of(context).colorScheme;
    final profile = widget.state.profile;
    final services = profile?.services ?? const <ServiceItem>[];
    final maxServices = profile?.capabilities.maxServices ?? 5;
    final atLimit = services.length >= maxServices;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: atLimit
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Service limit ($maxServices) reached for your ${profile?.plan ?? 'basic'} plan.')),
                )
            : () => _openEditor(),
        icon: Icon(atLimit ? Icons.lock_outline : Icons.add),
        label: Text(atLimit ? 'Limit ($maxServices)' : 'Add Service'),
      ),
      body: AppPageContainer(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          if (services.isEmpty)
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: cs.outlineVariant),
              ),
              child: const Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(Icons.work_outline_rounded, size: 40, color: Colors.grey),
                    SizedBox(height: 10),
                    Text('No services added yet. Tap "Add Service" to create one.'),
                  ],
                ),
              ),
            )
          else
            for (var i = 0; i < services.length; i++)
              Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: cs.outlineVariant),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  title: Text(services[i].title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(services[i].description, maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 6),
                      Text(
                        '${profile?.currency ?? 'USD'} ${services[i].price.toStringAsFixed(0)} • ${services[i].durationMinutes} min • ${services[i].category}',
                        style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600, fontSize: 12),
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (val) {
                      if (val == 'edit') _openEditor(existing: services[i], index: i);
                      if (val == 'delete') _deleteService(i);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
