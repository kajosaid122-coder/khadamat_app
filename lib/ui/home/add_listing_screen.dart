import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/utils/contact_filter.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/listing.dart';
import '../../providers/listings_provider.dart';

class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  String _type = 'craftsman';
  String _cat = craftCategories.first;
  String _unit = listingUnits.first;
  File? _image;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 640,
      imageQuality: 55,
    );
    if (x != null) setState(() => _image = File(x.path));
  }

  Future<void> _save() async {
    final price = Validators.parsePrice(_price.text);
    if (!_form.currentState!.validate() ||
        price == null ||
        price > AppConfig.maxPrice ||
        _image == null) {
      showMsg(context, 'أكمل البيانات وأضف صورة');
      return;
    }
    try {
      await context.read<ListingsProvider>().add(
            title: _title.text.trim(),
            category: _cat,
            type: _type,
            description: _desc.text.trim(),
            price: price,
            unit: _unit,
            image: _image!,
          );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      showMsg(context,
          'تعذر نشر الإعلان. تأكد من الاتصال ومن تأكيد بريدك، وجرّب صورة أبسط أو أصغر');
    }
  }

  FormFieldValidator<String> _publicText({bool required = false}) => (v) {
        if (required) {
          final r = Validators.required(v);
          if (r != null) return r;
        }
        if (ContactFilter.containsContact(v ?? '')) {
          return 'ممنوع كتابة أرقام أو روابط. رقمك هيظهر بعد الاتفاق';
        }
        return null;
      };

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<ListingsProvider>().saving;
    return Scaffold(
      appBar: AppBar(
          title: const Text('إضافة جديدة'),
          backgroundColor: Colors.transparent),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            GestureDetector(
              onTap: _pick,
              child: Container(
                height: 170,
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(24),
                ),
                clipBehavior: Clip.antiAlias,
                child: _image == null
                    ? const Center(
                        child: Icon(Icons.add_a_photo_outlined, size: 40))
                    : Image.file(_image!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'craftsman', label: Text('أنا صنايعي')),
                ButtonSegment(value: 'equipment', label: Text('معدة للإيجار')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _cat,
              decoration: const InputDecoration(labelText: 'التخصص / النوع'),
              items: [
                for (final c in craftCategories)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _cat = v);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _title,
              maxLength: AppConfig.maxTitleLength,
              decoration: const InputDecoration(labelText: 'العنوان'),
              validator: _publicText(required: true),
            ),
            const SizedBox(height: 6),
            TextFormField(
              controller: _desc,
              maxLines: 3,
              maxLength: AppConfig.maxDescriptionLength,
              decoration: const InputDecoration(labelText: 'الوصف'),
              validator: _publicText(),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'السعر (جنيه)'),
                    validator: (v) => Validators.parsePrice(v) == null
                        ? 'رقم أكبر من صفر'
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _unit,
                  items: [
                    for (final u in listingUnits)
                      DropdownMenuItem(value: u, child: Text(u)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _unit = v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            BusyButton(label: 'نشر', busy: saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
